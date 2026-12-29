"""The fourteen islands added in 2.7.0 and touch-ups on the older ones. Run after polish.py."""
import json, os, sys, time
import numpy as np
import vox, island as isl, build, isles
from vox import b, smooth_noise, H, B
t0 = time.time()
W, D = 1424, 1536
old = np.load('../out/final.npz')
A = np.zeros((W, H, D), np.uint16); A[:, :, :1024] = old['A']
TOPS = np.zeros((W, D), np.int16); TOPS[:, :1024] = old['TOPS']
OWNER = np.full((W, D), -1, np.int8); OWNER[:, :1024] = old['OWNER']
rng = np.random.default_rng(2700)
for m in (vox, isl, build, isles): m.A, m.W, m.D, m.TOPS, m.OWNER, m.rng = A, W, D, TOPS, OWNER, rng
from build import put, get, fill, level, blob, flora, pond, scatter, tree, tower, house, bridge, path
from isles import disc
say = lambda *m: print(f'{time.time() - t0:5.1f}s', *m, flush=True)
B.update(redstone_block=152, crystal=254, brownshroom=99, redshroom=100, sponge=19, coalblock=173, lit=124, lapis_block=22, snow_block=80, mossbrick=98)
CORAL, RIFT, CLOCK, HIVE, AUTUMN, TERRACE, MUSH, BONE, STORM, GLACIER, TEMPLE, BLOOD, CLOUD, MAW = range(19, 33)
NEW = range(19, 33)
C = {CORAL: (1225, 160), RIFT: (1225, 868), CLOCK: (120, 1150), HIVE: (355, 1150), AUTUMN: (590, 1150), TERRACE: (825, 1150), MUSH: (1060, 1150), BONE: (1295, 1150),
     STORM: (120, 1400), GLACIER: (355, 1400), TEMPLE: (590, 1400), BLOOD: (825, 1400), CLOUD: (1060, 1400), MAW: (1295, 1400)}
STONE, GRASS, DIRT, WATER, LAMP, GLOW, QUARTZ = b('stone'), b('grass'), b('dirt'), b('water'), b('sealantern'), b('glowstone'), b('quartz')
I, CACHE = isl.island, '/tmp/terrain27.npz'
if os.path.exists(CACHE):
    d = np.load(CACHE); A[:], TOPS[:], OWNER[:] = d['A'], d['T'], d['O']
else:
    I(CORAL, *C[CORAL], 100, 72, 46, 2, 3100, flat=60, soil=('sand', 'sandstone', 'stone'), edge=.12)
    I(RIFT, *C[RIFT], 108, 84, 58, 4, 3200, flat=40, soil=('stone', 'stone', 'stone'), edge=.12)
    I(CLOCK, *C[CLOCK], 74, 86, 48, 2, 3300, flat=50, soil=('stone', 'stone', 'stone'), edge=.1)
    I(HIVE, *C[HIVE], 76, 80, 44, 6, 3400, flat=22, edge=.18)
    I(AUTUMN, *C[AUTUMN], 86, 82, 44, 7, 3500, flat=16)
    I(TERRACE, *C[TERRACE], 86, 76, 44, 1, 3600, flat=70, edge=.12)
    I(MUSH, *C[MUSH], 82, 80, 50, 6, 3700, flat=18, soil=('mycelium', 'dirt', 'stone'))
    I(BONE, *C[BONE], 82, 78, 46, 5, 3800, flat=30, soil=('sand', 'sclay', 'sclay'))
    I(STORM, *C[STORM], 78, 88, 56, 5, 3900, flat=26, soil=('stone', 'stone', 'stone'), peak=[(76, 1368, 34, 48), (168, 1372, 30, 42), (74, 1438, 30, 40), (160, 1448, 32, 50), (120, 1340, 26, 34)])
    I(GLACIER, *C[GLACIER], 80, 86, 52, 5, 4000, flat=34, soil=('snow_block', 'pice', 'pice'))
    I(TEMPLE, *C[TEMPLE], 84, 80, 48, 6, 4100, flat=36)
    I(BLOOD, *C[BLOOD], 80, 82, 54, 6, 4200, flat=20, soil=('netherrack', 'netherrack', 'netherrack'))
    I(CLOUD, *C[CLOUD], 80, 100, 36, 3, 4300, flat=40, soil=('wool', 'wool', 'quartz'))
    I(MAW, *C[MAW], 86, 84, 66, 4, 4400, flat=30, soil=('endstone', 'endstone', 'endstone'))
    np.savez(CACHE, A=A, T=TOPS, O=OWNER)
