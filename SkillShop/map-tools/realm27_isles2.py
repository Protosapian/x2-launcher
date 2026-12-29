GEMS12 = ['peridot', 'garnet', 'morganite', 'kunzite', 'benitoite', 'grandidierite', 'redberyl', 'paraiba', 'sunstone', 'taaffeite', 'iolite', 'stardiamond']

def rift():
    i = RIFT; cx, cz = C[i]; n = smooth_noise((W, D), 16, 3201, 3)
    paint(i, lambda x, z, v, f, q: b('obsidian') if v < .36 else b('sclay', 11) if v < .46 else b('sclay', 9) if v < .6 else b('sclay', 10), 3202)
    # The rift itself: a winding crack with glowing water at the bottom, bridged by the road.
    for x, z in own(i):
        u = (x - cx) * .8 + (z - cz) * .6; v = -(x - cx) * .6 + (z - cz) * .8 + np.sin(u / 13) * 9; w = 7.5 * (1 - (abs(u) / 104) ** 2) + (n[x, z] - .5) * 5
        if abs(v) > w or (x, z) in ROAD: continue
        d = int(min(17, (w - abs(v)) * 4.2 + 1)); y = int(TOPS[x, z]); f = y - d
        if get(x, f - 2, z) == 0: continue
        A[x, f + 1:y + 4, z] = 0; A[x, f, z] = b('obsidian') if d < 15 else LAMP if rng.random() < .3 else b('prismarine', 2)
        if d >= 15: A[x, f - 1, z] = b('prismarine', 1); A[x, f:f + 3, z] = WATER; TOPS[x, z] = f - 1
        else: TOPS[x, z] = f
    for (x, z) in list(ROAD):
        if OWNER[x, z] == i:
            y = int(TOPS[x, z]); fill(x, y - 2, z, x, y - 1, z, b('obsidian'))
            if (x - cx) ** 2 + (z - cz) ** 2 < 900 and False: pass
    pad(cx, cz, 15, 88, lambda x, z, q: LAMP if q < 1.5 else b('prismarine', 2) if 12 < q <= 14 else b('obsidian') if q > 10 else b('prismarine', 1))
    SPOTS['PRISMA'] = (cx + 5, 89, cz + 5)
    for k in range(6):
        a = k * 1.047 + .3; x, z = at(i, a, 13)
        spire(x, z, 14, 1.6, lambda f, e, j: b('sglass', 10) if e and j > 3 else LAMP if f < .4 else b('prismarine', 2), -np.cos(a) * .35, -np.sin(a) * .35)
    # Twelve gardens, one per gem, in two rings. The angles keep every garden out of the rift and off the road.
    beds = [(cx + int(np.cos(a) * r), cz + int(np.sin(a) * r)) for r, m, o in ((46, 5, .414), (78, 7, .868)) for a in [o + k * 2 * np.pi / m for k in range(m)]]
    tint = [5, 14, 6, 2, 11, 9, 14, 3, 1, 10, 11, 0]
    for k, (x0, z0) in enumerate(beds):
        GEM = b('crystal', k); r = np.random.default_rng(3210 + k); y0 = int(np.median(TOPS[x0 - 3:x0 + 4, z0 - 3:z0 + 4]))
        for x, z, q in disc(x0, z0, 11):
            if OWNER[x, z] == i and (x, z) not in ROAD and (x - cx) ** 2 + (z - cz) ** 2 > 400 and r.random() < 1.3 - q / 11 and TOPS[x, z] > 74: top(x, z, b('sclay', tint[k]) if r.random() < .7 else b('obsidian'))
        for j in range(22):
            a, q = r.random() * 6.28, r.random() ** .6 * 11; x, z = int(x0 + np.cos(a) * q), int(z0 + np.sin(a) * q)
            if OWNER[x, z] != i or (x, z) in ROAD or not clear(x, z, 1, 6) or abs(int(TOPS[x, z]) - y0) > 6: continue
            big = j < 5; spire(x, z, int(r.integers(6, 10) if big else r.integers(2, 6)), 1.5 if big else .7, lambda f, e, j_: GEM if j_ >= 0 else b('obsidian'), np.cos(a) * .22, np.sin(a) * .22)
        x, z = x0, z0; put(x, int(TOPS[x, z]), z, LAMP) if A[x, TOPS[x, z], z] else None
    for k in range(9):
        a = k * .698 + .1; x, z = at(i, a, 62 + k % 3 * 14)
        if OWNER[x, z] != i or not free(x, z, 3): continue
        c = [10, 2, 11, 3][k % 4]; spire(x, z, int(rng.integers(20, 36)), 3.4, lambda f, e, j, c=c: b('sglass', c) if e and f > .25 else LAMP if f > .15 and rng.random() < .3 else b('sclay', c), np.cos(a) * .25, np.sin(a) * .25)
    for k in range(16):
        a = rng.random() * 6.28; x, z = at(i, a, rng.uniform(20, 92)); y = int(rng.integers(108, 132)); r = rng.uniform(1.6, 3.6)
        blob(x, y, z, r, b('obsidian'), r * .7, keep=.3); spire(x, z, int(r * 3), .9, lambda f, e, j, k=k: b('sglass', [2, 10, 11, 3][k % 4]), y=y + 1)

