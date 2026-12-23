"""Code map: find the right lines without reading whole files.
  python lab/map.py <slug>                 every file: lines, what it is for (about 2k tokens)
  python lab/map.py <slug> "Meltwater" ... where a word (screen text, instance name, sound) is used: file:line, inside which function
  python lab/map.py <slug> --fn Hud.luau   the functions of one file with their line ranges
"""
import os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FN = re.compile(r"^(\t{0,1})(?:local )?function ([\w.:]+)|^(\t{0,1})(?:local )?([\w.]+)\s*=\s*function\b")


def files(slug):
    for d, _, fs in os.walk(os.path.join(ROOT, "games", slug, "src")):
        for f in sorted(fs):
            if f.endswith(".luau"):
                p = os.path.join(d, f)
                yield os.path.relpath(p, os.path.join(ROOT, "games", slug)).replace("\\", "/"), open(p, encoding="utf8").read().splitlines()


def fns(L):
    out = []
    for i, ln in enumerate(L):
        m = FN.match(ln)
        if m:
            tab = m.group(1) if m.group(2) else m.group(3)
            end = next((j for j in range(i + 1, len(L)) if re.match(tab + r"end\b", L[j])), i)
            out.append((i + 1, end + 1, m.group(2) or m.group(4)))
    return out


def main():
    slug, rest = sys.argv[1], sys.argv[2:]
    if rest and rest[0] == "--fn":
        for p, L in files(slug):
            if os.path.basename(p) in rest[1:]:
                print(p, len(L))
                print("  " + "  ".join(f"{n} {a}-{b}" for a, b, n in fns(L)))
        return
    for p, L in files(slug):
        if not rest:
            if "/Kit/" in p:
                continue
            head = next((re.sub(r"^--+(\[\[)?\s*", "", x) for x in L[:6] if re.match(r"--(?!!)", x) and len(x) > 4), "")
            print(f"{p[4:]} {len(L)}: {head[:110]}")
            continue
        F = fns(L)
        n = 0
        for i, ln in enumerate(L):
            if any(t.lower() in ln.lower() for t in rest):
                n += 1
                if n > 12:
                    print(f"{p}: more"); break
                f = [x for x in F if x[0] <= i + 1 <= x[1]]
                print(f"{p}:{i+1} [{f[-1][2]} {f[-1][0]}-{f[-1][1]}] {ln.strip()[:110]}" if f else f"{p}:{i+1} {ln.strip()[:110]}")


main()
