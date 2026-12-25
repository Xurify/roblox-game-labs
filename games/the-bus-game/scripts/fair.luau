--!nocheck
-- Simulated crews: lune run scripts/fair <part> <parts> [runs]. scripts/fair.py runs all parts at once and adds them up.
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local part, parts, runs =
	tonumber(process.args[1]) or 0, tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 300
local only = process.args[4]
local shift = tonumber(process.args[5]) or 0 -- other seeds: to see whether a close result was luck
local C, L = "careful", "careless"
-- name, crew, first trip, trips, nobody has played before
local CASES = {
	{ "careful x1, 1 to 5", { C }, 1, 5, true },
	{ "careful x2, 1 to 5", { C, C }, 1, 5, true },
	{ "careful x3, 1 to 5", { C, C, C }, 1, 5, true },
	{ "careful x4, 1 to 5", { C, C, C, C }, 1, 5, true },
	{ "careless x1, 1 to 5", { L }, 1, 5, true },
	{ "careless x2, 1 to 5", { L, L }, 1, 5, true },
	{ "careless x3, 1 to 5", { L, L, L }, 1, 5, true },
	{ "careless x4, 1 to 5", { L, L, L, L }, 1, 5, true },
	{ "careful x1, 6 to 10", { C }, 6, 5 },
	{ "careful x2, 6 to 10", { C, C }, 6, 5 },
	{ "careful x3, 6 to 10", { C, C, C }, 6, 5 },
	{ "careful x4, 6 to 10", { C, C, C, C }, 6, 5 },
	{ "random x2, 1 to 5", { "random", "random" }, 1, 5, true },
	{ "careful x2 + idle", { C, C, "idle" }, 1, 5, true },
	{ "careful x2 + spoiler", { C, C, "spoiler" }, 1, 5, true },
	{ "solo trip 3", { C }, 3, 1 },
	{ "solo trip 5", { C }, 5, 1 },
	{ "careful x1, 11 to 15", { C }, 11, 5 },
	{ "careful x2, 11 to 15", { C, C }, 11, 5 },
	{ "careful x3, 11 to 15", { C, C, C }, 11, 5 },
	{ "careful x4, 11 to 15", { C, C, C, C }, 11, 5 },
	{ "careful x1, 16 to 20", { C }, 16, 5 },
	{ "careful x2, 16 to 20", { C, C }, 16, 5 },
	{ "careful x3, 16 to 20", { C, C, C }, 16, 5 },
	{ "careful x4, 16 to 20", { C, C, C, C }, 16, 5 },
}
for c, case in CASES do
	if only and only ~= "" and not string.find(case[1], only, 1, true) then
		continue
	end
	local s = {}
	local function add(k, v)
		s[k] = (s[k] or 0) + v
	end
	for i = 1, runs do
		if i % parts == part then
			local r = Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = case[2],
				trips = case[4],
				seed = (i + shift) * 37 + c * 1009,
				from = case[3],
				new = case[5],
			})
			add("n", 1)
			add("done", if r.trips >= case[4] then 1 else 0)
			add("storm", if r.over == "storm" then 1 else 0)
			add("scared", if r.over == "courage" then 1 else 0)
			add("fired", if r.over == "fired" then 1 else 0)
			add("late", if r.over == "time" then 1 else 0)
			add("trips", r.trips)
			add("float", if r.trips >= 3 or r.floated then 1 else 0)
			for t, x in r.seconds do
				if case[5] and t == 1 then
					add("first", x)
					add("firstN", 1)
				else
					add("sec", x)
					add("secN", 1)
				end
			end
			for _, x in r.leads do
				add("lead", x)
			end
			for i, x in r.tries do
				if i <= 4 then
					add("try" .. i, 1)
					add("free" .. i, r.freed[i])
				end
			end
			for _, x in r.lows do
				add("low", x)
			end
			for _, h in r.hunted do
				add("hunts", if h then 1 else 0)
				add("tripsN", 1)
			end
			for _, k in
				{
					"aliens",
					"boxed",
					"wrong",
					"gave",
					"wants",
					"kids",
					"caught",
					"coins",
					"gaps",
					"crowd",
					"at",
					"curls",
					"slowUp",
					"dangers",
					"dangersWrong",
					"scaredBy",
					"bumps",
					"songs",
					"mugs",
				}
			do
				add(k, r[k] or 0)
			end
			add("few", r.bands[1])
			add("good", r.bands[2])
			add("many", r.bands[3])
			add("box90", if r.firstBox and r.firstBox <= 90 then 1 else 0)
			add("board", if r.firstBoard and r.firstBoard <= 30 then 1 else 0)
			s.gap = math.max(s.gap or 0, r.gap)
			s.dead = math.max(s.dead or 0, r.dead)
		end
	end
	local out = { c, case[1] }
	for k, v in s do
		table.insert(out, k .. "=" .. v)
	end
	print(table.concat(out, "|"))
end
