import numpy as np, os, subprocess, sys, glob
from scipy.signal import butter, sosfilt, resample_poly, fftconvolve
H = os.path.expanduser('~'); O = H+'/city/game/assets/snd/'; SR = 44100; rng = np.random.default_rng(4)
SK = '/home/user/blkpanfa/sidekick-sounds/gun/'; GS = H+'/dl/snd/gse/package/public/sounds/'; ESC = H+'/dl/snd/esc/'; SAY = '/tmp/say/'
def rd(p):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout; return np.frombuffer(r, 'f4').astype('f8').copy()
def fl(x, lo=None, hi=None, o=2):
    if lo: x = sosfilt(butter(o, lo, 'high', fs=SR, output='sos'), x)
    if hi: x = sosfilt(butter(o, hi, 'low', fs=SR, output='sos'), x)
    return x
def cut(x, th=.02, pre=.002):
    a = np.abs(x)/max(np.abs(x).max(), 1e-9); i = np.argmax(a > th); return x[max(0, i-int(pre*SR)):]
def tail(x, d, f=.25):
    n = int(d*SR); x = x[:n] if len(x) >= n else np.pad(x, (0, n-len(x))); k = int(f*d*SR); x = x.copy(); x[-k:] *= np.linspace(1, 0, k)**1.6; return x
def pit(x, k): i = np.arange(0, len(x)-1, k); return np.interp(i, np.arange(len(x)), x)
def add(n, *L):
    y = np.zeros(int(n*SR))
    for x, at, g in L: i = int(at*SR); k = min(len(x), len(y)-i); y[i:i+k] += x[:k]*g
    return y
def comp(x, k=.5, ms=12):
    e = np.sqrt(np.maximum(sosfilt(butter(1, 1000/ms/6.28, fs=SR, output='sos'), x**2), 0)); e /= e.max(); return x*np.maximum(e, .012)**-k
nm = lambda x: x/max(np.abs(x).max(), 1e-9)
def save(n, x, pk=.92, loop=False, q=5):
    x = nm(x)*pk; x = x if loop else np.r_[x[:-300], x[-300:]*np.linspace(1, 0, 300)]
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), O+n+'.ogg'], input=x.astype('f4').tobytes(), check=True)
def loop(x, d, xf=.5):
    n, k = int(d*SR), int(xf*SR); y = x[:n+k].copy(); w = np.linspace(0, 1, k); y[:k] = y[:k]*np.sqrt(w)+y[n:n+k]*np.sqrt(1-w); return y[:n]
ir = rng.normal(size=int(1.6*SR))*np.exp(-np.arange(int(1.6*SR))/SR/.32); ir[:int(.03*SR)] = 0
for t, g in ((.061, 9), (.094, 7), (.151, 6), (.213, 4)): ir[int(t*SR):int(t*SR)+60] += rng.normal(size=60)*g
ir = fl(ir, 250, 2600); ir /= np.sqrt((ir**2).sum())
def shot(near, mid, d, drive=2.2, low=.9, p=1.0, street=.35):
    a = nm(cut(rd(SK+near))); b = nm(cut(rd(SK+mid))); a, b = pit(a, p), pit(b, p); n = d+.05
    body = add(n, (a, 0, 1), (b, .004, .55), (fl(a, 45, 160)*low, 0, 1.6)); body = np.tanh(nm(comp(nm(body)))*drive*1.5)/np.tanh(drive*1.5)
    wet = fftconvolve(body[:int(.25*SR)], ir)[:int(n*SR)]; wet /= np.abs(wet).max(); return tail(body+np.pad(wet, (0, max(0, int(n*SR)-len(wet))))*street, d, .55)
def far(mid, p=1.0, d=1.9):
    b = pit(nm(cut(rd(SK+mid))), p); y = fl(add(d, (b, 0, 1)), 70, 1500); w = fftconvolve(y[:int(.4*SR)], ir)[:len(y)]; return tail(nm(y)*.7+nm(w)*.8, d, .6)
