import sys, math, random
import mk
from mk import *
OUT = H+'/city/game/assets/props/'; mk.S = 1.0
MATS.clear(); MATS.update(wood=((.38, .24, .12), 0, .8), wood2=((.22, .13, .07), 0, .8), metal=((.22, .23, .24), .8, .45), dark=((.03, .03, .032), .2, .6), rust=((.3, .12, .05), .4, .8), red=((.55, .03, .025), .1, .45), orange=((.9, .22, .02), 0, .5), white=((.8, .8, .78), 0, .5), concrete=((.45, .44, .42), 0, .9), green=((.05, .16, .08), .2, .55), blue=((.03, .12, .35), .3, .5), yellow=((.8, .52, .03), .1, .45), lamp=((.95, .9, .75), 0, .3), lred=((.9, .02, .01), 0, .3), lyel=((.9, .55, .02), 0, .3), lgrn=((.02, .85, .25), 0, .3), glass=((.02, .03, .035), .4, .06), fabric=((.12, .14, .2), 0, .95), rubber=((.02, .02, .02), 0, .9), steel=((.5, .51, .53), 1, .3), cloth=((.03, .07, .3), 0, .8))
def crate(g):
    g.box((0, 0, .5), (.92, .92, .92), 'wood2', .005)
    for s in (-1, 1):
        for i in range(5): g.box((s*.47, -.4+i*.2, .5), (.03, .185, .96), 'wood', .006); g.box((-.4+i*.2, s*.47, .5), (.185, .03, .96), 'wood', .006); g.box((-.4+i*.2, 0, .5+s*.47), (.185, .96, .03), 'wood', .006)
        for t in (-1, 1): g.box((s*.5, 0, .5+t*.44), (.03, 1.02, .1), 'wood', .006); g.box((0, s*.5, .5+t*.44), (1.02, .03, .1), 'wood', .006); g.box((s*.5, t*.45, .5), (.03, .1, .8), 'wood', .006); g.box((t*.45, s*.5, .5), (.1, .03, .8), 'wood', .006)
        g.box((s*.5, 0, .5), (.025, .1, 1.12), 'wood', .006, rx=45); g.box((0, s*.5, .5), (.1, .025, 1.12), 'wood', .006, ry=45)
def barrel(g, m='red'):
    g.rev([(.0, .28), (.02, .295), (.28, .29), (.3, .305), (.33, .305), (.35, .29), (.55, .29), (.57, .305), (.6, .305), (.62, .29), (.86, .295), (.885, .3), (.89, .275), (.87, .27)], m, ax='z', seg=26); g.cyl((.14, 0, .87), (.14, 0, .89), .045, 'metal', 12, .003); g.rev([(.38, .294), (.5, .294)], 'yellow' if m == 'red' else 'white', ax='z', seg=26)
def cone(g): g.box((0, 0, .02), (.38, .38, .04), 'dark', .01); g.rev([(.04, .15), (.7, .028)], 'orange', ax='z', seg=20); g.rev([(.3, .112), (.44, .083)], 'white', ax='z', seg=20); g.rev([(.52, .068), (.6, .052)], 'white', ax='z', seg=20)
def barrier(g): g.ext([(-.3, 0), (.3, 0), (.3, .08), (.13, .3), (.09, .82), (-.09, .82), (-.13, .3), (-.3, .08)], 2.4, 'concrete', .015)
def dumpster(g):
    b = g.ext([(-.6, .15), (.55, .15), (.75, 1.15), (-.6, 1.3)], 1.9, 'green', .02); g.box((0, .06, 1.27), (1.94, 1.4, .05), 'dark', .015, rx=-6.4)
    for i in range(5): g.box((-.76+i*.38, .67, .66), (.06, .05, .95), 'green', .01, rx=-11)
    for q in (-1, 1): g.box((q*1.0, 0, .85), (.1, .9, .12), 'metal', .01); [g.cyl((q*.8-.03, y, .08), (q*.8+.03, y, .08), .08, 'rubber', 12) for y in (-.45, .4)]
