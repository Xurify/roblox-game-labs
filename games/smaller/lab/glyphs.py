"""Writes the outlines of Denk One (SIL Open Font License, it comes with Roblox) to src/client/Ui/Glyphs.luau, so that
letters can be printed into a picture with worn ink. Needs fontTools."""
import glob, os
from fontTools.ttLib import TTFont
from fontTools.pens.recordingPen import DecomposingRecordingPen

F = sorted(glob.glob(os.path.expandvars(r"%LOCALAPPDATA%\Roblox\Versions\*\content\fonts")))[-1]
f = TTFont(F + "/DenkOne-Regular.ttf")
gs, cmap, up = f.getGlyphSet(), f.getBestCmap(), f["head"].unitsPerEm
out = ["--!strict", "-- Made by lab/glyphs.py. Outlines of the letters, 1000 to the line, y down: { width, { x, y, x, y ... } ... }", "-- stylua: ignore", "return {"]
for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789'&.-":
    pen = DecomposingRecordingPen(gs)
    g = gs[cmap[ord(ch)]]
    g.draw(pen)
    k = 1000 / up
    cs, cur = [], []
    for op, a in pen.value:
        if op == "moveTo":
            cur = [a[0]]
        elif op == "lineTo":
            cur.append(a[0])
        elif op == "qCurveTo":
            pts, p0 = list(a), cur[-1]
            for i in range(len(pts) - 1):
                c = pts[i]
                e = pts[i + 1] if i == len(pts) - 2 else ((pts[i][0] + pts[i + 1][0]) / 2, (pts[i][1] + pts[i + 1][1]) / 2)
                for s in (1, 2, 3):
                    t = s / 3
                    cur.append(tuple((1 - t) ** 2 * p0[j] + 2 * t * (1 - t) * c[j] + t * t * e[j] for j in (0, 1)))
                p0 = e
        elif op == "curveTo":
            p0 = cur[-1]
            for s in range(1, 6):
                t = s / 5
                cur.append(tuple((1 - t) ** 3 * p0[j] + 3 * t * (1 - t) ** 2 * a[0][j] + 3 * t * t * (1 - t) * a[1][j] + t ** 3 * a[2][j] for j in (0, 1)))
        elif op in ("closePath", "endPath"):
            cs.append(cur)
    body = ", ".join("{" + ",".join(f"{round(x * k)},{round(-y * k)}" for x, y in c) + "}" for c in cs)
    out.append(f'["{ch}"] = {{{round(g.width * k)}, {body}}},')
out.append("} :: { [string]: { any } }")
open("src/client/Ui/Glyphs.luau", "w", encoding="utf8", newline="\n").write("\n".join(out) + "\n")
