"""Finds blocks that Minecraft would not let stand where they are, and single blocks that stick out of paths."""
import sys
import numpy as np
A = np.load(sys.argv[1] if len(sys.argv) > 1 else '/root/driftmark/out/full.npz')['A']
I = (A >> 4).astype(np.int16); M = (A & 15).astype(np.int8)
SOFT = [0, 6, 8, 9, 10, 11, 30, 31, 32, 37, 38, 39, 40, 50, 59, 65, 66, 68, 69, 75, 76, 77, 78, 83, 104, 105, 106, 111, 115, 141, 142, 143, 171, 175]
full = ~np.isin(I, SOFT + [44, 126, 85, 188, 191, 192, 113, 139, 101, 102, 160, 64, 193, 63, 26, 81, 118, 116, 117, 92, 54, 130, 151, 96, 107])
solid = ~np.isin(I, SOFT)
below = np.zeros_like(I); below[:, 1:] = I[:, :-1]; bm = np.zeros_like(M); bm[:, 1:] = M[:, :-1]
bsolid = np.zeros_like(solid); bsolid[:, 1:] = solid[:, :-1]
def rep(name, m):
    n = int(m.sum())
    if n:
        p = np.argwhere(m); s = p[np.linspace(0, n - 1, min(n, 5)).astype(int)]
        print(f'{name}: {n}  ' + '  '.join(f'{x - 512},{y},{z - 512}(id {I[x, y, z]}:{M[x, y, z]} on {below[x, y, z]}:{bm[x, y, z]})' for x, y, z in s))
soil = np.isin(below, [2, 3, 60, 110])
rep('plant not on soil', np.isin(I, [31, 37, 38]) & ~soil)
rep('tall plant broken', (I == 175) & ~(soil & (M < 8) | (below == 175) & (M >= 8) & (bm < 8)))
rep('tall plant without top', (I == 175) & (M < 8) & (np.roll(I, -1, 1) != 175))
rep('crop not on farmland', np.isin(I, [59, 141, 142]) & (below != 60)); rep('wart', (I == 115) & (below != 88))
rep('dead bush', (I == 32) & ~np.isin(below, [12, 3, 159, 172])); rep('cactus', (I == 81) & ~np.isin(below, [12, 81]))
rep('reeds', (I == 83) & ~np.isin(below, [2, 3, 12, 83]))
rep('layer in the air', np.isin(I, [78, 171]) & ~bsolid); rep('snow on slab/stair', (I == 78) & np.isin(below, [44, 126, 53, 67, 108, 109, 134, 164, 85, 188]))
rep('lily off water', (I == 111) & ~np.isin(below, [8, 9])); rep('rail in the air', (I == 66) & ~bsolid)
rep('torch loose', np.isin(I, [50, 76]) & (M == 5) & ~bsolid)
for m_, (dx, dz) in {1: (-1, 0), 2: (1, 0), 3: (0, -1), 4: (0, 1)}.items():
    rep(f'wall torch {m_}', np.isin(I, [50, 76]) & (M == m_) & ~np.roll(np.roll(full, -dx, 0), -dz, 2))
for m_, (dx, dz) in {2: (0, 1), 3: (0, -1), 4: (1, 0), 5: (-1, 0)}.items():
    rep(f'ladder {m_}', (I == 65) & (M == m_) & ~np.roll(np.roll(full, -dx, 0), -dz, 2))
v = I == 106; hold = np.zeros_like(v); up = np.roll(v, -1, 1); above = np.roll(full, -1, 1)
for bit, (dx, dz) in {1: (0, 1), 4: (0, -1), 2: (-1, 0), 8: (1, 0)}.items(): hold |= (M & bit > 0) & np.roll(np.roll(full, -dx, 0), -dz, 2)
rep('vine loose', v & ~hold & ~up & ~above)
rep('door bottom loose', np.isin(I, [64, 193]) & (M < 8) & ~bsolid); rep('door without top', np.isin(I, [64, 193]) & (M < 8) & ~np.isin(np.roll(I, -1, 1), [64, 193])); rep('door without bottom', np.isin(I, [64, 193]) & (M >= 8) & ~np.isin(below, [64, 193]))
rep('grass under a full block', (I == 2) & np.roll(full & ~np.isin(I, [18, 161, 20, 95]), -1, 1))
rep('sand or gravel in the air', np.isin(I, [12, 13]) & ~bsolid)
rep('water in the air', np.isin(I, [8, 9]) & ~(bsolid | np.isin(below, [8, 9])))
nb = lambda m: sum(np.roll(np.roll(m, d, 0), e, 2).astype(np.int8) for d, e in ((1, 0), (-1, 0), (0, 1), (0, -1)))
rep('water edge open', np.isin(I, [9]) & (nb(I == 0) > 0))
side = nb(solid); rep('post in the air', np.isin(I, [85, 188, 191, 139]) & ~bsolid & (side == 0) & ~np.roll(solid, -1, 1))
rep('slab alone in the air', np.isin(I, [44, 126]) & ~bsolid & (side == 0)); 
near6 = side + bsolid + np.roll(solid, -1, 1); rep('block touching nothing', solid & (near6 == 0) & ~np.isin(I, [18, 161]))
TOP = np.where(solid, np.arange(A.shape[1])[None, :, None], 0).max(1)
road = np.isin(I, [4, 98, 13]) & ~np.roll(solid, -1, 1)
Y = np.where(road, np.arange(A.shape[1])[None, :, None], 0).max(1)
here = Y > 0; ups = sum((np.roll(np.roll(Y, d, 0), e, 1) == Y - 1).astype(int) for d, e in ((1, 0), (-1, 0), (0, 1), (0, -1))); downs = sum((np.roll(np.roll(Y, d, 0), e, 1) == Y + 1).astype(int) for d, e in ((1, 0), (-1, 0), (0, 1), (0, -1)))
print('road bumps', int((here & (ups >= 3)).sum()), 'road dips', int((here & (downs >= 3)).sum()))