def bench(g):
    for i in range(4): g.box((0, -.2+i*.12, .45), (1.7, .1, .035), 'wood', .008); g.box((0, -.3-.02*i, .58+i*.11), (1.7, .03, .09), 'wood', .008, rx=10)
    for q in (-.7, .7): g.box((q, -.02, .42), (.05, .5, .03), 'dark', .005); g.box((q, .18, .2), (.05, .04, .42), 'dark', .005); g.box((q, -.28, .45), (.05, .04, .95), 'dark', .005, rx=6); g.box((q, -.02, .64), (.05, .45, .03), 'dark', .005); g.box((q, .18, .53), (.04, .04, .2), 'dark', .005)
def table(g):
    g.box((0, 0, .74), (1.5, .85, .04), 'wood', .01); [g.box((x*.68, y*.35, .36), (.06, .06, .72), 'wood2', .006) for x in (-1, 1) for y in (-1, 1)]; [g.box((0, y*.35, .68), (1.35, .025, .08), 'wood2', .004) for y in (-1, 1)]
def chair(g):
    g.box((0, 0, .45), (.42, .42, .035), 'wood', .01); [g.box((x*.18, .18, .22), (.035, .035, .44), 'wood2', .004) for x in (-1, 1)]; [g.box((x*.18, -.19, .47), (.035, .035, .94), 'wood2', .004, rx=3) for x in (-1, 1)]; [g.box((0, -.205, .6+i*.13), (.36, .02, .07), 'wood', .005) for i in range(3)]
def sofa(g):
    g.box((0, 0, .25), (2.0, .85, .28), 'fabric', .05, seg=3); g.box((0, -.36, .6), (2.0, .22, .6), 'fabric', .07, seg=3)
    for q in (-1, 1): g.box((q*.92, .02, .45), (.2, .85, .42), 'fabric', .07, seg=3); g.box((q*.41, .08, .46), (.8, .66, .18), 'fabric', .06, seg=3); [g.box((q*.9, y, .05), (.06, .06, .1), 'wood2', .005) for y in (-.35, .35)]
def container(g):
    g.box((0, 0, 1.3), (2.36, 6.0, 2.5), 'blue', .01)
    for i in range(24): [g.box((q*1.2, -2.8+i*.243, 1.3), (.05, .12, 2.3), 'blue', .012) for q in (-1, 1)]
    for x in (-1, 1):
        for y in (-1, 1): g.box((x*1.17, y*2.98, 1.3), (.1, .12, 2.6), 'blue', .01)
        for z in (.06, 2.54): g.box((x*1.17, 0, z), (.12, 6, .12), 'blue', .01)
    for x in (-.8, -.35, .35, .8): g.cyl((x, 3.05, .15), (x, 3.05, 2.45), .025, 'steel', 8, 0); g.box((x, 3.07, 1.1), (.03, .03, .3), 'steel', .005, ry=30)
    g.box((0, 3.01, 1.3), (.02, .03, 2.4), 'dark', 0)
def tire(g): g.rev([(-.11, .2), (-.12, .28), (-.1, .33), (.1, .33), (.12, .28), (.11, .2)], 'rubber', (0, 0, .12), ax='z', seg=26, bev=.01)
def ball(g):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=.24); bm.transform(Matrix.Translation((0, 0, .24))); g._ob(bm, 'orange')
def ramp(g): g.ext([(-2, 0), (2, 0), (2, 1.3), (1.9, 1.3), (-2, .05)], 2.6, 'wood', .01); [g.box((q*1.31, 0, .3), (.05, 4, .5), 'metal', .01, rx=17.6) for q in (-1, 1)]
def plank(g): g.box((0, 0, .04), (.35, 3.2, .08), 'wood', .01)
def wall(g): g.box((0, 0, 1.25), (3, .22, 2.5), 'concrete', .015)
def fridge(g): g.box((0, 0, .9), (.75, .7, 1.8), 'white', .025, seg=3); g.box((0, .352, 1.2), (.74, .012, .012), 'dark', 0); g.box((-.3, .38, 1.45), (.03, .04, .35), 'steel', .01); g.box((-.3, .38, .85), (.03, .04, .5), 'steel', .01)
def trampoline(g):
    g.cyl((0, 0, .5), (0, 0, .52), 1.35, 'dark', 32, 0); g.rev([(.47, 1.32), (.47, 1.55), (.55, 1.55), (.55, 1.32)], 'cloth', ax='z', seg=32, bev=.02)
    for i in range(6): a = math.pi/3*i; g.cyl((1.45*math.cos(a), 1.45*math.sin(a), 0), (1.45*math.cos(a), 1.45*math.sin(a), .5), .03, 'steel', 8, 0)
