--!strict
-- Paper lanterns left burning in the sky. Each hangs where its skipper let it go, in that skipper's sail
-- colour, with the crates it has gathered on short ropes below and one small flame for every ship that passed.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Art = require(script.Parent.Art)
local Mesh = require(script.Parent.Kit.Mesh)
local ShipArt = require(script.Parent.ShipArt)
local ThingArt = require(script.Parent.ThingArt)
local Look = require(script.Parent.ui.Look)

local C = Color3.fromRGB
local V = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi

type Piece = { part: MeshPart, off: Vector3, seed: number, born: number }
type Shell = {
	body: MeshPart,
	bodyOff: Vector3,
	heart: Part,
	glow: PointLight,
	emitter: ParticleEmitter,
	haloGui: BillboardGui,
	halo: ImageLabel,
	tag: BillboardGui,
	tagBox: Frame,
	tagPanel: ImageLabel,
	words: TextLabel,
}
export type Light = {
	mark: BasePart,
	shell: Shell,
	body: MeshPart,
	bodyOff: Vector3,
	heart: BasePart,
	glow: PointLight,
	halo: ImageLabel?,
	crates: { Piece },
	flames: { Piece },
	seed: number,
	born: number,
	mine: boolean,
	tag: BillboardGui?,
	words: TextLabel?,
	dirty: boolean,
	conns: { RBXScriptConnection },
}

local Lanterns = {
	ready = false,
}
local lights: { [BasePart]: Light } = {}
local shellPool: { Shell } = {}
local HIDE_CF = CFrame.new(0, -600, 0)
local folder = Instance.new("Folder")
folder.Name = "CloudwrightLanterns"
local clock = 0
local CRATE = 0.62

local function offsetOf(p: Instance): Vector3
	return (p:GetAttribute("Offset") :: Vector3?) or Vector3.zero
end

local function sparks(parent: Instance, rate: number, size: number, rise: number): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Rate = rate
	e.Lifetime = NumberRange.new(1.6, 3.2)
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Acceleration = V(0, rise, 0)
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Color = ColorSequence.new(C(255, 214, 130), C(255, 132, 70))
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, size),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Parent = parent
	return e
end

