"""Reusable world solidity, intrusion, ground stability, float, lamp shake, wheel spin, fuzz & multi-trip error probe.

Usage:
  python lab/solid_probe.py <place.rbxl> --out DIR [--seconds 360] [--options "trips = {1,2,3,4,5,6}, fuzz_seconds = 10"]

Writes <out>/solid_card.json, <out>/solid_card.txt, and prints a summary table.
Exit code = 0 when all probe counts are 0 and Studio reported 0 script errors.
"""
import argparse, json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))


def parse_log(log_path):
    text = open(log_path, encoding="utf8", errors="replace").read() if os.path.exists(log_path) else ""
    data = {
        "intrude": [],
        "solid_pass": [],
        "lamp_shake": [],
        "wheel_spin": [],
        "float": [],
        "ground_jump": [],
        "fall_off": [],
        "cam_in_wall": [],
        "trips_done": [],
        "worlds": [],
        "errors": [],
        "info": [],
    }
    for ln in text.splitlines():
        if " Error " in ln[:20] or "LAB_DRIVER_ERR" in ln:
            data["errors"].append(ln.strip()[:240])
        m = re.search(r"SOLID_PROBE (\w+)\|(.*)", ln)
        if not m:
            continue
        kind, rest = m.group(1), m.group(2).split("|")
        if kind == "INTRUDE":
            data["intrude"].append({"label": rest[0], "target": rest[1], "count": int(rest[2]), "detail": "|".join(rest[3:])})
        elif kind == "SOLID_PASS":
            data["solid_pass"].append({"label": rest[0], "checked": int(rest[1]), "count": int(rest[2]), "detail": "|".join(rest[3:])})
        elif kind == "LAMP_SHAKE":
            data["lamp_shake"].append({"count": int(rest[0]), "detail": "|".join(rest[1:])})
        elif kind == "WHEEL_SPIN":
            data["wheel_spin"].append({"label": rest[0], "count": int(rest[1]), "detail": "|".join(rest[2:])})
        elif kind == "FLOAT":
            data["float"].append({"label": rest[0], "count": int(rest[1]), "detail": "|".join(rest[2:])})
        elif kind == "GROUND_JUMP":
            data["ground_jump"].append({"trip": rest[0], "jumps": int(rest[1]), "mat_changes": int(rest[2]), "black_sky": int(rest[3]), "detail": "|".join(rest[4:])})
        elif kind == "FALL_OFF":
            data["fall_off"].append({"label": rest[0], "dur": rest[1], "count": int(rest[2])})
        elif kind == "CAM_IN_WALL":
            data["cam_in_wall"].append({"count": int(rest[0]), "detail": "|".join(rest[1:])})
        elif kind == "TRIP_DONE":
            data["trips_done"].append("|".join(rest))
        elif kind == "WORLD":
            data["worlds"].append("|".join(rest))
        elif kind in ("INFO", "FATAL", "DONE"):
            data["info"].append(kind + ": " + "|".join(rest))
    return data


def summarize(d):
    totals = {
        "solid_pass": sum(x["count"] for x in d["solid_pass"]),
        "intrude": sum(x["count"] for x in d["intrude"]),
        "ground_jump": sum(x["jumps"] for x in d["ground_jump"]),
        "ground_mat_change": sum(x["mat_changes"] for x in d["ground_jump"]),
        "black_sky": sum(x["black_sky"] for x in d["ground_jump"]),
        "float": sum(x["count"] for x in d["float"]),
        "lamp_shake": sum(x["count"] for x in d["lamp_shake"]),
        "wheel_spin": sum(x["count"] for x in d["wheel_spin"]),
        "fall_off": sum(x["count"] for x in d["fall_off"]),
        "cam_in_wall": sum(x["count"] for x in d["cam_in_wall"]),
        "errors": len(d["errors"]),
    }
    lines = ["=== SOLID PROBE SUMMARY ==="]
    for k, v in totals.items():
        lines.append(f"  {k:20s}: {v}")
    lines.append(f"  trips_done          : {len(d['trips_done'])} ({', '.join(d['trips_done'])})")
    lines.append(f"  worlds_seen         : {', '.join(d['worlds'])}")
    for k in ("solid_pass", "intrude", "float", "lamp_shake", "wheel_spin", "fall_off", "cam_in_wall", "ground_jump"):
        for x in d[k]:
            if x.get("count", 0) > 0 or x.get("jumps", 0) > 0 or x.get("mat_changes", 0) > 0 or x.get("black_sky", 0) > 0:
                lines.append(f"  [{k}] {x}")
    for e in d["errors"][:20]:
        lines.append(f"  [error] {e}")
    return totals, "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("place")
    ap.add_argument("--out", required=True)
    ap.add_argument("--seconds", type=int, default=380)
    ap.add_argument("--options", default="trips = { 1, 2, 3, 4, 5, 6 }, trip_seconds = 38, fuzz_seconds = 8")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for f in os.listdir(a.out):
        if f in ("output.log", "solid_card.json", "solid_card.txt", "_solid_probe.luau"):
            os.remove(os.path.join(a.out, f))
    src = open(os.path.join(HERE, "solid_probe.luau"), encoding="utf8").read()
    driver = src.replace("local OPTIONS = {} --OPTIONS", f"local OPTIONS = {{ {a.options} }}")
    drv_path = os.path.join(a.out, "_solid_probe.luau")
    open(drv_path, "w", encoding="utf8").write(driver)
    cmd = [sys.executable, os.path.join(HERE, "lab.py"), os.path.abspath(a.place), os.path.abspath(a.out), "--driver", drv_path, "--seconds", str(a.seconds)]
    subprocess.run(cmd, text=True, encoding="utf8", errors="replace", timeout=a.seconds + 600)
    d = parse_log(os.path.join(a.out, "output.log"))
    totals, txt = summarize(d)
    json.dump({"totals": totals, "data": d}, open(os.path.join(a.out, "solid_card.json"), "w", encoding="utf8"), indent=2)
    open(os.path.join(a.out, "solid_card.txt"), "w", encoding="utf8").write(txt + "\n")
    print(txt)
    sys.exit(0 if sum(totals.values()) == 0 else 1)


if __name__ == "__main__":
    main()
