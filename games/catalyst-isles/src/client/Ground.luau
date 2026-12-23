--!strict
-- What the magic leaves on the floor: puddles, oil, grass, ice, embers, mud and miasma, sculpted onto each tile.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Art = require(script.Parent.Art)
local Blaze = require(script.Parent.Blaze)
local Mesh = require(script.Parent.Kit.Mesh)

local Ground = {}
local V3, V2, C = Vector3.new, Vector2.new, Art.rgb
local sin, cos, pi, rnd = math.sin, math.cos, math.pi, math.random

local T: { [string]: MeshPart } = {}
local folder: Folder
type Cover = {
	surface: string,
	parts: { MeshPart },
	tongues: { { s: Blaze.Sprite, at: Vector3, seed: number, size: number } },
	born: number,
	spin: CFrame,
	settled: boolean,
	wide: number,
}
local covers: { [BasePart]: Cover } = {}
local activeCovers: { [BasePart]: Cover } = {}

-- An irregular pool with a raised, rounded lip.
local function pool(seed: number, r: number, h: number, color: Color3, lip: Color3): Mesh.Builder
	local b = Mesh.new()
	local n = 44
	local function outline(k: number, y: number): { Vector3 }
		local out = {}
		for i = 1, n do
			local a = -i / n * 2 * pi
			local w = 1 + 0.12 * sin(a * 3 + seed) + 0.09 * sin(a * 5 + seed * 2.3) + 0.05 * sin(a * 8 + seed)
			-- Squares off slightly so it fills the tile.
			local sq = 1 / math.max(math.abs(cos(a)), math.abs(sin(a))) ^ 0.45
			local q = r * w * sq * k
			out[i] = V3(cos(a) * q, y, sin(a) * q)
		end
		return out
	end
	b:loft(
		{ outline(1, 0), outline(0.985, h * 0.8), outline(0.94, h), outline(0.88, h * 0.75), outline(0.5, h * 0.7) },
		{ lip, lip, lip, color, color },
		false,
		true
	)
	return b
end

-- A thin wet film: no lip, a feathered edge, and enough rings to carry painted detail.
local function film(seed: number, r: number, h: number, rings: number): Mesh.Builder
	local b = Mesh.new()
	local n = 52
	local loops: { { Vector3 } } = {}
	for k = 1, rings do
		local q0 = 1 - (k - 1) / (rings - 0.6)
		local y = h * math.min(1, (k - 1) / 3)
		local loop = {}
		for i = 1, n do
			local a = -i / n * 2 * pi
			local w = 1 + 0.13 * sin(a * 3 + seed) + 0.1 * sin(a * 5 + seed * 2.3) + 0.07 * sin(a * 9 + seed)
			local sq = 1 / math.max(math.abs(cos(a)), math.abs(sin(a))) ^ 0.3
			local q = r * q0 * (1 + (w * sq - 1) * q0)
			local x, z = cos(a) * q, sin(a) * q
			loop[i] = V3(x, y + (if k > 3 then 0.025 * sin(x * 1.7) * cos(z * 1.5) else 0), z)
		end
		loops[k] = loop
	end
	b:loft(loops, Color3.new(1, 1, 1), false, true)
	return b
end

