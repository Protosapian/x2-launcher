import numpy as np, zipfile, os, sys, re
from scipy.spatial.transform import Rotation as R, Slerp
from glb import *
H = os.path.expanduser('~'); Z = zipfile.ZipFile(H+'/dl/assets/cmu-mocap-master.zip')
from human import NAMES, PAR
J = np.load(H+'/city/raw/m01_J.npy'); JI = {n: i for i, n in enumerate(NAMES)}
def bvh(cid):
    a, b = cid.split('_'); t = Z.read(f'cmu-mocap-master/data/{int(a):03d}/{cid}.bvh').decode().split('MOTION'); st = []; nodes = []; ch = 0
    for l in t[0].splitlines():
        p = l.split()
        if not p: continue
        if p[0] in ('ROOT', 'JOINT'): nodes.append(dict(n=p[1], p=st[-1] if st else -1)); st.append(len(nodes)-1)
        elif p[0] == 'End': st.append(-2)
        elif p[0] == 'OFFSET' and st[-1] >= 0: nodes[st[-1]]['o'] = np.array([float(x) for x in p[1:]])
        elif p[0] == 'CHANNELS': nodes[st[-1]].update(c=p[2:], i=ch); ch += int(p[1])
        elif p[0] == '}': st.pop()
    m = t[1].strip().splitlines(); dt = float(m[1].split()[-1]); d = np.array([[float(x) for x in l.split()] for l in m[2:] if l.strip()])
    G, Pn = {}, {}
    for k, n in enumerate(nodes):
        c = n['c'][-3:]; e = d[:, n['i']+len(n['c'])-3:n['i']+len(n['c'])]; r = R.from_euler(''.join(x[0] for x in c), e, degrees=True)
        if n['p'] < 0: G[k] = r; Pn[k] = d[:, n['i']:n['i']+3]
        else: G[k] = G[n['p']]*r; Pn[k] = Pn[n['p']]+G[n['p']].apply(np.tile(n['o'], (len(d), 1)))
    ix = {n['n']: k for k, n in enumerate(nodes)}
    return {n: G[k] for n, k in ix.items()}, {n: Pn[k] for n, k in ix.items()}, dt
MAPB = dict(Hips='Hips', Spine='LowerBack', Spine1='Spine', Spine2='Spine1', Neck='Neck1', Head='Head')
for s in ('Left', 'Right'):
    for b in ('Shoulder', 'Arm', 'ForeArm', 'Hand', 'UpLeg', 'Leg', 'Foot', 'ToeBase'): MAPB[s+b] = s+b
CHILD = {}
for s in ('Left', 'Right'): CHILD.update({s+'Arm': s+'ForeArm', s+'ForeArm': s+'Hand', s+'UpLeg': s+'Leg', s+'Leg': s+'Foot'})
def arc(a, b):
    a, b = a/np.linalg.norm(a), b/np.linalg.norm(b); c = np.cross(a, b); s = np.linalg.norm(c)
    return R.identity() if s < 1e-6 else R.from_rotvec(c/s*np.arctan2(s, a@b))
def finger_curl(n):
    m = re.match(r'(Left|Right)Hand(Index|Middle|Ring|Pinky|Thumb)(\d)', n)
    if not m: return None
    s = m[1]; ax = J[JI[s+'HandPinky1']]-J[JI[s+'HandIndex1']]; ax /= np.linalg.norm(ax); d = J[JI[s+'HandMiddle1']]-J[JI[s+'Hand']]
    if m[2] == 'Thumb': return R.from_rotvec(ax*0)
    dn = np.cross(ax, d); sg = 1 if dn[1] < 0 else -1
    return R.from_rotvec(ax*sg*(.35 if m[3] != '3' else .25))
