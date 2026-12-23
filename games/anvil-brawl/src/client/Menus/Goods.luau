--!strict
-- Things a stall sells or shows: ingots, ore, a catalyst flask, posters and awnings. All made in code.
local Client = script.Parent.Parent
local Kit = Client.Kit
local Mesh = require(Kit.Mesh)
local Paint = require(Kit.Paint)
local Stage = require(Kit.Stage)
local Palette = require(Client.Art.Palette)
local WeaponArt = require(Client.Art.WeaponArt)
local P = Palette.C

local Goods = {}
Goods.ready = false

local V2, V3, CF, ANG = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local W = Color3.new(1, 1, 1)
local T: { [string]: MeshPart } = {}
local jobs: { [string]: () -> MeshPart? } = {}

-- One cast bar: wide foot, narrow top, a pressed maker's dent.
local function bar(b: any, cf: CFrame, shade: number)
	local x, y, z = 1.5, 0.42, 0.66
	local function ring(k: number, h: number): { Vector3 }
		return {
			cf:PointToWorldSpace(V3(x * k, h, z * k)),
			cf:PointToWorldSpace(V3(x * k, h, -z * k)),
			cf:PointToWorldSpace(V3(-x * k, h, -z * k)),
			cf:PointToWorldSpace(V3(-x * k, h, z * k)),
		}
	end
	b:loft(
		{ ring(0.94, -y), ring(1, -y + 0.1), ring(0.8, y - 0.08), ring(0.74, y), ring(0.58, y), ring(0.55, y - 0.1) },
		W:Lerp(Color3.new(0, 0, 0), shade)
	)
end
jobs.ingots = function()
	local b = Mesh.new()
	bar(b, CF(-0.72, 0, 0.35) * ANG(0, 0.5 * pi, 0), 0.12)
	bar(b, CF(0.72, 0, 0.35) * ANG(0, 0.5 * pi, 0), 0.12)
	bar(b, CF(0, 0.86, 0.3) * ANG(0, 0.12, 0), 0)
	b:shade({ low = 0.75, high = 1.15 })
	return b:build({ smooth = 24, material = Enum.Material.SmoothPlastic })
end
jobs.rock = function()
	local b = Mesh.new()
	b:blob(V3(2.7, 2.1, 2.5), 2, CF(0, 0, 0), Color3.fromRGB(74, 60, 84), Mesh.rough(0.2, 1.7, 4))
	b:blob(V3(1.2, 0.9, 1.1), 1, CF(1.35, -0.6, 0.5), Color3.fromRGB(92, 74, 98), Mesh.rough(0.2, 2, 8))
	b:shade({ low = 0.7, high = 1.15 })
	return b:build({ smooth = 20, material = Enum.Material.SmoothPlastic })
end
jobs.crystal = function()
	local b = Mesh.new()
	local function shard(cf: CFrame, r: number, h: number)
		b:lathe({ V2(r * 0.7, 0), V2(r, h * 0.55), V2(0, h) }, 6, cf, { W:Lerp(P.IronDeep, 0.35), W, W })
	end
	shard(CF(0, 0.4, 0) * ANG(0.05, 0, -0.1), 0.42, 1.7)
	shard(CF(0.55, 0.3, 0.3) * ANG(0.3, 0, -0.65), 0.3, 1.25)
	shard(CF(-0.6, 0.3, 0.25) * ANG(0.35, 0, 0.7), 0.32, 1.3)
	shard(CF(0.1, 0.2, 0.8) * ANG(0.95, 0.2, 0), 0.28, 1.05)
	shard(CF(-0.25, 0.4, -0.5) * ANG(-0.5, 0, 0.3), 0.3, 1.2)
	return b:build({ smooth = 10, material = Enum.Material.Neon })
