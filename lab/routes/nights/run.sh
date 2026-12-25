#!/usr/bin/env bash
# bash lab/routes/nights/run.sh ["4 5 6"] [seconds]: plays the lies of these nights, each in a hidden Studio of its own, all at
# once (four at most). Pictures in lab/out/night<n>, side by side in lab/out/nights/<n>.jpg
cd "$(dirname "$0")/../../.." || exit 1
mkdir -p lab/out/nights
for n in ${1:-4 5 6}; do
	mkdir -p "lab/out/route$n" && rm -rf "lab/out/night$n"
	sed "s/NIGHT/$n/g" lab/routes/nights/play.luau >"lab/out/route$n/the-way-you-came.luau"
	python lab/playtest.py the-way-you-came --routes "lab/out/route$n" --seconds "${2:-85}" --out "lab/out/night$n" >/dev/null 2>&1 &
	sleep 3
done
wait
for n in ${1:-4 5 6}; do
	echo "== night $n"
	grep -aE "LAB_LOG|DRIVER_ERR| Error |Stack|Script '" "lab/out/night$n/the-way-you-came/output.log" | grep -vE "not allowed to be forked|BEAT (title|night|built|porch|go|buttons)" | cut -c1-210 | tail -40
	python - "$n" <<'P'
import glob, sys
from PIL import Image
n = sys.argv[1]
f = sorted(x for x in glob.glob(f"lab/out/night{n}/the-way-you-came/[0-9a]*.jpg"))
if f:
    im = Image.new("RGB", (1500, 280 * ((len(f) + 2) // 3)))
    for i, x in enumerate(f):
        im.paste(Image.open(x).convert("RGB").resize((500, 280)), (i % 3 * 500, i // 3 * 280))
    im.save(f"lab/out/nights/{n}.jpg")
P
done
