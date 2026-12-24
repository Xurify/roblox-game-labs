--!strict
--[[ Trouble: something lies across the road, and somebody has to get out. docs/contract.md, part 5.
  Trouble.new(kit, trouble) -> t      trouble = { id, at, seed }. at = 0: right here, where the bus stands now
  t:work(done, by)   t:done()   t:step(dt)   t:destroy()
What is wrong with the bus itself (BusPlan.FIX) runs by itself: nobody has to call step, and after destroy it still packs up.
Everything is built around the standing bus and asks the road by itself where that place is now. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Fx = require(script.Fx)
local Guard = require(script.Guard)
local Hurt = require(script.Hurt)
local KINDS = { tree = script.Tree, mud = script.Mud }
local FIXES: { [string]: ModuleScript } =
	{ tyre = script.Tyre, boil = script.Boil, lamps = script.Lamps, door = script.Jam }

local Trouble = {}
Trouble.__index = Trouble

function Trouble.new(kit: any, trouble: any): any
	local self: any = setmetatable({}, Trouble)
	self.kit = kit
	-- the glue wants a model it can roll along; ours moves by itself
	self.model = Instance.new("Model")
	self.model.Name = "Trouble"
	self.box = Instance.new("Folder")
	self.box.Name = "Trouble_" .. trouble.id
	self.box.Parent = kit.parent
	local plan: any, state: any = kit.plan(), kit.state()
	local leg: any = if plan and state then plan.legs[state.leg] else nil
	self.dist = if trouble.at > 0 and leg then trouble.at * leg.seconds * 46 else Fx.dist(kit)
	local plan_: any = plan or {}
	-- another look every time: the glue always says seed 1 for the bus itself
	local seed = if trouble.at > 0
		then trouble.seed or 1
		else (plan_.trip or 1) * 5 + (if state then state.leg or 1 else 1)
	if BusPlan.FIX[trouble.id] then
		self.dist, self.id = Fx.dist(kit), trouble.id
		-- from now on the repair says when the bus is well again
		Hurt.set(kit.bus, trouble.id, true)
		Hurt.held = trouble.id
		self.what = (require :: any)(FIXES[trouble.id] or FIXES.tyre).new(kit, self.box, seed)
		self.fix = true
		self:run()
		return self
	end
	-- the road has to be level there. In real trips it was not: the cobbles stood higher than the mud
	local road: any = kit.road
	if trouble.at > 0 and road and road.halt then
		pcall(road.halt, road, self.dist)
	end
	-- a kind nobody has drawn yet is mud
	self.what = (require :: any)(KINDS[trouble.id] or KINDS.mud).new(kit, self.box, seed)
	self.guard = Guard.new(self.box)
	return self
end
-- as long as the bus stands, the ground stands. Then the place it stood at goes back with the road, wherever the lane was
function Trouble.run(self: any)
	local base: CFrame? = nil
	Fx.run(function(dt: number)
		local frame = CFrame.identity
		if self.left then
			local now = Fx.frame(self.kit, self.dist)
			base = base or now:Inverse()
			frame = now * (base :: CFrame)
			self.left += dt
			if self.left > 7 or frame.Position.Magnitude > 170 then
				self.what:destroy()
				self.box:Destroy()
				return true
			end
		end
		self.what:step(dt, frame)
		return nil
	end)
end
-- done 0 to 1, by = who is at it right now
function Trouble.work(self: any, done: number, by: { number })
	self.k = done
	self.what:set(done, #by > 0 and done < 1, #by > 1)
end
function Trouble.done(self: any)
	if self.fix then
		return
	end
	self.what:open()
	self.guard:open()
end
function Trouble.step(self: any, dt: number)
	if self.fix then
		return
	end
	local frame = Fx.frame(self.kit, self.dist)
	self.what:step(dt, frame)
	self.guard:step(dt, frame)
end
function Trouble.destroy(self: any)
	if self.fix then
		self.left = self.left or 0.001
		self.what:leave()
		Hurt.held = nil
		if (self.k or 0) >= 1 then
			Hurt.set(self.kit.bus, self.id, false)
		end
		self.model:Destroy()
		return
	end
	self.guard:destroy()
	self.what:destroy()
	self.box:Destroy()
	self.model:Destroy()
end
-- made while the bus drives, long before anybody sees it
function Trouble.load()
	Fx.load()
	for _, list in { FIXES, KINDS } do
		for _, m in list do
			(require :: any)(m).load()
		end
	end
end

return Trouble