end
jobs.flask = function()
	local b = Mesh.new()
	b:lathe(
		{ V2(0.42, 1.0), V2(0.5, 1.06), V2(0.5, 1.2), V2(0.34, 1.26), V2(0.34, 1.7), V2(0, 1.74) },
		14,
		nil,
		P.Leather
	)
	b:lathe({ V2(1.02, -0.4), V2(1.1, -0.34), V2(1.1, -0.1), V2(1.02, -0.04) }, 18, nil, P.Brass)
	b:lathe({ V2(0.7, -1.05), V2(0.95, -1), V2(0.95, -0.84), V2(0.6, -0.8) }, 18, nil, P.Brass)
	b:shade({ low = 0.8 })
	return b:build({ smooth = 30, material = Enum.Material.SmoothPlastic })
end
jobs.brew = function()
	local b = Mesh.new()
	b:lathe(
		{ V2(0, -0.9), V2(0.66, -0.86), V2(1.02, -0.4), V2(1.0, 0.1), V2(0.42, 0.66), V2(0.36, 1.05), V2(0, 1.05) },
		18,
		nil,
		{
			P.EmberDeep,
			P.EmberDeep,
			P.Ember,
			P.Molten,
			P.White,
			P.White,
			P.White,
		}
	)
	return b:build({ smooth = 40, material = Enum.Material.Neon })
end

local loading = false
function Goods.load()
	if Goods.ready then
		return
	end
	if loading then
		while not Goods.ready do
			task.wait()
		end
		return
	end
	loading = true
	for name, part in Mesh.all(jobs) do
		T[name] = part
	end
	WeaponArt.wait(20)
	Goods.ready = true
	loading = false
end

local function model(list: { { any } }): Model
	local m = Instance.new("Model")
	for _, e in list do
		local tpl = T[e[1]]
		if tpl then
			local p = Mesh.place(tpl, e[2] or CFrame.identity, m, 1)
			p.Anchored = true
			if e[3] then
				p.Color = e[3]
			end
		end
	end
	return m
end
function Goods.ingots(color: Color3): Model
	return model({ { "ingots", nil, color } })
end
function Goods.ore(color: Color3): Model
	return model({ { "rock" }, { "crystal", nil, color } })
end
function Goods.catalyst(): Model
	return model({ { "flask" }, { "brew" } })
end

Goods.OreColor = {
	ember = Color3.fromRGB(255, 84, 22),
	void = Color3.fromRGB(150, 92, 255),
	star = Color3.fromRGB(255, 240, 180),
} :: { [string]: Color3 }

-- A bare stick has no metal to show a finish on, so borrow a real hammer from the board.
local function dressed(parts: { any }): boolean
	for _, part in parts do
		if part.p ~= "handle" then
			return true
		end
	end
	return false
end
function Goods.model(parts: { any }, board: { any }): { any }
	if dressed(parts) then
		return parts
	end
	for _, e in board do
		if #e.parts >= 3 and dressed(e.parts) then
			return e.parts
		end
	end
	return parts
end

-- A weapon on show. Leans like it would on a rack unless told otherwise.
function Goods.weapon(parent: Instance, parts: { any }, look: any, o: any?): ViewportFrame
	local opt: any = o or {}
	return Stage.show(
		parent,
		WeaponArt.whole(parts, look),
		{
			yaw = opt.yaw or 24,
			pitch = opt.pitch or 6,
			roll = opt.roll or -42,
			zoom = opt.zoom or 1.12,
			spin = opt.spin,
			tint = opt.tint,
			light = Color3.fromRGB(255, 236, 206),
			ambient = opt.ambient or Color3.fromRGB(150, 138, 168),
		} :: any
	)
end

---------------------------------------------------------------------------------------------------- paintings

