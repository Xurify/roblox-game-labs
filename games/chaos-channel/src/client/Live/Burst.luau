--!strict
-- One-shot effects made of real little objects: confetti, chunks, dust puffs, shock hoops, flying stars.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Mesh = require(Client:WaitForChild("Kit", 10):WaitForChild("Mesh", 10))
local P = require(Client:WaitForChild("Palette", 10))

local Burst = {}
Burst.templates = {} :: { [string]: MeshPart }
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles

type Bit = {
	part: BasePart,
	pos: Vector3,
	vel: Vector3,
	rot: CFrame,
	spin: Vector3,
	born: number,
	life: number,
	drag: number,
	fall: number,
	size: Vector3,
	floor: number,
	busy: boolean,
}
local bits: { Bit } = {}
local folder: Folder
local PAPER = { P.Tomato, P.Mustard, P.Cream, P.Teal, P.Orange }
local spare: { [string]: { BasePart } } = {}

local function take(kind: string): BasePart
	local pool = spare[kind]
	local got = pool and table.remove(pool)
	if got then
		return got
	end
	local p: BasePart
	local t: MeshPart? = Burst.templates[kind]
	if t then
		p = t:Clone()
	else
		p = Instance.new("Part")
		p.Material = Enum.Material.SmoothPlastic
	end
	p.Name = kind
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = folder
	return p
end
local function give(b: Bit)
	b.part.CFrame = CF(0, -500, 0)
	local k = b.part.Name
	spare[k] = spare[k] or {}
	table.insert(spare[k], b.part)
end

local function add(
	kind: string,
	pos: Vector3,
	vel: Vector3,
	size: Vector3,
	life: number,
	drag: number,
	fall: number,
	color: Color3?,
	floor: number?
)
	if #bits > 260 then
		return
	end
	local p = take(kind)
	p.Size = size
	if color then
		p.Color = color
	end
	table.insert(bits, {
		part = p,
		pos = pos,
		vel = vel,
		rot = ANG(math.random() * 6, math.random() * 6, math.random() * 6),
		spin = V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 18,
		born = os.clock(),
		life = life,
		drag = drag,
		fall = fall,
		size = size,
		floor = floor or 0,
		busy = true,
	})
end
local function around(up: number, out: number): Vector3
	local a = math.random() * math.pi * 2
	local r = math.sqrt(math.random()) * out
	return V3(math.cos(a) * r, up * (0.6 + math.random() * 0.6), math.sin(a) * r)
end

function Burst.confetti(pos: Vector3, n: number, power: number?)
	local k = power or 1
	for _ = 1, n do
		add(
			"Paper",
			pos,
			around(34 * k, 20 * k),
			V3(0.34, 0.03, 0.22) * (0.8 + math.random() * 0.8),
			2.2 + math.random() * 1.4,
			2.6,
			17,
			PAPER[math.random(#PAPER)]
		)
	end
end
function Burst.chunks(pos: Vector3, n: number, power: number)
	for _ = 1, n do
		local s = 0.5 + math.random() * 1.1
		add("Chunk", pos + V3(0, 0.6, 0), around(30 * power, 26 * power), V3(1, 0.85, 0.9) * s, 1.5, 0.2, 80)
	end
end
function Burst.stars(pos: Vector3, n: number, power: number?)
	local k = power or 1
	for _ = 1, n do
		local s = 0.5 + math.random() * 0.5
		add("StarToken", pos, around(22 * k, 15 * k), V3(1.9, 1.82, 0.42) * s, 0.8 + math.random() * 0.4, 1.6, 50)
	end
end

local function emitter(at: Attachment, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = at
	return e
end
local function anchor(pos: Vector3, life: number): Attachment
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	Debris:AddItem(a, life)
	return a
end
Burst.anchor = anchor
Burst.emitter = emitter

function Burst.dust(pos: Vector3, scale: number, n: number, color: Color3?)
	local a = anchor(pos, 2.4)
	emitter(a, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(color or Color3.fromRGB(236, 190, 140)),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2 * scale),
			NumberSequenceKeypoint.new(0.3, 2.8 * scale),
			NumberSequenceKeypoint.new(1, 3.8 * scale),
		}),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.5, 1.1),
		Speed = NumberRange.new(5 * scale, 12 * scale),
		Drag = 4,
		SpreadAngle = Vector2.new(180, 40),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-60, 60),
		LightInfluence = 0.6,
	}):Emit(n)
end
function Burst.fire(pos: Vector3, scale: number, n: number)
	local a = anchor(pos, 1.6)
	emitter(a, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 170)),
			ColorSequenceKeypoint.new(0.35, P.Orange),
			ColorSequenceKeypoint.new(1, P.TomatoDark),
		}),
		LightEmission = 0.75,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8 * scale), NumberSequenceKeypoint.new(1, 0.4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.25, 0.6),
		Speed = NumberRange.new(10 * scale, 24 * scale),
		Drag = 5,
		SpreadAngle = Vector2.new(180, 80),
		Rotation = NumberRange.new(0, 360),
	}):Emit(n)
end

type Hoop = { part: MeshPart, born: number, life: number, r: number }
local hoops: { Hoop } = {}
function Burst.hoop(pos: Vector3, radius: number, life: number?, color: Color3?)
	local t: MeshPart? = Burst.templates.Hoop
	if not t then
		return
	end
	local m = Mesh.place(t, CF(pos + V3(0, 0.15, 0)), folder)
	m.CastShadow = false
	m.Material = Enum.Material.Neon
	if color then
		m.Color = color
	end
	table.insert(hoops, { part = m, born = os.clock(), life = life or 0.45, r = radius })
end

function Burst.start(templates: { [string]: MeshPart })
	Burst.templates = templates
	folder = Instance.new("Folder")
	folder.Name = "Bursts"
	folder.Parent = Workspace
	RunService.RenderStepped:Connect(function(dt)
		if #bits == 0 and #hoops == 0 then
			return
		end
		local now = os.clock()
		local parts, frames = {}, {}
		for i = #bits, 1, -1 do
			local b = bits[i]
			local age = now - b.born
			if age > b.life then
				give(b)
				bits[i] = bits[#bits]
				bits[#bits] = nil
			else
				if b.busy then
					b.vel = b.vel * math.max(0, 1 - b.drag * dt) - V3(0, b.fall * dt, 0)
					b.pos += b.vel * dt
					b.rot *= ANG(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
					if b.pos.Y < b.floor + 0.12 then
						if b.vel.Y < -14 then
							b.vel = V3(b.vel.X * 0.5, -b.vel.Y * 0.35, b.vel.Z * 0.5)
							b.pos = V3(b.pos.X, b.floor + 0.13, b.pos.Z)
						else
							b.pos = V3(b.pos.X, b.floor + 0.1, b.pos.Z)
							b.busy = false
						end
					end
				end
				local left = b.life - age
				if left < 0.25 then
					b.part.Size = b.size * math.max(0.05, left / 0.25)
				end
				table.insert(parts, b.part)
				table.insert(frames, CF(b.pos) * b.rot)
			end
		end
		if #parts > 0 then
			Workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		for i = #hoops, 1, -1 do
			local h = hoops[i]
			local t = (now - h.born) / h.life
			if t >= 1 then
				h.part:Destroy()
				table.remove(hoops, i)
			else
				local e = 1 - (1 - t) ^ 3
				local d = h.r * 2 * (0.15 + 0.85 * e)
				h.part.Size = V3(d, 0.5 * (1 - t) + 0.05, d)
				h.part.Transparency = t * t
			end
		end
	end)
end

return Burst
