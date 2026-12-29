import json, sys, time
from build import *
import isles
from isles import GEMS, ACRES, FEN, DUNES, STAR, GEODE, PRISM

t0 = time.time()
def say(m): print(f'{time.time() - t0:6.1f}s {m}', flush=True)

HUB, FARM, WOOD, MINE, GRAVE, WEB, CINDER, VOID, FROST, HOME, ISLET = range(11)
island(HUB, 512, 512, 158, 80, 48, 5, 100, flat=78)
island(FARM, 238, 528, 88, 78, 34, 3, 200, flat=50, stretch=(1.1, 1))
island(WOOD, 318, 762, 108, 82, 42, 11, 300, flat=12, stretch=(1.1, 1))
island(MINE, 800, 520, 108, 80, 74, 5, 400, flat=20, peak=[(824, 520, 74, 46), (850, 562, 42, 26), (806, 468, 38, 24)], edge=.15, belly=.3, rocky=95)
island(GRAVE, 300, 270, 86, 80, 36, 7, 500, flat=14, soil=('grass', 'dirt', 'stone'))
island(WEB, 706, 246, 84, 80, 36, 6, 600, flat=8, peak=[(716, 236, 58, 46)], soil=('grass', 'dirt', 'stone'))
island(CINDER, 806, 812, 104, 78, 46, 9, 700, flat=24, soil=('netherrack', 'netherrack', 'netherrack'))
island(VOID, 520, 132, 74, 90, 50, 4, 800, flat=30, soil=('endstone', 'endstone', 'endstone'))
island(FROST, 566, 858, 90, 84, 44, 8, 900, flat=14, peak=[(580, 890, 52, 44)], rocky=112)
island(HOME, 112, 112, 26, 80, 16, 1, 1000, flat=20)
isles.shape()
ir = np.random.default_rng(55)
for i in range(46):
    x, z = ir.integers(60, 964, 2)
    r = int(ir.integers(7, 17))
    if (OWNER[x - r - 14:x + r + 14, z - r - 14:z + r + 14] >= 0).any() or np.hypot(x - 112, z - 112) < 90:
        continue
    island(ISLET, int(x), int(z), r, int(ir.integers(58, 118)), r + 6, 1, 2000 + i * 7)
say('terrain')

C = 512
SPOTS = {}
# ---- hub
castle_y = 88
level(C, 400, 40, 32, castle_y, 14)
castle(C, 400)
level(C, 512, 30, 30, 80, 6)
for x in range(C - 26, C + 27):
    for z in range(C - 26, C + 27):
        q = np.hypot(x - C, z - C)
        if q <= 25.5:
            ring = q > 23.5 or 14.5 < q < 16 or (abs(x - z) < 1 or abs(x + z - 2 * C) < 1)
            put(x, 80, z, b('stone', 6) if ring else (b('sbrick') if (x * 7 + z * 3) % 5 else b('stone', 5)))
fountain(C, C)
roads = [[(C, 486), (C, 452), (C, 430)], [(486, C), (430, 516), (372, 520), (352, 524)], [(538, C), (600, 508), (650, 516), (672, 518)],
         [(C, 538), (516, 590), (530, 640), (538, 672)], [(530, 494), (580, 440), (610, 410), (622, 392)], [(494, 494), (440, 440), (414, 408), (402, 396)],
         [(494, 530), (450, 580), (424, 612), (414, 626)], [(530, 530), (580, 580), (622, 616), (634, 626)],
         [(430, 516), (436, 470), (440, 440)], [(430, 516), (440, 560), (450, 580)], [(600, 508), (596, 470), (580, 440)], [(600, 508), (596, 552), (580, 580)],
         [(450, 580), (516, 590), (580, 580)]]
for i, r_ in enumerate(roads):
    path(r_, 3 if i < 8 else 2, seed=i, lamps=13)
say('roads')

def near_path(x, z, w):
    s = A[max(0, x - w):x + w + 1, :, max(0, z - w):z + w + 1]
    return bool(np.isin(s >> 4, [4, 98]).any() or (s == b('stone', 5)).any() and False)

plan = [(464, 494, 1, 11, 11, 2, 'spruce', ('sclay', 0), 'brick_stairs', 'tavern'), (464, 536, 1, 11, 9, 2, 'dark', ('sclay', 4), None, 'home'),
        (562, 490, 3, 11, 9, 2, 'spruce', ('sclay', 0), 'sbrick_stairs', 'smith'), (562, 534, 3, 11, 11, 2, 'dark', ('sclay', 8), 'brick_stairs', 'library'),
        (490, 562, 2, 9, 9, 2, 'oak', ('sclay', 0), 'dark_stairs', 'home'), (536, 562, 2, 11, 9, 2, 'spruce', ('sclay', 1), 'dark_stairs', 'home'),
        (400, 498, 0, 9, 9, 2, 'spruce', ('sclay', 0), None, 'home'), (384, 540, 2, 11, 9, 1, 'oak', ('planks', 0), 'spruce_stairs', 'home'),
        (412, 540, 2, 9, 9, 2, 'dark', ('sclay', 0), 'brick_stairs', 'home'), (420, 470, 1, 9, 11, 2, 'spruce', ('sclay', 8), None, 'home'),
        (620, 488, 0, 11, 9, 2, 'spruce', ('sclay', 0), 'dark_stairs', 'home'), (644, 494, 0, 9, 9, 1, 'dark', ('planks', 1), None, 'home'),
        (624, 536, 2, 9, 9, 2, 'oak', ('sclay', 4), 'brick_stairs', 'home'), (650, 540, 2, 9, 9, 2, 'spruce', ('sclay', 0), None, 'home'),
        (500, 618, 1, 9, 9, 2, 'dark', ('sclay', 0), 'brick_stairs', 'home'), (548, 612, 3, 9, 9, 2, 'spruce', ('sclay', 1), None, 'home'),
        (512, 650, 1, 9, 9, 1, 'oak', ('planks', 2), 'dark_stairs', 'home'), (424, 588, 1, 9, 9, 2, 'spruce', ('sclay', 0), 'dark_stairs', 'home'),
        (470, 610, 3, 9, 9, 1, 'spruce', ('planks', 1), None, 'home'), (608, 580, 0, 9, 9, 2, 'dark', ('sclay', 0), None, 'home'),
        (580, 610, 2, 9, 9, 1, 'oak', ('planks', 0), 'spruce_stairs', 'home'), (612, 452, 3, 9, 9, 2, 'spruce', ('sclay', 4), 'brick_stairs', 'home'),
        (404, 440, 1, 9, 9, 1, 'dark', ('planks', 5), None, 'home')]
