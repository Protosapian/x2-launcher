import json, zlib, struct
from realm27_names import NAMES, CENTERS
import numpy as np
from PIL import Image
from render import palette
d = np.load('../out/final27.npz'); A, TOPS, OWNER = d['A'], d['TOPS'], d['OWNER']
R = '/root/skillshop/src/main/resources/assets/skillshop/'
W, H, D = A.shape
gems = np.bincount(A[A >> 4 == 254] & 15, minlength=12); print('gems', gems); assert gems[:12].min() > 100, 'a gem garden is missing'
from light import bake
L = bake(A); print('light')
blobs, table, off = [], [], 0
for cx in range(W // 16):
    for cz in range(D // 16):
        c = A[cx * 16:cx * 16 + 16, :, cz * 16:cz * 16 + 16]
        if not c.any(): table.append(0); continue
        z = zlib.compress(np.ascontiguousarray(c.transpose(1, 2, 0)).astype('>u2').tobytes(), 9)
        glow = zlib.compress(np.ascontiguousarray(L[cx * 16:cx * 16 + 16, :, cz * 16:cz * 16 + 16].transpose(1, 2, 0)).tobytes(), 9)
        table.append(off + 1); blobs.append(struct.pack('>i', len(z)) + z + struct.pack('>i', len(glow)) + glow); off += len(blobs[-1])
open(R + 'map.bin', 'wb').write(struct.pack(f'>{len(table)}i', *table) + b''.join(blobs)); print('map', off // 1024, 'KB')
pal = palette()
solid = A > 0
top = H - 1 - np.argmax(solid[:, ::-1], 1); has = solid.any(1)
col = np.take_along_axis(A, top[:, None, :], 1)[:, 0]
img = pal[col].copy()
h = top.astype(float); s = np.zeros_like(h); s[1:, 1:] = h[1:, 1:] - h[:-1, :-1]
img *= np.clip(1 + s * .07, .62, 1.3)[..., None] * (0.82 + (h[..., None] - 60) / 260)
S = max(W, D); bg = np.zeros((S, S, 4), np.uint8); o, p = (S - W) // 2, (S - D) // 2; bg[o:o + W, p:p + D, :3] = img.clip(0, 255); bg[o:o + W, p:p + D, 3] = has * 255
Image.fromarray(bg.transpose(1, 0, 2)).resize((S // 2, S // 2), Image.LANCZOS).save(R + 'textures/gui/world_map.png')
rng = np.random.default_rng(3); out = []
AIR = np.isin(A >> 4, [0, 31, 37, 38, 32, 78, 171])
FLOOR = ~np.isin(A >> 4, [0, 8, 9, 10, 11, 18, 161, 31, 37, 38, 32, 78, 171, 30, 160, 81, 85, 188, 191, 113, 51, 59, 141, 142, 95, 106, 50, 101, 102, 126, 44, 255])
def spots(name, n, cond, gap, ylo=0, yhi=200):
    m = FLOOR[:, :-3] & AIR[:, 1:-2] & AIR[:, 2:-1] & AIR[:, 3:]
    m[:, :max(0, ylo)] = False; m[:, yhi:] = False
    X, Y, Z = np.nonzero(m & cond[:, None, :]); got = []
    if name in NAMES.values(): k = Y == TOPS[X, Z]; X, Y, Z = X[k], Y[k], Z[k]
    for i in rng.permutation(len(X)):
        p = (int(X[i]), int(Y[i]), int(Z[i]))
        if all((p[0] - q[0]) ** 2 + (p[2] - q[2]) ** 2 + 4 * (p[1] - q[1]) ** 2 > gap * gap for q in got):
            got.append(p)
            if len(got) >= n: break
    out.extend(f'{name} {x - 512} {y + 1} {z - 512}' for x, y, z in got); print(name, len(got))
gx, gz = np.meshgrid(np.arange(W), np.arange(D), indexing='ij')
near = lambda x, z, r: np.hypot(gx - x, gz - z) < r
surf = lambda o: (OWNER == o)
mid = {k: v for k, v in json.load(open('../out/spots.json')).items()}
m = mid['mausoleum']
spots('GRAVE', 60, surf(4) & ~near(296, 208, 24), 10, 74, 100)
spots('CRYPT', 9, (abs(gx - 296) < 12) & (abs(gz - 208) < 10), 5, m[1], m[1] + 2)
spots('WEB', 60, surf(5) & ~near(716, 236, 34), 10, 74, 125); spots('BROOD', 8, near(716, 236, 17), 7, 74, 120)
spots('WOOD', 45, surf(2), 13, 76, 110); spots('FARM', 34, surf(1), 13, 70, 95); spots('FROST', 50, surf(8), 11, 76, 130)
mine = surf(3) & near(812, 520, 66)
spots('MINE_MID', 26, mine & ~near(812, 520, 15), 9, 60, 64); spots('MINE_DEEP', 30, mine & ~near(812, 520, 15), 8, 42, 46); spots('MINE_CRYSTAL', 26, mine & ~near(812, 520, 14), 8, 22, 27)
spots('CINDER', 60, surf(6) & ~near(806, 820, 46), 10, 70, 100); spots('KEEP', 10, near(806, 820, 15), 7, 70, 95)
spots('VOID', 40, surf(7) & ~near(520, 132, 34), 9, 80, 105)
spots('FEN', 50, surf(13) & ~near(72, 336, 24), 9, 74, 95); spots('MURK', 8, near(72, 336, 14), 6, 74, 82)
spots('DUNES', 55, surf(14) & ~near(908, 122, 22) & ~near(908, 84, 24), 9, 74, 100); spots('PYRAMID', 8, near(908, 122, 11), 6, 80, 85)
spots('STAR', 45, surf(15) & ~near(100, 928, 30), 9, 80, 112); spots('ASTRA', 10, near(100, 928, 19), 7, 86, 91)
spots('GEMS', 45, surf(11) & ~near(872, 366, 12), 9, 66, 100); spots('GEODE', 40, surf(16) & ~near(906, 633, 12), 9, 70, 100); spots('PRISM', 40, surf(17) & ~near(378, 105, 12), 9, 80, 112)
def mark(name, x, z):
    y = int(TOPS[x, z])
    while A[x, y + 1, z] and not AIR[x, y + 1, z] or not AIR[x, y + 2, z]: y += 1
    out.append(f'{name} {x - 512} {y + 1} {z - 512}'); print(name, y + 1)
for n, x, z in (('HUB', 512, 526), ('CASTLE', 512, 438), ('FARM', 300, 526), ('WOOD', 380, 710), ('MINE', 726, 520), ('GRAVE', 340, 316), ('WEB', 662, 308), ('CINDER', 745, 752), ('VOID', 520, 185), ('FROST', 560, 800), ('HOME', 112, 122), ('GEMS', 872, 366), ('ACRES', 124, 676), ('FEN', 126, 326), ('DUNES', 868, 150), ('STAR', 152, 888), ('GEODE', 906, 633), ('PRISM', 378, 105), ('PROTO', 1108, 500)):
    mark('WARP_' + n, x, z)
for n, x, z in (('WEAPONS', 487, 500), ('ARMOR', 487, 524), ('RELICS', 537, 500), ('SELL', 537, 524), ('VAULT', 500, 487), ('TRAINER', 524, 487), ('GUIDE', 496, 536), ('KITS', 528, 536), ('ARSENAL', 487, 487), ('GEAR', 537, 487), ('GEMSMITH', 537, 536), ('PETS', 487, 536)):
    out.append(f'NPC_{n} {x - 512} 81 {z - 512}'); assert AIR[x, 81:83, z].all(), n
for n, x, y, z in (('MORVANE', -216, 83, -304), ('BROOD', 204, 112, -276), ('CINDER_KING', 294, 79, 308), ('VOIDWARDEN', 8, 91, -380)): out.append(f'BOSS_{n} {x} {y} {z}')
for n, k in (('HAG', 'hag'), ('KHAMET', 'khamet'), ('ASTRAEON', 'astraeon')): mark('BOSS_' + n, mid[k][0], mid[k][2])
new = json.load(open('../out/spots27.json'));
for i, n in NAMES.items():
    x, z = CENTERS[i]; mark('WARP_' + n, *new['warp'][str(i)])
    if n not in ('TERRACE', 'AUTUMN', 'RIFT'): spots(n, 45, surf(i) & ~near(x, z, 22 if n not in ('CORAL', 'TEMPLE', 'MAW') else 14 if n == 'CORAL' else 33), 9, 60, 128)
    if n == 'RIFT': spots(n, 40, surf(i) & ~near(x, z, 18), 11, 82, 100)
    if n == 'AUTUMN': spots(n, 30, surf(i) & ~near(x, z, 14), 12, 74, 110)
    if n == 'TERRACE': spots(n, 24, surf(i) & near(x, z, 84) & ~near(x, z, 16), 12, 74, 95)
for n, (x, y, z) in new['boss'].items():
    while not (AIR[x, y, z] and AIR[x, y + 1, z] and AIR[x, y + 2, z]): y += 1
    out.append(f'BOSS_{n} {x - 512} {y} {z - 512}'); assert FLOOR[x, y - 1, z], n
open(R + 'spawns.txt', 'w').write('\n'.join(out))
for k, v in mid.items(): print(k, v[0] - 512, v[1], v[2] - 512)
