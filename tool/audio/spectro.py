"""Spectrogram sheets for eyeballing.  python spectro.py out.png name [name ...]  [--cols 2] [--from s --to s]"""
import sys

from PIL import Image, ImageDraw

from dsp import *

CM = np.array([[0, 0, 4], [31, 12, 72], [85, 15, 109], [136, 34, 106], [186, 54, 85], [227, 89, 51], [249, 140, 10], [249, 201, 50],
               [252, 255, 164]], float)


def panel(name, W=880, H=330, a=None, b=None, rng_db=84):
    x = mono(ffdecode(os.path.join(OUT, name + ".ogg"), 2))
    if a is not None:
        x = x[ns(a):ns(b)]
    N = len(x)
    img = Image.new("RGB", (W, H), (12, 10, 10))
    d = ImageDraw.Draw(img)
    x0, w, top, h1, h2 = 40, W - 48, 18, 54, H - 18 - 54 - 20
    # waveform
    e = np.array_split(x, w)
    for i, s in enumerate(e):
        if len(s):
            d.line([x0 + i, top + h1 / 2 - s.max() * h1 / 2, x0 + i, top + h1 / 2 - s.min() * h1 / 2], fill=(226, 160, 70))
    # log-frequency spectrogram, long window for lows and short one for highs
    fr = np.geomspace(35, 18000, h2)
    out = np.zeros((h2, w))
    for win, lo, hi in ((4096, 0, 400), (1536, 400, 2200), (512, 2200, 30000)):
        p = np.pad(x, win // 2)
        c = np.linspace(0, N - 1, w).astype(int)
        wd = signal.windows.hann(win)
        S = np.abs(sfft.rfft(p[c[:, None] + np.arange(win)[None]] * wd, axis=1)) / wd.sum() * 2
        f = sfft.rfftfreq(win, 1 / SR)
        k = (fr >= lo) & (fr < hi)
        j = np.interp(fr[k], f, np.arange(len(f)))
        i0 = np.floor(j).astype(int)
        i1 = np.minimum(i0 + 1, len(f) - 1)
        out[k] = np.maximum(S[:, i0], S[:, i1]).T * np.sqrt(np.maximum(fr[k], 100) / 1000)[:, None]
    v = todb(out)
    v = np.clip((v - v.max() + rng_db) / rng_db, 0, 1)[::-1] * (len(CM) - 1)
    lo = np.clip(v.astype(int), 0, len(CM) - 2)
    rgb = CM[lo] + (CM[lo + 1] - CM[lo]) * (v - lo)[..., None]
    y0 = top + h1 + 2
    img.paste(Image.fromarray(rgb.astype(np.uint8)), (x0, y0))
    for q in (50, 100, 200, 500, 1000, 2000, 5000, 10000):
        yy = y0 + h2 - 1 - np.log(q / 35) / np.log(18000 / 35) * (h2 - 1)
        d.line([x0 - 4, yy, x0, yy], fill=(170, 170, 170))
        d.text((2, yy - 6), f"{q // 1000}k" if q >= 1000 else str(q), fill=(170, 170, 170))
    T = N / SR
    st = next(s for s in (.05, .1, .2, .5, 1, 2, 5, 10) if T / s <= 12)
    for k in range(int(T / st) + 1):
        xx = x0 + k * st / T * w
        d.line([xx, y0 + h2, xx, y0 + h2 + 4], fill=(170, 170, 170))
        d.text((xx + 2, y0 + h2 + 3), f"{(a or 0) + k * st:g}", fill=(170, 170, 170))
    d.text((x0, 2), f"{name}   {T:.3f}s   peak {float(todb(np.abs(x).max())):.1f} dB", fill=(240, 230, 210))
    return img


def main(argv):
    opt = {"--cols": 2, "--from": None, "--to": None}
    names, i = [], 0
    while i < len(argv):
        if argv[i] in opt:
            opt[argv[i]] = float(argv[i + 1])
            i += 2
        else:
            names.append(argv[i])
            i += 1
    out, names = names[0], names[1:]
    c = int(opt["--cols"])
    ims = [panel(n, a=opt["--from"], b=opt["--to"], W=880 if c > 1 else 1500) for n in names]
    W, H = ims[0].size
    sh = Image.new("RGB", (W * c, H * -(-len(ims) // c)))
    for k, im in enumerate(ims):
        sh.paste(im, (W * (k % c), H * (k // c)))
    sh.save(out)


if __name__ == "__main__":
    main(sys.argv[1:])
