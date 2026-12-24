--!strict
--[[ Trouble: something lies across the road, and somebody has to get out. docs/contract.md, part 5.
  Trouble.new(kit, trouble) -> t      trouble = { id, at, seed }. at = 0: right here, where the bus stands now
  t:work(done, by)   t:done()   t:step(dt)   t:destroy()
Everything is built around the standing bus and asks the road by itself where that place is now. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Fx = require(script.Fx)
local Guard = require(script.Guard)
local KINDS = { tree = script.Tree, mud = script.Mud }

local Trouble = {}
Trouble.__index = Trouble

function Trouble.new(kit: any, trouble: any): any
	if BusPlan.FIX[trouble.id] and not KINDS[trouble.id] then
		-- the bus itself is broken (tyre, boil, lamps, door). Nobody has drawn that yet: the stand-in shows it
		return (require :: any)(script.Parent.Plain.Trouble).new(kit, trouble)
	end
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