SC = None
def retarget(cid, a=1, b=None, fps=30, loop=False, vmin=0, inplace=True, face=True, rev=False, tmin=None):
    G, P, dt = bvh(cid); st = max(1, round(1/fps/dt)); n = len(P['Hips']); b = b or n; ids = np.arange(max(a, 1), min(b, n), st)
    leg = P['LeftUpLeg'][0][1]-P['LeftFoot'][0][1]; k = (J[JI['LeftUpLeg']][1]-J[JI['LeftFoot']][1])/leg
    Gt = {}
    for t, s in MAPB.items():
        D = G[s][ids]*G[s][0].inv(); A = R.identity()
        if t in CHILD: A = arc(J[JI[CHILD[t]]]-J[JI[t]], P[MAPB[CHILD[t]]][0]-P[s][0])
        if t.endswith('Hand'):
            f = t.replace('Hand', 'ForeArm'); A = arc(J[JI[t]]-J[JI[f]], P[t][0]-P[f][0])
        Gt[t] = D*A
    hp = P['Hips'][ids]*k
    if face:
        f = Gt['Hips'].apply([0, 0, 1]).mean(0); disp = hp[-1]-hp[0]; disp[1] = 0
        if np.linalg.norm(disp) > .8 and loop: f = disp
        y = R.from_euler('y', -np.arctan2(f[0], f[2])); Gt = {t: y*g for t, g in Gt.items()}; hp = y.apply(hp)
    L = np.zeros((len(ids), len(NAMES), 4))
    for i, nme in enumerate(NAMES):
        if nme in Gt:
            p = NAMES[PAR[i]] if PAR[i] >= 0 else None
            L[:, i] = (Gt[p].inv()*Gt[nme] if p else Gt[nme]).as_quat()
        else: L[:, i] = (finger_curl(nme) or R.identity()).as_quat()
    foot = np.minimum(P['LeftToeBase'][ids][:, 1], P['RightToeBase'][ids][:, 1])*k
    hp = hp-np.array([hp[0][0], np.percentile(foot, 5)-J[JI['LeftToeBase']][1], hp[0][2]])
    speed = np.linalg.norm((hp[-1]-hp[0])[[0, 2]])/(len(ids)/fps)
    if loop: L, hp, speed = mkloop(L, hp, fps, tmin or .8, vmin)
    if inplace:
        t = np.linspace(0, 1, len(hp))[:, None]; d = hp[-1:]-hp[:1]; d[:, 1] = 0; hp = hp-t*d; hp[:, [0, 2]] -= hp[:, [0, 2]].mean(0)
    for j in range(len(NAMES)):
        for i in range(1, len(L)):
            if L[i, j]@L[i-1, j] < 0: L[i, j] *= -1
    if rev: L, hp = L[::-1], hp[::-1]
    return L, hp, speed
def mkloop(L, hp, fps, tmin, vmin=0):
    n = len(L); bl = 6; lo = int(tmin*fps); best = None; q = L[:, :26 if False else L.shape[1]]
    v = np.diff(hp, axis=0, append=hp[-1:])
    for i in range(bl, n-lo-1, 2):
        for j in range(i+lo, min(n-1, i+int(tmin*fps*(1.6 if tmin < 2 else 3)))):
            if np.linalg.norm((hp[j]-hp[i])[[0, 2]])*fps/(j-i) < vmin: continue
            d = (1-np.abs((q[i]*q[j]).sum(1))).sum()+abs(hp[i, 1]-hp[j, 1])*2+(1-np.abs((q[i-4]*q[j-4]).sum(1))).sum()
            if best is None or d < best[0]: best = (d, i, j)
    d, i, j = best; A, h = L[i:j+1].copy(), hp[i:j+1].copy(); m = len(A); sp = np.linalg.norm((h[-1]-h[0])[[0, 2]])/((m-1)/fps)
    off = h[-1]-h[0]; off[1] = 0
    for k in range(bl):
        w = (k+1)/(bl+1)*1.0; s = m-1-bl+1+k; src = i-bl+1+k
        a, b = A[s], L[src]; b = b*np.sign((a*b).sum(1, keepdims=True)); c = a*(1-w)+b*w if k < bl-1 else b; A[s] = c/np.linalg.norm(c, axis=1, keepdims=True); hh = hp[src]+off; h[s] = h[s]*(1-w)+hh*w if k < bl-1 else hh
    print('   loop', round(d, 3), i, j, 'len', round((m-1)/fps, 2), 'speed', round(sp, 2)); return A, h, sp
