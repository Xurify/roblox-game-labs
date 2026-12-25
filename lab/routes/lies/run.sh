#!/usr/bin/env bash
# bash lab/routes/lies/run.sh [seconds]: plays the lies in a hidden Studio, pictures and sheets go to lab/out/lies
cd "$(dirname "$0")/../../.." || exit 1
python lab/playtest.py the-way-you-came --routes lab/routes/lies --seconds "${1:-150}" --out lab/out/lies >/dev/null 2>&1
grep -aE "LAB_LOG|DRIVER_ERR|Warning|Error" lab/out/lies/the-way-you-came/output.log | cut -c1-240
python - <<'P'
from PIL import Image
import glob, os
fs = sorted(glob.glob("lab/out/lies/the-way-you-came/*.jpg"))
for n in range(0, len(fs), 6):
    c = [Image.open(f).convert("RGB") for f in fs[n:n + 6]]
    c = [i.resize((760, int(760 * i.height / i.width))) for i in c]
    h = max(i.height for i in c)
    s = Image.new("RGB", (1520, h * 3))
    for k, i in enumerate(c):
        s.paste(i, ((k % 2) * 760, (k // 2) * h))
    s.save(f"lab/out/lies/sheet{n // 6}.jpg", quality=85)
print([os.path.basename(f) for f in fs])
P
