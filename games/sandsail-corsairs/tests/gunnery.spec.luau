-- The marked volley: a warning you can always act on, and a price for not acting.
local W = require("./_deps")
local Gunnery = require("../src/shared/Sim/Gunnery")
local ShipMotion = require("../src/shared/Sim/ShipMotion")
local Wreck = require("../src/shared/Sim/Wreck")
local C = W.Config.Combat

-- Sail at full speed, take `react` seconds to notice, then hold `input` until the balls land.
local function volley(tier: number, react: number, input)
	local S = W.Config.ShipStats
	local top = S.speedBase + S.speedPerTier * tier
	local stats =
		{ maxSpeed = top, accel = top / S.accelSeconds, turnRate = math.rad(S.turnBase + S.turnPerTier * tier) }
	local s = { x = 0, z = 0, heading = 0.4, speed = top }
	local secs = C.MarkSeconds + Gunnery.flight(90, C.CannonballSpeed)
	local mark = Gunnery.mark(s, secs)
	local dt, t = 1 / 60, 0
	while t < secs do
		s = ShipMotion.step(s, if t < react then { throttle = 1, steer = 0 } else input, stats, dt)
		t += dt
	end
	return Gunnery.caught(mark, s.x, s.z, C.MarkRadius)
end

return function(t, _ctx)
	t.test("a marked volley lands on a ship that holds its course", function()
		for tier = 1, 10, 3 do
			t.ok(volley(tier, 99, { throttle = 1, steer = 0 }), "tier " .. tier)
		end
	end)

	t.test("braking or turning within 0.7 s dodges it at every tier", function()
		for tier = 1, 10, 3 do
			t.ok(not volley(tier, 0.7, { throttle = -0.4, steer = 0 }), "brake, tier " .. tier)
			t.ok(not volley(tier, 0.7, { throttle = 1, steer = 1 }), "turn, tier " .. tier)
		end
	end)

	t.test("turning at the last moment is too late", function()
		t.ok(volley(1, C.MarkSeconds, { throttle = 1, steer = 1 }), "caught")
	end)

	t.test("marked volleys deal the same damage per second as before", function()
		for _, sector in W.Config.Sectors do
			local every, mul = Gunnery.cycle(sector.raider.reload, C.MarkSeconds, C.MarkRest)
			t.ok(every >= C.MarkSeconds + C.MarkRest, "room to breathe")
			t.ok(math.abs(mul / every - 1 / sector.raider.reload) < 1e-6, "same rate")
		end
	end)

	t.test("legs go one at a time and each side keeps one", function()
		t.eq(Gunnery.legsLost(1, 3, C.LegSteps), 0, "whole")
		t.eq(Gunnery.legsLost(0.5, 3, C.LegSteps), 1, "first")
		t.eq(Gunnery.legsLost(0.1, 3, C.LegSteps), 2, "second")
		t.eq(Gunnery.legsLost(0, 1, C.LegSteps), 0, "never the last pair")
	end)

	t.test("a raider on its last legs can be walked over, a whole or a sunk one cannot", function()
		t.ok(not Gunnery.lame(1, C.LegSteps) and not Gunnery.lame(0.5, C.LegSteps), "still fighting")
		t.ok(Gunnery.lame(0.3, C.LegSteps), "crawling")
		t.ok(not Gunnery.lame(0, C.LegSteps), "gone")
		local T = C.Trample
		local s = { x = 0, z = 0, heading = 0, speed = 30 }
		t.ok(Gunnery.tramples(s, 4, 22, T), "dead ahead")
		t.ok(not Gunnery.tramples(s, 40, 22, T), "passing beside it")
		t.ok(not Gunnery.tramples(s, 0, 80, T), "too far")
		t.ok(not Gunnery.tramples({ x = 0, z = 0, heading = 0, speed = 5 }, 0, 22, T), "drifting")
		t.ok(Gunnery.tramples({ x = 0, z = 0, heading = math.pi / 2, speed = 30 }, 22, 3, T), "any heading")
	end)

	t.test("every starter walker outruns a crawling raider", function()
		local S = W.Config.ShipStats
		t.ok(S.speedBase + S.speedPerTier >= C.Trample.Crawl * 2, "easily")
	end)

	t.test("holding W alone walks you over a crawling raider from any side", function()
		local T = C.Trample
		local S = W.Config.ShipStats
		local top = S.speedBase + S.speedPerTier
		local stats = { maxSpeed = top, accel = top / S.accelSeconds, turnRate = math.rad(S.turnBase + S.turnPerTier) }
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local s = { x = 0, z = 0, heading = 0, speed = stats.maxSpeed }
			local x, z = math.sin(a) * 100, math.cos(a) * 100
			local took = nil
			for step = 1, T.HoldFire * 30 do
				s = ShipMotion.step(s, ShipMotion.bearDown(s, x, z, { throttle = 1, steer = 0 }), stats, 1 / 30)
				if Gunnery.tramples(s, x, z, T) then
					took = step / 30
					break
				end
			end
			t.ok(took ~= nil and took < 14, string.format("from %d degrees: %s", i * 30, tostring(took)))
		end
		local away = ShipMotion.bearDown(
			{ x = 0, z = 0, heading = 0, speed = 20 },
			50,
			50,
			{ throttle = 1, steer = -1 }
		)
		t.eq(away.steer, -1, "you can still turn away")
	end)

	t.test("each lost leg slows a raider, and it can still walk", function()
		t.eq(Gunnery.limp(0, C.LimpPerLeg), 1, "whole")
		local one, two = Gunnery.limp(1, C.LimpPerLeg), Gunnery.limp(2, C.LimpPerLeg)
		t.ok(one < 1 and two < one, "slower each time")
		t.ok(Gunnery.limp(9, C.LimpPerLeg) >= 0.5, "never crawls")
	end)

	t.test("shots report snapped legs and duel score banner stays short", function()
		t.eq(Gunnery.legHit(1.0, 0.8, 2, C.LegSteps), 0, "glancing shot keeps legs")
		t.eq(Gunnery.legHit(0.8, 0.6, 2, C.LegSteps), 1, "crossing first threshold snaps one leg")
		t.eq(Gunnery.legHit(0.6, 0.25, 2, C.LegSteps), 1, "crossing second threshold snaps another leg")
		local banner = Wreck.duelBanner("Capt. Ironvane Redbeard", 2, 1)
		t.ok(#banner.line <= 20, "compact duel score: " .. banner.line)
		t.ok(banner.duration <= 2.5, "short display duration")
	end)
end