def storm():
    i = STORM; cx, cz = C[i]
    paint(i, lambda x, z, v, f, q: b('snow_block') if TOPS[x, z] > 118 + f * 9 else GRASS if v > .5 and TOPS[x, z] < 103 + f * 8 else b('dirt', 1) if v > .46 and TOPS[x, z] < 108 else b('gravel') if v < .3 else b('sclay', 9) if v < .36 else b('stone', 5) if f < .45 else STONE, 3901)
    pad(cx, cz, 19, 91, lambda x, z, q: b('gold_block') if q < 1.5 or 16.5 < q <= 17.5 else b('sclay', 9) if q < 8 and int(np.degrees(np.arctan2(z - cz, x - cx)) % 60) < 12 else b('sbrick') if int(q) % 4 else b('sbrick', 3), up=60)
    boss('VOLTARIS', cx + 6, cz)
    def rod(x, z, h):
        y = int(TOPS[x, z])
        for dx, dz, q in disc(0, 0, 2): fill(x + dx, y - 1, z + dz, x + dx, y + (2 if q < 1.5 else 1), z + dz, b('sbrick', 3))
        for k in range(3, h):
            put(x, y + k, z, b('iron_block') if k % 4 else b('gold_block'))
            if k % 8 == 0: [put(x + a, y + k, z + c, b('iron_bars')) for a, c in ((1, 0), (-1, 0), (0, 1), (0, -1))]
        for a, c in ((1, 0), (-1, 0), (0, 1), (0, -1), (0, 0)): put(x + a, y + h, z + c, LAMP); put(x + a, y + h + 1, z + c, b('sglass', 3))
    for k in range(6): x, z = at(i, k * 1.047 + .52, 17); rod(x, z, 18)
    many(i, lambda x, z: rod(x, z, int(rng.integers(12, 24))), 9, 3902, r=3, far=28)
    # Storm clouds hang over the peaks and throw bolts down.
    for k in range(17):
        a = rng.random() * 6.28; q = rng.uniform(18, 74); x, z = at(i, a, q); y = 158 + int(rng.integers(0, 14)); r = rng.uniform(5, 9)
        for _ in range(5): blob(x + rng.integers(-8, 9), y + rng.integers(-1, 2), z + rng.integers(-5, 6), r * rng.uniform(.6, 1), b('wool', [7, 8, 7, 15][rng.integers(4)]), 3, keep=.3)
        if k % 2 == 0:
            X, Z = x, z
            for Y in range(y - 2, 60, -1):
                if not (0 < X < W and 0 < Z < D) or get(X, Y, Z) >> 4 not in (0, 35): break
                put(X, Y, Z, LAMP if Y % 3 else b('sglass', 4))
                if rng.random() < .55: X += int(rng.integers(-1, 2)); put(X, Y, Z, LAMP)
                if rng.random() < .4: Z += int(rng.integers(-1, 2)); put(X, Y, Z, LAMP)
    many(i, lambda x, z: TOPS[x, z] < 112 and tree(x, z, 1, .7 + rng.random() * .4), 130, 3903, r=1, soil=(2, 3))
    many(i, lambda x, z: blob(x, int(TOPS[x, z]) + 1, z, 2.2, b('stone', 5), 1.8), 30, 3904, r=2)
    flora(i, .2, .02, 3905)

