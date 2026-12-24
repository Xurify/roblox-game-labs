--!strict
--[[ Trouble: something lies across the road, and somebody has to get out. docs/contract.md, part 5.
  Trouble.new(kit, trouble) -> t      trouble = { id, at, seed }. at = 0: right here, where the bus stands now
  t:work(done, by)   t:done()   t:step(dt)   t:destroy()
Everything is built around the standing bus and asks the road by itself where that place is now. ]]
local Fx = require(script.Fx)
local Guard = require(script.Guard)
local KINDS = { tree = script.Tree, mud = script.Mud }

local Trouble = {}
Trouble.__index = Trouble

function Trouble.new(kit: any, trouble: any): any
	local self: any = setmetatable({}, Trouble)
	self.kit = kit
	-- the glue wants a model it can roll along; ours moves by itself
	self.model = Instance.new("Model")
	self.model.Name = "Trouble"
	do -- PROBE
		local p = Instance.new("Part")
		p.Anchored, p.Transparency, p.CanCollide, p.Size = true, 1, false, Vector3.one
		p.CFrame = CFrame.new(0, -1.5, -40)
		p.Parent = self.model
		self.probe = p
	end
	self.box = Instance.new("Folder")
	self.box.Name = "Trouble_" .. trouble.id
	self.box.Parent = kit.parent
	local plan: any, state: any = kit.plan(), kit.state()
	local leg: any = if plan and state then plan.legs[state.leg] else nil
	self.dist = if trouble.at > 0 and leg then trouble.at * leg.seconds * 46 else Fx.dist(kit)
	-- a kind nobody has drawn yet is mud
	self.what = (require :: any)(KINDS[trouble.id] or KINDS.mud).new(kit, self.box)
	self.guard = Guard.new(self.box)
	return self
end
-- done 0 to 1, by = who is at it right now
function Trouble.work(self: any, done: number, by: { number })
	self.what:set(done, #by > 0 and done < 1, #by > 1)
end
function Trouble.done(self: any)
	self.what:open()
	self.guard:open()
end
function Trouble.step(self: any, dt: number)
	local st = self.kit.state() -- PROBE
	if st.phase == "trouble" and st.work and st.work.done > 0.2 and not self.told then
		self.told = true
		print(
			"PROBE ride",
			self.probe.Position - Vector3.new(0, -1.5, -40),
			"mine",
			Fx.frame(self.kit, self.dist).Position,
			"dist",
			self.dist,
			Fx.dist(self.kit),
			st.dist
		)
	end
	local frame = Fx.frame(self.kit, self.dist)
	self.what:step(dt, frame)
	self.guard:step(dt, frame)
end
function Trouble.destroy(self: any)
	self.guard:destroy()
	self.what:destroy()
	self.box:Destroy()
	self.model:Destroy()
end
-- made while the bus drives, long before anybody sees it
function Trouble.load()
	Fx.load()
	for _, m in KINDS do
		(require :: any)(m).load()
	end
end

return Trouble
