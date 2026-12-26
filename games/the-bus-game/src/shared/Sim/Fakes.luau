--!strict
--[[ Fakes: trip 20, when the second bus is whole again and the ship waits over the road. Two levers come down over the windscreen, and
the crew decides by holding the same one together: the kids get their real cards back and we bring them home, or they go with the
ship (docs/kyuti-story.md, "Trip 20"). Both pay the same, and Benno comes home either way.
Used by Sim/Air: hold "fakes:1" (bring them home), "fakes:2" (let them go). ]]
local Stories = require("./Stories")

local Fakes = {}
Fakes.ENDS = { Stories.BACK, Stories.SHIP }
Fakes.HOLD = 3 -- seconds, everybody together
Fakes.AWAY = 25 -- whoever has not touched anything for so long is not waited for
Fakes.MOST = 45 -- then the lever with more paws on it counts, and with none they go with the ship

function Fakes.begin(w: any)
	w.k, w.which, w.hands, w.toldAt = 0, nil, { 0, 0 }, 0
end
-- what Air.hold gives back: it never ends by itself, `step` decides
function Fakes.hold(self: any, n: number): { any }?
	local at = Stories.spots(self.bus).levers[n]
	return if at then { math.huge, at, 6 } else nil
end

-- gives back one of Fakes.ENDS as soon as it is decided
function Fakes.step(self: any, H: any, w: any, dt: number): string?
	if w.force then
		return w.force
	end
	local levers = Stories.spots(self.bus).levers
	local need, hands = 0, { 0, 0 }
	for user, m in self.members do
		if m.late or m.curled then
			continue
		end
		local on = false
		for n = 1, 2 do
			local h = self.holds["fakes:" .. n]
			if h and h.by[user] and H.near(self, m, levers[n], 6) then
				hands[n] += 1
				on = true
			end
		end
		need += if on or self.t - m.last < Fakes.AWAY then 1 else 0
	end
	local which = if hands[1] > 0 and hands[1] >= need then 1 elseif hands[2] > 0 and hands[2] >= need then 2 else nil
	if which and which == w.which then
		w.k = math.min(1, w.k + dt / Fakes.HOLD)
	elseif which then
		w.which, w.k = which, 0
	else
		w.k = math.max(0, w.k - dt)
		w.which = if w.k > 0 then w.which else nil
	end
	local new = hands[1] ~= w.hands[1] or hands[2] ~= w.hands[2]
	if new or w.k > 0 and self.t > w.toldAt then
		w.hands, w.toldAt = hands, self.t + 0.2
		H.tell(self, "wreck", { step = "lever", which = w.which, k = w.k, hands = hands, need = need })
	end
	if w.k >= 1 and w.which then
		return Fakes.ENDS[w.which]
	elseif self.t - w.since > Fakes.MOST then
		return if hands[1] > hands[2] then Stories.BACK else Stories.SHIP
	end
	return nil
end

return Fakes
