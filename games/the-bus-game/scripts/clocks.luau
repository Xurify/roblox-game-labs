--!nocheck
-- How many problems with a clock one player alone has at the same moment: lune run scripts/clocks [runs] [style]
-- (in the storm wave the wishes wait, only what happens there counts)
-- A clock: a wish that is given up, a kid stiff with cold, a danger or trouble that is here, a fake on its way to the front, the storm wave
local args = require("@lune/process").args
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local PATIENT = { asleep = true, shelf = true, mine = true, draw = true, pencil = true }
local runs, style = tonumber(args[1]) or 8, args[2] or "careful"
print("trips     1     2     3     4+  | what the most common three were")
for _, from in { 1, 6, 11, 16 } do
	local time, all, what = { 0, 0, 0, 0 }, 0, {}
	for i = 1, runs do
		Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = { style },
			trips = 5,
			seed = i * 53 + from,
			from = from,
			new = from == 1,
			each = function(run, dt)
				local t = run.trip
				if t.phase ~= "road" and t.phase ~= "trouble" then
					return
				end
				local list = {}
				for _, r in t.riders do
					if r.frozen then
						table.insert(list, "frozen")
					elseif r.want and not PATIENT[r.want] and not r.up and not t.waving then
						if r.want ~= "fight" or r.rider.id < (r.with or 1e9) then
							table.insert(list, r.want)
						end
					end
				end
				if t.danger and t.danger.step == "here" then
					table.insert(list, t.danger.id)
				end
				if t.plot then
					table.insert(list, "plot")
				end
				if t.waving then
					table.insert(list, "wave")
				end
				all += dt
				local n = math.min(#list, 4)
				if n > 0 then
					time[n] += dt
				end
				if n > 2 then
					table.sort(list)
					local k = table.concat(list, "+")
					what[k] = (what[k] or 0) + dt
				end
			end,
		})
	end
	local best = {}
	for k, v in what do
		table.insert(best, { k, v })
	end
	table.sort(best, function(a, b)
		return a[2] > b[2]
	end)
	local line = string.format("%2d-%2d ", from, from + 4)
	for n = 1, 4 do
		line ..= string.format(" %4.1f%%", time[n] / all * 100)
	end
	for i = 1, math.min(4, #best) do
		line ..= string.format(" | %s %.0f s", best[i][1], best[i][2])
	end
	print(line)
end