for x, z, rot, w, d, fl, wood, wl, roof, kind in plan:
    house(x, z, {0: 0, 1: 3, 2: 2, 3: 1}[rot], w, d, fl, wood, wl, roof, kind=kind)
    if kind != 'home': SPOTS[kind] = (x, z)
for a, (x, z, rot) in enumerate([(496, 536, 2), (528, 536, 2), (487, 500, 3), (487, 524, 3), (537, 500, 1), (537, 524, 1), (500, 487, 0), (524, 487, 0), (487, 487, 0)]):
    stall(x, z, rot, [14, 11, 13, 4, 1, 10, 3, 5, 15][a])
tower(590, 398, 6, 34, roof='purple'); SPOTS['wizard'] = (590, 398)
tower(436, 404, 5, 24, roof='red'); SPOTS['tower'] = (436, 404)
pond(590, 640, 12, 9, seed=21); pond(396, 566, 12, 9, seed=22); pond(462, 646, 11, 9, seed=23)
STYLES = [('spruce', ('sclay', 0), 'brick_stairs'), ('spruce', ('sclay', 0), 'dark_stairs'), ('dark', ('sclay', 8), None), ('oak', ('sclay', 4), 'dark_stairs'), ('dark', ('sclay', 0), 'sbrick_stairs'), ('spruce', ('sclay', 1), None), ('oak', ('sclay', 0), 'brick_stairs')]
extra = 0
for r_ in roads:
    for (xa, za), (xb, zb) in zip(r_, r_[1:]):
        L = np.hypot(xb - xa, zb - za)
        for s_ in np.arange(6, L - 4, 5):
            for side in (1, -1):
                ux, uz = (xb - xa) / L, (zb - za) / L
                nx, nz = -uz * side, ux * side
                x, z = int(xa + ux * s_ + nx * 12), int(za + uz * s_ + nz * 12)
                if (OWNER[x - 11:x + 12, z - 11:z + 12] != HUB).any() or np.hypot(x - C, z - C) < 38:
                    continue
                t = int(TOPS[x, z])
                blk = A[x - 9:x + 10, t + 2:t + 14, z - 9:z + 10]
                gnd = np.take_along_axis(A[x - 6:x + 7, :, z - 6:z + 7], TOPS[x - 6:x + 7, z - 6:z + 7][:, None, :].astype(int), 1) >> 4
                if (blk > 0).any() or (gnd != 2).any():
                    continue
                rot = (3 if nx < 0 else 1) if abs(nx) > abs(nz) else (2 if nz > 0 else 0)
                wd, wl, rf = STYLES[rng.integers(len(STYLES))]
                house(x, z, rot, int(rng.choice([9, 11])), 9, int(rng.choice([1, 2, 2])), wd, wl, rf); extra += 1
say(f'town, {extra} extra houses')

# ---- farm
path([(322, 526), (280, 526), (238, 528), (190, 530)], 2, seed=20, lamps=13); path([(238, 488), (238, 528), (240, 580)], 2, seed=21, lamps=15)
field(248, 480, 282, 512, 'wheat'); field(196, 478, 230, 512, 'carrots'); field(248, 542, 282, 574, 'potatoes'); field(196, 542, 230, 574, 'wheat')
field(162, 500, 184, 520, 'pumpkin'); field(162, 542, 184, 566, 'melon'); field(292, 494, 312, 514, 'wheat')
house(300, 550, 2, 15, 11, 2, 'spruce', ('sclay', 14), 'sbrick_stairs', kind='home'); windmill(214, 460) if OWNER[214, 460] == FARM else None
windmill(262, 594); house(176, 482, 0, 9, 9, 1, 'oak', ('planks', 0), None)
for _ in range(26):
    x, z = int(rng.integers(160, 316)), int(rng.integers(460, 600))
    if OWNER[x, z] == FARM and A[x, TOPS[x, z], z] == b('grass') and A[x, TOPS[x, z] + 1, z] == 0:
        y = int(TOPS[x, z]); fill(x, y + 1, z, x + 1, y + 1, z + 1, b('hay')); put(x, y + 2, z, b('hay'))

