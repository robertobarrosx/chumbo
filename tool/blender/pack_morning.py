"""The renders of the morning -> assets/img.

    python tool/blender/pack_morning.py table [tag=_d]      table_sun.webp, and its three scales in passes.json
    python tool/blender/pack_morning.py menu [tag=_d]       menu_sun.webp, and its scale in menu.json
    python tool/blender/pack_morning.py leaf                leaf_pad.webp and leaf_page.webp, and what props.json says of them

tool/pack_cenario.py writes passes.json and menu.json anew, without what is noted here: after its `table` or its `menu`, the same step of this again.

table_sun: R = the sun low, G = the sun higher, B = the sky through the window, each as sqrt(min(L, Lmax) / Lmax) with L = lum(beauty) /
max(lum(albedo), .004), which is how table_l1 and table_l2 are written (docs/CONTRATO.md). There is no blind in it: the shader hangs that.
menu_sun: one more layer of the title screen, in colour, written like the other four. leaf_*: the calendar, by the rules of tool/pack_props.py.
Works on the raw images of table.py, hero.py and props_leaf.py.
Needs numpy + Pillow only.
"""
import io, json, math, os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from pack_cenario import IMG, LUM, RAW, blur, glare, halo, noise3, raw, rays, resize, srgb, u8
import numpy as np
from PIL import Image
TAG = next((a[4:] for a in sys.argv[1:] if a.startswith('tag=')), '')

def put(name, write):
    """Written beside the old one and swapped in whole: somebody may be reading it."""
    t = os.path.join(IMG, name + '.tmp'); write(t); os.replace(t, os.path.join(IMG, name)); print('  %-18s %7.1f kB' % (name, os.path.getsize(os.path.join(IMG, name)) / 1024), flush=True)

def fit(name, im, limit, best=95, **kw):
    """The best WebP that weighs no more than `limit` kB."""
    lo, hi, kept = 30, best, None
    while lo <= hi:
        q = (lo + hi) // 2; b = io.BytesIO(); im.save(b, 'WEBP', quality=q, method=6, **kw)
        if b.tell() <= limit * 1024: kept, lo = (q, b.getvalue()), q + 1
        else: hi = q - 1
    print('  %-18s quality %d' % (name, kept[0])); put(name, lambda t: open(t, 'wb').write(kept[1]))

def note(name, **new):
    """Adds to a json without touching what is there."""
    d = json.load(open(os.path.join(IMG, name), encoding='utf-8')); d.update(new)
    def write(t):
        with open(t, 'w', encoding='utf-8') as f: json.dump(d, f, indent=1, ensure_ascii=False)
    put(name, write)

def table(limit=1000):
    la = np.maximum(np.clip(raw('table_a')[..., :3], 0, 1) @ LUM, .004); ch, top = [], {}
    for k in ('sun_low', 'sun_high', 'sky'):
        L = np.clip(raw('L_' + k + TAG)[..., :3], 0, None) @ LUM / la; m = max(min(float(np.percentile(L, 99.7)), 3.2 * float(np.percentile(L, 90))), 1e-3)          # what is over it is a glint on brass, white on the screen anyway: the numbers are worth more on the leather
        top[k] = round(m, 4); ch.append(u8(np.sqrt(np.minimum(L, m) / m))); print('  %-9s Lmax %.4f   p50 %.3f p90 %.3f max %.1f  clipped %.2f%%' % (k, m, np.median(L), np.percentile(L, 90), L.max(), (L > m).mean() * 100))
    fit('table_sun.webp', Image.fromarray(np.dstack(ch), 'RGB'), limit, use_sharp_yuv=True); note('passes.json', **top)          # half the ringing round the rivets of a JPEG of the same weight

def slats(P, w, sun, soft=.0093):
    """How much of the sun gets through the blind to the points P, 0..1: the sums of morning.Window, with the edges as soft as the sun is wide."""
    c = lambda d: (math.cos(math.radians(d)), math.sin(math.radians(d))); (cw, sw), (ct, st), (ce, se) = c(w['way']), c(sun[0]), c(sun[1]); d = (ct * ce, st * ce, -se); into = d[0] * sw - d[1] * cw
    x, y, z = P[..., 0], P[..., 1], P[..., 2]; far = np.maximum((w['off'] + x * sw - y * cw) / into, 0); u = (x - d[0] * far) * cw + (y - d[1] * far) * sw; v = z + se * far; rise = se / into; half = (w['deep'] * rise + w['thick']) / 2
    S = lambda e: (lambda t: t * t * (3 - 2 * t))(np.clip(e + .5, 0, 1)); q = ((v - w['z0']) / w['pitch'] + .5) % 1 - .5; blurry = np.maximum(far * soft, .02)
    L = S((np.abs(q) * w['pitch'] - half) / (blurry * math.hypot(into, se) / into))
    for t in w['tapes']: L = L * S((np.abs(u - t) - w['tape'] / 2) / (blurry / into))
    return L * S((v - w['z0']) / blurry) * S((u - w['u0']) / blurry) * S((w['u1'] - u) / blurry)

S = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def air(meta, depth, dust=1., day=1., n=100):
    """What the dust in the room makes of the sun, of the window and of the open door (linear RGB, at the size of `depth`). The sheets of light are
    marched through the smoke of the night, that hangs behind the gun and not before it: the iron stays black, and the light is cut out behind it."""
    h, w = depth.shape; o, d = rays(meta, w, h); z = np.minimum(depth, 62.); ln = np.linalg.norm(d, axis=-1); acc = np.zeros((h, w), np.float32); W, sun = meta['window'], meta['sun']; a, b = 17., 50.; dt = (b - a) / n
    t, e = math.radians(sun[0]), math.radians(sun[1]); c = -(d @ np.array([math.cos(t) * math.cos(e), math.sin(t) * math.cos(e), -math.sin(e)], np.float32)) / ln; g = .62; ahead = ((1 - g * g) / (1 + g * g - 2 * g * c) ** 1.5) / 1.6          # dust throws the light onwards: it is brightest where one looks into the window
    for i in range(n):
        t = a + (i + .5) * dt; P = o + d * t; y, up = P[..., 1], P[..., 2]; veil = S(-4.5, 5., y) * (1 - .62 * S(8, 26, y)) * np.exp(-np.maximum(up - 6.5, 0) / 6.5)
        q = P * np.array([.20, .15, .30], np.float32) + np.array([3.1, 7.7, 1.3], np.float32); swirl = .34 + 1.9 * noise3(q, 1) * noise3(q * 2.7 + 5, 2); acc += np.where(t < z, slats(P, W, sun) * veil * swirl, 0) * dt * ln
    door = np.array(meta['door'], np.float32); g = sum(halo(o, d, z, (door[0] + x, door[1] - 1.2, v), 2.6) for x in (-2.2, 0, 2.2) for v in (.5, 3., 5.5)) / 9; side = halo(o, d, z, (-15., 14., 11.), 5.)
    return dict(shafts=(acc * ahead)[..., None] * np.array([1., .67, .36], np.float32) * .070 * dust, door=g[..., None] * np.array([1., .84, .62], np.float32) * .035 * day, side=side[..., None] * np.array([.70, .78, 1.], np.float32) * .10 * day)

def morning(w, h, quiet=.66, grain=720, **k):
    """The layer as it goes to the screen, w x h, and what it is made of."""
    meta = json.load(open(os.path.join(RAW, 'hero.json'))); x = np.clip(raw('hero_sun' + TAG)[..., :3], 0, 40.); x = x if x.shape[1] == w else resize(x, w, h); z = raw('hero_depth')[..., 0]; z = np.where(z <= 0, 80., z); q = min(w, int(grain)); hz = {n: resize(v, w, h) for n, v in air(meta, resize(z, q, round(q * h / w)), **k).items()}
    v = ((np.arange(h) + .5) / h)[:, None, None].astype(np.float32); u = ((np.arange(w) + .5) / w - .5)[None, :, None].astype(np.float32)
    grade = (1 - .955 * S(.655, .835, v + .035 * (1 - (2 * u) ** 2))) * S(.872, .78, v); top = 1 - quiet * S(.36, .235, v) * S(.03, .12, v) * (1 - .75 * S(.27, .5, np.abs(u)))          # the logo and the line under it are read against this
    return np.maximum(glare((x + sum(hz.values()) * (1 - S(.58, .80, v))) * top) * grade, 0), dict(light=x, **hz)

def menu(limit=400):
    x, _ = morning(1440, 3040); k = round(float(np.clip(np.percentile(x.max(-1), 99.8), .7, 1.8)), 4); print('  scale %.4f   p50 %.3f p90 %.3f p99 %.3f max %.1f' % (k, *(np.percentile(x.max(-1), q) for q in (50, 90, 99, 100))))
    fit('menu_sun.webp', Image.fromarray(u8(srgb(x / k), 1.), 'RGB'), limit, use_sharp_yuv=True); note('menu.json', menu_sun=k)

def leaf(limit=80):
    import pack_props as p; d = json.load(open(os.path.join(IMG, 'props.json'), encoding='utf-8'))['sprites']
    for n in ('leaf_pad', 'leaf_page'): fit(n + '.webp', p.rgba(*p.beauty(p.load(n + '_b'), p.K)), limit, alpha_quality=100, exact=True); d[n] = dict(json.load(open(os.path.join(p.META, n + '.json'))), k=p.K)
    note('props.json', sprites=d)

if __name__ == '__main__':
    for s in [a for a in sys.argv[1:] if '=' not in a] or ['table']: print(s); globals()[s]()