def glacier():
    i = GLACIER; cx, cz = C[i]
    paint(i, lambda x, z, v, f, q: b('snow_block') if v > .42 else b('pice') if f > .45 else b('sclay', 3) if v < .3 else b('snow_block'), 4001)
    pad(cx, cz, 26, 89, lambda x, z, q: b('pice') if (x - cx) % 6 == 0 or (z - cz) % 6 == 0 else QUARTZ if q < 24 else b('sclay', 3))
    shard = lambda f, e, j: b('sglass', 3) if e and f > .35 else b('pice') if not e or f > .15 else b('snow_block')
    def frost(x, z, h, w, lx=0, lz=0): spire(x, z, h, w, shard, lx, lz)
    # The throne hall is open to the sky, ringed by leaning shards.
    for k in range(18):
        a = k * .349 + .17
        if min(abs(np.cos(a)), abs(np.sin(a))) < .16: continue
        x, z = at(i, a, 27); frost(x, z, 18 + (k * 7) % 11, 2.4, np.cos(a) * .22, np.sin(a) * .22)
    for s, w in enumerate((9, 7, 5)):
        for x, z, q in disc(cx + 13, cz + 13, w): put(x, 90 + s, z, b('sclay', 11) if q > w - 1 else QUARTZ)
    tx, tz = cx + 14, cz + 14
    fill(tx - 1, 93, tz - 1, tx + 1, 93, tz + 1, b('pice'))
    for a, c, h in ((2, 2, 16), (0, 3, 13), (3, 0, 13), (-2, 4, 9), (4, -2, 9)): spire(tx + a, tz + c, h, 1.3, lambda f, e, j: b('sglass', 11) if e and f > .3 else LAMP if f > .2 else b('lapis_block'), y=92)
    boss('ISOLDE', cx - 2, cz - 6)
    for x, z in ((cx - 14, cz + 12), (cx + 12, cz - 14), (cx - 13, cz - 13)):
        for h in range(1, 12): [put(x + a, 89 + h, z + c, b('quartz', 2)) for a in (0, 1) for c in (0, 1)]
        for a in range(-1, 3):
            for c in range(-1, 3): put(x + a, 101, z + c, QUARTZ); a in (0, 1) and c in (0, 1) and put(x + a, 102, z + c, LAMP)
    many(i, lambda x, z: frost(x, z, int(rng.integers(8, 24)), rng.uniform(1.2, 2.8), rng.uniform(-.3, .3), rng.uniform(-.3, .3)), 46, 4002, r=3, far=36)
    many(i, lambda x, z: tree(x, z, 1, .8 + rng.random() * .3), 26, 4003, far=36, soil=(80,))
    for k, (a, q) in enumerate(((.8, 56), (2.4, 58), (4.0, 55), (5.5, 58))):
        for x, z, r in disc(*at(i, a, q), 10):
            y = int(TOPS[x, z])
            if r < 8 + np.sin(x * .7) + np.sin(z * .8) and OWNER[x, z] == i and (x, z) not in ROAD and get(x, y + 1, z) == 0: top(x, z, b('ice'), b('water')); A[x, y - 3, z] = b('pice')

