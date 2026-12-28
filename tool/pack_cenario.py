"""Turns the raw .npy renders of tool/blender/{table,gun,hero,logo}.py into the final files of assets/img.

    python tool/pack_cenario.py [table] [gun] [aim] [menu] [logo]      (no argument = everything available)

Needs only numpy + Pillow. Everything is first written to build/stage (never inside assets/) and the complete set
is swapped in at the very end with os.replace, so a build running next to it sees either the old set or the new one.
Raw images made by different versions of a script are never packed together (build/raw/versions.json).
The launcher icon goes to tool/icon, outside the app bundle; tool/make_icons.py derives every size from it.
Encodings are the ones fixed in docs/CONTRATO.md.
"""
import json, os, shutil, sys, time
for _v in ('OPENBLAS_NUM_THREADS', 'OMP_NUM_THREADS'): os.environ.setdefault(_v, '4')      # shared machine
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
RAW, IMG = os.path.join(ROOT, 'build', 'raw'), os.path.join(ROOT, 'assets', 'img')
STAGE, ICON = os.path.join(ROOT, 'build', 'stage'), os.path.join(ROOT, 'tool', 'icon')
for _d in (IMG, STAGE, ICON): os.makedirs(_d, exist_ok=True)
LUM = np.array([.2126, .7152, .0722], np.float32)


# ---------------------------------------------------------------- helpers
def raw(name):
    return np.load(os.path.join(RAW, name + '.npy')).astype(np.float32)

def have(*names):
    miss = [n for n in names if not os.path.exists(os.path.join(RAW, n + '.npy'))]
    if miss: print('  skipped, missing raw:', ', '.join(miss))
    return not miss

def same_version(*names):
    """True when every raw image came out of the same version of its script."""
    path = os.path.join(RAW, 'versions.json'); known = json.load(open(path)) if os.path.exists(path) else {}
    got = {n: known.get(n) for n in names}
    if len(set(got.values())) > 1: print('  skipped, raw images of different versions:', got); return False
    if None in got.values(): print('  note: these raw images carry no version stamp')
    return True

def srgb(x):
    x = np.clip(x, 0, 1)
    return np.where(x <= .0031308, x * 12.92, 1.055 * np.power(np.maximum(x, 1e-9), 1 / 2.4) - .055)

def linear(x):
    return np.where(x <= .04045, x / 12.92, ((x + .055) / 1.055) ** 2.4)

def u8(x, dither=0.):
    """0..1 -> uint8; dither adds interleaved gradient noise (in LSBs) so dark gradients do not band.
    No numpy.random on purpose: importing it needs OpenSSL, which is unreadable in this PC's system Python."""
    x = np.clip(x, 0, 1) * 255
    if dither:
        yy, xx = np.mgrid[:x.shape[0], :x.shape[1]].astype(np.float32)
        g = np.modf(52.9829189 * np.modf(.06711056 * xx + .00583715 * yy)[0])[0] - .5
        x = x + (g if x.ndim == 2 else g[..., None]) * dither
    return np.clip(np.round(x), 0, 255).astype(np.uint8)

def straight(a):
    """Premultiplied RGBA -> straight colour + alpha."""
    al = np.clip(a[..., 3:], 0, 1)
    return np.clip(a[..., :3], 0, None) / np.maximum(al, 1e-4) * (al > 1e-4), al

def blur(x, sigma):
    """Gaussian on axes 0 and 1 through the FFT; everything outside the image counts as empty."""
    if sigma <= 0: return x
    m = int(min(sigma * 3, max(x.shape[:2])) + 1); H, W = x.shape[0] + m, x.shape[1] + m
    g = np.exp(-2 * (np.pi * sigma) ** 2 * (np.fft.fftfreq(H)[:, None] ** 2 + np.fft.rfftfreq(W)[None] ** 2)).astype(np.float32)
    y = x if x.ndim == 3 else x[..., None]; out = np.empty_like(y)
    for i in range(y.shape[2]):
        out[..., i] = np.fft.irfft2(np.fft.rfft2(y[..., i], (H, W)) * g, (H, W))[:x.shape[0], :x.shape[1]]
    return out if x.ndim == 3 else out[..., 0]