def trash(g): g.rev([(0, .24), (.03, .27), (.78, .29), (.8, .31), (.84, .31), (.95, .2), (.97, .05)], 'dark', ax='z', seg=20); [g.box((.283*math.cos(a), .283*math.sin(a), .42), (.02, .03, .7), 'metal', .003, rz=math.degrees(a)) for a in [i*math.pi/8 for i in range(16)]]
def hydrant(g):
    g.rev([(0, .16), (.05, .16), (.06, .11), (.5, .105), (.52, .14), (.57, .14), (.6, .12), (.7, .06), (.72, .03), (.77, .03)], 'red', ax='z', seg=18); g.cyl((-.2, 0, .4), (.2, 0, .4), .055, 'red', 12, .01); g.cyl((0, 0, .4), (0, .2, .4), .07, 'red', 12, .01)
def light(g):
    g.rev([(0, .16), (.3, .14), (.35, .09), (4, .075), (7.6, .055)], 'dark', ax='z', seg=12); g.strip([(0, 7.5), (.5, 7.95), (1.2, 8.1), (2.1, 8.15)], .07, .07, 'dark'); g.box((0, 2.2, 8.13), (.26, .8, .1), 'dark', .03); g.box((0, 2.25, 8.07), (.2, .6, .02), 'lamp', 0)
def tlight(g):
    g.rev([(0, .16), (.4, .14), (.45, .09), (5.6, .07)], 'dark', ax='z', seg=12); g.cyl((0, 0, 5.4), (0, 5.2, 5.6), .05, 'dark', 10, 0)
    for y, z in ((5.0, 5.35), (2.8, 5.27), (.0, 3.2)): 
        x = 0 if y else 0; yy = y if y else .22
        g.box((0, yy, z), (.2, .32, .95), 'dark', .02); [g.box((-.16, yy, z+.3-i*.3+.12), (.16, .24, .02), 'dark', .004) for i in range(3)]
    g.box((0, -.22, 2.5), (.12, .3, .32), 'dark', .02)
def tl_lens(k, i, m):
    def f(g):
        for y, z in ((5.0, 5.35), (2.8, 5.27), (.22, 3.2)): g.cyl((-.1, y, z+.3-i*.3), (-.112, y, z+.3-i*.3), .105, m, 14, 0)
    return f
def busstop(g):
    for x in (-1.5, 1.5): g.box((x, -.6, 1.25), (.08, .08, 2.5), 'dark', .01); g.box((x, .5, 1.25), (.08, .08, 2.5), 'dark', .01)
    g.box((0, -.05, 2.53), (3.4, 1.6, .08), 'dark', .02); g.box((0, -.62, 1.35), (2.9, .02, 1.9), 'glass', 0); g.box((-1.5, -.05, 1.35), (.02, 1.0, 1.9), 'glass', 0); g.box((0, -.35, .48), (2.2, .35, .05), 'steel', .01); [g.box((x, -.35, .24), (.05, .3, .46), 'dark', .01) for x in (-.9, .9)]; g.box((1.5, -.05, 1.3), (.1, 1.0, 1.8), 'blue', .02)