def temple():
    i = TEMPLE; cx, cz = C[i]
    paint(i, lambda x, z, v, f, q: GRASS if v > .34 else b('dirt', 2) if f > .5 else b('mossy'), 4101)
    pad(cx, cz, 31, 81, lambda x, z, q: b('mossy') if rng.random() < .3 else b('sbrick', int(rng.choice([0, 1, 2]))) if (x + z) % 7 else b('stone', 5), up=40)
    # Nine-step pyramid with a stair on every side and a shrine on top.
    mix = lambda: b('sbrick', int(rng.choice([0, 0, 1, 1, 2]))) if rng.random() < .75 else b('mossy') if rng.random() < .6 else b('cobble')
    for s in range(9):
        w = 23 - s * 2
        for h in range(3):
            for a in range(-w, w + 1):
                for c in range(-w, w + 1):
                    if max(abs(a), abs(c)) > w - 3 or s == 8 and h == 2: put(cx + a, 82 + s * 3 + h, cz + c, b('sbrick', 3) if h == 2 and max(abs(a), abs(c)) == w and (a + c) % 4 == 0 else mix())
    for ux, uz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        for k in range(28):
            q = 34 - k
            for o in range(-3, 4):
                x, z = cx + ux * q + uz * o, cz + uz * q + ux * o
                if q > 6:
                    A[x, 82:82 + k + 1, z] = 0 if k < 0 else mix(); A[x, 82 + k:82 + k + 6, z] = 0; put(x, 81 + k, z, b('sandstone', 2) if abs(o) < 3 else b('sclay', 14))
    ty = 108
    for a in range(-6, 7):
        for c in range(-6, 7):
            e = max(abs(a), abs(c)); put(cx + a, ty, cz + c, b('sbrick', 3) if (a + c) % 2 else b('sbrick', 1))
            if e == 6 and abs(a) % 4 == 2 and abs(c) % 4 == 2: fill(cx + a, ty + 1, cz + c, cx + a, ty + 5, cz + c, b('sbrick', 3))
            put(cx + a, ty + 6, cz + c, b('sandstone', 2) if e > 4 else b('sclay', 14)); e < 5 and put(cx + a, ty + 7, cz + c, mix()); e < 3 and put(cx + a, ty + 8, cz + c, b('gold_block') if e < 2 else mix())
    put(cx, ty, cz, GLOW); [put(cx + a, ty + 5, cz + c, GLOW) for a in (-3, 3) for c in (-3, 3)]; SPOTS['ITZAMAR'] = (cx + 2, ty + 1, cz + 2)
    # Two stone serpents coil around the plaza.
    for s in (0, np.pi):
        for t in np.linspace(.2, 2.6, 150):
            q = 38 + np.sin(t * 9) * 3.4; x, z = at(i, t + s, q)
            if OWNER[x, z] != i or (x, z) in ROAD: continue
            blob(x, int(TOPS[x, z]) + 1.5 + np.sin(t * 9) * 1.2, z, 1.7, b('sclay', 13) if int(t * 40) % 4 else b('gold_block'), 1.7, keep=0)
        x, z = at(i, 2.7 + s, 38)
        if OWNER[x, z] == i:
            y = int(TOPS[x, z]); fill(x - 2, y + 1, z - 2, x + 2, y + 5, z + 2, b('sclay', 13)); fill(x - 3, y + 5, z - 3, x + 3, y + 5, z + 3, b('gold_block'))
            for a, c in ((-3, 1), (3, 1), (-3, -1), (3, -1)): put(x + a, y + 4, z + c, GLOW)
    def jungle(x, z):
        h, y = int(rng.integers(9, 19)), int(TOPS[x, z]); fat = rng.random() < .4
        for k in range(-1, h): [put(x + a, y + k, z + c, b('log', 3)) for a in range(1 + fat) for c in range(1 + fat)]
        for _ in range(4): blob(x + rng.integers(-3, 4), y + h + rng.integers(-2, 2), z + rng.integers(-3, 4), rng.uniform(2.4, 4), b('leaves', 7), 2, keep=.35)
        blob(x, y + h + 1, z, 3.4, b('leaves', 7), 2.2, keep=.3)
    many(i, jungle, 95, 4102, r=2, up=9, far=36, soil=(2, 3))
    many(i, lambda x, z: blob(x, int(TOPS[x, z]) + 1, z, 1.7, b('leaves', 7), 1.2), 90, 4103, r=1, up=5, far=36, soil=(2, 3))
    many(i, lambda x, z: column(x, z, int(rng.integers(2, 8)), b('sbrick', int(rng.integers(3))), b('sbrick', 3)), 22, 4104, r=1, far=33)
    flora(i, .6, .06, 4105)

