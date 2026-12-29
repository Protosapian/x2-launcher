"""Fixes blocks that Minecraft would not let stand where they are, and lights dark ground."""
import numpy as np
from scipy.ndimage import label
from light import bake
from vox import b, H
DIRT = b('dirt')


def mend(A):
    W, _, D = A.shape
    def neighbours(m): return sum(np.roll(np.roll(m, s, 0), e, 2).astype(np.int8) for s, e in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    SOFT = [0, 6, 8, 9, 10, 11, 30, 31, 32, 37, 38, 39, 40, 50, 51, 59, 65, 66, 78, 83, 106, 111, 115, 141, 142, 171, 175]
    OPEN = SOFT + [44, 126, 85, 188, 191, 113, 139, 101, 102, 160, 20, 18, 161, 64, 193, 95, 53, 67, 108, 109, 114, 134, 135, 163, 164, 128, 156]
    I = A >> 4; full = ~np.isin(I, OPEN)
    m = (I == 2) & np.roll(full, -1, 1); A[m] = DIRT; fixed = [('grass', m.sum())]
    m = np.isin(I, [12, 13]) & np.roll(I == 0, 1, 1); A[m] = b('stone'); fixed.append(('sand', m.sum()))
    low = np.roll(I, 1, 1); lowmeta = np.roll(A & 15, 1, 1)
    m = (I == 111) & ~np.isin(low, [8, 9]) | (I == 83) & ~np.isin(low, [2, 3, 12, 83]) | np.isin(I, [78, 171]) & (np.isin(low, SOFT)); A[m] = 0; fixed.append(('plants', m.sum()))
    I = A >> 4; low = np.roll(I, 1, 1); m = np.isin(I, [31, 37, 38]) & ~np.isin(low, [2, 3, 60]); A[m] = 0; fixed.append(('flowers', m.sum()))
    moved = 0
    for meta, (dx, dz) in {1: (-1, 0), 2: (1, 0), 3: (0, -1), 4: (0, 1)}.items():
        for x, y, z in np.argwhere((A >> 4 == 50) & (A & 15 == meta)):
            if full[x + dx, y, z + dz] and A[x + dx, y, z + dz]: continue
            spots = [k for k, (ex, ez) in {1: (-1, 0), 2: (1, 0), 3: (0, -1), 4: (0, 1)}.items() if full[x + ex, y, z + ez] and A[x + ex, y, z + ez]]
            A[x, y, z] = b('torch', spots[0]) if spots else b('torch', 5) if full[x, y - 1, z] and A[x, y - 1, z] else 0; moved += 1
    fixed.append(('torches', moved))
    # Coarse dirt inside a road reads as a hole in it.
    I = A >> 4; road = np.isin(I, [4, 13]) | np.isin(A, [b('stone', 5), b('stone', 6)])
    m = (A == b('dirt', 1)) & (neighbours(road) >= 2) & np.isin(np.roll(I, -1, 1), [0, 31, 37, 38]); A[m] = b('stone', 5); fixed.append(('road', m.sum()))
    # Branches and shards that only touch at a corner get the missing block between them.
    linked = 0
    for _ in range(3):
        solid = ~np.isin(A >> 4, SOFT); lab, cnt = label(solid); size = np.bincount(lab.ravel()); small = np.nonzero(size < 60)[0]; small = small[small > 0]
        boxes = np.isin(lab, small); done = set(); points = np.argwhere(boxes)
        for x, y, z in points:
            me = lab[x, y, z]
            if me in done or not (0 < x < W - 1 and 0 < y < H - 1 and 0 < z < D - 1): continue
            for dx, dy, dz in ((0, -1, 1), (0, -1, -1), (1, -1, 0), (-1, -1, 0), (1, 0, 1), (1, 0, -1), (-1, 0, 1), (-1, 0, -1), (0, 1, 1), (0, 1, -1), (1, 1, 0), (-1, 1, 0), (1, -1, 1), (1, -1, -1), (-1, -1, 1), (-1, -1, -1), (1, 1, 1), (1, 1, -1), (-1, 1, 1), (-1, 1, -1)):
                other = lab[x + dx, y + dy, z + dz]
                if other and other != me:
                    step = (x, y, z + dz) if dz else (x + dx, y, z)
                    for p in ([(x + dx, y, z)] if dx and not dz else [(x, y, z + dz)] if dz and not dx else [(x + dx, y, z), (x + dx, y, z + dz)]):
                        if A[p] == 0: A[p] = A[x, y, z]; linked += 1
                    done.add(me); break
        if not done: break
    fixed.append(('corners', linked))
    solid = ~np.isin(A >> 4, SOFT); lab, cnt = label(solid, np.ones((3, 3, 3))); size = np.bincount(lab.ravel()); loose = size < 12; loose[0] = False
    fixed.append(('loose bits', int(loose[lab].sum()))); A[loose[lab]] = 0
    return {k: int(v) for k, v in fixed}


def lanterns(A, TOPS, OWNER, owners, rng):
    def put(x, y, z, v): A[x, y, z] = v
    L = bake(A); posts = np.full((1, 3), -99, np.int32); dim = []
    for i in owners:
        for x, z in zip(*np.nonzero(OWNER == i)):
            y = int(TOPS[x, z])
            if A[x, y + 1, z] == 0 and A[x, y + 2, z] == 0 and A[x, y, z] >> 4 in (1, 2, 3, 4, 12, 13, 35, 48, 49, 78, 87, 88, 98, 110, 121, 155, 159, 168, 174) and (L[x, y + 1, z] & 15) < 7: dim.append((x, y, z))
    for i in rng.permutation(len(dim)):
        c = np.array(dim[i], np.int32)
        if ((posts - c) ** 2).sum(1).min() < 120: continue
        x, y, z = dim[i]; put(x, y + 1, z, b('spruce_fence')); put(x, y + 2, z, b('glowstone')); posts = np.vstack([posts, c])
    return len(posts) - 1


def tidy(A):
    """Last pass, after everything that adds blocks."""
    I = A >> 4; low = np.roll(I, 1, 1); fixed = {}
    under = np.roll(np.isin(I, [32, 81]) & np.isin(low, [24, 159]), -1, 1); A[under] = b('sand'); fixed['sand under plants'] = int(under.sum())
    m = (I == 32) & ~np.isin(low, [2, 3, 12, 24, 159]); A[m] = 0
    I = A >> 4; soft = np.isin(I, [0, 6, 8, 9, 10, 11, 30, 31, 32, 37, 38, 39, 40, 50, 59, 66, 78, 83, 106, 111, 115, 141, 142, 171, 175])
    m = np.isin(I, [12, 13]) & np.roll(I == 0, 1, 1); A[m] = np.where(I[m] == 12, b('sandstone'), b('stone')); fixed['hanging sand'] = int(m.sum())
    thin = np.isin(I, [44, 126, 85, 188, 191, 113, 139, 101, 102, 160, 18, 161, 20, 95, 64, 193]) | soft
    m = (I == 2) & np.roll(~thin, -1, 1); A[m] = DIRT; fixed['covered grass'] = int(m.sum())
    solid = ~soft; W, H_, D = A.shape
    near = sum(np.roll(solid, s, a) for a in (0, 1, 2) for s in (1, -1)); joined = 0
    for x, y, z in np.argwhere(solid & (near == 0) & (I != 18) & (I != 161)):
        if not (1 < x < W - 2 and 1 < y < H_ - 2 and 1 < z < D - 2): continue
        links = [(q, p) for p in np.argwhere(solid[x - 1:x + 2, y - 1:y + 2, z - 1:z + 2]) - 1 if (q := np.abs(p).sum()) > 1]
        if not links: A[x, y, z] = 0; continue
        q, p = min(links, key=lambda v: v[0]); at = [x, y, z]
        for axis in (1, 0, 2):
            if p[axis] and q > 1:
                at[axis] += p[axis]; q -= 1
                if A[tuple(at)] == 0: A[tuple(at)] = A[x, y, z]; joined += 1
    fixed['joined'] = joined
    return fixed
