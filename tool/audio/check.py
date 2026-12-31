"""Measures the DECODED .ogg files.  python check.py [name | table ...]   exit code 1 if any rule fails.

A table (classic, quick, chaos, wager, bluff, house) stands for its three parts, alone and together."""
import re
import struct
import sys
from concurrent.futures import ProcessPoolExecutor

from dsp import *
from dsp import _kfilt


def dart(name):
    """A map of numbers of lib/audio/audio.dart: what the engine does to a file is part of how loud it is."""
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "lib", "audio", "audio.dart"), encoding="utf-8") as f:
        s = f.read()
    s = s[s.index(f"static const {name} = "):]
    return {k: float(v) for k, v in re.findall(r"'(\w+)': ([\d.]+)", s[: s.index("};")])}


GUNS = "shot shot_sawed shot_last".split()
DUEL = """click_empty rack_back rack_fwd shell_insert shell_drop shells_reveal gun_lift gun_down aim_swing
heartbeat tension_riser ear_ring candle_out candle_lit item_pick item_deal use_magnifier use_aspirin pill_rattle use_pliers use_saw
use_cuffs use_coin good bad turn_change round_start round_win match_win match_last breath_last
peek_open ritual_hold draw_signal spin_ring""".split()
MODES = """fuse_lit fuse_loop fuse_snap whip bottle_spin shell_swap word_slam stamp fear_blow law_card wax_seal table_creak
lure chips counter cloth capsule""".split()
UI = "ui_tap ui_back ui_press ui_tick ui_bolt ui_card ui_burn ui_chain ui_blocked ui_shutter".split()
ITEMS = """use_sticks sticks_wait sticks_show sticks_win use_rope rope_creak rope_go rope_tug_1 rope_tug_2 rope_tug_3 rope_slip rope_snap rope_break
use_blindfold blind_hush blind_open knock_1 knock_2 knock_3""".split()
LETTERS = """drawer_knock drawer_open drawer_shut wax_tick wax_break paper_open paper_unfold paper_turn pen_write pen_sign gift
vest_up vest_hit vest_drop vest_fall tack pencil_1 pencil_2 pencil_3 letter_fold""".split()
HOUSE = """house_breath house_beat_1 house_beat_2 house_beat_3 house_open blue_out blue_lit blue_row cup_break pair_win house_win
use_watch watch_go watch_tick watch_run watch_stop""".split()
CELLAR = "shh house_hears well_open well_step well_close ghost_tap".split()
DAWN = "dawn_hush dawn_climb dawn_burst cord_falls cord_creak slat_1 slat_2 slat_3 slat_4 blind_up dawn_bed dawn_shut".split()
LEAF = "leaf_lift leaf_tear stamp_house pencil_ten".split()
# one music for each table: seconds in one bar (the engine changes parts at a barline) and bars in one lap
TABLES = dict(classic=(157500, 18), quick=(66150, 40), chaos=(253000, 12), wager=(112000, 28), bluff=(211680, 12), house=(132300, 24))
MODE_MUSIC = [f"music_{m}_{p}" for m in TABLES for p in "abt"]
MUSIC = ["music_menu", "amb_room", "music_last"] + MODE_MUSIC
FADER = dict(a=.41, b=.41, t=.54)                                                    # as lib/audio/audio.dart has them, the last one at full tension
CALM = .35                                                                           # and how much of a and b full tension takes away
HEARTS = (.42, .51, .60)                                                             # lib/stage/choreography.dart, holdAim: three hearts over a riser at .9
TRIM, MOST = dart("_trim"), dart("_most")
# The crowded ways to a trigger, as lib/stage plays them: seconds of held breath, and then what sounds before the blast, how many seconds before it,
# its volume and its rate. Taken from whole matches of the bots, the worst ones they found
WAYS = dict(
    pull=(.14, "click_empty 1.91 1.1 1.07, rack_back 1.6, rack_fwd 1.44, shell_drop 1.11 .8, fuse_lit 1.07 .7, tension_riser 1.06 .9 1.56, heartbeat .94 .42, heartbeat .63 .51 1.08, heartbeat .33 .6 1.16"),
    payback=(.35, "spin_ring 1.9 1 .48, click_empty .89 .4 1.1, rack_fwd .89 .46 1.3, click_empty .71 .4 1.16, rack_fwd .71 .46 1.3, click_empty .53 .4 1.22, rack_fwd .53 .46 1.3, shell_drop .4 .8, shell_drop .22 .8"),
    house=(.12, "house_beat_3 2.11, shell_insert .92, rack_back .82, rack_fwd .63, aim_swing .54"),
    again=(.33, "click_empty 2.02 1.1, vest_fall 1.71, shell_insert 1.03, rack_back .93, rack_fwd .74, aim_swing .66, shell_drop .34 .8"),
    cuffed=(.41, "use_cuffs 2.49, turn_change 2.49 .8, spin_ring 2.49 .8, gun_down 2.44 .5, shell_drop 2.3 .8, knock 2.07 1.15, aim_swing 1.32 .8, heartbeat 1.21 .42, heartbeat .9 .51 1.08, heartbeat .6 .6 1.16"),
    hurried=(.34, "rack_back 2.52, rack_fwd 2.33, turn_change 2.12 .8, spin_ring 2.12 .8, gun_down 2.08 .5, shell_drop 1.93 .8, fuse_lit 1.71 .7, knock 1.7 1.15, aim_swing 1.26 .8, heartbeat 1.14 .42, heartbeat .83 .51 1.08, heartbeat .53 .6 1.16"),
    fuse=(.11, "fuse_snap .64, whip .64"),
    whipped=(.11, "rack_back 1.04, rack_fwd .86, whip .64, gun_down .6 .5, shell_drop .46 .8"),
    draw=(.42, "draw_signal 2.17 1.1, ritual_hold 1.96 .7, aim_swing 1.33 .8, heartbeat 1.22 .42, heartbeat .91 .51 1.08, heartbeat .61 .6 1.16"))