# ---- forest
path([(404, 690), (380, 710), (340, 740), (318, 762), (270, 790), (240, 800)], 2, seed=30, lamps=17)
path([(318, 762), (330, 810), (350, 840)], 1, seed=31); path([(318, 762), (280, 730), (260, 700)], 1, seed=32)
pond(350, 795, 13, 10, seed=31)
def wood_kind(x, z):
    q = np.arctan2(z - 762, x - 318)
    return 5 if -2.2 < q < -.9 else 2 if -.9 <= q < .4 else 1 if .4 <= q < 1.9 else 0
tree(284, 772, 0, 3.4); SPOTS['eldertree'] = (284, 772)
tree(330, 700, 5, 2.3); tree(372, 800, 1, 1.8); tree(250, 740, 0, 2.2)
scatter(WOOD, lambda x, z: tree(x, z, wood_kind(x, z), 0.9 + rng.random() * .75), 620, seed=33)
house(306, 742, 0, 9, 9, 1, 'dark', ('planks', 1), None)
say('farm+forest')

# ---- mine: open shaft with a spiral ledge and a gallery ring on each level
mx, mz = 812, 520
path([(716, 520), (740, 520), (764, 520)], 3, seed=40, lamps=11)
LV = [(80, 'upper'), (62, 'mid'), (44, 'deep'), (24, 'crystal')]
ORES = {0: [('coal_ore', .10), ('iron_ore', .06)], 1: [('iron_ore', .07), ('gold_ore', .06), ('lapis_ore', .05)],
        2: [('redstone_ore', .08), ('diamond_ore', .05), ('gold_ore', .03)], 3: [('diamond_ore', .07), ('emerald_ore', .06), ('obsidian', .10)]}
def carve(cx, cy, cz, rx, ry, rz, seed):
    x0, x1, y0, y1, z0, z1 = cx - rx - 3, cx + rx + 4, max(4, cy - 1), min(H - 2, cy + ry + 4), cz - rz - 3, cz + rz + 4
    X, Y, Z = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1), np.arange(z0, z1), indexing='ij')
    n = smooth_noise(X.shape, 9, seed, 3)
    q = ((X - cx) / rx) ** 2 + ((Y - cy) / ry) ** 2 + ((Z - cz) / rz) ** 2 + (n - .5) * 1.0
    sub = A[x0:x1, y0:y1, z0:z1]
    depth = np.minimum(TOPS[x0:x1, z0:z1][:, None, :] - Y, 99)
    m = (q < 1) & (Y >= cy) & (depth > 4) & (OWNER[x0:x1, z0:z1][:, None, :] == MINE)
    sub[m] = 0
for i, (y, _) in enumerate(LV):
    for k in range(6):
        a = k * np.pi / 3 + i * .5
        R = 34 if i < 3 else 25
        carve(int(mx + np.cos(a) * R), y, int(mz + np.sin(a) * R), 17 - 3 * (i == 3), 11 + (k % 3) * 2 + 2 * (i == 3), 17 - 3 * (i == 3), 900 + i * 10 + k)
        for s in range(8, R, 4):
            carve(int(mx + np.cos(a) * s), y, int(mz + np.sin(a) * s), 5, 6, 5, 950 + i * 50 + k)
X, Z = np.meshgrid(np.arange(mx - 14, mx + 15), np.arange(mz - 14, mz + 15), indexing='ij')
dist = np.hypot(X - mx, Z - mz)
for y in range(24, 100):
    m = dist < 13.5 - max(0, y - 90)
    layer = A[mx - 14:mx + 15, y, mz - 14:mz + 15]; layer[m] = 0
A[mx - 14:mx + 15, 23, mz - 14:mz + 15][dist < 14] = b('stone', 6)
for k in range(int((80 - 24) * 6)):
    y = 80 - k / 6
    a = np.pi + k * .085
    for r in np.arange(9.5, 13.6, .5):
        for da in (0, .03, .06):
            x, z = int(round(mx + np.cos(a + da) * r)), int(round(mz + np.sin(a + da) * r))
            yy = int(y)
            fill(x, yy + 1, z, x, yy + 4, z, 0)
            put(x, yy, z, b('planks', 1) if y - yy < .5 else b('planks', 5))
    if k % 9 == 0:
        x, z = int(round(mx + np.cos(a) * 9)), int(round(mz + np.sin(a) * 9))
        if get(x, int(y) + 1, z) == 0:
            put(x, int(y), z, b('log', 1)); put(x, int(y) + 1, z, b('spruce_fence'))
            if k % 36 == 0: put(x, int(y) + 2, z, b('spruce_fence')); put(x, int(y) + 3, z, b('glowstone'))
for x in range(740, mx - 9):
    for o in range(-4, 5):
        hgt = 7 - (abs(o) > 2) - (abs(o) > 3)
        fill(x, 81, mz + o, x, 80 + hgt, mz + o, 0)
        put(x, 80, mz + o, b(*PATH[rng.integers(6)]) if abs(o) < 4 else b('cobble'))
        TOPS[x, mz + o] = 80 if x < 762 else TOPS[x, mz + o]
    if x > 752 and x % 7 == 0:
        for h in range(81, 87): put(x, h, mz - 4, b('log', 1)); put(x, h, mz + 4, b('log', 1))
        for o in range(-4, 5): put(x, 87, mz + o, b('log', 1 + 8))
        put(x, 86, mz, b('glowstone'))
    if abs(x) % 1 == 0 and x > 744: put(x, 81, mz - 2, b('rail', 1))
