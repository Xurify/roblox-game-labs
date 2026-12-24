"""Analyze duo benchmark logs: idle gaps & histogram, 1-2 open jobs %, mid-trip join time,
every-second client state desyncs (kid seats, cocoa level, alien form, broken part),
solo courage low point, and duo moments per trip."""
from pathlib import Path
import argparse
import json
import statistics


def parse_run(folder: Path):
    sync = {}
    duo = {}
    duo_moments = set()
    reports = {}
    errors = []
    join_add = None
    join_board = None
    join_player_added = None

    for log in sorted(folder.glob("*_Studio_*_last.log")):
        text = log.read_text(encoding="utf8", errors="replace")
        for line in text.splitlines():
            if "] LAB_SYNC " in line:
                row = json.loads(line.split("] LAB_SYNC ", 1)[1])
                sync.setdefault(row["user"], []).append(row)
            elif "] LAB_DUO " in line:
                row = json.loads(line.split("] LAB_DUO ", 1)[1])
                duo.setdefault(row["user"], []).append(row)
            elif "] LAB_DUO_MOMENT " in line:
                row = json.loads(line.split("] LAB_DUO_MOMENT ", 1)[1])
                duo_moments.add(row["tag"])
            elif "] LAB_MP " in line and " ticket {" in line:
                try:
                    reports[log.name] = json.loads(line.split(" ticket ", 1)[1])
                except Exception:
                    reports[log.name] = {"truncated": True}
            elif "] LAB_JOIN_ADD " in line:
                join_add = float(line.split("] LAB_JOIN_ADD ", 1)[1].strip())
            elif "] LAB_JOIN_ADDED " in line:
                parts = line.split("] LAB_JOIN_ADDED ", 1)[1].split()
                if len(parts) >= 2 and int(parts[0]) == -2:
                    join_player_added = float(parts[1])
            elif "] LAB_JOIN_CHAR " in line:
                parts = line.split("] LAB_JOIN_CHAR ", 1)[1].split()
                if len(parts) >= 2 and int(parts[0]) == -2:
                    t_val = float(parts[1])
                    join_board = max(join_board, t_val) if join_board is not None else t_val
            elif "] LAB_JOIN_BOARD " in line:
                row = json.loads(line.split("] LAB_JOIN_BOARD ", 1)[1])
                t_val = float(row["t"])
                join_board = max(join_board, t_val) if join_board is not None else t_val
            elif "Error [FLog::Creator" in line or "Warning [FLog::Creator" in line:
                if "[Roblox][" not in line and "StyleRule" not in line and "Player:Move called" not in line:
                    errors.append(line[:220])

    # Sort traces by server clock
    for u in sync:
        sync[u].sort(key=lambda r: r["t"])
    for u in duo:
        duo[u].sort(key=lambda r: r["t"])

    # Compute idle gaps, histogram, and 1-2 open jobs % across active trip phases
    active_phases = {"road", "stop", "trouble", "caught"}
    hist = {"0-2s": 0, "2-4s": 0, "4-6s": 0, "6-8s": 0, ">8s": 0}
    longest_gap = 0.0
    gap_streaks = []
    in_band = 0
    below_band = 0
    above_band = 0
    total_trip_secs = 0
    min_courage = 100.0
    finished = len(reports) > 0

    for u, rows in duo.items():
        streak = 0.0
        prev_t = None
        for r in rows:
            if r["phase"] not in active_phases:
                if streak > 0:
                    gap_streaks.append(streak)
                    streak = 0.0
                prev_t = None
                continue
            dt = 1.0 if prev_t is None else max(0.0, min(2.5, r["t"] - prev_t))
            prev_t = r["t"]
            min_courage = min(min_courage, float(r.get("courage", 100)))
            crew_n = max(1, int(r.get("crew", len(duo) or 1)))
            per_player = float(r["open"]) / crew_n
            # Count open-jobs band from player -1 (or first player) to avoid double counting
            if u == min(duo.keys()):
                total_trip_secs += 1
                if 1.0 <= per_player <= 2.0:
                    in_band += 1
                elif per_player < 1.0:
                    below_band += 1
                else:
                    above_band += 1
            # A player is without an open job if they are NOT busy AND total open jobs < crew size
            # (or if they are simply idle with no job taken).
            no_job = (not r["busy"]) and (r["open"] < crew_n or r.get("task") == "idle")
            if no_job and not r.get("curled"):
                streak += dt
                longest_gap = max(longest_gap, streak)
            else:
                if streak > 0:
                    gap_streaks.append(streak)
                    streak = 0.0
        if streak > 0:
            gap_streaks.append(streak)

    for g in gap_streaks:
        if g <= 2.0:
            hist["0-2s"] += 1
        elif g <= 4.0:
            hist["2-4s"] += 1
        elif g <= 6.0:
            hist["4-6s"] += 1
        elif g <= 8.0:
            hist["6-8s"] += 1
        else:
            hist[">8s"] += 1

    # Stream-aligned every-second state-sync comparison between the two clients
    # Explicitly checks: kid seats (seated/alien riders), cocoa level (mugs), alien form (aliens/things/boxed),
    # broken part (broken/work), plus mode, leaks, lamps, rack, door, driver, cards, wave.
    desyncs = []
    overlap = 0.0
    if len(sync) == 2:
        users = sorted(sync.keys())
        a, b = sync[users[0]], sync[users[1]]
        start = max(a[0]["t"], b[0]["t"])
        end = min(a[-1]["t"], b[-1]["t"])
        overlap = max(0.0, end - start)
        keys = ["phase", "leg", "mode", "driver", "door", "kids", "mugs", "things", "boxed", "broken", "leaks", "lamps", "rack", "cards", "saved", "wave"]

        def expand(row):
            out = {}
            for k in keys:
                val = row.get(k)
                if k == "kids":
                    # Track each seated kid or alien form independently (ignore unboarded roadside scenery figures)
                    for item in filter(None, str(val or "").split(",")):
                        parts = item.split("/")
                        if len(parts) >= 2 and parts[1] != "-":
                            out["kid." + parts[0]] = item
                elif k in ("things", "cards"):
                    for item in filter(None, str(val or "").split(",")):
                        ident = item.split("/", 1)[0]
                        out[k + "." + ident] = item
                elif k == "lamps":
                    for i, ch in enumerate(str(val or ""), 1):
                        out[f"lamp.{i}"] = ch
                else:
                    out[k] = val
            return out

        def differs(k, va, vb):
            if k == "mugs":
                if va is None or vb is None:
                    return va != vb
                try:
                    ma = [float(x) for x in str(va).split(",")]
                    mb = [float(x) for x in str(vb).split(",")]
                    return len(ma) != len(mb) or any(abs(x - y) > 0.28 for x, y in zip(ma, mb))
                except ValueError:
                    return va != vb
            if k == "broken":
                if va is None or vb is None:
                    return va != vb
                pa, pb = str(va).split("/"), str(vb).split("/")
                if len(pa) == 3 and len(pb) == 3:
                    return pa[0] != pb[0] or pa[1] != pb[1] or abs(float(pa[2]) - float(pb[2])) > 0.25
                return va != vb
            return va != vb

        seen = {}
        since = {}
        for row in sorted(a + b, key=lambda r: r["t"]):
            t = row["t"]
            seen[row["user"]] = expand(row)
            if t < start or len(seen) < 2 or t > end:
                continue
            sa, sb = seen[users[0]], seen[users[1]]
            for k in sorted(sa.keys() | sb.keys() | since.keys()):
                va, vb = sa.get(k), sb.get(k)
                if differs(k, va, vb):
                    since.setdefault(k, (t, va, vb))
                elif k in since:
                    t0, x0, y0 = since.pop(k)
                    if t - t0 > 1.0:
                        desyncs.append({"t": round(t0 - start, 2), "dur": round(t - t0, 2), "key": k, "a": x0, "b": y0})
        for k, (t0, x0, y0) in since.items():
            if end - t0 > 1.0:
                desyncs.append({"t": round(t0 - start, 2), "dur": round(end - t0, 2), "key": k, "a": x0, "b": y0})

    # Mid-trip join time: from server PlayerAdded for late player (-2) to rope board
    join_sec = None
    if join_board is not None:
        if join_player_added is not None:
            join_sec = round(max(0.0, join_board - join_player_added), 2)
        else:
            p2_sync = sync.get(-2, [])
            if p2_sync:
                join_sec = round(max(0.0, join_board - p2_sync[0]["t"]), 2)

    pct_band = (100.0 * in_band / total_trip_secs) if total_trip_secs > 0 else 0.0
    pct_below = (100.0 * below_band / total_trip_secs) if total_trip_secs > 0 else 0.0
    pct_above = (100.0 * above_band / total_trip_secs) if total_trip_secs > 0 else 0.0

    return {
        "folder": str(folder),
        "finished": finished,
        "players": len(duo),
        "trip_secs": total_trip_secs,
        "longest_gap": round(longest_gap, 2),
        "histogram": hist,
        "pct_1_2_jobs": round(pct_band, 1),
        "pct_below_1": round(pct_below, 1),
        "pct_above_2": round(pct_above, 1),
        "overlap_s": round(overlap, 1),
        "desync_count": len(desyncs),
        "desyncs": desyncs[:10],
        "min_courage": round(min_courage, 1),
        "duo_moments": sorted(duo_moments),
        "duo_moment_count": len(duo_moments),
        "join_sec": join_sec,
        "errors": len(errors),
        "error_samples": errors[:5],
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("folders", nargs="+", type=Path)
    ap.add_argument("--json", type=Path, default=None)
    args = ap.parse_args()
    results = [parse_run(f) for f in args.folders]
    for r in results:
        print(
            f"{Path(r['folder']).name:22} fin={r['finished']} secs={r['trip_secs']:3d} "
            f"maxGap={r['longest_gap']:4.1f}s band1-2={r['pct_1_2_jobs']:5.1f}% (<1:{r['pct_below_1']:4.1f}% >2:{r['pct_above_2']:4.1f}%) "
            f"desync={r['desync_count']} minCourage={r['min_courage']:4.1f} duo={r['duo_moment_count']} "
            f"join={r['join_sec']} errs={r['errors']}"
        )
        print(f"   hist={r['histogram']} duo_tags={r['duo_moments']}")
        for d in r["desyncs"][:5]:
            print(f"   DESYNC +{d['t']}s ({d['dur']}s) {d['key']}: {d['a']!r} vs {d['b']!r}")
        for e in r["error_samples"]:
            print(f"   ERR {e}")
    if len(results) > 1:
        med = {
            "median_longest_gap": round(statistics.median(r["longest_gap"] for r in results), 2),
            "median_pct_1_2_jobs": round(statistics.median(r["pct_1_2_jobs"] for r in results), 1),
            "total_desyncs": sum(r["desync_count"] for r in results),
            "median_min_courage": round(statistics.median(r["min_courage"] for r in results), 1),
            "median_duo_moments": round(statistics.median(r["duo_moment_count"] for r in results), 1),
        }
        print("MEDIAN:", json.dumps(med))
    if args.json:
        args.json.write_text(json.dumps(results, indent=2), encoding="utf8")


if __name__ == "__main__":
    main()
