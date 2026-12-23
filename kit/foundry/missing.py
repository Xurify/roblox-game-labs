"""Which sound names a game plays or defines that have no original sound in its sheet (they fall back to built-ins)."""
import re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[2] / "games"
for g in sys.argv[1:] or sorted(p.parents[2].name for p in ROOT.glob("*/assets/audio/sounds.ogg")):
    src = {f: f.read_text(encoding="utf-8") for f in (ROOT / g / "src").rglob("*.luau")}
    sheet = next(t for f, t in src.items() if f.name == "SoundSheet.luau")
    have = set(re.findall(r'^\t(?:\["([^"]+)"\]|(\w+)) = \{', sheet, re.M))
    have = {a or b for a, b in have}
    used = {}
    for f, t in src.items():
        if f.name in ("SoundSheet.luau",):
            continue
        for n in re.findall(r'Sfx\.(?:play|at|play3d|playAt)\(\s*"(\w+)"', t):
            used.setdefault(n, set()).add(f.name)
    defined = set()
    for f, t in src.items():
        for m in re.finditer(r"Sfx\.(?:define|add|register)\w*\(\s*(?:\"(\w+)\"|\{)", t):
            if m.group(1): defined.add(m.group(1))
            else:
                d = 0
                body = t[m.end() - 1:]
                for i, c in enumerate(body):
                    d += c == "{"; d -= c == "}"
                    if d == 0: break
                defined |= set(re.findall(r"^\t{1,2}(\w+) = \{", body[:i], re.M))
    miss = sorted((defined | set(used)) - have)
    print(f"{g}: sheet {len(have)}, defined {len(defined)}, literal plays {len(used)}, missing {miss}")
