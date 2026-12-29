import numpy as np
from scipy.ndimage import zoom

W = D = 1024
H = 168
A = np.zeros((W, H, D), np.uint16)
rng = np.random.default_rng(7)

B = dict(air=0, stone=1, grass=2, dirt=3, cobble=4, planks=5, bedrock=7, water=9, lava=11, sand=12, gravel=13,
         gold_ore=14, iron_ore=15, coal_ore=16, log=17, leaves=18, glass=20, lapis_ore=21, sandstone=24, web=30,
         tallgrass=31, deadbush=32, wool=35, dandelion=37, flower=38, brown_mush=39, red_mush=40, gold_block=41, iron_block=42,
         dslab=43, slab=44, brick=45, tnt=46, bookshelf=47, mossy=48, obsidian=49, torch=50, fire=51, oak_stairs=53, chest=54,
         diamond_ore=56, workbench=58, wheat=59, farmland=60, furnace=61, ladder=65, rail=66, cobble_stairs=67, redstone_ore=73,
         snow=78, ice=79, clay=82, reeds=83, fence=85, pumpkin=86, netherrack=87, soulsand=88, glowstone=89, jack=91,
         sglass=95, trapdoor=96, sbrick=98, iron_bars=101, pane=102, melon=103, vine=106, gate=107, brick_stairs=108,
         sbrick_stairs=109, mycelium=110, lily=111, nbrick=112, nbrick_fence=113, nbrick_stairs=114, cauldron=118, endstone=121,
         wslab=126, emerald_ore=129, spruce_stairs=134, birch_stairs=135, carrots=141, potatoes=142, anvil=145, quartz=155, quartz_stairs=156,
         sclay=159, log2=162, leaves2=161, acacia_stairs=163, dark_stairs=164, slime=165, prismarine=168, sealantern=169, hay=170, carpet=171,
         hclay=172, coal_block=173, pice=174, dplant=175, rsandstone=179, spruce_fence=188, dark_fence=191, stairs_none=0)


def b(name, meta=0):
    return B[name] << 4 | meta


def smooth_noise(shape, scale, seed, octaves=4):
    r = np.random.default_rng(seed)
    out = np.zeros(shape, np.float32)
    amp = total = 0
    a = 1.0
    for o in range(octaves):
        s = max(2.0, scale / 2 ** o)
        g = r.random([int(n / s) + 4 for n in shape], np.float32)
        z = zoom(g, [s] * len(shape), order=1 if len(shape) == 3 else 3, prefilter=False)
        off = r.integers(0, max(1, int(s)), len(shape))
        out += a * z[tuple(slice(k, k + n) for k, n in zip(off, shape))]
        total += a
        a *= 0.5
        if s <= 2:
            break
    out /= total
    return out


def put(x, y, z, v):
    if 0 <= x < W and 0 <= y < H and 0 <= z < D:
        A[x, y, z] = v


def get(x, y, z):
    return int(A[x, y, z]) if 0 <= x < W and 0 <= y < H and 0 <= z < D else 0


def fill(x0, y0, z0, x1, y1, z1, v):
    x0, x1 = sorted((x0, x1)); y0, y1 = sorted((y0, y1)); z0, z1 = sorted((z0, z1))
    A[max(x0, 0):x1 + 1, max(y0, 0):y1 + 1, max(z0, 0):z1 + 1] = v


DIRS = 'ESWN'
STAIR = {'E': 0, 'W': 1, 'S': 2, 'N': 3}
FACE = {'N': 2, 'S': 3, 'W': 4, 'E': 5}
TORCH = {'E': 1, 'W': 2, 'S': 3, 'N': 4}
DOOR = {'E': 0, 'S': 1, 'W': 2, 'N': 3}


class Frame:
    """Local building space: +x is east and +z south before rot quarter-turns clockwise."""

    def __init__(self, x, y, z, rot=0):
        self.x, self.y, self.z, self.rot = x, y, z, rot % 4

    def pos(self, x, y, z):
        for _ in range(self.rot):
            x, z = -z, x
        return self.x + x, self.y + y, self.z + z

    def d(self, c):
        return DIRS[(DIRS.index(c) + self.rot) % 4]

    def set(self, x, y, z, v):
        put(*self.pos(x, y, z), v)

    def get(self, x, y, z):
        return get(*self.pos(x, y, z))

    def box(self, x0, y0, z0, x1, y1, z1, v):
        p, q = self.pos(x0, y0, z0), self.pos(x1, y1, z1)
        fill(*p, *q, v)

    def stair(self, x, y, z, name, up, flip=False):
        self.set(x, y, z, b(name, STAIR[self.d(up)] + (4 if flip else 0)))

    def torch(self, x, y, z, facing):
        self.set(x, y, z, b('torch', TORCH[self.d(facing)]))

    def faced(self, x, y, z, name, facing):
        self.set(x, y, z, b(name, FACE[self.d(facing)]))

    def log(self, x, y, z, axis, name='log', kind=0):
        a = axis
        if self.rot % 2 and axis in 'xz':
            a = 'z' if axis == 'x' else 'x'
        self.set(x, y, z, b(name, kind + {'y': 0, 'x': 4, 'z': 8}[a]))

    def door(self, x, y, z, facing, ident=64):
        self.set(x, y, z, ident << 4 | DOOR[self.d(facing)])
        self.set(x, y + 1, z, ident << 4 | 8)
