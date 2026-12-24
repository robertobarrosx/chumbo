"""Folds of the big black cloth (blind_cloth) as a height field: broad, soft, running in from the borders and dying before the middle, where the game writes huge letters. Pure numpy.

    python tool/blender/drape.py [out.png]      writes build/props_tex/blind_cloth.npy (heights, PX per unit over SHEET) and a quick shaded look, no Blender"""
import math, os, random, sys              # random, not numpy.random: that one does not load in this machine's system Python
import numpy as np

SHEET, PX, SEED = (-5.6, 5.6, -5.12, 6.1), 40, 5              # x0, x1, y0, y1: only the lower edge lies inside the picture (which ends at y = -5.555)
sst = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))

# start (outside the picture), bend, end, height, half-width, lean (-1..1: which flank is the steep one), swag (goes out again: no taper at the end)
FOLDS = [
    # from the hem upwards, as if gathered by a hand
    ((-4.6, -6.2), (-4.2, -4.0), (-2.7, -1.5), .27, .42, .5, 0), ((-3.45, -6.2), (-3.50, -5.0), (-3.10, -3.9), .12, .22, -.4, 0), ((-2.1, -6.2), (-2.35, -4.6), (-1.6, -2.9), .21, .36, -.6, 0), ((-1.40, -6.2), (-1.33, -5.2), (-1.5, -4.2), .08, .18, .3, 0),
    ((.1, -6.2), (.25, -4.8), (-.25, -3.3), .19, .38, .6, 0), ((1.9, -6.2), (1.65, -4.2), (2.8, -2.0), .25, .40, -.5, 0), ((2.8, -6.2), (2.95, -5.1), (2.65, -4.1), .10, .20, .4, 0), ((4.2, -6.2), (4.40, -4.5), (3.5, -2.6), .22, .37, .5, 0),
    # sides
    ((-6.4, -3.9), (-4.9, -3.1), (-4.0, -1.6), .15, .30, .5, 0), ((-6.4, -.8), (-4.4, -.35), (-2.7, 1.2), .24, .46, .6, 0), ((-6.4, .8), (-5.0, 1.05), (-4.0, 1.9), .10, .23, -.4, 0), ((-6.4, 2.4), (-4.6, 2.6), (-2.9, 3.6), .19, .36, -.5, 0),
    ((6.4, -1.9), (4.5, -1.45), (2.8, .3), .24, .44, -.6, 0), ((6.4, -.3), (5.1, .0), (4.2, .8), .10, .23, .4, 0), ((6.4, 1.6), (4.7, 1.75), (3.4, 2.7), .17, .34, .5, 0),
    # far side: swags across the corners, short pleats between them
    ((-6.5, 4.0), (-3.9, 4.1), (-3.0, 6.7), .20, .36, -.5, 1), ((-6.4, 5.5), (-5.0, 5.4), (-4.6, 6.7), .13, .26, .4, 1), ((6.5, 3.3), (3.6, 3.8), (2.7, 6.7), .23, .39, .5, 1), ((6.4, 5.0), (4.7, 5.0), (4.2, 6.7), .15, .28, -.4, 1),
    ((-1.8, 6.7), (-1.6, 5.2), (-2.3, 3.4), .19, .36, .5, 0), ((-.3, 6.7), (-.35, 5.7), (.0, 4.6), .10, .22, -.3, 0), ((1.3, 6.7), (1.0, 5.0), (1.8, 3.2), .20, .36, -.5, 0)]

def creases(seed):
    """Thin ones riding on the flanks of the big folds."""
    g = random.Random(seed); o = []
    for a, b, c, h, w, k, arc in FOLDS:
        if g.random() < .42:
            q = g.uniform(.20, .55); a, b, c = map(np.array, (a, b, c)); p = a * (1 - q) ** 2 + 2 * b * q * (1 - q) + c * q ** 2; d = (b - a) * (1 - q) + (c - b) * q; d = d / np.hypot(*d); n = np.array((-d[1], d[0])); f = g.choice((-1, 1)) * w * g.uniform(.8, 1.5); l = g.uniform(1.7, 2.8); z = g.uniform(-.15, .15)
            o.append((p + n * f - d * l * .5, p + n * (f + z * l * .3), p + n * (f + z * l) + d * l * .5, g.uniform(.014, .026), g.uniform(.11, .16), g.choice((-.6, .6)), 2))
    return o