local painted: { [string]: any } = {}
local queue: { [string]: { ImageLabel } } = {}
local function paint(parent: Instance, key: string, w: number, h: number, fn: any): ImageLabel
	local i = Instance.new("ImageLabel")
	i.Name = "Painting"
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromScale(1, 1)
	i.Parent = parent
	if painted[key] then
		(i :: any).ImageContent = painted[key]
	elseif queue[key] then
		table.insert(queue[key], i)
	else
		queue[key] = { i }
		task.spawn(function()
			local content = Paint.image(w, h, fn)
			painted[key] = content
			for _, img in queue[key] do
				if content then
					(img :: any).ImageContent = content
				end
			end
		end)
	end
	return i
end

local function lerp(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

-- A woodcut sunburst: rays, a pale sun, ink speckle, worn corners.
function Goods.burst(parent: Instance, key: string, dark: Color3, light: Color3, sun: Color3, cy: number?): ImageLabel
	local w, h = 260, 260
	local my = cy or 0.56
	return paint(parent, "burst" .. key, w, h, function(x: number, y: number)
		local dx, dy = x / w - 0.5, y / h - my
		local r = math.sqrt(dx * dx + dy * dy)
		local a = math.atan2(dy, dx)
		local ray = Paint.smooth(-0.06, 0.06, math.sin(a * 9 + 0.4) + 0.12 * Paint.fbm(x * 0.05, y * 0.05, 3))
		local c = lerp(dark, light, ray * (1 - r * 0.7))
		c = lerp(c, sun, 1 - Paint.smooth(0.235, 0.25, r + Paint.fbm(x * 0.08, y * 0.08, 9) * 0.008))
		c = lerp(c, dark, Paint.smooth(0.42, 0.85, r) * 0.7)
		local ink = Paint.fbm(x * 0.35, y * 0.35, 5, 2)
		c = lerp(c, sun, Paint.smooth(0.42, 0.62, ink) * 0.35)
		local ex, ey = math.min(x, w - x), math.min(y, h - y)
		local edge = Paint.roundBox(x - w / 2, y - h / 2, w / 2 - 1, h / 2 - 1, 8)
			+ Paint.fbm(x * 0.12, y * 0.12, 2) * 2.4
		local _ = ex + ey
		return c.R, c.G, c.B, 1 - Paint.smooth(-1.6, 0.4, edge)
	end)
end

-- Soft light behind something on show.
function Goods.glow(parent: Instance, color: Color3, strength: number): ImageLabel
	local i = paint(parent, "glow", 96, 96, function(x: number, y: number)
		local r = math.sqrt((x / 48 - 1) ^ 2 + (y / 48 - 1) ^ 2)
		local a = math.clamp(1 - r, 0, 1)
		return 1, 1, 1, a * a
	end)
	i.ImageColor3 = color
	i.ImageTransparency = 1 - strength
	return i
end

-- Striped market canvas with a scalloped hem.
function Goods.awning(parent: Instance): ImageLabel
	local w, h, n = 670, 62, 14
	local coral, bone = Color3.fromRGB(222, 86, 62), Color3.fromRGB(255, 236, 206)
	return paint(parent, "awning", w, h, function(x: number, y: number)
		local cell = w / n
		local k = math.floor(x / cell)
		local u = (x / cell - k) * 2 - 1
		local c = if k % 2 == 0 then coral else bone
		local hem = h - 17
		local drop = hem + 15 * math.sqrt(math.max(0, 1 - u * u))
		local shade = 0.78 + 0.3 * (y / h) - 0.16 * math.abs(u) ^ 3 + 0.05 * Paint.fbm(x * 0.06, y * 0.2, 4)
		if y > hem - 2 and y < hem + 1 then
			shade *= 0.8
		end
		if y < 5 then
			shade *= 0.55
		end
		local a = 1 - Paint.smooth(drop - 1, drop + 0.6, y)
		local line = Paint.smooth(drop - 3.4, drop - 2, y)
		c = lerp(c, Color3.fromRGB(110, 40, 40), line)
		return c.R * shade, c.G * shade, c.B * shade, a
	end)
end

return Goods
