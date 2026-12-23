--!strict
--!optimize 2
--!native
--[[ Where two dolls of one line are about to break each other. The dolls repeat a walk that is already written down, so
this is no guess: it plays the rule of Sim/Run ahead, crashes and set traps in the order they come. What it cannot know is
who the limit takes out, or that you set a trap in the meantime. Then the next look no longer finds that crash.

Crack.ahead(line, traps, t, clear, walk, holes) -> { { a, b, x, z, at } }   a < b; at = the same clock as t; walk = Run.at
]]
local Config = require("../Config")
local Hole = require("./Hole")

local Crack = {}

export type Hit = { a: number, b: number, x: number, z: number, at: number }

local STEP = 0.05
-- Two dolls that pass at the corner of a wall see each other for less than a step. The real clock ticks finer than this
-- one, so close to each other it looks FINE times between two steps. NEAR: as far as two of them come nearer in a step.
local FINE, NEAR = 4, 2
local FAST = 20 -- studs a second: nobody walks faster than this, however jerky the steps came over the net

function Crack.ahead(
	line: any,
	traps: { any },
	t: number,
	clear: (number, number, number, number) -> boolean,
	walk: (any, number, number) -> (number, number, number, number),
	holes: { Hole.Hole }
): { Hit }
	-- the ones in the house, and the ones that come in meanwhile
	local ks: { number } = {}
	local cursor: { [number]: number } = {}
	for k, doll in line.dolls do
		if doll.state == "in" then
			table.insert(ks, k)
			cursor[k] = doll.cursor
		end
	end
	local newest = math.floor((t + Config.CrackAhead - line.began) / Config.Delay)
	for k = line.entered + 1, newest do
		table.insert(ks, k)
		cursor[k] = 1
	end
	table.sort(ks)
	local known = table.clone(holes) :: { any } -- and the ones that will be there by then
	-- where a and b are at `rel`, if they break each other there
	local function meet(a: number, b: number, rel: number): (number?, number)
		local oa, ob = rel - a * Config.Delay, rel - b * Config.Delay
		if oa < 0 or ob < 0 then
			return nil, 0
		end
		local ax, az = walk(line.path, oa, cursor[a])
		local bx, bz = walk(line.path, ob, cursor[b])
		if az <= 0 or bz <= 0 or not Hole.breaks(known, ax, az, bx, bz) or not clear(ax, az, bx, bz) then
			return nil, 0
		end
		return (ax + bx) / 2, (az + bz) / 2
	end
	local out: { Hit } = {}
	if #ks < 2 then
		return out
	end
	local n = #ks
	local there = table.create(n, true)
	-- where doll j is at step i, looked up once
	local xs, zs, seen = table.create(n, 0), table.create(n, 0), table.create(n, -1)
	local function where(j: number, i: number): (number, number)
		if seen[j] ~= i then
			seen[j] = i
			local k = ks[j]
			local own = i * STEP - k * Config.Delay
			if own < 0 then
				xs[j], zs[j] = 0, -99
			else
				local x, z, _, c = walk(line.path, own, cursor[k])
				xs[j], zs[j], cursor[k] = x, z, c
			end
		end
		return xs[j], zs[j]
	end
	-- always the same moments, whenever one looks: a crash at the edge does not come and go
	local first = math.ceil((t - line.began) / STEP)
	local last = first + math.floor(Config.CrackAhead / STEP)
	-- Two that are far apart are looked at again when they could have met: { step, doll, other doll or nil, trap or nil }
	type Look = { i: number, a: number, b: number, trap: any }
	local looks: { { Look } } = {}
	local function look(i: number, l: Look)
		if i <= last then
			local at = i - first + 1
			local list = looks[at]
			if list then
				table.insert(list, l)
			else
				looks[at] = { l }
			end
		end
	end
	for j = 1, n do
		for _, tr in traps do
			if tr.state == "set" then
				look(first, { i = 0, a = j, b = 0, trap = tr })
			end
		end
	end
	for j = 1, n do
		for m = j + 1, n do
			look(first, { i = 0, a = j, b = m, trap = nil })
		end
	end
	local snapped: { [any]: boolean } = {}
	for i = first, last do
		local list = looks[i - first + 1]
		if not list then
			continue
		end
		for _, l in list do
			local tr = l.trap
			if tr and there[l.a] and not snapped[tr] then
				local x, z = where(l.a, i)
				local d = math.sqrt((x - tr.x) ^ 2 + (z - tr.z) ^ 2)
				if d < Config.SnapRange then
					snapped[tr] = true
					there[l.a] = false
				else
					look(i + (if z < -50 then 1 else math.max(1, (d - Config.SnapRange) // (FAST * STEP))), l)
				end
			end
		end
		for _, l in list do
			if l.trap or not there[l.a] or not there[l.b] then
				continue
			end
			local ax, az = where(l.a, i)
			local bx, bz = where(l.b, i)
			if az < -50 or bz < -50 then
				-- not in the house yet
				look(math.max(i + 1, math.ceil(math.max(ks[l.a], ks[l.b]) * Config.Delay / STEP)), l)
				continue
			end
			local d = math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
			if d >= Config.Close + NEAR then
				look(i + math.max(1, (d - Config.Close - NEAR) // (2 * FAST * STEP)), l)
				continue
			end
			if az > -NEAR and bz > -NEAR then
				for f = 0, FINE - 1 do
					local at = (i + f / FINE) * STEP
					local x, z = meet(ks[l.a], ks[l.b], at)
					if x then
						there[l.a], there[l.b] = false, false
						table.insert(known, { x = x, z = z })
						table.insert(out, { a = ks[l.a], b = ks[l.b], x = x, z = z, at = line.began + at })
						break
					end
				end
			end
			look(i + 1, l)
		end
	end
	return out
end

return Crack
