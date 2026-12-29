import re, numpy as np
from shapely.geometry import Polygon
import os
R = os.path.expanduser('~/city/raw/refs/')
LEN = dict(glock_19=18.7, hk_mp5a3=55, colt_m4a1=83.8, ak_47=88, benelli_m4=88.5, sako_trg_42=120, desert_eagle_mark_xix=27.3, barrett_m82a1=144.8)
def ref(n):
    t = re.search(r'<path[^>]*?\bd="([^"]+)"', open(R+n+'.svg').read())[1]; S = []
    for sub in re.split('(?=M)', t):
        v = [float(x) for x in re.findall(r'-?\d*\.?\d+', sub)]
        if len(v) > 5: S.append(np.array(v).reshape(-1, 2))
    A = np.concatenate(S); a, b = A.min(0), A.max(0); k = LEN[n]/(b[0]-a[0]); flip = n not in ('desert_eagle_mark_xix',)
    g = None
    for s in S:
        p = np.stack([(b[0]-s[:, 0] if flip else s[:, 0]-a[0])*k, (b[1]-s[:, 1])*k], 1); q = Polygon(p).buffer(0); g = q if g is None else g.symmetric_difference(q)
    return g
if __name__ == '__main__':
    import sys
    from PIL import Image, ImageDraw
    W = 1900; out = []
    for n in sys.argv[2:]:
        g = ref(n); L = LEN[n]; k = (W-20)/L; h = g.bounds[3]; H = int(h*k)+30; im = Image.new('RGB', (W, H), 'white'); d = ImageDraw.Draw(im); X = lambda p: [(10+x*k, H-15-z*k) for x, z in p]
        for q in getattr(g, 'geoms', [g]):
            d.polygon(X(q.exterior.coords), fill=(150, 170, 200))
            for i in q.interiors: d.polygon(X(i.coords), fill='white')
        st = 1 if L < 30 else 2 if L < 60 else 5
        for i in range(0, int(L)+1, st): d.line(X([(i, 0), (i, h)]), fill=(90, 90, 90) if i % (5*st) == 0 else (205, 205, 205)); d.text((X([(i, 0)])[0][0]+1, H-12), str(i), fill='red')
        for i in range(0, int(h)+1, st if L < 60 else 2): d.line(X([(0, i), (L, i)]), fill=(90, 90, 90) if i % 10 == 0 else (205, 205, 205)); d.text((0, X([(0, i)])[0][1]-10), str(i), fill='red')
        out.append(im)
    o = Image.new('RGB', (W, sum(i.height for i in out)), 'white'); y = 0
    for i in out: o.paste(i, (0, y)); y += i.height
    o.save(sys.argv[1])