G_ = dict(ar=('rifle/ar-15', (1, 2), (1, 2), .95, 2.4, .8, 1), ak=('automatic/ak-47', (1, 2, 4), (1, 2), 1.0, 2.6, 1.1, .97), scar=('rifle/savage-10-300blk', (1, 2), (1, 2), 1.1, 2.6, 1.2, .95), pistol=('pistol/walther-ppq', (1, 2, 3), (1, 2), .8, 2.2, .8, 1), pistol45=('pistol/1911-45', (1, 2), (1, 2, 3), .95, 2.4, 1.1, .97), p22=('pistol/ruger-mark-iii', (1, 2), (1, 2), .6, 1.7, .3, 1.02),
 revolver=('revolver/smith-wesson-642', (1, 2), (1, 2, 3), 1.2, 2.8, 1.2, .93), smg=('automatic/carl-gustav-m45', (1, 2, 3), (1, 2, 3), .7, 2.2, .8, 1.02), smg45=('pistol/1911-45', (1, 2), (1, 2, 3), .6, 2.2, .9, 1.05), pdw=('automatic/ppsh', (1, 3, 5), (1, 2, 3), .6, 2.1, .55, 1.12), shotgun=('shotgun/mossberg', (1, 2), (1, 2, 3), 1.5, 2.8, 1.5, .96), shotgun_b=('shotgun/nova', (1, 2), (1, 2), 1.3, 2.7, 1.4, 1),
 lever=('rifle/marlin-336', (1, 2), (1, 2), 1.4, 2.6, 1.1, .98), hunting=('rifle/tikka', (1, 2), (1, 2), 1.7, 2.7, .1, .98), sniper=('rifle/springfield-1917-3006', (1, 2), (1, 2), 2.1, 3.0, .15, .9), minigun=('rifle/ar-15', (1, 2), (1, 2), .34, 2.2, .9, .92))
def guns():
    for k, (f, N, M, d, dr, lo, p) in G_.items():
        for i in range(3): save(f'{k}_{i+1}', shot(f'{f}-near-shot{N[i % len(N)]}.flac', f'{f}-mid-shot{M[i % len(M)]}.flac', d, dr, lo, p*(1+(i-1)*.012), .3 if d < 1.2 else .5))
    for n, m, p in (('far_1', 'rifle/ar-15-mid-shot1', .95), ('far_2', 'automatic/ak-47-mid-shot1', .9), ('far_3', 'pistol/walther-ppq-mid-shot1', .9)): save(n, far(m+'.flac', p), .85)
    for i in range(3):
        a = fl(nm(cut(rd(SK+f'pistol/ruger-mark-iii-near-shot{i % 2+1}.flac'))), 180, 2300, 1); c = cut(rd(GS+'rpg-audio/metalLatch.mp3')); save(f'suppressed_{i+1}', tail(np.tanh(add(.4, (a, 0, 1.1), (nm(c), .035, .16))*1.8), .32, .7), .7)
R = lambda n: cut(rd(GS+n+'.mp3'))
def multi(name, L, d=None, f=None, pk=.9, p=1.0):
    for i, n in enumerate(L):
        x = pit(R(n), p); x = f(x) if f else x; save(f'{name}_{i+1}', tail(x, d, .3) if d else x, pk)