def mailbox(g): g.box((0, 0, .75), (.5, .5, .8), 'blue', .02); g.cyl((-.25, 0, 1.15), (.25, 0, 1.15), .25, 'blue', 20, .01); [g.box((x*.2, y*.2, .18), (.06, .06, .36), 'blue', .005) for x in (-1, 1) for y in (-1, 1)]; g.box((0, .26, 1.1), (.36, .03, .05), 'dark', .005)
def ac(g): g.box((0, 0, .6), (1.8, 1.4, 1.1), 'metal', .03); g.cyl((0, 0, 1.15), (0, 0, 1.2), .5, 'dark', 20, .01); [g.box((0, .71, .3+i*.1), (1.6, .02, .05), 'dark', 0) for i in range(8)]
def tank(g): g.rev([(1.6, 1.5), (4.2, 1.5), (4.9, .1)], 'wood2', ax='z', seg=22); [g.rev([(1.8+i*.7, 1.53), (1.86+i*.7, 1.53)], 'dark', ax='z', seg=22) for i in range(4)]; [g.box((x*.95, y*.95, .8), (.14, .14, 1.6), 'metal', .01) for x in (-1, 1) for y in (-1, 1)]
def explosive(g): barrel(g)
def gascan(g): g.box((0, 0, .2), (.18, .34, .36), 'red', .03, seg=3); g.box((0, 0, .42), (.03, .2, .03), 'red', .01); g.cyl((0, .13, .36), (0, .2, .47), .025, 'dark', 10, .004)
MATS.update(cred=((.5, .035, .03), 0, .75), cgreen=((.04, .24, .1), 0, .75), cream=((.78, .72, .58), 0, .75), lime=((.25, .5, .05), 0, .5), lemon=((.85, .6, .04), 0, .5), apple=((.6, .04, .03), 0, .4), plum=((.2, .03, .14), 0, .4), clay=((.42, .16, .08), 0, .85), leafg=((.05, .16, .03), 0, .9), sky=((.05, .25, .5), .2, .4), bag=((.012, .012, .014), 0, .35))
def shade(g, y, z, r, c, n=8):
    for i in range(n):
        a, b = 2*math.pi*i/n, 2*math.pi*(i+1)/n; bm = bmesh.new(); V = [bm.verts.new(q) for q in ((0, y, z), (r*math.cos(a), y+r*math.sin(a), z-.42), (r*math.cos(b), y+r*math.sin(b), z-.42), (r*math.cos(b), y+r*math.sin(b), z-.56), (r*math.cos(a), y+r*math.sin(a), z-.56))]
        bm.faces.new(V[:3]); g._ob(bm, c if i % 2 else 'cream'); bm = bmesh.new(); W = [bm.verts.new(q) for q in ((r*math.cos(a), y+r*math.sin(a), z-.42), (r*math.cos(a), y+r*math.sin(a), z-.56), (r*math.cos(b), y+r*math.sin(b), z-.56), (r*math.cos(b), y+r*math.sin(b), z-.42))]; bm.faces.new(W); g._ob(bm, c if i % 2 else 'cream')
def cafe(c):
    def f(g):
        g.box((0, 0, .45), (1.3, .4, .05), 'wood', .01); g.box((0, -.2, .78), (1.3, .04, .34), 'wood', .01, rx=8)
        for q in (-.55, .55): g.box((q, -.02, .22), (.04, .38, .44), 'dark', .005); g.box((q, -.2, .6), (.04, .04, .5), 'dark', .005, rx=8)
        g.cyl((0, .82, .71), (0, .82, .74), .36, 'steel', 24, .005); g.cyl((0, .82, 0), (0, .82, 2.45), .025, 'dark', 10, 0); g.cyl((0, .82, 0), (0, .82, .05), .26, 'dark', 20, .01); shade(g, .82, 2.5, 1.25, c)
        for x, y in ((-.16, .72), (.17, .92)): g.cyl((x, y, .74), (x, y, .84), .035, 'cream', 12, 0)
    return f