say('terrain')
own = lambda i: list(zip(*(a.tolist() for a in np.nonzero(OWNER == i))))
ROAD = {}

def top(x, z, v, under=None):
    y = int(TOPS[x, z]); A[x, y, z] = v
    if under is not None: A[x, y - 2:y, z] = under
def clear(x, z, r=2, up=9):
    y = int(TOPS[x, z]); return (OWNER[x - r:x + r + 1, z - r:z + r + 1] == OWNER[x, z]).all() and not (A[x - r:x + r + 1, y + 1:y + up, z - r:z + r + 1] > 0).any()
def free(x, z, r=2, up=9): return clear(x, z, r, up) and not any((x + a, z + c) in ROAD for a in (-r, 0, r) for c in (-r, 0, r))
def at(i, a, q): return int(round(C[i][0] + np.cos(a) * q)), int(round(C[i][1] + np.sin(a) * q))
def pad(cx, cz, r, y, v, blend=5, up=26):
    """Round flat ground with a floor pattern v(x, z, q)."""
    for x, z, q in disc(cx, cz, r + blend):
        if OWNER[x, z] < 0: continue
        t = int(TOPS[x, z]); n = y if q <= r else round(y + (t - y) * (q - r) / (blend + 1)); under = A[x, t - 1, z] or STONE
        if n > t: A[x, t:n, z] = under
        A[x, n + 1:max(n, t) + up, z] = 0
        A[x, n, z] = v(x, z, q) if q <= r else A[x, t, z] if n <= t and A[x, t, z] else under; TOPS[x, z] = n
def spoke(i, x0, z0, x1, z1, mix, w=2, seed=1):
    """A walkable road from the coast inward: the ground is cut or raised so no step is higher than one block."""
    r = np.random.default_rng(seed); n = max(abs(x1 - x0), abs(z1 - z0)); y = float(TOPS[x0, z0]); alongx = abs(x1 - x0) >= abs(z1 - z0)
    for k in range(n + 1):
        x, z = round(x0 + (x1 - x0) * k / n), round(z0 + (z1 - z0) * k / n); t = int(np.median(TOPS[x - 1:x + 2, z - 1:z + 2])); y += np.clip(t - y, -.5, .5); h = int(round(y))
        for o in range(-w, w + 1):
            a, c = (x, z + o) if alongx else (x + o, z)
            if OWNER[a, c] != i: continue
            g = int(TOPS[a, c]); base = A[a, g - 1, c] or STONE
            if g < h: A[a, g:h, c] = base
            A[a, h + 1:h + 7, c] = 0; A[a, h, c] = b(*mix[r.integers(len(mix))]); TOPS[a, c] = h; ROAD[a, c] = True
def coast(i, axis, line, toward):
    """Last solid cell of island i on a line, a few blocks in from the edge."""
    cells = np.nonzero((OWNER[line - 3:line + 4, :] == i).all(0) if axis == 'z' else (OWNER[:, line - 3:line + 4] == i).all(1))[0]
    return int(cells.max() - 3 if toward > 0 else cells.min() + 3)
