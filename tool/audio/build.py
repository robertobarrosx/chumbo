"""Builds CHUMBO's audio into assets/audio.

  python build.py              everything (about eight minutes, 4 workers)
  python build.py shot chips   only these
  python check.py              then measure the decoded files

Needs numpy, scipy and ffmpeg (pillow for spectro.py). Without touching the system Python:
  uv run --no-project --managed-python --with numpy --with scipy --with pillow python tool/audio/build.py
"""
import sys
import time
from concurrent.futures import ProcessPoolExecutor

import finale
import music
import music_modes
import sfx
import sfx_modes  # noqa: F401  (these register their sounds)
import sfx_takes  # noqa: F401
import sfx_items  # noqa: F401
import sfx_letters  # noqa: F401
import sfx_house  # noqa: F401
import sfx_cellar  # noqa: F401
import sfx_dawn  # noqa: F401
import sfx_leaf  # noqa: F401
from dsp import *

SFX = sfx.SFX
TRACKS = music.TRACKS | music_modes.TRACKS | finale.TRACKS
# Vorbis quality, 5 unless it says otherwise. The tables would take 23 MB at 5: this spreads the same damage over all of them,
# below the ear's threshold up to 2 kHz and only another hiss for the hiss above 6 kHz
QUALITY = {f"music_{m}_{p}": q for m, q in dict(classic=4, chaos=4, wager=4, quick=3, bluff=3, house=3).items() for p in "abt"} | dict(music_last=4)


def export_like(name, x, o):
    """Another take has to measure like the first one, once decoded. The codec eats some noise and answers in jumps:
    close the loop on loudness, then look around and keep the closest peak."""
    peak, loud = o["first"]
    aim = loud
    for _ in range(4):
        info = export(name, sfx.match(x, peak, aim), o["q"])
        if abs(info["heard"] - loud) < .1:
            break
        aim += loud - info["heard"]
    best = (9.0, 0.0)
    for d in (0, .1, -.1, .2, -.2, .3, -.3, .45, -.45, .6, -.6, .8, -.8, 1.0, -1.1, 1.2, 1.4, 1.7, 2.0, 2.3, 2.6, None):
        info = export(name, sfx.match(x, peak + (best[1] if d is None else d), aim), o["q"])
        miss = abs(info["peak"] - peak)
        if miss < .2 or d is None:
            return info
        best = min(best, (miss, d))


def render(name):
    t0 = time.time()
    if name in SFX:
        fn, o = SFX[name]
        x = sfx.master(name, fn(rng(name)))
        if o["loop"]:                                            # start on the quietest pair of samples near the seam
            x = np.atleast_2d(x)
            m = o["seam"]
            i = int(np.argmin(np.abs(x[:, :m]).sum(0) + np.abs(np.roll(x, 1, -1)[:, :m]).sum(0)))
            x = np.roll(x, -i, -1)
        info = export_like(name, x, o) if "like" in o else export(name, x, o["q"])
    else:
        x = TRACKS[name](rng(name))
        info = export(name, x, QUALITY.get(name, 5))
    info["fast"] = float(lfast(x))
    info["sec"] = time.time() - t0
    return info


def main(names):
    names = names or list(TRACKS) + list(SFX)                    # long jobs first
    failed = []
    with ProcessPoolExecutor(min(4, len(names))) as ex:
        jobs = {n: ex.submit(render, n) for n in names}
        for n, job in jobs.items():
            if job.exception():
                failed.append(n)
                print(f"{n:14s} FAILED {job.exception()!r}", flush=True)
                continue
            i = job.result()
            print(f"{n:14s} {'stereo' if i['ch'] == 2 else 'mono  '} {i['n'] / SR:7.3f}s  peak {i['peak']:6.1f}  loudest {i['fast']:6.1f}  "
                  f"{i['kb']:7.1f} KB  ({i['sec']:.1f}s)", flush=True)
    return failed


if __name__ == "__main__":
    bad = main(sys.argv[1:])
    sys.exit("failed: " + " ".join(bad) if bad else 0)
