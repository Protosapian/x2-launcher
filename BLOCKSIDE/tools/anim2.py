import numpy as np, re, sys, math
from scipy.spatial.transform import Rotation as R
from scipy.interpolate import CubicSpline
import anim
from anim import J, JI, NAMES, PAR, retarget, Buf, skeleton_nodes, save, H, arc
u = lambda v: np.asarray(v, float)/np.linalg.norm(v)
E = lambda y=0, x=0, z=0: R.from_euler('YXZ', [y, x, z], degrees=True)
def frame(d, k): d = u(d); k = np.asarray(k, float); k = u(k-d*(k@d)); return np.stack([d, k, np.cross(d, k)], 1)
def fr(d0, k0, d, k): return R.from_matrix(frame(d, k) @ frame(d0, k0).T)
def two(a, t, l1, l2, pole):
    v = t-a; D = np.clip(np.linalg.norm(v), .05, (l1+l2)*.999); d = u(v); pole = u(np.asarray(pole, float)-d*(np.asarray(pole, float)@d)); c = (l1*l1+D*D-l2*l2)/(2*l1*D); return a+d*l1*c+pole*l1*math.sqrt(max(0, 1-c*c)), a+d*D
def pose(hip=(0, 0, 0), hipr=None, sp=((0, 0, 0),)*3, neck=(0, 0, 0), head=(0, 0, 0), feet=((.1, 0, 0, 8), (-.1, 0, 0, -8)), arms=None, sho=((0, 0, 0), (0, 0, 0)), fpitch=(0, 0), knee=((.15, 0, 1), (-.15, 0, 1))):
    G = {}; P = {}; G['Hips'] = hipr or R.identity(); P['Hips'] = J[0]+np.array(hip); cur = G['Hips']; at = lambda c, p: P[p]+G[p].apply(J[JI[c]]-J[JI[p]])
    p = 'Hips'
    for n, e in zip(('Spine', 'Spine1', 'Spine2', 'Neck', 'Head'), (*sp, neck, head)): P[n] = at(n, p); G[n] = G[p]*E(*e); p = n
    for i, s in enumerate(('Left', 'Right')):
        q = 1 if i == 0 else -1; P[s+'UpLeg'] = at(s+'UpLeg', 'Hips'); x, y, z, yw = feet[i]; an = J[JI[s+'Foot']].copy(); an[0] = x; an[1] += y; an[2] += z; U, Lg, F = (J[JI[s+k]] for k in ('UpLeg', 'Leg', 'Foot'))
        k, e = two(P[s+'UpLeg'], an, np.linalg.norm(Lg-U), np.linalg.norm(F-Lg), knee[i]); pl = np.array(knee[i], float); G[s+'UpLeg'] = fr(Lg-U, (0, 0, 1), k-P[s+'UpLeg'], pl if abs(u(k-P[s+'UpLeg'])@u(pl)) < .97 else (0, 1, 0)); G[s+'Leg'] = fr(F-Lg, (0, 0, 1), e-k, pl if abs(u(e-k)@u(pl)) < .97 else (0, 1, 0)); G[s+'Foot'] = E(yw, fpitch[i]); G[s+'ToeBase'] = E(yw, min(fpitch[i], 0) if fpitch[i] < 0 else 0)
        P[s+'Shoulder'] = at(s+'Shoulder', 'Spine2'); G[s+'Shoulder'] = G['Spine2']*E(*sho[i]); P[s+'Arm'] = at(s+'Arm', s+'Shoulder'); m = arms[i]; A, Fo, Ha = (J[JI[s+k]] for k in ('Arm', 'ForeArm', 'Hand')); T = G['Spine2']; pole = T.apply(m.get('pole', (q*.35, -.2, -1)))
        if 'to' in m: w = P[m.get('of', 'Spine2')]+(G[m['of']] if m.get('of') else T).apply(m['to']); k, w = two(P[s+'Arm'], w, np.linalg.norm(Fo-A), np.linalg.norm(Ha-Fo), pole); du, df = k-P[s+'Arm'], w-k
        else: du, df = (T.apply(m[k]) for k in ('up', 'fo'))
        bk = (0, 0, -1); G[s+'Arm'] = fr(Fo-A, bk, du, pole); g = fr(Ha-Fo, bk, df, pole if abs(u(df)@u(pole)) < .95 else T.apply((0, 1, 0))); G[s+'ForeArm'] = R.from_rotvec(u(df)*math.radians(m.get('tw', 0)*.5))*g
        hd = u(J[JI[s+'HandMiddle1']]-Ha)
        if 'hd' in m: ac = u(J[JI[s+'HandIndex1']]-J[JI[s+'HandPinky1']]); pm = np.cross(hd, ac); pm = pm if pm[1] < 0 else -pm; G[s+'Hand'] = fr(hd, pm, T.apply(m['hd']), T.apply(m['palm']))
        else: G[s+'Hand'] = R.from_rotvec(u(df)*math.radians(m.get('tw', 0)))*g*E(*m.get('wr', (0, 0, 0)))
    L = np.zeros((len(NAMES), 4)); L[:, 3] = 1
    for i, n in enumerate(NAMES):
        if n in G: L[i] = (G[NAMES[PAR[i]]].inv()*G[n] if PAR[i] >= 0 else G[n]).as_quat()
    return L, P['Hips']