local function buildShell(template: MeshPart): Shell
	local body = Mesh.place(template, HIDE_CF, folder)
	body.CastShadow = false
	local heart = Instance.new("Part")
	heart.Name = "Flame"
	heart.Shape = Enum.PartType.Ball
	heart.Material = Enum.Material.Neon
	heart.Color = C(255, 204, 118)
	heart.Size = V(3.4, 3.4, 3.4)
	heart.Anchored = true
	heart.CanCollide, heart.CanQuery, heart.CanTouch = false, false, false
	heart.CastShadow = false
	heart.CFrame = HIDE_CF
	heart.Parent = folder
	local glow = Instance.new("PointLight")
	glow.Range = 34
	glow.Brightness = 1.1
	glow.Enabled = false
	glow.Parent = heart
	local emitter = sparks(heart, 7, 1.1, 3)
	emitter.Enabled = false
	-- A soft halo that never shrinks below a few pixels, so it reads from the far dock.
	local b = Instance.new("BillboardGui")
	b.Name = "Halo"
	b.Size = UDim2.new(30, 34, 30, 34)
	b.LightInfluence = 0
	b.Brightness = 1.6
	b.MaxDistance = 6000
	b.Enabled = false
	b.Adornee = heart
	local halo = Instance.new("ImageLabel")
	halo.BackgroundTransparency = 1
	halo.Size = UDim2.fromScale(1, 1)
	halo.ImageColor3 = C(255, 196, 112)
	halo.ImageTransparency = 0.35
	local pic = ThingArt.halo()
	if pic then
		halo.ImageContent = pic
	end
	halo.Parent = b
	b.Parent = heart
	-- The nameplate only shows close up; from afar the light speaks for itself.
	local g = Instance.new("BillboardGui")
	g.Name = "LanternTag"
	g.Size = UDim2.fromOffset(260, 34)
	-- Hung by its top edge, so it clears the lantern from far away too.
	g.StudsOffsetWorldSpace = V(0, -7.5, 0)
	g.SizeOffset = Vector2.new(0, -0.6)
	g.MaxDistance = 170
	g.LightInfluence = 0
	g.Enabled = false
	local w = 220
	local f = Look.box(g, w, 34, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local panel = Look.panel(f, "sail", w, 34)
	local label = Look.text(f, "Your lantern", 18, Art.Ink, true)
	Look.at(label, 0, 0, w, 32)
	Look.centre(label)
	label.ZIndex = 3
	g.Adornee = heart
	g.Parent = heart
	return {
		body = body,
		bodyOff = offsetOf(template),
		heart = heart,
		glow = glow,
		emitter = emitter,
		haloGui = b,
		halo = halo,
		tag = g,
		tagBox = f,
		tagPanel = panel,
		words = label,
	}
end

local function configureNameplate(shell: Shell, mine: boolean, owner: string)
	local w = math.max(170, #owner * 11 + 120)
	local pad = Look.plate("sail").pad
	shell.tagBox.Size = UDim2.fromOffset(w, 34)
	shell.tagPanel.Size = UDim2.fromOffset(w + pad * 2, 34 + pad * 2)
	shell.words.Size = UDim2.fromOffset(w, 32)
	shell.words.Text = if mine then "Your lantern" else owner .. "'s lantern"
	shell.tag.Enabled = true
end

local function add(mark: BasePart)
	if lights[mark] then
		return
	end
	local sail = tonumber(mark:GetAttribute("Sail")) or 1
	local template = ThingArt.lantern()
	if not template or not mark.Parent then
		return
	end
	local mine = mark:GetAttribute("UserId") == Players.LocalPlayer.UserId
	local shell = table.remove(shellPool) or buildShell(template)
	-- Lit from inside: the sail colour, warmed.
	local cloth = ShipArt.sailColor(sail)
	shell.body.Color = cloth:Lerp(C(255, 226, 170), 0.12)
	shell.body.CFrame = mark.CFrame * CFrame.new(shell.bodyOff)
	shell.heart.CFrame = mark.CFrame
	shell.glow.Color = cloth:Lerp(C(255, 190, 120), 0.45)
	shell.glow.Enabled = true
	shell.emitter.Enabled = true
	shell.haloGui.Enabled = true
	configureNameplate(shell, mine, tostring(mark:GetAttribute("Owner") or "A skipper"))
	local light: Light = {
		mark = mark,
		shell = shell,
		body = shell.body,
		bodyOff = shell.bodyOff,
		heart = shell.heart,
		glow = shell.glow,
		halo = shell.halo,
		crates = {},
		flames = {},
		seed = (mark.Position.X * 0.13 + mark.Position.Z * 0.07) % 9,
		born = clock,
		mine = mine,
		tag = shell.tag,
		words = shell.words,
		dirty = true,
		conns = {},
	}
	local function markDirty()
		light.dirty = true
	end
	table.insert(light.conns, mark:GetAttributeChangedSignal("Crates"):Connect(markDirty))
	table.insert(light.conns, mark:GetAttributeChangedSignal("Flames"):Connect(markDirty))
	table.insert(light.conns, mark:GetAttributeChangedSignal("Owner"):Connect(markDirty))
	lights[mark] = light
end

local function clear(list: { Piece }, keep: number)
	while #list > keep do
		local p = table.remove(list)
		if p then
			p.part:Destroy()
		end
	end
end

local function remove(mark: BasePart)
	local l = lights[mark]
	if not l then
		return
	end
	lights[mark] = nil
	for _, conn in l.conns do
		conn:Disconnect()
	end
	clear(l.crates, 0)
	clear(l.flames, 0)
	local shell = l.shell
	shell.glow.Enabled = false
	shell.emitter.Enabled = false
	shell.haloGui.Enabled = false
	shell.tag.Enabled = false
	shell.body.CFrame = HIDE_CF
	shell.heart.CFrame = HIDE_CF
	if #shellPool < 4 then
		table.insert(shellPool, shell)
	else
		shell.body:Destroy()
		shell.heart:Destroy()
	end
end

local function fill(l: Light)
	local wantCrates = math.min(3, tonumber(l.mark:GetAttribute("Crates")) or 0)
	local wantFlames = math.min(8, tonumber(l.mark:GetAttribute("Flames")) or 0)
	clear(l.crates, wantCrates)
	clear(l.flames, wantFlames)
	local crateT = ThingArt.crate(false)
	while crateT and #l.crates < wantCrates do
		local p = Mesh.place(crateT, l.mark.CFrame, folder, CRATE)
		p.CastShadow = false
		table.insert(l.crates, { part = p, off = offsetOf(crateT) * CRATE, seed = #l.crates, born = clock })
	end
	local flameT = ThingArt.lantern()
	while flameT and #l.flames < wantFlames do
		local p = Mesh.place(flameT, l.mark.CFrame, folder, 0.2)
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = C(255, 158, 74)
		table.insert(l.flames, { part = p, off = offsetOf(flameT) * 0.2, seed = #l.flames, born = clock })
	end
	if l.words then
		local base = if l.mine then "Your lantern" else tostring(l.mark:GetAttribute("Owner")) .. "'s lantern"
		l.words.Text = if wantCrates > 0 then base .. "  " .. wantCrates .. "/3" else base
	end
end

function Lanterns.nearest(at: Vector3, range: number): Vector3?
	local best, bestD = nil :: Vector3?, range
	for mark, l in lights do
		local d = (mark.Position - at).Magnitude
		if l.mine and d < bestD then
			best, bestD = mark.Position, d
		end
	end
	return best
end

local function step(dt: number)
	clock += dt
	if next(lights) == nil then
		return
	end
	local cam = Workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	for mark, l in lights do
		local d = (mark.Position - eye).Magnitude
		if d > 1800 then
			continue
		end
		if l.dirty then
			l.dirty = false
			fill(l)
		end
		local t = clock + l.seed
		-- A new lantern climbs the last few studs and swells as its flame catches.
		local k = math.min(1, (clock - l.born) / 1.2)
		local e = 1 - (1 - k) ^ 3
		local at = mark.CFrame * CFrame.new(sin(t * 0.4) * 0.8, sin(t * 0.7) * 1.1 - (1 - e) * 9, cos(t * 0.33) * 0.8)
		local lean = CFrame.Angles(sin(t * 0.55) * 0.07, t * 0.16, cos(t * 0.47) * 0.07)
		l.body.CFrame = at * lean * CFrame.new(l.bodyOff)
		l.heart.CFrame = at * CFrame.new(0, -1.2, 0)
		local flick = 0.88 + 0.12 * sin(t * 9.1) * sin(t * 5.3)
		l.glow.Brightness = (1.1 + #l.flames * 0.12) * e * flick
		if l.halo then
			l.halo.ImageTransparency = 1 - 0.62 * e * flick
		end
		for i, c in l.crates do
			local a = t * 0.24 + (i - 1) / 3 * 2 * pi
			local r = math.min(1, (clock - c.born) / 1.4)
			local rr = 1 - (1 - r) ^ 3
			local p = at
				* CFrame.new(
					cos(a) * (6.5 + (1 - rr) * 26),
					-8.5 - sin(t * 0.8 + i) * 0.8,
					sin(a) * (6.5 + (1 - rr) * 26)
				)
			c.part.CFrame = p * CFrame.Angles(sin(t + i) * 0.12, t * 0.4 + i, 0) * CFrame.new(c.off)
		end
		for i, f in l.flames do
			local a = -t * 0.45 + (i - 1) / math.max(1, #l.flames) * 2 * pi
			local p = at * CFrame.new(cos(a) * 9.5, 2.5 + sin(t * 1.1 + i * 1.7) * 1.6, sin(a) * 9.5)
			f.part.CFrame = p * CFrame.new(f.off)
		end
	end
end

function Lanterns.start()
	folder.Parent = Workspace
	-- Shape, paint and pool lantern shells while the title plays, so placing one never stalls.
	task.spawn(function()
		local tpl = ThingArt.lantern()
		ThingArt.halo()
		ThingArt.crate(false)
		if tpl then
			for _ = 1, 2 do
				table.insert(shellPool, buildShell(tpl))
				task.wait()
			end
		end
		Lanterns.ready = true
	end)
	local function take(inst: Instance)
		if inst:IsA("BasePart") then
			task.spawn(add, inst)
		end
	end
	for _, inst in CollectionService:GetTagged("Lantern") do
		take(inst)
	end
	CollectionService:GetInstanceAddedSignal("Lantern"):Connect(take)
	CollectionService:GetInstanceRemovedSignal("Lantern"):Connect(function(inst)
		if inst:IsA("BasePart") then
			remove(inst)
		end
	end)
	RunService.PreRender:Connect(step)
end

return Lanterns
