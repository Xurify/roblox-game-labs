--!strict
--[[ Cloth: a cloth lies over the chest with the lever until the water comes for the first time. Whoever takes the lever then pulls it off,
once; a crew in which somebody has seen the water never has it again.
A piece of Sim/Trip: H is what Trip lends it.
  tell "cloth" { by? }     it is off ]]

return function(H: any): any
	local Cloth = {}
	function Cloth.new(self: any, _: any, env: any)
		self.cloth = env.seenWater ~= true and self.plan.trip <= self.tune.CLOTH_TILL
	end
	function Cloth.step(self: any)
		if not self.cloth then
			return
		end
		local h = self.holds.lever
		if h or self.mode ~= "wheels" then
			self.cloth = false
			H.tell(self, "cloth", { by = if h then next(h.by) else nil })
		end
	end
	function Cloth.state(self: any, state: any)
		state.cloth = self.cloth
	end
	function Cloth.test(self: any, what: string, value: any): boolean?
		if what == "pull" and value then
			-- the lever is wanted now, on any road
			if self.phase == "road" and not self.pullTo and value ~= self.water then
				self.pullTo, self.pullTill = value, self.t + self.tune.DIVE_LEVER
				H.tell(self, "mode", { to = value, pull = "now" })
			end
			return true
		elseif what ~= "cloth" then
			return nil
		end
		self.cloth = true
		H.tell(self, "cloth", { on = true })
		return true
	end
	return Cloth
end
