--!strict
-- Stand-in for src/client/Folk: a round body, two eyes and a hat. The same words as the real one.
local Make = require(script.Parent.Make)
local Icons = require(script.Parent.Parent.HudIcons)

local Folk = {}
Folk.__index = Folk

local cf, v3 = CFrame.new, Vector3.new
local COLOURS = {
	moth = "E8DDBF",
	hare = "C08A5E",
	lantern = "E0A33F",
	matchbox = "C9574A",
	paper = "F2EBDD",
	snowman = "DCE8F2",
}

export type Folk = typeof(setmetatable(
	{} :: {
		model: Model,
		parts: { { part: Part, at: CFrame } },
		cf: CFrame,
		path: { Vector3 },
		done: (() -> ())?,
		t: number,
		moodK: number,
		tilt: number,
		bubble: BillboardGui,
		icon: Frame?,
		held: { Instance },
		honest: boolean,
		item: string?,
		itemT: number,
		slow: number,
		seated: boolean,
		eyes: { Part },
	},
	Folk
))

function Folk.new(parent: Instance, kind: string, seed: number, version: number?): Folk
	local model = Instance.new("Model")
	model.Name = kind
	local colour = COLOURS[kind] or "B9A7D6"
	local parts = {}
	local function add(p: Part, at: CFrame)
		table.insert(parts, { part = p, at = at })
		return p
	end
	local tall = 0.9 + (seed % 7) / 7 * 0.3
	local cloth = { Material = Enum.Material.Fabric }
	local root = add(Make.ball(model, v3(2.5, 2.9 * tall, 2.2), cf(), colour, cloth), cf(0, 1.2 * tall, 0))
	add(Make.ball(model, v3(2.1, 2, 2), cf(), colour, cloth), cf(0, 3 * tall, 0))
	add(
		Make.post(
			model,
			0.7,
			1.5,
			cf(),
			if (version or 1) > 1 then "F4C542" else ({ "3F5F8A", "7A3F55", "4F7A5B" })[seed % 3 + 1]
		),
		cf(0, 4 * tall, 0)
	)
	local eyes = {}
	for _, s in { -1, 1 } do
		table.insert(eyes, add(Make.ball(model, v3(0.32, 0.42, 0.2), cf(), "1C1A26"), cf(s * 0.42, 3.15 * tall, -0.94)))
	end
	model.PrimaryPart = root
	model:SetAttribute("Tint", Color3.fromHex(colour))
	local bubble = Instance.new("BillboardGui")
	bubble.Size = UDim2.fromScale(1.5, 1.5)
	bubble.StudsOffsetWorldSpace = v3(0, 4.2 * tall, 0)
	bubble.LightInfluence = 0
	bubble.MaxDistance = 60
	bubble.Enabled = false
	bubble.Adornee = root
	bubble.Parent = model
	model.Parent = parent
	return setmetatable({
		model = model,
		parts = parts,
		cf = cf(),
		path = {},
		done = nil :: (() -> ())?,
		t = seed % 10,
		moodK = 0.5,
		tilt = 0,
		bubble = bubble,
		icon = nil,
		held = {},
		honest = true,
		item = nil,
		itemT = 0,
		slow = 1.5,
		seated = false,
		eyes = eyes,
	}, Folk)
end

function Folk.sit(self: Folk, at: CFrame)
	self.path = {}
	self.done = nil
	self.cf = at
	self.seated = true
	Folk.step(self, 0)
end
function Folk.walk(self: Folk, points: { Vector3 }, done: (() -> ())?)
	self.path = table.clone(points)
	self.done = done
	self.seated = false
end
function Folk.want(self: Folk, kind: string?)
	self.bubble.Enabled = kind ~= nil
	if self.icon then
		self.icon:Destroy()
		self.icon = nil
	end
	if kind then
		self.icon = Icons.sticker(self.bubble, kind)
	end
