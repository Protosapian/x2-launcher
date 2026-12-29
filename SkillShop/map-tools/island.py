import numpy as np
from vox import *

TOPS = np.zeros((W, D), np.int16)
OWNER = np.full((W, D), -1, np.int8)


def island(idx, cx, cz, r, base, depth, hills, seed, flat=0, edge=0.25, soil=('grass', 'dirt', 'stone'), stretch=(1, 1), peak=None, belly=0.62, rocky=None):
    pad = int(r * 1.45 * max(stretch))
    x0, x1, z0, z1 = max(0, cx - pad), min(W, cx + pad), max(0, cz - pad), min(D, cz + pad)
    X, Z = np.meshgrid(np.arange(x0, x1), np.arange(z0, z1), indexing='ij')
    dx, dz = (X - cx) / stretch[0], (Z - cz) / stretch[1]
    dist = np.hypot(dx, dz)
    shape = X.shape
    coast = smooth_noise(shape, r * 0.55, seed) - 0.5
    fine = smooth_noise(shape, 12, seed + 1, 3) - 0.5
    t = 1 - dist / r + coast * edge * 3.4 + fine * 0.16
    land = t > 0
    hill = smooth_noise(shape, r * 0.6, seed + 2)
    ramp = np.clip((dist - flat) / max(12, r * 0.25), 0, 1)
    top = base + (hill - 0.42) * 2 * hills * ramp
    lip = np.clip(t / 0.10, 0, 1)
    top = top - (1 - lip) * 3
    if peak:
        for px, pz, pr, ph in peak:
            q = np.clip(1 - np.hypot(X - px, Z - pz) / pr + (smooth_noise(shape, 16, seed + 9) - 0.5) * 0.35, 0, 1)
            crag = smooth_noise(shape, 13, seed + 12, 3)
            top = top + ph * q ** 1.15 * (0.72 + 0.56 * crag)
    spikes = smooth_noise(shape, 9, seed + 3, 3)
    under = base - 3 - depth * np.clip(t, 0, 1) ** belly * (0.55 + 0.75 * spikes)
    top = np.clip(np.rint(top), 2, H - 12).astype(int)
    bottom = np.clip(np.rint(under), 1, None).astype(int)
    Y = np.arange(H)[None, :, None]
    T, Bt = top[:, None, :], bottom[:, None, :]
    solid = land[:, None, :] & (Y <= T) & (Y >= Bt)
    sub = A[x0:x1, :, z0:z1]
    n = smooth_noise((shape[0], H, shape[1]), 11, seed + 4, 2)
    stone = b(soil[2])
    body = np.full(sub.shape, stone, np.uint16)
    if soil[2] == 'stone':
        body[n > 0.66] = b('stone', 5)
        body[n < 0.30] = b('stone', 3)
        body[(n > 0.49) & (n < 0.505)] = b('mossy')
    if soil[2] == 'netherrack':
        body[n > 0.68] = b('nbrick'); body[n < 0.26] = b('soulsand')
    if soil[2] == 'endstone':
        body[n > 0.72] = b('obsidian')
    sub[solid] = body[solid]
    soilmask = solid & (Y > T - 4)
    sub[soilmask] = b(soil[1])
    topmask = solid & (Y == T)
    sub[topmask] = b(soil[0])
    gx, gz = np.gradient(top.astype(float))
    steep = (np.hypot(gx, gz) > 1.15)[:, None, :] & solid & (Y > T - 4)
    sub[steep] = body[steep]
    if rocky:
        line = rocky + (smooth_noise(shape, 15, seed + 21, 3) - .5) * 26
        bare = (top > line)[:, None, :] & solid & (Y > T - 4)
        sub[bare] = body[bare]
    TOPS[x0:x1, z0:z1][land] = top[land]
    OWNER[x0:x1, z0:z1][land] = idx


def ground(x, z):
    col = A[x, :, z] if 0 <= x < W and 0 <= z < D else np.zeros(1)
    n = np.nonzero(col)[0]
    return int(n[-1]) if len(n) else -1