def blood():
    i = BLOOD; cx, cz = C[i]; n = smooth_noise((W, D), 17, 4201, 3)
    paint(i, lambda x, z, v, f, q: b('soulsand') if v < .36 else b('nbrick') if .5 < v < .54 else b('sclay', 14) if v > .62 else b('netherrack'), 4202)
    # Rivers of lava cut the ground in two rings, away from the roads.
    for x, z in own(i):
        q = np.hypot(x - cx, z - cz) + (n[x, z] - .5) * 30
        if abs(q - 45) < 2.6 and (x, z) not in ROAD and TOPS[x - 1:x + 2, z - 1:z + 2].min() == TOPS[x - 1:x + 2, z - 1:z + 2].max() and not any((x + a, z + c) in ROAD for a in (-2, 2) for c in (-2, 2)): y = int(TOPS[x, z]); A[x, y, z] = b('lava'); A[x, y - 1, z] = b('netherrack')
    for x, z in own(i):
        y = int(TOPS[x, z])
        if A[x, y, z] == b('lava') and any(get(x + a, y, z + c) == 0 for a, c in ((1, 0), (-1, 0), (0, 1), (0, -1))): A[x, y, z] = b('netherrack')
    def pit(x, z, q): return b('nbrick') if q > 18 or int(q) % 6 == 0 else b('sclay', 14) if (x + z) % 2 else b('sclay', 15)
    pad(cx, cz, 20, 83, pit)
    # The heart hangs in chains between ribs of nether brick.
    for a in range(-9, 10):
        for h in range(-10, 11):
            for c in range(-6, 7):
                X, Y, Z = a / 7.2, h / 7.2 + .15, c / 5; v_ = (X * X + 1.6 * Z * Z + Y * Y - 1) ** 3 - X * X * Y ** 3 - .11 * Z * Z * Y ** 3
                if v_ <= 0: put(cx + a, 104 + h, cz + c, b('redstone_block') if (a * 3 + h * 5 + c) % 7 == 0 and 'redstone_block' in B else b('wool', 14) if (a + h * 2) % 5 else b('nwart') if 'nwart' in B else b('sclay', 14))
    for k in range(8):
        a = k * .785 + .39; q0 = 21
        for t in np.linspace(0, 1, 50):
            q = q0 - 13 * t ** 2.2; y = 84 + 34 * np.sin(t * 1.75); x, z = cx + np.cos(a) * q, cz + np.sin(a) * q; blob(x, y, z, 1.6 - t * .7, b('nbrick'), keep=0)
    for a in (-1, 1): fill(cx + a * 4, 111, cz, cx + a * 4, 117, cz, b('nbrick_fence'))
    SPOTS['HEARTKEEPER'] = (cx + 6, 84, cz + 6)
    many(i, lambda x, z: leafy(x, z, b('log2', 1), [b('wool', 14), b('sclay', 14)], int(rng.integers(6, 12)), 3, 4, spread=4), 60, 4203, r=2, up=13, far=24, soil=(87, 88, 159))
    def thorn(x, z): a = rng.random() * 6.28; spire(x, z, int(rng.integers(6, 15)), 1.3, lambda f, e, j: b('nbrick') if f < .7 else b('coalblock'), np.cos(a) * .5, np.sin(a) * .5)
    many(i, thorn, 34, 4204, r=2, far=24)
    many(i, lambda x, z: A[x, TOPS[x, z], z] >> 4 == 88 and put(x, int(TOPS[x, z]) + 1, z, b('wart', 3)), 260, 4205, r=0, up=3, soil=(88,))