def clip(T, fn, fps=30):
    n = int(T*fps)+1; A = []; h = []
    for i in range(n): l, p = pose(**fn(2*math.pi*i/(n-1), i/(n-1)*T)); A.append(l); h.append(p)
    A, h = np.array(A), np.array(h)
    for i in range(1, n): f = (A[i]*A[i-1]).sum(1) < 0; A[i][f] *= -1
    return A, h, 0
def keys(T, *k): t, v = zip(*k); c = CubicSpline(np.r_[t, T], np.r_[v, v[:1]], bc_type='periodic'); return lambda x: c(x % T)
def step(T, *k):
    def f(x):
        x %= T; K = list(k)+[(T, k[0][1])]
        for (a, va), (b, vb) in zip(K, K[1:]):
            if a <= x <= b: w = np.clip((x-(b-min(.7, b-a)))/min(.7, b-a), 0, 1); w = w*w*(3-2*w); return np.asarray(va, float)*(1-w)+np.asarray(vb, float)*w
    return f
S = math.sin
hang = lambda q, sw=0, out=.13, f=.24: dict(up=(q*out, -1, -.06+sw*.3), fo=(q*(.02-.04), -.96, f+sw), pole=(q*.55, 0, -1), tw=q*-18)
def base(a, w=0., br=1., look=(0, 0), knees=.012):
    b = S(a*3)*br; x = .028*w; return dict(hip=(x, -knees-.006*abs(w), -.005+.003*S(a)), hipr=E(3*w, 0, 2.6*w), sp=((-1*w, .4+.5*b, -1.6*w), (-1*w, 1+.7*b, -1.6*w), (0, -.8+.6*b, -.6*w)), neck=(look[0]*.35, 2+look[1]*.35, .4*w), head=(look[0]*.65, look[1]*.65, .6*w), sho=((0, 0, -3+1.1*b), (0, 0, 3-1.1*b)), feet=((.115, 0, .015-.02*min(w, 0), 11), (-.115, 0, -.01+.03*max(w, 0), -13)))
def mk(T, W, LK, fn):
    w = step(T, *W); l = step(T, *LK)
    def f(a, t): d = base(a, float(w(t)), 1, l(t)); d.update(fn(a, t)); return d
    return clip(T, f)
