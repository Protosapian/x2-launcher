"""Icons for 2.7.0: ten more ascended sets for every tool, four new weapon types and twelve gems. Weapon shapes stay close to Minecraft's own."""
import re, json, sys
import numpy as np
from PIL import Image
_tail = open('/root/driftmark/tools/tools26.py').read()
exec(_tail.split('rows = [(greatsword')[0].replace('sheet = Image.new', 'sheet = Image.new'))
NEW = "Cogwork,Gloomcap,Stormborn,Glacial,Titanbone,Serpent,Bloodbark,Celestial,Abyssborn,Worldeater".split(',')
OLD = AS
NC = [('8a4a10', 'ffd070'), ('7a1a2a', 'ffc8a0'), ('1a3ad0', 'fff27a'), ('2a80c8', 'f0ffff'), ('8a7858', 'fffbe8'), ('0a6a3a', 'f0d040'), ('5a0408', 'ff4a3a'), ('e0a820', 'ffffff'), ('0a1838', '20e0d0'), ('0c0410', 'd020ff')]
NH = ['4a4038', '6a5040', '28304a', '3a5a7a', '5a2a18', '2a4a20', '2a0a0a', 'f4ecd8', '141c30', '3a1040']
AC2, AH2 = AC + NC, AH + NH
sheet = Image.new('RGBA', (32 * 68, 24 * 68), (45, 45, 54, 255)); LANG = []
def cols(t): return (C[t], HANDLE[t]) if t < 12 else (AC2[t - 12], AH2[t - 12])
colors = cols
# ---- the four new shapes, drawn as gray metal and brown wood and tinted like the vanilla ones
def shape(paint):
    n = 16; a = np.zeros((n, n, 4), np.uint8)
    def dot(x, y, v, wood=False):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < n and 0 <= y < n: a[y, x] = (*((v, int(v * .68), int(v * .4)) if wood else (v, v, v)), 255)
    paint(dot); return a
def outline(a, k=45):
    m = a[..., 3] > 0; o = a.copy()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        s = np.zeros_like(m); s[max(dy, 0):16 + min(dy, 0), max(dx, 0):16 + min(dx, 0)] = m[max(-dy, 0):16 + min(-dy, 0), max(-dx, 0):16 + min(-dx, 0)]
        w = s & (o[..., 3] == 0); o[w] = (k, k, k, 255)
    return o
def flail(d):
    for i in range(7): d(1 + i, 14 - i, 150, True); d(2 + i, 14 - i, 100, True)
    d(8, 7, 210); d(9, 6, 210)
    for x, y in ((9, 4), (10, 3), (11, 2), (12, 3)): d(x, y, 150 if (x + y) % 2 else 220)
    for y in range(5, 12):
        for x in range(8, 16):
            q = np.hypot(x - 11.5, y - 7.8)
            if q < 3: d(x, y, int(235 - 45 * np.hypot(x - 10.5, y - 6.6)))
    for x, y in ((8, 8), (15, 8), (11, 11), (12, 11), (9, 5), (14, 5), (9, 11), (14, 11)): d(x, y, 240)
def scythe(d):
    for i in range(12): d(2 + i, 14 - i, 150, True); d(3 + i, 14 - i, 95, True)
    for x in range(1, 15):
        t = (x - 1) / 13; top = 1.2 + 5.2 * (1 - t) ** 2; w = .6 + 2.6 * np.sin(np.pi * min(1, .12 + t * .75))
        for y in range(16):
            if top <= y <= top + w: d(x, y, 245 if y - top < 1 else 190 if y - top < 2 else 130)
def chakram(d):
    for y in range(16):
        for x in range(16):
            dx, dy = x - 7.5, y - 7.5; q, a = np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx)) % 90
            r = 5.4 + 2.2 * (a / 90) ** 2
            if 3.1 <= q <= r: d(x, y, int(np.clip(250 - 26 * (q - 3) + (dx + dy) * -6, 90, 255)))
def katana(d):
    for i in range(4): d(1 + i, 14 - i, 150 if i % 2 else 90, True); d(2 + i, 14 - i, 90 if i % 2 else 150, True)
    for x, y in ((3, 9), (4, 10), (5, 11), (6, 12), (4, 9), (6, 11)): d(x, y, 200)
    for i in range(11):
        c = np.sin(np.pi * i / 11) * 1.1; d(5 + i - c * .6 + .3, 10 - i - c * .6 + .3, 250); d(6 + i - c * .6 + .3, 10 - i - c * .6 + .3, 165)