def cloud():
    i = CLOUD; cx, cz = C[i]
    paint(i, lambda x, z, v, f, q: b('wool', 0) if v > .4 else b('snow_block') if f > .5 else b('wool', 3) if v < .3 else b('wool', 0), 4301)
    for x, z in own(i):
        col = A[x, 40:int(TOPS[x, z]) + 1, z]; col[col >> 4 == 155] = b('wool', 8)
    # Billows around the rim hide the cliff.
    for k in range(70):
        a = rng.random() * 6.28; q = rng.uniform(70, 82); x, z = at(i, a, q)
        if any(abs(x - cx - 0) < 9 or abs(z - cz) < 9 for _ in (0,)) : continue
        blob(x, rng.integers(90, 99), z, rng.uniform(4, 7), b('wool', 0), 3.4, keep=.2)
    pad(cx, cz, 25, 102, lambda x, z, q: b('gold_block') if q < 1.5 or 22.5 < q <= 23.5 else b('quartz', 1) if int(q) % 6 == 0 else QUARTZ if (x + z) % 2 else b('snow_block'))
    for k in range(16):
        x, z = at(i, k * .3927 + .196, 21); fill(x, 103, z, x, 118, z, b('quartz', 2)); put(x, 103, z, b('gold_block'))
        for a, c, q in disc(x, z, 1): put(a, 118, c, b('quartz', 1)); put(a, 103, c, QUARTZ) if q else None
    for x, z, q in disc(cx, cz, 23):
        if 18.8 < q <= 23: put(x, 119, z, QUARTZ); 20 < q <= 22.6 and put(x, 120, z, b('gold_block') if 20.8 < q < 21.8 else QUARTZ)
    # Three golden rings turn around a small sun.
    ring(cx, 126, cz, 11.4, 12.6, b('gold_block')); ring(cx, 126, cz, 9.4, 10.6, b('gold_block'), 'x'); ring(cx, 126, cz, 7.4, 8.6, b('gold_block'), 'z')
    blob(cx, 126, cz, 3.6, GLOW, 3.6, keep=0); SPOTS['SERAPHEL'] = (cx + 5, 103, cz + 5)
    def shrine(x, z):
        y = int(TOPS[x, z])
        for a, c, q in disc(x, z, 4): put(a, int(TOPS[a, c]) if False else y, c, QUARTZ)
        for a in (-3, 3):
            for c in (-3, 3): fill(x + a, y + 1, z + c, x + a, y + 6, z + c, b('quartz', 2))
        for h, w in ((7, 4), (8, 3), (9, 2), (10, 1)):
            for a in range(-w, w + 1): [put(x + a, y + h, z + c, b('gold_block') if h == 10 else QUARTZ) for c in range(-w, w + 1)]
        put(x, y, z, LAMP); put(x, y + 11, z, b('gold_block'))
    many(i, shrine, 7, 4302, r=5, far=32)
    many(i, lambda x, z: leafy(x, z, b('log', 2), [b('wool', 4), b('gold_block'), b('wool', 0)], int(rng.integers(6, 10)), 2.6, 4), 32, 4303, r=2, far=30)
    many(i, lambda x, z: column(x, z, int(rng.integers(3, 12)), b('quartz', 2), QUARTZ), 24, 4304, r=1, far=30)
    many(i, lambda x, z: blob(x, int(TOPS[x, z]) + 1, z, rng.uniform(2, 3.4), b('wool', 0), 1.7, keep=.2), 36, 4305, r=3, far=28)