def cart(g):
    g.box((0, 0, .72), (1.7, .8, .62), 'cred', .03); g.box((0, 0, 1.05), (1.8, .9, .05), 'steel', .01); g.box((0, .41, .74), (1.3, .012, .3), 'cream', .004); g.box((.35, -.05, 1.17), (.8, .55, .2), 'steel', .02); g.box((-.5, -.05, 1.1), (.5, .5, .06), 'dark', .01)
    for x in (-.6, .6): g.cyl((x, .43, .28), (x, .49, .28), .28, 'rubber', 20, .01); g.cyl((x, .48, .28), (x, .5, .28), .14, 'steel', 14, 0); g.cyl((x, -.49, .28), (x, -.43, .28), .28, 'rubber', 20, .01)
    for i in range(4): g.cyl((-.68+i*.12, -.25, 1.16), (-.68+i*.12, .12, 1.16), .03, 'clay', 8, .01)
    for i, c in enumerate(('apple', 'lemon', 'lime')): g.cyl((-.2+i*.09, .3, 1.07), (-.2+i*.09, .3, 1.25), .028, c, 10, .005)
    g.cyl((-.75, -.3, 1.05), (-.75, -.3, 2.4), .022, 'dark', 8, 0); shade(g, -.05, 2.62, 1.2, 'lemon'); g.cyl((0, -.05, 1), (0, -.05, 2.6), .025, 'dark', 8, 0)
def stand(g):
    random.seed(3)
    for x in (-1.2, 1.2): g.box((x, -.4, 1.2), (.06, .06, 2.4), 'wood2', .005); g.box((x, .45, 1.05), (.06, .06, 2.1), 'wood2', .005)
    for i in range(8): g.box((-1.14+i*.326, .1, 2.27), (.326, 1.35, .02), 'cgreen' if i % 2 else 'cream', .004, rx=-14); g.box((-1.14+i*.326, .755, 2.03), (.326, .012, .16), 'cgreen' if i % 2 else 'cream', .003)
    g.box((0, -.02, .4), (2.4, .8, .8), 'wood', .01)
    for i, c in enumerate(('apple', 'lemon', 'lime', 'plum')):
        for r in range(2):
            x, y, z = -.88+i*.587, -.2+r*.42, .93-r*.09; g.box((x, y, z-.06), (.55, .4, .14), 'wood2', .006, rx=-12); k = c if r else ('lemon', 'lime', 'orange', 'apple')[i]
            for a in range(5):
                for b in range(3): bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=.052); bm.transform(Matrix.Translation((x-.2+a*.1, y-.11+b*.11, z+.045-(b-1)*.024+random.random()*.015))); g._ob(bm, k)
def newsbox(g):
    for i, c in enumerate(('apple', 'sky', 'lemon')): x = -.5+i*.5; g.box((x, 0, .72), (.42, .4, .72), c, .015); g.box((x, .205, .82), (.3, .012, .3), 'dark', .003); g.box((x, .212, .8), (.24, .006, .22), 'cream', 0); g.box((x, 0, .18), (.34, .32, .36), 'dark', .01)