LAND = {}
def link(i, j, axis, deck, rail, mixes, inner=(30, 30)):
    """Bridge between two islands, i before j along the axis, with a road into each new one."""
    other = 1 if axis == 'x' else 0; k = 0 if axis == 'x' else 1
    ci, cj = np.array(C.get(i, OLD.get(i))), np.array(C.get(j, OLD.get(j)))
    mid = int(round((ci[other] + cj[other]) / 2)) if i in C and j in C else int(cj[other] if j in C else ci[other])
    pi, pj = coast(i, axis, mid, 1), coast(j, axis, mid, -1)
    p, q = ((pi, mid), (pj, mid)) if axis == 'x' else ((mid, pi), (mid, pj))
    for (x, z), i_ in ((p, i), (q, j)):
        if i_ in C: continue
        for a in range(x - 4, x + 5):
            for c in range(z - 9, z + 9):
                if OWNER[a, c] == i_:
                    col = A[a, TOPS[a, c] + 1:, c]; col[np.isin(col >> 4, [17, 18, 161, 162, 31, 37, 38, 78, 85, 89])] = 0
    for (x, z), i_, inn, s, mix in ((p, i, inner[0], -1, mixes[0]), (q, j, inner[1], 1, mixes[1])):
        if i_ not in C: continue
        end = (C[i_][0] + (-s) * inn, z) if axis == 'x' else (x, C[i_][1] + (-s) * inn)
        spoke(i_, x, z, *end, mix, seed=i * 40 + j)
        LAND.setdefault(i_, (x + 5 * s if axis == 'x' else x, z if axis == 'x' else z + 5 * s))
    bridge((p[0], int(TOPS[p]), p[1]), (q[0], int(TOPS[q]), q[1]), width=2, deck=deck, rail=rail, sag=-5, lamps=16)
OLD = {18: (1225, 500), 8: (566, 858), 6: (806, 812), 15: (108, 918)}
COB, SMOOTH, QZ, SANDY, DARKS, BRICKS = [('cobble', 0), ('gravel', 0), ('stone', 5)], [('stone', 6), ('sbrick', 0), ('stone', 5)], [('quartz', 0), ('quartz', 1), ('stone', 4)], [('sandstone', 2), ('sandstone', 0)], [('obsidian', 0), ('prismarine', 2)], [('sbrick', 0), ('sbrick', 2), ('mossy', 0), ('sbrick', 1)]
NB, PLANK, ICE = [('nbrick', 0), ('nbrick', 0), ('soulsand', 0)], [('planks', 1), ('planks', 5)], [('quartz', 0), ('stone', 4), ('pice', 0)]
MIX = {CORAL: SANDY, RIFT: DARKS, CLOCK: SMOOTH, HIVE: COB, AUTUMN: COB, TERRACE: SMOOTH, MUSH: COB, BONE: SANDY, STORM: SMOOTH, GLACIER: ICE, TEMPLE: BRICKS, BLOOD: NB, CLOUD: QZ, MAW: DARKS}
INNER = {CORAL: 58, RIFT: 24, CLOCK: 22, HIVE: 20, AUTUMN: 14, TERRACE: 14, MUSH: 24, BONE: 20, STORM: 22, GLACIER: 30, TEMPLE: 34, BLOOD: 24, CLOUD: 26, MAW: 40}
def join(i, j, axis, deck, rail='spruce_fence'): link(i, j, axis, deck, rail, (MIX.get(i), MIX.get(j)), (INNER.get(i), INNER.get(j)))
join(CORAL, 18, 'z', ('quartz', 0), 'dark_fence'); join(18, RIFT, 'z', ('quartz', 0), 'dark_fence')
join(15, CLOCK, 'z', ('planks', 5)); join(8, AUTUMN, 'z', ('planks', 1)); join(6, TERRACE, 'z', ('planks', 1)); join(RIFT, BONE, 'z', ('quartz', 0), 'dark_fence')
for i, j in ((CLOCK, HIVE), (HIVE, AUTUMN), (AUTUMN, TERRACE), (TERRACE, MUSH), (MUSH, BONE), (STORM, GLACIER), (GLACIER, TEMPLE), (TEMPLE, BLOOD), (BLOOD, CLOUD), (CLOUD, MAW)): join(i, j, 'x', ('planks', 1) if j < STORM else ('planks', 5))
for i, j in ((CLOCK, STORM), (HIVE, GLACIER), (AUTUMN, TEMPLE), (TERRACE, BLOOD), (MUSH, CLOUD), (BONE, MAW)): join(i, j, 'z', ('planks', 5), 'dark_fence')
say('bridges')
def leafy(x, z, trunk, colors, h, r, puffs=5, carpet=True, spread=3):
    """A tree whose crown is wool, for colors leaves do not come in."""
    y = int(TOPS[x, z]); lean = rng.integers(-1, 2, 2)
    for k in range(-1, h + 1): put(x + int(lean[0] * k * .25), y + k, z + int(lean[1] * k * .25), trunk)
    x1, z1 = x + int(lean[0] * h * .25), z + int(lean[1] * h * .25)
    for dx, dy, dz, q in [(0, 1, 0, r)] + [(*rng.integers([-spread, -2, -spread], [spread + 1, 2, spread + 1]), r * (.55 + rng.random() * .35)) for _ in range(puffs)]:
        blob(x1 + dx, y + h + dy, z1 + dz, q, colors[rng.integers(len(colors))], q * .72, keep=.35)
    if carpet:
        for _ in range(int(r * 4)):
            a, c = x + int(rng.integers(-4, 5)), z + int(rng.integers(-4, 5)); n = int(TOPS[a, c])
            if A[a, n, c] >> 4 in (2, 3, 87, 110) and get(a, n + 1, c) == 0: put(a, n + 1, c, b('carpet', colors[0] & 15))