SH = {k: Image.fromarray(outline(shape(f))) for k, f in (('flail', flail), ('scythe', scythe), ('chakram', chakram), ('katana', katana))}
def shaped(k): return lambda t: tint(SH[k], *cols(t)[0], cols(t)[1])
# ---- every row: name of the ascended tool, how to draw it, how it is held
rgbw = lambda src, sat_metal: (lambda t: tint(van(src), *cols(t)[0], cols(t)[1]) if sat_metal else tint(van(src), *cols(t)[0]))
def bow(t):
    im = np.array(van('bow_standby')).astype(float); a = im[..., 3] > 0; mx, mn = im[..., :3].max(-1), im[..., :3].min(-1); wood = a & ((mx - mn) / np.maximum(mx, 1) > .18)
    (c0, c1), _ = cols(t); l = lum(im); L = (l - l[wood].min()) / np.ptp(l[wood]); Y, X = np.mgrid[:16, :16]; g = (X + 15 - Y) / 30; g = np.abs(g - g[wood].mean()); g = (g / g[wood].max())[..., None]
    im[..., :3] = np.where(wood[..., None], (rgb(c0) * (1 - g) + rgb(c1) * g) * (.42 + .75 * L)[..., None] + np.clip(L - .8, 0, 1)[..., None] * 200, im[..., :3])
    im[..., :3] = np.where((a & ~wood)[..., None], rgb(c1) * .4 + 150, im[..., :3]); return Image.fromarray(im.clip(0, 255).astype(np.uint8))
def drillart(t): return tint(Image.open(R + 'textures/items/titan_drill.png'), *cols(t)[0])
def swap(src): return lambda t: tint(van(src), *cols(t)[0][::-1], cols(t)[1])
like = lambda n: json.load(open(R + f'models/item/{slug(n)}.json'))['display']
KINDS = [('Bow', bow), ('Waraxe', rgbw('iron_axe', 1)), ('Dagger', rgbw('iron_sword', 1)), ('Spear', rgbw('iron_shovel', 1)), ('Staff', rgbw('blaze_rod', 0)), ('Greatsword', greatsword), ('Twinblades', lambda t: two('shears', t)), ('Javelin', lambda t: two('arrow', t)), ('Tome', tome),
    ('Maul', rgbw('iron_pickaxe', 1)), ('Multitool', rgbw('shears', 1)), ('Pickaxe', rgbw('iron_pickaxe', 1)), ('Drill', drillart), ('Reaper', rgbw('iron_hoe', 1))]
def save(name, im, r, t, disp):
    im.save(R + f'textures/items/{slug(name)}.png'); json.dump({'parent': 'builtin/generated', 'textures': {'layer0': f'skillshop:items/{slug(name)}'}, 'display': disp}, open(R + f'models/item/{slug(name)}.json', 'w'), indent=4)
    show(im.resize((16, 16), 0) if im.size != (16, 16) else im, r, t); LANG.append((name, slug(name)))
for r, (kind, make) in enumerate(KINDS):
    d = like('Dawnfire ' + kind)
    for t, a in enumerate(NEW): save(f'{a} {kind}', make(22 + t), r, t, d)
def can(t):
    (c0, c1), _ = cols(t); im = van('bucket_water'); a = np.array(im).astype(int); water = (a[..., 3] > 0) & (a[..., 2] > a[..., 0] + 30); return ramp(im, [dark(c0), c0, c1], (a[..., 3] > 0) & ~water)
def rod(t): (c0, c1), _ = cols(t); return ramp(van('fireworks'), [dark(c0, .25), dark(c0, .75), c0, c1])
def fell(t):
    (c0, c1), h = cols(t); a = np.array(tint(van('iron_axe'), c1, c0, AH2[(t + 4) % 20])); base = np.array(van('iron_axe')).astype(int)
    head = (base[..., 3] > 0) & (base[..., :3].max(-1) - base[..., :3].min(-1) < 30); m = head.T[::-1, ::-1]; q = a.transpose(1, 0, 2)[::-1, ::-1]; free = m & (a[..., 3] == 0); a[free] = q[free]; return Image.fromarray(a)