def dilate(rgb, al, steps=5, fill=None):
    """Bleeds colour outwards under transparent pixels so bilinear sampling never picks up black fringes."""
    c = rgb * al; out = np.where(al > .02, rgb, 0); done = al > .02
    for i in range(steps):
        s = 1.2 * 2. ** i; bw = blur(al, s); bc = blur(c, s); ok = (~done) & (bw > 2e-3)
        out = np.where(ok, bc / np.maximum(bw, 1e-6), out); done = done | ok
        if done.all(): break
    rest = np.array(fill, np.float32) if fill is not None else (np.median(rgb[al[..., 0] > .5], axis=0) if (al > .5).any() else 0)
    return np.where(done, out, rest)

PENDING = []
def staged(name):
    PENDING.append(name); return os.path.join(STAGE, name)

def save(im, name, **kw):
    path = staged(name); fmt = {'webp': 'WEBP', 'jpg': 'JPEG', 'png': 'PNG'}[name.rsplit('.', 1)[1]]
    im.save(path, fmt, **kw)
    print('  %-26s %5d x %-5d %-5s %7.1f kB' % (name, *im.size, im.mode, os.path.getsize(path) / 1024), flush=True)

def save_json(obj, name):
    with open(staged(name), 'w', encoding='utf-8') as f: json.dump(obj, f, indent=1, ensure_ascii=False)
    print('  %-26s %s' % (name, json.dumps(obj, ensure_ascii=False)[:150]), flush=True)

def swap(src, dst, tries=40):
    """os.replace that waits while somebody else is reading the target."""
    for k in range(tries):
        try: return os.replace(src, dst)
        except PermissionError:
            if k == tries - 1: raise
            time.sleep(.25)

def publish():
    """Swaps in everything that was staged. If one file cannot be replaced, the old set comes back whole."""
    if not PENDING: return print('nothing to publish')
    names = list(dict.fromkeys(PENDING)); PENDING.clear(); done = []
    dst = {n: os.path.join(ICON if n.startswith('icon') else IMG, n) for n in names}
    keep = {n: os.path.join(STAGE, 'old_' + n) for n in names if os.path.exists(dst[n])}
    for n, k in keep.items(): shutil.copy2(dst[n], k)
    try:
        for n in names: swap(os.path.join(STAGE, n), dst[n]); done.append(n)
    except OSError as e:
        for n in done:
            if n in keep: swap(keep.pop(n), dst[n])
        print('NOT PUBLISHED, old set kept:', e); raise SystemExit(1)
    for k in keep.values(): os.remove(k)
    print('published %d files: %s' % (len(names), ', '.join(names)))

WEBP = dict(quality=92, method=4, alpha_quality=100, exact=True)


# ---------------------------------------------------------------- sprites
def exposure(*names, target=.86, pct=99.4):
    """One shared k for a family of sprites: the pct-percentile of the brightest channel lands on `target`."""
    v = []
    for n in names:
        rgb, al = straight(raw(n)); v.append(rgb.max(-1)[al[..., 0] > .9])
    return target / float(np.percentile(np.concatenate(v), pct))

def sprite(src, name, k):
    rgb, al = straight(raw(src + '_b')); c = srgb(dilate(rgb * k, al))
    save(Image.fromarray(np.dstack([u8(c), u8(al)]), 'RGBA'), name + '.webp', **WEBP)

