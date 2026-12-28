"""The brass tacks on the stock of the gun, one for each nickname won at this table: tack.webp, its normal map, and where each goes.

    python tool/blender/tacks.py [preview.jpg]      no Blender needed: a dome, numpy and Pillow

Frontiersmen drove brass furniture tacks into the wood of their rifles, in suns, stars and rows along the edges. The places are in
the order in which they fill up: first the sun round the medallion, then a star, a diamond, and the borders. They are printed as the
list that lib/stage/tacks.dart holds, in pixels of gun.webp (1512 x 432).
"""
import math, os, sys
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'img')
N, HEAD = 128, .78                 # pixels of the picture, and radius of the head in it (the rest is its shadow)
SIZE = 13.0                       # of the head on the gun, in pixels of gun.webp
MEDAL = (212, 257)

def places():
    p, at = [], lambda c, r, a: (c[0] + r * math.cos(a), c[1] + r * math.sin(a))
    p += [at(MEDAL, 45, -math.pi / 2 + i / 16 * math.tau) for i in range(16)]                    # the sun
    star = (126, 245); p += [star]
    for i in range(5): p += [at(star, 28.5, -math.pi / 2 + i / 5 * math.tau), at(star, 14.4, -math.pi / 2 + (i + .5) / 5 * math.tau)]
    gem = (290, 238); p += [gem] + [(gem[0] + 20.5 * x, gem[1] + 20.5 * y) for x, y in ((0, -1), (.5, -.5), (1, 0), (.5, .5), (0, 1), (-.5, .5), (-1, 0), (-.5, -.5))]
    p += [(86 + 239 * i / 16, 197 - 2.4 * math.sin(i / 16 * math.pi)) for i in range(17)]        # along the comb
    p += [(86, 197 + (358 - 197) * i / 10) for i in range(1, 10)]                                # along the butt
    p += [(86 + 239 * i / 15, 358 - 77 * i / 15 + 2 * math.sin(i / 15 * math.pi)) for i in range(16)]      # along the toe
    p += [(325, 197 + (281 - 197) * i / 5) for i in range(1, 5)]                                 # and up again, before the checkering
    p += [(309 - 15.7 * i, 269.5 + 5.5 * i) for i in range(4)]                                   # four steps down to the cellar
    p += [MEDAL]                                                                                 # and the last of all in the middle of the sun
    return p

def tack():
    y, x = np.mgrid[0:N * 4, 0:N * 4]; u, v = ((x + .5) / N / 4 * 2 - 1), ((y + .5) / N / 4 * 2 - 1); r = np.hypot(u, v)
    q = np.clip(r / HEAD, 0, 1); h = np.sqrt(1 - .92 * q ** 2.3)                                 # flatter on top, as if a hammer had been there
    gy, gx = np.gradient(h * HEAD * N * 2); nx, ny = -gx, -gy; nz = np.ones_like(nx); l = np.sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / l, ny / l, nz / l
    k = np.arange(196.); g = (np.sin(k * 12.9898 + 4.1) * 43758.5453 % 1).reshape(14, 14).astype(np.float32); g = np.asarray(Image.fromarray(g).resize((N * 4, N * 4), Image.BICUBIC))      # numpy.random does not load everywhere
    key = np.array((-.10, -.62, .78)); key /= np.linalg.norm(key); d = np.clip(nx * key[0] + ny * key[1] + nz * key[2], 0, 1); hv = key + (0, 0, 1); hv /= np.linalg.norm(hv); s = np.clip(nx * hv[0] + ny * hv[1] + nz * hv[2], 0, 1)
    c = np.array((.58, .33, .075)) * (.16 + .95 * d ** 1.5 + .12 * (g - .5))[..., None] + np.array((1., .84, .50)) * (.62 * s ** 60 + .05 * s ** 10)[..., None]
    c *= (1 - .55 * np.clip((q - .84) / .16, 0, 1) ** 2)[..., None]                              # dirt where it meets the wood
    head = np.clip((HEAD - r) * N * 2 + .5, 0, 1); shade = np.clip(1 - np.hypot(u, v - .13) / (HEAD * 1.27), 0, 1) ** .62 * .80
    a = np.maximum(head, shade * (1 - head)); rgb = np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 1e-6, None) ** (1 / 2.4) - .055) * head[..., None]
    small = lambda z: np.asarray(z).reshape(N, 4, N, 4, -1).mean((1, 3))
    rgb, a = small(rgb * a[..., None]), small(a); rgb = rgb / np.maximum(a, 1e-4)
    n = small(np.dstack([nx * head, -ny * head])) * .5 + .5; rough = np.full((N, N, 1), .30)
    return np.dstack([rgb, a]), np.dstack([n, rough])

if __name__ == '__main__':
    p = places(); c, n = tack(); im = Image.fromarray((np.clip(c, 0, 1) * 255 + .5).astype(np.uint8), 'RGBA')
    im.save(os.path.join(OUT, 'tack.webp'), 'WEBP', method=6, quality=92, alpha_quality=100, exact=True)
    Image.fromarray((np.clip(n, 0, 1) * 255 + .5).astype(np.uint8), 'RGB').save(os.path.join(OUT, 'tack_n.webp'), 'WEBP', method=6, lossless=True)
    print(len(p), 'places'); print(', '.join('(%.1f, %.1f)' % q for q in p))
    near = min((math.dist(a, b), a, b) for i, a in enumerate(p) for b in p[:i]); print('closest', near)
    if len(sys.argv) > 1:
        gun = Image.open(os.path.join(OUT, 'gun.webp')).convert('RGBA'); w = round(SIZE / HEAD); t = im.resize((w, w), Image.LANCZOS); rows = []
        for k in (5, 16, 36, len(p)):
            g = gun.copy()
            for x, y in p[:k]: g.alpha_composite(t, (round(x - w / 2), round(y - w / 2)))
            b = Image.new('RGBA', g.size, (40, 30, 26, 255)); b.alpha_composite(g); rows.append(b.convert('RGB').crop((30, 160, 560, 400)))
        o = Image.new('RGB', (1064, 484))
        for i, r in enumerate(rows): o.paste(r, (i % 2 * 534, i // 2 * 244))
        o.resize((1596, 726), Image.LANCZOS).save(sys.argv[1], quality=92)