def planter(g):
    g.box((0, 0, .28), (1.5, .55, .56), 'clay', .03); g.box((0, 0, .55), (1.36, .42, .04), 'leafg', 0); random.seed(5)
    for i in range(26): bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=1, radius=random.uniform(.08, .16)); bm.transform(Matrix.Translation((random.uniform(-.62, .62), random.uniform(-.16, .16), random.uniform(.6, .8)))); g._ob(bm, 'leafg' if i % 4 else ('apple', 'lemon', 'cream')[i//4 % 3])
def bags(g):
    random.seed(8)
    for x, y, r in ((-.45, 0, .33), (.2, .05, .36), (-.1, -.25, .3), (.62, -.1, .27)):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=3, radius=r)
        for v in bm.verts: v.co *= 1+random.uniform(-.05, .05); v.co.z *= .85; v.co.z = max(v.co.z, -r*.6)
        bm.transform(Matrix.Translation((x, y, r*.6))); g._ob(bm, 'bag'); g.cyl((x, y, r*1.35), (x+.03, y, r*1.35+.1), .05, 'bag', 8, .01, r2=.09)
def bikes(g):
    for i in range(4): g.strip([(-.4, 0), (-.4, .8), (.4, .8), (.4, 0)], .05, .05, 'steel', x=-1.2+i*.8, bev=.01)
    for i, c in enumerate(('apple', 'sky', 'lime')):
        x = -1.0+i*.8
        for y in (-.52, .52): n = 18; g.strip([(y+.33*math.cos(2*math.pi*a/n), .34+.33*math.sin(2*math.pi*a/n)) for a in range(n)], .035, .035, 'rubber', x=x, bev=0, closed=True); g.cyl((x-.04, y, .34), (x+.04, y, .34), .03, 'steel', 8, 0)
        for a, b in (((-.52, .34), (-.2, .82)), ((-.2, .82), (.38, .84)), ((.38, .9), (.52, .34)), ((-.05, .32), (.38, .84)), ((-.05, .32), (-.2, .9)), ((-.52, .34), (-.05, .32))): g.cyl((x, *a), (x, *b), .017, c, 8, 0)
        g.box((x, -.2, .93), (.13, .26, .05), 'dark', .02); g.cyl((x-.27, .36, .98), (x+.27, .36, .98), .014, 'dark', 8, 0)
def vending(g): g.box((0, 0, .95), (1.0, .8, 1.9), 'sky', .025); g.box((-.12, .405, 1.12), (.66, .02, 1.3), 'dark', .005); [g.cyl((-.36+a*.12, .43, .62+b*.24), (-.36+a*.12, .43, .76+b*.24), .038, ('apple', 'lemon', 'lime', 'cream', 'orange')[(a+b) % 5], 8, 0) for a in range(5) for b in range(5)]; g.box((.36, .41, 1.2), (.16, .02, .5), 'steel', .005); g.box((-.12, .41, .3), (.6, .02, .18), 'dark', .005)
def aboard(g):
    for q in (-1, 1): g.box((0, q*.2, .5), (.62, .03, 1.02), 'wood2', .006, rx=q*16); g.box((0, q*.219, .52), (.52, .012, .84), 'dark', .002, rx=q*16)
def awn(c):
    def f(g):
        for i in range(9): g.box((-1.6+i*.4, .55, 0), (.4, 1.25, .02), c if i % 2 == 0 else 'cream', 0, rx=-22); g.box((-1.6+i*.4, 1.13, -.32), (.4, .012, .2), c if i % 2 == 0 else 'cream', 0)
    return f
def billboard(g):
    g.box((0, 0, 3.6), (7.2, .22, 3.2), 'cream', .02); [g.box((x*3.6, 0, 3.6), (.16, .34, 3.5), 'dark', .02) for x in (-1, 1)]; [g.box((0, 0, 3.6+z*1.65), (7.4, .34, .16), 'dark', .02) for z in (-1, 1)]; g.box((0, .5, 1.85), (7.2, .7, .06), 'metal', .01)
    for x in (-2.4, 0, 2.4): g.cyl((x, 0, 0), (x, 0, 2.1), .1, 'dark', 10, 0); g.cyl((x, -1.5, 0), (x, -.1, 2.8), .05, 'dark', 8, 0)
A = dict(cafe_r=cafe('cred'), cafe_g=cafe('cgreen'), cart=cart, stand=stand, newsbox=newsbox, planter=planter, bags=bags, bikes=bikes, vending=vending, aboard=aboard, awn_r=awn('cred'), awn_g=awn('cgreen'), awn_b=awn('sky'), billboard=billboard, crate=crate, barrel=barrel, bluebarrel=lambda g: barrel(g, 'blue'), cone=cone, barrier=barrier, dumpster=dumpster, bench=bench, table=table, chair=chair, sofa=sofa, container=container, tire=tire, ball=ball, ramp=ramp, plank=plank, wall=wall, fridge=fridge, trampoline=trampoline, trash=trash, hydrant=hydrant, light=light, tlight=tlight, tl_r=tl_lens(0, 0, 'lred'), tl_y=tl_lens(0, 1, 'lyel'), tl_g=tl_lens(0, 2, 'lgrn'), busstop=busstop, mailbox=mailbox, ac=ac, tank=tank, gascan=gascan)
for k in sys.argv[1:] or A: reset(); g = G(); g.part('body'); A[k](g); g.finish(OUT+k+'.glb', ao=False if k.startswith('tl_') else .4)