LEAD = dict(house=0)                                                                 # samples before the first downbeat, 1200 for the others
# other takes, and the first one each of them must match in length, peak, loudness and moments
TAKES = {f"{of}_{k}": of for of, n in dict(shot=3, shot_sawed=2, click_empty=3, rack_back=3, rack_fwd=3, shell_insert=3, heartbeat=2, candle_out=3, watch_tick=3, rope_slip=3).items()
         for k in range(2, n + 1)}
SFX = GUNS + DUEL + MODES + UI + ITEMS + LETTERS + HOUSE + CELLAR + DAWN + LEAF + list(TAKES)
LOOPS = set(MUSIC) | {"ritual_hold", "fuse_loop", "sticks_wait", "rope_creak", "blind_hush", "pen_write", "dawn_bed", "cord_creak"}
SAMPLES = dict(music_menu=2116800, amb_room=882000, music_last=2963520, pen_write=529200, **{f"music_{m}_{p}": b * n for m, (b, n) in TABLES.items() for p in "abt"}, bottle_spin=88200, fuse_loop=88200,
               ritual_hold=88200, sticks_wait=88200, rope_creak=88200, blind_hush=88200,
               use_sticks=35280, sticks_show=77175, sticks_win=35280, use_rope=52920, rope_tug_1=5292, rope_tug_2=5292, rope_tug_3=5292,
               rope_snap=30870, rope_break=30870, use_blindfold=48510, blind_open=55125, knock_1=15435, knock_2=15435, knock_3=15435,
               house_breath=132300, use_aspirin=57330, pill_rattle=12348, vest_up=27342, vest_hit=52920, vest_drop=22050, vest_fall=44100, tack=14994,
               shh=41895, house_hears=57330, well_open=101430, well_step=50715, well_close=59535, ghost_tap=6615,
               dawn_hush=24696, dawn_climb=216090, dawn_burst=246960, dawn_bed=1587600, dawn_shut=49392, leaf_lift=10584, leaf_tear=26460, stamp_house=29106, pencil_ten=76734,
               cord_falls=39690, cord_creak=88200, slat_1=3881, slat_2=3881, slat_3=3881, slat_4=3881, blind_up=194040, pencil_1=2911, pencil_2=3528, pencil_3=3969, letter_fold=40572)
