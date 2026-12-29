from island import *

WOODS = {'oak': (0, 'oak_stairs', ('log', 0), 'fence', 64), 'spruce': (1, 'spruce_stairs', ('log', 1), 'spruce_fence', 193),
         'dark': (5, 'dark_stairs', ('log2', 1), 'dark_fence', 197), 'birch': (2, 'birch_stairs', ('log', 2), 'fence', 194)}


def stonemix():
    return b(*[('cobble', 0), ('stone', 5), ('cobble', 0), ('sbrick', 0), ('mossy', 0), ('stone', 6)][rng.integers(6)])


def foundation(f, x0, z0, x1, z1):
    for x in range(x0, x1 + 1):
        for z in range(z0, z1 + 1):
            px, py, pz = f.pos(x, 0, z)
            for y in range(py, max(py - 14, 1), -1):
                if y < py and get(px, y, pz) >> 4 not in (0, 31, 9):
                    break
                put(px, y, pz, stonemix())


def gable(f, x0, x1, z0, z1, y, stairs, fillv, ridge):
    """Ridge runs along x; eaves overhang one block on every side."""
    z0 -= 1; z1 += 1
    k = 0
    while z0 + k <= z1 - k:
        a, c = z0 + k, z1 - k
        for x in range(x0 - 1, x1 + 2):
            if a == c:
                f.set(x, y + k, a, ridge)
            else:
                f.stair(x, y + k, a, stairs, 'S'); f.stair(x, y + k, c, stairs, 'N')
                if x in (x0 - 1, x1 + 1) and a + 1 < c:
                    f.stair(x, y + k, a + 1, stairs, 'N', True); f.stair(x, y + k, c - 1, stairs, 'S', True)
        for x in (x0, x1):
            for z in range(a + 1, c):
                f.set(x, y + k, z, fillv)
        k += 1
    mid = (z0 + z1) // 2
    if k > 3:
        for x in (x0, x1):
            f.set(x, y + 1, mid, b('glass')); f.set(x, y + 2, mid, b('glass'))
    return y + k - 1


