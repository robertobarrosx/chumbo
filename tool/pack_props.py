"""Raw Cycles buffers (build/raw/*.npy) -> final prop sprites (assets/img/*.webp) + assets/img/props.json.

    python tool/pack_props.py              everything that has raw data
    python tool/pack_props.py item_coin candle_a ...   only these

Everything is linear x K -> sRGB with one shared exposure, so the props sit in one world. K overrides live in KS and are
written to props.json. Every file is finished in a temp folder OUTSIDE assets/ (build/props_tmp, or $PROPS_TMP) and then moved into
place in one step: a running app lists assets/img, so only final names and complete files may ever appear there.
Needs numpy + Pillow only.
"""
import glob, json, os, sys, time
import numpy as np
from PIL import Image
from pack_cenario import spare

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
RAW, OUT = os.environ.get('PROPS_RAW') or os.path.join(ROOT, 'build', 'raw'), os.environ.get('PROPS_OUT') or os.path.join(ROOT, 'assets', 'img')     # PROPS_OUT: look at drafts without touching the game
META = os.path.join(RAW, 'props_meta')
TMP = os.path.abspath(os.environ.get('PROPS_TMP') or os.path.join(ROOT, 'build', 'props_tmp'))
assert not (TMP + os.sep).startswith(os.path.join(ROOT, 'assets') + os.sep), 'PROPS_TMP must be outside assets/'

K = 1.0                 # shared exposure (linear multiplier)
KS = {}                 # name -> own exposure, only when a prop cannot live with K
GRADE = dict.fromkeys(('candle_a', 'candle_b', 'candle_c'), (1.26, 1.09, .92))      # linear RGB gain: keeps cold wax cream, not green, under the teal fill light
GRADE['vest_shot_glow'] = (1., .47, .14)      # the colour of the candles, so that plain white light on the layer gives fire and not brass
SHOULDER = .80          # linear up to here, then a soft roll-off so metal highlights do not clip into flat patches
EDGE = dict(rope_strand=(0, 0, 3, 3), rope_end_a=(0, 6, 4, 4), rope_end_b=(0, 6, 4, 4), blind_cloth=(0, 0, 0, 3),
            vest_up=(12, 12, 6, 15), vest_shot=(12, 12, 6, 15), vest_limp=(16, 12, 6, 15))      # shadow fade in pixels (left, right, top, bottom) where a piece or its shadow goes on past the frame; everything else: 6
JOINS = dict(rope_end_a='rope_strand', rope_end_b='rope_strand')      # the shadow starts on the left exactly as the tile's does
GRAIN = dict(blind_cloth=(.055, .55))      # woven grain: share of the local brightness, plus 8-bit levels. Without it the slow near-black gradients turn into visible steps on an OLED screen
BLOOM = dict(vest_shot_glow=((.16, 5), (.07, 16)))      # share and radius in pixels of the haze round something red-hot, as the flames of the game have it
TILES = ('rope_strand',)          # repeats along x: blurs wrap round
GLASS = ('item_magnifier', 'item_aspirin', 'item_syringe', 'item_pill')   # see-through parts: solved against dark velvet
BACKDROP = np.array([.012, .036, .036], np.float32)
TEX = os.path.join(ROOT, 'build', 'props_tex')
FLAT = ('decal_crack_1', 'decal_crack_2', 'decal_blood_1', 'decal_blood_2', 'decal_blood_3')     # drawn by props_art.py, no 3D
SHEETS = dict(shell_live_tumble=16, shell_blank_tumble=16, shell_live_spent_tumble=16, shell_blank_spent_tumble=16, coin_spin=16, coin_spin_back=16, cuffs_snap=6)

GRIDS = dict(env_open=(8, 4, 2))      # lit sheets: frames, columns, rows. They get _n (half size) and _sh sheets too
SPARE = ('env',)                  # normals in fewer numbers: half the bytes, and at the size it is shown no point of it changes by more than 11 in 255
MASKS = ('seal_cracks',)          # plain numbers, not a picture: opaque, lossless, one meaning per channel
SOFT = ('letter_paper', 'letter_fold', 'vest_up', 'vest_shot', 'vest_limp', 'cord_pull', 'cord_ring', 'pencil_stub')      # half the normals are enough: wide, almost flat paper, a flat pencil, and vests, pulls and ring drawn at half their pixels or less