def field(seed=SEED):
    """Heights over SHEET, row 0 at the hem. Every fold is a brush stroke of Gaussians: a crest, a sharper one leaning to one flank, a trough on either side."""
    x0, x1, y0, y1 = SHEET; X, Y = np.linspace(x0, x1, round((x1 - x0) * PX) + 1), np.linspace(y0, y1, round((y1 - y0) * PX) + 1); H = np.zeros((len(Y), len(X))); g = random.Random(seed * 7 + 1)
    def stroke(P, amp, sig):
        ds = np.hypot(*np.gradient(P, axis=0).T)
        for (px, py), a, r, d in zip(P, amp, sig, ds):
            i, j = slice(*np.searchsorted(Y, (py - 3.6 * r, py + 3.6 * r))), slice(*np.searchsorted(X, (px - 3.6 * r, px + 3.6 * r)))
            H[i, j] += a * d / (r * math.sqrt(2 * math.pi)) * np.exp(-.5 * ((Y[i] - py) / r) ** 2)[:, None] * np.exp(-.5 * ((X[j] - px) / r) ** 2)[None]
    for a, b, c, h, w, k, arc in FOLDS + creases(seed):
        a, b, c = [np.array(p, float) for p in (a, b, c)]; q = np.linspace(0, 1, 170); t = q[:, None]; b = 2 * b - (a + c) / 2; P = a * (1 - t) ** 2 + 2 * b * t * (1 - t) + c * t ** 2; T = np.gradient(P, axis=0); T /= np.hypot(*T.T)[:, None]; N = np.stack([-T[:, 1], T[:, 0]], 1)
        P = P + N * (w * (.55 * np.sin(q * g.uniform(4, 7) + g.uniform(0, 6)) + .22 * np.sin(q * g.uniform(9, 14) + g.uniform(0, 6))))[:, None]; s = np.sin(q * math.pi)
        amp = h * (sst(0, 1, 1 - q) ** 1.1 if arc == 0 else 1 - .45 * s if arc == 1 else s ** 2) * (1 + .18 * np.sin(q * g.uniform(5, 9) + g.uniform(0, 6))); r = w * (1 + (.70 * q if arc == 0 else .5 * s if arc == 1 else 0 * q))
        stroke(P, amp * .78, r * .66); stroke(P + N * (k * .62 * r)[:, None], amp * .42, r * .36)
        for f in (-1, 1): stroke(P + N * (f * r * (1.75 - .35 * f * np.sign(k)))[:, None], -amp * (.30 + .10 * f * np.sign(k)), r * .62)
    n = random.Random(seed * 13 + 5); f2 = np.fft.fftfreq(len(Y), 1 / PX)[:, None] ** 2 + np.fft.rfftfreq(len(X), 1 / PX)[None] ** 2; F = np.fft.rfft2(np.array([n.gauss(0, 1) for _ in range(H.size)]).reshape(H.shape)) * np.exp(-f2 * 9); F[0, 0] = 0; w = np.fft.irfft2(F, H.shape)
    return H + .018 * w / w.std()              # a very slow swell, so that the middle is not a dead plane

def look(H, sun=(-.55, .85, .80), gain=.36):
    """Matt shading, far side up."""
    gy, gx = np.gradient(H, 1 / PX); n = np.dstack([-gx, -gy, np.ones_like(H)]); n /= np.linalg.norm(n, axis=-1, keepdims=True); L = np.array(sun) / np.linalg.norm(sun); return np.clip(np.clip(n @ L, 0, 1) / L[2] * gain, 0, 1)[::-1]

if __name__ == '__main__':
    H = field(); np.save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'build', 'props_tex', 'blind_cloth.npy'), H.astype(np.float32)); print('height %.3f..%.3f' % (H.min(), H.max()), H.shape)
    if len(sys.argv) > 1: from PIL import Image; Image.fromarray((look(H) * 255).astype('uint8')).save(sys.argv[1])