def house(x, z, rot, w=9, d=9, floors=2, wood='spruce', wall=('sclay', 0), roof=None, chimney=True, y=None, kind='home'):
    hw, hd = w // 2, d // 2
    y = y if y is not None else int(TOPS[x, z])
    level(x, z, (hw if rot % 2 == 0 else hd) + 1, (hd if rot % 2 == 0 else hw) + 1, y, 4)
    f = Frame(x, y, z, rot)
    pm, stairs, lg, fence, door = WOODS[wood]
    roof = roof or stairs
    f.box(-hw - 1, 1, -hd - 1, hw + 1, 5 * floors + hd + 4, hd + 1, 0)
    foundation(f, -hw, -hd, hw, hd)
    f.box(-hw + 1, 0, -hd + 1, hw - 1, 0, hd - 1, b('planks', pm))
    top = 0
    for fl in range(floors):
        base = fl * 5
        o = 1 if fl else 0
        X, Z = hw + o, hd + o
        if fl:
            for a in range(-X, X + 1):
                for c in range(-Z, Z + 1):
                    f.set(a, base, c, b('planks', pm))
            for a in range(-X, X + 1):
                f.log(a, base, -Z, 'x', *lg); f.log(a, base, Z, 'x', *lg)
            for c in range(-Z, Z + 1):
                f.log(-X, base, c, 'z', *lg); f.log(X, base, c, 'z', *lg)
            for a in range(-X + 1, X, 3):
                f.stair(a, base - 1, Z, stairs, 'N', True); f.stair(a, base - 1, -Z, stairs, 'S', True)
        for h in range(1, 5):
            for a in range(-X, X + 1):
                for c in range(-Z, Z + 1):
                    if abs(a) == X or abs(c) == Z:
                        corner = abs(a) == X and abs(c) == Z
                        f.set(a, base + h, c, 0)
                        if corner or (fl and ((abs(c) == Z and a == 0 and w > 8) or (abs(a) == X and c == 0 and d > 8))):
                            f.log(a, base + h, c, 'y', *lg)
                        else:
                            f.set(a, base + h, c, stonemix() if fl == 0 and h < 4 else b('planks', pm) if fl == 0 else b(*wall))
        if fl:
            for a in (-X + 1, X - 1):
                for zz in (-Z, Z):
                    f.set(a, base + 1, zz, b(lg[0], lg[1] | 12)); f.set(a, base + 4, zz, b(lg[0], lg[1] | 12))
        for a in range(-X + 2, X - 1, 3):
            for zz, face in ((Z, 'S'), (-Z, 'N')):
                if fl == 0 and zz == Z and abs(a) <= 1:
                    continue
                f.set(a, base + 2, zz, b('pane')); f.set(a, base + 3, zz, b('pane'))
                if a + 1 < X:
                    f.set(a + 1, base + 2, zz, b('pane')); f.set(a + 1, base + 3, zz, b('pane'))
                if fl:
                    f.set(a, base + 1, zz + (1 if zz > 0 else -1), b('leaves', 4)); f.set(a + 1, base + 1, zz + (1 if zz > 0 else -1), b('leaves', 5))
        for c in range(-Z + 2, Z - 1, 3):
            for xx in (-X, X):
                f.set(xx, base + 2, c, b('pane')); f.set(xx, base + 3, c, b('pane'))
        f.set(-X + 1, base + 4, -Z + 1, b('glowstone')); f.set(X - 1, base + 4, Z - 1, b('glowstone'))
        top = base + 5
    f.box(-hw + 1, 1, -hd + 1, hw - 1, 4, hd - 1, 0)
    f.set(-hw + 1, 4, -hd + 1, b('glowstone')); f.set(hw - 1, 4, hd - 1, b('glowstone'))
    X, Z = hw + (floors > 1), hd + (floors > 1)
    for a in range(-X, X + 1):
        for c in range(-Z, Z + 1):
            f.set(a, top, c, b('planks', pm))
    gable(f, -X, X, -Z, Z, top, roof, b(*wall), b({'brick_stairs': 'brick', 'sbrick_stairs': 'sbrick'}.get(roof, 'planks'), 0 if roof in ('brick_stairs', 'sbrick_stairs') else pm))
    f.door(0, 1, hd, 'N', door)
    f.set(0, 3, hd, b(lg[0], lg[1] | 12))
    f.stair(0, 0, hd + 1, 'cobble_stairs', 'N')
    f.torch(-1, 3, hd + 1, 'S'); f.torch(1, 3, hd + 1, 'S')
    if chimney:
        for h in range(1, top + hd + 3):
            f.set(hw - 1 if w > 7 else hw, h, -hd + 1, b('brick') if h > 4 else b('cobble'))
        f.set(hw - 1 if w > 7 else hw, top + hd + 3, -hd + 1, b('brick'))
    furnish(f, hw, hd, floors, kind, stairs, pm, fence)
    if floors > 1:
        for h in range(1, 6):
            f.faced(-hw + 1, h, -hd + 1, 'ladder', 'S') if f.get(-hw + 1, h, -hd) else None
    return f


def furnish(f, hw, hd, floors, kind, stairs, pm, fence):
    if kind == 'smith':
        for a in range(-hw + 2, hw - 1):
            f.faced(a, 1, -hd + 1, 'furnace', 'S')
        f.set(0, 1, 0, b('anvil')); f.set(2, 1, 0, b('cauldron', 3)); f.set(-2, 1, 0, b('workbench'))
        f.set(hw - 1, 1, 1, b('lava')); f.set(hw - 2, 1, 1, b('sbrick')); f.set(hw - 1, 1, 0, b('sbrick')); f.set(hw - 1, 1, 2, b('sbrick'))
        return
    if kind == 'library':
        for a in range(-hw + 2, hw):
            for h in (1, 2, 3):
                f.set(a, h, -hd + 1, b('bookshelf'))
        for c in range(-hd + 1, hd - 1):
            for h in (1, 2, 3):
                f.set(hw - 1, h, c, b('bookshelf'))
        return
    if kind == 'tavern':
        for a in range(-hw + 3, hw - 1):
            f.stair(a, 1, -hd + 3, stairs, 'N', True)
        for a in range(-hw + 2, hw, 2):
            f.log(a, 1, -hd + 1, 'z', 'log', 1); f.log(a, 2, -hd + 1, 'z', 'log', 1)
        for a in range(-hw + 2, hw - 1, 4):
            f.set(a, 1, 1, b(fence)); f.set(a, 2, 1, b('carpet', 12))
            f.stair(a - 1, 1, 1, stairs, 'W'); f.stair(a + 1, 1, 1, stairs, 'E')
        return
    f.set(hw - 2, 1, 0, b(fence)); f.set(hw - 2, 2, 0, b('carpet', 14))
    f.stair(hw - 2, 1, 1, stairs, 'S')
    f.set(-hw + 1, 1, hd - 1, b('workbench')); f.faced(hw - 1, 1, hd - 1, 'furnace', 'W')
    f.set(-hw + 1, 1, 0, b('bookshelf')); f.set(-hw + 1, 2, 0, b('bookshelf'))
    for a in (-1, 0, 1):
        for c in (-1, 0, 1):
            f.set(a, 1, c, b('carpet', 14 if (a or c) else 0))


