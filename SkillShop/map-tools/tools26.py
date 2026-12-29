"""Icons for the tools added in 2.6.0, on Minecraft's own item shapes."""
import json, re, sys
import numpy as np
from PIL import Image
exec(open('/root/driftmark/tools/field_art.py').read().split('ROWS = [')[0])
SRC = '/root/skillshop/src/main/java/com/skillshop/'
AS = "Dawnfire,Moonfall,Prism,Aether,Discord,Eternity,Zenith,Cataclysm,Oblivion,Origin".split(',')
names = lambda f: re.findall(r'"([^"]+)"', re.search(r'NAMES = \{(.*?)\};', open(SRC + f).read(), re.S).group(1))
weapons = [re.findall(r'"([^"]+)"', l) for l in open(SRC + 'Weapon.java') if l.startswith('        {"')][5:]
LANG, seen = [], open(R + 'lang/en_US.lang', encoding='utf8').read()
sheet = Image.new('RGBA', (22 * 68, 9 * 68), (45, 45, 54, 255))
def show(im, r, t): b = im.resize((64, 64), 0); sheet.paste(b, (t * 68 + 2, r * 68 + 2), b)
van = lambda n: Image.open(VAN + n + '.png').convert('RGBA').crop((0, 0, 16, 16))
FLAT = {'thirdperson': {'rotation': [-90, 0, 0], 'translation': [0, 1, -3], 'scale': [.55] * 3}}
BIG = {'thirdperson': {'rotation': [0, 90, -35], 'translation': [0, 2.6, -4.4], 'scale': [1.25] * 3}, 'firstperson': {'rotation': [0, -135, 25], 'translation': [0, 5, 2], 'scale': [2.1] * 3}}
def put(name, im, r, t, display=None):
    item(name, im, 'winters_fang'); show(im, r, t); LANG.append((name, slug(name)))
    if display:
        p = R + f'models/item/{slug(name)}.json'; m = json.load(open(p)); m['display'].update(display); json.dump(m, open(p, 'w'), indent=4)
def ramp(im, stops, mask=None):
    a = np.array(im).astype(float); m = (a[..., 3] > 0) if mask is None else mask; l = lum(a)
    t = np.clip((l - l[m].min()) / max(1, np.ptp(l[m])), 0, 1); s = np.array([rgb(c) for c in stops])
    n = np.stack([np.interp(t, np.linspace(0, 1, len(s)), s[:, c]) for c in range(3)], -1)
    a[..., :3] = np.where(m[..., None], n, a[..., :3]); return Image.fromarray(a.clip(0, 255).astype(np.uint8))
dark = lambda h, k=.35: ''.join('%02x' % int(v * k) for v in rgb(h))
def colors(t): return (C[t], HANDLE[t]) if t < 12 else (AC[t - 12], AH[t - 12])
def greatsword(t):
    # A broad blade: the sword shape with its edge doubled and a fuller down the middle.
    (c0, c1), h = colors(t); a = np.array(tint(van('iron_sword'), c0, c1, h)); base = np.array(van('iron_sword')).astype(int)
    sat = base[..., :3].max(-1) - base[..., :3].min(-1); blade = (base[..., 3] > 0) & (sat < 30); out = a.copy(); Y, X = np.mgrid[:16, :16]
    blade &= X - Y > -4
    for dy, dx, k in ((1, 0, .62), (0, 1, .5), (-1, 0, 1.0), (0, -1, .9)):
        s = np.roll(np.roll(blade, dy, 0), dx, 1); s[0 if dy == 1 else -1 if dy == -1 else slice(0, 0)] = False
        if dx == 1: s[:, 0] = False
        if dx == -1: s[:, -1] = False
        for y, x in np.argwhere(s & (out[..., 3] == 0)):
            out[y, x, :3] = np.clip(np.array(a[(y - dy) % 16, (x - dx) % 16, :3]) * k, 0, 255); out[y, x, 3] = 255
    for y, x in np.argwhere(blade & (X + Y == 15)): out[y, x, :3] = rgb(light(c1))
    return Image.fromarray(out)