def rest():
    I = 'impact-sounds/'; Q = 'opengameart/'; F = 'freesound/'
    for s, k in (('step', 'concrete'), ('step_g', 'grass'), ('step_w', 'wood')): multi(s, [f'{I}footstep_{k}_00{i}' for i in range(5)], f=lambda x: add(.3, (x, 0, 1), (fl(x, 60, 220), 0, .9)), pk=.8)
    multi('mag_out', [Q+'reload-1', Q+'reload-4']); multi('mag_in', [Q+'reload-3', Q+'unlock-4']); multi('rack', [Q+'lever-1', Q+'lever-2'], f=lambda x: add(.4, (nm(x), 0, 1), (nm(R('rpg-audio/metalLatch')), .09, .8)))
    save('pump', add(.55, (nm(R(Q+'lever-1')), 0, 1), (fl(nm(R(I+'impactWood_light_001')), 200), .02, .5), (nm(R(Q+'lever-2')), .2, 1), (nm(R('rpg-audio/metalLatch')), .26, .7))); save('dry', R('rpg-audio/metalClick')[:int(.12*SR)], .7)
    multi('shell', [F+'casing-1', F+'casing-2', F+'casing-3'], .9, pk=.75); multi('pickup', ['rpg-audio/beltHandle1', 'rpg-audio/beltHandle2'], pk=.75); multi('swing', [Q+'whoosh-2', Q+'whoosh-5'], p=.72, pk=.7)
    multi('hit', [f'{I}impactSoft_heavy_00{i}' for i in range(4)], f=lambda x: add(.35, (nm(x), 0, 1), (nm(R(Q+'squish-5')), 0, .55), (fl(nm(R(I+'impactPunch_heavy_002')), 60, 400), 0, .5)))
    multi('splat', [Q+f'squish-{i}' for i in (1, 2, 3, 4)], f=lambda x: add(.5, (nm(x), 0, 1), (nm(R(I+'impactSoft_medium_001')), 0, .5))); multi('squish', [Q+'squish-3', Q+'squish-5'])
    multi('gib', [Q+'squish-2', Q+'squish-4', Q+'squish-1'], p=.7, f=lambda x: np.tanh(add(.9, (nm(x), 0, 1), (nm(R(I+'impactPlank_medium_002')), .01, .6), (nm(R(Q+'squish-3')), .09, .8), (nm(R(Q+'ground_slam-2')), 0, .6))*1.6)); multi('snap', [Q+'twig_snap-1', Q+'twig_snap-2'], p=.8, f=lambda x: add(.3, (nm(x), 0, 1), (nm(R(I+'impactSoft_heavy_001')), 0, .6)))
    multi('punch', [f'{I}impactPunch_heavy_00{i}' for i in range(4)]); multi('impact', [f'{I}impactMining_00{i}' for i in range(5)], .35, f=lambda x: fl(x, 250), pk=.8); multi('metal', [f'{I}impactMetal_medium_00{i}' for i in range(5)], .5); multi('wood', [f'{I}impactWood_medium_00{i}' for i in range(5)], .4)
    multi('fall', [Q+'ground_slam-3', Q+'ground_slam-5'], f=lambda x: fl(x, 50, 900)); multi('crash', [Q+'car_crash-1', Q+'car_crash-2']); multi('glass', [], )
    for i, e in enumerate(('2-173559-A-39', '3-203371-A-39', '5-233605-A-39')): save(f'glass_{i+1}', tail(cut(rd(ESC+e+'.wav'), .05), 1.3, .4), .85)
    n = int(4*SR); t = np.arange(n)/SR; boom = np.sin(2*np.pi*(34*t+26*(1-np.exp(-t*9))/9*4))*np.exp(-t*2.6)
    for i, p in enumerate((1.0, .88)):
        gr = fl(rng.normal(size=n), 40, 420)*np.exp(-t*2.1); cr = fl(rng.normal(size=n), 900, 6000)*(np.exp(-t*22)+.05*np.exp(-t*3)); sh = nm(cut(rd(SK+'shotgun/mossberg-near-shot1.flac')))
        y = np.tanh(add(4, (boom, 0, 1.5), (nm(gr), 0, 1.3), (nm(cr), 0, .8), (pit(sh, .55), 0, 1.5), (nm(R(Q+'car_crash-1')), .1, .2), (fl(nm(pit(R(Q+'thunder-1'), .8)), 40, 900), .15, .5))*1.8); save(f'explosion_{i+1}', tail(pit(y, p), 3.9, .6))
    save('rpg', tail(np.tanh(add(1.6, (nm(pit(R(Q+'gunshot-1'), .8)), 0, 1), (nm(R(Q+'whoosh-4')), .03, .9))*2), 1.6, .6))
    for i, e in enumerate(('1-17124-A-43', '4-175855-A-43', '5-179866-A-43')): save(f'horn_{i+1}', tail(cut(rd(ESC+e+'.wav'), .08), .75, .3), .8)
    save('engine', loop(fl(rd(ESC+'3-119455-A-44.wav'), 35), 3.6), .7, True); save('siren', loop(rd(GS+Q+'siren-1.mp3'), 13, 1), .8, True); save('city', loop(rd(GS+F+'traffic-2.mp3'), 13.5, 1.4), .6, True, 3); save('rain', loop(rd(GS+Q+'rain-1.mp3'), 13.5, 1.4), .6, True, 3); save('wind', loop(rd(GS+Q+'wind-4.mp3'), 13.5, 1.4), .6, True, 3); save('fire', loop(rd(GS+Q+'campfire-1.mp3'), 4, .5) if os.path.exists(GS+Q+'campfire-1.mp3') and len(rd(GS+Q+'campfire-1.mp3')) > 4.6*SR else loop(np.tile(rd(GS+Q+'campfire-1.mp3'), 5), 4), .7, True); save('skid', loop(rd(GS+F+'tire_skid-4.mp3')[int(.6*SR):], 3, .6), .7, True); save('heli', loop(rd(GS+Q+'helicopter-1.mp3'), 13, 1), .8, True, 3)
    save('car_start', tail(R(Q+'car_start-1'), 1.8)); multi('door', ['rpg-audio/doorClose_1', 'rpg-audio/doorClose_3'], .6, f=lambda x: add(.7, (nm(x), 0, 1), (fl(nm(R(I+'impactMetal_heavy_002')), 60, 900), 0, .8))); save('cash', R(Q+'cash-1')); save('coins', R('rpg-audio/handleCoins')); save('doorbell', R(Q+'doorbell-1'), .7); save('till', add(.9, (nm(R(Q+'bell-2')), 0, .8), (nm(R('rpg-audio/metalLatch')), .05, .7), (nm(R('rpg-audio/handleCoins2')), .15, .7)))
    a = nm(R(Q+'alarm-1')); save('alarm', loop(np.tile(a[:int(.7*SR)], 8), 2.8, .05), .75, True); b = nm(rd(GS+F+'generator-1.mp3')); save('drill', loop(np.tanh(pit(b, 1.6)*2), 2.5, .4), .7, True); save('pour', tail(R(Q+'pour-1'), 1.2) if len(R(Q+'pour-1')) > SR else R(Q+'pour-1')); save('spray', R(Q+'spray-1')); save('crowd', loop(rd(GS+Q+'crowd-1.mp3'), 13, 1.4), .6, True, 3); save('zip', R(Q+'zipper-1')); save('beep', tail(R('interface-sounds/confirmation_001'), .3), .6); save('ui', R('interface-sounds/click_002'), .5); save('ui_ok', R('interface-sounds/confirmation_002'), .5); save('hitmark', R('interface-sounds/tick_002'), .7); save('mission', R('interface-sounds/confirmation_004'), .6); save('fail', R('interface-sounds/error_006'), .6); save('hiss', R(Q+'hiss-1'), .7)
    s = R(Q+'scream-1')
    for i, p in enumerate((1.0, 1.1, .93, 1.2)): save(f'scream_f_{i+1}', pit(s, p), .85)
    for i, p in enumerate((.74, .68, .8)): save(f'scream_m_{i+1}', fl(pit(s, p), 90, 5200), .8)
    multi('gasp', [F+'gasp-1', F+'gasp-2'], pk=.7)
    t = np.arange(int(.5*SR))/SR
    for i in range(4): f = 2600*np.exp(-t*(5+i))+700+i*130; save(f'ric_{i+1}', add(.5, (np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t*9)*(1+.3*rng.normal(size=len(t))), .01, .5), (nm(R(I+f'impactMetal_light_00{i}')), 0, .9)), .7)
    for i in range(4): n = rng.normal(size=int(.12*SR)); save(f'whiz_{i+1}', add(.16, (fl(n, 1800+300*i, 9000)*np.exp(-np.abs(np.arange(len(n))/SR-.02)/.02), 0, .7), (nm(rng.normal(size=80)), .018, 1)), .75)
def voice():
    for p in sorted(glob.glob('/tmp/say1/v*.wav')):
        k = os.path.basename(p)[:-4]; x = cut(rd(p), .015, .01); e = np.nonzero(np.abs(x) > .012*np.abs(x).max())[0][-1]; x = np.r_[x[:e+1], np.zeros(900)]
        hot = any(q in k for q in ('panic', 'beef', 'cop', 'grunt')); y = fl(nm(x), 85); y = y+fl(y, 2200, 6500, 1)*(.45 if hot else .25)
        y = nm(comp(nm(y), .3 if hot else .2, 25)); r = np.sqrt(np.mean(y[np.abs(y) > .03]**2)); y = np.tanh(y*(.24/r))
        y = np.r_[y, np.zeros(2600)]; w = fftconvolve(y, ir)[:len(y)]; c = k.rstrip('0123456789'); save(f'{c}_{k[len(c):]}', y+nm(w)*(.045 if hot else .025), .9, q=5)
    s = R('opengameart/scream-1')
    for i, p in enumerate((1.0, 1.04, .96)): save(f'scream_f_{i+1}', pit(s, p), .8)
if __name__ == '__main__':
    for k in sys.argv[1:]: globals()[k]()
