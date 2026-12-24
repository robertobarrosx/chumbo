"""The two-faced coin: worn silver crown with real displaced relief (height maps from props_art.py), reeded edge, slight bend.
Face +Z = bullet in a sunburst, face -Z = skull (upright once the coin is flipped around the image's horizontal axis).
It once stopped a shot: a dent in the skull's forehead, where the crack starts, that bulges out of the bullet face."""
import sys, os; sys.path.insert(0, os.path.dirname(__file__))
from props_lib import *

RAD, TH = .80, .085
DENT = (.092, -.535, .058)      # x, y, depth

def box_blur(h, r):
    for ax in (0, 1):
        for _ in range(2):
            c = np.cumsum(np.pad(h, [(r + 1, r) if a == ax else (0, 0) for a in (0, 1)], 'edge'), ax); n = h.shape[ax]
            h = (np.take(c, range(2 * r + 1, 2 * r + 1 + n), ax) - np.take(c, range(0, n), ax)) / (2 * r + 1)
    return h

def sample(h, u, v):
    N = h.shape[0]; x = np.clip((u + 1) / 2 * N - .5, 0, N - 1.001); y = np.clip((1 - v) / 2 * N - .5, 0, N - 1.001); i, j = x.astype(int), y.astype(int); a, b = x - i, y - j
    return (h[j, i] * (1 - a) + h[j, i + 1] * a) * (1 - b) + (h[j + 1, i] * (1 - a) + h[j + 1, i + 1] * a) * b

def m_silver():
    s = PM('silver'); c = s.co(); big = s.noise(c, 3., 7, .62, .4); mid = s.noise(c, 13, 6, .66); fine = s.noise(c, 70, 4, .7)
    cav = s.n('Attribute', attribute_name='cav').outputs['Fac']; hi = s.n('Attribute', attribute_name='high').outputs['Fac']
    col = s.mix(s.ramp(s.add(s.mul(big, .6), s.mul(mid, .4)), [(.40, 0.), (.64, 1.)]), (.470, .455, .430), (.230, .205, .178))
    k = s.sat(s.add(cav, s.mul(s.math('SUBTRACT', mid, .5), .55))); col = s.mix(s.mul(s.ramp(k, [(.06, 0.), (.62, 1.)]), .97), col, (.016, .013, .013))
    col = s.mix(s.mul(s.ramp(k, [(.0, 0.), (.16, .55), (.40, 0.)]), .8), col, (.150, .085, .050))
    w = s.math('MAXIMUM', s.mul(s.ramp(hi, [(.45, 0.), (.95, 1.)]), s.ramp(fine, [(.30, .5), (.56, 1.)])), s.mul(s.convex(.014), .8)); col = s.mix(s.mul(w, .82), col, (.80, .785, .75))
    sc = s.math('MAXIMUM', s.scratches(9, .016, .5, .5), s.math('MAXIMUM', s.scratches(13, .014, .45, -.8), s.scratches(17, .012, .4, 1.7))); col = s.mix(s.mul(sc, .55), col, (.88, .86, .83))
    r = s.sat(s.add(.29, s.mul(s.ramp(big, [(.4, 0.), (.7, 1.)]), .14), s.mul(k, .35), s.mul(fine, .10), s.mul(w, -.07)))
    return s.fin(col, r, 1., s.bump(s.add(s.mul(mid, .35), s.mul(fine, .25), s.mul(sc, -.45)), .10, .02))

