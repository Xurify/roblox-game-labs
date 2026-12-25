#!/usr/bin/env bash
# bash lab/routes/lies1/run.sh [nights] : plays nights 1 to 3 in three hidden Studios at once, or only "2 3". Pictures side by
# side in lab/out/lies/sheet<night>.jpg
cd "$(dirname "$0")/../../.." || exit 1
for n in ${1:-1 2 3}; do
	rm -rf "lab/out/lies$n"
	python lab/playtest.py the-way-you-came --routes "lab/routes/lies$n" --seconds "${SECONDS_EACH:-100}" --out "lab/out/lies$n" >/dev/null 2>&1 &
	sleep 4
done
wait
mkdir -p lab/out/lies
for n in ${1:-1 2 3}; do
	echo "== night $n"
	grep -aE "LAB_LOG|DRIVER_ERR| Error |Warning" "lab/out/lies$n/the-way-you-came/output.log" | grep -v "not allowed to be forked" | cut -c1-200 | tail -60
	python lab/routes/lies1/sheet.py "$n"
done
