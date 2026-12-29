"""Icons for 2.8.0: eight armor sets past Infinity and the three forged weapons."""
import sys, os
_src = open('/root/driftmark/tools/tools27.py').read()
exec(_src.split('def save(name')[0].split('for r, (kind')[0])
exec('def save(name' + _src.split('def save(name')[1].split('for r, (kind')[0])
SETS = [('Sporeplate', '7a1a2a', 'ffc8a0'), ('Thunderguard', '1a3ad0', 'fff27a'), ('Frostcrown', '2a80c8', 'f0ffff'), ('Bonewarden', '8a7858', 'fffbe8'), ('Serpentscale', '0a6a3a', 'f0d040'), ('Heartbound', '5a0408', 'ff4a3a'), ('Seraphim', 'e0a820', 'ffffff'), ('Worldshell', '180828', 'd020ff')]
light = lambda c: '%02x%02x%02x' % tuple(int(v + (255 - v) * .45) for v in bytes.fromhex(c))
for t, (n, c0, c1) in enumerate(SETS):
    for p, piece in enumerate(('Helmet', 'Chestplate', 'Leggings', 'Boots')):
        save(f'{n} {piece}', tint(Image.open(R + f'textures/items/titan_{piece.lower()}.png'), c0, light(c0), c1), p, t, like('Titan ' + piece))
    for layer in (1, 2): tint(Image.open(R + f'textures/models/armor/titan_layer_{layer}.png'), c0, light(c0), c1).save(R + f'textures/models/armor/{slug(n)}_layer_{layer}.png')
FORGE = {90: (('d08a10', 'fffbe0'), '8a0c18'), 91: (('14041e', 'ff3ad8'), '14041e'), 92: (('a80a20', 'ffd8c0'), '201014')}
_cols = cols
def cols(t): return FORGE.get(t) or _cols(t)
colors = cols
save('Godslayer', tint(van('iron_sword'), *cols(90)[0], cols(90)[1]), 4, 0, like('Worldeater Greatsword')); save('Worldender', bow(91), 4, 1, like('Worldeater Bow')); save('Worldcleaver', tint(van('iron_axe'), *cols(92)[0], cols(92)[1]), 4, 2, like('Worldeater Waraxe'))
path = R + 'lang/en_US.lang'; have = open(path, encoding='utf8').read()
new = [f'item.skillshop.{s}.name={n}' for n, s in LANG if f'item.skillshop.{s}.name=' not in have]
open(path, 'a', encoding='utf8').write(('' if have.endswith('\n') else '\n') + '\n'.join(new) + '\n')
sheet.crop((0, 0, 8 * 68, 5 * 68)).save('/tmp/s28.png'); print(len(new))
