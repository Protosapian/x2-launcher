from build import *

GEMS, ACRES, FEN, DUNES, STAR, GEODE, PRISM = range(11, 18)
B.update(spane=160, wart=115, cactus=81)
GEM_META = [1, 4, 10, 5, 3, 14, 9, 0, 6, 15, 8, 11, 13, 7, 12, 2]
AMBER, TOPAZ, AMETHYST, JADE, SAPPHIRE, RUBY, AQUA, OPAL, ROSE, ONYX, ZIRCON, TANZANITE, ALEXANDRITE, BLACK_OPAL, PAINITE, MUSGRAVITE = range(16)


def shape():
    island(GEMS, 925, 335, 68, 82, 58, 4, 1100, flat=20, soil=('stone', 'stone', 'stone'), edge=.16)
    island(ACRES, 92, 690, 66, 78, 32, 2, 1200, flat=52, stretch=(1, 1.08), edge=.18)
    island(FEN, 88, 335, 68, 78, 34, 3, 1300, flat=10)
    island(DUNES, 905, 104, 74, 82, 40, 7, 1400, flat=34, soil=('sand', 'sandstone', 'sandstone'))
    island(STAR, 108, 918, 76, 92, 52, 6, 1500, flat=26, soil=('obsidian', 'stone', 'stone'))
    island(GEODE, 942, 655, 62, 80, 50, 5, 1600, flat=16, soil=('stone', 'stone', 'stone'), edge=.2)
    island(PRISM, 330, 84, 62, 88, 54, 4, 1700, flat=22, soil=('obsidian', 'stone', 'stone'), edge=.2)


def disc(cx, cz, r):
    for x in range(cx - r, cx + r + 1):
        for z in range(cz - r, cz + r + 1):
            q = np.hypot(x - cx, z - cz)
            if q <= r: yield x, z, q


def gems(spots):
    cx, cz = 925, 335
    n = smooth_noise((W, D), 9, 1101, 2)
    for x, z, q in disc(cx, cz, 50):
        if OWNER[x, z] != GEMS: continue
        t, y = int(TOPS[x, z]), round(82 - 26 * np.clip(1 - q / 48, 0, 1) ** .9 + (n[x, z] - .5) * 2)
        if y < t: A[x, y + 1:t + 1, z] = 0; TOPS[x, z] = y
    for x, z in zip(*np.nonzero(OWNER == GEMS)):
        y = int(TOPS[x, z]); q = np.hypot(x - cx, z - cz)
        A[x, y, z] = b('sclay', 9) if n[x, z] < .36 else b('prismarine', 2) if n[x, z] > .66 and q < 26 else b('stone', 5) if n[x, z] > .55 else b('stone', 6) if n[x, z] > .5 else b('stone')
    r = np.random.default_rng(1102)
    path([(862, 372), (880, 362), (902, 350), (925, 338)], 2, [('stone', 6), ('sbrick', 0), ('stone', 5)], seed=1103)
    placed = []
    own = [(int(x), int(z)) for x, z in zip(*np.nonzero(OWNER == GEMS))]
    for i in r.permutation(len(own)):
        x, z = own[i]; q = np.hypot(x - cx, z - cz)
        if q > 58 or (OWNER[x - 4:x + 5, z - 4:z + 5] != GEMS).any() or A[x, TOPS[x, z], z] >> 4 == 98 or any((x - a) ** 2 + (z - c) ** 2 < 17 for a, c in placed): continue
        ring = (0, 1, 2, 3) if q > 40 else (2, 3, 4, 5) if q > 29 else (4, 5, 6, 7) if q > 18 else (7, 8, 9) if q > 8 else (9, 10, 11)
        gem = b('spane', GEM_META[ring[r.integers(len(ring))]])
        placed.append((x, z)); y = int(TOPS[x, z]); put(x, y, z, b('sealantern'))
        for dx in range(-2, 3):
            for dz in range(-2, 3):
                d = np.hypot(dx, dz)
                if d > 2.3 or r.random() < .12 * d: continue
                base = int(TOPS[x + dx, z + dz])
                for h in range(1, max(2, int(r.integers(4, 9) - d * 2.4))): put(x + dx, base + h, z + dz, gem)
    # crystal spires around the rim frame the crater
    for k in range(11):
        a = k * .571 + .3; x, z = int(cx + np.cos(a) * 57), int(cz + np.sin(a) * 57)
        if OWNER[x, z] != GEMS or np.hypot(x - 868, z - 368) < 16: continue
        y, h, hue = int(TOPS[x, z]), int(r.integers(12, 24)), [3, 10, 2, 9, 6][k % 5]
        for j in range(h):
            w = 2.6 * (1 - j / h) + .3
            for dx in range(-3, 4):
                for dz in range(-3, 4):
                    if np.hypot(dx, dz) <= w: put(int(x + dx - np.cos(a) * j / 3), y + j, int(z + dz - np.sin(a) * j / 3), b('quartz') if r.random() < .3 else b('sglass', hue) if j % 5 else b('sealantern'))
    print('gem clusters', len(placed))