C = {}
def proc():
    C['idle_a'] = mk(10, [(0, .9), (5, -.8)], [(0, (0, 0)), (2.5, (22, 2)), (4.5, (-6, 4)), (6.5, (-26, 0)), (8.6, (0, 0))], lambda a, t: dict(arms=(hang(1, .02*S(a*2)), hang(-1, .02*S(a*2+1)))))
    hp = lambda q: dict(to=(q*.225, -.245, .02), pole=(q*1, .1, -.55), hd=(-q*.55, -.45, .7), palm=(-q*.8, -.3, -.4))
    C['idle_b'] = mk(9, [(0, -1.1), (6, .5)], [(0, (8, 2)), (2.8, (-20, 0)), (5, (15, -3)), (7.4, (5, 5))], lambda a, t: dict(arms=(hang(1, .015*S(a*2)), hp(-1))))
    cr = lambda a: (dict(to=(-.055, -.155+.004*S(a*3), .235), pole=(1, -.75, .15), hd=(-1, .12, .06), palm=(0, 0, -1)), dict(to=(.06, -.105+.004*S(a*3), .245), pole=(-1, -.75, .15), hd=(1, -.18, -.12), palm=(0, -.25, -1)))
    C['idle_c'] = mk(10, [(0, .8), (5.5, -.6)], [(0, (0, 2)), (3, (-24, 0)), (5.4, (12, 3)), (8, (25, 0))], lambda a, t: dict(arms=cr(a)))
    C['idle_d'] = mk(8, [(0, .15), (4, -.15)], [(0, (0, 0)), (2, (28, 0)), (4.5, (-28, 0)), (6.6, (0, 2))], lambda a, t: dict(arms=(dict(to=(.035, -.40, .245), pole=(1, 0, -.6), hd=(-.62, -.75, .1), palm=(-.1, -.2, -1)), dict(to=(-.035, -.385, .265), pole=(-1, 0, -.6), hd=(.62, -.75, .1), palm=(.1, -.2, -1))), feet=((.17, 0, 0, 16), (-.17, 0, 0, -16))))
    tx = lambda a, t: dict(to=(-.045+.003*S(a*5), -.135+.004*S(a*4), .30), pole=(-.8, -1, -.2), hd=(.42, .62, .55), palm=(.25, .45, -.8))
    C['text'] = mk(11, [(0, -.7), (6, .8)], [(0, (4, 27)), (4, (2, 29)), (6.4, (20, 4)), (8, (3, 27))], lambda a, t: dict(arms=(hang(1, .02*S(a*2)), tx(a, t)), sp=((0, 2, 0), (0, 4, 0), (0, 5, 0))))
    C['call'] = mk(10, [(0, .8), (4, -.8), (7, .2)], [(0, (10, 4)), (3, (-12, 9)), (5.5, (18, 2)), (8, (-4, 6))], lambda a, t: dict(arms=(dict(to=(.17+.05*S(a*3), -.20+.05*S(a*4), .24+.04*S(a*5)), pole=(1, -.8, -.3), hd=(-.3, .35+.3*S(a*4), .85), palm=(-.6, .75, .1)) , dict(to=(-.135, .02, .085), of='Head', pole=(-1, -.7, .25), hd=(.1, .72, -.62), palm=(1, .05, .2)))))
    C['film'] = mk(8, [(0, .4), (4, -.4)], [(0, (0, -1)), (3, (9, 0)), (5.5, (-8, 1))], lambda a, t: dict(arms=(dict(to=(.095, .13+.006*S(a*3), .40), pole=(1, -1, -.1), hd=(-.35, .85, .35), palm=(-.45, .1, -.85)), dict(to=(-.095, .13+.006*S(a*3), .40), pole=(-1, -1, -.1), hd=(.35, .85, .35), palm=(.45, .1, -.85)))))
    g1 = lambda T, *k: step(T, *k)
    a1 = g1(6, (0, (.17, -.22, .27)), (1.1, (.27, -.10, .33)), (2.0, (.16, -.17, .33)), (3.2, (.3, -.2, .24)), (4.2, (.2, -.06, .32)), (5.2, (.17, -.24, .25))); a2 = g1(6, (0, (-.18, -.26, .24)), (1.5, (-.24, -.14, .32)), (2.6, (-.17, -.2, .3)), (3.4, (-.33, -.16, .22)), (4.6, (-.18, -.24, .28)))
    ga = lambda q, p, o: dict(to=p, pole=(q*1, -.8, -.3), hd=(q*(-.35+.4*o), .3, .85), palm=(-q*(.6-.4*o), .75, .1))
    C['talk_a'] = mk(6, [(0, .6), (3, -.5)], [(0, (0, 0)), (1.2, (8, 5)), (2.4, (-7, -2)), (4, (4, 6)), (5, (0, 0))], lambda a, t: dict(arms=(ga(1, a1(t), .5+.5*S(a*2)), ga(-1, a2(t), .5+.5*S(a*2+.6)))))
    b2 = g1(7, (0, (-.18, -.22, .28)), (1.4, (-.12, .02, .34)), (1.9, (-.12, -.06, .36)), (2.4, (-.12, .02, .34)), (3.6, (-.3, -.12, .28)), (5.4, (-.18, -.24, .26)))
    C['talk_b'] = mk(7, [(0, -.8), (4, .6)], [(0, (4, 2)), (1.5, (-5, 6)), (3.2, (10, -2)), (5.4, (0, 5))], lambda a, t: dict(arms=(hang(1, .03*S(a*2), f=.4), ga(-1, b2(t), .4+.4*S(a*3)))))
    C['listen'] = mk(6, [(0, .7), (3, -.6)], [(0, (0, 0)), (1, (3, 9)), (1.5, (3, -1)), (2, (2, 8)), (3.4, (-8, 0)), (5, (-6, 6))], lambda a, t: dict(arms=(hang(1, .02*S(a*2)), hang(-1, .02*S(a*2+1)))))
    tr = lambda a: .006*S(a*17)
    C['handsup'] = mk(4, [(0, .2), (2, -.2)], [(0, (0, 4)), (1.5, (10, 2)), (3, (-9, 5))], lambda a, t: dict(arms=(dict(to=(.29+tr(a), .19, .13), pole=(1, -.6, -.2), hd=(.08, 1, .06), palm=(0, .05, 1)), dict(to=(-.29, .19+tr(a+1), .13), pole=(-1, -.6, -.2), hd=(-.08, 1, .06), palm=(0, .05, 1))), hip=(0, -.05, -.02), sp=((0, 3, 0), (0, 3, 0), (0, 2, 0))))
    C['cower'] = clip(4, lambda a, t: dict(hip=(.0+.004*S(a*9), -.52+.006*S(a*7), -.06), hipr=E(0, 24), sp=((0, 14, 0), (0, 15, 0), (0, 10, 0)), neck=(0, 12+2*S(a*5), 0), head=(5*S(a), 16, 0), feet=((.13, .0, .08, 12), (-.13, .0, -.10, -10)), fpitch=(0, 22), knee=((.28, 0, 1), (-.28, 0, 1)), arms=(dict(to=(.09, .12, .03+.004*S(a*13)), of='Head', pole=(.75, -.6, .7), hd=(-.7, .45, -.6), palm=(-.4, -.8, -.2)), dict(to=(-.09, .12, .03), of='Head', pole=(-.75, -.6, .7), hd=(.7, .45, -.6), palm=(.4, -.8, -.2)))))
    st = dict(hip=(0, -.455, -.02), feet=((.12, 0, .40, 9), (-.12, 0, .36, -9)), knee=((.1, .5, 1), (-.1, .5, 1)))
    ls = step(10, (0, (0, 2)), (2.4, (24, 0)), (5, (-22, 3)), (8, (6, 5)))
    kn = lambda q: dict(to=(q*.13, -.27, .33), pole=(q*1, -.35, -.5), hd=(-q*.15, -.35, 1), palm=(0, -1, -.25))
    C['sit'] = clip(10, lambda a, t: dict(st, hipr=E(0, -6), sp=((0, 5+.5*S(a*3), 0), (0, 6+.7*S(a*3), 0), (0, 3, 0)), neck=(ls(t)[0]*.35, 2, 0), head=(ls(t)[0]*.65, ls(t)[1], 0), arms=(kn(1), kn(-1))))
    C['sit_text'] = clip(9, lambda a, t: dict(st, hipr=E(0, -4), sp=((0, 9, 0), (0, 10+.7*S(a*3), 0), (0, 6, 0)), neck=(0, 12, 0), head=(3*S(a), 16+2*S(a*2), 0), arms=(kn(1), dict(tx(a, t), to=(-.04, -.17, .28)))))
    cup = step(9, (0, (-.12, -.2, .26)), (2.6, (-.045, .08, .16)), (4.0, (-.12, -.2, .26))); hy = step(9, (0, 0.), (2.6, 1.), (4.0, 0.))
    C['drink'] = mk(9, [(0, .8), (5.5, -.7)], [(0, (0, 0)), (2.7, (0, -12)), (4, (0, 2)), (6, (24, 0)), (8, (0, 0))], lambda a, t: dict(arms=(hang(1, .02*S(a*2)), dict(to=cup(t), pole=(-1, -.7, .1), hd=(.75, .1+.25*float(hy(t)), .62), palm=(.62, -.05, -.75)))))
    C['wave'] = mk(3, [(0, .4), (1.5, .3)], [(0, (4, -2)), (1.5, (-3, 0))], lambda a, t: dict(arms=(hang(1), dict(to=(-.33+.05*S(a*4), .22, .14), pole=(-1, -.8, -.1), hd=(-.1+.42*S(a*4), 1, .1), palm=(0, .05, 1)))))
    C['kneel'] = clip(6, lambda a, t: dict(hip=(0, -.40+.004*S(a*2), -.06), hipr=E(-14, 4), sp=((4, 3, 0), (4, 3+.6*S(a*2), 0), (0, 1, 0)), feet=((.13, 0, .27, 6), (-.12, .03, -.36, -8)), fpitch=(0, 52), knee=((.12, .3, 1), (-.22, -.5, 1)), arms=(hang(1), hang(-1))))
