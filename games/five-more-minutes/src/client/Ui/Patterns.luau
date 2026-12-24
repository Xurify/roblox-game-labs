--!strict
--[[ What you could bring home: every thing you do not have yet is sewn on the wall as an outline of white thread, on an arch
over the bed. The further the hand of the clock goes, the further along the arch the thread begins to glow.
  Patterns.build(parent)                       sews them, once (yields)
  Patterns.set(counts, layers, guest)          who is there, how deep this alarm goes
  Patterns.step(t)                             glow
  Patterns.where(id) -> CFrame                 its place on the wall, front towards the room
Places are studs in the room (Room.at). They only have to be moved when the room changes: SPOTS. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Kinds = require(ReplicatedStorage.Shared.Sim.Things)
local Mesh = require(Client.Kit.Mesh)
local Room = require(Client.Look.Room)
local Shapes = require(script.Parent.Shapes)
local Sew = require(script.Parent.Sew)

local Patterns = {}

Patterns.WALL = -12.1 -- z of the wall behind the bed
Patterns.SIZE = 0.8 -- half a shape
-- x, y; between the clock and the curtain, over the lamp; what lies deeper is further to the right
Patterns.SPOTS = {
	sheep = { -7.8, 12.05 },
	cloud = { -5.7, 12.1 },
	moon = { -3.6, 12.15 },
	whale = { -1.5, 12.2 },
	sun = { 0.6, 12.2 },
	rainbow = { 2.6, 12.2 },
	sock = { -6.6, 9.75 },
	sea = { -4.45, 9.65 },
	teapot = { -2.3, 9.7 },
	door = { -0.15, 9.7 },
	tree = { 2.1, 9.7 },
	button = { -5.9, 7.5 },
	light = { -3.9, 7.45 },
	train = { -1.95, 7.45 },
	clock = { 2.35, 7.35 },
} :: { [string]: { number } }

type Sewn = { part: MeshPart?, tag: Part?, from: number, glow: number, want: number, here: boolean, seat: CFrame }
local list: { [string]: Sewn } = {}
local built = false

function Patterns.where(id: string): CFrame
	local s = Patterns.SPOTS[id] or { 0, 9 }
	return Room.at(s[1], s[2], Patterns.WALL)
end

-- stitches along a line: each one comes out of the wall and goes in again
local function sew(b: any, line: { Vector2 }, size: number)
	local STEP, LONG, R = 0.27, 0.19, 0.047
	local total, at = 0, { 0 }
	for i = 2, #line do
		total += (line[i] - line[i - 1]).Magnitude * size
		at[i] = total
	end
	local n = math.max(1, math.floor(total / STEP + 0.5))
	local step = total / n
	local function spot(d: number): Vector2
		for i = 2, #line do
			if d <= at[i] or i == #line then
				local k = math.clamp((d - at[i - 1]) / math.max(at[i] - at[i - 1], 1e-4), 0, 1)
				return line[i - 1]:Lerp(line[i], k) * size
			end
		end
		return line[1] * size
	end
	for i = 0, n - 1 do
		local s = i * step + (step - LONG) / 2
		local path = {}
		for k = 0, 4 do
			local p = spot(math.max(0, s + LONG * k / 4))
			path[k + 1] = Vector3.new(p.X, p.Y, 0.035 + 0.05 * math.sin(k / 4 * math.pi))
		end
		b:tube(path, function(k: number): number
			return R * (0.55 + 0.45 * math.sin(math.clamp(k, 0.08, 0.92) * math.pi))
		end, 6)
	end
end

-- a small woven label with the odds, sewn under a rare one
local function odds(seat: CFrame, rare: number, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = "Odds"
	p.Size = Vector3.new(1.4, 0.576, 0.05)
	p.CFrame = seat * CFrame.new(0, -Patterns.SIZE - 0.3, 0.06) * CFrame.Angles(0, math.pi, 0)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 125
	g.LightInfluence = 0.55
	g.Parent = p
	local l = Instance.new("ImageLabel")
	Sew.on(l, Sew.label("odds", 48, Sew.cream, Sew.red))
	l.Size = UDim2.fromScale(1, 1)
	l.Parent = g
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 1, 2)
	t.FontFace = Font.new("rbxasset://fonts/families/JosefinSans.json", Enum.FontWeight.Bold)
	t.TextSize = 34
	t.TextColor3 = Sew.night
	t.Text = "1 in " .. rare
	t.Parent = l
	p.Parent = parent
	return p
end

function Patterns.build(parent: Instance)
	if built then
		return
	end
	built = true
	for _, kind in Kinds.list do
		local b = Mesh.new()
		for _, line in Shapes.of(kind.id) do
			sew(b, line, Patterns.SIZE)
		end
		local seat = Patterns.where(kind.id)
		local s: Sewn = { part = nil, tag = nil, from = kind.from, glow = 0, want = 0, here = false, seat = seat }
		list[kind.id] = s
		local p = b:build({ smooth = 70, name = "Outline " .. kind.id })
		if p then
			p.CastShadow = true
			p.CFrame = seat * CFrame.new(p:GetAttribute("Offset") :: Vector3)
			s.part = p
			p.Parent = parent
		end
		if kind.rare then
			s.tag = odds(seat, kind.rare, parent)
		end
	end
end

function Patterns.set(counts: { [string]: number }, layers: number, guest: boolean)
	for id, s in list do
		local have = (counts[id] or 0) > 0
		s.here = not have and (id ~= Kinds.LIGHT or guest)
		s.want = if s.from <= layers then 1 else 0
		if s.part then
			s.part.LocalTransparencyModifier = if s.here then 0 else 1
			s.part.CastShadow = s.here
		end
		local tag = s.tag
		if tag then
			local g = tag:FindFirstChildOfClass("SurfaceGui")
			if g then
				g.Enabled = s.here or have
			end
		end
	end
end

local DIM, LIT = Color3.fromRGB(196, 184, 204), Color3.fromRGB(236, 206, 150)
function Patterns.step(t: number, dt: number)
	for id, s in list do
		local p = s.part
		if p and s.here then
			local before = s.glow
			s.glow += (s.want - s.glow) * math.min(1, dt * 7)
			if math.abs(s.glow - before) > 1e-4 or s.glow > 0.02 then
				local breath = 0.93 + 0.07 * math.sin(t * 1.7 + s.seat.X * 0.6)
				local lit = s.glow > 0.4
				local m = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
				if p.Material ~= m then
					p.Material = m
				end
				p.Color = DIM:Lerp(LIT, s.glow * breath)
				p.Transparency = 0.35 * (1 - s.glow)
			elseif p.Transparency == 0 then
				p.Color, p.Transparency = DIM, 0.35
			end
		end
		local _ = id
	end
end

return Patterns
