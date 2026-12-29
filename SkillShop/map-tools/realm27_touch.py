
FARM, WOOD, MINE, GRAVE, WEB, CINDER, VOID = 1, 2, 3, 4, 5, 6, 7
from isles import DUNES, STAR, FEN
KEEP = [(l[1], l[3]) for l in (s.split() for s in open('spawns26.txt')) if l[0].split('_')[0] in ('WARP', 'NPC', 'BOSS')]
KEEP = [(int(x) + 512, int(z) + 512) for x, z in KEEP]
def touch():
    for x, z in KEEP:
        for a, c, q in disc(x, z, 5): ROAD[a, c] = True
    P, nat = np.pad, (2, 3, 12, 87, 88, 121, 110)
    # Two kinds of ground meet in a ragged edge instead of a ruled line.
    for i in (GRAVE, WEB, CINDER, VOID, DUNES, STAR, FARM, MINE, FEN):
        X, Z = np.nonzero(OWNER == i); Y = TOPS[X, Z]; v = A[X, Y, Z]; ok = np.isin(v >> 4, nat) | (v == STONE) | (v == b('stone', 5))
        for _ in range(2):
            a, c = X + rng.integers(-2, 3, len(X)), Z + rng.integers(-2, 3, len(X)); y2 = TOPS[a, c]; w = A[a, y2, c]
            m = ok & (OWNER[a, c] == i) & (np.isin(w >> 4, nat) | (w == STONE) | (w == b('stone', 5))) & (w != v) & (rng.random(len(X)) < .3) & (A[X, Y, Z] == v) & (np.isin(A[X, Y + 1, Z] >> 4, (0, 31, 32, 37, 38, 78)))
            A[X[m], Y[m], Z[m]] = w[m]
    C.update({k: v for k, v in {FARM: (238, 528), GRAVE: (300, 270), WEB: (706, 246), MINE: (800, 520), VOID: (520, 132), DUNES: (905, 104)}.items()})
    def boulder(x, z, v, r=2):
        y = int(TOPS[x, z]); [blob(x + rng.integers(-1, 2), y + 1, z + rng.integers(-1, 2), rng.uniform(1.2, r), v[rng.integers(len(v))], 1.6) for _ in range(3)]
    def dead(x, z, wood, webs=0, lo=5, hi=10):
        y, h = int(TOPS[x, z]), int(rng.integers(lo, hi)); fill(x, y + 1, z, x, y + h, z, wood)
        for _ in range(4):
            a, k0 = rng.random() * 6.28, int(rng.integers(h // 2, h)); X, Zz = x, z
            for s in range(1, int(rng.integers(3, 6))):
                X, Zz = int(round(x + np.cos(a) * s)), int(round(z + np.sin(a) * s)); put(X, y + k0 + s // 2, Zz, wood & ~15 | 12 | wood & 3)
                if webs and rng.random() < .6: get(X, y + k0 + s // 2 - 1, Zz) == 0 and put(X, y + k0 + s // 2 - 1, Zz, b('web'))
            if webs and rng.random() < .35:
                top_ = y + k0 + 1
                if top_ - 6 > TOPS[X, Zz]: put(X, top_ - 1, Zz, b('web')); fill(X, top_ - 4, Zz, X, top_ - 2, Zz, b('wool', 0)); put(X, top_ - 5, Zz, b('web'))
    # ---- Webspire
    n = smooth_noise((W, D), 11, 2711, 3)
    for x, z in own(WEB):
        y = int(TOPS[x, z]); v = A[x, y, z]
        if v in (STONE, b('stone', 5), GRASS, DIRT, b('dirt', 1), b('dirt', 2)) and y > 88: A[x, y, z] = b('dirt', 2) if n[x, z] > .6 else b('stone', 5) if n[x, z] < .42 else b('sclay', 9) if n[x, z] < .5 else b('mossy') if rng.random() < .3 else b('stone')
    I_ = A[600:812, :, 140:352]; wool = np.argwhere(I_ == b('wool', 0))
    for x, y, z in wool[rng.random(len(wool)) < .5]:
        a, h, c = [(1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1), (0, 1, 0)][rng.integers(5)]
        if I_[x + a, y + h, z + c] == 0: I_[x + a, y + h, z + c] = b('web')
    many(WEB, lambda x, z: dead(x, z, b('log2', 1) if rng.random() < .5 else b('log', 1), 1, 6, 12), 60, 2712, r=2, up=12, soil=(1, 2, 3, 48, 159))
    many(WEB, lambda x, z: boulder(x, z, [b('mossy'), b('stone', 5), STONE], 2.6), 46, 2713, r=2, soil=(1, 2, 3, 48, 159))
    many(WEB, lambda x, z: put(x, int(TOPS[x, z]) + 1, z, b('web')), 170, 2714, r=0, up=3, soil=(1, 2, 3, 48, 159))
    flora(WEB, .14, .004, 2715)
    # ---- Barrowfield
    def grave(x, z):
        y, k = int(TOPS[x, z]), rng.integers(4)
        if any(TOPS[x + a, z + c] != y for a in range(-1, 2) for c in range(0, 4)): return False
        v = [b('sbrick'), b('mossy'), b('sbrick', 1), b('stone', 5)][k]; put(x, y + 1, z, v); put(x, y + 2, z, v if k != 1 else b('slab', 3))
        if k == 0: put(x, y + 3, z, b('slab', 5))
        if k == 3: put(x - 1, y + 1, z, v); put(x + 1, y + 1, z, v)
        for c in (1, 2): A[x, y, z + c] = b('dirt', 1) if rng.random() < .7 else b('dirt', 2)
        rng.random() < .3 and put(x, y + 1, z + 1, b('flower', 0) if rng.random() < .5 else b('brown_mush')); return True
    many(GRAVE, grave, 95, 2720, r=2, up=6, soil=(2, 3))
    def plot(x, z):
        r, y = int(rng.integers(3, 6)), int(TOPS[x, z])
        for a in range(-r, r + 1):
            for c in range(-r, r + 1):
                if max(abs(a), abs(c)) == r and not (c == r and abs(a) < 2) and rng.random() > .14 and (x + a, z + c) not in ROAD:
                    t = int(TOPS[x + a, z + c]); get(x + a, t + 1, z + c) in (0, b('tallgrass', 1)) and put(x + a, t + 1, z + c, b('sbrick') if abs(a) == r and abs(c) == r else b('iron_bars'))
                    if abs(a) == r and abs(c) == r: put(x + a, t + 2, z + c, b('sbrick')); put(x + a, t + 3, z + c, GLOW if a == c else b('slab', 5))
    many(GRAVE, plot, 9, 2721, r=6, up=8, soil=(2, 3))
    many(GRAVE, lambda x, z: dead(x, z, b('log2', 1)), 34, 2722, r=2, up=11, soil=(2, 3))
    many(GRAVE, lambda x, z: boulder(x, z, [b('mossy'), b('stone', 5)]), 24, 2723, soil=(1, 2, 3))
    # ---- Quarry
    n = smooth_noise((W, D), 13, 2730, 3)
    for x, z in own(MINE):
        y = int(TOPS[x, z]); steep = max(abs(int(TOPS[x + a, z + c]) - y) for a, c in ((2, 0), (-2, 0), (0, 2), (0, -2)))
        if A[x, y, z] in (STONE, b('stone', 5), b('stone', 1), b('stone', 3)) and A[x, y + 1, z] == 0 and np.hypot(x - 812, z - 520) > 46:
            if n[x, z] + rng.random() * .06 > .5 and steep < 4 and y < 132: A[x, y, z] = GRASS; A[x, y - 1, z] = DIRT
            elif n[x, z] < .38: A[x, y, z] = b('stone', 5)
            elif n[x, z] > .47: A[x, y, z] = b('dirt', 1)
    far = lambda f: lambda x, z: np.hypot(x - 812, z - 520) > 48 and f(x, z)
    many(MINE, far(lambda x, z: tree(x, z, 1, .8 + rng.random() * .5)), 110, 2731, r=1, up=14, soil=(2,))
    many(MINE, far(lambda x, z: boulder(x, z, [STONE, b('stone', 5), b('mossy')], 2.8)), 45, 2732, soil=(1, 2, 3)); flora(MINE, .4, .03, 2733)
    # ---- Hollow Spire
    VC = lambda f, e, j: b('sglass', 10) if e and f > .3 else LAMP if f > .2 and rng.random() < .35 else b('sclay', 10) if f > .15 else b('obsidian')
    n = smooth_noise((W, D), 12, 2740, 3)
    for x, z in own(VOID):
        y = int(TOPS[x, z])
        if A[x, y, z] == b('endstone') and n[x, z] + rng.random() * .05 < .4: A[x, y, z] = b('obsidian') if n[x, z] < .33 else b('sclay', 10) if n[x, z] < .37 else b('sclay', 4)
    many(VOID, lambda x, z: spire(x, z, int(rng.integers(7, 22)), rng.uniform(1.1, 2.4), VC, rng.uniform(-.3, .3), rng.uniform(-.3, .3)), 36, 2741, r=3, up=9, far=28, soil=(121, 49, 159))
    many(VOID, lambda x, z: column(x, z, int(rng.integers(8, 26)), b('obsidian'), LAMP), 9, 2742, r=2, far=30, soil=(121, 49, 159))
    for k in range(20):
        a = rng.random() * 6.28; x, z = at(VOID, a, rng.uniform(34, 92)); y = int(rng.integers(112, 136)); r = rng.uniform(2, 5); blob(x, y, z, r, b('endstone'), r * .7, keep=.3); k % 2 and spire(x, z, int(r * 3), 1, VC, y=y + 2)
    # ---- Dunes
    n = smooth_noise((W, D), 24, 2750, 2)
    for x, z in own(DUNES):
        y = int(TOPS[x, z])
        if A[x, y, z] == b('sand') and (x, z) not in ROAD:
            w = np.sin((x * .8 + z * .6 + n[x, z] * 40) * .62)
            if w > .55: A[x, y, z] = b('sandstone') if w > .86 and rng.random() < .75 else b('sand')
            elif w < -.8 and n[x, z] > .5: A[x, y, z] = b('sclay', 4)
    def palm(x, z):
        y, h = int(TOPS[x, z]), int(rng.integers(6, 11)); a = rng.random() * 6.28; X = lambda k: (int(round(x + np.cos(a) * (k / h) ** 2 * 3)), int(round(z + np.sin(a) * (k / h) ** 2 * 3)))
        for k in range(h + 1): put(X(k)[0], y + k, X(k)[1], b('log', 3))
        px, pz = X(h); put(px, y + h + 1, pz, b('leaves', 7))
        for k in range(8):
            for s in range(1, 6): put(int(round(px + np.cos(k * .785) * s)), y + h + (1 if s < 3 else 0 if s < 5 else -1), int(round(pz + np.sin(k * .785) * s)), b('leaves', 7))
    def oasis(x, z):
        ys = TOPS[x - 7:x + 8, z - 7:z + 8]
        if ys.max() - ys.min() > 4: return False
        pond(x, z, 6, 5, seed=2751 + x)
        for a, c, q in disc(x, z, 11):
            if get(a, int(TOPS[a, c]), c) == b('sand') and rng.random() < 1.4 - q / 11 and get(a, int(TOPS[a, c]) + 1, c) == 0: top(a, c, GRASS)
        for _ in range(9):
            a = rng.random() * 6.28; p = (int(x + np.cos(a) * 8.5), int(z + np.sin(a) * 8)); A[p[0], TOPS[p], p[1]] in (GRASS, b('sand')) and get(p[0], int(TOPS[p]) + 1, p[1]) == 0 and palm(*p)
        return True
    many(DUNES, oasis, 3, 2752, r=5, up=5, soil=(12,))
    many(DUNES, palm, 12, 2753, r=3, up=12, soil=(12,)); flora(DUNES, .3, .02, 2754)
    many(DUNES, lambda x, z: boulder(x, z, [b('sandstone'), b('sandstone', 2)], 2.6), 26, 2755, soil=(12,))
    # ---- Farm
    def stack(x, z):
        y = int(TOPS[x, z])
        for a in range(-1, 2):
            for c in range(-1, 2): fill(x + a, y + 1, z + c, x + a, y + (3 if a == 0 == c else 2 if a * c == 0 else 1), z + c, b('hay'))
    many(FARM, stack, 24, 2760, r=2, up=5, soil=(2,))
    many(FARM, lambda x, z: tree(x, z, 0 if rng.random() < .7 else 2, .8 + rng.random() * .4), 30, 2761, r=2, up=12, soil=(2,))
    def hedge(x, z):
        ax, m = rng.integers(2), int(rng.integers(5, 12)); pts = [(x + k * (ax == 0), z + k * (ax == 1)) for k in range(m)]
        if any(p in ROAD or A[p[0], TOPS[p], p[1]] != GRASS or get(p[0], int(TOPS[p]) + 1, p[1]) >> 4 not in (0, 31, 37, 38) for p in pts): return False
        for p in pts: put(p[0], int(TOPS[p]) + 1, p[1], b('leaves', 4)); return True
    many(FARM, hedge, 40, 2762, r=0, up=4, soil=(2,)); flora(FARM, .3, .06, 2763)
