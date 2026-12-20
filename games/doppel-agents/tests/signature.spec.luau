-- Signature mechanic: a crowd you can hide in.
-- 1. Updating 80 NPCs costs <= 1 ms per tick.
-- 2. A spy who stops touching the controls (loiter autopilot) is statistically
--    indistinguishable from NPCs: moving speed and pause distributions within 10%.
--    Naive "hiding" (standing still, or sprinting) must fail the same test.
local Config = require("../src/shared/Config")
local Crowd = require("../src/shared/Sim/Crowd")
local Maps = require("../src/shared/Sim/Maps")
local Rng = require("../src/shared/Sim/Rng")

local DT = Config.Crowd.TickSeconds

type Track = { lastX: number, lastZ: number, run: number, started: boolean }
type Stats = {
	speeds: { number },
	pauses: { number },
	movingTicks: number,
	pausedTicks: number,
}

local function newStats(): Stats
	return { speeds = {}, pauses = {}, movingTicks = 0, pausedTicks = 0 }
end

-- What an observer sees: horizontal displacement per tick. Censored pause runs
-- (already paused when observation began) are dropped.
local function observe(stats: Stats, track: Track, x: number, z: number)
	local dx, dz = x - track.lastX, z - track.lastZ
	track.lastX, track.lastZ = x, z
	local v = math.sqrt(dx * dx + dz * dz) / DT
	if v > 0.5 then
		table.insert(stats.speeds, v)
		stats.movingTicks += 1
		if track.run > 0 and track.started then
			table.insert(stats.pauses, track.run * DT)
		end
		track.run = 0
		track.started = true
	else
		stats.pausedTicks += 1
		track.run += 1
	end
end

