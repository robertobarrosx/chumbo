"""Shapes for the rope props, solved once and cached in build/props_tex/*.npy. Pure numpy, no Blender.

    python tool/blender/rope_sim.py knot|hank

A rope is a chain of nodes of fixed segment length h. Two rules shape it: segments never stretch, and any two nodes keep the distance
that a rope of radius R allows (near neighbours: the chord of the tightest bend; far ones: two radii). Lengths are in rope radii (R = 1)."""
import math, os, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.abspath(os.path.join(HERE, '..', '..', 'build', 'props_tex')); os.makedirs(TEX, exist_ok=True)

def resample(P, h=None, n=None):
    """Even steps along a polyline."""
    P = np.asarray(P, float); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]
    n = n or int(round(d[-1] / h)) + 1; u = np.linspace(0, d[-1], n); return np.stack([np.interp(u, d, P[:, k]) for k in range(P.shape[1])], 1)

def catmull(P, m=24):
    P = np.asarray(P, float); g = lambda i: P[min(max(i, 0), len(P) - 1)]; out = []; t = np.linspace(0, 1, m, endpoint=False)[:, None]
    for i in range(len(P) - 1):
        a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2); out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.vstack(out + [P[-1:]])

def reach(n, h, bend=1.05, touch=.94):
    """Smallest distance allowed between nodes k steps apart. touch < 1: the rope gives a little where it presses on itself."""
    s = np.arange(n) * h; return np.minimum(2 * bend * np.sin(np.minimum(s / (2 * bend), math.pi / 2)) * .985, 2 * touch)

def thomas(b, a, d):
    """Symmetric tridiagonal solve: diagonal b, off-diagonal a, right side d (plain lists, changed in place)."""
    for i in range(1, len(b)): q = a[i - 1] / b[i - 1]; b[i] -= q * a[i - 1]; d[i] -= q * d[i - 1]
    d[-1] /= b[-1]
    for i in range(len(b) - 2, -1, -1): d[i] = (d[i] - a[i] * d[i + 1]) / b[i]
    return d

class Rope:
    def __init__(s, X, h, bend=1.05, touch=.94): s.X, s.h, s.n, s.D = np.array(X, float), h, len(X), reach(len(X), h, bend, touch); s.w = np.ones(s.n); s.k = 0; s.worst = 0.
    def near(s, skin=.6):
        d = s.X[:, None] - s.X[None]; D = np.sqrt((d * d).sum(-1)); i, j = np.nonzero(np.triu(D < 2.05 + skin, 2)); s.i, s.j, s.dm = i, j, s.D[j - i]
    def contacts(s, relax=1.25):
        d = s.X[s.i] - s.X[s.j]; D = np.sqrt((d * d).sum(-1)); v = s.dm - D; m = v > 0; s.worst = float((v[m] / s.dm[m]).max()) if m.any() else 0.
        if not m.any(): return
        i, j, wi, wj = s.i[m], s.j[m], s.w[s.i[m]], s.w[s.j[m]]; c = d[m] * (v[m] / np.maximum(D[m], 1e-6) / np.maximum(wi + wj, 1e-6))[:, None]
        cnt = np.maximum(np.bincount(i, minlength=s.n) + np.bincount(j, minlength=s.n), 1)
        for a in range(3): s.X[:, a] += (np.bincount(i, c[:, a] * wi, s.n) - np.bincount(j, c[:, a] * wj, s.n)) / cnt * relax
    def chain(s, soft=.004, cap=.12):
        """Segments back to length h in one linear solve. soft: compliance, keeps a pull from throwing the whole chain sideways at once."""
        e = s.X[1:] - s.X[:-1]; L = np.sqrt((e * e).sum(-1)); u = e / L[:, None]; C = L - s.h; s.stretch = float(np.abs(C).max() / s.h)
        l = np.array(thomas((s.w[:-1] + s.w[1:] + soft).tolist(), (-s.w[1:-1] * (u[:-1] * u[1:]).sum(-1)).tolist(), C.tolist()))[:, None] * u
        d = np.zeros_like(s.X); d[:-1] += l; d[1:] -= l; d *= s.w[:, None]; m = np.sqrt((d * d).sum(-1)); s.X += d * np.minimum(1, cap / np.maximum(m, 1e-9))[:, None]
    def drop(s, end):
        """Lets one node slip out at an end; the next one becomes the end."""
        q = slice(1, None) if end == 0 else slice(None, -1); s.X, s.w = s.X[q].copy(), s.w[q].copy(); s.w[end] = 0; s.n -= 1; s.D = s.D[:s.n]; s.near()
    def smooth(s, k):
        """Bending stiffness: a pull towards the midpoint of the neighbours, without shortening overall (Taubin pair)."""
        for q in (k, -k * .98): L = np.zeros_like(s.X); L[1:-1] = (s.X[:-2] + s.X[2:]) / 2 - s.X[1:-1]; s.X += L * q * s.w[:, None]
    def step(s, ext=None, inner=3, stiff=.10, floor=None):
        if s.k % 8 == 0: s.near()
        s.k += 1
        if ext is not None: s.X += ext * (s.w > 0)[:, None]
        if stiff: s.smooth(stiff)
        for _ in range(inner):
            s.contacts(); s.chain()
            if floor is not None: s.X[:, 2] = np.where(s.w > 0, np.maximum(s.X[:, 2], floor), s.X[:, 2])
        s.contacts(.9)

