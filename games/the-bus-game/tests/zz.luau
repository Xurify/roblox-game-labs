local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local process = require("@lune/process")
local styles = string.split(process.args[1], ",")
local n = tonumber(process.args[2]) or 1
local c = os.clock()
for i = 1, n do
	local r = Crews.play({
		bus = Plain.BusPlan,
		sample = Plain.Sample.plan,
		seed = i * 31,
		styles = styles,
		trips = tonumber(process.args[3]) or 5,
		new = true,
		hear = if n == 1
			then function(e, run)
				if
					e[1] ~= "moods"
					and e[1] ~= "work"
					and e[1] ~= "state"
					and e[1] ~= "carry"
					and e[1] ~= "say"
					and e[1] ~= "mug"
					and e[1] ~= "shop"
				then
					local s = ""
					for k, v in e[2] do
						s ..= " " .. k .. "=" .. (if type(v) == "table"
							then (v.id and "#" .. v.id or "{}")
							else tostring(v):sub(1, 8))
					end
					print(string.format("%.1f L%.0f %s%s", run.now, run.trip.lead, e[1], s))
				end
			end
			else nil,
	})
	local s, l = "", ""
	for _, x in r.seconds do
		s ..= math.floor(x) .. " "
	end
	for _, x in r.leads do
		l ..= math.floor(x) .. " "
	end
	print(
		i,
		"trips",
		r.trips,
		r.over or "ok",
		"sec",
		s,
		"lead",
		l,
		"box",
		r.boxed .. "/" .. r.aliens,
		"wrong",
		r.wrong,
		"kids",
		r.kids,
		"gave",
		r.gave .. "/" .. r.wants,
		"caught",
		r.caught,
		"gap",
		math.floor(r.gap),
		r.gaps,
		"band",
		table.concat(r.bands, "/"),
		"crowd",
		r.crowd,
		"coins",
		r.coins,
		"first",
		r.firstBoard,
		r.firstBox
	)
end
print(os.clock() - c)