def acres(spots):
    path([(150, 660), (124, 676), (92, 690), (56, 694)], 2, seed=1201, lamps=13); path([(92, 640), (92, 690), (94, 742)], 2, seed=1202, lamps=15)
    field(100, 646, 130, 670, 'wheat'); field(56, 648, 84, 682, 'wheat'); field(100, 702, 132, 732, 'carrots'); field(56, 704, 84, 730, 'potatoes'); field(38, 670, 48, 700, 'pumpkin')
    wart = A[54:87, :, 646:685]
    wart[wart == b('farmland', 7)] = b('soulsand'); wart[wart >> 4 == 59] = b('wart', 3); wart[wart >> 4 == 9] = b('soulsand')
    windmill(106, 752); house(138, 690, 3, 11, 9, 2, 'dark', ('sclay', 1), 'brick_stairs')
    r = np.random.default_rng(1203)
    def orchard(x, z):
        y = int(TOPS[x, z])
        if A[x, y, z] != b('grass') or np.isin(A[x - 3:x + 4, y:y + 9, z - 3:z + 4] >> 4, [4, 5, 13, 17, 85, 188, 98, 60, 88, 159]).any(): return False
        tree(x, z, 0, 1)
        s = A[x - 6:x + 7, y:y + 16, z - 6:z + 7]; s[(s >> 4 == 18) & (r.random(s.shape) < .55)] = b('leaves2', 4)
    scatter(ACRES, orchard, 40, seed=1204)