def fkpos(L):
    G = {}; P = {}
    for i, n in enumerate(NAMES):
        r = R.from_quat(L[i]); p = PAR[i]; G[i] = G[p]*r if p >= 0 else r; P[i] = P[p]+G[p].apply(J[i]-J[p]) if p >= 0 else J[i]
    return G, P
def over(L, hp, fn, sp=None):
    L = L.copy(); n = len(L)
    for f in range(n):
        a = 2*math.pi*f/(n-1)
        if sp:
            for k, e in sp.items(): L[f, JI[k]] = (R.from_quat(L[f, JI[k]])*E(*e)).as_quat()
        G, _ = fkpos(L[f]); T = G[JI['Spine2']]; l, _ = pose(arms=fn(a), neck=(0, 0, 0))
        for i, nme in enumerate(NAMES):
            if ('Arm' in nme or nme.endswith('Hand') or 'Shoulder' in nme) and fn(a)[0 if nme.startswith('Left') else 1].get('on', 1): L[f, i] = l[i]
    for i in range(1, n): q = (L[i]*L[i-1]).sum(1) < 0; L[i][q] *= -1
    return L, hp
def adduct(L, deg):
    L = L.copy(); q = {s: JI[s+'Arm'] for s in ('Left', 'Right')}
    for s, i in q.items(): z = -deg if s == 'Left' else deg; L[:, i] = (E(0, 0, z)*R.from_quat(L[:, i])).as_quat()
    return L
