"""The user wants Minecraft's own item shapes, only recolored. Redraws every weapon and tool that had a shape of its own (drills keep theirs)."""
_src = open('/root/driftmark/tools/tools28.py').read()
exec(_src.split('SETS = [')[0])
W = [re.findall(r'"([^"]+)"', l) for l in open(SRC + 'Weapon.java') if l.startswith('        {"')]
FL = re.findall(r'"([A-Z][^"]+)"', open(SRC + 'Feller.java').read().split('NAMES')[1].split(';')[0])
def plain(src, flip=False, hand=0):
    def make(t):
        (c0, c1), h = cols(t); return tint(van(src), *((c1, c0) if flip else (c0, c1)), cols((t + hand) % 32)[1])
    return make
def disc(t): (c0, c1), _ = cols(t); return ramp(van('ender_pearl'), [dark(c0), c0, c1])
sheet = Image.new('RGBA', (32 * 68, 6 * 68), (45, 45, 54, 255)); n = 0
for r, (names_, kind, make) in enumerate(((W[5], 'Greatsword', plain('iron_sword')), (W[9], 'Flail', plain('iron_axe', True, 3)), (W[10], 'Warscythe', plain('iron_hoe', True, 3)), (W[11], 'Chakram', disc), (W[12], 'Katana', plain('iron_sword', True, 5)), (FL, 'Feller', plain('iron_axe', True, 7)))):
    assert len(names_) == 12, (kind, names_)
    for t, name in enumerate(names_ + [f'{a} {kind}' for a in OLD + NEW]):
        p = R + f'textures/items/{slug(name)}.png'; assert os.path.exists(p), name
        im = make(t); im.save(p); show(im, r, t); n += 1
sheet.save('/tmp/plain.png'); print(n)