def fen(spots):
    n = smooth_noise((W, D), 13, 1301, 2)
    for x, z in zip(*np.nonzero(OWNER == FEN)):
        y = int(TOPS[x, z])
        if A[x, y, z] == b('grass') and n[x, z] > .53: A[x, y, z] = b('dirt', 2) if n[x, z] > .6 else b('mycelium')
    path([(148, 318), (124, 326), (100, 332), (84, 336)], 2, seed=1302, lamps=15)
    for i, (x, z, rx, rz) in enumerate(((58, 300, 13, 9), (108, 372, 14, 10), (50, 366, 11, 9), (112, 296, 11, 8), (76, 384, 9, 7))): pond(x, z, rx, rz, seed=1303 + i)
    cx, cz = 72, 336; level(cx, cz, 17, 17, 78, 5); y = 78
    for x, z, q in disc(cx, cz, 18):
        A[x, y + 1:y + 16, z] = 0; put(x, y, z, b('mossy') if q > 16 or 7 < q < 8.6 else b('mycelium') if rng.random() < .5 else b('dirt', 2)); TOPS[x, z] = y
    for k in range(9):
        a = k * .698 + .35; x, z = int(cx + np.cos(a) * 17), int(cz + np.sin(a) * 17)
        if abs(a - 6.28) < .5 or a < .4: continue
        h = 5 + k % 4
        fill(x, y + 1, z, x + 1, y + h, z + 1, b('mossy')); fill(x, y + h // 2, z, x + 1, y + h // 2, z + 1, b('sbrick', 1)); put(x, y + h + 1, z, b('glowstone'))
    fill(cx - 1, y, cz - 1, cx + 1, y, cz + 1, b('glowstone'))
    def willow(x, z):
        y = int(TOPS[x, z])
        if np.hypot(x - cx, z - cz) < 25 or A[x, y, z] >> 4 not in (2, 3, 110) or np.isin(A[x - 3:x + 4, y:y + 9, z - 3:z + 4] >> 4, [4, 9, 13, 17, 162]).any(): return False
        tree(x, z, 5, .9 + rng.random() * .5)
        for dx in range(-6, 7):
            for dz in range(-6, 7):
                for h in range(18, 3, -1):
                    if get(x + dx, y + h, z + dz) >> 4 in (18, 161):
                        if get(x + dx, y + h - 1, z + dz) == 0 and rng.random() < .3:
                            for j in range(1, int(rng.integers(2, 5))):
                                if get(x + dx, y + h - j, z + dz) == 0: put(x + dx, y + h - j, z + dz, b('leaves', 4))
                        if get(x + dx, y + h - 1, z + dz) >> 4 not in (18, 161): break
    scatter(FEN, willow, 60, seed=1310)
    def shroom(x, z):
        y = int(TOPS[x, z])
        if A[x, y, z] >> 4 not in (3, 110) or get(x, y + 1, z): return False
        put(x, y + 1, z, b('brown_mush') if rng.random() < .6 else b('red_mush'))
    scatter(FEN, shroom, 90, seed=1311)
    spots['hag'] = (cx, cz)


def dunes(spots):
    path([(850, 168), (868, 150), (886, 134), (900, 124)], 2, [('sandstone', 2), ('sandstone', 0), ('sand', 0)], seed=1401)
    cx, cz = 908, 84; level(cx, cz, 19, 19, 82, 6, 'sand', 'sandstone'); y = 82
    for k in range(18):
        w = 18 - k
        fill(cx - w, y + k, cz - w, cx + w, y + k, cz + w, b('sandstone', 2) if k % 6 else b('sandstone', 1))
        if k > 1:
            for s in range(-w, w + 1, 1):
                if rng.random() < .1: put(cx + s, y + k, cz + w, b('sandstone')); put(cx + w, y + k, cz + s, b('sandstone'))
    fill(cx - 1, y + 18, cz - 1, cx + 1, y + 18, cz + 1, b('gold_block')); put(cx, y + 19, cz, b('gold_block'))
    fill(cx - 2, y + 1, cz + 8, cx + 2, y + 5, cz + 19, 0); fill(cx - 7, y + 1, cz - 7, cx + 7, y + 7, cz + 8, 0)
    fill(cx - 7, y, cz - 7, cx + 7, y, cz + 8, b('sandstone', 1))
    for dx in (-7, 7):
        for dz in (-6, 0, 6): fill(cx + dx, y + 1, cz + dz, cx + dx, y + 6, cz + dz, b('quartz', 2)); put(cx + dx, y + 4, cz + dz, b('glowstone'))
    fill(cx - 1, y + 1, cz - 6, cx + 1, y + 1, cz - 4, b('gold_block')); fill(cx - 1, y + 8, cz, cx + 1, y + 8, cz, b('glowstone'))
    ax, az = 908, 122; level(ax, az, 15, 13, 82, 5, 'sand', 'sandstone')
    for x, z, q in disc(ax, az, 15):
        A[x, y + 1:y + 14, z] = 0; put(x, y, z, b('sandstone', 2) if 11 < q < 13 or q < 3 else b('sandstone', 1) if int(q) % 4 == 0 else b('sandstone')); TOPS[x, z] = y
    for k in range(8):
        a = k * .785 + .39; x, z = int(ax + np.cos(a) * 14), int(az + np.sin(a) * 14); h = [7, 4, 8, 3, 6, 8, 5, 7][k]
        fill(x, y + 1, z, x + 1, y + h, z + 1, b('sandstone', 2)); put(x, y + h + 1, z, b('sandstone', 1))
        if h > 5: put(x, y + h + 1, z, b('glowstone'))
    def cactus(x, z):
        y = int(TOPS[x, z])
        if A[x, y, z] != b('sand') or A[x - 1:x + 2, y + 1:y + 4, z - 1:z + 2].any() or len({int(TOPS[x + a, z + c]) for a in (-1, 0, 1) for c in (-1, 0, 1)}) > 1: return False
        for h in range(int(rng.integers(1, 4))): put(x, y + 1 + h, z, b('cactus'))
    scatter(DUNES, cactus, 70, seed=1402)
    def bones(x, z):
        y = int(TOPS[x, z])
        if A[x, y, z] != b('sand') or np.hypot(x - ax, z - az) < 20 or A[x - 4:x + 5, y + 1:y + 6, z - 3:z + 4].any(): return False
        for k in range(-3, 4, 2):
            for s in (-1, 1):
                fill(x + k, y + 1, z + 2 * s, x + k, y + 3, z + 2 * s, b('quartz')); put(x + k, y + 4, z + s, b('quartz'))
        fill(x - 4, y + 4, z, x + 4, y + 4, z, b('quartz'))
    scatter(DUNES, bones, 7, seed=1403)
    def ruin(x, z):
        y = int(TOPS[x, z])
        if A[x, y, z] != b('sand') or np.hypot(x - ax, z - az) < 20 or A[x - 3:x + 4, y + 1:y + 6, z - 3:z + 4].any(): return False
        for dx, dz in ((-3, -3), (3, -3), (-3, 3), (3, 3)): fill(x + dx, int(TOPS[x + dx, z + dz]), z + dz, x + dx, y + int(rng.integers(2, 7)), z + dz, b('sandstone', 2))
        fill(x - 3, y + 1, z - 3, x + 3, y + int(rng.integers(1, 3)), z - 3, b('sandstone', 1)); put(x, y, z, b('glowstone'))
    scatter(DUNES, ruin, 12, seed=1404)
    def bush(x, z):
        y = int(TOPS[x, z])
        if A[x, y, z] != b('sand') or get(x, y + 1, z): return False
        put(x, y + 1, z, b('deadbush'))
    scatter(DUNES, bush, 90, seed=1405)
    spots['khamet'] = (ax, az)


def star(spots):
    n = smooth_noise((W, D), 12, 1501, 2)
    for x, z in zip(*np.nonzero(OWNER == STAR)):
        y = int(TOPS[x, z]); v = n[x, z]
        A[x, y, z] = b('sclay', 11) if v < .42 else b('sclay', 15) if v < .5 else b('obsidian') if v < .6 else b('sclay', 10)
        if rng.random() < .006: A[x, y, z] = b('sealantern')
    cx, cz = 100, 928; level(cx, cz, 23, 23, 88, 9, 'obsidian', 'stone'); y = 88
    for x, z, q in disc(cx, cz, 24):
        A[x, y + 1:y + 20, z] = 0; a = np.degrees(np.arctan2(z - cz, x - cx)) % 72
        ray = q < 21 - 13 * abs(a - 36) / 36
        put(x, y, z, b('quartz') if ray and q > 5 else b('sealantern') if q <= 2 or 22 <= q < 23 and int(a) % 9 < 3 else b('sclay', 11)); TOPS[x, z] = y
    path([(178, 868), (150, 890), (124, 910)], 2, [('quartz', 0), ('sclay', 11), ('sclay', 3)], seed=1502)
    def shard(x, z):
        y = int(TOPS[x, z])
        if np.hypot(x - cx, z - cz) < 29 or A[x - 2:x + 3, y + 1:y + 5, z - 2:z + 3].any() or A[x, y, z] >> 4 == 155: return False
        h, w, lx, lz = int(rng.integers(5, 20)), 1 + rng.random() * 1.5, rng.random() - .5, rng.random() - .5
        for k in range(h):
            q = w * (1 - k / h) + .3
            for dx in range(-3, 4):
                for dz in range(-3, 4):
                    if np.hypot(dx, dz) <= q: put(int(x + dx + lx * k), y + k, int(z + dz + lz * k), b('sealantern') if k % 6 == 3 and dx == dz == 0 else b('sglass', 3) if k > h * .6 else b('sglass', 11) if rng.random() < .5 else b('obsidian'))
    scatter(STAR, shard, 70, seed=1503)
    for k in range(26):
        a, q = rng.random() * 6.28, 34 + rng.random() * 60; x, z, h = int(cx + np.cos(a) * q), int(cz + np.sin(a) * q), int(116 + rng.integers(0, 30)); r = rng.random() * 2 + 1.3
        if not (4 < x < W - 5 and 4 < z < D - 5): continue
        for dx in range(-3, 4):
            for dy in range(-3, 4):
                for dz in range(-3, 4):
                    if dx * dx + dy * dy + dz * dz <= r * r + rng.random(): put(x + dx, h + dy, z + dz, b('sealantern') if dx == dy == dz == 0 else b('obsidian') if rng.random() < .6 else b('sclay', 11))
    spots['astraeon'] = (cx, cz)


def cluster(x, z, gem, r, tall, y=None, lamp='sealantern'):
    """A clump of gem panes that rises toward its middle. y is the floor when it is not the surface."""
    floor = lambda a, c: int(TOPS[a, c]) if y is None else y
    put(x, floor(x, z), z, b(lamp))
    for dx in range(-3, 4):
        for dz in range(-3, 4):
            q = np.hypot(dx, dz)
            if q > r or rng.random() < .1 * q: continue
            f = floor(x + dx, z + dz)
            if get(x + dx, f, z + dz) == 0: continue
            for h in range(1, max(2, int(rng.integers(tall - 2, tall + 1) - q * 1.8) + 1)):
                if get(x + dx, f + h, z + dz) == 0: put(x + dx, f + h, z + dz, b('spane', GEM_META[gem]))


def veins(idx, pick, count, seed, far=None, r=1.5, tall=4):
    def grow(x, z):
        y = int(TOPS[x, z])
        if (OWNER[x - 3:x + 4, z - 3:z + 4] != idx).any() or far and np.hypot(x - far[0], z - far[1]) < far[2]: return False
        if np.ptp(TOPS[x - 2:x + 3, z - 2:z + 3].astype(int)) > 3 or (A[x - 2:x + 3, y + 4:y + 7, z - 2:z + 3] > 0).any(): return False
        if not np.isin(A[x, y, z] >> 4, [1, 2, 3, 12, 24, 49, 80, 87, 88, 110, 121, 159]) or np.isin(A[x - 3:x + 4, y - 1:y + 4, z - 3:z + 4] >> 4, [5, 9, 13, 43, 85, 98, 112, 113, 160, 188]).any(): return False
        cluster(x, z, pick[int(rng.integers(len(pick)))], r, tall)
    scatter(idx, grow, count, seed=seed)


def geode(spots):
    cx, cz = 942, 655
    n = smooth_noise((W, D), 8, 1601, 2)
    for x, z in zip(*np.nonzero(OWNER == GEODE)):
        v, y = n[x, z], int(TOPS[x, z])
        A[x, y, z] = b('mossy') if v < .34 else b('stone', 5) if v < .45 else b('sclay', 9) if v > .64 else b('stone', 6) if v > .56 else b('stone')
    path([(896, 628), (914, 636), (930, 646), (942, 655)], 2, [('stone', 6), ('sbrick', 0), ('sbrick', 2)], seed=1602)
    # the middle one lies open to the sky, the rest stand cut in half and face it
    R = 17; level(cx, cz, 4, 4, 82, 16, 'stone', 'stone')
    for x, z, q in disc(cx, cz, R + 2):
        y = 82 - round(10 * max(0, 1 - (q / R) ** 2) ** .7); t = int(TOPS[x, z])
        if y < t: A[x, y + 1:t + 1, z] = 0
        A[x, y - 3:y + 1, z] = b('quartz')
        A[x, y, z] = b('cobble') if q > R else b('quartz') if q > R - 3 else b('sclay', 10) if q > 9 else b('prismarine', 1)
        TOPS[x, z] = y
    for k in range(34):
        a, q = k * 2.4, 2 + 2.05 * np.sqrt(k)
        cluster(int(cx + np.cos(a) * q), int(cz + np.sin(a) * q), [ZIRCON, ONYX, TANZANITE, ALEXANDRITE][k % 4], 1.6, 6)
    rings = [(AMETHYST, JADE), (SAPPHIRE, AQUA), (RUBY, ROSE), (OPAL, ZIRCON), (ONYX, ROSE), (AMETHYST, SAPPHIRE), (RUBY, OPAL)]
    for k, gems_in in enumerate(rings):
        a = 3.75 + (k + 1) * 6.283 / 8; gx, gz, r = int(cx + np.cos(a) * 38), int(cz + np.sin(a) * 38), 9 + k % 3
        f = int(TOPS[gx, gz]); ux, uz = -np.cos(a), -np.sin(a); hue = [10, 3, 14, 0, 2, 11, 6][k]
        for dx in range(-r, r + 1):
            for dz in range(-r, r + 1):
                x, z = gx + dx, gz + dz
                if not (0 <= x < W and 0 <= z < D) or OWNER[x, z] != GEODE: continue
                for dy in range(-3, r + 1):
                    q = np.sqrt(dx * dx + dz * dz + (dy * 1.05) ** 2); front = dx * ux + dz * uz
                    if q > r + .4: continue
                    if dy <= 0:
                        put(x, f + dy, z, b('sclay', hue) if q < r - 2 else b('quartz') if q < r - 1 else b('cobble'))
                        if dy == 0: TOPS[x, z] = f
                    elif front > r * .3: put(x, f + dy, z, 0)
                    else: put(x, f + dy, z, 0 if q < r - 2.4 else b('sealantern') if q < r - 1.4 and rng.random() < .07 else b('sglass', hue) if q < r - 1.4 else b('quartz') if q < r - .5 else b('mossy') if n[x, z] < .4 else b('cobble'))
        for j in range(9):
            t = a + j * .785; w = r * .58 if j else 0
            cluster(int(gx + np.cos(t) * w), int(gz + np.sin(t) * w), gems_in[j % 2], 1.6, 5, y=f)
    veins(GEODE, (AMETHYST, JADE, SAPPHIRE, RUBY, AQUA, OPAL, ROSE, ZIRCON), 120, 1603, far=(cx, cz, 22))


def prism(spots):
    cx, cz = 330, 84
    n = smooth_noise((W, D), 10, 1701, 2)
    for x, z in zip(*np.nonzero(OWNER == PRISM)):
        v, y = n[x, z], int(TOPS[x, z]); q = np.hypot(x - cx, z - cz)
        A[x, y, z] = b('prismarine', 2) if v < .36 else b('obsidian') if v < .48 else b('sclay', 9) if v < .56 else b('prismarine', 1) if v > .66 else b('sclay', 11)
    path([(384, 108), (366, 100), (348, 90), (330, 84)], 2, [('quartz', 0), ('prismarine', 1), ('quartz', 1)], seed=1702)
    # three wide steps lead up to the richest gems
    for r, y in ((23, 90), (16, 92), (9, 94)):
        for x, z, q in disc(cx, cz, r):
            t = int(TOPS[x, z])
            A[x, min(t, y - 2):y + 1, z] = b('stone'); A[x, y + 1:max(t, y) + 9, z] = 0
            put(x, y, z, b('sealantern') if q > r - 1 and int(np.degrees(np.arctan2(z - cz, x - cx))) % 30 < 5 else b('quartz', 1) if q > r - 2 else b('prismarine', 1) if (x + z) % 2 else b('prismarine', 2)); TOPS[x, z] = y
        for k in range(4):
            a = k * np.pi / 2 + .42
            for w in range(-2, 3):
                x, z = int(round(cx + np.cos(a) * (r + 1) - np.sin(a) * w)), int(round(cz + np.sin(a) * (r + 1) + np.cos(a) * w))
                A[x, y - 1, z] = b('quartz'); A[x, y:y + 4, z] = 0; TOPS[x, z] = y - 1
    for k in range(7): cluster(int(cx + np.cos(k * .898) * 5.4), int(cz + np.sin(k * .898) * 5.4), MUSGRAVITE, 1.8, 6)
    for k in range(12): cluster(int(cx + np.cos(k * .524 + .2) * 12.4), int(cz + np.sin(k * .524 + .2) * 12.4), PAINITE if k % 2 else MUSGRAVITE, 1.6, 5)
    for k in range(20): cluster(int(cx + np.cos(k * .314 + .15) * 19.4), int(cz + np.sin(k * .314 + .15) * 19.4), BLACK_OPAL if k % 2 else PAINITE, 1.6, 5)
    # leaning crystals with bands of light, tall enough to be seen from the Hollow Spire
    for k in range(9):
        a = k * .698 + .75; x0, z0 = cx + np.cos(a) * 47, cz + np.sin(a) * 47
        if OWNER[int(x0), int(z0)] != PRISM or np.hypot(x0 - 376, z0 - 104) < 14: continue
        base, h, hue = int(TOPS[int(x0), int(z0)]), 22 + k * 7 % 18, [11, 3, 9, 10, 2][k % 5]
        for j in range(-2, h):
            w = 3.3 * (1 - max(j, 0) / h) ** .8 + .3; x1, z1 = x0 - np.cos(a) * j * .34, z0 - np.sin(a) * j * .34
            for x in range(int(x1 - 4), int(x1 + 5)):
                for z in range(int(z1 - 4), int(z1 + 5)):
                    q = np.hypot(x - x1, z - z1)
                    if q <= w: put(x, base + j, z, b('sealantern') if q < w - 1.6 and j % 4 == 0 else b('sglass', hue) if (j + int(x)) % 7 else b('sglass', 0))
    veins(PRISM, (ONYX, ZIRCON, TANZANITE, ALEXANDRITE, ALEXANDRITE, TANZANITE, BLACK_OPAL, PAINITE), 140, 1703, far=(cx, cz, 27), r=1.7, tall=5)


def outcrops():
    """Gems outside the gem islands, a few clumps per island and better ones the harder it is to reach."""
    veins(FEN, (JADE, AMETHYST), 9, 1801, far=(72, 336, 26)); veins(DUNES, (TOPAZ, AMBER, RUBY), 14, 1802, far=(908, 104, 40)); veins(STAR, (OPAL, ONYX, ALEXANDRITE, BLACK_OPAL), 16, 1803, far=(100, 928, 30))
    veins(8, (SAPPHIRE, AQUA, ZIRCON), 16, 1804); veins(6, (RUBY, AMBER, PAINITE), 16, 1805, far=(806, 820, 48)); veins(7, (AMETHYST, ONYX, TANZANITE), 14, 1806, far=(520, 132, 36))
    for y, pick, count in ((62, (AMBER, TOPAZ, AMETHYST), 16), (44, (JADE, SAPPHIRE, RUBY), 16), (24, (AQUA, OPAL, ROSE), 16)):
        placed = []
        for _ in range(6000):
            x, z = int(rng.integers(762, 863)), int(rng.integers(470, 571))
            if np.hypot(x - 812, z - 520) < 18 or any((x - a) ** 2 + (z - c) ** 2 < 100 for a, c in placed): continue
            if (A[x - 1:x + 2, y - 1, z - 1:z + 2] == 0).any() or (A[x - 1:x + 2, y:y + 4, z - 1:z + 2] > 0).any(): continue
            cluster(x, z, pick[int(rng.integers(len(pick)))], 1.5, 4, y=y - 1); placed.append((x, z))
            if len(placed) == count: break
        print('mine gems', y, len(placed))