def srgb(x):
    x = np.clip(x, 0, 1); return np.where(x <= .0031308, x * 12.92, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - .055)

def shoulder(x, a=SHOULDER):
    return np.where(x <= a, x, a + (1 - a) * np.tanh((x - a) / (1 - a)))

def load(n): return np.load(os.path.join(RAW, n + '.npy')).astype(np.float32)
def has(n): return os.path.exists(os.path.join(RAW, n + '.npy'))

def blur(a, r, wrap=False):
    """Separable Gaussian, edges clamped (wrap: the x axis repeats). a: H x W or H x W x C."""
    if r <= 0: return a
    n = max(1, int(r * 3)); k = np.exp(-.5 * (np.arange(-n, n + 1) / r) ** 2); k /= k.sum()
    for ax in (0, 1):
        p = [(0, 0)] * a.ndim; p[ax] = (n, n); b = np.pad(a, p, 'wrap' if wrap and ax else 'edge'); s = np.zeros_like(a)
        for i, w in enumerate(k): s += w * np.take(b, range(i, i + a.shape[ax]), ax)
        a = s
    return a

def dilate(rgb, al, steps=9):
    """Push-pull: fills everything outside the silhouette with the nearest smoothed colours."""
    w = (al > .5).astype(np.float32)[..., None]; pyr = [(rgb * w, w)]
    while min(pyr[-1][0].shape[:2]) > 2 and len(pyr) < steps + 1:
        c, m = pyr[-1]; h, v = (c.shape[0] + 1) // 2, (c.shape[1] + 1) // 2
        c2 = np.zeros((h, v, c.shape[2]), np.float32); m2 = np.zeros((h, v, 1), np.float32)
        for dy in (0, 1):
            for dx in (0, 1):
                a, b = c[dy::2, dx::2], m[dy::2, dx::2]; c2[:a.shape[0], :a.shape[1]] += a; m2[:b.shape[0], :b.shape[1]] += b
        k = np.maximum(m2, 1e-6); f = np.minimum(m2, 1.); pyr.append((c2 / k * f, f))
    c, m = pyr[-1]; full = c / np.maximum(m, 1e-6)
    for c, m in reversed(pyr[:-1]):
        up = np.asarray([[full]]).reshape(full.shape).repeat(2, 0).repeat(2, 1)[:c.shape[0], :c.shape[1]]; full = c + up * (1 - m)
    return full

def deliver(fname, write):
    """write(path) makes the complete file in TMP; one atomic move then puts it in assets/img."""
    os.makedirs(TMP, exist_ok=True); t, p = os.path.join(TMP, '%d_%s' % (os.getpid(), fname)), os.path.join(OUT, fname); write(t)
    for i in range(40):
        try: os.replace(t, p); return p
        except PermissionError:         # Windows: somebody is reading the old file at this very moment
            if i == 39: raise
            time.sleep(.25)

def put(name, im, **kw):
    p = deliver(name + '.webp', lambda t: im.save(t, 'WEBP', method=6, **kw))
    print('%-28s %4d x %-4d %6.1f KB' % (name, *im.size, os.path.getsize(p) / 1024))

def u8(a): return (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)

def beauty(a, k, glass=False):
    """Premultiplied linear RGBA -> straight sRGB RGB + alpha."""
    al = np.clip(a[..., 3:], 0, 1); c = np.maximum(a[..., :3], 0) * k
    if not glass:
        rgb = srgb(shoulder(c / np.maximum(al, 1e-4))); al = al[..., 0]; al = np.where(al < 1 / 300, 0, al)
        solid = dilate(rgb, al); f = np.clip(al / .25, 0, 1)[..., None]; return solid + (rgb - solid) * f, al
    # Glass: the app blends in sRGB, so solve colour + alpha that reproduce the linear result over dark velvet.
    S = srgb(shoulder(c + BACKDROP * (1 - al))); D = srgb(BACKDROP)
    need = np.where(S > D, (S - D) / (1 - D), (D - S) / np.maximum(D, 1e-4)).max(-1, keepdims=True)
    a2 = np.clip(np.maximum(al, need), 0, 1); a2 = np.where(a2 < 1 / 160, 0, a2)
    rgb = np.clip((S - D * (1 - a2)) / np.maximum(a2, 1e-4), 0, 1); solid = dilate(rgb, a2[..., 0])
    f = np.clip(a2 / .06, 0, 1); return solid + (rgb - solid) * f, a2[..., 0]