end
function Folk.receive(self: Folk, item: string, honest: boolean, slow: number?)
	Folk.want(self, nil)
	for _, h in self.held do
		h:Destroy()
	end
	self.held = {}
	self.item, self.honest, self.itemT, self.slow = item, honest, 0, slow or 1.5
	local p: Part
	if item == "tea" then
		p = Make.post(self.model, 0.7, 0.8, cf(), "F4EFE2")
		local tea = Make.post(self.model, 0.1, 0.66, cf(), "A4622B")
		tea.Name = "Tea"
		table.insert(self.held, p)
		table.insert(self.held, tea)
	elseif item == "blanket" then
		p = Make.ball(self.model, v3(2.9, 1.7, 2.6), cf(), "C9584C", { Material = Enum.Material.Fabric })
		table.insert(self.held, p)
	else
		p = Make.ball(self.model, v3(0.8, 1.1, 0.8), cf(), "FFD27A", { Material = Enum.Material.Neon })
		Make.light(p, "FFC870", 9, 1.6)
		table.insert(self.held, p)
	end
end
function Folk.mood(self: Folk, k: number)
	self.moodK = k
end
function Folk.lean(self: Folk, x: number)
	self.tilt = x
end
function Folk.leave(self: Folk, _style: string)
	Folk.want(self, nil)
	for _, h in self.held do
		h:Destroy()
	end
	self.held = {}
	self.item = nil
end
function Folk.reveal(self: Folk)
	for _, p in self.parts do
		p.part.Color = Color3.fromHex("23202F")
	end
	for _, e in self.eyes do
		e.Color = Color3.fromHex("FFF3C4")
		e.Material = Enum.Material.Neon
		e.Size *= 1.5
	end
end

function Folk.step(self: Folk, dt: number)
	self.t += dt
	local bounce = 0
	if #self.path > 0 then
		local to = self.path[1]
		local d = to - self.cf.Position
		local flat = v3(d.X, 0, d.Z)
		local go = 8.5 * dt
		if d.Magnitude <= go + 0.05 then
			self.cf = cf(to) * self.cf.Rotation
			table.remove(self.path, 1)
			if #self.path == 0 and self.done then
				local f = self.done
				self.done = nil
				f()
			end
		else
			local face = if flat.Magnitude > 0.05 then CFrame.lookAt(Vector3.zero, flat).Rotation else self.cf.Rotation
			self.cf = cf(self.cf.Position + d.Unit * go) * self.cf.Rotation:Lerp(face, math.min(1, dt * 10))
		end
		bounce = math.abs(math.sin(self.t * 9)) * 0.3
	end
	local shiver = if self.icon and self.icon:GetAttribute("Icon") == "cold" then math.sin(self.t * 45) * 0.04 else 0
	local breath = 1 + math.sin(self.t * 1.8) * 0.02
	local base = self.cf
		* cf(shiver, bounce + (if self.seated then -0.2 else 0), 0)
		* CFrame.Angles(0.05 * (1 - self.moodK), 0, -self.tilt * 0.12)
	for _, p in self.parts do
		p.part.CFrame = base * cf(p.at.Position * v3(1, breath, 1))
	end
	if self.item then
		self.itemT += dt
		local shown = math.clamp((self.itemT - self.slow) / 1.2, 0, 1)
		if self.item == "tea" then
			local cup = base * cf(0.9, 1.4, -1.2)
			local tea = self.held[2] :: Part
			(self.held[1] :: Part).CFrame = cup * CFrame.Angles(0, 0, math.pi / 2)
			local left = if self.honest then 1 - shown else 1
			tea.CFrame = cup * cf(0, -0.28 + 0.64 * left, 0) * CFrame.Angles(0, 0, math.pi / 2)
		elseif self.item == "blanket" then
			local rise = if self.honest then math.sin(self.t * 1.8) * 0.12 * shown else -0.25 * shown
			local b = self.held[1] :: Part
			b.CFrame = base * cf(0, 0.85 + rise, -0.25)
		else
			local l = self.held[1] :: Part
			l.CFrame = base * cf(1.2, 1.5, -1.2)
			local light = l:FindFirstChildOfClass("PointLight")
			if light then
				light.Brightness = if self.honest then 1.6 else 1.6 * (1 - shown)
			end
			l.Color = Color3.fromHex("FFD27A"):Lerp(Color3.fromHex("3A3040"), if self.honest then 0 else shown)
			if self.honest then
				self.tilt = -1.2 * shown
			end
		end
	end
end

function Folk.destroy(self: Folk)
	self.model:Destroy()
end

return Folk
