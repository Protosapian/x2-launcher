import struct, sys
from PIL import Image, ImageFont, ImageDraw
D = "/usr/share/fonts/truetype/dejavu/"
chars = [chr(c) for c in list(range(32, 127)) + list(range(160, 256))]
W = 1024
img = Image.new("L", (W, 1024), 0)
x = y = 2
row = 0
out = []
ImageDraw.Draw(img).rectangle((0, 0, 7, 7), fill=255)
x = 12
for bold, f in ((0, "DejaVuSans.ttf"), (1, "DejaVuSans-Bold.ttf")):
    for px in (9, 11, 14, 16, 18, 19, 22):
        font = ImageFont.truetype(D + f, px)
        for ch in chars:
            l, t, r, b = font.getbbox(ch, anchor="ls")
            w, h = max(0, r - l), max(0, b - t)
            if x + w + 2 > W:
                x, y, row = 2, y + row + 2, 0
            if w and h:
                g = Image.new("L", (w, h), 0)
                ImageDraw.Draw(g).text((-l, -t), ch, font=font, fill=255, anchor="ls")
                img.paste(g, (x, y))
            out.append(struct.pack("<HBBhhhhhhh", ord(ch), px, bold, x, y, w, h, l, t, round(font.getlength(ch))))
            x += w + 2
            row = max(row, h)
H = y + row + 2
print("height", H, "glyphs", len(out))
img = img.crop((0, 0, W, H))
img.save("/tmp/atlas.png")
open(sys.argv[1], "wb").write(struct.pack("<iii", W, H, len(out)) + b"".join(out) + img.tobytes())