ow = OWNER[660:930, 390:650] == MINE
sub = A[660:930, :100, 390:650]
band = np.digitize(np.arange(100), [42, 60, 78])
air = sub == 0
exposed = np.zeros_like(air)
for ax in range(3):
    exposed |= np.roll(air, 1, ax) | np.roll(air, -1, ax)
veins = smooth_noise(sub.shape, 5, 77, 2)
rockm = (sub >> 4 == 1) & exposed & ow[:, None, :]
roll = rng.random(sub.shape)
which = rng.random(sub.shape)
for i in range(4):
    lvl = 3 - band
    ym = (lvl == i)[None, :, None]
    m = rockm & ym & (np.arange(100) < 92)[None, :, None] & (veins > .53) & (roll < .62)
    names, w = zip(*ORES[i]); cum = np.cumsum(w) / sum(w)
    pick = smooth_noise(sub.shape, 8, 300 + i, 1)
    pick = np.argsort(np.argsort(pick[m])) / max(1, m.sum()) if m.any() else np.zeros(0)
    vals = np.array([b(n) for n in names], np.uint16)[np.searchsorted(cum, pick).clip(0, len(names) - 1)]
    sub[m] = vals
    if i == 3:
        m2 = (sub >> 4 == 1) & exposed & ym & ow[:, None, :] & (veins < .44); sub[m2] = b('prismarine', 2)
    if i == 2:
        m2 = (sub >> 4 == 1) & exposed & ym & ow[:, None, :] & (veins < .42); sub[m2] = b('sclay', 9)
def cavern_floor(y, x, z):
    return get(x, y - 1, z) and get(x, y, z) == 0 and get(x, y + 1, z) == 0