def stall(x, z, rot, color):
    y = int(TOPS[x, z])
    f = Frame(x, y, z, rot)
    f.box(-2, 1, -2, 2, 6, 2, 0)
    f.box(-2, 0, -1, 2, 0, 1, b('planks', 1))
    for a in (-2, 2):
        for c in (-1, 1):
            for h in (1, 2, 3):
                f.set(a, h, c, b('spruce_fence'))
    for a in range(-3, 4):
        v = b('wool', color) if a % 2 == 0 else b('wool', 0)
        f.set(a, 4, -1, v); f.set(a, 4, 0, v); f.set(a, 4, 1, v)
        f.set(a, 5, 0, b('slab', 0) if False else v)
        f.set(a, 3, 2, b('carpet', color if a % 2 == 0 else 0) if False else 0)
    for a in range(-1, 2):
        f.stair(a, 1, 1, 'spruce_stairs', 'N', True)
    f.set(0, 3, -1, b('glowstone'))
    f.set(3, 1, 0, b('hay')); f.set(3, 1, 1, b('log', 5)); f.set(-3, 1, 0, b('chest', 3) if False else b('planks', 5))


def tower(x, z, r, h, y=None, mat=None, roof='dark', battlement=False, glow='glowstone'):
    y = y if y is not None else int(TOPS[x, z])
    mat = mat or (lambda: b('sbrick', [0, 0, 0, 2, 1][rng.integers(5)]))
    for a in range(-r - 1, r + 2):
        for c in range(-r - 1, r + 2):
            q = np.hypot(a, c)
            if q <= r + .4:
                for k in range(y, max(1, y - 30), -1):
                    if get(x + a, k, z + c) and k < y:
                        break
                    put(x + a, k, z + c, mat())
                for k in range(1, h + 1):
                    put(x + a, y + k, z + c, mat() if q > r - .6 else 0)
                if h > 6:
                    for k in range(6, h, 6):
                        if q <= r - .6:
                            put(x + a, y + k, z + c, b('planks', 5))
                put(x + a, y + h, z + c, b('planks', 5) if q <= r - .6 else mat())
            if r + .4 < q <= r + 1.4:
                put(x + a, y + h, z + c, b('sbrick', 3))
                if (a + c) % 2 == 0:
                    put(x + a, y + h - 1, z + c, b('sbrick_stairs', 4 + (1 if a > 0 else 0) if abs(a) > abs(c) else 4 + (3 if c > 0 else 2)))
                if battlement:
                    put(x + a, y + h + 1, z + c, b('sbrick'))
                    if (a * 3 + c * 5) % 2 == 0:
                        put(x + a, y + h + 2, z + c, b('sbrick'))
    for k in range(3, h - 1, 6):
        for a, c in ((r, 0), (-r, 0), (0, r), (0, -r)):
            put(x + a, y + k, z + c, b('iron_bars')); put(x + a, y + k + 1, z + c, b('iron_bars'))
    for k in range(5, h, 6):
        put(x + r - 1, y + k, z, b(glow))
    if not battlement:
        rr, k = r + 1.6, 0
        col = {'dark': b('hclay') if False else b('sclay', 9), 'red': b('sclay', 14), 'purple': b('sclay', 10), 'blue': b('sclay', 11), 'brown': b('sclay', 12)}[roof]
        while rr > 0:
            for a in range(-int(rr) - 1, int(rr) + 2):
                for c in range(-int(rr) - 1, int(rr) + 2):
                    if rr - 1.5 < np.hypot(a, c) <= rr:
                        put(x + a, y + h + 1 + k, z + c, col); 
            k += 1
            rr -= 0.42 if k % 2 else 0.62
        for j in range(3):
            put(x, y + h + k + j, z, b('spruce_fence'))
        put(x, y + h + k + 3, z, b('gold_block'))


