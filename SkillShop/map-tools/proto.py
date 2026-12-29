"""Widens the finished map to the east, clears every gem from it and adds Proto's Island. Run after world.py."""
import json, time
import numpy as np
import vox, island as isl, build, isles
from vox import b, smooth_noise, H
t0 = time.time()
old = np.load('../out/map.npz'); W, D, PROTO = 1424, 1024, 18
A = np.zeros((W, H, D), np.uint16); A[:1024] = old['A']
TOPS = np.zeros((W, D), np.int16); TOPS[:1024] = old['TOPS']
OWNER = np.full((W, D), -1, np.int8); OWNER[:1024] = old['OWNER']
for m in (vox, isl, build, isles): m.A, m.W, m.D, m.TOPS, m.OWNER = A, W, D, TOPS, OWNER
rng = np.random.default_rng(1800)
for m in (vox, isl, build, isles): m.rng = rng
from isles import cluster, GEM_META
from build import put, get, fill, level, bridge, blob, flora, pond, scatter, tree
print('gem panes taken off the old map', int((A >> 4 == 160).sum())); A[A >> 4 == 160] = 0
CX, CZ, CRYSTAL = 1225, 500, 255 << 4
isl.island(PROTO, CX, CZ, 150, 84, 62, 5, 1801, flat=60, edge=.07)
QUARTZ, LAMP, DARK, BRICK = b('quartz'), b('sealantern'), b('prismarine', 2), b('prismarine', 1)
inside = lambda x, z: 0 <= x < W and 0 <= z < D and OWNER[x, z] == PROTO
def at(a, q): return int(round(CX + np.cos(a) * q)), int(round(CZ + np.sin(a) * q))
def disc(x0, z0, r):
    for x in range(x0 - r, x0 + r + 1):
        for z in range(z0 - r, z0 + r + 1):
            q = np.hypot(x - x0, z - z0)
            if q <= r and inside(x, z): yield x, z, q
def pave(x, z, v):
    y = int(TOPS[x, z]); A[x, y, z] = v; A[x, y + 1:y + 5, z] = 0
def crystal(x0, z0, h, w, hues, lx=0, lz=0, y=None):
    """A leaning six-sided crystal, brighter toward its tip."""
    y = int(TOPS[x0, z0]) if y is None else y
    for j in range(-3, h):
        f = max(j, 0) / h; r = w * (1 if f < .55 else (1 - f) / .45) + .35; x1, z1 = x0 + lx * j, z0 + lz * j
        for x in range(int(x1 - w - 1), int(x1 + w + 2)):
            for z in range(int(z1 - w - 1), int(z1 + w + 2)):
                dx, dz = abs(x - x1), abs(z - z1); q = max(dx, dx * .5 + dz * .866)
                if q > r or get(x, y + j, z) and j > 0: continue
                put(x, y + j, z, LAMP if q < .8 and j % 5 == 2 else QUARTZ if q > r - .9 and (j + x) % 6 == 0 else b('sglass', hues[min(len(hues) - 1, int(f * len(hues)))]))