local function quantile(list: { number }, q: number): number
	local sorted = table.clone(list)
	table.sort(sorted)
	if #sorted == 0 then
		return 0
	end
	return sorted[math.clamp(math.floor(q * (#sorted - 1)) + 1, 1, #sorted)]
end

local function mean(list: { number }): number
	local s = 0
	for _, v in list do
		s += v
	end
	return if #list > 0 then s / #list else 0
end

type Summary = { [string]: number }

local function summarize(s: Stats): Summary
	return {
		speedMean = mean(s.speeds),
		speedP10 = quantile(s.speeds, 0.1),
		speedP90 = quantile(s.speeds, 0.9),
		pauseMean = mean(s.pauses),
		pauseP50 = quantile(s.pauses, 0.5),
		pauseP90 = quantile(s.pauses, 0.9),
		pauseFraction = s.pausedTicks / math.max(1, s.pausedTicks + s.movingTicks),
	}
end

local function worstGap(a: Summary, b: Summary): (number, string)
	local worst, which = 0, ""
	for k, v in a do
		local other = b[k]
		local gap = if v == 0 then math.huge else math.abs(other - v) / v
		if gap ~= gap then
			gap = math.huge
		end
		if gap > worst then
			worst, which = gap, k
		end
	end
	return worst, which
end

local function makeCrowd(seed: number, integrate: boolean)
	local nav = Maps.buildNav(Maps.Glasshouse)
	local rng = Rng.new(seed)
	local crowd = Crowd.new(nav, function()
		return rng:float()
	end, Crowd.tuning(Config.Movement, Config.Crowd), integrate)
	local roles: { Crowd.Role } = {}
	for role, share in Config.Crowd.RoleMix do
		for _ = 1, math.floor(share * 80 + 0.5) do
			table.insert(roles, role :: Crowd.Role)
		end
	end
	while #roles < 80 do
		table.insert(roles, "guest")
	end
	while #roles > 80 do
		table.remove(roles)
	end
	local spawnRooms = Maps.Glasshouse.spawnRooms
	for i, role in roles do
		local room = spawnRooms[(i - 1) % #spawnRooms + 1]
		if role == "staff" then
			room = "kitchen"
		elseif role == "security" then
			room = if i % 2 == 0 then "secoffice" else "server"
		elseif role == "vip" then
			room = if i % 2 == 0 then "vip" else "bar"
		end
		Crowd.add(crowd, role, room)
	end
	return crowd
end

type Mode = "autopilot" | "stand" | "sprint"

local function runBlend(mode: Mode, seconds: number, seed: number)
	local crowd = makeCrowd(seed, true)
	local spies = {}
	for _, home in { "lobby", "atrium", "bar", "ballroom" } do
		table.insert(spies, Crowd.add(crowd, "guest", home, { kind = "spy", leashHome = home }))
	end
	local npcStats, spyStats = newStats(), newStats()
	local tracks: { [Crowd.Agent]: Track } = {}
	for _, a in crowd.agents do
		tracks[a] = { lastX = a.x, lastZ = a.z, run = 0, started = false }
	end
	if mode == "stand" then
		for _, spy in spies do
			Crowd.hold(crowd, spy)
		end
	end
	-- Warm up so the crowd leaves its spawn positions before we start watching.
	for _ = 1, 300 do
		Crowd.update(crowd, DT)
	end
	for _, a in crowd.agents do
		tracks[a] = { lastX = a.x, lastZ = a.z, run = 0, started = false }
	end
	for _ = 1, math.floor(seconds / DT) do
		if mode == "sprint" then
			for _, spy in spies do
				spy.speed = Config.Movement.SprintSpeed
			end
		end
		Crowd.update(crowd, DT)
		for _, a in crowd.agents do
			observe(if a.kind == "spy" then spyStats else npcStats, tracks[a], a.x, a.z)
		end
	end
	return summarize(npcStats), summarize(spyStats)
end

local function fmt(s: Summary): string
	local keys = {}
	for k in s do
		table.insert(keys, k)
	end
	table.sort(keys)
	local parts = {}
	for _, k in keys do
		table.insert(parts, string.format("%s=%.2f", k, s[k]))
	end
	return table.concat(parts, " ")
end

return function(t, _ctx)
	t.test("80 NPCs update in <= 1 ms per tick (mean and p95)", function()
		local crowd = makeCrowd(42, true)
		local samples = {}
		for i = 1, 700 do
			local t0 = os.clock()
			Crowd.update(crowd, DT)
			local ms = (os.clock() - t0) * 1000
			if i > 100 then
				table.insert(samples, ms)
			end
		end
		local avg, p95 = mean(samples), quantile(samples, 0.95)
		print(string.format("  [signature] crowd tick: 80 agents mean %.3f ms, p95 %.3f ms", avg, p95))
		t.eq(#crowd.agents, 80, "agent count")
		t.ok(avg <= 1, "mean tick " .. avg .. " ms")
		t.ok(p95 <= 1, "p95 tick " .. p95 .. " ms")
	end)

	t.test("server mode (physics-synced) also stays under 1 ms", function()
		local crowd = makeCrowd(7, false)
		local samples = {}
		for i = 1, 400 do
			for _, a in crowd.agents do
				-- Pretend the humanoid walked straight toward its waypoint.
				local dx, dz = a.wx - a.x, a.wz - a.z
				local d = math.sqrt(dx * dx + dz * dz)
				if d > 0 and a.state ~= "pause" then
					local k = math.min(1, a.speed * DT / d)
					Crowd.sync(a, a.x + dx * k, a.wy, a.z + dz * k)
				end
			end
			local t0 = os.clock()
			Crowd.update(crowd, DT)
			local ms = (os.clock() - t0) * 1000
			if i > 50 then
				table.insert(samples, ms)
			end
		end
		t.ok(quantile(samples, 0.95) <= 1, "p95 server tick")
	end)

	t.test("loiter autopilot spy is within 10% of the crowd on every motion statistic", function()
		for _, seed in { 1337, 2, 5 } do
			local npc, spy = runBlend("autopilot", 1800, seed)
			local gap, which = worstGap(npc, spy)
			if seed == 1337 then
				print("  [signature] npc  " .. fmt(npc))
				print("  [signature] spy  " .. fmt(spy))
			end
			print(string.format("  [signature] seed %d worst gap %.1f%% (%s)", seed, gap * 100, which))
			t.ok(gap <= 0.10, string.format("seed %d worst gap %.3f on %s", seed, gap, which))
		end
	end)

	t.test("naive hiding is detectable: standing still and sprinting both fail the 10% test", function()
		local npcA, stand = runBlend("stand", 300, 11)
		local gapStand = worstGap(npcA, stand)
		local npcB, sprint = runBlend("sprint", 300, 12)
		local gapSprint = worstGap(npcB, sprint)
		print(string.format("  [signature] control gaps: stand %.0f%%, sprint %.0f%%", gapStand * 100, gapSprint * 100))
		t.ok(gapStand > 0.10, "standing still should stand out")
		t.ok(gapSprint > 0.10, "sprinting should stand out")
	end)

	t.test("every NPC keeps to zones its role may enter", function()
		local crowd = makeCrowd(99, true)
		local bad = 0
		for _ = 1, 1200 do
			Crowd.update(crowd, DT)
			for _, a in crowd.agents do
				local room = crowd.nav.rooms[a.room]
				if a.state == "pause" and not Crowd.zoneAllowed(a.role, room.zone) then
					bad += 1
				end
			end
		end
		t.eq(bad, 0, "paused agents in forbidden zones")
	end)
end