local function build()
	local S = Enum.Material.SmoothPlastic
	local list: { [string]: () -> MeshPart? } = {
		Water = function()
			-- Foam at the rim, then the glaze deepens towards the middle, so it never reads as a hole.
			-- Bright shallow sea water with ripples of light, so it can never be taken for a stain.
			local b = film(1, 4, 0.13, 17)
			b:paint(function(p)
				local d = V3(p.X, 0, p.Z).Magnitude
				local a = math.atan2(p.Z, p.X)
				local ripple = math.max(0, sin(d * 4.4 + sin(a * 3 + 1) * 0.9 + sin(a * 5) * 0.4)) ^ 5
				local c = C(62, 190, 216):Lerp(C(128, 226, 230), math.clamp((d - 1.4) / 2.2, 0, 1))
				c = c:Lerp(C(244, 255, 252), ripple * 0.75)
				return c:Lerp(C(248, 255, 253), math.clamp((d - 3.35) / 0.5, 0, 1))
			end)
			return b:build({ smooth = 60, material = S, reflectance = 0.1 })
		end,
		Oil = function()
			-- Olive oil, not tar: a thin gold film, brighter where it pools, with one pale gleam.
			local b = film(4, 4, 0.1, 13)
			b:paint(function(p)
				local d = V3(p.X, 0, p.Z).Magnitude
				local band = d * 1.5 + sin(p.X * 0.9 + p.Z * 0.5) * 1.3 + cos(p.Z * 1.2) * 0.7
				local c = C(214, 170, 58):Lerp(C(236, 204, 104), math.clamp((d - 1.2) / 2.6, 0, 1))
				return c:Lerp(C(255, 246, 200), 0.55 * math.max(0, sin(band * 0.9)) ^ 6)
			end)
			return b:build({ smooth = 60, material = S, reflectance = 0.1 })
		end,
		Mud = function()
			-- Wet river clay: pale where it thins out over the tiles, puddles in the low spots, reeds at the rim.
			local b = film(7, 4, 0.1, 13)
			b:paint(function(p)
				local d = V3(p.X, 0, p.Z).Magnitude
				local n = sin(p.X * 1.7 + 0.6) * cos(p.Z * 1.5 - 0.9) + 0.35 * sin(p.X * 3.1 + p.Z * 2.3)
				local c = C(196, 164, 112):Lerp(C(158, 138, 88), math.clamp(0.5 + n * 0.5, 0, 1))
				if n > 0.42 and d < 3.3 then
					return C(150, 148, 120)
				end
				return c:Lerp(C(232, 218, 186), math.clamp((d - 2.9) / 1.3, 0, 1))
			end)
			local r = Random.new(11)
			for i = 1, 4 do
				local a = i * 1.75
				local at = V3(cos(a) * 3.1, 0.05, sin(a) * 3.1)
				for _ = 1, 9 do
					local q = r:NextNumber(0, 6.28)
					local foot = at + V3(cos(q), 0, sin(q)) * r:NextNumber(0.05, 0.5)
					local lean = V3(cos(q), 0, sin(q)) * r:NextNumber(0.15, 0.55)
					local side = V3(-sin(q), 0, cos(q)) * 0.09
					local lo, hi = C(70, 128, 66), C(164, 200, 92)
					local v0, v1 = b:vert(foot - side, lo), b:vert(foot + side, lo)
					local v2 = b:vert(foot + lean + V3(0, r:NextNumber(0.6, 1.25), 0), hi)
					b:tri(v0, v1, v2)
					b:tri(v1, v0, v2)
				end
			end
			return b:build({ smooth = 60, material = S, reflectance = 0.1 })
		end,
		Miasma = function()
			local b = pool(9, 4, 0.2, C(120, 188, 62), C(196, 236, 118))
			for i = 1, 6 do
				local a = i * 2.1
				b:blob(
					V3(0.8, 0.8, 0.8) * (0.5 + (i % 3) * 0.25),
					1,
					CFrame.new(cos(a) * (0.8 + i * 0.4), 0.18, sin(a) * (0.8 + i * 0.4)),
					C(206, 244, 130)
				)
			end
			return b:build({ smooth = 60, material = S, reflectance = 0.08 })
		end,
		Ice = function()
			local b = pool(12, 4.1, 0.24, C(188, 232, 248), C(240, 252, 255))
			for i = 1, 7 do
				local a = i / 7 * 2 * pi
				b:lathe(
					{ V2(0.34, 0), V2(0.4, 0.5), V2(0, 1 + (i % 3) * 0.35) },
					5,
					CFrame.new(cos(a) * 3.9, 0, sin(a) * 3.9) * CFrame.Angles(sin(a) * 0.4, a, -cos(a) * 0.4),
					C(204, 240, 255)
				)
			end
			return b:build({ smooth = 24, material = S, reflectance = 0.2 })
		end,
		Burning = function()
			-- Live coals on a glowing floor: charred on top, white-hot underneath, the heat fading out to the tile.
			local b = film(15, 3.9, 0.06, 13)
			local r = Random.new(23)
			for i = 1, 19 do
				local a = i * 2.4
				local d = 0.45 + math.sqrt(i / 19) * 2.75
				local big = r:NextNumber(0.34, 0.62) * (1.15 - d * 0.1)
				b:blob(
					V3(big * r:NextNumber(0.9, 1.35), big * 0.8, big),
					1,
					CFrame.new(cos(a) * d, big * 0.3, sin(a) * d) * CFrame.Angles(0, a * 3, r:NextNumber(-0.3, 0.3)),
					Color3.new(1, 1, 1)
				)
			end
			b:paint(function(p)
				local d = V3(p.X, 0, p.Z).Magnitude
				if p.Y > 0.075 then
					local k = math.clamp((p.Y - 0.1) / 0.42, 0, 1)
					return if k < 0.45
						then C(255, 214, 104):Lerp(C(250, 96, 36), k / 0.45)
						else C(250, 96, 36):Lerp(C(74, 34, 48), (k - 0.45) / 0.55)
				end
				local c = C(255, 224, 120):Lerp(C(255, 128, 52), math.clamp(d / 2.6, 0, 1))
				return c:Lerp(C(250, 222, 184), math.clamp((d - 2.5) / 1.3, 0, 1))
			end)
			return b:build({ smooth = 40, material = S })
		end,
		Grass = function()
			local b = Mesh.new()
			local r = Random.new(5)
			for _ = 1, 74 do
				local x, z = r:NextNumber(-4.3, 4.3), r:NextNumber(-4.3, 4.3)
				local h = r:NextNumber(0.7, 1.7)
				local a = r:NextNumber(0, 6.28)
				local lean = V3(cos(a), 0, sin(a)) * h * 0.4
				local side = V3(-sin(a), 0, cos(a)) * 0.14
				local lo, hi = C(58, 122, 66), C(150, 204, 86):Lerp(C(222, 226, 120), r:NextNumber(0, 0.5))
				local p0, p1 = V3(x, 0, z) - side, V3(x, 0, z) + side
				local m0, m1 =
					V3(x, h * 0.6, z) + lean * 0.35 - side * 0.8, V3(x, h * 0.6, z) + lean * 0.35 + side * 0.8
				local tip = V3(x, h, z) + lean
				local v0, v1, v2, v3, v4 =
					b:vert(p0, lo),
					b:vert(p1, lo),
					b:vert(m0, lo:Lerp(hi, 0.6)),
					b:vert(m1, lo:Lerp(hi, 0.6)),
					b:vert(tip, hi)
				b:quad(v0, v1, v3, v2)
				b:tri(v2, v3, v4)
				b:quad(v1, v0, v2, v3)
				b:tri(v3, v2, v4)
			end
			for i = 1, 5 do
				local x, z = r:NextNumber(-3.6, 3.6), r:NextNumber(-3.6, 3.6)
				b:blob(
					V3(0.42, 0.3, 0.42),
					1,
					CFrame.new(x, 1.25, z),
					if i % 2 == 0 then C(255, 248, 230) else C(240, 110, 160)
				)
				b:tube({ V3(x, 0, z), V3(x, 1.2, z) }, 0.04, 4, C(80, 140, 70))
			end
			return b:build({ smooth = 0, material = S })
		end,
	}
	for k, v in Mesh.all(list) do
		T[k] = v
	end
