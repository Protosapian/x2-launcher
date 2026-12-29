import numpy as np, os, wave, subprocess
from scipy.signal import butter, sosfilt, fftconvolve
O = os.path.expanduser('~/city/game/assets/snd/'); SR = 44100; rng = np.random.default_rng(1)
T = lambda d: np.arange(int(d*SR))/SR
wn = lambda d: rng.normal(size=int(d*SR))
def bp(x, lo=None, hi=None, o=2):
    if lo and hi: s = butter(o, [lo, hi], 'band', fs=SR, output='sos')
    elif lo: s = butter(o, lo, 'high', fs=SR, output='sos')
    else: s = butter(o, hi, 'low', fs=SR, output='sos')
    return sosfilt(s, x)
def ex(d, t): return np.exp(-T(d)/t)
def mix(n, *L):
    y = np.zeros(int(n*SR))
    for x, at, g in L: i = int(at*SR); k = min(len(x), len(y)-i); y[i:i+k] += x[:k]*g
    return y
def save(n, x, pk=.92, loop=False, fade=.01):
    x = x/np.abs(x).max()*pk
    if not loop: k = int(fade*SR); x[-k:] *= np.linspace(1, 0, k)
    p = '/tmp/s.wav'; w = wave.open(p, 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', p, '-c:a', 'libvorbis', '-q:a', '4', O+n+'.ogg'], check=True)
def tailf(d, t, lo, hi): return bp(wn(d), lo, hi)*ex(d, t)
IR = wn(1.3)*np.exp(-T(1.3)/.28); IR = bp(IR, 180, 3200); IR /= np.sqrt((IR**2).sum())
for at, g in ((.09, 5), (.17, 3.5), (.29, 2)): i = int(at*SR); IR[i:i+60] += rng.normal(size=60)*g/60
def gun(body, crack, low, dur, tl, drive=2.6, lo=70):
    t = T(dur); c = bp(wn(dur), 900, 9000)*np.exp(-t/crack); b = bp(wn(dur), 160, 2200)*np.exp(-t/body); s = np.sin(2*np.pi*(lo*t+lo*1.6*.03*(1-np.exp(-t/.03))))*np.exp(-t/low); x = np.tanh((c*1.2+b*1.6+s*1.8)*drive)*np.minimum(t/.0004, 1)
    w = fftconvolve(x, IR)[:len(x)]; return x*np.exp(-t/(tl*.4))+w*.1*tl/.3
save('pistol', gun(.045, .012, .05, .9, .3)); save('revolver', gun(.085, .02, .09, 1.3, .5, 3.2, 58)); save('smg', gun(.035, .009, .035, .6, .2, 2.4, 85)); save('ar', gun(.055, .014, .055, 1.0, .36, 3, 75)); save('ak', gun(.07, .016, .075, 1.1, .4, 3.2, 62)); save('shotgun', gun(.12, .022, .13, 1.5, .6, 3.4, 50)); save('sniper', gun(.13, .03, .15, 2.0, .85, 3.8, 46)); save('minigun', gun(.03, .01, .04, .5, .18, 2.8, 80))
save('rpg', mix(1.8, (bp(wn(1.8), 200, 3500)*np.minimum(T(1.8)/.03, 1)*ex(1.8, .5), 0, 1), (gun(.1, .02, .12, 1, .5), 0, .8)))
t = T(3.2); boom = np.tanh((bp(wn(3.2), None, 420)*np.exp(-t/.5)*5+bp(wn(3.2), 400, 5000)*np.exp(-t/.13)*1.4+np.sin(2*np.pi*(38*t+3*(1-np.exp(-t/.08))))*np.exp(-t/.45)*2)*1.6); deb = bp(wn(3.2), 1500, 7000)*(rng.random(len(t)) > .9985).astype(float); deb = fftconvolve(deb, ex(.05, .012))[:len(t)]*np.exp(-t/1.0); save('explosion', boom+fftconvolve(boom, IR)[:len(t)]*.12+deb*.05)
def click(f, q=.012, n=.05): return bp(wn(n), f*.6, f*1.5)*ex(n, q)+np.sin(2*np.pi*f*T(n))*ex(n, q*.7)*.5
save('mag_out', mix(.35, (click(1700), 0, 1), (bp(wn(.16), 700, 4000)*np.sin(np.pi*T(.16)/.16), .04, .35), (click(900, .02), .19, .6))); save('mag_in', mix(.3, (bp(wn(.1), 600, 3500)*np.sin(np.pi*T(.1)/.1), 0, .3), (click(1100, .018), .1, 1.2), (click(2300, .008), .115, .7))); save('rack', mix(.4, (click(1900), 0, .8), (bp(wn(.09), 900, 5000)*np.sin(np.pi*T(.09)/.09), .01, .4), (click(1300, .016), .16, 1.2), (click(2700, .01), .17, .6)))
save('dry', click(2600, .006)); save('ui', mix(.06, (np.sin(2*np.pi*1500*T(.03))*ex(.03, .006), 0, 1))); save('ui_ok', mix(.16, (np.sin(2*np.pi*880*T(.07))*ex(.07, .02), 0, .8), (np.sin(2*np.pi*1320*T(.09))*ex(.09, .025), .05, .8)))
save('shell', mix(.4, *[(np.sin(2*np.pi*f*T(.08))*ex(.08, .014), a, g) for a, g in ((0, 1), (.09, .55), (.15, .3)) for f in (4300, 6900)])); save('hit', mix(.2, (bp(wn(.12), 120, 900)*ex(.12, .025), 0, 1), (bp(wn(.05), 1000, 4000)*ex(.05, .008), 0, .4))); save('hitmark', np.sin(2*np.pi*2100*T(.05))*ex(.05, .009)+bp(wn(.05), 3000)*ex(.05, .004)*.4)
save('ric', mix(.5, (np.sin(2*np.pi*np.cumsum(2900*np.exp(-T(.45)/.5)+90*np.sin(60*T(.45)))/SR)*ex(.45, .1), .01, .5), (bp(wn(.05), 1500)*ex(.05, .008), 0, 1))); save('impact', mix(.25, (bp(wn(.2), 300, 3500)*ex(.2, .03), 0, 1))); save('metal', mix(.5, *[(np.sin(2*np.pi*f*T(.45))*ex(.45, d), 0, g) for f, d, g in ((420, .08, 1), (980, .06, .7), (1730, .05, .5), (2890, .03, .4))], (bp(wn(.05), 1000)*ex(.05, .006), 0, 1.5))); save('wood', mix(.25, (bp(wn(.2), 180, 1100)*ex(.2, .028), 0, 1), (np.sin(2*np.pi*240*T(.1))*ex(.1, .02), 0, .8)))
g = np.zeros(int(1.1*SR))
for i in range(70): a = rng.exponential(.14); f = rng.uniform(2800, 9500); d = .12; k = int(a*SR); y = np.sin(2*np.pi*f*T(d))*ex(d, rng.uniform(.006, .035))*rng.uniform(.2, 1)*np.exp(-a/.3); g[k:k+len(y)] += y[:max(0, len(g)-k)] if k < len(g) else 0
save('glass', g+mix(1.1, (bp(wn(.08), 2500)*ex(.08, .015), 0, 2.5)))
c = np.tanh(3*mix(.9, (bp(wn(.8), 90, 1400)*ex(.8, .09), 0, 1.4), (bp(wn(.6), 1200, 5200)*ex(.6, .05), .015, .5), *[(np.sin(2*np.pi*f*T(.6))*ex(.6, .1), 0, .25) for f in (180, 311, 540, 870)])); save('crash', c+.25*np.concatenate([g, np.zeros(1)])[:len(c)])
for i in range(4): save(f'step{i+1}', mix(.22, (bp(wn(.09), 90, 480+i*60)*ex(.09, .016), 0, 1.2), (bp(wn(.12), 900, 3800+i*300)*ex(.12, .02)*np.minimum(T(.12)/.01, 1), .012, .22)), .7)
def loop(x, k=.15): n = int(k*SR); y = x[:-n].copy(); r = np.linspace(0, 1, n); y[:n] = x[:n]*np.sqrt(r)+x[-n:]*np.sqrt(1-r); return y
d = 1.0; t = T(d); base = 50.0; e = sum(np.sin(2*np.pi*base*h*t+p)*a for h, a, p in ((.5, .55, 0), (1, 1, .3), (1.5, .5, 1), (2, .75, 2), (3, .45, .5), (4, .3, 1.1), (5, .2, 2.2), (6, .16, .2), (8, .1, 1))); fire = .72+.28*np.sin(2*np.pi*25*t)**2*np.sign(np.sin(2*np.pi*50*t)*.2+1); nn = np.fft.irfft(np.fft.rfft(wn(d))*(np.fft.rfftfreq(len(t), 1/SR) < 900)*(np.fft.rfftfreq(len(t), 1/SR) > 60), len(t)); save('engine', np.tanh((e*fire+nn/nn.std()*.22)*.9), .8, True)
sk = loop(bp(wn(1.6), 700, 1900, 3)+np.sin(2*np.pi*np.cumsum(980+40*bp(wn(1.6), None, 12)*8)/SR)*.4+bp(wn(1.6), 2000, 3600)*.25); save('skid', sk, .7, True)
w = loop(bp(wn(5), None, 500)*(1+.5*np.sin(2*np.pi*T(5)/2.5))+bp(wn(5), 500, 1600)*.12, .8); save('wind', w, .7, True)
hum = loop(bp(wn(9), 45, 260, 2)*2.4+bp(wn(9), 260, 900)*.35*(1+.6*np.sin(2*np.pi*T(9)/4.1)), 1.0); 
def horn(d=.7, f=(415, 523)): tt = T(d); return np.tanh(sum(np.sign(np.sin(2*np.pi*q*tt))*.4+np.sin(2*np.pi*q*tt) for q in f))*np.minimum(tt/.01, 1)*np.minimum((d-tt)/.03, 1)
dh = fftconvolve(bp(horn(.4), 300, 1200), IR)[:int(1.6*SR)]; dh /= np.abs(dh).max(); hum = hum/np.abs(hum).max(); hum += mix(len(hum)/SR, (dh, 2.2, .1), (dh, 6.1, .06)); save('city', hum, .7, True)
save('horn', bp(horn(), 250, 4500), .8); tt = T(4); f = 650+500*(.5-.5*np.cos(2*np.pi*tt/4)); save('siren', bp(np.tanh(np.sin(2*np.pi*np.cumsum(f)/SR)*2.5), 400, 4000), .8, True)
save('rain', loop(bp(wn(4), 900, 9000)*.6+bp(wn(4), 200, 900)*.3+fftconvolve((rng.random(4*SR) > .9992)*rng.normal(size=4*SR), ex(.02, .003))[:4*SR]*3, .6), .6, True); save('spin', loop(sum(np.sin(2*np.pi*q*T(1.2))*a for q, a in ((180, .6), (360, .4), (720, .3), (1450, .15)))+bp(wn(1.2), 800, 3000)*.3, .2), .5, True)
save('punch', mix(.25, (bp(wn(.2), 80, 700)*ex(.2, .035), .0, 1), (np.sin(2*np.pi*95*T(.2))*ex(.2, .04), 0, 1))); save('swing', bp(wn(.3), 400, 2200)*np.sin(np.pi*T(.3)/.3)**3, .5); save('grab', np.sin(2*np.pi*np.cumsum(180+500*T(.25)/.25)/SR)*np.sin(np.pi*T(.25)/.25), .5); save('hum', loop(np.sin(2*np.pi*90*T(1.2))+.5*np.sin(2*np.pi*181*T(1.2))+.3*np.sin(2*np.pi*273*T(1.2)), .2), .4, True)
def voice(f0, forms, d, glide, breath=.1):
    t = T(d); f = f0*(1+glide*np.sin(np.pi*t/d)); ph = np.cumsum(f*(1+.012*np.sin(2*np.pi*6*t)))/SR; s = sum(np.sin(2*np.pi*ph*h)/h**.9 for h in range(1, 26)); y = sum(bp(s, q*.86, q*1.16)*g for q, g in forms)+bp(wn(d), 1200, 5000)*breath; return np.tanh(y*1.4)*np.minimum(t/.03, 1)*np.minimum((d-t)/(d*.45), 1)
A = ((800, 1), (1250, .7), (2700, .35)); save('scream_f', voice(520, A, .95, .28), .75); save('scream_m', voice(270, ((720, 1), (1150, .7), (2500, .3)), .8, .3), .75); save('grunt_m', voice(130, ((600, 1), (1000, .6), (2400, .2)), .3, -.25, .3), .7); save('grunt_f', voice(240, ((680, 1), (1300, .6), (2700, .2)), .28, -.2, .3), .7)
save('door', mix(.4, (bp(wn(.2), 70, 500)*ex(.2, .035), .0, 1.6), (click(900, .015), .015, .6), (click(1500, .01), .0, .3))); save('pickup', mix(.25, (click(1400), 0, 1), (click(2200, .008), .07, .8))); save('fire', loop(bp(wn(2.5), 100, 900)*.5+fftconvolve((rng.random(int(2.5*SR)) > .9995)*rng.normal(size=int(2.5*SR)), ex(.02, .004))[:int(2.5*SR)]*4, .4), .7, True)
