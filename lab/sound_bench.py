"""Measures recordings in a hidden Studio: does it load, how long, how fast it hits, how loud, how low or bright.
Nothing comes out of the speakers: each player is wired to an analyzer, never to an output.
python lab/sound_bench.py 9116478399 9125817261 ...   (results are kept in lab/sounds.json; known ones are skipped)
python lab/sound_bench.py --show 9116478399 ...       (print only)
python lab/sound_bench.py --whole 9043325535 ...      (music and long beds: all of it, at 8 times the speed, in tenths)"""
import json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
BOOK = os.path.join(HERE, "sounds.json")
ROJO = os.path.expanduser(r"~\.rokit\bin\rojo.exe")
AT_ONCE, LONGEST = 30, 7.0

DRIVER = r"""
local RunService = game:GetService("RunService")
local ids = { %s }
local AT_ONCE, LONGEST, SPEED = %d, %.1f, %d
local at = 0
local live = 0
local function wire(a: Instance, b: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance = a
	w.TargetInstance = b
	w.Parent = b
end
local function measure(id: number)
	local p = Instance.new("AudioPlayer")
	pcall(function() (p :: any).Asset = "rbxassetid://" .. id end)
	p.Parent = workspace
	local ear = Instance.new("AudioAnalyzer")
	pcall(function() (ear :: any).SpectrumEnabled = true end)
	ear.Parent = p
	wire(p, ear)
	local t0 = os.clock()
	while not p.IsReady and os.clock() - t0 < 10 do task.wait() end
	if not p.IsReady then
		print(("SOUND %%d dead"):format(id))
		p:Destroy()
		return
	end
	local long = p.TimeLength
	p.PlaybackSpeed = SPEED
	p:Play()
	local rows = {}
	local low, total, weighted = 0, 0, 0
	local s0 = os.clock()
	while os.clock() - s0 < math.min(long / SPEED, LONGEST) + 0.15 do
		RunService.Heartbeat:Wait()
		local rms = ear.RmsLevel
		table.insert(rows, { p.TimePosition, rms, ear.PeakLevel })
		if rms > 0.005 then
			local bins = ear:GetSpectrum()
			local n = #bins
			for i, v in bins do
				local hz = (i - 0.5) * 24000 / n
				local e = v * v
				total += e
				weighted += e * hz
				if hz < 200 then low += e end
			end
		end
	end
	local top, peak, when = 0, 0, 0
	for _, r in rows do
		peak = math.max(peak, r[3])
		if r[2] > top then top, when = r[2], r[1] end
	end
	local first, last = -1, 0
	for _, r in rows do
		if r[2] > top * 0.1 then
			if first < 0 then first = r[1] end
			last = r[1]
		end
	end
	-- loudness of the loud part: mean square of everything above a tenth of the top
	local sum, n = 0, 0
	for _, r in rows do
		if r[2] > top * 0.1 then sum += r[2] * r[2]; n += 1 end
	end
	if SPEED > 1 then
		local tenth = table.create(10, 0)
		local count = table.create(10, 0)
		for _, r in rows do
			local i = math.clamp(math.floor(r[1] / long * 10) + 1, 1, 10)
			tenth[i] += r[2] * r[2]
			count[i] += 1
		end
		local out = {}
		for i = 1, 10 do table.insert(out, ("%%.3f"):format(math.sqrt(tenth[i] / math.max(1, count[i])))) end
		print(("WHOLE %%d peak=%%.3f top=%%.3f mean=%%.3f tenths=%%s"):format(id, peak, top, math.sqrt(sum / math.max(1, n)), table.concat(out, ",")))
		p:Destroy()
		return
	end
	print(("SOUND %%d len=%%.2f first=%%.2f hit=%%.2f last=%%.2f peak=%%.3f top=%%.3f mean=%%.3f low=%%.2f hz=%%d n=%%d"):format(
		id, long, first, when, last, peak, top, math.sqrt(sum / math.max(1, n)), low / math.max(1e-9, total),
		math.floor(weighted / math.max(1e-9, total)), #rows))
	p:Destroy()
end
task.wait(3)
for _ = 1, AT_ONCE do
	live += 1
	task.spawn(function()
		while at < #ids do
			at += 1
			local ok, err = pcall(measure, ids[at])
			if not ok then print("SOUND fail " .. tostring(err)) end
		end
		live -= 1
	end)
end
while live > 0 do task.wait(0.2) end
print("SOUND done")
"""


def book():
    return json.load(open(BOOK)) if os.path.exists(BOOK) else {}


def show(ids):
    b = book()
    for i in ids:
        r = b.get(i)
        if not r or r.get("dead"):
            print(i, "DOES NOT LOAD" if r else "not measured")
            continue
        print(f"{i} len {r['len']:5.2f}  starts {r['first']:5.2f}  hits {r['hit'] - r['first']:5.2f} later  ends {r['last']:5.2f}"
              f"  top {r['top']:.3f} mean {r['mean']:.3f}  low {r['low'] * 100:3.0f}%  {r['hz']:5.0f} Hz")


def main():
    args = sys.argv[1:]
    only = "--show" in args
    whole = "--whole" in args
    longest, speed = (32.0, 8) if whole else (LONGEST, 1)
    ids = list(dict.fromkeys(x for x in args if x.isdigit()))
    b = book()
    todo = [i for i in ids if whole or i not in b]
    if todo and not only:
        out = os.path.join(HERE, "out", "bench")
        os.makedirs(out, exist_ok=True)
        place = os.path.join(out, "empty.rbxl")
        subprocess.run([ROJO, "build", os.path.join(HERE, "empty"), "-o", place], check=True, capture_output=True)
        drv = os.path.join(out, "driver.luau")
        open(drv, "w", encoding="utf8").write(DRIVER % (", ".join(todo), AT_ONCE, longest, speed))
        secs = 14 + (len(todo) / AT_ONCE + 1) * (longest + 1)
        r = subprocess.run([sys.executable, os.path.join(HERE, "lab.py"), place, out, "--driver", drv, "--seconds", str(int(secs)),
                            "--shots", "2"], capture_output=True, text=True, encoding="utf8", errors="replace")
        log = open(os.path.join(out, "output.log"), encoding="utf8", errors="replace").read()
        for m in re.finditer(r"SOUND (\d+) (dead|len=.*)", log):
            b[m[1]] = {"dead": True} if m[2] == "dead" else {k: float(v) for k, v in re.findall(r"(\w+)=(-?[\d.]+)", m[2])}
        for m in re.finditer(r"WHOLE (\d+) (.*)", log):
            print(m[1], m[2])
            b.setdefault(m[1], {})["whole"] = m[2]
        json.dump(b, open(BOOK, "w"), indent=0, sort_keys=True)
        if "SOUND done" not in log:
            print("bench: did not finish\n" + r.stdout[-600:])
        for ln in re.findall(r"SOUND fail.*", log)[:3]:
            print(ln)
    if not whole:
        show(ids)


main()
