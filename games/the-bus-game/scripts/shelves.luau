--!nocheck
-- What simulated crews do with the kids' things: lune run scripts/shelves [runs] [first trip] [trips] [style] [players]
-- The numbers are for one trip. Several of these can run at the same time
local process = require("@lune/process")
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local arg = process.args
local runs, from, trips = tonumber(arg[1]) or 10, tonumber(arg[2]) or 16, tonumber(arg[3]) or 5
for _, style in if arg[4] then { arg[4] } else { "careful", "careless" } do
	for players = tonumber(arg[5]) or 1, tonumber(arg[5]) or 4 do
		local s, n, last = {}, 0, nil
		local function sum(trip)
			n += 1
			for _, k in { "up", "fell", "forgotten", "thanks", "claims", "fooled", "gave" } do
				s[k] = (s[k] or 0) + (trip.stats[k] or 0)
			end
		end
		for i = 1, runs do
			local held, late = {}, {}
			local r = Crews.play({
				bus = Plain.BusPlan,
				sample = Plain.Sample.plan,
				styles = table.create(players, style),
				trips = trips,
				seed = i * 53 + players,
				from = from,
				each = function(run)
					last = run.trip
				end,
				hear = function(e, run)
					local topic, d = e[1], e[2]
					if topic == "want" and (d.want == "shelf" or d.want == "mine") then
						s["asks " .. d.want] = (s["asks " .. d.want] or 0) + 1
						if d.want == "mine" and run.trip.phase == "stop" then
							late[d.id] = run.now
						end
					elseif topic == "off" and late[d.id] then
						table.insert(held, run.now - late[d.id])
						late[d.id] = nil
					elseif topic == "shelf" and #d.stands > 0 then
						s.stood = (s.stood or 0) + 1
					elseif topic == "ticket" and d and e[3] == 1 then
						sum(last)
					elseif topic == "over" and e[3] == 1 then
						sum(last)
					end
				end,
			})
			s.done = (s.done or 0) + (if r.trips >= trips then 1 else 0)
			for _, x in held do
				s["seconds at the door"] = (s["seconds at the door"] or 0) + x
				s["waited at the door"] = (s["waited at the door"] or 0) + 1
			end
		end
		s["seconds at the door"] = (s["seconds at the door"] or 0) / math.max(1, s["waited at the door"] or 0) * n
		local out = {}
		for k, v in s do
			table.insert(out, string.format("%s %.2f", k, if k == "done" then v / runs else v / n))
		end
		table.sort(out)
		print(style, players, table.concat(out, ", "))
	end
end
