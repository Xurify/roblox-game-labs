-- When is which step of the stories told? Whole careers, everything answered: lune run scripts/stories [careers]
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Plan = require("../src/shared/Sim/Plan")
local Run = require("../src/shared/Sim/Run")
local Stories = require("../src/shared/Sim/Stories")
local Trip = require("../src/shared/Sim/Trip")
local many = tonumber(process.args[1]) or 150
local when, none, docks = {}, {}, 0
for seed = 1, many do
	local kept = { stories = { ira = 1 }, lean = seed % 2 * 2 - 1 } :: any
	for number = 2, 60 do
		local x: any
		for dice = 0, Run.DRAWS do -- as Run.prepare does it
			local plan, secret = Plan.make({
				seed = seed * 7 + (number - 1) // 5 * 5 * 13 + dice * 7907,
				trip = number,
				players = 1 + seed % 4,
				parts = {},
			})
			x = Trip.new(plan, secret, { { user = 1, animal = "bear", stripe = 1 } }, {
				bus = Plain.BusPlan,
				now = 0,
				seed = seed,
				stories = kept.stories,
				trainee = kept.trainee,
				lean = kept.lean,
				choice = kept.choice,
				lastly = kept.lastly,
				fakes = if number > 20 then "back" else nil,
			})
			if not Stories.waits(x) then
				break
			end
		end
		kept.lastly = nil
		for _, l in x.plan.legs do
			docks += if number <= 10 and l.stop.home == "fam_16" then 1 else 0
		end
		if x.bossLeg and Stories.asks(x) then
			kept.trainee = "driver"
		elseif x.tale then
			local id, n = x.tale.id, x.tale.n
			kept.stories[id], kept.lastly = n, id
			if id == "nika" and n == 4 then
				kept.choice = if kept.lean > 0 then "back" else "keep"
			end
			when[id .. n] = when[id .. n] or {}
			table.insert(when[id .. n], number)
		else
			none[number] = (none[number] or 0) + 1
		end
	end
end
local names = {}
for name in when do
	table.insert(names, name)
end
table.sort(names)
print("step      told   half by   nine of ten by   latest")
for _, name in names do
	local l = when[name]
	table.sort(l)
	local function by(k: number): string
		return tostring(l[math.ceil(many * k)] or "-")
	end
	print(string.format("%-9s %3d%%   %4s      %4s            %d", name, #l * 100 // many, by(0.5), by(0.9), l[#l]))
end
print(string.format("the dock: on %.0f%% of the trips 2 to 10", docks / many / 9 * 100))

local free = {}
for number = 2, 60 do
	table.insert(free, number .. ":" .. (none[number] or 0) * 100 // many)
end
print("% of careers with no step on a trip  " .. table.concat(free, " "))
