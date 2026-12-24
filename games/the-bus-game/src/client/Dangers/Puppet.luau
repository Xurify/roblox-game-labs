--!strict
--[[ Puppet: a figure of Folk that somebody carries, tips over or hangs upside down. The figure itself stands upright where it
was put; what it draws is moved as a whole afterwards. ]]
local Puppet = {}
local PALE = Color3.fromRGB(150, 150, 172)
Puppet.__index = Puppet

function Puppet.new(kit: any, box: Instance, kind: string, look: number): any
	local self: any = setmetatable({}, Puppet)
	self.f = kit.folk.new(box, kind, look, { grown = true })
	self.raw, self.last, self.parts, self.again, self.dim = {}, {}, {}, 0, {}
	return self
end
function Puppet.place(self: any, floor: CFrame)
	self.f:place(floor)
	self.floor = floor
end
-- to: where everything goes after the figure has moved by itself
function Puppet.step(self: any, dt: number, to: CFrame?)
	self.f:step(dt)
	self.again -= dt
	if self.again < 0 and self.f.model then
		self.again = 0.5
		self.parts = {}
		for _, d in self.f.model:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(self.parts, d)
				-- pale faces right at a lit window burnt out to a white spot
				if not self.dim[d] and d.Material ~= Enum.Material.Neon then
					self.dim[d] = true
					d.Color = d.Color:Lerp(PALE, 0.62)
				end
			end
		end
	end
	if not to then
		return
	end
	local parts: { BasePart }, frames: { CFrame } = self.parts, {}
	for i, p in parts do
		local now = p.CFrame
		-- a figure nobody looks at does not move every frame: then this is still my own work of the last time
		if self.last[p] ~= now then
			self.raw[p] = now
		end
		frames[i] = to * self.raw[p]
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	for _, p in parts do
		self.last[p] = p.CFrame
	end
end
function Puppet.head(self: any): CFrame
	return self.f:head()
end
function Puppet.destroy(self: any)
	self.f:destroy()
end

return Puppet
