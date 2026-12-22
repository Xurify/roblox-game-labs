--!strict
-- The signature moment: break the line of sight, change, and the guard walks past.
local Chase = require("../src/shared/Sim/Chase")
local Config = require("../src/shared/Config")
local SpyBrain = require("../src/shared/Sim/SpyBrain")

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
end