def draw(X, path, angles=(0, 45, 90, 135), k=30, tilt=0., size=(360, 300), cols=4, R=1.):
    """Quick look without Blender: z-buffered spheres along the rope, light from the top left, dark lines where strands meet. One panel per turn about X."""
    from PIL import Image
    P = resample(X, .10); n = int(R * k) + 1; oy, ox = np.mgrid[-n:n + 1, -n:n + 1]; r2 = (ox * ox + oy * oy) / (R * k) ** 2; m = r2 < 1; oy, ox = oy[m], ox[m]; dz = np.sqrt(1 - r2[m]) * R
    nx, ny = ox / (R * k), -oy / (R * k); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; rows = -(-len(angles) // cols); W = np.zeros((size[1] * rows, size[0] * cols, 3), np.uint8)
    for a, g in enumerate(angles):
        Q, V = turn(P, g), turn(T, g); Q, V = turn(Q, -tilt), turn(V, -tilt); Z = np.full((size[1], size[0]), -99.); C = np.zeros((size[1], size[0], 3)) + np.array((26, 50, 50)) / 255
        for i in range(len(Q)):
            x, y = np.round(size[0] / 2 + Q[i, 0] * k + ox).astype(int), np.round(size[1] / 2 - Q[i, 1] * k + oy).astype(int); z = Q[i, 2] + dz; q = (x >= 0) & (y >= 0) & (x < size[0]) & (y < size[1]); x, y, z = x[q], y[q], z[q]; w = z > Z[y, x]
            x, y, z, u, v, d = x[w], y[w], z[w], nx[q][w], ny[q][w], dz[q][w] / R; side = u * -V[i, 1] + v * V[i, 0]
            lay = .5 + .5 * np.cos(3 * (i * .10 * 2 * math.pi / 6.1 + np.arcsin(np.clip(side, -1, 1)))); L = (.30 + .75 * np.maximum(u * -.35 + v * .55 + d * .76, 0)) * (.62 + .38 * lay ** .5); Z[y, x] = z; C[y, x] = np.array((.89, .74, .50)) * L[:, None]
        e = np.zeros_like(Z)
        for dy, dx in ((0, 3), (0, -3), (3, 0), (-3, 0)): e = np.maximum(e, np.clip(np.roll(Z, (dy, dx), (0, 1)) - Z, 0, 2) * (Z > -50))
        C *= (1 - .33 * np.clip(e, 0, 2))[..., None]; y, x = a // cols * size[1], a % cols * size[0]; W[y:y + size[1], x:x + size[0]] = (np.clip(C, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(W).save(path)

def turn(X, deg):
    c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg)); return np.stack([X[:, 0], X[:, 1] * c - X[:, 2] * s, X[:, 1] * s + X[:, 2] * c], 1)