# ---- avenues, ring road and plaza
AV = [k * np.pi / 4 for k in range(8)]
level(CX, CZ, 42, 42, 86, 10)
for x, z, q in disc(CX, CZ, 128):
    a = np.arctan2(z - CZ, x - CX); k = round(a / (np.pi / 4)); off = abs(q * np.sin(a - k * np.pi / 4))
    if 40 < q < 112 + 14 * (k in (4, -4)) and off <= 3.2 or abs(q - 79) <= 2.7:
        edge = off > 2.3 if abs(q - 79) > 2.7 else abs(q - 79) > 1.9
        pave(x, z, b('quartz', 1) if edge else BRICK if (int(q) // 2 + int(off)) % 4 == 0 else b('stone', 6) if (x + z) % 3 else DARK)
P = 86
for x, z, q in disc(CX, CZ, 40):
    a = np.degrees(np.arctan2(z - CZ, x - CX)) % 45; off = q * np.sin(np.radians(min(a, 45 - a))); star = abs(a - 22.5) / 22.5
    A[x, P + 1:P + 12, z] = 0; TOPS[x, z] = P
    if 25 < q < 31 and off > 3.2:
        A[x, P - 3, z] = LAMP if (x * 7 + z * 5) % 13 == 0 else DARK; A[x, P - 2:P + 1, z] = b('water')
    else:
        A[x, P - 1, z] = b('stone')
        A[x, P, z] = LAMP if 37 < q <= 38 and a % 9 < 1.6 else b('quartz', 1) if q > 38 or 31 <= q < 32.2 or 24 < q <= 25 else DARK if off < 3.2 and int(q) % 3 == 0 else BRICK if q > 32 + 5 * star else b('stone', 6) if q > 25 else b('obsidian') if q < 14 and (x + z) % 2 else b('quartz')
for x, z, q in disc(CX, CZ, 21):
    y = P + (q <= 21) + (q <= 18)
    A[x, P + 1:y + 1, z] = b('quartz', 1) if q > 16.6 else b('obsidian') if (x + z) % 2 else b('quartz'); TOPS[x, z] = y

# ---- the Proto Spire: hollow, open on four sides
S, HUES = P + 2, [2, 2, 10, 10, 11, 3, 3, 9, 0]
for h in range(70):
    R = (12.5 + h * .16 if h < 14 else 14.7 * (1 - (h - 14) / 56) ** .82) + .2
    for x in range(CX - 16, CX + 17):
        for z in range(CZ - 16, CZ + 17):
            dx, dz = abs(x - CX), abs(z - CZ); q = max(dx, dx * .5 + dz * .866)
            if q > R: continue
            if q < R - 1.4 and h < 64: put(x, S + 1 + h, z, 0); continue
            if h < 8 - (min(dx, dz) > 2) * 2 and min(dx, dz) <= 3: put(x, S + 1 + h, z, 0); continue
            rib = min(abs(np.degrees(np.arctan2(z - CZ, x - CX)) % 60 - 30), 30) > 26.5
            put(x, S + 1 + h, z, QUARTZ if rib or h < 9 and min(dx, dz) == 4 else LAMP if (h * 7 + x * 3 + z * 5) % 41 == 0 else b('sglass', HUES[min(8, h // 8)]))
for h in range(12, 58):
    for s in range(3):
        a = h * .32 + s * 2.094; r = 6.5 * (1 - max(0, h - 20) / 50)
        put(int(round(CX + np.cos(a) * r)), S + h, int(round(CZ + np.sin(a) * r)), LAMP if h % 4 == 0 else b('sglass', [2, 3, 0][s]))
crystal(CX, CZ, 13, 2.2, [6, 2, 0], y=S + 16); crystal(CX, CZ, 1, 2.2, [2], y=S)
PROTOS = []
def proto(x, z, y=None):
    y = int(TOPS[x, z]) if y is None else y
    if get(x, y, z) and get(x, y + 1, z) == 0 and all((x - c[0]) ** 2 + (z - c[2]) ** 2 > 3 for c in PROTOS): put(x, y, z, LAMP); put(x, y + 1, z, CRYSTAL); PROTOS.append((x, y + 1, z))
for k in range(12):
    a = k * .5236 + .26; proto(*at(a, 9.4)); 
for k in range(6): proto(*at(k * 1.047 + .52, 5.4))
for k in range(8):
    a = AV[k] + np.pi / 8; x, z = at(a, 21); crystal(x, z, 15 + k * 5 % 13, 2.6, [[10, 2, 6], [11, 3, 0], [9, 3, 0], [2, 6, 0]][k % 4], np.cos(a) * .22, np.sin(a) * .22, P)
    x, z = at(a, 35); level(x, z, 1, 1, P, 0); crystal(x, z, 8, 1.6, [[3, 0], [6, 0]][k % 2]); proto(*at(a + .09, 35))
print(f'{time.time() - t0:.0f}s spire')

# ---- one garden for every gem: easy ones on the outer ring from the gate on, rare ones close to the spire
def garden(gem, x0, z0, r, a):
    hue, style = GEM_META[gem], gem % 4; y = int(np.median(TOPS[x0 - 6:x0 + 7, z0 - 6:z0 + 7])); level(x0, z0, r, r, y, 4)
    floor = lambda x, z: b('sclay', hue) if (x + z) % 2 else b('quartz') if hue in (15, 7, 12) else b('sclay', 0 if hue != 0 else 9)
    spots = [(x0, z0, 2.8, 10)]
    for k in range(6): spots.append((x0 + np.cos(k * 1.047) * r * .43, z0 + np.sin(k * 1.047) * r * .43, 2.3, 8))
    for k in range(12): spots.append((x0 + np.cos(k * .5236 + .26) * r * .76, z0 + np.sin(k * .5236 + .26) * r * .76, 2.1, 7))
    for x, z, q in disc(x0, z0, r):
        A[x, y + 1:y + 12, z] = 0
        n = y - round(5 * (1 - (q / r) ** 2)) if style == 0 else y + (q < r * .9) + (q < r * .62) + (q < r * .3) if style == 1 else y
        if n < y: A[x, n + 1:y + 1, z] = 0
        A[x, n - 2:n, z] = b('stone'); A[x, y:n + 1, z] = b('stone') if n > y else A[x, y:n + 1, z]
        rim = q > r - 1.5 or style == 1 and any(e - 1.1 < q < e for e in (r * .9, r * .62, r * .3))
        A[x, n, z] = b('quartz', 1) if rim else floor(x, z); TOPS[x, z] = n
        if style == 3 and r * .3 < q < r - 2 and min(abs(x - x0), abs(z - z0)) > 1 and all(np.hypot(x - s[0], z - s[1]) > 2.7 for s in spots):
            A[x, n - 1, z] = LAMP if rng.random() < .05 else DARK; A[x, n, z] = b('water')
            if rng.random() < .05: A[x, n + 1, z] = b('lily')
    for x, z, w, tall in spots: cluster(int(round(x)), int(round(z)), gem, w, tall)
    if style == 2:
        for k in range(12):
            t = k * .5236; x, z = int(round(x0 + np.cos(t) * (r - 2))), int(round(z0 + np.sin(t) * (r - 2)))
            A[x, y + 1:y + 9, z] = b('quartz', 2); put(x, y + 9, z, LAMP)
        for x, z, q in disc(x0, z0, r):
            if r - 3.2 < q < r - .8:
                put(x, y + 10, z, b('quartz', 1) if (x + z) % 5 else b('sglass', hue))
                if (x * 3 + z) % 7 == 0: put(x, y + 9, z, b('leaves', 4))
    for s in (-1, 1):
        t = a + s * .62; x, z = int(x0 + np.cos(t) * (r + 2)), int(z0 + np.sin(t) * (r + 2))
        if inside(x, z): crystal(x, z, int(rng.integers(13, 23)), 2.3, [hue, hue, 0], np.cos(t) * .2, np.sin(t) * .2)
    for k in range(8):
        t = k * np.pi / 4 + .39; x, z = int(round(x0 + np.cos(t) * (r + 1))), int(round(z0 + np.sin(t) * (r + 1)))
        if inside(x, z) and get(x, int(TOPS[x, z]) + 1, z) == 0:
            n = int(TOPS[x, z]); put(x, n + 1, z, b('quartz', 1)); put(x, n + 2, z, b('sglass', hue)); put(x, n + 3, z, LAMP)
for g in range(16):
    k = g % 8; a = np.pi + np.pi / 8 + (k // 2 + (0 if k % 2 == 0 else -1) - (k // 2) * 2 * (k % 2)) * np.pi / 4
    garden(g, *at(a, 106 if g < 8 else 59), 16 if g < 8 else 13, a)
print(f'{time.time() - t0:.0f}s gardens')

# Levelling the gardens cuts into the ring road.
for x, z, q in disc(CX, CZ, 82):
    if abs(q - 79) <= 2.7 and A[x, TOPS[x, z], z] >> 4 in (2, 3, 1): pave(x, z, b('quartz', 1) if abs(q - 79) > 1.9 else DARK if (x + z) % 4 == 0 else b('stone', 6))

# ---- ends of the avenues, arches, lamps
for k, a in enumerate(AV):
    ux, uz = np.cos(a), np.sin(a)
    if k != 4:
        x0, z0 = at(a, 117); y = int(TOPS[x0, z0]); level(x0, z0, 8, 8, y, 5)
        for x, z, q in disc(x0, z0, 9):
            A[x, y + 1:y + 6, z] = 0; A[x, y, z] = b('quartz', 1) if q > 7.6 else LAMP if 5 < q < 6 and (x + z) % 4 == 0 else BRICK if (x + z) % 2 else DARK
        big = at(a, 121); crystal(*big, 34 + k * 5 % 13, 4.2, [[10, 2, 6, 0], [11, 3, 9, 0], [2, 6, 0]][k % 3], ux * .12, uz * .12)
        for s in (-1, 1):
            crystal(int(big[0] - uz * 6 * s), int(big[1] + ux * 6 * s), 17 + 3 * s, 2.3, [[2, 6, 0], [3, 9, 0], [10, 2, 0]][k % 3], -uz * .3 * s, ux * .3 * s)
            proto(int(round(x0 - ux * 3 - uz * 5 * s)), int(round(z0 - uz * 3 + ux * 5 * s)))
    for q in (45, 90) + ((122,) if k == 4 else ()):
        x0, z0 = at(a, q); tall, hue = (15, 3) if q == 122 else (9, [2, 3, 10, 9][k % 4])
        for t in np.linspace(0, np.pi, 40):
            w, h = np.cos(t) * 5.4, np.sin(t) * tall
            for d in (-1, 0, 1) if q == 122 else (0, 1):
                x, z = int(round(x0 - uz * w + ux * d)), int(round(z0 + ux * w + uz * d)); y = int(TOPS[x0, z0])
                for e in (0, 1): put(x, int(round(y + h)) + e, z, b('sglass', hue) if h > tall * .8 or int(h) % 4 == 3 else QUARTZ)
        put(x0, y + tall - 1, z0, LAMP)
    for q in range(52, 112, 12):
        if abs(q - 79) < 6 or abs(q - 90) < 4: continue
        for s in (-1, 1):
            x, z = int(round(CX + ux * q - uz * 5 * s)), int(round(CZ + uz * q + ux * 5 * s)); y = int(TOPS[x, z])
            if A[x, y, z] >> 4 != 2: continue
            put(x, y, z, QUARTZ); A[x, y + 1:y + 4, z] = b('quartz', 2); put(x, y + 4, z, LAMP); put(x, y + 5, z, b('sglass', [2, 3, 10, 9][k % 4]))

# ---- wild ground between the gardens
grass = lambda x, z, r=3: A[x, TOPS[x, z], z] == b('grass') and (A[x - r:x + r + 1, TOPS[x, z] + 1:TOPS[x, z] + 9, z - r:z + r + 1] == 0).all() and (OWNER[x - 5:x + 6, z - 5:z + 6] == PROTO).all() \
    and not np.isin(A[x - r:x + r + 1, TOPS[x, z] - 1:TOPS[x, z] + 2, z - r:z + r + 1] >> 4, [1, 9, 155, 159, 168]).any()
for i, (a, q, rx, rz) in enumerate(((.12, 98, 9, 7), (1.75, 97, 8, 9), (3.4, 96, 9, 7), (4.55, 99, 8, 9), (.95, 124, 9, 7), (5.6, 124, 9, 7))): pond(*at(a, q), rx, rz, seed=1810 + i)
def blossom(x, z):
    if not grass(x, z, 2): return False
    y, h = int(TOPS[x, z]), int(rng.integers(6, 11)); c = [(6, 2), (6, 6), (2, 10), (10, 2)][rng.choice(4, p=[.4, .3, .15, .15])]
    lean = rng.integers(-1, 2, 2)
    for k in range(1, h + 1): put(x + int(lean[0] * k * .3), y + k, z + int(lean[1] * k * .3), b('log2', 1))
    x1, z1 = x + int(lean[0] * h * .3), z + int(lean[1] * h * .3)
    for dx, dy, dz, r in [(0, 1, 0, 2.9)] + [(*rng.integers([-4, -2, -4], [5, 2, 5]), 1.5 + rng.random() * 1.3) for _ in range(6)]:
        blob(x1 + dx, y + h + dy, z1 + dz, r, b('wool', c[0]), r * .7, keep=.4); blob(x1 + dx, y + h + dy + 1, z1 + dz, r, b('wool', c[1]), r * .6, keep=.5)
    for _ in range(9):
        dx, dz = rng.integers(-4, 5, 2); n = int(TOPS[x + dx, z + dz])
        if A[x + dx, n, z + dz] == b('grass') and get(x + dx, n + 1, z + dz) == 0: put(x + dx, n + 1, z + dz, b('carpet', c[0]))
def wild(x, z):
    if not grass(x, z, 2): return False
    q = np.hypot(x - CX, z - CZ); tier = int(np.clip(15 - (q - 42) / 6.5 + rng.integers(-3, 4), 0, 15))
    cluster(x, z, tier, 1.5 + rng.random() * .9, int(rng.integers(5, 9)))
    for _ in range(6):
        dx, dz = rng.integers(-2, 3, 2); n = int(TOPS[x + dx, z + dz])
        if get(x + dx, n + 1, z + dz) == 0: put(x + dx, n, z + dz, b('stone', 5) if rng.random() < .5 else DARK)
scatter(PROTO, wild, 480, seed=1822)
scatter(PROTO, blossom, 150, seed=1820)
scatter(PROTO, lambda x, z: grass(x, z) and tree(x, z, int(rng.choice([0, 2])), .9 + rng.random() * .4), 45, seed=1821)
def shard(x, z):
    if not grass(x, z, 2): return False
    c = [[10, 2, 0], [11, 3, 0], [2, 6, 0], [9, 3, 0]][rng.integers(4)]; crystal(x, z, int(rng.integers(6, 15)), 1 + rng.random(), c, rng.random() * .5 - .25, rng.random() * .5 - .25)
scatter(PROTO, shard, 70, seed=1823)
flora(PROTO, .3, .09, seed=1824)
for k in range(9):
    a = k * .698 + .2; q = next((q for q in range(170, 90, -1) if inside(*at(a, q))), None)
    for w in range(-1, 3):
        for j in range(-7, 2):
            x, z = int(round(CX + np.cos(a) * (q + j) - np.sin(a) * w)), int(round(CZ + np.sin(a) * (q + j) + np.cos(a) * w))
            if inside(x, z) and j < 0: y = int(TOPS[x, z]); A[x, y + 1:y + 3, z] = 0; A[x, y - 1, z] = DARK; A[x, y, z] = b('water')
            elif get(x, y, z) == 0: 
                for h in range(y, max(4, y - 46), -1):
                    if get(x, h, z): break
                    put(x, h, z, b('water', 8))
for k in range(18):
    a, q = k * 2.4 + .5, 62 + k * 5.2; x0, z0 = at(a, q); y0, r = int(118 + rng.integers(0, 26)), 3 + k % 4
    if not (8 < x0 < W - 9 and 8 < z0 < D - 9): continue
    for dx in range(-r, r + 1):
        for dz in range(-r, r + 1):
            t = 1 - np.hypot(dx, dz) / (r + .5)
            for j in range(int(t * r * 1.8) + 1 if t > 0 else 0): put(x0 + dx, y0 - j, z0 + dz, b('grass') if j == 0 else b('dirt') if j == 1 else b('stone', 5) if (dx + dz + j) % 3 else DARK)
    c = [[2, 6, 0], [11, 3, 0], [10, 2, 0]][k % 3]; crystal(x0, z0, 9 + k % 6, 1.9, c, y=y0)
print(f'{time.time() - t0:.0f}s wild ground')

# ---- bridge from the quarry
za = 500; xa = max(x for x in range(860, 1010) if (OWNER[x - 4:x + 1, za - 4:za + 5] == 3).all()) - 4; xb = next(x for x in range(1030, 1200) if (OWNER[x:x + 5, za - 4:za + 5] == PROTO).all()) + 4
ya, yb = int(TOPS[xa, za]), int(TOPS[xb, CZ]); print('bridge', xa, ya, xb, yb)
bridge((xa, ya, za), (xb, yb, CZ), width=3, deck=('quartz', 0), rail='dark_fence', sag=-7, lamps=16)
for i, x in enumerate(range(xa + 16, xb - 8, 22)):
    f = (x - xa) / (xb - xa); y = round(ya + (yb - ya) * f + np.sin(np.pi * f) * 7)
    for t in np.linspace(0, np.pi, 36):
        for d in (0, 1): put(x + d, int(round(y + np.sin(t) * 10)), int(round(za + np.cos(t) * 5.4)), QUARTZ if np.sin(t) < .6 else b('sglass', [2, 3, 10, 9][i % 4]))
    put(x, y + 9, za, LAMP)
isl.path([(836, 512), (xa, za)], 2, seed=1830, lamps=15)
for x in range(xb - 2, at(np.pi, 124)[0]):
    for o in range(-3, 4): pave(x, CZ + o, b('quartz', 1) if abs(o) == 3 else DARK if (x + o) % 3 == 0 else b('stone', 6))
np.savez_compressed('../out/full.npz', A=A, TOPS=TOPS, OWNER=OWNER)
ids, n = np.unique(A[A >> 4 == 160] & 15, return_counts=True); print('panes per gem', {GEM_META.index(int(i)): int(c) for i, c in zip(ids, n)}, 'proto crystals', len(PROTOS), int((A == CRYSTAL).sum()))
from render import render
render(A, '../out/proto.png', S=3, region=(1040, 310, 1424, 690)); print(f'{time.time() - t0:.0f}s done')