def tome(t):
    (c0, c1), h = colors(t); im = van('book_enchanted'); a = np.array(im).astype(int); red = (a[..., 3] > 0) & (a[..., 0] > a[..., 1] + 25)
    # Leather comes in the tier colors, pages and clasp stay readable.
    out = ramp(im, [dark(c0), c0, c1], red & (lum(a) < 200)); return out
def flat(src, t, k=.3): (c0, c1), _ = colors(t); return ramp(van(src), [dark(c0, k), c0, c1, light(light(c1))])
def two(src, t, h2=None): (c0, c1), h = colors(t); return tint(van(src), c0, c1, h2 or h)
rows = [(greatsword, BIG), (lambda t: two('shears', t), None), (lambda t: two('arrow', t), BIG), (tome, FLAT)]
for r, ((make, disp), ws, kind) in enumerate(zip(rows, weapons, ('Greatsword', 'Twinblades', 'Javelin', 'Tome'))):
    for t, n in enumerate(ws + [a + ' ' + kind for a in AS]): put(n, make(t), r, t, disp)
def feller(t):
    # Copper and later metals sit on a doubled axe head, so it does not pass for the plain axe.
    (c0, c1), h = colors(t); a = np.array(tint(van('iron_axe'), c1, c0, HANDLE[(t + 4) % 12])); base = np.array(van('iron_axe')).astype(int)
    head = (base[..., 3] > 0) & (base[..., :3].max(-1) - base[..., :3].min(-1) < 30); m = head.T[::-1, ::-1]; b = a.transpose(1, 0, 2)[::-1, ::-1]; free = m & (a[..., 3] == 0); a[free] = b[free]
    return Image.fromarray(a)
for t, n in enumerate(names('Feller.java')): put(n, feller(t), 4, t)
def can(t):
    (c0, c1), _ = colors(t); im = van('bucket_water'); a = np.array(im).astype(int); water = (a[..., 3] > 0) & (a[..., 2] > a[..., 0] + 30)
    return ramp(im, [dark(c0), c0, c1], (a[..., 3] > 0) & ~water)
for t, n in enumerate(names('WateringCan.java')): put(n, can(t), 5, t, FLAT)
for t, n in enumerate(names('BlastRod.java')): put(n, ramp(van('fireworks'), [dark(C[t][0], .25), dark(C[t][0], .75), C[t][0], C[t][1]]), 6, t, FLAT)
G = [('Cleansing Bell', 'brewing_stand', '8a5a10 ffd860 fffbe0'), ('Mana Flask', 'potion_bottle_drinkable', '103070 3a90ff c0f4ff'), ('Treat Pouch', 'leather', '4a2a14 a86a38 f0c890'), ('Dowsing Rod', 'stick', '3a2408 b07828 ffe080'),
    ('Storm Bottle', 'experience_bottle', '1a2050 5a78e8 f8ffb0'), ('War Horn', 'bone', '4a3420 c8a878 fff6e0')]
def gadget(n, s, c):
    im = ramp(van(s), c.split())
    if n == 'Mana Flask': im.alpha_composite(ramp(van('potion_overlay'), ['1a50c0', '3a90ff', 'a0f0ff']))
    return im
for t, (n, s, c) in enumerate(G): put(n, gadget(n, s, c), 7, t, None if s in ('stick', 'bone') else FLAT)
if '--check' in sys.argv: print([n for n, s in LANG if f'item.skillshop.{s}.name=' in seen])
new = [f'item.skillshop.{s}.name={n}' for n, s in LANG if f'item.skillshop.{s}.name=' not in seen]
open(R + 'lang/en_US.lang', 'a', encoding='utf8').write(('' if seen.endswith('\n') else '\n') + '\n'.join(new) + ('\n' if new else ''))
sheet.save('/tmp/tools26.png'); print(len(LANG), len(set(s for _, s in LANG)), len(new))