# ---------------------------------------------------------------- the tight overhand knot, ends leaving along -X and +X
def knot(h=.45, tight=.055, log=True):
    f = lambda t: np.stack([t ** 3 - 3 * t, t ** 4 - 4 * t * t, (t ** 5 / 5 - 2 * t) * 1.2], 1); t = np.linspace(-2.02, 2.02, 900); P = f(t)      # open trefoil arc
    Q = resample(P, n=400); d = np.sqrt(((Q[:, None] - Q[None]) ** 2).sum(-1)); i, j = np.indices(d.shape); L = np.linalg.norm(np.diff(Q, axis=0), axis=1).sum(); k = 2.1 / d[(j - i) * L / 399 > 2.2].min(); P = P * k
    legs = []                                                          # legs curve away towards -X / +X and run straight: never slack, never crossing
    for q, e, sg in ((P[0], P[0] - P[3], -1), (P[-1], P[-1] - P[-4], 1)):
        e = e / np.linalg.norm(e); l = [q]; 
        for m in range(90): e = e + np.array((sg * .06, 0, 0)); e /= np.linalg.norm(e); l.append(l[-1] + e * .5)
        legs.append(np.array(l[1:]))
    X = resample(np.vstack([legs[0][::-1], P, legs[1]]), h); r = Rope(X, h); r.w[[0, -1]] = 0; r.stretch = 0.
    if log: r.near(); r.contacts(0.); print('nodes', r.n, 'length %.1f' % ((r.n - 1) * h), 'start squeeze %.3f' % r.worst, flush=True)
    r.w[[0, -1]] = .25
    f, press = .10, 0.
    for i in range(9000):                                              # pull on both ends; the force follows how hard the rope presses on itself; slack leaves the frame
        press += (r.worst - press) * .02; f = min(.14, max(.004, f * (1.002 if press < tight else .996)))
        for e, sg in ((0, -1), (-1, 1)):
            r.X[e, 0] += sg * f
            if sg * r.X[e, 0] > (15 if i < 5500 else 10) and r.n > 70: r.drop(e); r.w[e] = .25
        r.step(inner=3, stiff=.02)
        if log and i % 750 == 0: print(i, 'nodes', r.n, 'span %.1f force %.3f squeeze %.3f stretch %.4f' % (r.X[-1, 0] - r.X[0, 0], f, press, r.stretch), flush=True)
    X = r.X; X[:, 1:] -= (X[0, 1:] + X[-1, 1:]) / 2; print('final squeeze %.3f stretch %.4f' % (r.worst, r.stretch)); m = np.hypot(X[:, 1], X[:, 2]) > .25; c = X[m][:, 0]; X[:, 0] -= (c.min() + c.max()) / 2; print('ends', X[0].round(2), X[-1].round(2), 'knot x', (c.max() - c.min()).round(2)); return X

# ---------------------------------------------------------------- the coiled tug rope of the item: one open turn, the knotted middle across it, both ends to the front
VIEW = 270                              # turn of the knot about X that shows two bold wraps and looks the same upside down
def hank(h=.45, steps=1200, log=True):
    K = turn(np.load(os.path.join(TEX, 'rope_knot.npy')), VIEW); K = K[np.abs(K[:, 0]) < 4.2]; g = math.radians(6); c, s_ = math.cos(g), math.sin(g)
    K = np.stack([K[:, 0] * c - K[:, 1] * s_ - .2, K[:, 0] * s_ + K[:, 1] * c - .1, K[:, 2] - K[:, 2].min() + 1.05], 1)
    a = [(-6.9, -6.9, 1.), (-4.8, -6.3, 1.), (-2.2, -5.9, 1.), (.8, -5.6, 1.), (4.3, -5.0, 1.), (7.5, -3.6, 1.), (8.9, -.3, 1.), (8.0, 3.0, 1.), (4.7, 5.0, 1.), (.4, 5.55, 1.), (-4., 5.2, 1.), (-7.9, 3.7, 1.), (-9.3, .9, 1.), (-8.6, -1.8, 1.3), (-6.4, -2.1, 2.1)]
    b = [(5.0, .1, 2.4), (6.1, -1.3, 2.8), (5.7, -3.6, 3.2), (5.4, -5.5, 2.8), (6.2, -7.0, 1.5), (7.9, -7.6, 1.)]
    X = resample(catmull(np.vstack([a, K[::4], b]), 12), h); r = Rope(X, h, bend=1.0, touch=.95); d = np.sqrt(((r.X[:, None] - K[None]) ** 2).sum(-1)).min(1); r.w[d < .25] = 0
    if log: print('knot ends', K[0].round(2), K[-1].round(2)); r.near(); r.contacts(0.)
    if log: print('hank nodes', r.n, 'length %.1f R' % ((r.n - 1) * h), 'knot nodes', int((r.w < 1).sum()), 'start squeeze %.3f' % r.worst, flush=True)
    for i in range(steps):
        r.step(ext=np.array((0, 0, -.025 if i < steps * .8 else -.006)), inner=3, stiff=.04, floor=1.)
        if log and i % 300 == 0: print(i, 'squeeze %.3f stretch %.4f top %.2f' % (r.worst, r.stretch, r.X[:, 2].max()), flush=True)
    print('final squeeze %.3f stretch %.4f' % (r.worst, r.stretch), 'box', (r.X.min(0) - 1).round(1), (r.X.max(0) + 1).round(1)); return r.X

if __name__ == '__main__':
    what = sys.argv[1]; out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(TEX, 'look.png')
    if what == 'knot': X = knot(); np.save(os.path.join(TEX, 'rope_knot.npy'), X); draw(X, out, range(0, 360, 30))
    if what == 'hank': X = hank(); np.save(os.path.join(TEX, 'rope_hank.npy'), X); draw(X, out, (0,), 44, 28., (1100, 800), 1)