def grain(h, w, seed=1.):
    """Threads running both ways, mean 0, spread 1. Nothing finer than two pixels: the game scales the picture and pixel noise would beat with the screen grid."""
    x = np.arange(h * w, dtype=np.float64); r = lambda k: (np.sin(x * 12.9898 + 78.233 * (seed + k)) * 43758.5453 % 1).reshape(h, w).astype(np.float32) - .5      # numpy.random does not load everywhere
    def run(a, ax, n): c = np.cumsum(np.concatenate([a, a.take(range(n), ax)], ax), ax); return (c.take(range(n, n + a.shape[ax]), ax) - c.take(range(a.shape[ax]), ax)) / n
    g = blur(run(r(0), 0, 11) + run(r(1), 1, 11), .75); return (g - g.mean()) / g.std()

def rgba(rgb, al): return Image.fromarray(np.dstack([u8(rgb), u8(al)]), 'RGBA')

def pack(name):
    k = KS.get(name, K)
    if name in SHEETS:
        fr = [load('%s_%02d_b' % (name, i)) for i in range(SHEETS[name])]; h, w = fr[0].shape[:2]
        nc = 8 if len(fr) > 8 else 1; sh = np.zeros((h * (len(fr) // nc), w * nc, 4), np.float32)
        for i, f in enumerate(fr):
            rgb, al = beauty(f, k); y, x = i // nc * h, i % nc * w; sh[y:y + h, x:x + w] = np.dstack([rgb, al])
        put(name, rgba(sh[..., :3], sh[..., 3]), quality=90, alpha_quality=95, exact=True); return
    if name in GRIDS:
        N, nc, nr = GRIDS[name]; tile = lambda f: np.vstack([np.hstack([f(r * nc + c) for c in range(nc)]) for r in range(nr)]); q = ['%s_%02d' % (name, i) for i in range(N)]
        put(name, rgba(*[tile(lambda i: beauty(load(q[i] + '_b'), k)[j]) for j in (0, 1)]), quality=90, alpha_quality=100, exact=True)
        if has(q[0] + '_n'): put(name + '_n', Image.fromarray(u8(tile(lambda i: half(relief(q[i])))), 'RGB'), lossless=True, quality=100)
        if has(q[0] + '_s'): s = tile(lambda i: shadow(q[i])); put(name + '_sh', rgba(np.zeros((*s.shape, 3)), s), quality=80, alpha_quality=100)
        return
    if name in MASKS: put(name, Image.fromarray(u8(np.load(os.path.join(RAW, name + '.npy'))), 'RGB'), lossless=True, quality=100); return
    if name in FLAT:
        im = Image.open(os.path.join(TEX, name + '.png')); json.dump(dict(size=list(im.size), blend='normal'), open(os.path.join(META, name + '.json'), 'w'))
        put(name, im, quality=90, alpha_quality=100, exact=True); return
    if has(name + '_b'):
        a = load(name + '_b'); a[..., :3] *= GRADE.get(name, (1, 1, 1))
        if name.endswith('_glow'):          # additive: colour carries its own coverage
            c = np.maximum(a[..., :3], 0) * k; S = srgb(shoulder(sum((q * blur(c, r) for q, r in BLOOM.get(name, ())), c))); al = S.max(-1); al = np.where(al < 1.5 / 255, 0, al)
            put(name, rgba(dilate(S / np.maximum(al, 1e-3)[..., None], al * 40), al), quality=90, alpha_quality=100, exact=True)
        else:
            rgb, al = beauty(a, k, name in GLASS)
            if name.startswith('decal_hole'):       # soot and torn fibres must die out before the frame ends
                q = lambda n: np.clip((np.minimum(np.arange(n), np.arange(n)[::-1]) - 1) / 22, 0, 1); f = q(al.shape[0])[:, None] * q(al.shape[1])[None]; al = al * f * f * (3 - 2 * f)
            if name in GRAIN:       # the same whole step in the three channels; lossless, because lossy WebP leaves green and pink blotches this close to black
                a, b = GRAIN[name]; put(name, rgba((u8(rgb) + np.round(grain(*al.shape) * (a * rgb.mean(-1) * 255 + b))[..., None]) / 255, al), lossless=True, quality=100)
            else: put(name, rgba(rgb, al), quality=92, alpha_quality=100, exact=True)
    if has(name + '_n') and has(name + '_r'): n = relief(name); n = u8(half(n) if name in SOFT else n); put(name + '_n', Image.fromarray(spare(n) if name in SPARE else n, 'RGB'), lossless=True, quality=100)
    if has(name + '_s'):
        s = shadow(name)
        if name in JOINS:
            t = shadow(JOINS[name])[:, 0]; q = (s.shape[0] - len(t)) // 2; w = np.clip(np.arange(s.shape[1]) / 11, 0, 1); w = w * w * (3 - 2 * w); s = np.pad(t, (q, s.shape[0] - len(t) - q))[:, None] * (1 - w) + s * w
        put(name + '_sh', rgba(np.zeros((*s.shape, 3)), s), quality=80, alpha_quality=100)

def relief(name):
    """Normal x, normal y, roughness, spread past the silhouette."""
    n, r = load(name + '_n'), load(name + '_r'); al = np.clip(n[..., 3], 0, 1); m = np.maximum(al, 1e-4)[..., None]
    v = n[..., :3] / m * 2 - 1; v /= np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-4)
    return dilate(np.dstack([v[..., 0] * .5 + .5, v[..., 1] * .5 + .5, np.clip(r[..., 0] / np.maximum(r[..., 3], 1e-4), 0, 1)]), al)

def half(a): return (a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2]) / 4

def shadow(name):
    """Alpha of the contact shadow: how much darker the table gets, faded to nothing at the frame border."""
    s = 1 - load(name + '_s')[..., :3].mean(-1) / np.maximum(load(name + '_s0')[..., :3].mean(-1), 1e-4)
    s = blur(np.clip(s, 0, 1), 1.1, name in TILES); s = np.where(s < .012, 0, s); e = np.ones_like(s)
    for v, f in zip((e.T, e.T[::-1], e, e[::-1]), EDGE.get(name, (6, 6, 6, 6))):
        for i in range(f): v[i] *= i / f
    return s * e

def names():
    r = set()
    for p in glob.glob(os.path.join(RAW, '*_b.npy')):
        n = os.path.basename(p)[:-6]
        if n[-3:-2] == '_' and n[-2:].isdigit(): n = n[:-3]
        if n.split('_')[0] in ('item', 'shell', 'coin', 'card', 'candle', 'decal', 'cuffs', 'stick', 'rope', 'blind', 'env', 'seal', 'letter', 'vest', 'pill', 'watch', 'cup', 'cord', 'pencil'): r.add(n)
    r |= {n for n in MASKS if has(n)}
    return sorted(r) + [n for n in FLAT if os.path.exists(os.path.join(TEX, n + '.png'))]

def manifest():
    d = dict(version=1, k=K, shoulder=SHOULDER, kOverrides=KS, note='px = top-left origin. pxPerUnit relates the sprite to table units (100 logical px each).', sprites={}, sheets={}, candles={}, coins={}, cuffs={}, decals={})
    for p in sorted(glob.glob(os.path.join(META, '*.json'))):
        n = os.path.basename(p)[:-5]; m = json.load(open(p)); m['k'] = KS.get(n, K)
        if n in GRADE: m['grade'] = GRADE[n]        # the only departures from the shared exposure: linear RGB gain
        g = 'sheets' if 'frames' in m else 'candles' if n.startswith('candle') else 'cuffs' if n.startswith('cuffs') else 'decals' if n.startswith('decal') else 'sprites'
        d[g][n] = m
    d = {k: v for k, v in d.items() if v != {} or k == 'kOverrides'}; old = os.path.join(OUT, 'props.json')
    if os.path.exists(old): d.update({k: v for k, v in json.load(open(old, encoding='utf-8')).items() if k == 'well'})        # written by pack_well.py
    def dump(t):
        with open(t, 'w', encoding='utf-8') as f: json.dump(d, f, indent=1)
    deliver('props.json', dump); print('props.json', {k: len(v) for k, v in d.items() if isinstance(v, dict)})

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for n in (sys.argv[1:] or names()):
        try: pack(n)
        except FileNotFoundError as e: print('SKIP', n, e)
    manifest()