def maw():
    i = MAW; cx, cz = C[i]; n = smooth_noise((W, D), 15, 4401, 3)
    paint(i, lambda x, z, v, f, q: b('obsidian') if v + (40 - q) / 130 > .52 else b('sclay', 15) if v > .46 else b('coalblock') if v < .3 else b('sclay', 11) if v < .36 else b('sclay', 7) if v < .42 else b('sclay', 10), 4402)
    for x, z in own(i):
        col = A[x, 20:int(TOPS[x, z]) + 1, z]; col[col >> 4 == 121] = b('obsidian') if n[x, z] > .5 else b('sclay', 15)
    # Stepped throat with a black pool; the World Eater waits on the slab above it.
    for x, z, q in disc(cx, cz, 34):
        q += (n[x, z] - .5) * 4
        if q > 32 or (x, z) in ROAD and q > 30: continue
        y = 84 - 2 * int((32 - q) / 3.2); f = max(y, 66); t = int(TOPS[x, z])
        if q < 12: f = 66
        A[x, f + 1:max(t, 84) + 24, z] = 0; A[x, min(f, t) - 6:f + 1, z] = b('obsidian'); A[x, f, z] = b('coalblock') if int(q) % 3 else b('sclay', 10); TOPS[x, z] = f
        if q < 11: A[x, 66, z] = LAMP if rng.random() < .12 else b('obsidian')
    for ux, uz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        y = None
        for q in range(42, 5, -1):
            x, z = cx + ux * q, cz + uz * q; y = int(TOPS[x, z]) if y is None else y; g = int(TOPS[x, z]); y = y if abs(g - y) < 1 else y - 1 if g < y else y + 1
            for o in range(-2, 3): a, c = x + uz * o, z + ux * o; A[a, y - 4:y, c] = b('obsidian'); A[a, y + 1:y + 8, c] = 0; put(a, y, c, b('prismarine', 2) if abs(o) < 2 else b('sclay', 10)); TOPS[a, c] = y; ROAD[a, c] = True
    # Teeth: two rows, the outer bending over the pit.
    for k in range(26):
        a = k * 2 * np.pi / 26
        if min(abs(np.cos(a)), abs(np.sin(a))) < .13: continue
        x, z = at(i, a, 33); spire(x, z, 17 + (k * 5) % 8, 2.3, lambda f, e, j: QUARTZ if rng.random() < .9 else b('sclay', 0), -np.cos(a) * .42, -np.sin(a) * .42)
    for k in range(20):
        a = k * np.pi / 10 + .15
        if min(abs(np.cos(a)), abs(np.sin(a))) < .2: continue
        x, z = at(i, a, 23); spire(x, z, 9, 1.3, lambda f, e, j: QUARTZ, -np.cos(a) * .35, -np.sin(a) * .35)
    SPOTS['ULGOROTH'] = (cx, 67, cz + 2)
    def tentacle(x, z):
        a0, h, y, bend = rng.random() * 6.28, int(rng.integers(16, 34)), int(TOPS[x, z]), rng.uniform(-3, 3)
        X, Z = float(x), float(z)
        for k in range(-2, h):
            f = max(k, 0) / h; X += np.cos(a0 + f * bend) * f * .9; Z += np.sin(a0 + f * bend) * f * .9
            blob(X, y + k * (1 - f * .25), Z, 2.4 * (1 - f) + .5, b('sclay', 10) if k % 4 else b('obsidian'), keep=0)
            if k % 4 == 2 and f < .8: put(int(X + np.cos(a0) * (2.6 * (1 - f) + .5)), int(y + k * (1 - f * .25)), int(Z + np.sin(a0) * (2.6 * (1 - f) + .5)), b('sclay', 2))
        put(int(X), int(y + h * .75) + 1, int(Z), LAMP)
    many(i, tentacle, 15, 4403, r=3, up=16, far=42)
    many(i, lambda x, z: spire(x, z, int(rng.integers(5, 14)), 1.6, lambda f, e, j: b('obsidian') if f < .7 else b('sglass', 10), rng.uniform(-.4, .4), rng.uniform(-.4, .4)), 28, 4404, r=2, far=40)
    for k in range(18):
        a = rng.random() * 6.28; x, z = at(i, a, rng.uniform(45, 95)); y = int(rng.integers(112, 140)); x < W - 8 and z < D - 8 and blob(x, y, z, rng.uniform(2, 4.5), b('sclay', 10) if k % 2 else b('obsidian'), 2.4, keep=.35)