def coin(rings=250, seg=760, relief=.050, bend=.045):
    H = [np.load(os.path.join(TEX, n + '.npy')).astype(np.float64) for n in ('coin_lead_h', 'coin_skull_h')]
    C = [np.clip((box_blur(h, 60) - h) * 1.25 + (box_blur(h, 16) - h) * 2.4 + (box_blur(h, 5) - h) * 3.0 + .10 * (h < .10), 0, 1) for h in H]; tau = 2 * math.pi
    q = np.sqrt(np.linspace(0, 1, rings)) * .55 + np.linspace(0, 1, rings) * .45; th = np.linspace(0, tau, seg, endpoint=False); vs, cav, hi, fs = [], [], [], []
    hit = lambda P: np.hypot(P[:, 0] - DENT[0], (P[:, 1] - DENT[1]) * 1.12)
    def warp(P): u = P[:, 0] * .92 + P[:, 1] * .38; v = -P[:, 0] * .38 + P[:, 1] * .92; d = hit(P); P[:, 2] += bend * (u ** 2 / RAD ** 2 - .4) + bend * .35 * np.clip(v / RAD - .25, 0, 1) ** 2 + DENT[2] * (np.exp(-(d / .062) ** 2.6) - .20 * np.exp(-((d - .108) / .026) ** 2)); return P
    for f in (0, 1):
        sg = 1 if f == 0 else -1; base = len(vs) and sum(len(x) for x in vs)
        rr, tt = np.meshgrid(q[1:], th, indexing='ij'); u, v = np.r_[0, (rr * np.cos(tt)).ravel()], np.r_[0, (rr * np.sin(tt)).ravel()]
        h = sample(H[f], u * .992, sg * v * .992); r = np.hypot(u, v); edge = np.clip((r - .965) / .035, 0, 1); z = sg * (TH / 2 + h * relief - relief * .7 * edge ** 2)
        vs.append(warp(np.stack([u * RAD, v * RAD, z], 1))); d = hit(vs[-1]); lip = np.exp(-((d - .100) / .026) ** 2); pit = np.exp(-(d / .050) ** 2)
        cav.append(np.clip(sample(C[f], u * .992, sg * v * .992) * (1 - edge) + (.62 * pit - .3 * lip if f else -.4 * pit), 0, 1)); hi.append(np.clip(h * 1.12 + .55 * (lip if f else pit), 0, 1))
        idx = lambda i, k: base + 1 + i * seg + k % seg
        tri = [(base, idx(0, k), idx(0, k + 1)) for k in range(seg)]; quad = [(idx(i, k), idx(i + 1, k), idx(i + 1, k + 1), idx(i, k + 1)) for i in range(rings - 2) for k in range(seg)]
        fs += tri + quad if sg > 0 else [t[::-1] for t in tri + quad]
    base = sum(len(x) for x in vs); E = 9; reed = np.where(np.cos(th * 95) > -.2, 0., -.011)
    for i in range(E):
        t = i / (E - 1); zz = (TH / 2 - .004) * (1 - 2 * t); m = min(1., min(t, 1 - t) * 6); rad = RAD * (1. + .004 * m) + reed * m
        vs.append(warp(np.stack([rad * np.cos(th), rad * np.sin(th), np.full(seg, zz)], 1))); cav.append((reed < -.005) * .75 * m); hi.append(np.full(seg, .55) * (reed > -.005))
    fs += [(base + i * seg + k, base + (i + 1) * seg + k, base + (i + 1) * seg + (k + 1) % seg, base + i * seg + (k + 1) % seg) for i in range(E - 1) for k in range(seg)]
    top = 1 + (rings - 2) * seg; n0 = len(vs[0])
    fs += [(top + k, base + k, base + (k + 1) % seg, top + (k + 1) % seg) for k in range(seg)]; b2 = base + (E - 1) * seg; fs += [(b2 + k, n0 + top + k, n0 + top + (k + 1) % seg, b2 + (k + 1) % seg) for k in range(seg)]
    V = np.vstack(vs); me = bpy.data.meshes.new('coin'); me.from_pydata(V.tolist(), [], fs); me.update()
    o = _add(bpy.data.objects.new('coin', me), m_silver())
    for n, a in (('cav', cav), ('high', hi)): t = me.attributes.new(n, 'FLOAT', 'POINT'); t.data.foreach_set('value', np.concatenate(a).astype(np.float32))
    return o
_add = lib._add

if __name__ == '__main__':
    F = 1.84
    if want('coin_lead') or want('coin_skull'):
        stage(lift=20.); o = coin(); o.location.z = .06; view(F, F, 512 / F, tilt=0)
        for n, r in (('coin_lead', 0), ('coin_skull', math.pi)):
            if want(n): o.rotation_euler = (r, 0, 0); passes(n, 320); note(n, diameter=RAD * 2, face='bullet' if r == 0 else 'skull')
    for sheet, a0 in (('coin_spin', 0.), ('coin_spin_back', math.pi)):
        if want(sheet):
            stage(lift=20.); o = coin(200, 560); o.location.z = 1.; view(F, F, 256 / F, tilt=0)
            for i in range(16): o.rotation_euler = (a0 + math.pi * i / 16, 0, 0); render('%s_%02d_b' % (sheet, i), spp=spp(160))
            note(sheet, frames=16, cols=8, rows=2, size=[256, 256], turn='bullet to skull' if a0 == 0 else 'skull to bullet', step=11.25, axis='horizontal')
