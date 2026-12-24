"""Tone-map raw .npy renders into a contact PNG: preview.py out.png name..."""
import sys, numpy as np
from PIL import Image
ims = []
for n in sys.argv[2:]:
    a = np.load('build/raw/%s.npy' % n).astype(np.float32); al = np.clip(a[..., 3:], 0, 1); c = np.clip(a[..., :3], 0, None)
    if n.endswith('_b') or n.startswith('L_'): c = c / (c + .55) * 1.35
    c = np.clip(c, 0, 1) ** (1 / 2.2) if not n.endswith(('_n', '_r')) else np.clip(c, 0, 1)
    ims.append(Image.fromarray(((c * al + .09 * (1 - al)) * 255).clip(0, 255).astype('uint8')))
W = max(i.width for i in ims); H = sum(i.height for i in ims); o = Image.new('RGB', (W, H)); y = 0
for i in ims: o.paste(i, (0, y)); y += i.height
o.save(sys.argv[1])
