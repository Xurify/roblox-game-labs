--!strict
--[[ CrewLater: what simulated players do about the things that came last: the copycat (Sim/Copycat). As in Crews they only use what
a real one can see and hear, take time to notice, and miss things.
  CrewLater.hear(crew, topic, data, now)
  CrewLater.tasks(bot, trip, add, moves)      moves = go, act, sleep, me, empty of Crews ]]
local CrewLater = {}

function CrewLater.hear(crew: any, topic: string, d: any, now: number)
	if topic == "copycat" then
		if d.step == "on" then
			crew.copy = { since = now, known = false }
		elseif d.step == "off" then
			crew.copy = nil
		end
	elseif topic == "state" and d.state.phase == "workshop" then
		crew.copy = nil
	end
end

local function copycat(self: any, trip: any, add: any, moves: any)
	local seen, c = self.crew.copy, trip.copycat
	if not seen or not c or c.step ~= "on" or self.name == "idle" or self.name == "spoiler" then
		return
	end
	-- two of the same coat are plain to see for whoever looks up from the work
	if not seen.known and trip.t - seen.since > 6 then
		seen.known = self.rng:chance(if self.name == "random" then 0.02 else self.style.watch * 0.05)
	end
	if not seen.known or trip.danger or trip.waving or trip.phase == "caught" then
		return
	end
	add("copycat", c.at, 4.6, function()
		if not moves.empty(self) then
			return
		end
		for _ = 1, 4 do
			if trip.copycat ~= c or c.step ~= "on" then
				return
			end
			moves.go(self, c.at, 4)
			moves.sleep(self, 0.25)
			moves.act(self, "use", "check:900")
			if c.looks[self.user] then
				moves.sleep(self, trip.tune.CHECK_LOOK + self.style.see * 0.35)
				moves.act(self, "use", "grab:900")
				moves.sleep(self, 0.3)
				return
			end
		end
	end)
end

function CrewLater.tasks(self: any, trip: any, add: any, moves: any)
	copycat(self, trip, add, moves)
end

return CrewLater
