--!strict
--!optimize 2
--!native
--[[ Where two dolls of one line are about to break each other. The dolls repeat a walk that is already written down, so
this is no guess: it plays the rule of Sim/Run ahead, crashes and set traps in the order they come. What it cannot know is
who the limit takes out, or that you set a trap in the meantime. Then the next look no longer finds that crash.

Crack.ahead(line, traps, t, clear, walk) -> { { a, b, x, z, at } }     a < b; at = the same clock as t; walk = Run.at
]]
local Config = require("../Config")

local Crack = {}

export type Hit = { a: number, b: number, x: number, z: number, at: number }

local STEP = 0.05

function Crack.ahead(
	line: any,
	traps: { any },
	t: number,
	clear: (number, number, number, number) -> boolean,
	walk: (any, number, number) -> (number, number, number, number)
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
	local out: { Hit } = {}
	if #ks < 2 then
		return out
	end
	local n = #ks
	local xs, zs, there = table.create(n, 0), table.create(n, 0), table.create(n, true)
	local snapped: { [any]: boolean } = {}
	-- always the same moments, whenever one looks: a crash at the edge does not come and go
	local first = math.ceil((t - line.began) / STEP)
	for i = first, first + math.floor(Config.CrackAhead / STEP) do
		local rel = i * STEP
		for j, k in ks do
			if there[j] then
				local own = rel - k * Config.Delay
				if own < 0 then
					zs[j] = -99
				else
					local x, z, _, c = walk(line.samples, own, cursor[k])
					xs[j], zs[j], cursor[k] = x, z, c
					for _, tr in traps do
						if
							tr.state == "set"
							and not snapped[tr]
							and there[j]
							and (x - tr.x) ^ 2 + (z - tr.z) ^ 2 < Config.SnapRange ^ 2
						then
							snapped[tr] = true
							there[j] = false
						end
					end
				end
			end
		end
		for j = 1, n do
			for m = j + 1, n do
				if
					there[j]
					and there[m]
					and zs[j] > 0
					and zs[m] > 0
					and (xs[j] - xs[m]) ^ 2 + (zs[j] - zs[m]) ^ 2 < Config.Close ^ 2
					and clear(xs[j], zs[j], xs[m], zs[m])
				then
					there[j], there[m] = false, false
					table.insert(out, {
						a = ks[j],
						b = ks[m],
						x = (xs[j] + xs[m]) / 2,
						z = (zs[j] + zs[m]) / 2,
						at = line.began + rel,
					})
				end
			end
		end
	end
	return out
end

return Crack
