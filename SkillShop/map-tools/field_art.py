import json
import numpy as np
from PIL import Image
R = '/root/skillshop/src/main/resources/assets/skillshop/'
VAN = '/tmp/van/'
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
def light(h): return ''.join('%02x' % int(v + (255 - v) * .3) for v in rgb(h))
def slug(n): return n.lower().replace("'", '').replace(' ', '_')
def lum(a): return a[..., :3] @ [.3, .59, .11]
def tint(src, c0, c1, handle=None):
    im = np.array(src.convert('RGBA')).astype(float); a = im[..., 3] > 0; l = lum(im)
    sat = (im[..., :3].max(-1) - im[..., :3].min(-1)) / np.maximum(im[..., :3].max(-1), 1)
    metal = a & (sat < .18) if handle else a
    h, w = l.shape; Y, X = np.mgrid[:h, :w]; g = ((X / w + 1 - Y / h) / 2)[..., None]
    L = np.clip((l - l[metal].min()) / max(1, np.ptp(l[metal])), 0, 1)
    c = rgb(c0) * (1 - g) + rgb(c1) * g; o = im.copy()
    o[..., :3] = np.where(metal[..., None], c * (.38 + .75 * L)[..., None] + np.clip(L - .8, 0, 1)[..., None] * 220, o[..., :3])
    rest = a & ~metal
    if handle and rest.any(): o[..., :3] = np.where(rest[..., None], rgb(handle) * (.45 + .75 * l / max(1, l[rest].max()))[..., None], o[..., :3])
    return Image.fromarray(o.clip(0, 255).astype(np.uint8))
sheet = Image.new('RGBA', (12 * 68, 8 * 68), (45, 45, 54, 255))
def show(im, r, t): b = im.resize((64, 64), 0); sheet.paste(b, (t * 68 + 2, r * 68 + 2), b)
def item(name, im, like):
    im.save(R + f'textures/items/{slug(name)}.png'); m = json.load(open(R + f'models/item/{like}.json'))
    m['textures']['layer0'] = f'skillshop:items/{slug(name)}'; json.dump(m, open(R + f'models/item/{slug(name)}.json', 'w'), indent=4)
C = [('8a8a92', 'd8d8e0'), ('b0582a', 'ffb880'), ('3a78d8', 'c0f0ff'), ('2a7a34', 'b8f090'), ('d84a10', 'ffd060'), ('8a0c20', 'ff7080'), ('e09a10', 'fff4b0'), ('1a2a6a', '60d8ff'), ('6a7a90', 'ffa850'), ('5a28c0', 'ffd0ff'), ('201430', 'b060ff'), ('ff5a20', 'fff8d0')]
HANDLE = ['7a5a34', '6a4020', '35506a', '4a5a2a', '4a2a1c', '3a1418', '8a6420', '20283a', '4a4a54', '3a2a5a', '181020', 'f0e8dc']
AC = [('ff8a00', 'fff3a0'), ('5a78e0', 'e8eeff'), ('ff5ad0', '7afcff'), ('b8a0ff', 'ffffff'), ('e01050', '30101c'), ('ff3030', '40c8ff'), ('20b0a0', 'f0ffd0'), ('c02a10', 'ffd24a'), ('301050', 'ff50c0'), ('ffd84a', '50ffd0')]
AH = ['5a3010', '28345a', '4a2050', '6a5a90', '200810', '202028', '104038', '30100a', '100818', '6a5020']
ROWS = [('iron_pickaxe', "Scrap Veinpick,Copper Veinpick,Rimevein,Rootvein,Cindervein,Bloodvein,Sunvein,Abyssvein,Titan Veinpick,Starvein,Hollowvein,Godforge Veinpick"),
    ('iron_hoe', "Gleaner's Sickle,Copper Sickle,Frostcut Sickle,Briar Sickle,Kindling Sickle,Crimson Sickle,Noonday Sickle,Fathom Sickle,Titan Sickle,Harvest Comet,Duskreaper,Godforge Sickle"),
    ('iron_axe', "Rind Splitter,Copper Chopper,Frostrind Chopper,Vinecutter,Ember Chopper,Crimson Chopper,Sunrind Chopper,Deepvine Chopper,Titan Chopper,Gourdfall,Lanternbane,Godforge Chopper")]
LANG = []
for r, (src, names) in enumerate(ROWS):
    for t, n in enumerate(names.split(',')):
        c0, c1 = C[t]
        # Veinpicks carry a second metal at the tips, so they do not pass for the plain pickaxe of their tier.
        im = tint(Image.open(VAN + src + '.png'), *((c1, c0) if r == 0 else (c0, c1)), HANDLE[(t + 5 * (r == 0)) % 12]); item(n, im, 'winters_fang'); show(im, r, t); LANG.append((n, slug(n)))
for t, a in enumerate("Dawnfire,Moonfall,Prism,Aether,Discord,Eternity,Zenith,Cataclysm,Oblivion,Origin".split(',')):
    im = tint(Image.open(VAN + 'iron_hoe.png'), *AC[t], AH[t]); item(a + ' Reaper', im, 'winters_fang'); show(im, 3, t); LANG.append((a + ' Reaper', slug(a + ' Reaper')))
SETS = [('Prospector', 'c08038', 'ffe9a0'), ('Geologist', '6a7e90', '50f0c0'), ('Gemguard', 'a030d0', '50f0ff'), ('Deepcore', '3a4688', 'ff8a30'), ('Worldheart', '10a060', '80ffee'), ('Motherlode', 'f0b020', 'ff50b0'),
    ('Haymaker', 'e0b840', 'a86a28'), ('Orchardist', 'd03a30', '80d850'), ('Harvester', 'e87820', '5a8a30'), ('Verdant', '2a9a40', 'd0ff70'), ('Cropking', '8a2aa0', 'ffd840'), ('Evergreen', '107050', 'f8fff8')]
for t, (n, c0, c1) in enumerate(SETS):
    for p, piece in enumerate(['Helmet', 'Chestplate', 'Leggings', 'Boots']):
        im = tint(Image.open(R + f'textures/items/titan_{piece.lower()}.png'), c0, light(c0), c1); item(f'{n} {piece}', im, 'titan_' + piece.lower()); show(im, 4 + p, t); LANG.append((f'{n} {piece}', slug(f'{n} {piece}')))
    for layer in (1, 2):
        tint(Image.open(R + f'textures/models/armor/titan_layer_{layer}.png'), c0, light(c0), c1).save(R + f'textures/models/armor/{slug(n)}_layer_{layer}.png')
path = R + 'lang/en_US.lang'; have = open(path, encoding='utf8').read()
new = [f'item.skillshop.{s}.name={n}' for n, s in LANG if f'item.skillshop.{s}.name=' not in have]
open(path, 'a', encoding='utf8').write(('' if have.endswith('\n') else '\n') + '\n'.join(new) + ('\n' if new else ''))
sheet.save('/tmp/field.png')