def spare(m):
    """The same normals and roughness in fewer different numbers, which is what a lossless file weighs: rounded to 2 or 4 where the thing is rough, whole where it shines."""
    h, w = m.shape[:2]; r = Image.fromarray(m[..., 2]); r = np.asarray(r.resize((w // 8, h // 8), Image.BOX).resize((w, h), Image.BILINEAR), np.float32) / 255; s = np.where(r < .30, 1, np.where(r < .45, 2, 4))[..., None]; o = m.astype(np.float32)
    return np.clip(np.dstack([np.round((o[..., :2] - 128) / s) * s + 128, np.where(r < .30, o[..., 2], np.round(o[..., 2] / 16) * 16)]), 0, 255).astype(np.uint8)

def normals(src, name, light=False):
    n, al = straight(raw(src + '_n')); r, _ = straight(raw(src + '_r'))
    v = n * 2 - 1; v[..., 2] = np.maximum(v[..., 2], .02); v /= np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-4)
    m = np.dstack([v[..., 0] * .5 + .5, v[..., 1] * .5 + .5, r[..., 0]]); m = dilate(m, al, 5, (.5, .5, .5))
    m = u8(m); m = spare(m) if light else m; save(Image.fromarray(np.dstack([m, np.full(al.shape, 255, np.uint8)]), 'RGBA'), name + '_n.webp', lossless=True, quality=100, method=6 if light else 4, exact=True)

def shadow(src, name, px):
    """Contact shadow. Uses the rendered occlusion pass when it exists, else a multi-scale blur of the silhouette."""
    if os.path.exists(os.path.join(RAW, src + '_sh.npy')):
        s = raw(src + '_sh')[..., 0]
    else:
        al = raw(src + '_b')[..., 3]; h, w = al.shape; q = al[:h // 4 * 4, :w // 4 * 4].reshape(h // 4, 4, w // 4, 4).mean((1, 3)); u = px / 4
        s = 1 - (1 - .55 * blur(q, .035 * u)) * (1 - .45 * blur(q, .10 * u))
    h, w = s.shape; m = .10 * px / 4   # fade to exactly zero before the frame border
    ey = np.clip(np.minimum(np.arange(h), np.arange(h)[::-1]) / m, 0, 1); ex = np.clip(np.minimum(np.arange(w), np.arange(w)[::-1]) / m, 0, 1)
    s = s * (ey * ey * (3 - 2 * ey))[:, None] * (ex * ex * (3 - 2 * ex))[None]
    a = u8(s, .8); a[s < .002] = 0
    save(Image.fromarray(np.dstack([np.zeros((h, w, 3), np.uint8), a]), 'RGBA'), name + '_sh.webp', lossless=True, quality=100, method=4)

def pack_gun():
    fam = ['gun', 'gun_sawed', 'pump']
    if not have(*[f + s for f in fam for s in ('_b', '_n', '_r')]): return
    if not all([same_version(*[f + s for s in ('_b', '_n', '_r', '_sh')]) for f in fam]): return
    k = exposure('gun_b')
    for f in fam:
        sprite(f, f, k); normals(f, f); shadow(f, f, 180)
    print('  exposure k = %.3f' % k)


# ---------------------------------------------------------------- table
# The soft glow that carries candle light further also raised the level beside the flames: scale it back to the level the shader gains were tuned to.
TRIM = dict(can1=.52, can2=.52)
def pack_table():
    passes = ['lamp', 'fill', 'muzzle', 'can1', 'can2', 'red']
    if not have('table_a', *['L_' + p for p in passes]) or not same_version('table_a', *['L_' + p for p in passes]): return
    a = np.clip(raw('table_a')[..., :3], 0, 1)
    save(Image.fromarray(u8(srgb(a)), 'RGB'), 'table_a.jpg', quality=93, subsampling=0, optimize=True)
    la = np.maximum(a @ LUM, .004); meta = {}; ch = {}
    for p in passes:
        L = np.clip(raw('L_' + p)[..., :3], 0, None) @ LUM / la
        # 99.7 percentile, but never more than 9 x the bright-area level: keeps the 8-bit code for the wood and leather.
        hi = float(np.percentile(L, 99.7)); body = float(np.percentile(L, 90)); m = max(min(hi, 9 * body), 1e-3)
        meta[p] = round(m * TRIM.get(p, 1.), 4); ch[p] = np.sqrt(np.minimum(L, m) / m)
        print('  %-7s Lmax %.3f   p50 %.3f p90 %.3f p99.7 %.3f max %.1f  clipped %.2f%%' % (p, m, np.median(L), body, hi, L.max(), (L > m).mean() * 100))
    for f, ps in (('table_l1.jpg', passes[:3]), ('table_l2.jpg', passes[3:])):
        save(Image.fromarray(np.dstack([u8(ch[p], 1.) for p in ps]), 'RGB'), f, quality=92, subsampling=0, optimize=True)
    save_json(meta, 'passes.json')


# ---------------------------------------------------------------- aim sequence
AW, AH, AN, APX = 440, 990, 16, 110
def pack_aim():
    """8 x 2 sheets, frame 0 = the flat gun + pump turned barrel-down; same exposure k as the flat sprites."""
    fam = {g: [g + '_b'] + ['aim_%s_%02d' % (g, i) for i in range(AN)] + ['aim_%s_flash' % g] for g in ('gun', 'gun_sawed')}
    if not have(*sum(fam.values(), [])) or not all([same_version(*v) for v in fam.values()]): return
    k = exposure('gun_b'); info = json.load(open(os.path.join(RAW, 'aim.json'))); meta = dict(frame=[AW, AH], cols=8, rows=2, frames=AN, px_per_unit=APX, pivot=[AW // 2, AH // 2])
    for g in ('gun', 'gun_sawed'):
        sheet = np.zeros((AH * 2, AW * 8, 4), np.uint8)
        for i in range(AN):
            rgb, al = straight(raw('aim_%s_%02d' % (g, i))); y, x = i // 8 * AH, i % 8 * AW
            sheet[y:y + AH, x:x + AW] = np.dstack([u8(srgb(dilate(rgb * k, al, 3, (0, 0, 0)))), u8(al)])
        save(Image.fromarray(sheet, 'RGBA'), g + '_aim.webp', quality=90, method=4, alpha_quality=100, exact=True)
        meta[g] = dict(muzzle_px=info[g], muzzle_scale=info[g + '_muzzle_scale'])
        if have('aim_%s_flash' % g):
            rgb, al = straight(raw('aim_%s_flash' % g)); lit = rgb.max(-1)[al[..., 0] > .5]; kf = .95 / max(float(np.percentile(lit, 99.5)), 1e-4)
            save(Image.fromarray(np.dstack([u8(srgb(rgb * kf)), u8(al)]), 'RGBA'), g + '_aim_flash.webp', **WEBP)
    save_json(meta, 'gun_aim.json')


# ---------------------------------------------------------------- menu hero
def resize(a, w, h):
    """Bilinear/area resize of a float (h, w[, c]) array."""
    f = lambda x: np.asarray(Image.fromarray(x.astype(np.float32), 'F').resize((w, h), Image.BILINEAR))
    return f(a) if a.ndim == 2 else np.dstack([f(a[..., i]) for i in range(a.shape[2])])

def noise3(p, seed, n=32):
    """Tileable trilinear value noise at points p (..., 3), 0..1; its own tiny LCG table (no numpy.random, see u8)."""
    t = np.modf(np.sin(np.arange(n ** 3, dtype=np.float64) * 12.9898 + seed * 78.233) * 43758.5453)[0]; t = np.abs(t).astype(np.float32).reshape(n, n, n)
    i = np.floor(p).astype(np.int32); f = (p - i).astype(np.float32); f = f * f * (3 - 2 * f); out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1): out = out + t[(i[..., 0] + dx) % n, (i[..., 1] + dy) % n, (i[..., 2] + dz) % n] * (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
    return out

def rays(meta, w, h):
    """Camera rays per pixel, scaled so that origin + d * planar_depth is the visible point."""
    M = np.array(meta['cam'], np.float32); k = 36 / meta['lens']; v, u = np.mgrid[:h, :w].astype(np.float32); X = ((u + .5) / w - .5) * k * w / h; Y = (.5 - (v + .5) / h + meta['shift']) * k
    return M[:3, 3], np.stack([X, Y, -np.ones_like(X)], -1) @ M[:3, :3].T

def on_screen(meta, pts, w, h):
    """World points -> (u, v) in 0..1 of the picture, v downwards."""
    M = np.array(meta['cam'], np.float64); k = 36 / meta['lens']; q = (np.array(pts, np.float64) - M[:3, 3]) @ M[:3, :3]; X, Y = q[:, 0] / -q[:, 2], q[:, 1] / -q[:, 2]
    return [[round(float(a), 4), round(float(b), 4)] for a, b in zip(X / (k * w / h) + .5, .5 + meta['shift'] - Y / k)]

def halo(o, d, S, L, soft):
    """Exact airlight integral of an isotropic point light in thin even haze, from the eye to distance S."""
    n = np.linalg.norm(d, axis=-1); q = d / n[..., None]; v = np.array(L, np.float32) - o; s0 = q @ v; h = np.sqrt(np.maximum(v @ v - s0 * s0, 0) + soft * soft); D = S * n
    return (np.arctan((D - s0) / h) + np.arctan(s0 / h)) / h

def menu_haze(meta, depth):
    """Light scattered by the smoky air, per light layer (linear RGB, half resolution)."""
    h, w = depth.shape; o, d = rays(meta, w, h); out = {}; z = np.minimum(depth, 62.)
    near = sum(halo(o, d, z, L, .28) for L in meta['near']); far = sum(halo(o, d, z, L, .24) for L in meta['far'])
    out['near'] = near[..., None] * np.array([1., .47, .17]) * .0016; out['far'] = far[..., None] * np.array([1., .47, .17]) * .0036
    # lamp: march the cone under the shade, drifting smoke inside
    L = np.array(meta['lamp'], np.float32); acc = np.zeros((h, w), np.float32); N = 56; z0, z1 = 12., 40.; dz = (z1 - z0) / N; ln = np.linalg.norm(d, axis=-1)
    for i in range(N):
        t = z0 + (i + .5) * dz; P = o + d * t; e = P - L; r2 = (e * e).sum(-1); c = -e[..., 2] / np.sqrt(r2 + 1e-6); rad = np.hypot(e[..., 0], e[..., 1]); edge = 1.70 + np.maximum(-e[..., 2], 0) * 1.28
        m = np.clip((edge - rad) / (.35 + .16 * np.maximum(-e[..., 2], 0)), 0, 1); m = m * m * (3 - 2 * m) * (e[..., 2] < 0)
        q = P * np.array([.24, .20, .30]) + np.array([3.1, 7.7, 1.3]); smoke = .30 + .95 * noise3(q, 1) * noise3(q * 2.3 + 5, 2) * 2.2; acc += np.where(t < z, m * np.maximum(c, 0) ** .8 / (r2 + 2.6) * smoke, 0) * dz * ln
    out['lamp'] = acc[..., None] * np.array([1., .63, .33]) * .112 + halo(o, d, z, (L[0], L[1], L[2] + .1), .55)[..., None] * np.array([1., .62, .32]) * .010
    door = np.array(meta['door'], np.float32); g = sum(halo(o, d, z, (door[0] + x, door[1] - 1.2, q), 2.6) for x in (-2.2, 0, 2.2) for q in (.5, 3., 5.5)) / 9
    out['lamp'] = out['lamp'] + g[..., None] * np.array([.33, .55, .70]) * .024
    out['red'] = g[..., None] * np.array([1., .035, .02]) * .13 + halo(o, d, z, (-13, 10, 9), 2.)[..., None] * np.array([1., .03, .018]) * .03
    return out

def glare(x):
    """Lens glare: a few percent of the light spread by wide gaussians (linear, so layers still add up)."""
    w = x.shape[1]; q = resize(x, w // 4, x.shape[0] // 4); g = .050 * blur(q, w * .0035) + .034 * blur(q, w * .014) + .018 * blur(q, w * .055); return x * .93 + resize(g, w, x.shape[0])

MENU_W, MENU_H = 1440, 3040
def menu_layers():
    meta = json.load(open(os.path.join(RAW, 'hero.json'))); L = {k: np.clip(raw('hero_' + k)[..., :3], 0, 40.) for k in ('lamp', 'near', 'far', 'red')}; h, w = L['lamp'].shape[:2]
    z = raw('hero_depth')[..., 0]; z = np.where(z <= 0, 80., z); hz = menu_haze(meta, resize(z, w // 2, h // 2)); v = ((np.arange(h) + .5) / h)[:, None, None].astype(np.float32); u = ((np.arange(w) + .5) / w - .5)[None, :, None].astype(np.float32); s = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
    grade = 1 - .955 * s(.655, .835, v + .035 * (1 - (2 * u) ** 2))                      # the wood in front of the candles falls into darkness: room for the buttons
    top = 1 - .35 * s(.30, .10, v) * (1 - .6 * s(.12, .5, np.abs(u)))                    # and the logo gets a quieter backdrop
    for k in L:
        x = L[k] * (top if k != 'red' else 1) + resize(hz[k], w, h); L[k] = np.maximum(glare(x) * grade, 0)
    return L, z

def snuff(x, spots, hw, up, down):
    """Takes the burnt-out flame shapes off a light layer: every row is bridged from the background on both sides.
    The glow around them stays. The app draws the live flames on top, so they move and can go out."""
    h, w = x.shape[:2]; out = x.copy()
    for u, v in spots:
        cx, cy = u * w, v * h; x0, x1, y0, y1 = int(cx - hw), int(cx + hw), int(cy - up), int(cy + down); n = max(6, hw // 5)
        side = [x[y0:y1, a:b].mean(1) if b - a >= 3 else None for a, b in ((max(x0 - n, 0), max(x0, 0)), (min(x1, w), min(x1 + n, w)))]
        l, r = side[0] if side[0] is not None else side[1], side[1] if side[1] is not None else side[0]
        a, b = max(x0, 0), min(x1, w); t = (np.arange(a, b) + .5 - x0) / (x1 - x0); t = (t * t * (3 - 2 * t))[None, :, None]; fill = l[:, None] * (1 - t) + r[:, None] * t
        k = lambda d: (lambda q: q * q * (3 - 2 * q))(np.clip(d / (hw * .3), 0, 1))
        yy, xx = np.arange(y0, y1) + .5, np.arange(a, b) + .5; m = (k(np.minimum(yy - y0, y1 - yy))[:, None] * k(np.minimum(xx - x0, x1 - xx))[None])[..., None]
        out[y0:y1, a:b] = x[y0:y1, a:b] * (1 - m) + fill * m
    return out

def pack_menu():
    raws = ['hero_' + k for k in ('lamp', 'near', 'far', 'red', 'depth')]
    if not have(*raws) or not same_version(*raws): return
    hero = json.load(open(os.path.join(RAW, 'hero.json'))); fl = {k: on_screen(hero, hero[k], MENU_W, MENU_H) for k in ('near', 'far')}
    L, z = menu_layers(); names = dict(lamp='menu_lamp', near='menu_can_near', far='menu_can_far', red='menu_red'); meta = {}
    for k, n in names.items():
        x = L[k]; sc = float(np.clip(np.percentile(x.max(-1), 99.6), dict(lamp=1.4, near=1.8, far=1.8, red=.35)[k], 1.8))      # bulb and flames need headroom, or they turn flat grey
        full = x.shape[1] == MENU_W; x = x if full else resize(x, MENU_W, MENU_H)
        if k in fl: x = snuff(x, fl[k], *((46, 104, 88) if k == 'near' else (25, 50, 44)))
        save(Image.fromarray(u8(srgb(x / sc), 1.), 'RGB'), n + '.jpg', quality=91, subsampling=0, optimize=True); meta[n] = round(sc, 4)
    i = 1 / np.clip(z, 11., 58.); i = (i - 1 / 58.) / (1 / 11. - 1 / 58.); q = resize(i, 720, 1520).copy(); e = 1290; q[e:] = np.maximum.accumulate(q[e:], 0)      # below the table edge: keep the depth of the edge
    for _ in range(2):                                                                   # foreground wins at the borders (edge padding: nothing wraps around)
        e = np.pad(q, 1, mode='edge'); q = np.maximum.reduce([q, e[:-2, 1:-1], e[2:, 1:-1], e[1:-1, :-2], e[1:-1, 2:]])
    save(Image.fromarray(u8(np.clip(blur(np.pad(q, 24, mode='edge'), 5.)[24:-24, 24:-24], 0, 1), .8), 'L').convert('RGB'), 'menu_depth.webp', quality=92, method=4)
    save_json(dict(meta, size=[MENU_W, MENU_H], flames=fl, decode='linear = srgb_to_linear(texel) * scale[layer]; add the four layers, then tone map', depth='menu_depth: 1 = near (11 units), 0 = far (58 units), linear in 1/z'), 'menu.json')


# ---------------------------------------------------------------- logo and launcher icon
def film(x):
    """Filmic curve for art that is shown as is (no scene light on top): soft shoulder, slightly crushed blacks."""
    x = np.maximum(x, 0); y = np.clip(x * (2.51 * x + .03) / (x * (2.43 * x + .59) + .14), 0, 1); l = (y @ LUM)[..., None]; return np.clip(l + (y - l) * 1.10, 0, 1)

def shown(name, level=.80, pct=97.):
    """Raw premultiplied render -> (display-linear colour, alpha), exposed so that `pct` of the subject lands on `level`."""
    rgb, al = straight(raw(name)); m = al[..., 0] > .9; e = float(np.percentile(rgb.max(-1)[m], pct)); return film(rgb * level / e), al

def pack_logo():
    if have('logo_b'):
        c, al = shown('logo_b', .74, 97.); a = al[..., 0]; h, w = a.shape; u = w / 1600.
        row = np.nonzero((a > .02).any(1))[0]; pad = int(46 * u); y0, y1 = max(row[0] - pad, 0), min(row[-1] + pad + 1, h)
        sh = np.roll(blur(a, 13 * u), int(9 * u), 0) * .62 + np.roll(blur(a, 30 * u), int(16 * u), 0) * .34; ex = np.clip(np.minimum(np.arange(w), np.arange(w)[::-1]) / (40. * u), 0, 1); ey = np.clip(np.minimum(np.arange(h) - y0, y1 - 1 - np.arange(h)) / (40. * u), 0, 1)
        sh = np.clip(sh, 0, 1) * (ex * ex * (3 - 2 * ex))[None] * (ey * ey * (3 - 2 * ey))[:, None]                      # weight: a soft baked shadow, gone before the border
        A = a + sh * (1 - a); C = dilate(c, al, 3, (0, 0, 0)) * a[..., None] / np.maximum(A, 1e-4)[..., None]
        save(Image.fromarray(np.dstack([u8(srgb(C)), u8(A, .8)])[y0:y1], 'RGBA'), 'logo.webp', **WEBP)
    if have('icon_b'):
        c, _ = shown('icon_b', .78, 98.5); h, w = c.shape[:2]; y, x = np.mgrid[:h, :w]; r = np.hypot(x / w - .5, y / h - .5); c = c * (1 - .55 * np.clip((r - .40) / .34, 0, 1) ** 1.5)[..., None]
        save(Image.fromarray(u8(srgb(c)), 'RGB'), 'icon.png', optimize=True)
    if have('icon_fg'):
        c, al = shown('icon_fg', .78, 98.5); a = al[..., 0]; u = a.shape[0] / 1024.; sh = np.clip(np.roll(blur(a, 16 * u), int(12 * u), 0) * .60, 0, 1); A = a + sh * (1 - a)
        save(Image.fromarray(np.dstack([u8(srgb(dilate(c, al, 3, (0, 0, 0)) * a[..., None] / np.maximum(A, 1e-4)[..., None])), u8(A, .8)]), 'RGBA'), 'icon_fg.png', optimize=True)
    if have('icon_bg'):
        c, _ = shown('icon_bg', .19, 98.5); save(Image.fromarray(u8(srgb(c)), 'RGB'), 'icon_bg.png', optimize=True)


STEPS = dict(gun=pack_gun, aim=pack_aim, table=pack_table, menu=pack_menu, logo=pack_logo)
if __name__ == '__main__':
    for s in (sys.argv[1:] or list(STEPS)):
        print(s); STEPS[s]()
    publish()
