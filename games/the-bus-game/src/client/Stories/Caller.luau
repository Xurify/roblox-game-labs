--!strict
--[[ Caller: whoever stands at the school in the coat of Arthur Cole (the rules: Shared/Sim/Caller). A part of client/Stories; `self` is its
tale and U what it lends. look 1 = really him, the others have one thing wrong with them (Folk/Grown/Boss).
  Caller(U) -> { sync(tale), hear(tale, d), offers(tale, add) } ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Rules = require(ReplicatedStorage.Shared.Sim.Stories)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local AT: Vector3 = Rules.spots(BusPlan).door
local OUTWARD = ang(0, math.pi / 2, 0) -- somebody outside who looks at the bus

return function(U: any): any
	local Caller = {}
	local call = U.call

	local function comes(self: any, look: number, now: boolean)
		U.enter(
			self,
			"caller",
			"heron",
			look,
			{ grown = true },
			if now then cf(AT) * OUTWARD else cf(AT + v3(9, 0, 5)) * OUTWARD,
			true,
			function(f: any)
				if not now then
					U.walk(f, { AT }, OUTWARD, 6, function()
						call(f, "start", "write", 2.4)
					end)
				end
			end
		)
	end
	function Caller.sync(self: any)
		local state = self.state
		if state.callerLook then
			task.spawn(function()
				pcall(self.kit.folk.load, { { kind = "heron", look = state.callerLook, grown = true } })
			end)
		end
		if state.caller and not state.caller.how then
			comes(self, state.caller.look, true)
		end
	end
	function Caller.hear(self: any, d: any)
		if d.step == "on" then
			comes(self, d.look, false)
			return
		end
		local p = self.people.caller
		if not p or p.gone then
			return
		end
		if d.step == "did" and d.real then
			call(p.f, "start", "write", 2.4)
			local pleased = d.how == "yes"
			self.kit.sound(if pleased then "boss_tick" else "boss_cross", AT)
			task.delay(3, U.leaves, self, "caller")
		elseif d.step == "did" and d.how == "yes" then
			self.kit.sound("boss_tick", AT)
			task.delay(3, U.leaves, self, "caller")
		elseif d.step == "did" then
			-- found out: the coat falls together, and what was in it looks at its feet and goes
			self.kit.sound("alien_got", AT)
			call(p.f, "plop", function()
				task.delay(2.6, U.leaves, self, "caller")
			end)
		elseif d.step == "off" then
			U.leaves(self, "caller")
		end
	end
	function Caller.offers(self: any, add: (string, any, string, any?) -> ())
		local state = self.state
		if state.phase ~= "stop" or not state.caller or not state.caller.ask then
			return
		end
		local p = self.people.caller
		add("caller:yes", AT + v3(0, 1.8, 0), "caller_yes", {
			range = 12,
			rim = p and p.f.model,
			alt = {
				icon = "caller_no",
				act = function()
					self.kit.ask("use", "caller:no")
				end,
			},
		})
	end
	return Caller
end