for i, (y, _) in enumerate(LV):
    for _ in range(420):
        x, z = int(rng.integers(mx - 52, mx + 53)), int(rng.integers(mz - 52, mz + 53))
        if np.hypot(x - mx, z - mz) < 15 or not cavern_floor(y, x, z): continue
        q = rng.random()
        if i == 3 and q < .35:
            hue = [3, 10, 2, 9][rng.integers(4)]
            hgt = int(rng.integers(3, 9))
            for h in range(hgt):
                put(x + h // 3, y + h, z, b('sglass', hue))
                if h < hgt // 2: put(x + 1, y + h, z, b('sglass', hue)); put(x, y + h, z + 1, b('sglass', hue))
            put(x, y - 1, z, b('sealantern'))
        elif q < .5: put(x, y - 1, z, b('glowstone') if i < 2 else b('sealantern'))
        elif q < .72:
            for h in range(int(rng.integers(1, 4))): put(x, y + h, z, b('cobble'))
        elif q < .75 and i < 2: 
            for h in range(12):
                if get(x, y + h, z): break
                put(x, y + h, z, b('log', 1))
def light(x0, x1, y0, y1, z0, z1, own, gap, post, lamp):
    s = A[x0:x1, y0 - 1:y1 + 2, z0:z1]
    X, Y, Z = np.nonzero(~np.isin(s[:, :-2] >> 4, [0, 66, 85, 188, 44, 126]) & (s[:, 1:-1] == 0) & (s[:, 2:] == 0) & (OWNER[x0:x1, z0:z1] == own)[:, None, :])
    lit = np.argwhere(np.isin(s >> 4, [89, 169])).astype(np.int32)
    lit = lit if len(lit) else np.full((1, 3), -99, np.int32)
    for i in rng.permutation(len(X)):
        here = np.array([X[i], Y[i], Z[i]], np.int32)
        if ((lit - here) ** 2).sum(1).min() < gap * gap: continue
        x, y, z = int(X[i]) + x0, int(Y[i]) + y0 - 1, int(Z[i]) + z0
        if post and rng.random() < .55: put(x, y + 1, z, b('spruce_fence')); put(x, y + 2, z, b(lamp))
        else: put(x, y, z, b(lamp))
        lit = np.vstack([lit, here])
for i, (y, _) in enumerate(LV): light(mx - 62, mx + 63, y - 1, y + 4, mz - 62, mz + 63, MINE, 6, i < 2, 'glowstone' if i < 2 else 'sealantern')
n = 0
lit = np.argwhere(np.isin(A[mx - 62:mx + 63, 20:92, mz - 62:mz + 63] >> 4, [89, 169])).astype(np.int32)
roof = np.argwhere((A[mx - 62:mx + 63, 20:92, mz - 62:mz + 63] == 0) & (A[mx - 62:mx + 63, 21:93, mz - 62:mz + 63] >> 4 == 1) & (OWNER[mx - 62:mx + 63, mz - 62:mz + 63] == MINE)[:, None, :]).astype(np.int32)
for c in roof[rng.permutation(len(roof))]:
    if ((lit - c) ** 2).sum(1).min() < 49: continue
    put(int(c[0]) + mx - 62, int(c[1]) + 21, int(c[2]) + mz - 62, b('glowstone') if c[1] > 34 else b('sealantern')); lit = np.vstack([lit, c]); n += 1
say(f'{n} roof lights')
house(728, 502, 0, 9, 9, 1, 'spruce', ('planks', 1), None, kind='smith')
say('mine')

# ---- graveyard
gm = OWNER == GRAVE
gy = TOPS
gn = smooth_noise((W, D), 18, 71, 2)
for x, z in zip(*np.nonzero(gm)):
    if gn[x, z] > .56 and A[x, gy[x, z], z] == b('grass'): A[x, gy[x, z], z] = b('dirt', 2)
    elif gn[x, z] < .40 and A[x, gy[x, z], z] == b('grass'): A[x, gy[x, z], z] = b('mycelium')
path([(362, 338), (340, 316), (300, 290), (300, 250), (296, 222)], 2, seed=50, lamps=13); path([(300, 290), (260, 290), (236, 280)], 2, seed=51)
def crypt(x, z, w, d, hgt):
    y = int(TOPS[x, z]); level(x, z, w + 2, d + 2, y, 4)
    fill(x - w, y, z - d, x + w, y + hgt, z + d, b('sbrick'))
    fill(x - w + 1, y + 1, z - d + 1, x + w - 1, y + hgt - 1, z + d - 1, 0)
    for a in range(-w, w + 1):
        for c in range(-d, d + 1):
            for h in range(0, hgt + 1):
                if get(x + a, y + h, z + c) == b('sbrick') and rng.random() < .4: put(x + a, y + h, z + c, b('sbrick', [1, 2, 2][rng.integers(3)]))
    for a in (-w - 1, w + 1):
        for c in (-d - 1, d + 1):
            for h in range(hgt + 3): put(x + a, y + h, z + c, b('quartz', 2) if h < hgt + 2 else b('soulsand'))
            put(x + a, y + hgt + 3, z + c, b('sealantern'))
    k = 0
    while w + 1 - k > 0:
        for c in range(-d - 1, d + 2):
            put(x - w - 1 + k, y + hgt + 1 + k, z + c, b('sbrick_stairs', 0)); put(x + w + 1 - k, y + hgt + 1 + k, z + c, b('sbrick_stairs', 1))
            if abs(c) == d:
                for a in range(-w + k, w - k + 1): put(x + a, y + hgt + 1 + k, z + c, b('sbrick', 3))
        k += 1
    for c in range(-d - 1, d + 2): put(x, y + hgt + 1 + k, z + c, b('sbrick', 3))
    fill(x - 1, y + 1, z + d, x + 1, y + 3, z + d, 0)
    for a in (-w + 2, w - 2):
        for c in range(-d + 3, d - 2, 5):
            fill(x + a - 1, y + 1, z + c - 1, x + a, y + 1, z + c + 1, b('quartz', 1)); put(x + a, y + 2, z + c, b('slab', 7))
        for c in range(-d + 2, d - 1, 4): put(x + a, y + hgt, z + c, b('glowstone')); put(x + (w - 1) * np.sign(a), y + 3, z + c, b('glowstone'))
    put(x, y, z, b('glowstone'))
    for c in range(-d + 3, d - 1, 5): put(x, y + hgt, z + c, b('glowstone'))
    for a in range(-w + 3, w - 2, 4): put(x + a, y + 4, z - d + 1, b('glowstone'))
crypt(296, 208, 14, 12, 12); SPOTS['mausoleum'] = (296, 208)
for x, z in ((236, 268), (262, 318), (346, 262), (256, 240), (340, 300), (312, 334)): crypt(x, z, 4, 5, 5)
def grave(x, z):
    y = int(TOPS[x, z])
    if A[x, y, z] >> 4 not in (2, 3, 110) or A[x - 2:x + 3, y + 1:y + 5, z - 1:z + 4].any(): return False
    put(x, y + 1, z, b('sbrick', int(rng.integers(0, 3)))); put(x, y + 2, z, b('slab', 5) if rng.random() < .5 else b('sbrick_stairs', 2))
    fill(x, y, z + 1, x, y, z + 2, b('dirt', 1)); put(x, y + 1, z + 2, b('flower', 0) if rng.random() < .2 else 0)
scatter(GRAVE, grave, 170, lambda x, z: x % 5 == 0 and z % 6 == 0, seed=52)
def dead(x, z):
    y = int(TOPS[x, z])
    if A[x, y, z] >> 4 not in (2, 3, 110) or A[x - 3:x + 4, y + 1:y + 8, z - 3:z + 4].any(): return False
    h = int(rng.integers(6, 12))
    for k in range(1, h): put(x + (k > h * .6), y + k, z, b('log2', 1))
    for _ in range(4):
        dx, dz = rng.integers(-1, 2, 2); s = int(rng.integers(h // 2, h))
        for j in range(1, 5): put(x + (s > h * .6) + dx * j, y + s + j // 2, z + dz * j, b('log2', 13))
scatter(GRAVE, dead, 60, seed=53)

# ---- spider isle
wn = smooth_noise((W, D), 14, 81, 2)
for x, z in zip(*np.nonzero(OWNER == WEB)):
    y = TOPS[x, z]
    if A[x, y, z] == b('grass') and wn[x, z] > .5: A[x, y, z] = b('dirt', 2) if wn[x, z] < .6 else b('gravel')
path([(644, 336), (660, 310), (690, 290), (704, 276)], 2, seed=60, lamps=19)
def cocoon(x, z):
    y = int(TOPS[x, z])
    if A[x - 2:x + 3, y + 1:y + 8, z - 2:z + 3].any(): return False
    blob(x, y + 2, z, 1.8, b('wool', 0), 2.8); put(x, y + 6, z, b('web'))
scatter(WEB, dead, 55, seed=61); scatter(WEB, cocoon, 45, seed=62)
for _ in range(900):
    x, z = int(rng.integers(622, 790)), int(rng.integers(162, 330))
    if OWNER[x, z] != WEB: continue
    for h in range(int(TOPS[x, z]) + 10, int(TOPS[x, z]), -1):
        if get(x, h, z) == 0 and any(get(x + a, h, z + c) >> 4 == 162 for a, c in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            put(x, h, z, b('web')); break
qx, qz = 716, 236; qy = int(TOPS[qx, qz]) - 14
for x in range(qx - 24, qx + 25):
    for z in range(qz - 24, qz + 25):
        q = np.hypot(x - qx, z - qz)
        if q < 22:
            fill(x, qy + 1, z, x, H - 3, z, 0); TOPS[x, z] = qy
            put(x, qy, z, b('dirt', 2) if rng.random() < .6 else b('mossy') if rng.random() < .7 else b('wool', 0))
            if q > 19 and rng.random() < .35: put(x, qy + 1, z, b('web'))
for k in range(9):
    a = k * .698; x, z = int(qx + np.cos(a) * 21), int(qz + np.sin(a) * 21)
    for h in range(18): fill(int(x - np.cos(a) * h * h / 26), qy - 4 + h, int(z - np.sin(a) * h * h / 26), int(x - np.cos(a) * h * h / 26) + 1, qy - 4 + h, int(z - np.sin(a) * h * h / 26) + 1, b('stone', 5) if h < 14 else b('wool', 0))
for s in np.linspace(0, 1, 120):
    x, z = int(704 + 4 * s), int(280 - 26 * s); y = int(TOPS[704, 280] + (qy - TOPS[704, 280]) * s)
    for o in range(-2, 3): fill(x + o, y + 1, z, x + o, y + 6, z, 0); put(x + o, y, z, b('cobble') if rng.random() < .5 else b('mossy')); put(x + o, y - 1, z, b('stone'))
SPOTS['brood'] = (qx, qz)

# ---- cinder
for x, z in zip(*np.nonzero(OWNER == CINDER)):
    y = TOPS[x, z]; n = wn[(x * 1) % W, z]
    if n > .62: A[x, y, z] = b('soulsand')
    elif n < .40: A[x, y, z] = b('hclay') if n > .35 else b('coal_block')
ln = smooth_noise((W, D), 34, 91, 2)
for x, z in zip(*np.nonzero((OWNER == CINDER) & (np.abs(ln - .5) < .014))):
    if np.hypot(x - 806, z - 812) > 34:
        y = TOPS[x, z]; A[x, y, z] = b('lava'); A[x, y - 1, z] = b('obsidian')
path([(706, 718), (730, 738), (764, 772), (790, 800)], 2, [('nbrick', 0), ('nbrick', 0), ('coal_block', 0), ('netherrack', 0)], seed=70)
ky = int(TOPS[806, 820]); level(806, 820, 34, 30, ky, 9, 'nbrick', 'netherrack')
def nb(): return b('nbrick') if rng.random() < .85 else b('coal_block')
for a in (-30, 30):
    for c in (-26, 26): tower(806 + a, 820 + c, 6, 30, ky, nb, roof='red')
for (xa, za, xb, zb) in ((776, 794, 836, 794), (776, 846, 836, 846), (776, 794, 776, 846), (836, 794, 836, 846)):
    n = max(abs(xb - xa), abs(zb - za))
    for k in range(n + 1):
        x, z = xa + (xb - xa) * k // n, za + (zb - za) * k // n
        fill(x - 1, ky, z - 1, x + 1, ky + 13, z + 1, b('nbrick'))
        if k % 3: put(x, ky + 14, z, b('nbrick_fence'))
        if k % 8 == 4: fill(x - 1, ky + 5, z - 1, x + 1, ky + 9, z + 1, b('nbrick_fence')); 
fill(801, ky + 1, 792, 811, ky + 9, 796, 0)
for a in range(-26, 27):
    for c in range(-22, 23):
        q = np.hypot(a, c)
        if q < 5: put(806 + a, ky, 820 + c, b('coal_block'))
        elif 17 < q < 20: put(806 + a, ky, 820 + c, b('lava') if (int(np.degrees(np.arctan2(c, a))) // 15) % 3 else b('nbrick'))
for a in range(8):
    x, z = int(806 + np.cos(a * .785 + .39) * 23), int(820 + np.sin(a * .785 + .39) * 19)
    fill(x, ky + 1, z, x + 1, ky + 9, z + 1, b('nbrick')); fill(x, ky + 10, z, x + 1, ky + 10, z + 1, b('netherrack')); fill(x, ky + 11, z, x + 1, ky + 11, z + 1, b('fire'))
def spike(x, z):
    y = int(TOPS[x, z])
    if np.hypot(x - 806, z - 820) < 48 or A[x, y, z] >> 4 == 11: return False
    h, r = int(rng.integers(5, 17)), rng.random() * 1.6 + 1.2
    for k in range(h):
        q = r * (1 - k / h) + .3
        for dx in range(-3, 4):
            for dz in range(-3, 4):
                if np.hypot(dx, dz) <= q: put(x + dx + k // 5, y + k, z + dz, b('coal_block') if rng.random() < .3 else b('netherrack') if rng.random() < .6 else b('nbrick'))
    if rng.random() < .4: put(x + h // 5, y + h, z, b('glowstone'))
scatter(CINDER, spike, 95, seed=71); SPOTS['cinder'] = (806, 820)

# ---- void
vy = int(TOPS[520, 132])
for a in range(-30, 31):
    for c in range(-30, 31):
        q = np.hypot(a, c)
        if q < 29:
            fill(520 + a, vy + 1, 132 + c, 520 + a, vy + 20, 132 + c, 0)
            put(520 + a, vy, 132 + c, b('obsidian') if int(q) in (8, 18, 27) else b('sclay', 10) if (int(np.degrees(np.arctan2(c, a)) + 360) // 30) % 2 else b('endstone')); TOPS[520 + a, 132 + c] = vy
for k in range(10):
    a = k * .628; x, z = int(520 + np.cos(a) * 36), int(132 + np.sin(a) * 36); h = 16 + (k * 7) % 22
    for dx in range(-3, 4):
        for dz in range(-3, 4):
            if np.hypot(dx, dz) < 3.2: fill(x + dx, int(TOPS[x, z]) - 3, z + dz, x + dx, vy + h - int(np.hypot(dx, dz)), z + dz, b('obsidian'))
    put(x, vy + h + 1, z, b('sealantern')); fill(x, vy + h + 2, z, x, vy + h + 5, z, b('sglass', 10))
def shard(x, z):
    y = int(TOPS[x, z])
    if np.hypot(x - 520, z - 132) < 44: return False
    for h in range(int(rng.integers(3, 9))): put(x + h // 3, y + h, z, b('sglass', 10 if h % 3 else 2))
scatter(VOID, shard, 60, seed=81); SPOTS['void'] = (520, 132)

# ---- frost
pond(540, 832, 16, 12, seed=41)
for x, z in zip(*np.nonzero(OWNER == FROST)):
    y = TOPS[x, z]
    if A[x, y, z] == b('grass') or (A[x, y, z] >> 4 == 1): A[x, y, z] = b('snow') and 80 << 4; A[x, y - 1, z] = 80 << 4 if y > 96 else A[x, y - 1, z]
    if A[x, y, z] == b('water'): A[x, y, z] = b('ice')
def fir(x, z):
    y = int(TOPS[x, z])
    if A[x, y, z] != 80 << 4 or y > 112 or A[x - 1:x + 2, y + 1:y + 8, z - 1:z + 2].any(): return False
    tree(x, z, 1, .8 + rng.random() * .6, y); put(x, y, z, b('dirt'))
scatter(FROST, fir, 190, seed=91)
def ice(x, z):
    y = int(TOPS[x, z])
    if A[x - 2:x + 3, y + 1:y + 6, z - 2:z + 3].any(): return False
    h = int(rng.integers(4, 13))
    for k in range(h):
        q = 2.1 * (1 - k / h)
        for dx in range(-2, 3):
            for dz in range(-2, 3):
                if np.hypot(dx, dz) <= q: put(x + dx, y + k, z + dz, b('pice'))
scatter(FROST, ice, 42, seed=92)
house(548, 796, 0, 9, 9, 1, 'spruce', ('planks', 1), None)
A[534:606, :, 770:940]
s = A[470:665, :, 765:950]; o = OWNER[470:665, 765:950] == FROST
cover = (s[:, :-1] >> 4 == 18) & (s[:, 1:] == 0)
s[:, 1:][cover & o[:, None, :]] = b('snow')

for part in (isles.gems, isles.acres, isles.fen, isles.dunes, isles.star, isles.geode, isles.prism): part(SPOTS)
say('new isles')

# ---- links
def edge(idx, x, z, tx, tz):
    n = int(np.hypot(tx - x, tz - z)); last = (x, z)
    for k in range(n):
        px, pz = int(x + (tx - x) * k / n), int(z + (tz - z) * k / n)
        if (OWNER[px - 4:px + 5, pz - 4:pz + 5] == idx).all(): last = (px, pz)
    return last
PAVED = (HUB, FARM, WOOD, MINE, GRAVE, WEB, ACRES, FEN)
def link(i, a, j, c, **kw):
    p = edge(i, *a, *c); q = edge(j, *c, *a)
    n = np.hypot(q[0] - p[0], q[1] - p[1]) or 1
    ux, uz = (q[0] - p[0]) / n, (q[1] - p[1]) / n
    p = (int(p[0] - ux * 4), int(p[1] - uz * 4)); q = (int(q[0] + ux * 4), int(q[1] + uz * 4))
    bridge((int(p[0]), int(TOPS[p]), int(p[1])), (int(q[0]), int(TOPS[q]), int(q[1])), **kw)
    # Roads were laid before the bridges, so both ends are joined up here.
    if i in PAVED: path([p, a], 2, seed=p[0])
    if j in PAVED: path([q, c], 2, seed=q[0])
    print('bridge', p, q)
link(HUB, (352, 524), FARM, (322, 526)); link(HUB, (672, 518), MINE, (716, 520)); link(HUB, (414, 626), WOOD, (400, 694))
link(HUB, (430, 432), GRAVE, (362, 338)); link(HUB, (596, 424), WEB, (690, 290))
link(HUB, (634, 626), CINDER, (746, 764), deck=('nbrick', 0), rail='nbrick_fence', sag=6); link(HUB, (538, 660), FROST, (556, 790), sag=5)
link(HUB, (512, 360), VOID, (520, 190), deck=('obsidian', 0), rail='dark_fence', sag=-4)
link(MINE, (840, 440), GEMS, (870, 370), sag=2); link(FARM, (190, 590), ACRES, (146, 662)); link(GRAVE, (236, 282), FEN, (146, 318)); link(WEB, (760, 220), DUNES, (868, 150)); link(WOOD, (236, 812), STAR, (150, 890), deck=('quartz', 0), rail='dark_fence', sag=-3)
link(MINE, (872, 580), GEODE, (904, 632), sag=1); link(VOID, (474, 122), PRISM, (384, 108), deck=('quartz', 0), rail='dark_fence', sag=-3)
isles.outcrops()
say('links')

# ---- home isle
hy = int(TOPS[112, 112]); level(112, 112, 8, 8, hy, 5); tree(104, 106, 0, 1.0); house(118, 116, 2, 7, 7, 1, 'oak', ('planks', 0), None, chimney=False)

# ---- greenery
def soft(x, z):
    y = int(TOPS[x, z])
    return A[x, y, z] == b('grass') and not np.isin(A[x - 3:x + 4, y:y + 9, z - 3:z + 4] >> 4, [4, 5, 13, 17, 85, 188, 98, 53, 134, 162]).any()
scatter(HUB, lambda x, z: soft(x, z) and tree(x, z, int(rng.choice([0, 0, 2, 5, 1])), .9 + rng.random() * .7), 330, seed=101)
scatter(FARM, lambda x, z: soft(x, z) and tree(x, z, int(rng.choice([0, 2])), 1), 45, seed=102)
scatter(ISLET, lambda x, z: soft(x, z) and tree(x, z, int(rng.choice([0, 2, 1])), .9), 70, seed=103)
scatter(MINE, lambda x, z: soft(x, z) and TOPS[x, z] < 96 and tree(x, z, 1, 1), 110, seed=104)
def bush(x, z):
    if soft(x, z): blob(x, TOPS[x, z] + 1, z, 1.6, b('leaves', 4), 1.3)
    else: return False
scatter(HUB, bush, 120, seed=105)
def rock(x, z):
    if not soft(x, z): return False
    y = int(TOPS[x, z])
    for dx in range(-2, 3):
        for dz in range(-2, 3):
            for dy in range(0, 3):
                if dx * dx + dz * dz + dy * dy * 1.6 < 4.5 + rng.random(): put(x + dx, y + dy, z + dz, [b('stone', 5), b('mossy'), b('stone')][rng.integers(3)])
scatter(HUB, rock, 40, seed=106); scatter(WOOD, rock, 45, seed=107)
flora(HUB); flora(FARM); flora(WOOD, .3, .03); flora(GRAVE, .12, .004); flora(MINE); flora(ISLET); flora(HOME, .1); flora(ACRES); flora(FEN, .5, .008)
for _ in range(2600):
    x, z = int(rng.integers(2, W - 2)), int(rng.integers(2, D - 2))
    if OWNER[x, z] in (HUB, FARM, WOOD, MINE, ISLET, ACRES, FEN) and (OWNER[x - 1:x + 2, z - 1:z + 2] < 0).any():
        for a, c in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if OWNER[x + a, z + c] < 0:
                m = {(1, 0): 2, (-1, 0): 8, (0, 1): 4, (0, -1): 1}[(a, c)]
                y = int(TOPS[x, z])
                for h in range(int(rng.integers(3, 12))):
                    if get(x + a, y - h, z + c) or not get(x, y - h, z): break
                    put(x + a, y - h, z + c, b('vine', m))
say('greenery')
from scipy.ndimage import label
lab, cnt = label(A > 0, np.ones((3, 3, 3)))
sizes = np.bincount(lab.ravel()); small = sizes < 600; small[0] = False
A[small[lab]] = 0
say(f'removed {int(small.sum())} loose bits')
del lab
from light import bake
L = bake(A); lamps, dim = [], []
for x, z in zip(*np.nonzero((OWNER >= 0) & (OWNER != MINE))):
    y = int(TOPS[x, z])
    if A[x, y, z] >> 4 in (2, 3, 110, 13, 88, 87, 121, 78, 80, 35, 48) and get(x, y + 2, z) == 0 and max(L[x, y + 1, z] >> 4, L[x, y + 1, z] & 15) < 7: dim.append((x, y, z))
dim = np.array(dim, np.int32); lamps = np.full((1, 3), -99, np.int32)
for c in dim[rng.permutation(len(dim))]:
    if ((lamps - c) ** 2).sum(1).min() < 100: continue
    x, y, z = map(int, c); put(x, y + 1, z, b('spruce_fence')); put(x, y + 2, z, b('glowstone')); lamps = np.vstack([lamps, c])
say(f'{len(dim)} dim spots, {len(lamps) - 1} lanterns')
np.savez_compressed('/root/driftmark/out/map.npz' if len(sys.argv) < 2 else sys.argv[1], A=A, TOPS=TOPS, OWNER=OWNER)
json.dump({k: [int(v[0]), int(TOPS[v]), int(v[1])] for k, v in SPOTS.items()}, open('/root/driftmark/out/spots.json', 'w'))
say(f'saved, {int((A > 0).sum()):,} blocks')
from render import render
render(A, '/root/driftmark/out/full.png', S=2)
say('render')
