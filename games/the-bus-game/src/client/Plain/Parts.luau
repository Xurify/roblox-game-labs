--!strict
--[[ Parts: what your coins and your regulars add to the bus. Works with every bus, it only uses BusPlan.
  Parts.new(parent, bus) -> Parts
  parts:show(owned, paint, regulars)
  parts:places() -> { [id]: CFrame }     where a price tag hangs ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Make = require(script.Parent.Make)

local Parts = {}
Parts.__index = Parts
local cf, v3 = CFrame.new, Vector3.new
local cloth = { Material = Enum.Material.Fabric }

export type Parts = typeof(setmetatable(
	{} :: { model: Model, bus: any, made: { [string]: Model }, charms: { Model }, t: number },
	Parts
))

local TAGS: { [string]: CFrame } = {
	stove = cf(4.4, 3.6, -20.4),
	radio = cf(-0.9, 4.6, -20.6),
	lights = cf(0, 7.4, -6),
	flags = cf(0, 7.6, 0.8),
	plants = cf(-5.2, 6.6, 0.8),
	curtains = cf(5.2, 6.6, 7.2),
	red = cf(-5.3, 5.4, -5.75),
	green = cf(-5.3, 5.4, -5.75),
	plum = cf(-5.3, 5.4, -5.75),
	gold = cf(-5.3, 5.4, -5.75),
}
Parts.TAGS = TAGS
local PAINT: { [string]: string } = { red = "B4473F", green = "4F7A5B", plum = "6A4A7C", gold = "D9A441" }

-- parts the real bus has itself, by its own names
local BUILT_IN: { [string]: string } = { curtains = "curtains", plants = "plant", flags = "bunting" } -- no flags in a school bus any more: the bus does not know "bunting", so nothing appears
local BUILD: { [string]: (Model) -> () } = {}
function BUILD.stove(m)
	local at = cf(4.4, 0, -20.4)
	Make.post(m, 2.2, 2, at * cf(0, 1.5, 0), "3A3340", { Material = Enum.Material.Metal })
	Make.post(m, 0.3, 2.4, at * cf(0, 2.7, 0), "2A2430")
	Make.post(m, 8, 0.6, at * cf(0.4, 6.6, 0), "2A2430")
	local fire = Make.ball(m, v3(0.9, 0.7, 0.3), at * cf(0, 1.4, 0.95), "FF9A3D", { Material = Enum.Material.Neon })
	Make.light(fire, "FF9A4A", 13, 1.6)
	for i = 0, 2 do
		Make.post(m, 0.2, 0.3, at * cf(math.cos(i * 2.1) * 0.7, 0.2, math.sin(i * 2.1) * 0.7), "2A2430")
	end
end
function BUILD.radio(m)
	local at = cf(-0.9, 3.7, -20.6)
	Make.part(m, v3(1.7, 1.1, 0.9), at, "8A4B32", { Material = Enum.Material.Wood })
	Make.post(m, 0.1, 0.8, at * cf(-0.35, 0, 0.45) * CFrame.Angles(math.pi / 2, 0, 0), "E9D6B0", cloth)
	Make.ball(m, v3(0.3, 0.3, 0.2), at * cf(0.5, 0.15, 0.48), "F2C25B", { Material = Enum.Material.Neon })
	Make.post(m, 1.4, 0.06, at * cf(0.6, 1.1, 0) * CFrame.Angles(0, 0, -0.3), "C9C4B8")
end
function BUILD.lights(m)
	local colours = { "FFB347", "FF7A6B", "8ED1C6", "FFE08A" }
	for _, s in { -1, 1 } do
		for i = 0, 15 do
			local z = -13 + i * 2.2
			local drop = math.abs(math.sin(i * math.pi / 4)) * 0.7
			Make.ball(
				m,
				v3(0.34, 0.44, 0.34),
				cf(s * 4.9, 9.4 - drop, z),
				colours[i % 4 + 1],
				{ Material = Enum.Material.Neon }
			)
		end
	end
end
function BUILD.flags(m)
	local colours = { "D3574A", "E9B44C", "3F6FA8", "4F7A5B" }
	for k, z in { -6, 2, 10 } do
		for i = 0, 8 do
			local x = -4.4 + i * 1.1
			local sag = (1 - (x / 4.4) ^ 2) * 0.8
			Make.part(
				m,
				v3(0.62, 0.62, 0.05),
				cf(x, 9.7 - sag, z) * CFrame.Angles(0, 0, 0.785),
				colours[(i + k) % 4 + 1],
				cloth
			)
		end
	end
end
function BUILD.plants(m)
	for i, z in { -5.8, 0.8, 7.2, 13.8 } do
		local at = cf((if i % 2 == 0 then 1 else -1) * 5.5, 7.6, z)
		Make.post(m, 0.7, 0.9, at, "C97B4A")
		for k = 0, 5 do
			local a = k * 1.05 + i
			Make.ball(
				m,
				v3(0.34, 1.1, 0.34),
				at * CFrame.Angles(0, a, 0) * cf(0, 0, 0.45) * CFrame.Angles(0.7, 0, 0),
				if k % 2 == 0 then "5C9C6B" else "7DB56F"
			)
		end
	end
end
function BUILD.curtains(m)
	for _, s in { -1, 1 } do
		for _, z in BusPlan.ROW_Z do
			for _, e in { -1, 1 } do
				Make.ball(m, v3(0.35, 5, 1.1), cf(s * 5.95, 6.3, z + e * 2.5), "E3A857", cloth)
			end
		end
	end
end

-- what a regular hangs up: one small thing for each kind
local CHARMS: { [string]: (Model, CFrame) -> () } = {
	fox = function(m, at)
		Make.ball(m, v3(0.7, 0.4, 0.12), at * cf(-0.3, 0, 0) * CFrame.Angles(0, 0, 0.5), "DB6F87", cloth)
		Make.ball(m, v3(0.7, 0.4, 0.12), at * cf(0.3, 0, 0) * CFrame.Angles(0, 0, -0.5), "DB6F87", cloth)
	end,
	hare = function(m, at)
		Make.ball(m, v3(0.6, 0.8, 0.4), at, "E8842F")
		Make.ball(m, v3(0.2, 0.5, 0.2), at * cf(0, 0.55, 0), "5C9C6B")
	end,
	lantern = function(m, at)
		Make.ball(m, v3(0.6, 0.7, 0.6), at, "FFC95C", { Material = Enum.Material.Neon })
	end,
	matchbox = function(m, at)
		Make.part(m, v3(0.8, 0.5, 0.25), at, "C9574A")
		Make.post(m, 0.7, 0.08, at * cf(0, 0.4, 0), "F2C25B")
	end,
	paper = function(m, at)
		Make.part(m, v3(0.8, 0.8, 0.05), at * CFrame.Angles(0, 0, 0.78), "FBF1DA")
		Make.part(m, v3(0.1, 0.9, 0.06), at * cf(0, -0.7, 0), "5674B8")
	end,
	snowman = function(m, at)
		Make.ball(m, v3(0.8, 0.5, 0.5), at, "D9474F", cloth)
		Make.ball(m, v3(0.25, 0.25, 0.25), at * cf(0, 0.35, 0), "FFFFFF")
	end,
}

function Parts.new(parent: Instance, bus: any): Parts
	local model = Instance.new("Model")
	model.Name = "Extras"
	model.Parent = parent
	return setmetatable({ model = model, bus = bus, made = {}, charms = {}, t = 0 }, Parts)
end

function Parts.show(self: Parts, owned: { [string]: boolean }, paint: string, regulars: { string })
	for id, build in BUILD do
		-- the real bus has some of these built in
		local own = BUILT_IN[id]
		if own and pcall(self.bus.setPart, self.bus, own, owned[id] == true) then
			continue
		end
		if owned[id] and not self.made[id] then
			local m = Instance.new("Model")
			m.Name = id
			build(m)
			m.Parent = self.model
			self.made[id] = m
		elseif not owned[id] and self.made[id] then
			self.made[id]:Destroy()
			self.made[id] = nil
		end
	end
	pcall(self.bus.setPaint, self.bus, PAINT[paint], paint) -- a bus without paint stays as it is
	for _, c in self.charms do
		c:Destroy()
	end
	self.charms = {}
	for i, kind in regulars do
		local hang: CFrame = if self.bus.hang and self.bus.hang[i]
			then self.bus.hang[i]
			else cf((if i % 2 == 0 then 1 else -1) * 2.9, 9.8, BusPlan.ROW_Z[(i - 1) % 5 + 1] - 1.6)
		local m = Instance.new("Model")
		m.Name = "Charm_" .. kind
		Make.post(m, 1.1, 0.05, hang * cf(0, -0.55, 0), "E9D6B0")
		local make = CHARMS[kind]
		if make then
			make(m, hang * cf(0, -1.4, 0))
		end
		m.Parent = self.model
		table.insert(self.charms, m)
	end
end

return Parts
