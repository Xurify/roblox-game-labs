--!strict
--[[ Puppet: a figure of Folk that somebody carries, tips over or hangs upside down. The figure itself stands upright where it
was put and moves by itself; it is only drawn somewhere else. ]]
local Goods = (require :: any)(script.Parent.Parent.Folk.Goods)
local Puppet = {}
Puppet.__index = Puppet

function Puppet.new(kit: any, box: Instance, kind: string, look: number): any
	local self: any = setmetatable({}, Puppet)
	local f: any = kit.folk.new(box, kind, look, { grown = true })
	self.f, self.again, self.dim, self.drawn = f, 0, {}, false
	-- The figure draws itself through its own apply, already carried. Moving its parts a second time afterwards missed
	-- the ones it had just taken out again: after the sneeze his open eyes hung in the air beside his head
	local draw: ((any) -> ())? = f.apply
	if not draw then
		return self -- the stand-in for a figure that is not there
	end
	local write: (any) -> (), moved: { [any]: any } = draw, {}
	f.apply = function(me: any)
		self.drawn = true
		local joints_ = self.joints :: ((any, CFrame) -> ())?
		if joints_ then
			joints_(me.J, me.root)
		end
		local to: CFrame? = self.to
		if not to then
			write(me)
			return
		end
		local joints, root, pivot = me.J, me.root, me.pivot
		table.clear(moved)
		for name, at in joints do
			moved[name] = if typeof(at) == "CFrame" then to * at else at
		end
		me.J, me.root, me.pivot = moved, to * root, to * (pivot or root)
		write(me)
		me.J, me.root, me.pivot = joints, root, pivot
	end
	return self
end
-- something of Goods, at a joint of the figure or at one that joints(J, root) sets before every drawing
function Puppet.hold(self: any, name: string, joint: string, off: CFrame, scale: Vector3)
	local ok, part, at = pcall(Goods.part, name)
	if not ok or not part then
		return
	end
	part.Size *= scale
	pcall(self.f.add, self.f, part, joint, off * CFrame.new(at.Position * scale))
end
function Puppet.place(self: any, floor: CFrame)
	self.f:place(floor)
	self.floor = floor
end
-- to: where everything goes after the figure has moved by itself
function Puppet.step(self: any, dt: number, to: CFrame?)
	local carried = to ~= nil or self.to ~= nil
	self.to, self.drawn = to, false
	self.f:step(dt)
	-- a figure nobody looks at skips frames, but whoever carries it goes on
	local apply: ((any) -> ())? = self.f.apply
	if carried and not self.drawn and apply then
		apply(self.f)
	end
	self.again -= dt
	if self.again < 0 and self.f.model then
		self.again = 0.5
		for _, d in self.f.model:GetDescendants() do
			-- pale faces right at a lit window burnt out to a white spot
			if d:IsA("BasePart") and not self.dim[d] and d.Material ~= Enum.Material.Neon then
				self.dim[d] = true
				local k: number = 0.72 * (self.shade or 1)
				d.Color = Color3.new(d.Color.R * k, d.Color.G * k, d.Color.B * k * 1.1)
			end
		end
	end
end
function Puppet.head(self: any): CFrame
	local head = self.f:head()
	return if self.to then self.to * head else head
end
function Puppet.destroy(self: any)
	self.f:destroy()
end

return Puppet