end

local function put(p: MeshPart, name: string, cf: CFrame, sx: number, sy: number)
	local t = T[name]
	local s = V3(sx, sy, sx)
	p.Size = t.Size * s
	p.CFrame = cf * CFrame.new(((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * s)
end
-- Covers are parked and used again: a long chain repaints dozens of tiles within a second.
local parked: { [string]: { MeshPart } } = {}
local AWAY = CFrame.new(0, -900, 0)
local TONGUES = 44
local live = 0
local function spawn(name: string): MeshPart
	local spare = parked[name] and table.remove(parked[name])
	if spare then
		return spare
	end
	local p = T[name]:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end

local function clear(tile: BasePart)
	local c = covers[tile]
	if c then
		covers[tile] = nil
		activeCovers[tile] = nil
		for _, p in c.parts do
			p.CFrame = AWAY
			local embers = p:FindFirstChildOfClass("ParticleEmitter")
			if embers then
				embers.Enabled = false
			end
			parked[c.surface] = parked[c.surface] or {}
			table.insert(parked[c.surface], p)
		end
		for _, g in c.tongues do
			Blaze.give(g.s)
		end
		live -= #c.tongues
	end
end

local LIQUID: { [string]: boolean } = { Water = true, Oil = true, Mud = true }
local function refresh(tile: BasePart)
	local surface = tostring(tile:GetAttribute("Surface") or "None")
	local old = covers[tile]
	if old and old.surface == surface then
		return
	end
	clear(tile)
	if not T[surface] then
		return
	end
	local p = spawn(surface)
	if surface == "Water" then
		p.Transparency = 0.18
	end
	local at = CFrame.new(tile.Position.X, 0.04, tile.Position.Z)
	local c: Cover = {
		surface = surface,
		parts = { p },
		tongues = {},
		born = os.clock(),
		-- Liquid finds its own shape: no two puddles side by side are the same print.
		spin = at * CFrame.Angles(0, if LIQUID[surface] then rnd() * 2 * pi else rnd(0, 3) * pi / 2, 0),
		settled = false,
		wide = if LIQUID[surface] then 0.82 + rnd() * 0.24 else 1,
	}
	if surface == "Burning" then
		-- One tall flame always; the small ones thin out when half the arena burns.
		local room = TONGUES - live
		for i = 0, if room >= 4 then 3 elseif room >= 2 then 1 else 0 do
			local a = i / 3 * 2 * pi + rnd()
			local q = if i == 0 then 0.3 else 2 + rnd() * 0.9
			table.insert(c.tongues, {
				s = Blaze.flame(),
				at = at.Position + V3(cos(a) * q, 0, sin(a) * q),
				seed = rnd() * 9,
				size = if i == 0 then 4.4 + rnd() * 1.4 else 2.2 + rnd() * 1.4,
			})
		end
		live += #c.tongues
		local kept = p:FindFirstChildOfClass("ParticleEmitter")
		local embers = kept or Instance.new("ParticleEmitter")
		embers.Enabled = true
		embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		embers.Color = ColorSequence.new(C(255, 226, 120), C(255, 92, 40))
		embers.Size = NumberSequence.new(0.32, 0)
		embers.Lifetime = NumberRange.new(0.8, 1.7)
		embers.Rate = 5
		embers.Speed = NumberRange.new(3, 7)
		embers.SpreadAngle = Vector2.new(24, 24)
		embers.Acceleration = V3(1.5, 3, 0)
		embers.LightEmission = 0.7
		embers.LightInfluence = 0
		embers.Brightness = 2
		embers.Parent = p
	end
	put(p, surface, c.spin, 0.2, 0.2)
	covers[tile] = c
	activeCovers[tile] = c
end

function Ground.start()
	folder = Instance.new("Folder")
	folder.Name = "Ground"
	folder.Parent = Workspace
	build()
	local function watch(inst: Instance)
		if inst:IsA("BasePart") then
			inst:GetAttributeChangedSignal("Surface"):Connect(function()
				refresh(inst)
			end)
			refresh(inst)
		end
	end
	CollectionService:GetInstanceAddedSignal("Tile"):Connect(watch)
	CollectionService:GetInstanceRemovedSignal("Tile"):Connect(function(inst)
		if inst:IsA("BasePart") then
			clear(inst)
		end
	end)
	for _, t in CollectionService:GetTagged("Tile") do
		watch(t)
	end
	RunService.RenderStepped:Connect(function()
		if next(activeCovers) == nil then
			return
		end
		local t = os.clock()
		for tile, c in activeCovers do
			if not c.settled then
				-- Spreads with a small overshoot.
				local k = math.clamp((t - c.born) / 0.45, 0, 1)
				local e = 1 - (1 - k) ^ 3 + sin(k * pi) * 0.12
				put(c.parts[1], c.surface, c.spin, math.max(0.05, e * c.wide), math.max(0.05, e))
				c.settled = k >= 1
			end
			if #c.tongues > 0 then
				local grow = math.min(1, (t - c.born) / 0.3)
				for _, g in c.tongues do
					Blaze.poseFlame(g.s, g.at, g.size * grow, t + g.seed)
				end
			elseif c.settled then
				activeCovers[tile] = nil
			end
		end
	end)
end

return Ground