def level(cx, cz, rx, rz, y, blend=6, top='grass', sub='dirt'):
    """Flattens a pad and eases the surrounding ground into it, leaving the island coast alone."""
    for x in range(cx - rx - blend, cx + rx + blend + 1):
        for z in range(cz - rz - blend, cz + rz + blend + 1):
            if not (0 <= x < W and 0 <= z < D) or OWNER[x, z] < 0:
                continue
            o = max(abs(x - cx) - rx, abs(z - cz) - rz, 0)
            t = int(TOPS[x, z])
            n = round(y + (t - y) * o / (blend + 1))
            if n > t:
                A[x, t:n, z] = b(sub)
            elif n < t:
                A[x, n + 1:t + 1, z] = 0
            A[x, n - 2:n, z] = b(sub)
            A[x, n, z] = b(top)
            TOPS[x, z] = n


PATH = [('gravel', 0), ('cobble', 0), ('stone', 5), ('dirt', 1), ('gravel', 0), ('stone', 6)]


def path(points, width=2, mix=PATH, seed=1, lamps=0):
    r = np.random.default_rng(seed)
    travelled = 0
    for (xa, za), (xb, zb) in zip(points, points[1:]):
        n = int(max(abs(xb - xa), abs(zb - za))) * 2 + 1
        for k in range(n + 1):
            f = k / n
            bend = np.sin(f * np.pi * 2) * min(3, n / 40)
            px = xa + (xb - xa) * f + bend * (abs(zb - za) > abs(xb - xa))
            pz = za + (zb - za) * f + bend * (abs(xb - xa) >= abs(zb - za))
            for dx in range(-width, width + 1):
                for dz in range(-width, width + 1):
                    if dx * dx + dz * dz > width * width + r.random() * 1.6:
                        continue
                    x, z = int(round(px + dx)), int(round(pz + dz))
                    if not (0 <= x < W and 0 <= z < D) or OWNER[x, z] < 0:
                        continue
                    y = int(TOPS[x, z])
                    if A[x, y, z] >> 4 in (2, 3, 12, 13, 87, 88, 121, 110):
                        A[x, y, z] = b(*mix[r.integers(len(mix))])
                        if y + 1 < H and A[x, y + 1, z] >> 4 in (31, 37, 38, 175):
                            A[x, y + 1, z] = 0
            travelled += .5
            if lamps and travelled % lamps == 0:
                side = 1 if (travelled // lamps) % 2 else -1
                hor = abs(xb - xa) >= abs(zb - za)
                lx, lz = int(px + (0 if hor else side * (width + 2))), int(pz + (side * (width + 2) if hor else 0))
                lamp(lx, lz)


def lamp(x, z, fence='spruce_fence'):
    if not (0 <= x < W and 0 <= z < D) or OWNER[x, z] < 0:
        return
    y = int(TOPS[x, z])
    if A[x, y, z] >> 4 not in (2, 3, 12, 13, 87, 88, 121, 110) or A[x, y + 1, z] >> 4 not in (0, 31, 37, 38):
        return
    put(x, y + 1, z, b('cobble') if fence != 'nbrick_fence' else b('nbrick'))
    for h in (2, 3, 4):
        put(x, y + h, z, b(fence))
    put(x, y + 5, z, b('glowstone'))
    for dx, dz, f in ((1, 0, 4), (-1, 0, 5), (0, 1, 6), (0, -1, 7)):
        put(x + dx, y + 5, z + dz, b('trapdoor', {4: 3, 5: 2, 6: 1, 7: 0}[f] | 4))
    put(x, y + 6, z, b('wslab', 1))


def bridge(p, q, width=2, deck=('planks', 1), rail='spruce_fence', sag=3, lamps=14):
    (xa, ya, za), (xb, yb, zb) = p, q
    n = max(abs(xb - xa), abs(zb - za))
    alongx = abs(xb - xa) >= abs(zb - za)
    last = None
    for k in range(n + 1):
        f = k / n
        x, z = round(xa + (xb - xa) * f), round(za + (zb - za) * f)
        y = round(ya + (yb - ya) * f - np.sin(np.pi * f) * sag)
        for o in range(-width - 1, width + 2):
            px, pz = (x, z + o) if alongx else (x + o, z)
            if abs(o) <= width:
                fill(px, y + 1, pz, px, y + 4, pz, 0)
                put(px, y, pz, b(*deck) if (k + o) % 7 else b('planks', 5))
                if k % 6 == 0:
                    put(px, y - 1, pz, b('log', 1 + (8 if alongx else 4)))
            else:
                put(px, y, pz, b('log', 1 + (4 if alongx else 8)))
                put(px, y + 1, pz, b(rail))
                # Without a second post the railing breaks apart wherever the deck shifts a block sideways or down.
                if last and last[1] != y:
                    low = min(last[1], y)
                    lx, lz = (px, pz) if y == low else (px - (xb > xa) + (xb < xa), pz) if alongx else (px, pz - (zb > za) + (zb < za))
                    put(lx, low + 2, lz, b(rail))
                if last and last[0] != (z if alongx else x):
                    side = last[0] + o
                    ex, ez = (px, side) if alongx else (side, pz)
                    if abs(side - (z if alongx else x)) > width:
                        put(ex, y, ez, b('log', 1 + (4 if alongx else 8))); put(ex, y + 1, ez, b(rail))
                if k % lamps == lamps // 2:
                    put(px, y + 2, pz, b(rail)); put(px, y + 3, pz, b('glowstone')); put(px, y + 4, pz, b('wslab', 1))
        last = (z if alongx else x, y)


def blob(cx, cy, cz, r, v, ry=None, seed=0, keep=0.12):
    ry = ry or r
    for x in range(int(cx - r - 1), int(cx + r + 2)):
        for y in range(int(cy - ry - 1), int(cy + ry + 2)):
            for z in range(int(cz - r - 1), int(cz + r + 2)):
                d = ((x - cx) / r) ** 2 + ((y - cy) / ry) ** 2 + ((z - cz) / r) ** 2
                if d <= 1 and (d < .7 or rng.random() > keep) and get(x, y, z) == 0:
                    put(x, y, z, v)


LEAF = {0: ('log', 0, 'leaves', 4), 1: ('log', 1, 'leaves', 5), 2: ('log', 2, 'leaves', 6), 3: ('log', 3, 'leaves', 7),
        4: ('log2', 0, 'leaves2', 4), 5: ('log2', 1, 'leaves2', 5)}


def tree(x, z, kind=0, size=1.0, y=None):
    if y is None:
        if not (0 <= x < W and 0 <= z < D) or OWNER[x, z] < 0:
            return False
        y = int(TOPS[x, z])
        if A[x, y, z] >> 4 not in (2, 3, 110) or get(x, y + 1, z) >> 4 not in (0, 31, 37, 38):
            return False
        if (A[max(0, x - 1):x + 2, y + 1:y + 9, max(0, z - 1):z + 2] >> 4 == 0).mean() < 0.85:
            return False
    ln, lm, fn, fm = LEAF[kind]
    log, leaf = b(ln, lm), b(fn, fm)
    if kind == 1:
        h = int(rng.integers(11, 18) * size)
        for k in range(1, h):
            put(x, y + k, z, log)
        r = 0
        for k in range(h + 2, 3, -1):
            j = h + 2 - k
            r = [0, 1, 1, 2, 1, 2, 3, 2, 3, 3, 2, 4, 3, 4, 3][min(j, 14)]
            for dx in range(-r, r + 1):
                for dz in range(-r, r + 1):
                    if dx * dx + dz * dz <= r * r + .5 and get(x + dx, y + k, z + dz) == 0:
                        put(x + dx, y + k, z + dz, leaf)
    elif kind == 2:
        h = int(rng.integers(8, 12) * size)
        for k in range(1, h):
            put(x, y + k, z, log)
        blob(x, y + h - 1, z, 2.6 * size, leaf, 3.6 * size)
    elif kind == 5 or size > 1.35:
        h = int(rng.integers(8, 12) * size)
        fat = 1 if size < 2 else 2
        for k in range(-2, h):
            w = fat + (1 if k < 2 and size >= 2 else 0)
            for dx in range(w + 1):
                for dz in range(w + 1):
                    put(x + dx, y + k, z + dz, log)
        for a in range(int(5 + 2 * size)):
            ang = a * 2.4 + rng.random()
            ln_ = (3.2 + 1.5 * rng.random()) * size
            hy = h * (0.62 + 0.38 * rng.random())
            for s in np.linspace(0, 1, int(ln_ * 2)):
                put(int(x + np.cos(ang) * ln_ * s), int(y + hy + s * 2 * size), int(z + np.sin(ang) * ln_ * s), log | 12)
            blob(x + np.cos(ang) * ln_, y + hy + 2 * size, z + np.sin(ang) * ln_, 2.7 * size ** .7, leaf, 2.0 * size ** .6)
        blob(x, y + h + 1, z, 3.4 * size ** .8, leaf, 2.4 * size ** .7)
    else:
        h = int(rng.integers(5, 8) * size)
        lean = rng.integers(-1, 2, 2)
        for k in range(1, h + 1):
            put(x + int(lean[0] * (k > h // 2)), y + k, z + int(lean[1] * (k > h // 2)), log)
        tx, tz = x + lean[0], z + lean[1]
        blob(tx, y + h + 1, tz, 3.1 * size, leaf, 2.2 * size)
        for _ in range(2):
            blob(tx + rng.integers(-2, 3), y + h - rng.integers(0, 2), tz + rng.integers(-2, 3), 2.0 * size, leaf, 1.5)
    put(x, y, z, b('dirt'))
    return True


def scatter(idx, fn, count, where=None, seed=0):
    r = np.random.default_rng(seed)
    xs, zs = np.nonzero(OWNER == idx)
    done = 0
    for i in r.permutation(len(xs))[:count * 6]:
        x, z = int(xs[i]), int(zs[i])
        if where and not where(x, z):
            continue
        if fn(x, z) is not False:
            done += 1
            if done >= count:
                break


def flora(idx, density=0.16, flowers=0.025, seed=3):
    r = np.random.default_rng(seed)
    n = smooth_noise((W, D), 24, seed, 2)
    for x, z in zip(*np.nonzero(OWNER == idx)):
        y = TOPS[x, z]
        if A[x, y, z] != b('grass') or A[x, y + 1, z]:
            continue
        q = r.random()
        if q < flowers * (3 if n[x, z] > .58 else .5):
            A[x, y + 1, z] = [b('dandelion'), b('flower', 0), b('flower', 3), b('flower', 8), b('flower', 1), b('flower', 6)][int(n[x, z] * 40) % 6]
        elif q < density * (.4 + n[x, z]):
            A[x, y + 1, z] = b('tallgrass', 1)


def pond(cx, cz, rx, rz, depth=3, seed=5):
    n = smooth_noise((2 * rx + 9, 2 * rz + 9), 8, seed, 2)
    rim = [(cx + int((rx + 3) * np.cos(a)), cz + int((rz + 3) * np.sin(a))) for a in np.linspace(0, 6.28, 24)]
    if any(OWNER[p] < 0 for p in rim):
        print('pond skipped', cx, cz)
        return
    level_y = min(int(TOPS[p]) for p in rim)
    for i in range(n.shape[0]):
        for j in range(n.shape[1]):
            x, z = cx + i - rx - 4, cz + j - rz - 4
            q = 1 - ((x - cx) / rx) ** 2 - ((z - cz) / rz) ** 2 + (n[i, j] - .5) * .7
            if q <= -.18 or OWNER[x, z] < 0:
                continue
            y = level_y
            A[x, y + 1:y + 14, z] = 0
            if q > 0:
                dd = 1 + int(depth * min(1, q * 1.6))
                A[x, y - dd - 3:y - dd, z] = b('stone')
                A[x, y - dd, z] = b('sand') if (i + j) % 5 else b('clay')
                A[x, y - dd + 1:y + 1, z] = b('water')
                if q > .3 and rng.random() < .03:
                    A[x, y + 1, z] = b('lily')
            else:
                A[x, y, z] = b('sand') if rng.random() < .6 else b('grass')
                A[x, y - 2:y, z] = b('dirt')
                if rng.random() < .25:
                    for k in range(1, rng.integers(2, 4)):
                        A[x, y + k, z] = b('reeds')
            TOPS[x, z] = y
