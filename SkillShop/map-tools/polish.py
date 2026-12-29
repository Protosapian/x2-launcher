"""Last pass over the map. Gives the three emptied gem islands a landscape of their own and mends blocks that hang in the air. Run after proto.py."""
import time
import numpy as np
import vox, island as isl, build, isles
from vox import b, smooth_noise, H
t0 = time.time()
d = np.load('../out/full.npz'); A, TOPS, OWNER = d['A'], d['TOPS'], d['OWNER']; W, _, D = A.shape
rng = np.random.default_rng(2600)
for m in (vox, isl, build, isles): m.A, m.W, m.D, m.TOPS, m.OWNER, m.rng = A, W, D, TOPS, OWNER, rng
from build import put, get, fill, blob, flora, pond, scatter, tree, house, level
from isles import GEMS, GEODE, PRISM
say = lambda *m: print(f'{time.time() - t0:5.1f}s', *m, flush=True)
GRASS, DIRT, WATER, LAMP = b('grass'), b('dirt'), b('water'), b('sealantern')
own = lambda i: [(int(x), int(z)) for x, z in zip(*np.nonzero(OWNER == i))]
def top(x, z, v, under=None):
    y = int(TOPS[x, z]); A[x, y, z] = v
    if under is not None: A[x, y - 2:y, z] = under
def clear(x, z, r=2, up=9): y = int(TOPS[x, z]); return not (A[x - r:x + r + 1, y + 1:y + up, z - r:z + r + 1] > 0).any()

# ---- Gem Hollow: a drowned pit with a looters' camp around it
cx, cz, LAKE = 925, 335, 64
n, fine = smooth_noise((W, D), 16, 2601, 3), smooth_noise((W, D), 5, 2602, 2)
for x, z in own(GEMS):
    y, q = int(TOPS[x, z]), np.hypot(x - cx, z - cz)
    if A[x, y + 1, z] >> 4 in (95, 155): continue
    steep = max(abs(int(TOPS[min(W - 1, x + 1), z]) - y), abs(int(TOPS[x, z + 1]) - y)) if OWNER[x + 1, z] == GEMS and OWNER[x, z + 1] == GEMS else 0
    if y < LAKE:
        top(x, z, b('prismarine', 2) if fine[x, z] > .6 else b('prismarine', 0) if n[x, z] > .5 else b('clay') if fine[x, z] < .4 else b('gravel')); A[x, y + 1:LAKE + 1, z] = WATER
        if fine[x, z] > .66 and rng.random() < .25: A[x, y, z] = LAMP
    elif y <= LAKE + 2: top(x, z, b('gravel') if fine[x, z] > .5 else b('mossy'))
    elif q > 44 + (n[x, z] - .5) * 26 or n[x, z] > .56 and steep < 2: top(x, z, GRASS if fine[x, z] > .38 else b('dirt', 1), DIRT)
    else: top(x, z, b('mossy') if n[x, z] > .5 else b('stone', 5) if fine[x, z] > .55 else b('gravel') if fine[x, z] < .36 else b('stone'))
for a in (1.1, 3.9):
    # A stream runs down the terraces into the lake.
    for q in np.arange(46, 12, -.5):
        x0, z0 = cx + np.cos(a + np.sin(q * .15) * .12) * q, cz + np.sin(a + np.sin(q * .15) * .12) * q
        for dx in (0, 1):
            for dz in (0, 1):
                x, z = int(x0) + dx, int(z0) + dz; y = int(TOPS[x, z])
                if y >= LAKE and OWNER[x, z] == GEMS: A[x, y, z] = WATER; A[x, y - 1, z] = b('gravel')
trail = [(862, 372), (880, 362), (892, 344), (890, 322), (902, 300)]
for (xa, za), (xb, zb) in zip(trail, trail[1:]):
    for f in np.linspace(0, 1, 60):
        for dx in range(-2, 3):
            for dz in range(-2, 3):
                x, z = int(xa + (xb - xa) * f) + dx, int(za + (zb - za) * f) + dz
                if OWNER[x, z] == GEMS and TOPS[x, z] > LAKE and A[x, TOPS[x, z] + 1, z] == 0: top(x, z, DIRT)
isl.path(trail, 2, [('gravel', 0), ('cobble', 0), ('stone', 5)], seed=2603, lamps=11)
def tent(x, z, color, along):
    if not (OWNER[x - 4:x + 5, z - 4:z + 5] == GEMS).all(): return False
    level(x, z, 3, 3, int(TOPS[x, z]), 2, 'dirt'); y = int(TOPS[x, z]) + 1
    if (A[x - 3:x + 4, y:y + 5, z - 3:z + 4] >> 4 == 17).any(): return False
    for s in range(-3, 4):
        for k in range(-3, 4):
            h = 3 - abs(k); X, Z = (x + s, z + k) if along else (x + k, z + s)
            if h >= 0: put(X, y + h, Z, b('wool', color if (s + 3) % 3 else 0))
    for s in (-2, 1): X, Z = (x + s, z) if along else (x, z + s); put(X, y, Z, b('hay'))
