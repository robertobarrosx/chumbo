"""The nine renders of tool/blender/well.py (build/raw/well_room.npy, well_1.npy to well_8.npy) -> assets/img/well.webp, well_light.webp and
`well` in props.json.

    python tool/pack_well.py [tag=_v1]          PROPS_OUT=<folder> to look at a draft without touching the game

A render is colour x light. The light of each lamp is a tile of 512 pixels; the colour is one picture of 1024 that the nine lamps share, so all
that is finer than the pixel of a tile has to be in the colour: grain, cracks, the edge of a brick. The two are fitted to the nine renders
together, by least squares, instead of dividing one render by its own brightness: that way the grain is right under every lamp.
Read by shaders/well.frag. Needs numpy + Pillow only.
"""
import json, os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pack_props import OUT, RAW, blur, deliver, load, srgb

N, PX, TILE, RIM = 8, 1024, 512, .96                       # steps; side of the colour and of a tile; radius of the picture over half its side
GAIN = dict(room=2.3, flame=.37)                          # so that the strengths the game uses (the lamp at .12 over the table and .30 from close; 2.4 to 3.4 for the flame one sits at) give a well exposed picture
GREY = .5                                                  # mean brightness of the colour: half a stop of room above it for what shines
W = np.array([.2126, .7152, .0722], np.float32)

def down(a): return (a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2]) / 4
def up(a):
    """Twice the size, read the way the graphics chip reads a texture: straight lines between the centres of the pixels."""
    n = a.shape[0]; x = np.clip((np.arange(2 * n) + .5) / 2 - .5, 0, n - 1); i = np.minimum(x.astype(int), n - 2); f = (x - i).astype(np.float32).reshape(-1, *[1] * (a.ndim - 1)); a = a[i] * (1 - f) + a[i + 1] * f
    a = np.swapaxes(a, 0, 1); a = a[i] * (1 - f) + a[i + 1] * f; return np.swapaxes(a, 0, 1)
def lit(t): return up(np.sqrt(np.maximum(t, 0))) ** 2      # the tiles hold square roots

def split(R):
    """Renders (lamp, y, x, rgb) -> colour (y, x, rgb) and light (lamp, y / 2, x / 2)."""
    T = [down(r @ W) / GREY for r in R]; B = None
    for turn in range(6):
        num = den = 0
        for r, t in zip(R, T): L = lit(t); w = 1 / (L * L + (.02 * GREY + .25 * L.mean()) ** 2); num = num + (w * L)[..., None] * r; den = den + (w * L * L)
        B = num / np.maximum(den, 1e-6)[..., None]; m = down(B)
        g = np.minimum(GREY / np.maximum(blur(m @ W, .8), 1e-4), .90 / np.maximum(blur(m.max(-1), .8), 1e-4)); B = np.clip(B * up(g)[..., None], .012, 1)      # strong colours stay whole: the light gives what their brightness lacks
        q = down((B * B).sum(-1)); T = [down((B * r).sum(-1)) / q for r in R]
    return B, np.stack(T)

if __name__ == '__main__':
    tag = next((a[4:] for a in sys.argv[1:] if a.startswith('tag=')), ''); meta = json.load(open(os.path.join(RAW, 'well%s.json' % tag)))
    R = np.stack([load('well_%s%s' % (k, tag))[..., :3] * GAIN['flame' if k != 'room' else k] for k in ['room', *range(1, N + 1)]]); assert R.shape[1:3] == (PX, PX), R.shape
    B, T = split(np.maximum(R, 0)); ax = (np.arange(PX) + .5) / PX * 2 - 1; far = np.hypot(ax[:, None], ax[None]); al = np.clip((RIM - far) * PX / 2 + .5, 0, 1); inside = far < RIM - .004; small = down(inside.astype(np.float32)) > .5
    top = [float(np.percentile(T[0][small], 99.98)), float(np.percentile(np.concatenate([t[small] for t in T[1:]]), 99.96))]
    v = np.sqrt(np.clip(T / np.array([top[0]] + [top[1]] * N)[:, None, None], 0, 1)); v = np.where(down(al.astype(np.float32)) > 0, v, 0); sheet = np.vstack([np.hstack(v[r * 3:r * 3 + 3]) for r in range(3)])
    u8 = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8); fill = np.where(al[..., None] > 0, srgb(B), srgb(np.full(3, GREY * .5)))
    deliver('well.webp', lambda t: Image.fromarray(np.dstack([u8(fill), u8(al)]), 'RGBA').save(t, 'WEBP', quality=88, alpha_quality=100, method=6, exact=True))
    deliver('well_light.webp', lambda t: Image.fromarray(np.repeat(u8(sheet)[..., None], 3, -1), 'RGB').save(t, 'WEBP', quality=90, method=6))
    p = os.path.join(OUT, 'props.json'); d = json.load(open(p, encoding='utf-8')) if os.path.exists(p) else {}; d['well'] = dict(room=round(top[0], 4), flame=round(top[1], 4), wicks=meta['wicks'], scale=meta['scale'])
    def dump(t):
        with open(t, 'w', encoding='utf-8') as f: json.dump(d, f, indent=1)
    deliver('props.json', dump); err = [np.abs(B * lit(t)[..., None] - r)[inside].mean() / np.maximum(r[inside].mean(), 1e-6) for t, r in zip(T, R)]
    print('well', d['well']); print('sizes KB', {n: round(os.path.getsize(os.path.join(OUT, n)) / 1024) for n in ('well.webp', 'well_light.webp')}, 'mean error of the split', [round(float(e), 3) for e in err])
