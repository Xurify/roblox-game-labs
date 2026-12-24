--!nocheck
-- Fast Lune duo-pain simulator for Trips 1, 3 (river), and 6 (boat), both duo (x2) and solo (x1).
-- Measures exact per-second open jobs, longest idle gap, idle-gap histogram, duo moments, and solo courage low.
local process = require("@lune/process")
local Plain = require("../../tests/plain")
local Crews = require("../../src/shared/Sim/Crews")
local Profile = require("../../src/shared/Sim/Profile")
local Run = require("../../src/shared/Sim/Run")

local RUNS = tonumber(process.args[1]) or 15
local P = Plain.BusPlan

local function countOpenJobs(trip)
	local phase = trip.phase
	if phase == "workshop" or phase == "over" then
		return 0, {}
	end
	local list = {}
	local function add(k)
		table.insert(list, k)
	end
	local leg = trip.plan.legs[trip.leg]
	if phase == "road" or (phase == "trouble" and trip.work and trip.work.done >= 1) then
		add("drive")
	end
	if phase == "stop" then
		local spots = 0
		for _ in trip.spots do
			spots += 1
		end
		for i = 1, math.min(spots, 2) do
			add("card" .. i)
		end
		local anyOff = false
		for id, r in trip.riders do
			if r.up and (r.woke or r.want == "asleep") and not r.arms then
				add("sleep" .. id)
			elseif r.up then
				anyOff = true
			end
		end
		if spots == 0 and not anyOff then
			add("drive")
		end
	end
	if phase == "trouble" and trip.work and trip.work.done < 1 then
		if trip.work.id == "petrol" then
			add("nozzle")
			for id, r in trip.riders do
				if r.loo then
					add("loo" .. id)
				end
			end
		else
			add("work1")
			add("work2")
		end
	end
	if trip.waving and leg and leg.wave and leg.wave.kids[trip.waveNext] then
		add("wave_catch")
	end
	local fought = {}
	for id, r in trip.riders do
		if r.frozen and not r.arms then
			add("frozen" .. id)
		elseif r.want and not r.up and r.want ~= "asleep" then
			if r.want == "fight" then
				if not fought[id] then
					fought[id] = true
					if r.with then
						fought[r.with] = true
					end
					add("fight" .. id)
				end
			else
				add("wish_" .. r.want .. "_" .. id)
			end
		end
		if r.bag then
			add("thief" .. id)
		end
	end
	local exposed = false
	for _, a in trip.aliens do
		if a.mode == "own" or a.mode == "pant" or a.mode == "hop" or a.mode == "tired" then
			exposed = true
			add("chase1")
			add("chase2")
		elseif a.mode == "held" then
			exposed = true
			add("box" .. a.id)
		end
	end
	if trip.danger and trip.danger.step == "here" and not trip.danger.kind then
		add("danger_" .. trip.danger.id)
	end
	if trip.rack and #trip.rack.damp > 0 and trip.rack.dry <= 1 then
		add("rack_hang")
	end
	if trip.pullTo then
		add("lever")
	end
	for _, n in trip.leaks or {} do
		add("leak" .. n)
	end
	local winOpen = 0
	for _, w in trip.windows do
		if w.open and (not w.air or trip.t - w.air > trip.tune.AIR * 0.8) then
			winOpen += 1
		end
	end
	if winOpen > 0 then
		add("window")
	end
	if #trip.mess > 0 then
		add("mess")
	end
	for n, on in trip.lamps do
		if not on and not trip.gone["lamp" .. n] then
			add("lamp")
			break
		end
	end
	if trip.packer then
		add("packer")
	end
	for _, m in trip.members do
		if m.curled then
			add("revive" .. m.user)
		end
	end
	if trip.duoJob then
		add("duo_" .. tostring(trip.duoJob))
	end
	return #list, list
end

