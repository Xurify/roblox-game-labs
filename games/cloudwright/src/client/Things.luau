--!strict
-- Wrecks and floating cargo: sculpted bodies on the server's invisible markers, bobbing and glinting.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Mesh = require(script.Parent.Kit.Mesh)
local Art = require(script.Parent.Art)
local ThingArt = require(script.Parent.ThingArt)

local C = Color3.fromRGB
local V = Vector3.new
local sin, cos = math.sin, math.cos

export type Crate = {
	part: BasePart,
	body: MeshPart?,
	float: MeshPart?,
	light: ParticleEmitter?,
	glow: BillboardGui?,
	off: Vector3,
	floatOff: Vector3,
	seed: number,
	color: Color3,
	rare: boolean,
	hidden: boolean,
	taken: boolean,
	pos: Vector3,
	takenConn: RBXScriptConnection?,
	tutorial: boolean,
}

local Things = {}

local crates: { [BasePart]: Crate } = {}
local wrecks: { { part: BasePart, off: Vector3, at: CFrame, seed: number } } = {}
local folder = Instance.new("Folder")
folder.Name = "CloudwrightThings"
local clock = 0

local function sparkle(parent: Instance, color: Color3, rate: number, size: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = rate
	e.Lifetime = NumberRange.new(0.8, 1.5)
	e.Speed = NumberRange.new(0.5, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.LightEmission = 0.8
	e.LightInfluence = 0
	e.Color = ColorSequence.new(color)
	e.Rotation = NumberRange.new(0, 360)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Parent = parent
	return e
end

local function addCrate(part: BasePart)
	if crates[part] then
		return
	end
	local mutation = part:GetAttribute("Mutation")
	local zone = tostring(part:GetAttribute("ZoneId") or "calm")
	local rare = type(mutation) == "string" and mutation ~= ""
	local color = if rare then (Art.Mutation[mutation :: string] or Art.Gold) else (Art.Zone[zone] or Art.Gold)
	local crate: Crate = {
		part = part,
		body = nil,
		float = nil,
		light = nil,
		glow = nil,
		off = Vector3.zero,
		floatOff = Vector3.zero,
		seed = (part.Position.X * 0.37 + part.Position.Z * 0.71) % 20,
		color = color,
		rare = rare,
		hidden = false,
		taken = part:GetAttribute("Taken") == true,
		pos = part.Position,
		takenConn = nil,
		tutorial = part:GetAttribute("Tutorial") == true,
	}
	crate.takenConn = part:GetAttributeChangedSignal("Taken"):Connect(function()
		local isTaken = part:GetAttribute("Taken") == true
		crate.taken = isTaken
		if not isTaken then
			crate.pos = part.Position
		end
	end)
	crates[part] = crate
	task.spawn(function()
		local body, float = ThingArt.crate(rare), ThingArt.crateFloat()
		if not body or not float or not part.Parent then
			return
		end
		crate.off = (body:GetAttribute("Offset") :: Vector3?) or Vector3.zero
		crate.floatOff = (float:GetAttribute("Offset") :: Vector3?) or Vector3.zero
		local b = Mesh.place(body, part.CFrame, folder)
		b.CastShadow = false
		if rare then
			b.Color = color:Lerp(C(255, 255, 255), 0.25)
		end
		local f = Mesh.place(float, part.CFrame, folder)
		f.CastShadow = false
		f.Color = if zone == "calm" then C(224, 92, 72) else color
		crate.body, crate.float = b, f
		crate.light = sparkle(b, color:Lerp(C(255, 244, 214), 0.4), if rare then 9 else 4, if rare then 2.4 else 1.5)
	end)
end

local function addWreck(part: BasePart, index: number)
	task.spawn(function()
		local t = ThingArt.wreck(index % 3 + 1)
		if not t or not part.Parent then
			return
		end
		local at = part.CFrame * CFrame.new(0, 3, 0) * CFrame.Angles(0, index * 2.1, 0)
		local off = (t:GetAttribute("Offset") :: Vector3?) or Vector3.zero
		local p = Mesh.place(t, at, folder)
		p.CastShadow = true
		local shine = sparkle(p, C(255, 226, 150), 5, 2.2)
		shine.Shape = Enum.ParticleEmitterShape.Box
		table.insert(wrecks, { part = p, off = off, at = at, seed = index * 1.3 })
	end)
end

-- Nearest crate that is still floating, for prompts and auto-aim. One that `covered` says cannot be seen
-- only counts when there is no other.
function Things.nearest(pos: Vector3, range: number, covered: ((Vector3) -> boolean)?): Crate?
	local best: Crate?, bestD = nil, range
	local spare: Crate?, spareD = nil, range
	for _, c in crates do
		if not c.hidden then
			local at = c.part.Position
			local d = (at - pos).Magnitude
			if d < bestD then
				if not (covered and covered(at)) then
					best, bestD = c, d
				elseif d < spareD then
					spare, spareD = c, d
				end
			end
		end
	end
	return best or spare
end

function Things.each(fn: (Crate) -> ())
	for _, c in crates do
		if not c.hidden then
			fn(c)
		end
	end
end

function Things.folder(): Folder
	return folder
end

function Things.start()
	folder.Parent = workspace
	for _, inst in CollectionService:GetTagged("Crate") do
		if inst:IsA("BasePart") then
			addCrate(inst)
		end
	end
	CollectionService:GetInstanceAddedSignal("Crate"):Connect(function(inst)
		if inst:IsA("BasePart") then
			addCrate(inst)
		end
	end)
	CollectionService:GetInstanceRemovedSignal("Crate"):Connect(function(inst)
		local c = crates[inst :: BasePart]
		if c then
			if c.takenConn then
				c.takenConn:Disconnect()
			end
			if c.body then
				c.body:Destroy()
			end
			if c.float then
				c.float:Destroy()
			end
			crates[inst :: BasePart] = nil
		end
	end)
	task.spawn(function()
		local world = workspace:WaitForChild("World", 15)
		local list = world and world:WaitForChild("Wrecks", 15)
		if not list then
			return
		end
		local index = 0
		local function take(p: Instance)
			if p:IsA("BasePart") then
				index += 1
				addWreck(p, index)
			end
		end
		for _, p in list:GetChildren() do
			take(p)
			task.wait()
		end
		list.ChildAdded:Connect(take)
	end)

	RunService.PreRender:Connect(function(dt)
		clock += dt
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		local crateRangeSq = 420 * 420
		local wreckRangeSq = 500 * 500
		for part, c in crates do
			local gone = c.taken
			local b, f = c.body, c.float
			if not b or not f then
				c.hidden = gone
				continue
			end
			if gone ~= c.hidden then
				c.hidden = gone
				b.Transparency = if gone then 1 else 0
				f.Transparency = if gone then 1 else 0
				if c.light then
					c.light.Enabled = not gone
				end
				if not gone then
					c.pos = part.Position
				end
			end
			if not gone then
				local pos = c.pos
				local dx, dy, dz = pos.X - eye.X, pos.Y - eye.Y, pos.Z - eye.Z
				if dx * dx + dy * dy + dz * dz < crateRangeSq then
					local t = clock + c.seed
					local at = CFrame.new(pos + V(0, sin(t * 1.1) * 0.9, 0))
						* CFrame.Angles(sin(t * 0.9) * 0.1, t * 0.35, cos(t * 0.7) * 0.1)
					b.CFrame = at * CFrame.new(c.off)
					f.CFrame = at * CFrame.new(c.floatOff)
				end
			end
		end
		for _, w in wrecks do
			local wp = w.at.Position
			local dx, dy, dz = wp.X - eye.X, wp.Y - eye.Y, wp.Z - eye.Z
			if dx * dx + dy * dy + dz * dz < wreckRangeSq then
				local t = clock * 0.5 + w.seed
				w.part.CFrame = w.at
					* CFrame.new(0, sin(t) * 0.8, 0)
					* CFrame.Angles(sin(t * 0.8) * 0.02, 0, cos(t * 0.7) * 0.03)
					* CFrame.new(w.off)
			end
		end
	end)
end

return Things
