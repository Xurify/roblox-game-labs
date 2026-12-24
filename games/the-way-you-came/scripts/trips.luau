--!nocheck
-- "One more", measured: lune run scripts/trips [runs] [first night] [last night] [people]
-- wait = looks and waits, clumsy = the same, but late and wobbly. Of all runs: how many get person 1, 2, 3 ... out.
-- fails 2 = of those who came out with the first person, the share that does not bring the second. bold = looks on the
-- first trip and never again, right = never looked at all.
local process = require("@lune/process")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local Trips = require("../src/shared/Sim/Trips")
local RUNS = tonumber(process.args[1]) or 60
local A, B = tonumber(process.args[2]) or 1, tonumber(process.args[3]) or 12
local PEOPLE = tonumber(process.args[4]) or 4
for n = A, B do
	if n == 5 then
		continue
	end
	local h = Night.make(n)
	local lane = Bots.lane(h)
	local text = string.format("night %2d %3d studs", n, h.length)
	for _, how in { "wait", "clumsy", "bold", "right" } do
		local blind = how == "bold" or how == "right"
		local got, secs, died, tries = {}, 0, {}, 0
		while tries < RUNS * (if how == "right" then 6 else 1) and (how ~= "right" or (got[1] or 0) < RUNS) do
			tries += 1
			local o = Bots.play(h, how, 100 + tries, lane, if blind then 2 else PEOPLE)
			for i = 1, o.saved do
				got[i] = (got[i] or 0) + 1
			end
			secs += o.seconds
			if not o.out and how == "wait" then
				table.insert(
					died,
					if o.caught then `t{o.saved + 1} s{o.caught.s // 1} k{o.caught.k}` else `t{o.saved + 1} stuck`
				)
			end
		end
		local first = got[1] or 0
		if blind then
			text ..= string.format(
				" | %s fails 2: %s of %d",
				how,
				if first > 0 then string.format("%3d%%", (1 - (got[2] or 0) / first) * 100) else "  --",
				first
			)
		else
			text ..= ` | {how}`
			for i = 1, PEOPLE do
				text ..= string.format(" %3d", (got[i] or 0) / tries * 100)
			end
			text ..= string.format(" (%3ds)", secs / tries)
		end
		if #died > 0 and process.args[5] then
			text ..= "\n    " .. table.concat(died, ", ")
		end
	end
	local used, list = { h.person.room }, {}
	for trip = 2, PEOPLE do
		local p = Trips.next(h, trip, used)
		table.insert(used, p.room)
		table.insert(list, `{p.name} {h.rooms[p.room].kind} {p.length // 1}`)
	end
	print(text .. "\n    " .. table.concat(list, ", ") .. `  ({#Trips.places(h)} places)`)
end