CLIPS = dict(
 idle_a=('137_28', dict(a=1, b=1400, loop=True, tmin=4)), idle_b=('137_23', dict(a=1, b=1400, loop=True, tmin=4)), idle_c=('141_20', dict(a=1, b=1600, loop=True, tmin=4)),
 walk_a=('07_01', dict(loop=True, tmin=.95)), walk_b=('91_29', dict(a=200, b=900, loop=True, tmin=.95)), walk_f=('91_31', dict(a=100, b=1500, vmin=.7, loop=True, tmin=.95)), walk_c=('91_23', dict(a=200, b=900, loop=True, tmin=.95)),
 jog=('16_35', dict(loop=True, tmin=.6)), run=('09_01', dict(loop=True, tmin=.55)), 
 crouch=('136_09', dict(a=100, b=900, loop=True, tmin=1.0)), jump=('16_01', dict()), phone=('79_36', dict()), wave=('141_16', dict()), dance_a=('60_08', dict(a=100, b=1400, loop=True, tmin=5)), dance_b=('55_02', dict(a=1, b=1500, loop=True, tmin=5)), punch=('141_14', dict(b=700)), talk=('18_09', dict()), scared=('79_73', dict()))
if __name__ == '__main__':
    b = Buf(); an = []; n = skeleton_nodes(J, PAR, NAMES, 0)
    for k, (c, o) in CLIPS.items():
        try: L, hp, sp = retarget(c, **o)
        except KeyError as e: print('missing', c, e); continue
        print(k, c, len(L)/30, 's speed', round(float(sp), 2), 'hip', hp[:, 1].min().round(2), hp[:, 1].max().round(2))
        t = b.add((np.arange(len(L))/30).astype('float32'), 'SCALAR', mm=True); S, C = [], []
        fing = [i for i, x in enumerate(NAMES) if re.search(r'Hand\w', x)]
        for i in range(len(NAMES)):
            if i in fing: continue
            S.append(dict(input=t, output=b.add(L[:, i].astype('float32'), 'VEC4'), interpolation='LINEAR')); C.append(dict(sampler=len(S)-1, target=dict(node=i, path='rotation')))
        S.append(dict(input=t, output=b.add(hp.astype('float32'), 'VEC3'), interpolation='LINEAR')); C.append(dict(sampler=len(S)-1, target=dict(node=0, path='translation')))
        an.append(dict(name=k, samplers=S, channels=C))
    ib = np.tile(np.eye(4, dtype='float32'), (len(J), 1, 1)); ib[:, 3, :3] = -J
    pos = np.array([[0, 0, 0], [.001, 0, 0], [0, .001, 0]], 'float32')
    at = dict(POSITION=b.add(pos, 'VEC3', 34962, True), JOINTS_0=b.add(np.zeros((3, 4), 'uint16'), 'VEC4', 34962), WEIGHTS_0=b.add(np.tile(np.array([[1, 0, 0, 0]], 'float32'), (3, 1)), 'VEC4', 34962))
    m = b.add(ib.reshape(-1, 16), 'MAT4'); N = len(n)
    save(H+'/city/game/assets/people/anims.glb', dict(nodes=n+[dict(name='Body', mesh=0, skin=0)], meshes=[dict(primitives=[dict(attributes=at)])], skins=[dict(joints=list(range(N)), inverseBindMatrices=m)], animations=an, scenes=[dict(nodes=[0, N])]), b)