def wall(xa, za, xb, zb, h, width=1):
    n = max(abs(xb - xa), abs(zb - za))
    alongx = abs(xb - xa) >= abs(zb - za)
    for k in range(n + 1):
        x, z = round(xa + (xb - xa) * k / n), round(za + (zb - za) * k / n)
        base = max(int(TOPS[x, z]), 1)
        for o in range(-width, width + 1):
            px, pz = (x, z + o) if alongx else (x + o, z)
            for y in range(base - 4, h + 1):
                put(px, y, pz, b('sbrick', [0, 0, 0, 0, 2, 1][rng.integers(6)]) if y > base + 1 else stonemix())
            if abs(o) == width:
                put(px, h + 1, pz, b('sbrick'))
                if k % 3 != 0:
                    put(px, h + 2, pz, b('sbrick'))


def castle(cx, cz):
    y = int(TOPS[cx, cz])
    level(cx, cz, 36, 28, y, 8, 'grass')
    for x in range(cx - 33, cx + 34):
        for z in range(cz - 25, cz + 26):
            if abs(x - cx) < 5 or (x + z) % 9 == 0 or abs(z - cz - 14) < 3:
                put(x, y, z, stonemix())
    t = y + 11
    wall(cx - 34, cz - 26, cx + 34, cz - 26, t); wall(cx - 34, cz + 26, cx + 34, cz + 26, t)
    wall(cx - 34, cz - 26, cx - 34, cz + 26, t); wall(cx + 34, cz - 26, cx + 34, cz + 26, t)
    for a in (-34, 34):
        for c in (-26, 26):
            tower(cx + a, cz + c, 5, 20, y, roof='blue')
    for a in (-7, 7):
        tower(cx + a, cz + 26, 4, 17, y, roof='blue')
    fill(cx - 2, y + 1, cz + 24, cx + 2, y + 5, cz + 28, 0)
    fill(cx - 1, y + 6, cz + 24, cx + 1, y + 6, cz + 28, 0)
    for k in range(-2, 3):
        put(cx + k, y + 6 if abs(k) == 2 else y + 7, cz + 26, b('iron_bars'))
    kx, kz = cx, cz - 8
    fill(kx - 17, y, kz - 12, kx + 17, y + 18, kz + 12, b('sbrick'))
    fill(kx - 16, y + 1, kz - 11, kx + 16, y + 17, kz + 11, 0)
    fill(kx - 17, y, kz - 12, kx + 17, y, kz + 12, b('stone', 6))
    for x in range(kx - 17, kx + 18):
        for h in range(y, y + 19):
            for z in (kz - 12, kz + 12):
                if (x - kx) % 6 == 0:
                    for d in (0, 1 if z > kz else -1):
                        put(x, h, z + d, b('quartz', 2) if h < y + 17 else b('quartz', 1))
                elif rng.random() < .25:
                    put(x, h, z, b('sbrick', 2))
    for z in range(kz - 12, kz + 13, 6):
        for x, d in ((kx - 17, -1), (kx + 17, 1)):
            for h in range(y, y + 19):
                put(x + d, h, z, b('sbrick', 3))
    for x in range(kx - 14, kx + 15, 6):
        if abs(x - kx) < 3:
            continue
        for h in range(y + 5, y + 14):
            for d in (0, 1) if h < y + 13 else (0,):
                put(x + d - 0, h, kz + 12, b('sglass', [11, 3, 14, 4][h % 4])); put(x + d, h, kz - 12, b('sglass', [11, 3, 14, 4][h % 4]))
    fill(kx - 2, y + 1, kz + 11, kx + 2, y + 6, kz + 14, 0)
    f = Frame(kx, y, kz, 1)
    gable(f, -12, 12, -17, 17, 19, 'sbrick_stairs', b('sbrick'), b('sbrick')) if False else None
    for k in range(13):
        for x in range(kx - 18, kx + 19):
            for z, m in ((kz - 13 + k, 2), (kz + 13 - k, 3)):
                put(x, y + 18 + k, z, b('sclay', 11) if k < 12 else b('quartz', 1))
            if x in (kx - 17, kx + 17):
                for z in range(kz - 12 + k, kz + 13 - k):
                    put(x, y + 18 + k, z, b('sbrick'))
    for x in range(kx - 16, kx + 17):
        for z in range(kz - 11, kz + 12):
            if abs(x - kx) <= 2: put(x, y, z, b('wool', 14))
            elif abs(x - kx) == 3: put(x, y, z, b('gold_block') if z % 4 == 0 else b('quartz'))
            else: put(x, y, z, b('stone', 4) if (x + z) % 2 else b('stone', 6))
    for z in range(kz - 8, kz + 10, 5):
        for a in (-7, 7):
            for h in range(1, 17):
                put(kx + a, y + h, z, b('quartz', 2))
            put(kx + a, y + 4, z + 1, b('glowstone')); put(kx + a, y + 9, z + 1, b('sealantern'))
    fill(kx - 4, y + 1, kz - 11, kx + 4, y + 1, kz - 8, b('quartz', 1))
    fill(kx - 2, y + 2, kz - 11, kx + 2, y + 2, kz - 9, b('quartz', 1))
    put(kx, y + 3, kz - 10, b('quartz_stairs', 3)); fill(kx - 1, y + 3, kz - 11, kx + 1, y + 6, kz - 11, b('gold_block'))
    tower(kx - 17, kz - 12, 5, 32, y, roof='blue'); tower(kx + 17, kz - 12, 5, 32, y, roof='blue')
    for a in (-22, 22):
        for c in (6, 14, 20):
            tree(cx + a, cz + c, 2, 1, y)
    return y