local function runOne(tripNum, players, seed)
	local run = Run.new({ bus = P, sample = Plain.Sample.plan, seed = seed, now = 0 })
	local bots = {}
	for i = 1, players do
		local data = Profile.new()
		data.trips = if tripNum == 1 then 0 else 1
		data.reached = tripNum
		run:join(i, data)
		bots[i] = Crews.bot(run, i, "careful", seed * 13 + i * 977)
	end
	if tripNum > 1 then
		run:begin((tripNum - 1) // 5 * 5 + 1)
		run.number = tripNum
		run:prepare()
	end
	local DT = 0.1
	local secAccum = 0
	local inBand, below, above, totalSec = 0, 0, 0, 0
	local streaks = {}
	local longest = 0
	local worstPhase = ""
	local hist = { a = 0, b = 0, c = 0, d = 0, e = 0 }
	local duoTags = {}
	local finished = false
	local minCourage = 100

	while run.now < 900 do
		local trip = run.trip
		for i, b in bots do
			b:step(DT)
			run:place(i, b.at)
		end
		local events = run:step(DT)
		for _, e in events do
			local to = e[3]
			for i, b in bots do
				if not to or to == i then
					b:hear(e[1], e[2])
				end
			end
			if e[1] == "duo" and e[2] and e[2].tag then
				duoTags[e[2].tag] = true
			elseif e[1] == "wave" and e[2].on and players >= 2 then
				duoTags["storm_wave_catch"] = true
			elseif e[1] == "trouble" and e[2].on and e[2].id ~= "petrol" and players >= 2 then
				duoTags["trouble_" .. e[2].id] = true
			elseif e[1] == "mode" and e[2].pull == "done" and e[2].to ~= "dry" and players >= 2 then
				duoTags["lever_boat"] = true
			end
		end
		local active = trip.phase == "road" or trip.phase == "stop" or trip.phase == "trouble" or trip.phase == "caught"
		if active then
			for _, m in trip.members do
				minCourage = math.min(minCourage, m.courage)
			end
			secAccum += DT
			if secAccum >= 1.0 then
				secAccum -= 1.0
				local open, _ = countOpenJobs(trip)
				local per = open / players
				totalSec += 1
				if per >= 1.0 and per <= 2.0 then
					inBand += 1
				elseif per < 1.0 then
					below += 1
				else
					above += 1
				end
				for i, b in bots do
					local m = trip.members[i]
					local noJob = (b.idle > 0.5) and (open < players or not b.co)
					if noJob and m and not m.curled then
						streaks[i] = (streaks[i] or 0) + 1
						if streaks[i] > longest then
							longest = streaks[i]
							worstPhase = trip.phase .. ":leg" .. trip.leg .. "(open=" .. open .. ")"
						end
					else
						local g = streaks[i] or 0
						if g > 0 then
							if g <= 2 then
								hist.a += 1
							elseif g <= 4 then
								hist.b += 1
							elseif g <= 6 then
								hist.c += 1
							elseif g <= 8 then
								hist.d += 1
							else
								hist.e += 1
							end
							streaks[i] = 0
						end
					end
				end
			end
		end
		if run.trip ~= trip then
			if trip.finished then
				finished = true
				break
			end
		elseif trip.over then
			break
		end
	end
	local duoCount = 0
	for _ in duoTags do
		duoCount += 1
	end
	return {
		finished = finished,
		longest = longest,
		worstPhase = worstPhase,
		pct = if totalSec > 0 then 100 * inBand / totalSec else 0,
		below = if totalSec > 0 then 100 * below / totalSec else 0,
		above = if totalSec > 0 then 100 * above / totalSec else 0,
		minCourage = minCourage,
		duoCount = duoCount,
		hist = hist,
	}
end

local function median(t)
	table.sort(t)
	return t[(#t + 1) // 2]
end

for _, cfg in
	{
		{ "duo  trip 1", 1, 2 },
		{ "duo  trip 3 (river)", 3, 2 },
		{ "duo  trip 6 (boat)", 6, 2 },
		{ "solo trip 1", 1, 1 },
		{ "solo trip 3", 3, 1 },
		{ "solo trip 6", 6, 1 },
	}
do
	local gaps, pcts, belows, aboves, lows, duos = {}, {}, {}, {}, {}, {}
	local fins, worst, worstAt = 0, 0, ""
	local H = { a = 0, b = 0, c = 0, d = 0, e = 0 }
	for s = 1, RUNS do
		local r = runOne(cfg[2], cfg[3], s * 41 + cfg[2] * 101)
		table.insert(gaps, r.longest)
		table.insert(pcts, r.pct)
		table.insert(belows, r.below)
		table.insert(aboves, r.above)
		table.insert(lows, r.minCourage)
		table.insert(duos, r.duoCount)
		if r.finished then
			fins += 1
		end
		if r.longest > worst then
			worst = r.longest
			worstAt = r.worstPhase
		end
		for k, v in r.hist do
			H[k] += v
		end
	end
	print(
		string.format(
			"%-20s fin=%2d/%-2d medGap=%4.1fs (max=%2ds @ %-20s) med1-2=%5.1f%% (<1:%4.1f%% >2:%4.1f%%) medLow=%4.1f medDuo=%3.1f hist=[0-2:%d 2-4:%d 4-6:%d 6-8:%d >8:%d]",
			cfg[1],
			fins,
			RUNS,
			median(gaps),
			worst,
			worstAt,
			median(pcts),
			median(belows),
			median(aboves),
			median(lows),
			median(duos),
			H.a,
			H.b,
			H.c,
			H.d,
			H.e
		)
	)
end
