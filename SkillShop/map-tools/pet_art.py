"""Pet skins: Minecraft's own animal skins, recolored along a gradient so every shaded pixel survives."""
import os
import numpy as np
from PIL import Image
VAN = '/tmp/ent/assets/minecraft/textures/entity/'
OUT = '/root/skillshop/src/main/resources/assets/skillshop/textures/pets/'
os.makedirs(OUT, exist_ok=True)
rgb = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)
# name: (skin, overlay, dark to light colors, how much of the original color stays)
PETS = {
    'gravel_grub': ('silverfish', None, '2c2a28 6b645c a89c8c d8cfc0', .1),
    'quarry_bat': ('bat', None, '17141c 3c3548 7a6a52 d8a860', .15),
    'pebble_golem': ('iron_golem', None, '2a3034 5c676c 8f9c9c c8d4cc', .25),
    'geode_slime': ('slime/magmacube', None, '4a2a8c 8040d0 c078ff 7cf4ff', 0),
    'gemscale_wyrm': ('enderdragon/dragon', 'enderdragon/dragon_eyes', '14233c 1c6a86 38c8c0 d8fff0', 0),
    'barn_hen': ('chicken', None, None, 1),
    'clover_rabbit': ('rabbit/brown', None, '3a2c1c 7a5c38 b89a68 ecdcb4', .2),
    'truffle_pig': ('pig/pig', None, '2c1c18 5c3c30 94685a c8a08c', .15),
    'meadow_cow': ('cow/cow', None, '3c2010 8c4c20 d89048 fff0d8', .2),
    'sunmane': ('horse/horse_white', None, '5c2c08 c07018 f0b840 fff4c8', .1),
    'timber_wolf': ('wolf/wolf', None, '241c18 5c4838 94785c d8c4a8', .2),
    'barrow_hound': ('wolf/wolf_angry', None, '0c1014 28343c 5c7078 b0d0c8', .15),
    'spiderling': ('spider/spider', 'spider_eyes', '140c1c 3c2050 7c4890 d8b0e8', .1),
    'fen_cat': ('cat/siamese', None, '101c14 2c4c34 5c8c5c c0e0a0', .15),
    'cinderling': ('blaze', None, None, 1),
    'gilded_scarab': ('endermite', None, '2c1404 8c5408 e0a020 fff0a0', 0),
    'hollow_stalker': ('enderman/enderman', 'enderman/enderman_eyes', '08040c 1c0c2c 3c1c5c 9c5cd8', 0),
    'fallen_starlet': ('ghast/ghast', None, '28306c 6c80d0 c0d4ff ffffff', 0),
    'cinder_dragon': ('enderdragon/dragon', 'enderdragon/dragon_eyes', '1c0804 6c1408 d84810 ffd060', 0),
    'grove_ocelot': ('cat/ocelot', None, None, 1),
    'harbor_squid': ('squid', None, '0c2034 1c4c70 3c88a8 a8e0e8', .1),
}
for name, (skin, eyes, ramp, keep) in PETS.items():
    im = np.array(Image.open(VAN + skin + '.png').convert('RGBA')).astype(float)
    a = im[..., 3] > 0
    if ramp:
        lum = im[..., :3] @ [.3, .59, .11]
        lo, hi = np.percentile(lum[a], [1, 99])
        t = np.clip((lum - lo) / max(1, hi - lo), 0, 1)
        stops = np.array([rgb(c) for c in ramp.split()])
        new = np.stack([np.interp(t, np.linspace(0, 1, len(stops)), stops[:, c]) for c in range(3)], -1)
        im[..., :3] = np.where(a[..., None], new * (1 - keep) + im[..., :3] * keep, 0)
    if eyes:
        top = np.array(Image.open(VAN + eyes + '.png').convert('RGBA')).astype(float)
        m = (top[..., 3] > 0) & (top[..., :3].sum(-1) > 60)
        im[m] = top[m]; im[m, 3] = 255
    Image.fromarray(im.clip(0, 255).astype(np.uint8)).save(OUT + name + '.png')
