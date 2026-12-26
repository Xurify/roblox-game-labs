--!strict
-- The signature moment: break the line of sight, change, and the guard walks past.
local Chase = require("../src/shared/Sim/Chase")
local Config = require("../src/shared/Config")
local SpyBrain = require("../src/shared/Sim/SpyBrain")
local Suspicion = require("../src/shared/Sim/Suspicion")

local T = Config.Chase

local function run(seenFor: number, changeAt: number?, distance: number?): (string, number)
	local s = Chase.new()
	local t = 0
	while t < 120 do
		t += 0.1
		local changed = changeAt ~= nil and math.abs(t - changeAt) < 0.05
		local out = Chase.step(s, { seen = t < seenFor, distance = distance or 20, changed = changed }, 0.1, T)
		if out and out ~= "start" and out ~= "sawchange" then
			return out, t
		end
	end
	return "none", t
end

return function(t, _ctx)
	t.test("changing out of sight vanishes at once", function()
		local out, at = run(3, 4)
		assert(out == "vanished" and at < 5, out .. " at " .. at)
	end)
	t.test("changing in plain sight does not help", function()
		local out, at = run(300, 2, 20)
		assert(out == "lost" and at >= T.MaxSeconds - 1, out .. " at " .. at)
	end)
	t.test("hiding alone works, but slowly", function()
		local out, at = run(3)
		assert(out == "lost" and math.abs(at - 3 - T.LoseSeconds) < 0.5, out .. " at " .. at)
	end)
	t.test("standing still gets you caught", function()
		local out = run(50, nil, 2)
		assert(out == "caught", out)
	end)
	t.test("speeds: rookies can walk away, later guards need a sprint or a corner", function()
		assert(T.SpotSeconds >= 0.7)
		assert(T.RookieSpeed < Config.Movement.WalkSpeed)
		assert(T.Speed > Config.Movement.WalkSpeed and T.Speed < Config.Movement.SprintSpeed)
	end)
	t.test("rivals leave the prizes to a beginner for a while, then compete", function()
		local early = SpyBrain.patience(true, 10, 5, Config.Bots)
		assert(not early.vault and not early.case)
		local late = SpyBrain.patience(true, Config.Bots.RookieVaultGrace, Config.Bots.RookieCaseGrace, Config.Bots)
		assert(late.vault and late.case)
		local pros = SpyBrain.patience(false, 0, 0, Config.Bots)
		assert(pros.vault and pros.case)
	end)
	t.test("heat rises when carrying or chased, accusing a rival unmasks them, banners wait during chases", function()
		local st = Suspicion.new()
		Suspicion.step(st, {
			sprinting = false,
			trespassing = false,
			hacking = false,
			cracking = false,
			carrying = true,
			chased = true,
			watchers = 1,
			sprintMul = 1,
		}, 2.0, Config.Suspicion)
		assert(st.heat >= 25, "heat climbs while carrying the case under eyes, got " .. tostring(st.heat))
		-- Carrying calmly while unseen must NOT auto-expose you; it decays slowly instead.
		local unseen = Suspicion.new()
		unseen.heat = 20
		Suspicion.step(unseen, {
			sprinting = false,
			trespassing = false,
			hacking = false,
			cracking = false,
			carrying = true,
			chased = false,
			watchers = 0,
			sprintMul = 1,
		}, 2.0, Config.Suspicion)
		assert(unseen.heat < 20 and unseen.heat > 13, "unseen carry slows decay without auto-exposing")

		local hit = Suspicion.accuse(true, false, Config.Suspicion)
		assert(hit.hit and hit.cred > 0 and hit.exposeSeconds > 0, "true accusation unmasks rival")
		local miss = Suspicion.accuse(false, false, Config.Suspicion)
		assert(not miss.hit and miss.heatPenalty >= 25, "false accusation spikes heat")

		assert(not Suspicion.bannerAllowedDuringChase("vault", true), "vault banner suppressed during chase")
		assert(not Suspicion.bannerAllowedDuringChase("rankup", true), "rankup banner suppressed during chase")
		assert(Suspicion.bannerAllowedDuringChase("exposed", true), "exposed alert allowed during chase")
		assert(Suspicion.bannerAllowedDuringChase("vault", false), "vault banner allowed when calm")
	end)
end