def column(x, z, h, v, cap=None, base=None):
    y = int(TOPS[x, z]); fill(x, y + 1, z, x, y + h, z, v)
    if cap: put(x, y + h, z, cap)
    if base: put(x, y + 1, z, base)
def spire(x0, z0, h, w, pick, lx=0, lz=0, y=None):
    """A leaning six-sided shard. pick(f, edge, j) names the block."""
    y = int(TOPS[x0, z0]) if y is None else y
    for j in range(-3, h):
        f = max(j, 0) / h; r = w * (1 if f < .45 else (1 - f) / .55) + .35; x1, z1 = x0 + lx * j, z0 + lz * j
        for x in range(int(x1 - w - 1), int(x1 + w + 2)):
            for z in range(int(z1 - w - 1), int(z1 + w + 2)):
                dx, dz = abs(x - x1), abs(z - z1); q = max(dx, dx * .5 + dz * .866)
                if q <= r and (j < 0 or not get(x, y + j, z)): put(x, y + j, z, pick(f, q > r - .9, j))
def ring(cx, cy, cz, r0, r1, v, axis='y', thick=1, teeth=0, spokes=0):
    """A gear or hoop, lying (y) or standing across x or z."""
    for a in range(-int(r1) - 3, int(r1) + 4):
        for c in range(-int(r1) - 3, int(r1) + 4):
            q, t = np.hypot(a, c), np.degrees(np.arctan2(c, a)) % 360
            on = r0 <= q <= r1 or teeth and r1 < q <= r1 + 2 and t % (360 / teeth) < 180 / teeth or q < 1.6 and spokes or spokes and q < r0 and min(abs((t + 90 / spokes) % (180 / spokes) - 90 / spokes) * np.pi / 180 * q, 9) < .8
            if on:
                for k in range(thick):
                    p = (cx + a, cy + k, cz + c) if axis == 'y' else (cx + a, cy + c, cz + k) if axis == 'x' else (cx + k, cy + a, cz + c)
                    put(*p, v(q, t) if callable(v) else v)
exec(open('realm27_isles.py').read()); exec(open('realm27_isles2.py').read()); exec(open('realm27_touch.py').read())
names = ['coral', 'rift', 'clock', 'hive', 'autumn', 'terrace', 'mush', 'bone', 'storm', 'glacier', 'temple', 'blood', 'cloud', 'maw', 'touch']
only = sys.argv[1:]
for n in only or names: globals()[n](); say(n)
if only:
    from render import render
    for n in only:
        for k in ((1, 3, 4, 5, 7, DUNES) if n == 'touch' else (globals()[n.upper()],)): x, z = C[k]; r = 118 if n in ('coral', 'rift') else 104; render(A, f'/tmp/i_{n if n != "touch" else "old%d" % k}.png', S=4, region=(max(0, x - r), max(0, z - r), min(W, x + r), min(D, z + r)))
    sys.exit()
from mend import mend, lanterns, tidy
say(mend(A)); say(lanterns(A, TOPS, OWNER, [i for i in NEW if i not in (CORAL, HIVE, CLOUD)], rng), 'lanterns'); say(tidy(A))
np.savez('../out/final27.npz', A=A, TOPS=TOPS, OWNER=OWNER)
json.dump({'warp': {k: [int(v) for v in LAND[k]] for k in NEW}, 'boss': SPOTS}, open('../out/spots27.json', 'w'))
say('saved')
