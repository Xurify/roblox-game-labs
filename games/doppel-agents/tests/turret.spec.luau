--!strict
-- A turret punishes being seen. It must never follow someone who is hidden, down or just back.
local Config = require("../src/shared/Config")
local Turret = require("../src/shared/Sim/Turret")

local T = Config.Combat

local function sight(change: { [string]: any }?): Turret.Sight
	local s: any = { revealed = true, downed = false, safe = false, clear = true, dist = 10, drop = 6, aimed = 0 }
	for k, v in change or {} do
		s[k] = v
	end
	return s
end

return function(t, _ctx)
	t.test("a turret follows an exposed spy in the open", function()
		assert(Turret.step(sight(), T) == "aim")
	end)
	t.test("a turret lets go of a hidden, downed, covered, distant or freshly returned spy", function()
		for _, change in
			{
				{ revealed = false },
				{ downed = true },
				{ safe = true },
				{ clear = false },
				{ dist = T.TurretRange + 1 },
				{ drop = T.TurretFloor },
			} :: { { [string]: any } }
		do
			assert(Turret.step(sight(change), T) == "lose")
		end
	end)
	t.test("a turret rests after its burst, and protection outlasts its wind-up", function()
		assert(Turret.step(sight({ aimed = T.TurretActiveSeconds }), T) == "rest")
		assert(T.TurretRestSeconds > 0 and T.RespawnSafeSeconds > T.TurretSpinUp)
	end)
end