LOUD = {f"music_{m}_{p}": (-16.5, -4.0) if p == "t" else (-18.5, -4.5) for m in TABLES for p in "abt"}      # LUFS, and the peak nobody goes over
# moments the animations wait for, seconds: something has to start there, within 6 ms
CUES = dict(click_empty=[.0075], rack_back=[.100], rack_fwd=[.090], shell_insert=[.118, .158], heartbeat=[.292],
            use_sticks=[.430, .560, .605, .650, .695], sticks_show=[.600, 1.200], use_rope=[.850], rope_snap=[.050, .250], rope_break=[.050, .250],
            use_blindfold=[.860], blind_open=[.230],
            drawer_open=[.100, .520], drawer_shut=[.500], wax_break=[.440, .500], paper_open=[.150], paper_unfold=[.200, .420], paper_turn=[.430],
            gift=[.690], use_aspirin=[.460, .740], vest_up=[.150, .300, .420], vest_hit=[.045], vest_fall=[.109, .218, .948],
            house_open=[.100], blue_lit=[.100], use_watch=[.250, .660],
            house_hears=[.660], well_open=[1.300], well_step=[.075], well_close=[.800],
            dawn_climb=[.700, 1.320, 1.860, 2.320, 2.720, 3.060, 3.340], dawn_burst=[.600], cord_falls=[.360, .430], letter_fold=[.170, .390], dawn_shut=[.500, .587, .742], leaf_lift=[.105], leaf_tear=[.335],
            pencil_ten=[.140, .280, .430, .860, 1.010, 1.150, 1.290])
CUES |= {k: CUES[of] for k, of in TAKES.items() if of in CUES}
SLACK = dict(rack_back=.014, rack_fwd=.014)                                          # their first steel touches 13 ms before the big one


def samples(path):
    """Length as the game's decoder sees it: the position written on the last Ogg page. (ffmpeg drops 128 samples from very short files.)"""
    b = open(path, "rb").read()
    return struct.unpack("<q", b[b.rfind(b"OggS") + 6:][:8])[0]


