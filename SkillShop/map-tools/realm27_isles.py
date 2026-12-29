SPOTS = {}
SOIL = (1, 2, 3, 4, 12, 13, 80, 87, 88, 110, 121, 159, 35, 49)
def paint(i, fn, seed, scale=13):
    n, fine = smooth_noise((W, D), scale, seed, 3), smooth_noise((W, D), 4, seed + 1, 2); cx, cz = C[i]
    for x, z in own(i):
        if (x, z) in ROAD: continue
        v = fn(x, z, n[x, z] + (fine[x, z] - .5) * .22 + (rng.random() - .5) * .07, fine[x, z], np.hypot(x - cx, z - cz))
        if v is not None: top(x, z, v)
def boss(name, x, z): SPOTS[name] = (int(x), int(TOPS[x, z]) + 1, int(z))
def many(i, fn, count, seed, r=2, up=9, far=0, soil=SOIL):
    cx, cz = C[i]
    scatter(i, lambda x, z: np.hypot(x - cx, z - cz) >= far and A[x, TOPS[x, z], z] >> 4 in soil and free(x, z, r, up) and fn(x, z), count, seed=seed)

def coral():
    i = CORAL; cx, cz = C[i]; n, SEA = smooth_noise((W, D), 18, 3101, 3), 71
    # The lagoon opens around a small sand cay, reached over a boardwalk.
    for x, z, q in disc(cx, cz, 66):
        if (x, z) in ROAD and q > 57: continue
        depth = 9 * np.clip((60 + (n[x, z] - .5) * 26 - q) / 20, 0, 1) * np.clip((q - 13 - (n[x, z] - .5) * 8) / 9, 0, 1)
        t = int(TOPS[x, z]); f = SEA - int(round(depth))
        if depth < .5: continue
        A[x, f + 1:t + 12, z] = 0; A[x, f - 3:f + 1, z] = b('sand') if n[x, z] < .6 else b('clay'); A[x, f + 1:SEA + 1, z] = WATER; TOPS[x, z] = f
    for z in range(cz + 12, cz + 60):
        for o in range(-2, 3):
            if TOPS[cx + o, z] < SEA: put(cx + o, SEA + 1, z, b('planks', 1) if abs(o) < 2 else b('log', 9)); TOPS[cx + o, z] = SEA + 1; ROAD[cx + o, z] = True
        if z % 6 == 0:
            for o in (-2, 2):
                for y in range(SEA - 9, SEA + 1): get(cx + o, y, z) >> 4 in (0, 9) and put(cx + o, y, z, b('log', 1))
                put(cx + o, SEA + 2, z, b('spruce_fence')); z % 12 or put(cx + o, SEA + 3, z, GLOW)
    hues = [6, 2, 10, 14, 1, 4, 3]
    def reef(x, z):
        f = int(TOPS[x, z]); room = SEA - f
        if room < 3 or get(x, f + 1, z) != WATER: return False
        c, kind = hues[int(n[x, z] * 40) % 7], rng.integers(4)
        if kind == 0:
            for _ in range(7):
                a, r = rng.random() * 6.28, rng.random() * 2; p = (int(x + np.cos(a) * r), int(z + np.sin(a) * r))
                for h in range(1, int(rng.integers(2, room + 1))): get(p[0], f + h, p[1]) == WATER and put(p[0], f + h, p[1], b('wool', c))
        elif kind == 1:
            for h in range(1, room - 1): put(x, f + h, z, b('sclay', c))
            for dx, dz, q in disc(0, 0, 2): get(x + dx, f + room - 1, z + dz) == WATER and put(x + dx, f + room - 1, z + dz, b('wool', c))
        elif kind == 2:
            for dx, dz, q in disc(0, 0, 2):
                for h in range(1, int(3.2 - q)): get(x + dx, f + h, z + dz) == WATER and put(x + dx, f + h, z + dz, b('sclay', c))
        else: put(x, f, z, LAMP); put(x, f + 1, z, b('sglass', c)); put(x, f + 2, z, b('sglass', c))
    scatter(i, reef, 260, seed=3102)
    def palm(x, z):
        y, h = int(TOPS[x, z]), int(rng.integers(7, 12)); a = rng.random() * 6.28; X = lambda k: (int(round(x + np.cos(a) * (k / h) ** 2 * 3)), int(round(z + np.sin(a) * (k / h) ** 2 * 3)))
        for k in range(0, h + 1): put(X(k)[0], y + k, X(k)[1], b('log', 3))
        px, pz = X(h); put(px, y + h + 1, pz, b('leaves', 7))
        for k in range(8):
            t = k * .785
            for s in range(1, 6): put(int(round(px + np.cos(t) * s)), y + h + (1 if s < 3 else 0 if s < 5 else -1), int(round(pz + np.sin(t) * s)), b('leaves', 7))
        put(px + 1, y + h - 1, pz, b('log', 15)); put(px, y + h - 1, pz + 1, b('log', 15))
    paint(i, lambda x, z, v, f, q: None if q < 60 else GRASS if v > .56 else b('sandstone') if v < .3 else None, 3103)
    many(i, palm, 42, 3104, r=2, up=12, soil=(2, 12))
    flora(i, .5, .06, 3105)
    # A wreck lies on the west beach.
    sx, sz = cx - 74, cz + 18; y = int(TOPS[sx, sz])
    for k in range(-15, 16):
        w = 4.6 * (1 - abs(k / 16) ** 2.4); lift = round(abs(k) ** 1.6 / 22)
        for o in range(-5, 6):
            for h in range(0, 6):
                r = w * min(1, (h + 1.6) / 4)
                if abs(o) <= r and (abs(o) > r - 1.1 or h == 0) and not (k in (2, 3, 4, 5) and o < 0 and h > 1) and rng.random() > .06: put(sx + o + h // 3, y + h + lift, sz + k, b('planks', 5) if h % 3 else b('planks', 1))
            if abs(o) < w - 1 and k > 6 and rng.random() > .12: put(sx + o, y + 5 + lift, sz + k, b('planks', 1))
    for k in range(12): put(sx + k // 5, y + 1 + k, sz - 2, b('log', 1))
    for o in range(-5, 7): put(sx + 2, y + 9, sz - 2 + o, b('log', 9)); [put(sx + 2, y + 9 - h, sz - 2 + o, b('wool', 0)) for h in range(1, 5) if rng.random() > .3]
    for x, z, h in ((sx + 9, sz + 6, 1), (sx + 10, sz + 7, 1), (sx + 9, sz + 7, 2), (sx - 8, sz - 6, 1)): put(x, int(TOPS[x, z]) + h, z, b('planks', 1))

def clock():
    i = CLOCK; cx, cz = C[i]
    def floor(x, z, v, f, q):
        if q < 70 and (int(q) % 14 == 0): return b('iron_block') if (x + z) % 3 else b('sbrick', 3)
        return b('stone', 6) if v < .42 else b('sbrick') if v < .55 else b('sclay', 1) if v < .6 else b('stone', 5) if v < .7 else b('sclay', 12)
    paint(i, floor, 3301)
    pad(cx, cz, 21, 87, lambda x, z, q: b('gold_block') if q <= 2 or 18.5 < q <= 19.5 and int(np.degrees(np.arctan2(z - cz, x - cx))) % 30 < 8 else b('iron_block') if 17 < q <= 20 else b('sbrick', 3) if (int(q) % 5 == 0) else b('stone', 6))
    ring(cx, 87, cz, 9, 11, b('sclay', 1), teeth=12, spokes=6); boss('OVERSEER', cx + 6, cz + 9)
    # The clock tower stands on the north-west edge of the plaza and shows five past twelve on every side.
    tx, tz = cx - 34, cz - 30; pad(tx, tz, 10, 88, lambda x, z, q: b('sbrick'))
    for h in range(1, 46):
        w = 6 if h < 30 else 7 if h < 42 else 6
        for a in range(-w, w + 1):
            for c in range(-w, w + 1):
                e = max(abs(a), abs(c)); corner = min(abs(a), abs(c)) >= w - 1
                if e == w: put(tx + a, 88 + h, tz + c, b('iron_block') if corner and h % 6 == 0 else b('sclay', 7) if corner else b('sclay', 1) if h % 10 == 0 else b('brick') if (a * 7 + h * 3 + c * 5) % 9 else b('sbrick', 2))
                elif h in (1, 29, 45): put(tx + a, 88 + h, tz + c, b('planks', 5))
    for s in (-1, 1):
        for u in range(-5, 6):
            for v in range(-5, 6):
                q = np.hypot(u, v)
                if q > 5.4: continue
                t = np.degrees(np.arctan2(u, v)) % 360; hand = abs(u) < .6 and 0 <= v <= 4 or q <= 3 and abs(u - v * .6) < .6 and v >= 0
                k = b('coalblock') if hand or q <= .8 else b('gold_block') if q > 4.5 else b('sclay', 15) if 3.6 < q <= 4.5 and t % 90 < 14 else LAMP if q < 2.3 else QUARTZ
                put(tx + u * s, 88 + 36 + v, tz + 8 * s, k); put(tx + 8 * s, 88 + 36 + v, tz - u * s, k)
    for h in range(14):
        w = 7.5 - h * .55
        for a in range(-8, 9):
            for c in range(-8, 9):
                if w - 1.2 < max(abs(a), abs(c)) <= w: put(tx + a, 134 + h, tz + c, b('sclay', 9))
    fill(tx, 148, tz, tx, 153, tz, b('iron_bars')); put(tx, 148, tz, b('gold_block'))
    fill(tx - 1, 89, tz + 6, tx + 1, 92, tz + 6, 0); [put(tx, 88 + h, tz, b('glowstone')) for h in (10, 20, 33)]
    for k, (a, q, r, axis, v, t) in enumerate(((.9, 44, 9, 'x', 1, 12), (2.2, 50, 7, 'z', 12, 10), (5.4, 46, 11, 'x', 7, 14), (.15, 53, 6, 'z', 4, 10), (4.0, 58, 6, 'x', 1, 10), (2.9, 42, 5, 'z', 7, 8))):
        x, z = at(i, a, q)
        if OWNER[x, z] != i: continue
        # Standing gears sink a third into the ground.
        ring(x, int(TOPS[x, z]) + int(r * .55), z, r - 2.4, r, lambda q, t, v=v: b('sclay', v) if (int(t) // 9) % 4 else b('iron_block'), axis, 2, teeth=t, spokes=6)
    for a, q, h in ((1.45, 40, 26), (1.72, 47, 20), (5.0, 62, 22), (3.5, 60, 24), (.5, 62, 18)):
        x0, z0 = at(i, a, q); y = int(TOPS[x0, z0])
        if OWNER[x0, z0] != i: continue
        for x, z, e in disc(x0, z0, 4):
            for k in range(-2, h): e > 3 - k * 1.4 / h - .9 and e <= 4 - k * 1.4 / h and put(x, y + k, z, b('sclay', 15) if k > h - 4 else b('brick') if k % 7 else b('iron_block'))
            if e < 2.4: put(x, y + h - 3, z, b('wool', 7)); rng.random() < .5 and put(x, y + h - 2 + int(rng.integers(3)), z, b('web'))
        put(x0, y + 1, z0, GLOW)
    def pipe(x, z):
        axis, n, y = rng.integers(2), int(rng.integers(8, 16)), int(TOPS[x, z]) + 4
        pts = [(x + k * (axis == 0), z + k * (axis == 1)) for k in range(n)]
        if any(OWNER[p] != i or p in ROAD or A[p[0], y - 1:y + 2, p[1]].any() for p in pts): return False
        for k, p in enumerate(pts):
            put(p[0], y, p[1], b('sclay', 1) if k % 5 else b('gold_block'))
            if k in (0, n - 1): fill(p[0], int(TOPS[p]) + 1, p[1], p[0], y, p[1], b('sclay', 1))
    many(i, pipe, 22, 3303, r=1, up=6, far=26)
    def scrap(x, z):
        y = int(TOPS[x, z])
        for dx, dz, q in disc(0, 0, 2): [put(x + dx, y + h, z + dz, [b('iron_block'), b('sclay', 1), b('sclay', 12), b('coalblock'), b('iron_bars')][rng.integers(5)]) for h in range(1, int(3.4 - q + rng.random()))]
    many(i, scrap, 16, 3304, far=26)

def hive():
    i = HIVE; cx, cz = C[i]
    paint(i, lambda x, z, v, f, q: GRASS if v > .36 else b('dirt', 1) if f < .5 else GRASS, 3401)
    hexd = lambda a, c: max(abs(a), abs(a) * .5 + abs(c) * .866)
    def comb(x0, z0, r, h, y=None, fillv=None):
        y = int(min(TOPS[x0 - r:x0 + r + 1, z0 - r:z0 + r + 1].min(), TOPS[x0, z0])) if y is None else y
        for a in range(-r - 1, r + 2):
            for c in range(-r - 1, r + 2):
                e = hexd(a, c)
                if e > r + .3: continue
                for k in range(-2, h + 1):
                    if e > r - .9: put(x0 + a, y + k, z0 + c, b('sclay', 4) if (k + a) % 4 else b('sclay', 1))
                    elif k < h: put(x0 + a, y + k, z0 + c, fillv or (b('sglass', 4) if k == h - 1 else GLOW if k == h - 2 else b('sclay', 1)))
    for a0, q0 in ((.75, 47), (2.3, 50), (3.95, 46), (5.5, 50)):
        x0, z0 = at(i, a0, q0)
        for u, v, h in ((0, 0, 9), (9, 0, 6), (-9, 0, 5), (4.5, 7.8, 4), (-4.5, 7.8, 7), (4.5, -7.8, 7), (-4.5, -7.8, 3)):
            x, z = int(round(x0 + u)), int(round(z0 + v))
            if (OWNER[x - 5:x + 6, z - 5:z + 6] == i).all() and not any((x + p, z + r) in ROAD for p in (-5, 0, 5) for r in (-5, 0, 5)): comb(x, z, 5, h)
    # The queen's hive: a banded skep on a hill of honeycomb with a way in on each side.
    pad(cx, cz, 17, 82, lambda x, z, q: b('sclay', 4) if hexd((x - cx + 104) % 8 - 4, (z - cz + 105) % 7 - 3) > 3 else b('sclay', 1) if q < 12 else b('hay'))
    for h in range(0, 34):
        R = 12.5 * np.sqrt(max(0, 1 - ((h - 9) / 25) ** 2)) + (.7 if h % 5 < 3 else -.4)
        for x, z, q in disc(cx, cz, 14):
            if R - 2 < q <= R and not (h < 6 and min(abs(x - cx), abs(z - cz)) <= 2): put(x, 83 + h, z, b('hay') if h % 5 < 3 else b('sclay', 1))
            elif q <= R - 2 and h == 26: put(x, 83 + h, z, b('sclay', 4))
    for k in range(6):
        a = k * 1.047; x, z = int(cx + np.cos(a) * 8), int(cz + np.sin(a) * 8)
        for h in range(14, 26): put(x, 83 + h, z, b('sglass', 4) if h > 15 else GLOW)
    put(cx, 82, cz, GLOW); boss('MATRIARCH', cx + 4, cz + 4)
    def sunflower(x, z): y = int(TOPS[x, z]); A[x, y, z] == GRASS and (put(x, y + 1, z, b('dplant', 0)), put(x, y + 2, z, b('dplant', 8)))
    many(i, sunflower, 260, 3402, r=0, up=4, soil=(2,))
    many(i, lambda x, z: tree(x, z, 0 if rng.random() < .6 else 2, .9 + rng.random() * .4), 34, 3403, r=3, far=26, soil=(2, 3))
    flora(i, .5, .3, 3404)

def autumn():
    i = AUTUMN; cx, cz = C[i]
    paint(i, lambda x, z, v, f, q: GRASS if v > .42 else b('dirt', 2) if f > .5 else b('dirt', 1), 3501)
    for k, (a, q, rx, rz) in enumerate(((.8, 48, 13, 9), (3.8, 46, 10, 9))): pond(*at(i, a, q), rx, rz, seed=3505 + k)
    for a, q, rot, floors in ((2.35, 40, 0, 2), (5.5, 36, 0, 1), (2.75, 56, 1, 1)): x, z = at(i, a, q); house(x, z, rot, 9, 9, floors, 'spruce', ('sclay', 1), 'brick_stairs')
    # One ancient tree shelters the crossroads.
    y = int(TOPS[cx + 12, cz + 12]); x0, z0 = cx + 14, cz + 14
    for h in range(-3, 24):
        r = 2.6 + 2.2 * max(0, 1 - h / 6)
        for x, z, q in disc(x0, z0, 5):
            if q <= r: put(x, y + h, z, b('log', 12 | 1))
    for k in range(11):
        a = k * .571; ln_ = 9 + k % 4 * 2
        for s in np.linspace(0, 1, 30): put(int(x0 + np.cos(a) * ln_ * s), int(y + 17 + k % 3 * 2 + s * 6), int(z0 + np.sin(a) * ln_ * s), b('log', 13))
        blob(x0 + np.cos(a) * ln_, y + 24 + k % 3 * 2, z0 + np.sin(a) * ln_, 5, b('wool', [1, 14, 4][k % 3]), 3.4, keep=.4)
    blob(x0, y + 28, z0, 8, b('wool', 1), 4.5, keep=.4)
    pal = [[b('wool', 1), b('wool', 1), b('sclay', 1)], [b('wool', 14), b('sclay', 14)], [b('wool', 4), b('wool', 1)], [b('wool', 4), b('sclay', 4)]]
    many(i, lambda x, z: leafy(x, z, b('log', [0, 1, 2][rng.integers(3)]), pal[rng.choice(4, p=[.4, .25, .2, .15])], int(rng.integers(5, 10)), 2.6 + rng.random() * .8, 4), 230, 3502, r=2, up=12, soil=(2, 3))
    many(i, lambda x, z: tree(x, z, 1, .8 + rng.random() * .4), 26, 3503, soil=(2, 3))
    many(i, lambda x, z: put(x, int(TOPS[x, z]) + 1, z, b('pumpkin', rng.integers(4))), 50, 3504, r=0, up=3, soil=(2,))
    flora(i, .4, .03, 3506)

def terrace():
    i = TERRACE; cx, cz = C[i]; n = smooth_noise((W, D), 20, 3601, 2)
    for x, z in own(i):
        if (x, z) in ROAD: continue
        q = np.hypot(x - cx, z - cz); step = np.clip((80 - q + (n[x, z] - .5) * 10) / 11, 0, 5.99); k = int(step); frac = step - k; y = 76 + k * 3; t = int(TOPS[x, z]); a = np.degrees(np.arctan2(z - cz, x - cx)) % 360
        A[x, min(t, y) - 1:y + 1, z] = DIRT; A[x, y + 1:max(t, y) + 5, z] = 0; TOPS[x, z] = y
        if frac < .13 and k: A[x, y - 3:y + 1, z] = b('mossy') if rng.random() < .3 else b('sbrick'); continue
        if frac < .24 or frac > .94 or k == 0 or a % 45 < 90 / max(q, 8): A[x, y, z] = GRASS; continue
        if .54 < frac < .62: A[x, y, z] = WATER; A[x, y - 1, z] = b('clay'); continue
        crop = [('wheat', 7), ('carrots', 7), ('potatoes', 7), ('wart', 3), ('wheat', 7), ('melon', 0), ('pumpkin', 0), ('carrots', 7)][(int(a // 45) + k * 3) % 8]
        if crop[0] == 'wart': A[x, y, z] = b('soulsand'); A[x, y + 1, z] = b('wart', 3)
        elif crop[0] in ('melon', 'pumpkin'): A[x, y, z] = GRASS; A[x, y + 1, z] = b(crop[0]) if rng.random() < .3 else 0
        else: A[x, y, z] = b('farmland', 7); A[x, y + 1, z] = b(crop[0], 7)
    # Water next to a drop needs a rim.
    for x, z in own(i):
        y = int(TOPS[x, z])
        if A[x, y, z] == WATER and any(get(x + a, y, z + c) == 0 for a, c in ((1, 0), (-1, 0), (0, 1), (0, -1))): A[x, y, z] = GRASS
    # Stairs climb the terraces along the four roads.
    for ux, uz in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        y = None
        for q in range(86, 13, -1):
            x, z = cx + ux * q, cz + uz * q
            if OWNER[x, z] != i: continue
            g = 76 + 3 * int(np.clip((80 - q) / 11, 0, 5.99)); y = int(TOPS[x, z]) if y is None else y + int(np.clip(g - y, -1, 1))
            for o in range(-3, 4):
                a, c = x + (o if ux == 0 else 0), z + (o if uz == 0 else 0)
                A[a, y - 4:y, c] = b('sbrick'); A[a, y + 1:y + 6, c] = 0; A[a, y, c] = b('sbrick') if abs(o) == 3 else b('stone', 6) if q % 4 else b('stone', 5); TOPS[a, c] = y; ROAD[a, c] = True
                if abs(o) == 3 and q % 9 == 0: put(a, y + 1, c, b('sbrick', 3)); put(a, y + 2, c, GLOW)
    # Pagoda on the top terrace, open at the bottom.
    P = 91; pad(cx, cz, 13, P, lambda x, z, q: b('stone', 6) if q > 11 else b('planks', 1) if q < 9 else b('stone', 5), 1)
    y = P
    for k in range(4):
        w = 7 - k
        for h in range(1, 6):
            for a in (-w, w):
                for c in (-w, w): put(cx + a, y + h, cz + c, b('log', 1) if k == 0 else b('sclay', 14))
            if k:
                for u in range(-w + 1, w):
                    for s in (-w, w):
                        v = b('sglass', 0) if u % 3 == 0 and h in (2, 3, 4) else b('sclay', 0)
                        put(cx + u, y + h, cz + s, v); put(cx + s, y + h, cz + u, v)
        for j, e in enumerate((w + 3, w + 1.4, w)):
            for a in range(-w - 3, w + 4):
                for c in range(-w - 3, w + 4):
                    m = max(abs(a), abs(c)); flare = min(abs(a), abs(c)) >= w + 1.5
                    if m <= e: put(cx + a, y + 6 + j + (1 if flare and j == 0 else 0), cz + c, b('sclay', 14) if m > e - 2.2 else b('planks', 5))
        for a in (-w - 2, w + 2):
            for c in (-w - 2, w + 2): put(cx + a, y + 5, cz + c, GLOW)
        put(cx, y + 5, cz, GLOW); y += 8
    fill(cx, y + 1, cz, cx, y + 5, cz, b('gold_block'))
    many(i, lambda x, z: leafy(x, z, b('log2', 1), [b('wool', 6), b('wool', 6), b('wool', 2)], int(rng.integers(5, 8)), 2.7, 4), 46, 3602, r=1, up=12, far=15, soil=(2,))
    flora(i, .3, .12, 3603)

def mush():
    i = MUSH; cx, cz = C[i]
    paint(i, lambda x, z, v, f, q: b('mycelium') if v > .4 else b('dirt', 2) if f > .5 else b('sclay', 9), 3701)
    for k, (a, q, rx, rz) in enumerate(((.75, 46, 12, 9), (2.5, 50, 10, 9), (4.1, 48, 12, 10), (5.4, 56, 9, 7))): pond(*at(i, a, q), rx, rz, seed=3702 + k)
    for x, z in own(i):
        for y in range(int(TOPS[x, z]) - 5, int(TOPS[x, z])):
            if A[x, y, z] in (b('sand'), b('clay')) and get(x, y + 1, z) == WATER and rng.random() < .16: A[x, y, z] = LAMP
    def cap(x, z, h, r, red, y=None):
        y = int(TOPS[x, z]) if y is None else y; w = 0 if r < 4 else 1 if r < 8 else 2; name = 'redshroom' if red else 'brownshroom'
        for k in range(-2, h):
            for a in range(-w, w + 1):
                for c in range(-w, w + 1):
                    if abs(a) + abs(c) <= w + (w == 1 and k < 2) or w == 2 and abs(a) + abs(c) <= 3: put(x + a, y + k, z + c, b('brownshroom', 15))
        tall = r * (.85 if red else .4)
        for dx, dz, q in disc(0, 0, r):
            if q > r + .2: continue
            top_ = y + h + int(round(tall * np.sqrt(max(0, 1 - (q / (r + .4)) ** 2)))); low = y + h - (1 if q > r - 1.2 else 0) - (int(r / 4) if red and q > r - 1.2 else 0)
            for k in range(low if q > r - 1.6 else top_ - 1, top_ + 1): put(x + dx, k, z + dz, b(name, 14) if (dx * 5 + dz * 3 + k * 7) % 17 or not red else b('wool', 0))
            if q < r - 2 and (dx * 3 + dz * 7) % 11 == 0 and r > 3: put(x + dx, top_ - 2, z + dz, GLOW)
    for k, (a, q, h, r) in enumerate(((.35, 33, 30, 13), (1.95, 36, 24, 11), (3.5, 38, 34, 14), (4.75, 34, 22, 10), (5.8, 38, 27, 12), (1.2, 60, 18, 8), (2.9, 62, 20, 9))): x, z = at(i, a, q); cap(x, z, h, r, k % 2 == 0)
    many(i, lambda x, z: cap(x, z, int(rng.integers(4, 12)), int(rng.integers(2, 6)), rng.random() < .45), 60, 3706, r=3, up=14, far=20)
    many(i, lambda x, z: put(x, int(TOPS[x, z]) + 1, z, b('brown_mush') if rng.random() < .6 else b('red_mush')), 300, 3707, r=0, up=3, soil=(110,))
    pad(cx, cz, 20, 81, lambda x, z, q: LAMP if q < 1.5 or 15 < q <= 16 and int(np.degrees(np.arctan2(z - cz, x - cx))) % 24 < 5 else b('mossy') if 17 < q <= 19 or 7 < q <= 8 else b('mycelium') if rng.random() < .6 else b('dirt', 2))
    boss('MYCELIA', cx, cz + 4)

def bone():
    i = BONE; cx, cz = C[i]; RED = b('sand', 1); Q = lambda j=0: QUARTZ if rng.random() < .8 else b('sclay', 0)
    paint(i, lambda x, z, v, f, q: RED if v > .36 else b('sclay', 1) if f > .5 else b('sclay', 12), 3801)
    for x, z in own(i):
        y = int(TOPS[x, z]); band = A[x, max(0, y - 30):y, z]; ys = np.arange(max(0, y - 30), y); m = band > 0
        band[m] = np.array([b('sclay', c) for c in (1, 1, 14, 12, 1, 0, 4, 1, 12)], np.uint16)[ys[m] // 2 % 9]
    # The spine runs corner to corner in a long curve. Ribs arch over the ground, the skull faces the east bridge.
    P = lambda t: (cx - 58 + 106 * t, cz + 34 - 66 * t + np.sin(t * 5) * 9)
    ground = lambda x, z: int(TOPS[int(x), int(z)]) if OWNER[int(x), int(z)] == i else 78
    for t in np.linspace(0, .84, 170):
        x, z = P(t); y = ground(x, z) + 3 + 11 * np.sin(np.pi * min(1, t * 1.12)) ** .8
        r = 1.5 + 1.1 * np.sin(np.pi * min(1, t * 1.1))
        blob(x, y, z, r, Q(), keep=0)
    for k in range(13):
        t = .16 + k * .048; x, z = P(t); x2, z2 = P(t + .01); u = np.array([x2 - x, z2 - z]); u /= np.hypot(*u); nx, nz = -u[1], u[0]
        y = ground(x, z) + 3 + 11 * np.sin(np.pi * min(1, t * 1.12)) ** .8; size = 9 + 9 * np.sin(np.pi * (k + 1) / 14)
        for s in (-1, 1):
            if k in (4, 9) and s > 0: continue
            for f in np.linspace(0, 1, 60):
                a = f * 2.5; w = np.sin(a) * size * s if a < 1.57 else np.sin(a) * size * s; px, pz = x + nx * w, z + nz * w; py = y - (1 - np.cos(a)) * (y - ground(x, z) + 1) * .58
                for e in (0, 1): put(int(px), int(py) + e, int(pz), Q()); put(int(px + u[0]), int(py) + e, int(pz + u[1]), Q())
    sx, sz = map(int, P(.93)); sy = ground(sx, sz)
    for a in range(-11, 14):
        for c in range(-9, 10):
            for h in range(0, 18):
                q = (a / 10.5) ** 2 + (c / 8.5) ** 2 + ((h - 8) / 8.8) ** 2; jaw = a > 4 and h < 11 and abs(c) <= 6 and a < 13
                if not (q <= 1 or jaw): continue
                hollow = q < .62 or jaw and h in (3, 4) and a > 6
                eye = a > 2 and 8 <= h <= 12 and 2 <= abs(c) <= 6; nose = a > 8 and 6 <= h <= 8 and abs(c) <= 1; tooth = jaw and h in (2, 5) and c % 2 and a > 11
                put(sx + a, sy + h, sz + c, b('coalblock') if (eye or nose) and q > .55 and q < .8 else 0 if hollow or eye or nose or tooth else Q())
    for c in (-4, 4): put(sx + 6, sy + 10, sz + c, b('redstone_block', 0) if 'redstone_block' in B else GLOW); put(sx + 6, sy + 9, sz + c, GLOW)
    def claw(x, z):
        a, h, y = rng.random() * 6.28, int(rng.integers(6, 15)), int(TOPS[x, z])
        for k in range(-2, h):
            f = k / h; r = 1.7 * (1 - max(0, f)) + .4; X, Z = x + np.cos(a) * f * f * h * .7, z + np.sin(a) * f * f * h * .7; blob(X, y + k, Z, r, Q(), keep=0)
    many(i, claw, 26, 3802, r=2, up=12, far=22)
    def mesa(x, z):
        y, h, R = int(TOPS[x, z]), int(rng.integers(7, 17)), int(rng.integers(4, 7))
        for dx, dz, q in disc(0, 0, R):
            for k in range(-3, h): q <= R - k * .12 + rng.random() * .7 and (x + dx, z + dz) not in ROAD and put(x + dx, y + k, z + dz, b('sclay', (1, 14, 1, 12, 4, 0, 1)[(y + k) // 2 % 7]))
            TOPS[x + dx, z + dz] = max(TOPS[x + dx, z + dz], y + h - 1) if q <= R - h * .12 else TOPS[x + dx, z + dz]
    many(i, mesa, 13, 3803, r=6, up=9, far=34)
    many(i, lambda x, z: put(x, int(TOPS[x, z]) + 1, z, b('deadbush')), 150, 3804, r=0, up=3, soil=(12,))
    boss('COLOSSUS', cx + 8, cz + 26)
