"""Draws and counts what a run with sound_probe.luau wrote down. python lab/sound_chart.py lab/out/NAME"""
import collections, os, re, sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

CH = {"cabin": "#c9762c", "out": "#2d6fb0", "roof": "#6a8f3c", "flat": "#8a4fa0", "music": "#b03a55", "mix": "#222222"}


def db(x):
    return 20 * np.log10(np.maximum(x, 1e-5))


def read(out):
    rows, shots, scenes, other = [], [], [], []
    last = 0.0
    for line in open(os.path.join(out, "the-bus-game", "output.log"), encoding="utf8", errors="replace"):
        m = re.search(r"LAB_LOG ([\d.]+) (\w+) ?(.*)", line)
        if not m:
            continue
        what, rest = m.group(2), m.group(3).strip()
        if what == "SND":
            parts = rest.split()
            t, name, loud, ch = parts[:4]
            last = float(t)
            if len(parts) >= 8:
                shots.append((last, name, float(loud), ch, float(parts[4]), int(parts[5]), parts[6], float(parts[7])))
            else:
                shots.append((last, name, float(loud), ch))
        elif what == "MET":
            head, _, beds = rest.partition("BEDS")
            bits = head.split()
            r = {"t": float(bits[0]), "beds": {}}
            last = r["t"]
            for b in bits[1:]:
                k, _, v = b.partition("=")
                if "/" in v:
                    a, c = v.split("/")
                    r[k], r[k + "_peak"] = float(a), float(c)
                elif k == "phase":
                    r[k] = v
                else:
                    r[k + ("_ear" if k in CH else "")] = float(v)
            for b in beds.split():
                n, v, at, loops = b.split(":")
                r["beds"][n] = (float(v), float(at), int(loops))
            rows.append(r)
        elif what == "SCENE":
            scenes.append((last, rest))
        elif what in ("MISSING", "COST", "PLAYED", "NEVER", "SOUND", "RESULT", "BEAT"):
            other.append((last, what, rest))
    return rows, shots, scenes, other


def main(out):
    rows, shots, scenes, other = read(out)
    if not rows:
        print("nothing was written down; look at", os.path.join(out, "play.txt"))
        return
    t = np.array([r["t"] for r in rows])
    names = sorted({n for r in rows for n in r["beds"]})
    fig, ax = plt.subplots(4, 1, figsize=(max(18, t[-1] / 9), 17), sharex=True, gridspec_kw={"height_ratios": [2.4, 2.2, 3.4, 1.3]})
    for k, c in CH.items():
        ax[0].plot(t, db(np.array([r.get(k, 0) for r in rows])), color=c, lw=1.6 if k == "mix" else 1.1, label=k)
    ax[0].set_ylim(-75, 0); ax[0].set_ylabel("loudness, dB"); ax[0].legend(loc="upper left", ncol=6, fontsize=8); ax[0].grid(alpha=0.25)
    for i, n in enumerate(names):
        v = np.array([r["beds"].get(n, (0,))[0] for r in rows])
        ax[1].fill_between(t, i, i + np.minimum(v / 0.35, 1) * 0.92, color="#2d6fb0" if v.max() > 0 else "#ccc", step="mid", lw=0)
    ax[1].set_yticks(np.arange(len(names)) + 0.4, names, fontsize=8); ax[1].set_ylabel("beds")
    who = sorted({s[1] for s in shots})
    for s in shots:
        ax[2].scatter(s[0], who.index(s[1]), s=8 + 60 * min(s[2], 1.2), color=CH.get(s[3], "#333"), alpha=0.75, lw=0)
    ax[2].set_yticks(range(len(who)), who, fontsize=6.5); ax[2].grid(axis="x", alpha=0.2); ax[2].set_ylabel("short sounds")
    ax[3].plot(t, [r["voices"] for r in rows], color="#222", label="short sounds at once")
    ax[3].plot(t, [len(r["beds"]) for r in rows], color="#2d6fb0", label="beds at once")
    ax[3].plot(t, [r.get("turn", 0) * 10 for r in rows], color="#c9762c", lw=1, label="engine turns x10")
    ax[3].legend(loc="upper left", ncol=3, fontsize=8); ax[3].set_xlabel("seconds")
    for a in ax:
        for s, n in scenes:
            a.axvline(s, color="#999", lw=0.7, ls=":")
    for s, n in scenes:
        ax[0].text(s, -3, " " + n, fontsize=8, rotation=0, va="top")
    fig.tight_layout()
    fig.savefig(os.path.join(out, "chart.png"), dpi=78)
    # ---- counting
    print("seconds", round(t[-1]), "| short sounds", len(shots), "| most at once", int(max(r["top"] for r in rows)),
          "| most beds", max(len(r["beds"]) for r in rows))
    print("mix: loudest rms %.1f dB, loudest peak %.1f dB" % (db(max(r.get("mix", 0) for r in rows)), db(max(r.get("mix_peak", 0) for r in rows))))
    seen, twice = {}, collections.Counter()
    for s in shots:
        if s[1] in seen and s[0] - seen[s[1]] < 0.09 and not s[1].startswith("step"):
            twice[s[1]] += 1
        seen[s[1]] = s[0]
    print("twice within 0.09 s:", dict(twice) or "none")
    cuts = [s for s, _ in scenes] + [t[-1]]
    for i, (s, n) in enumerate(scenes):
        part = [r for r in rows if s <= r["t"] < cuts[i + 1]]
        if part:
            m = {k: db(np.sqrt(np.mean([r.get(k, 0) ** 2 for r in part]))) for k in CH}
            print("%-18s %5.0f s " % (n, s), " ".join("%s %.0f" % (k, v) for k, v in m.items()), "|", " ".join(sorted({b for r in part for b in r["beds"]})))
    for s, w, r in other:
        if w != "BEAT":
            print(w, r[:1500])
    bad = [l.strip() for l in open(os.path.join(out, "the-bus-game", "output.log"), encoding="utf8", errors="replace")
           if re.search(r"SoundKit\]|Sounds?[./]|LAB_ERR|attempt to|Stack Begin", l) and "LAB_LOG" not in l]
    print("script errors that name sound:", len(bad), *[b[:200] for b in bad[:6]], sep="\n  ")


if __name__ == "__main__":
    main(sys.argv[1])