def moment(x, at, reach=.014):
    """Where, near `at`, the sound rises the most: (seconds, rise in dB)."""
    k = 44
    y = (hp(np.atleast_2d(x), 250, 2) ** 2).sum(0)
    e = np.add.reduceat(y, np.arange(0, len(y), k))[: len(y) // k] + 1e-12           # steps of nearly 1 ms: eight seconds in, that is not 1 ms any more
    best = (0.0, -99.0)
    for i in range(max(8, int((at - reach) * SR / k)), min(len(e) - 5, int((at + reach) * SR / k) + 1)):
        rise = 10 * np.log10(e[i:i + 5].mean() / e[i - 8:i].mean())
        if rise > best[1]:
            best = (i * k / SR, float(rise))
    return best


def probe(path):
    s = subprocess.run(["ffmpeg", "-hide_banner", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"],
                       capture_output=True, text=True, encoding="utf-8", errors="replace").stderr
    m = re.search(r"Audio: (\w+).*?(\d+) Hz, (\w+)", s)
    tail = s[s.rfind("Summary:"):]
    I = float(re.search(r"I:\s+(-?[\d.]+|nan|-inf)", tail).group(1))
    M = max([float(v) for v in re.findall(r"M:\s*(-?[\d.]+)", s)] or [-99])
    tp = re.search(r"Peak:\s+(-?[\d.]+)", tail)
    return m.group(1), int(m.group(2)), 2 if m.group(3) == "stereo" else 1, I, M, float(tp.group(1)) if tp else -99


def codec_error(name, x):
    """Decoded minus source around the loop point (5 ms each side), against the same error everywhere else.
    A codec that treats the file edges badly shows up here even when the music hides it."""
    wav = os.path.join(TMP, name + ".wav")
    if not os.path.exists(wav):
        return None
    src = wavfile.read(wav)[1].T.astype(float)
    src = np.atleast_2d(src)
    if src.shape != x.shape:
        return None
    e = ((x - src) ** 2).sum(0)
    k = ns(.005)
    edge = max(e[:k].mean(), e[-k:].mean())
    rest = e[k:-k][: (len(e) - 2 * k) // k * k].reshape(-1, k).mean(1)
    return 10 * np.log10(edge / (np.percentile(rest, 99) + 1e-15))


def seam(x):
    """Click detector at the loop point: high-passed energy in 3 ms at the seam vs every other 3 ms window."""
    w = np.concatenate([x[:, -SR:], x[:, :SR]], -1)
    k = ns(.003)
    hw = (hp(w, 3000, 4) ** 2).sum(0)
    here = hw[SR - k // 2:SR + k // 2].mean()
    near = np.concatenate([hw[SR // 2:SR - k], hw[SR + k:SR * 3 // 2]])
    m = len(near) // k
    loc = near[:m * k].reshape(m, k).mean(1)
    jump = np.abs(x[:, 0] - x[:, -1]).max()
    step = np.abs(np.diff(w, axis=-1))
    return dict(jump=todb(jump), pct=float((loc < here).mean() * 100), hf=10 * np.log10((here + 1e-15) / (np.median(loc) + 1e-15)),
                step=todb(np.percentile(step, 99.5)))


def check(name):
    path = os.path.join(OUT, name + ".ogg")
    if not os.path.exists(path):
        return dict(name=name, fail=["MISSING"])
    codec, sr, ch, I, M, tp = probe(path)
    x = ffdecode(path, ch)
    N = x.shape[-1]
    n = samples(path)
    pk = np.abs(x).max()
    m = mono(x)
    P = np.abs(sfft.rfft(m)) ** 2
    f = sfft.rfftfreq(N, 1 / SR)
    env = np.abs(x).max(0)
    lead = np.argmax(env > pk * db(-40)) / SR * 1000
    head = np.argmax(env > pk * db(-14)) / SR * 1000
    ph = hp(x, 380, 3)                                       # what a small phone speaker keeps
    L = lfast(x)
    d = dict(name=name, dur=n / SR, n=n, ch=ch, peak=float(todb(pk)), tp=tp, rms=float(todb(np.sqrt((x ** 2).mean()))),
             I=I, M=M, fast=float(L), phone=float(lfast(ph) - L), cent=float((f * P).sum() / P.sum()),
             lead=lead, head=head, dc=float(todb(np.abs(x.mean(-1)).max())), first=float(todb(np.abs(x[:, 0]).max())),
             last=float(todb(np.abs(x[:, -8:]).max())), mono=float(lfast(m) - L) if ch == 2 else 0.0, kb=os.path.getsize(path) / 1024)
    fail = []
    if codec != "vorbis" or sr != SR:
        fail.append(f"format {codec} {sr}")
    if d["peak"] > -1.0:
        fail.append("peak")
    if d["dc"] > -55:
        fail.append("dc")
    if d["mono"] < -4:
        fail.append("mono-cancel")
    if name in LOOPS:
        s = seam(x)
        s["codec"] = codec_error(name, x)
        d["seam"] = s
        if s["jump"] > max(s["step"], -60) + 3 or (s["pct"] > 99.5 and s["hf"] > 9):
            fail.append("seam")
    else:
        if lead > 5:
            fail.append("leading silence")
        if d["last"] > -50:
            fail.append("end click")
    if n != SAMPLES.get(name, n):
        fail.append(f"{n} samples, wanted {SAMPLES[name]}")
    if name in LOUD:
        aim, top = LOUD[name]
        if abs(I - aim) > .6:
            fail.append(f"{I:.1f} LUFS, wanted {aim}")
        if d["peak"] > top:
            fail.append(f"peak over {top}")
    d["cues"] = [(at,) + moment(x, at) for at in CUES.get(name, ())]
    for at, got, rise in d["cues"]:
        if abs(got - at) > SLACK.get(TAKES.get(name, name), .006) or rise < 3:
            fail.append(f"nothing starts at {at}")
    d["fail"] = fail
    return d


def turning(old, new, bar):
    """The engine's change of parts: a straight cross-fade of nine tenths of a bar at every barline. Loudness of that bar
    against the louder of the two parts in it: (worst dip, worst swell) in dB."""
    k = int(bar * .9)
    up = np.minimum(np.arange(bar) / k, 1)
    out = []
    for i in range(old.shape[-1] // bar):
        s = slice(i * bar, (i + 1) * bar)
        e = lambda x: 10 * np.log10((x ** 2).sum(0).mean() + 1e-12)
        out.append(e(old[:, s] * (1 - up) + new[:, s] * up) - max(e(old[:, s]), e(new[:, s])))
    return min(out), max(out)


def table(m):
    """A whole table: three parts of one length, together at the engine's faders."""
    P = {p: os.path.join(OUT, f"music_{m}_{p}.ogg") for p in "abt"}
    if not all(os.path.exists(f) for f in P.values()):
        return m, ["a part is missing"], ""
    n = {p: samples(f) for p, f in P.items()}
    x = {p: ffdecode(f, 2) for p, f in P.items()}
    fail, bar = [], TABLES[m][0]
    if len(set(n.values())) != 1 or len({v.shape for v in x.values()}) != 1:
        return m, [f"lengths differ: {n}"], ""
    pk = lambda v: float(todb(np.abs(v).max()))
    said = [f"bar {bar / SR:.9f} s, {TABLES[m][1]} bars, three times {n['a']} samples"]
    for p in "ab":
        full = x[p] * FADER[p] + x["t"] * FADER["t"]                                 # worse than the engine ever is: nothing taken away
        last = x[p] * FADER[p] * (1 - CALM) + x["t"] * FADER["t"]
        narrow = lfast(mono(last)) - lfast(last)
        said.append(f"{p}+t peak {pk(full):.1f} dBFS (last candle {pk(last):.1f}, {lufs(last):.1f} LUFS, mono {narrow:+.1f} dB; calm {lufs(x[p] * FADER[p]):.1f} LUFS)")
        if pk(full) > -1:
            fail.append(f"{p}+t clips")
        if narrow < -4:
            fail.append(f"{p}+t cancels in mono")
    k = {p: _kfilt(np.roll(v, -LEAD.get(m, 1200), -1)) for p, v in x.items()}
    for p, q in ("ab", "ba"):
        lo, hi = turning(k[p], k[q], bar)
        said.append(f"{p}->{q} {lo:+.1f}..{hi:+.1f} dB")
        if lo < -6 or hi > 1.5:
            fail.append(f"{p}->{q} jumps")
    c = np.corrcoef(mono(x["a"]), mono(x["b"]))[0, 1]
    said.append(f"a and b share {max(c, 0) * 100:.0f}% of the wave")
    if c > .35:
        fail.append("a and b are the same piece")
    return m, fail, "; ".join(said)


@functools.lru_cache(maxsize=64)
def asset(n):
    with open(os.path.join(OUT, n + ".ogg"), "rb") as f:
        ch = f.read(64)[39]
    return stereo(ffdecode(os.path.join(OUT, n + ".ogg"), ch))                       # ffmpeg would take 3 dB off a mono file it had to spread


def at_rate(x, q):
    return np.stack([np.interp(np.arange(int(x.shape[-1] / q)) * q, np.arange(x.shape[-1]), c) for c in x])


def loudest(x):
    """The loudest tenth of a second, K-weighted, of what one speaker makes of it."""
    c = np.concatenate([[0], np.cumsum(_kfilt(x).mean(0) ** 2)])
    return 10 * np.log10((c[ns(.1):] - c[:-ns(.1)]).max() + 1e-12)


def way():
    """How far every gun stands above what the scenes play in the two and a half seconds before it: the loudest tenth of a second of the one
    against that of the other. Every way to the trigger with every take of its sounds, and the engine's own ceilings; worst first."""
    guns, out = GUNS + [k for k, of in TAKES.items() if of in GUNS], []
    top = {g: loudest(asset(g)[:, : ns(.5)]) + float(todb(TRIM.get(g, 1))) for g in guns}
    for name, (breath, sounds) in WAYS.items():
        for n in range(3):
            y = np.zeros((2, ns(2.6)))
            for of, at, *how in (q.split() for q in sounds.split(", ")):
                t, vol, rate = float(at), *(float(v) for v in [*how, 1, 1][:2])
                k = ([of] + [k for k, v in TAKES.items() if v == of] + [f"{of}_{i}" for i in (1, 2, 3)] * (of == "knock"))[1 * (of == "knock"):]
                k = k[n % len(k)]
                x = at_rate(asset(k), rate) * min(vol, MOST.get(of, vol)) * TRIM.get(k, 1)
                add(y, x * (.12 if t < breath else np.interp(np.arange(x.shape[-1]) / SR - t, [-breath, .04 - breath], [1, 0])), 2.6 - t)
            before = loudest(y[:, ns(.1): ns(2.52)])
            out += [(top[g] - before, g, name) for g in guns]
    return sorted(out)


def aim():
    """The last second before the trigger answers, as the game mixes it, under every blast it may have. The loudest tenth of a second of
    each, K-weighted: how far the shot stands above everything before it, in dB, worst first."""
    hold, out = .9, []
    for h in [k for k in ["heartbeat", *TAKES] if TAKES.get(k, k) == "heartbeat"]:
        y = np.zeros((2, ns(hold + .1)))
        add(y, asset("music_classic_a")[:, ns(6):ns(7)], 0, .10)
        add(y, asset("amb_room")[:, ns(3):ns(4)], 0, .35)
        add(y, fade(at_rate(asset("tension_riser"), 1.4 / hold)[:, : ns(hold + .03)], 0, 30), 0, .9)
        for i, v in enumerate(HEARTS):
            add(y, at_rate(asset(h), 1 + .08 * i), (.12 + .34 * i) * hold, v)
        before = loudest(y)
        out += [(loudest(asset(s)[:, : ns(.5)]) + float(todb(TRIM.get(s, 1))) - before, s, h) for s in GUNS + [k for k, of in TAKES.items() if of in GUNS]]
    return sorted(out)


def saved():
    """The vest under every gun, started with it: what is left to hear once the blast lets go is iron, and the ball that whistles off it. Thirds of
    an octave from 630 Hz to 8 kHz, from .15 to .30 s and from .30 to .50: how far the vest stands above the gun and the ringing ears in its third
    best one, dB, and the peak of all three together in the middle of the pan. Worst gun first."""
    def thirds(x, a, b):
        P = (np.abs(sfft.rfft(x[:, ns(a):ns(b)] * np.hanning(ns(b) - ns(a)))) ** 2).sum(0)
        f = np.arange(len(P)) / (b - a)
        return np.array([10 * np.log10(P[(f >= c * 2 ** (-1 / 6)) & (f < c * 2 ** (1 / 6))].sum() + 1e-12) for c in 630 * 2 ** (np.arange(12) / 3)])

    vest, ears, out = asset("vest_hit"), asset("ear_ring"), []
    for s in GUNS[:2] + [k for k, of in TAKES.items() if of in GUNS]:
        y = np.zeros((2, ns(1.5)))
        add(y, asset(s)[:, : ns(1.5)], 0, TRIM.get(s, 1))
        add(y, ears[:, : ns(1.5)], 0, .5)
        over = min(np.sort(thirds(vest, a, b) - thirds(y, a, b))[-3] for a, b in ((.15, .30), (.30, .50)))
        add(y, vest)
        out.append((float(over), s, float(todb(np.abs(y).max() * .7071))))
    return sorted(out)


def dawn():
    """The end of the night, as lib/stage/scenes_dawn.dart plays it and at the times it says, out of a shot that was still ringing, and the blind jerked
    open as soon as its cord lies there. How loud the nothing is that comes before the leather opens; how much each step rises out of the one before it,
    and how far from its light; the same for the two ends of the cord, that land in what is left of the burst, and for every slat over the cord that
    runs; how far the burst stands above anything else a match against the house has in it; and the peak of it all in the middle of the pan."""
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "lib", "stage", "scenes_dawn.dart"), encoding="utf-8") as f:
        s = f.read()
    s = s[s.index("static const opens"):]
    at = {k: [float(q) for q in re.findall(r"[\d.]+", v)] for k, v in re.findall(r"(\w+) = (\[[^\]]*\]|[\d.]+)", s[: s.index(";")])}
    pre, y = 1.5, np.zeros((2, ns(14)))
    lies = at["falls"][0] + .55                                                      # lib/stage/sun_cord.dart: from then on, and in no less than 1 / 1.2 s
    turns = [lies + n / 13 / 1.2 for n in range(1, 14)]
    of = lambda n, vol=1.0: asset(n) * min(vol, MOST.get(n, vol)) * TRIM.get(n, 1)
    add(y, of("shot"), 0)
    add(y, asset("ear_ring"), 0, .5)
    y *= np.clip(1 - (tt(y.shape[-1]) - pre) / .3, 0, 1)                             # what the engine does to them: see _nightOver
    for n, t, vol in (("dawn_hush", 0, 1), ("well_open", at["opens"][0], .6), ("dawn_climb", at["notes"][0], 1), ("dawn_burst", at["bursts"][0], 1), ("gun_down", at["bursts"][0] + .48, .6),
                      ("cord_falls", at["falls"][0], 1), *((f"slat_{1 + n % 4}", t, .5 + .3 * (n + 1) / 13) for n, t in enumerate(turns)), ("blind_up", turns[-1], 1)):
        add(y, of(n, vol), pre + t)
    add(y, asset("cord_creak")[:, : ns(turns[-1] - lies)], pre + lies)
    street, t = asset("dawn_bed"), at["snaps"][0]
    add(y, street * np.interp(tt(street.shape[-1]), [0, turns[-1] - t, turns[-1] - t + 1.2], [0, .34 * (turns[-1] - t) / 2.4, .8]), pre + t)
    k = _kfilt(y[:, ns(pre + .52): ns(pre + at["opens"][0] - .01)])
    nothing = -.691 + 10 * np.log10((k ** 2).sum(0).mean() + 1e-12)
    rises = lambda ts: [(got - pre - t, rise) for t, (got, rise) in ((t, moment(y, pre + t)) for t in ts)]
    steps, ends, slats = rises(at["notes"][1:]), rises([at["falls"][0] + q for q in CUES["cord_falls"]]), rises(turns[:-1])
    burst = lfast(asset("dawn_burst"))
    match = max((float(lfast(of(n, v))), n) for v, ks in ((1, HOUSE + CELLAR + "shell_insert shells_reveal rack_back rack_fwd gun_lift gun_down aim_swing click_empty good bad candle_lit blind_up".split()),
                                                          (.8, "round_start round_win turn_change".split())) for n in ks)
    return nothing, steps, ends, slats, burst, match, float(todb(np.abs(y[:, ns(pre):]).max() * .7071))


def main(names):
    full = not names
    names = [k for n in names for k in ([f"music_{n}_{p}" for p in "abt"] if n in TABLES else [n])]
    names = names or SFX + MUSIC
    with ProcessPoolExecutor(4) as ex:
        rows = list(ex.map(check, names))
    print(f"{'file':14s} ch   dur    peak   tpk    rms   LUFS-I  M-max  fast  phone  mono  centr  lead  atk   DC     KB")
    bad = 0
    for d in rows:
        if "dur" in d:
            print(f"{d['name']:14s} {d['ch']} {d['dur']:7.3f} {d['peak']:6.1f} {d['tp']:6.1f} {d['rms']:6.1f} {d['I']:7.1f} {d['M']:6.1f} "
                  f"{d['fast']:6.1f} {d['phone']:5.1f} {d['mono']:5.1f} {d['cent']:6.0f} {d['lead']:5.1f} {d['head']:5.1f} {d['dc']:6.0f} {d['kb']:6.1f}"
                  + ("   FAIL " + ", ".join(d["fail"]) if d["fail"] else ""))
        else:
            print(f"{d['name']:14s} {d['fail']}")
        bad += bool(d["fail"])
    for d in rows:
        if "seam" in d:
            s = d["seam"]
            print(f"seam {d['name']:14s} jump {s['jump']:6.1f} dB (normal step p99.5 {s['step']:6.1f})  HF at seam {s['hf']:+5.1f} dB vs median, "
                  f"percentile {s['pct']:.0f}   samples {d['n']}"
                  + (f"   codec error at the edge {s['codec']:+.1f} dB vs p99 inside" if s["codec"] is not None else ""))
    for d in rows:
        if d.get("cues"):
            print(f"moments {d['name']:14s} " + "  ".join(f"{at:.4g} -> {got:.3f} (+{rise:.0f} dB)" for at, got, rise in d["cues"]))
    R = {d["name"]: d for d in rows if "dur" in d}
    for k, of in TAKES.items():
        if k in R and of in R:
            a, b = R[k], R[of]
            ok = a["n"] == b["n"] and abs(a["peak"] - b["peak"]) < .5 and abs(a["fast"] - b["fast"]) < .5
            whole = a["I"] - b["I"]                              # as loud at its loudest, and dying away as fast
            ok &= abs(whole) < 1.5
            print(f"take {k:15s} length {'same' if a['n'] == b['n'] else 'DIFFERENT'}  peak {a['peak'] - b['peak']:+.1f} dB  loudness {a['fast'] - b['fast']:+.1f} dB  whole {whole:+.1f} dB" + ("" if ok else "   FAIL"))
            bad += not ok
    with ProcessPoolExecutor(4) as ex:
        for m, fail, said in ex.map(table, [m for m in TABLES if all(f"music_{m}_{p}" in names for p in "abt")]):
            print(f"table {m:8s} {said}" + ("   FAIL " + ", ".join(fail) if fail else "   ok"))
            bad += bool(fail)
    if full:
        tier = lambda ks: sorted((d["fast"], k) for k, d in R.items() if k in ks)
        guns = tier(GUNS + [k for k, of in TAKES.items() if of in GUNS])
        rest, ui = tier(DUEL + MODES + ITEMS + LETTERS + HOUSE + DAWN + LEAF + [k for k, of in TAKES.items() if of not in GUNS]), tier(UI)
        gap = aim()
        print(f"the shot over the last second of the aim: {gap[0][0]:.1f} dB at worst ({gap[0][1]} after {gap[0][2]}), {np.mean([g[0] for g in gap]):.1f} dB on average")
        bad += gap[0][0] < 9
        ways = way()
        worst = {}
        for d, g, w in ways:
            worst.setdefault(w, (d, g))
        print("the shot over the two and a half seconds before it: " + ", ".join(f"{w} {d:.1f} dB ({g})" for w, (d, g) in worst.items()))
        bad += ways[0][0] < 9
        vest = saved()
        print(f"the vest over the shot it stops: {vest[0][0]:.1f} dB at worst ({vest[0][1]}), {np.mean([v[0] for v in vest]):.1f} dB on average, together {max(v[2] for v in vest):.1f} dBFS")
        bad += vest[0][0] < 3 or max(v[2] for v in vest) > -1
        nothing, steps, ends, slats, burst, match, peak = dawn()
        print(f"the end of the night: {nothing:.0f} dB of nothing, steps rise " + " ".join(f"{q:.0f}" for _, q in steps) + f" dB, within {max(abs(q) for q, _ in steps) * 1000:.0f} ms of their light, "
              f"the burst {burst - match[0]:.1f} dB over anything in that match ({match[1]}) and {guns[0][0] - burst:.1f} under any gun, peak {peak:.1f} dBFS")
        bad += nothing > -70 or min(q for _, q in steps) < 3 or max(abs(q) for q, _ in steps) > .010 or burst < match[0] + 3 or peak > -1
        four = [R[f"slat_{k}"]["fast"] for k in range(1, 5)]
        print(f"the blind: both ends of the cord land {min(q for _, q in ends):.0f} dB over what is left of the burst, within {max(abs(q) for q, _ in ends) * 1000:.0f} ms of the wood; as fast as it goes "
              f"no slat rises less than {min(q for _, q in slats):.0f} dB, and the four are within {max(four) - min(four):.1f} dB of each other; it opens {burst - R['blind_up']['fast']:.1f} dB under the burst")
        bad += min(q for _, q in ends + slats) < 3 or max(abs(q) for q, _ in ends) > .006 or max(four) - min(four) > 1
        print(f"quietest gunshot {guns[0][1]} {guns[0][0]:.1f} | loudest other {rest[-1][1]} {rest[-1][0]:.1f} | "
              f"loudest interface {ui[-1][1]} {ui[-1][0]:.1f}, quietest {ui[0][1]} {ui[0][0]:.1f}")
        bad += guns[0][0] < rest[-1][0] + 3
        bad += ui[-1][0] > np.median([v for v, _ in rest]) - 3
        tot = sum(d["kb"] for d in R.values())
        extra = sorted({p[:-4] for p in os.listdir(OUT) if p.endswith('.ogg')} - set(SFX + MUSIC))
        five = sum(R[n]["kb"] for n in MODE_MUSIC if n in R)
        print(f"total {tot / 1024:.2f} MB in {len(R)}/{len(SFX + MUSIC)} files, music of the tables {five / 1024:.2f} MB" + (f"  unexpected: {extra}" if extra else ""))
        bad += five > 17 * 1024
        bad += tot > 22.5 * 1024
    print("ALL RULES PASS" if not bad else f"{bad} PROBLEM(S)")
    return bad


if __name__ == "__main__":
    sys.exit(1 if main(sys.argv[1:]) else 0)