def fountain(x, z):
    y = int(TOPS[x, z])
    for a in range(-8, 9):
        for c in range(-8, 9):
            q = np.hypot(a, c)
            if q <= 7.5:
                fill(x + a, y + 1, z + c, x + a, y + 12, z + c, 0)
                put(x + a, y, z + c, b('stone', 6))
                put(x + a, y + 1, z + c, b('quartz', 1) if q > 6.4 else b('water'))
                if q <= 3.4:
                    put(x + a, y + 4, z + c, b('quartz', 1) if q > 2.4 else b('water'))
                    put(x + a, y + 3, z + c, b('quartz') if q <= 2.6 else 0)
                if q <= 1:
                    for h in range(1, 8): put(x + a, y + h, z + c, b('quartz', 2))
    for a, c in ((5, 0), (-5, 0), (0, 5), (0, -5)):
        put(x + a, y, z + c, b('sealantern'))
    fill(x, y + 8, z, x, y + 10, z, b('prismarine', 2)); put(x, y + 11, z, b('sealantern'))


def windmill(x, z, facing_z=1):
    y = int(TOPS[x, z])
    for h in range(0, 22):
        r = 5.6 - h * .11
        for a in range(-6, 7):
            for c in range(-6, 7):
                q = np.hypot(a, c)
                if q <= r:
                    put(x + a, y + h, z + c, 0 if q <= r - 1.1 and h % 7 else (stonemix() if h < 6 else b('planks', 1) if h % 7 == 0 else b('sclay', 0)))
    for k in range(9):
        r = 5.2 - k * .6
        for a in range(-6, 7):
            for c in range(-6, 7):
                if r - 1.3 < np.hypot(a, c) <= r: put(x + a, y + 22 + k, z + c, b('planks', 5))
    fz = z + 7 * facing_z
    for k in range(4, 8): put(x, y + 18, z + k * facing_z, b('log', 1 + 8))
    for i in range(1, 15):
        for sx, sy in ((1, 1), (-1, -1), (1, -1), (-1, 1)):
            px, py = x + sx * int(i * .75), y + 18 + sy * int(i * .75)
            put(px, py, fz, b('log', 13))
            if i > 3:
                for j in range(1, 4):
                    put(px + sy * j * (1 if sx * sy > 0 else -1) * (1 if sx > 0 else -1), py, fz, b('wool', 0))
    fill(x, y + 1, z + 5 * facing_z, x, y + 2, z + 6 * facing_z, 0)


def field(x0, z0, x1, z1, crop, fence=True):
    y = int(np.median(TOPS[x0:x1, z0:z1]))
    level((x0 + x1) // 2, (z0 + z1) // 2, (x1 - x0) // 2 + 2, (z1 - z0) // 2 + 2, y, 5)
    for x in range(x0 - 1, x1 + 2):
        for z in range(z0 - 1, z1 + 2):
            edge = x in (x0 - 1, x1 + 1) or z in (z0 - 1, z1 + 1)
            put(x, y + 2, z, 0)
            if edge:
                put(x, y, z, b('dirt', 1))
                put(x, y + 1, z, b('fence') if fence and (x - x0) % 12 != 5 and (z - z0) % 12 != 5 else 0)
            elif (x - x0) % 9 == 4 and crop not in ('melon', 'pumpkin'):
                put(x, y, z, b('water')); put(x, y + 1, z, 0)
            else:
                put(x, y, z, b('farmland', 7))
                if crop in ('melon', 'pumpkin'):
                    put(x, y, z, b('dirt', 1) if rng.random() < .3 else b('grass'))
                    put(x, y + 1, z, b(crop) if rng.random() < .22 else (b('leaves', 4) if rng.random() < .12 else 0))
                else:
                    put(x, y + 1, z, b(crop, 7))
