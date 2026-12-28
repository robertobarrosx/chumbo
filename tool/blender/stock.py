"""The stock of the gun from close by: stock.webp and stock_n.webp, for lib/stage/stock_view.dart.

    blender -b --factory-startup -P tool/blender/stock.py -- [draft] [fine=2]      -> build/raw/stock_*.npy
    python tool/blender/stock.py                                                   -> assets/img

The very gun of gun.webp, under the same light and exposure, 5.5 pixels to each of its own. Its painted maps hold too
little for that and are made again FINE times as dense. Their noise is made from its spectrum: what the gun's own maps
hold stays as it is, streak by streak, and only what is finer than they could hold is new.
"""
import os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
PART, S = (36, 150, 400, 400), 5.5            # GameAssets.nearPart, in pixels of gun.webp (1512 x 432, 180 to a unit)

def render_it():
    import shutil
    import numpy as np
    import gun, lib
    P0, m = gun.GP, int(lib.arg('fine', 2)); real = np.random.default_rng; F = np.float32

    def white(ny, nx, seed):
        """Spectrum of white noise on the dense grid, and that of the coarse one inside it."""
        h, w = ny // m, nx // m; assert (h * m, w * m) == (ny, nx), (ny, nx)
        lo = np.fft.rfft2(real(seed).standard_normal((h, w), F)); a, b = h // 2, w // 2
        hi = np.fft.rfft2(real(10 ** 6 + seed).standard_normal((ny, nx), F)) * m
        # The samples of the coarse grid lie in the middle of m dense ones.
        s = (m - 1) / 2; turn = np.exp(-2j * np.pi * s * np.fft.fftfreq(ny))[:, None] * np.exp(-2j * np.pi * s * np.fft.rfftfreq(nx))[None]
        hi[:a, :b] = (lo[:a, :b] * turn[:a, :b]) * m * m; hi[-a:, :b] = (lo[-a:, :b] * turn[-a:, :b]) * m * m
        return hi, lo

    def shape(ny, nx, px, feat, beta, ay, ax, cut):
        fy = (np.fft.fftfreq(ny, 1 / px)[:, None] * ay).astype(F); fx = (np.fft.rfftfreq(nx, 1 / px)[None] * ax).astype(F); f2 = fy * fy + fx * fx; g = (1 + f2 * feat * feat) ** (-beta / 2)
        g = g * np.exp(-2 * (np.pi * cut) ** 2 * f2) if cut else g; g[0, 0] = 0; return g

    def gnoise(ny, nx, px, feat, seed, beta=1.8, ay=1., ax=1., cut=0.):
        hi, lo = white(ny, nx, seed); q = (feat, beta, ay, ax, cut); coarse = np.fft.irfft2(lo * shape(ny // m, nx // m, px / m, *q), (ny // m, nx // m))
        return (np.fft.irfft2(hi * shape(ny, nx, px, *q), (ny, nx)) / max(float(coarse.std()), 1e-9)).astype(F)

    class Rng:
        """Plain white noise is asked for in one place, the pores: that has to be the same too."""
        def __init__(s, seed): s.g, s.seed = real(seed), seed
        def __getattr__(s, k): return getattr(s.g, k)
        def standard_normal(s, size=None, dtype=np.float64):
            return np.fft.irfft2(white(*size, s.seed)[0], size).astype(dtype) if isinstance(size, tuple) else s.g.standard_normal(size, dtype)

    near = os.path.join(lib.OUT, 'maps_near'); os.makedirs(near, exist_ok=True); real_maps = lib.maps
    for q in ('_c.png', '_h.png', '_r.png'): shutil.copy2(os.path.join(lib.CACHE, 'engrave' + q), near)       # out of the picture, but it casts its shadow
    lib.CACHE = gun.CACHE = near; gun.GP = P0 * m; gun.gnoise = gnoise; np.random.default_rng = Rng
    gun.maps = lambda name, v, fn: real_maps(name, v, fn) if name == 'walnut' else name
    lib.reset(); gun.build(); np.random.default_rng = real; gun.lights(); lib.ortho(8.4, 2.4, 180 * S / (2 if lib.DRAFT else 1), (0, -.2))
    x0, y0, x1, y1 = PART; lib.crop(x0 / 1512, 1 - y1 / 432, x1 / 1512, 1 - y0 / 432)
    lib.render('stock_b', spp=160); lib.render('stock_n', 'NORMAL', 48); lib.render('stock_r', 'ROUGH', 32)

def pack():
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
    import pack_cenario as p
    k = p.exposure('gun_b'); rgb, al = p.straight(p.raw('stock_b'))
    p.save(p.Image.fromarray(p.np.dstack([p.u8(p.srgb(p.dilate(rgb * k, al))), p.u8(al)]), 'RGBA'), 'stock.webp', **dict(p.WEBP, quality=86, method=6))
    p.normals('stock', 'stock', light=True); p.publish()

if __name__ == '__main__':
    render_it() if 'bpy' in sys.modules else pack()