camps = 0
for k in range(40):
    a, q = rng.random() * 6.28, rng.uniform(44, 55); x, z = int(cx + np.cos(a) * q), int(cz + np.sin(a) * q)
    if np.hypot(x - 868, z - 368) < 16 or not clear(x, z, 4, 6): continue
    if tent(x, z, [14, 12, 13, 1][camps % 4], camps % 2 == 0) is not False:
        camps += 1; y = int(TOPS[x + 5, z]) if OWNER[x + 5, z] == GEMS else 0
        if y and clear(x + 5, z, 0, 4): put(x + 5, y, z, b('netherrack')); put(x + 5, y + 1, z, b('fire'))
    if camps == 6: break
scatter(GEMS, lambda x, z: TOPS[x, z] > LAKE + 8 and clear(x, z) and tree(x, z, 1, .8 + rng.random() * .4), 34, seed=2604)
flora(GEMS, .3, .02, 2605); say('Gem Hollow', camps, 'camps')

# ---- Sunken Geodes: the split stones lie in a green valley
cx, cz = 942, 655; n, fine = smooth_noise((W, D), 14, 2611, 3), smooth_noise((W, D), 5, 2612, 2)
for x, z in own(GEODE):
    y = int(TOPS[x, z]); A[x, y, z] = b('stone') if A[x, y, z] == LAMP else A[x, y, z]
    highest = y
    while highest + 1 < H and A[x, highest + 1, z] and A[x, highest + 1, z] >> 4 not in (20, 95): highest += 1
    ids = A[x, highest, z] >> 4
    if ids in (1, 4, 48, 13, 168, 159) and np.hypot(x - cx, z - cz) > 19:
        A[x, highest, z] = GRASS if fine[x, z] > .34 else b('mossy') if n[x, z] > .45 else b('stone', 5)
        if A[x, highest, z] == GRASS: A[x, highest - 1, z] = DIRT if highest - 1 >= y - 1 else A[x, highest - 1, z]
        TOPS[x, z] = highest
low = min(int(TOPS[x, z]) for x, z in own(GEODE) if np.hypot(x - cx, z - cz) < 6)
for x, z in own(GEODE):
    if np.hypot(x - cx, z - cz) < 18 and TOPS[x, z] < low + 4: A[x, TOPS[x, z] + 1:low + 5, z] = WATER
pond(975, 690, 9, 7, seed=2613); pond(905, 680, 8, 6, seed=2614)
scatter(GEODE, lambda x, z: clear(x, z) and np.hypot(x - 906, z - 633) > 9 and tree(x, z, int(rng.choice([0, 0, 2, 5])), .9 + rng.random() * .5), 46, seed=2615)
flora(GEODE, .45, .05, 2616); say('Sunken Geodes')

# ---- Prismfall: groves of glass trees between the spires
cx, cz = 330, 84
for x, z in own(PRISM):
    y = int(TOPS[x, z])
    if A[x, y, z] == LAMP and np.hypot(x - cx, z - cz) > 27: A[x, y, z] = b('prismarine', 2)
def glass_tree(x, z):
    if np.hypot(x - cx, z - cz) < 30 or np.hypot(x - 378, z - 105) < 10 or (OWNER[x - 4:x + 5, z - 4:z + 5] != PRISM).any() or not clear(x, z, 4, 12): return False
    y, h, hue = int(TOPS[x, z]), int(rng.integers(5, 9)), [2, 10, 3, 6, 11][rng.integers(5)]
    for k in range(1, h + 1): put(x, y + k, z, b('quartz', 2))
    for k, r in enumerate((3, 3, 2, 1)):
        for dx in range(-r, r + 1):
            for dz in range(-r, r + 1):
                if dx * dx + dz * dz <= r * r + (rng.random() < .5) and not get(x + dx, y + h - 1 + k, z + dz): put(x + dx, y + h - 1 + k, z + dz, b('sglass', hue))
    put(x, y + h, z, LAMP); put(x, y, z, b('quartz'))
scatter(PRISM, glass_tree, 26, seed=2621); say('Prismfall')

# ---- mending
from mend import mend, lanterns
say('mended', mend(A))
say(lanterns(A, TOPS, OWNER, (GEMS, GEODE, PRISM), rng), 'lanterns')
np.savez_compressed('../out/final.npz', A=A, TOPS=TOPS, OWNER=OWNER); say('saved')
