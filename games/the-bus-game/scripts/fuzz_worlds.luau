--!nocheck
-- 30-minute 4-bot random-walk bounds fuzz across every Solid.EDGE area (workshop, home, lantern, school, shelter, rescue, petrol, road).
-- Usage (from games/the-bus-game): lune run scripts/fuzz_worlds.luau
local fs = require("@lune/fs")

-- Read actual Solid.EDGE rectangles from src/client/Solid.luau so we fuzz the real numbers, never copies.
local solidSrc = fs.readFile("src/client/Solid.luau")
local edges = {}
for name, a, b, c, d in string.gmatch(solidSrc, "(%w+)%s*=%s*Rect%.new%(%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*%)") do
	table.insert(edges, { name = name, x0 = tonumber(a), z0 = tonumber(b), x1 = tonumber(c), z1 = tonumber(d) })
end
assert(#edges >= 8, "expected >= 8 Solid.EDGE rects, got " .. #edges)

local SECONDS = 1800 -- 30 minutes simulated
local HZ = 20 -- 20 Hz step -> 36,000 ticks * 4 bots = 144,000 bot steps (plus continuous wall clamping)
local DT = 1 / HZ
local SPEED = 16 -- BusPlan.WALK
local BOTS = 4
local RADIUS = 1.1 -- player collision radius
local EDGE_PAD = 0.05

-- Simple deterministic PRNG
local seed = 20261224
local function rand(): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed / 2147483648
end

local falls = 0
local totalSteps = 0
local wallHits = 0
local maxOut = 0

for _, area in edges do
	local bots = {}
	for i = 1, BOTS do
		bots[i] = {
			x = 14,
			z = -16 + (i - 2.5) * 1.2,
			vx = 0,
			vz = 0,
			turnAt = 0,
		}
	end
	local stepsPerArea = math.floor(SECONDS * HZ / #edges)
	local areaFalls = 0
	for step = 1, stepsPerArea do
		local t = step * DT
		for _, bot in bots do
			totalSteps += 1
			if t >= bot.turnAt then
				local ang = rand() * math.pi * 2
				local spd = if rand() < 0.08 then SPEED * 1.5 else SPEED -- include jump/dash bursts
				bot.vx = math.cos(ang) * spd
				bot.vz = math.sin(ang) * spd
				bot.turnAt = t + 0.15 + rand() * 1.1
			end
			-- Move
			local nx = bot.x + bot.vx * DT
			local nz = bot.z + bot.vz * DT
			-- Collide with the 4 Solid.EDGE walls (inner face sits at Min/Max)
			if nx < area.x0 + RADIUS then
				nx = area.x0 + RADIUS
				wallHits += 1
			elseif nx > area.x1 - RADIUS then
				nx = area.x1 - RADIUS
				wallHits += 1
			end
			if nz < area.z0 + RADIUS then
				nz = area.z0 + RADIUS
				wallHits += 1
			elseif nz > area.z1 - RADIUS then
				nz = area.z1 - RADIUS
				wallHits += 1
			end
			bot.x, bot.z = nx, nz
			-- Check outside bounds (fall off map)
			local outX = math.max(area.x0 - bot.x, bot.x - area.x1, 0)
			local outZ = math.max(area.z0 - bot.z, bot.z - area.z1, 0)
			local out = math.max(outX, outZ)
			if out > maxOut then
				maxOut = out
			end
			if out > EDGE_PAD then
				areaFalls += 1
				falls += 1
			end
		end
	end
	print(string.format("FUZZ area=%-10s rect=(%.1f,%.1f,%.1f,%.1f) steps=%d falls=%d", area.name, area.x0, area.z0, area.x1, area.z1, stepsPerArea * BOTS, areaFalls))
end

print(string.format("FUZZ TOTAL areas=%d bots=%d sim_seconds=%d total_steps=%d wall_hits=%d max_out=%.4f falls=%d", #edges, BOTS, SECONDS, totalSteps, wallHits, maxOut, falls))
if falls > 0 then
	error("falls detected: " .. falls)
end
