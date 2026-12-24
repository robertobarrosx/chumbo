"""Contact sheet: sheet.py <frames dir> <out.png> <cols> [from] [to] [step]"""
import glob, sys
from PIL import Image, ImageDraw
d, out, cols = sys.argv[1], sys.argv[2], int(sys.argv[3])
fs = sorted(glob.glob(d + '/f*.jpg')); a, b, st = (int(v) for v in (sys.argv[4:7] + ['0', '100000', '1'][len(sys.argv) - 4:]))
fs = list(enumerate(fs))[a:b:st]; ims = [(i, Image.open(f)) for i, f in fs]
w, h = ims[0][1].size; k = min(1, 1900 / cols / w); w, h = int(w * k), int(h * k); rows = -(-len(ims) // cols)
o = Image.new('RGB', (w * cols, h * rows)); dr = ImageDraw.Draw(o)
for n, (i, im) in enumerate(ims):
    x, y = n % cols * w, n // cols * h; o.paste(im.resize((w, h), Image.LANCZOS), (x, y)); dr.text((x + 6, y + 4), str(i), fill=(255, 255, 0))
o.save(out); print(len(ims), 'frames', o.size)