FULL = [('Veinpick', lambda t: tint(van('iron_pickaxe'), *cols(t)[0][::-1], AH2[(t + 5) % 20]), 'Godforge Veinpick'), ('Chopper', lambda t: tint(van('iron_axe'), *cols(t)[0], AH2[(t + 9) % 20]), 'Godforge Chopper'), ('Feller', fell, 'Godforge Feller'), ('Watering Can', can, 'Godforge Watering Can'), ('Blast Rod', rod, 'Godforge Charge')]
for r, (kind, make, ref) in enumerate(FULL):
    for t, a in enumerate(OLD + NEW): save(f'{a} {kind}', make(12 + t), 14 + r, t, like(ref))
sword = like('Dawnfire Dagger'); flat_disc = {**sword, **FLAT}
ws = [re.findall(r'"([^"]+)"', l) for l in open(SRC + 'Weapon.java') if l.startswith('        {"')][9:]
for r, (names_, kind, k, d) in enumerate(zip(ws, ('Flail', 'Warscythe', 'Chakram', 'Katana'), ('flail', 'scythe', 'chakram', 'katana'), (sword, {**sword, **BIG}, flat_disc, {**sword, 'thirdperson': {'rotation': [0, 90, -35], 'translation': [0, 1.9, -3.9], 'scale': [1.05] * 3}}))):
    for t, n in enumerate(names_ + [f'{a} {kind}' for a in OLD + NEW]): save(n, shaped(k)(t), 19 + r, t, d)
GE = [('Peridot', '4a8a10', 'd8ff70', 'emerald'), ('Garnet', '5a0618', 'ff5a70', 'diamond'), ('Morganite', 'c86a58', 'ffe4d0', 'quartz'), ('Kunzite', '9a50c8', 'fbd8ff', 'diamond'), ('Benitoite', '1030a8', '80b0ff', 'emerald'), ('Grandidierite', '0a6a60', '80ffe0', 'quartz'),
    ('Red Beryl', 'b00020', 'ff90a0', 'emerald'), ('Paraiba', '00a8b0', 'b0fff4', 'diamond'), ('Sunstone', 'd06000', 'ffe890', 'quartz'), ('Taaffeite', '5a3a7a', 'e0b8f0', 'diamond'), ('Iolite', '2a1a90', '9a90ff', 'emerald'), ('Star Diamond', '90c8d8', 'ffffff', 'nether_star')]
gem_disp = like('Musgravite'); json_v = {}
def facets(c0, c1, seed):
    # Shards of light and dark meeting in points, tiling without a visible seam.
    r = np.random.default_rng(seed); p = r.random((9, 2)) * 16; v = r.permutation(np.linspace(.08, .85, 9)); Y, X = np.mgrid[:16, :16]
    ds = np.stack([np.hypot((X - a + 8) % 16 - 8, ((Y - b_ + 8) % 16 - 8) * .6) for a, b_ in p]); o = np.sort(ds, 0); k = v[ds.argmin(0)] + np.clip(1 - (o[1] - o[0]), 0, 1) * .28 - ((X + Y) % 16) / 90
    k = np.clip(k, 0, 1); s = np.array([rgb(dark(c0, .8)), rgb(c0), rgb(c1), rgb(light(light(c1)))]); im = np.stack([np.interp(k, [0, .3, .8, 1], s[:, c]) for c in range(3)], -1)
    return Image.fromarray(np.dstack([im, np.full((16, 16), 255)]).astype(np.uint8))
import os
for i, (n, c0, c1, src) in enumerate(GE):
    save(n, tint(van(src), c0, c1), 23, i, gem_disp); tex = facets(c0, c1, 270 + i); tex.save(R + f'textures/blocks/{slug(n)}_block.png'); show(tex, 23, 14 + i)
    json.dump({'parent': 'block/cube_all', 'textures': {'all': f'skillshop:blocks/{slug(n)}_block'}}, open(R + f'models/block/{slug(n)}_block.json', 'w')); json_v[f'kind={i}'] = {'model': f'skillshop:{slug(n)}_block'}
json.dump({'variants': json_v}, open(R + 'blockstates/gem_block.json', 'w'), indent=1)
seen = open(R + 'lang/en_US.lang', encoding='utf8').read()
new = [f'item.skillshop.{s}.name={n}' for n, s in LANG if f'item.skillshop.{s}.name=' not in seen]
open(R + 'lang/en_US.lang', 'a', encoding='utf8').write(('' if seen.endswith('\n') else '\n') + '\n'.join(new) + ('\n' if new else ''))
sheet.save('/tmp/tools27.png'); print(len(LANG), len({s for _, s in LANG}), 'new', len(new))