MO = dict(
 walk_a=('07_01', dict(loop=True, tmin=.95)), walk_b=('08_01', dict(loop=True, tmin=.9)), walk_c=('07_04', dict(loop=True, tmin=1.05)), walk_d=('17_08', dict(vmin=.8, loop=True, tmin=.95)), xwalk_e=('17_06', dict(vmin=.8, loop=True, tmin=.95)), xwalk_f=('91_31', dict(a=100, b=1500, vmin=.7, loop=True, tmin=.95)), brisk=('07_12', dict(loop=True, tmin=.8)),
 limp=('17_05', dict(loop=True, tmin=1.0)), jog=('16_35', dict(loop=True, tmin=.6)), run=('09_01', dict(loop=True, tmin=.55)), run_b=('16_36', dict(loop=True, tmin=.55)), crouch=('136_09', dict(a=100, b=900, loop=True, tmin=1.0)), jump=('16_01', dict()), dance_a=('60_08', dict(a=100, b=1400, loop=True, tmin=5)), dance_b=('55_02', dict(a=1, b=1500, loop=True, tmin=5)), punch=('141_14', dict(b=700)), laugh=('13_14', dict(a=60, b=1300, loop=True, tmin=3)))
if __name__ == '__main__':
    proc(); A = dict(C)
    for k, (c, o) in MO.items():
        if k[0] == 'x': continue
        try: A[k] = retarget(c, **o)
        except Exception as e: print('fail', k, c, repr(e)[:90]); continue
        print(k, c, round(len(A[k][0])/30, 2), 's speed', round(float(A[k][2]), 2), flush=True)
    for k in ('walk_a', 'walk_b', 'walk_c', 'walk_d', 'brisk'):
        if k in A: A[k] = (adduct(A[k][0], 5), *A[k][1:])
    if 'limp' in A: A['limp'] = (*over(A['limp'][0], A['limp'][1], lambda a: (dict(to=(-.02, -.21, .19), pole=(1, -.5, -.3), hd=(-.95, -.1, .1), palm=(0, 0, -1)), hang(-1, .05*S(a))), {'Spine1': (0, 9, 0), 'Spine2': (0, 9, 0)}), A['limp'][2])
    A['run_panic'] = (*over(A['run'][0], A['run'][1], lambda a: (dict(to=(.12, .16+.02*S(a*2), .10), pole=(1, -.35, .5), hd=(-.65, .6, -.45), palm=(-.5, -.75, -.1)), dict(to=(-.12, .16-.02*S(a*2), .10), pole=(-1, -.35, .5), hd=(.65, .6, -.45), palm=(.5, -.75, -.1))), {'Spine1': (0, 7, 0), 'Neck': (0, 8, 0)}), A['run'][2])
    b = Buf(); an = []; n = skeleton_nodes(J, PAR, NAMES, 0); fing = {i for i, x in enumerate(NAMES) if re.search(r'Hand\w', x)}
    for k, (L, hp, sp) in A.items():
        t = b.add((np.arange(len(L))/30).astype('float32'), 'SCALAR', mm=True); Sm, Ch = [], []
        for i in range(len(NAMES)):
            if i in fing: continue
            Sm.append(dict(input=t, output=b.add(L[:, i].astype('float32'), 'VEC4'), interpolation='LINEAR')); Ch.append(dict(sampler=len(Sm)-1, target=dict(node=i, path='rotation')))
        Sm.append(dict(input=t, output=b.add(hp.astype('float32'), 'VEC3'), interpolation='LINEAR')); Ch.append(dict(sampler=len(Sm)-1, target=dict(node=0, path='translation'))); an.append(dict(name=k, samplers=Sm, channels=Ch))
    ib = np.tile(np.eye(4, dtype='float32'), (len(J), 1, 1)); ib[:, 3, :3] = -J; pos = np.array([[0, 0, 0], [.001, 0, 0], [0, .001, 0]], 'float32')
    at = dict(POSITION=b.add(pos, 'VEC3', 34962, True), JOINTS_0=b.add(np.zeros((3, 4), 'uint16'), 'VEC4', 34962), WEIGHTS_0=b.add(np.tile(np.array([[1, 0, 0, 0]], 'float32'), (3, 1)), 'VEC4', 34962)); m = b.add(ib.reshape(-1, 16), 'MAT4'); N = len(n)
    save(H+'/city/game/assets/people/anims.glb', dict(nodes=n+[dict(name='Body', mesh=0, skin=0)], meshes=[dict(primitives=[dict(attributes=at)])], skins=[dict(joints=list(range(N)), inverseBindMatrices=m)], animations=an, scenes=[dict(nodes=[0, N])]), b); print(sorted(A))
