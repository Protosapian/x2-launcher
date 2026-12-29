import colorsys, sys
from PIL import Image, ImageDraw
s = 640
i = Image.new("RGB", (s, s), (18, 18, 18))
d = ImageDraw.Draw(i)
for k, c in enumerate((12, 60, 40, 60)):
    d.rectangle([k * 8, k * 8, s - 1 - k * 8, s - 1 - k * 8], outline=(c, c, c), width=8)
for x in range(40, s - 40):
    t = (x - 40) / (s - 80)
    d.line([(x, 40), (x, 55)], fill=tuple(int(v * 255) for v in colorsys.hsv_to_rgb((0.55 + t * 0.65) % 1, 0.65, 0.85)))
g, w = (154, 197, 39), (235, 235, 235)
d.rectangle([296, 380, 344, 520], fill=w)
for y, r in ((130, 90), (210, 140), (290, 190)):
    d.polygon([(320, y), (320 - r, y + 110), (320 + r, y + 110)], fill=g)
for x, y, a, b in ((100, 110, 1, 1), (540, 110, -1, 1), (100, 550, 1, -1), (540, 550, -1, -1)):
    d.line([(x, y + 70 * b), (x, y), (x + 70 * a, y)], fill=w, width=16)
i.resize((80, 80), Image.LANCZOS).save(sys.argv[1])
