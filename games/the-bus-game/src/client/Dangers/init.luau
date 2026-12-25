--!strict
--[[ Dangers: each has one rule of its own, a sign before it, and two endings worth seeing. docs/dangers.md, contract.md part 5.
  Dangers.new(kit, danger) -> d       danger = { id, at?, dist?, n?, kid? }, what the server says with the sign
  d:sign()  d:here(at?)  d:right(by?)  d:wrong()  d:kind(by?)  d:gone()  d:step(dt)  d:destroy()
The server says "wrong" and "gone" in one breath, but the scene takes a few seconds. So a danger plays its end by itself, also
when nobody steps it any more; destroy() after gone() only means: when you are ready. ]]
local Fx = require(script.Parent.Trouble.Fx)
local KINDS: { [string]: ModuleScript } = {
	hitchhiker = script.Hitchhiker,
	tapper = script.Tapper,
	fire = script.Fire,
	lanternfish = script.LanternFish,
	substitute = script.Substitute,
	otherbus = script.OtherBus,
	boots = script.Boots,
	falsestation = script.FalseStation,
	eye = script.Eye,
	light = script.Light,
}

local Dangers = {}
Dangers.__index = Dangers

-- only one at a time: a new sign ends what is left of the last one
local now: any = nil

local function close(self: any)
	if self.closed then
		return
	end
	self.closed = true
	if now == self then
		now = nil
	end
	if self.what then
		self.what:destroy()
	end
	self.box:Destroy()
	self.model:Destroy()
end

function Dangers.new(kit: any, danger: any): any
	if now then
		close(now)
	end
	local self: any = setmetatable({}, Dangers)
	-- the glue moves this one along the road. It is empty: what is mine asks the road by itself
	self.model = Instance.new("Model")
	self.model.Name = danger.id
	self.model.Parent = kit.parent
	self.box = Instance.new("Folder")
	self.box.Name = "Danger_" .. danger.id
	self.box.Parent = kit.parent
	local m = KINDS[danger.id]
	self.what = if m then (require :: any)(m).new(kit, danger, self.box) else nil
	self.ended = false
	now = self
	Fx.run(function(dt)
		if self.closed then
			return true
		end
		if not self.what then
			return self.ended
		end
		local ok, over = pcall(self.what.step, self.what, dt)
		if not ok then
			warn("danger " .. danger.id .. ": " .. tostring(over))
		end
		if not ok or over then
			close(self)
			return true
		end
		return false
	end)
	return self
end
for _, name in { "sign", "here", "right", "wrong", "kind" } do
	(Dangers :: any)[name] = function(self: any, ...)
		local f = self.what and self.what[name]
		if f and not self.closed then
			f(self.what, ...)
		end
	end
end
function Dangers.gone(self: any)
	self.ended = true
	-- nobody has answered it, the storm came first
	local mode = self.what and self.what.mode
	if mode == "wait" or mode == "near" or mode == "here" or mode == "sign" or mode == "burn" or mode == nil then
		close(self)
	end
end
function Dangers.step(_: any, _: number) end
function Dangers.destroy(self: any)
	if not self.ended then
		close(self)
	end
end
function Dangers.load()
	Fx.load()
	require(script.Fire).load()
end

return Dangers
