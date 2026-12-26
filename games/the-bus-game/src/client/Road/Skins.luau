--!strict
--!native
--[[ Skins: painted surfaces with colour, relief and gloss (SurfaceAppearance made in code), for wet stone, glazed tiles,
planks. Every picture repeats at its edges and lies on a mesh by its box projection (`uv` studs for one picture).
  Skins.get(name) -> SurfaceAppearance?   paints it the first time (yields), a copy may go on any MeshPart
  Skins.wear(part, name, tint)            puts it on
The engine wants live pictures for these maps, so they count against the 80 MB of this client: small maps only. ]]
local AssetService = game:GetService("AssetService")
local Keep = require(script.Parent.Parent.Kit.Keep)
local Pace = require(script.Parent.Parent.Kit.Pace)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Skins = {}

type Pixel = (x: number, y: number) -> (number, number, number, number, number) -- r g b, relief, roughness
local floor, abs, max, min, sqrt, sin, clamp, noise =
	math.floor, math.abs, math.max, math.min, math.sqrt, math.sin, math.clamp, math.noise

local function edge(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function hash(a: number, b: number): number
	local s = sin(a * 127.1 + b * 311.7) * 43758.5453
	return s - floor(s)
end
-- noise that repeats after sx, sy cells
local function loop(x: number, y: number, sx: number, sy: number, seed: number): number
	x %= sx
	y %= sy
	local fx, fy = x / sx, y / sy
	local ox, oy = seed * 7.13, seed * 3.7
	local a = noise(x + ox, y + oy, seed) * (1 - fx) + noise(x - sx + ox, y + oy, seed) * fx
	local b = noise(x + ox, y - sy + oy, seed) * (1 - fx) + noise(x - sx + ox, y - sy + oy, seed) * fx
	return a * (1 - fy) + b * fy
end

local kept: { EditableImage } = {} -- let go and they turn white
local function bake(n: number, buf: buffer): Content
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
	table.insert(kept, img)
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
	return Content.fromObject(img)
end

local rest = Pace.rest

local function shrink(from: buffer, n: number, m: number): buffer
	if n == m then
		return from
	end
	local k = n // m
	local out = buffer.create(m * m * 4)
	for y = 0, m - 1 do
		rest()
		for x = 0, m - 1 do
			local sum = 0
			for j = 0, k - 1 do
				for i = 0, k - 1 do
					sum += buffer.readf32(from, ((y * k + j) * n + x * k + i) * 4)
				end
			end
			buffer.writef32(out, (y * m + x) * 4, sum / (k * k))
		end
	end
	return out
end

-- n: pixels per side. nm, gm: size of the relief and gloss maps. relief: how many pixels high a step from 0 to 1 is
local function make(n: number, nm: number, gm: number, relief: number, fn: Pixel): SurfaceAppearance?
	local colour, high, rough = buffer.create(n * n * 4), buffer.create(n * n * 4), buffer.create(n * n * 4)
	for y = 0, n - 1 do
		rest()
		for x = 0, n - 1 do
			local r, g, b, z, ro = fn(x + 0.5, y + 0.5)
			local i = (y * n + x) * 4
			buffer.writeu32(
				colour,
				i,
				0xFF000000
					+ floor(clamp(b, 0, 1) * 255) * 65536
					+ floor(clamp(g, 0, 1) * 255) * 256
					+ floor(clamp(r, 0, 1) * 255)
			)
			buffer.writef32(high, i, z)
			buffer.writef32(rough, i, ro)
		end
	end
	local z = shrink(high, n, nm)
	local normal = buffer.create(nm * nm * 4)
	for y = 0, nm - 1 do
		rest()
		local up, down = ((y - 1) % nm) * nm, ((y + 1) % nm) * nm
		for x = 0, nm - 1 do
			local left, right = (x - 1) % nm, (x + 1) % nm
			local dx = (buffer.readf32(z, (y * nm + right) * 4) - buffer.readf32(z, (y * nm + left) * 4)) * relief / 2
			local dy = (buffer.readf32(z, (down + x) * 4) - buffer.readf32(z, (up + x) * 4)) * relief / 2
			local l = 1 / sqrt(dx * dx + dy * dy + 1)
			buffer.writeu32(
				normal,
				(y * nm + x) * 4,
				0xFF000000
					+ floor((l * 0.5 + 0.5) * 255) * 65536
					+ floor((dy * l * 0.5 + 0.5) * 255) * 256
					+ floor((-dx * l * 0.5 + 0.5) * 255)
			)
		end
	end
	local small = shrink(rough, n, gm)
	local gloss = buffer.create(gm * gm * 4)
	for i = 0, gm * gm - 1 do
		buffer.writeu32(gloss, i * 4, 0xFF000000 + floor(clamp(buffer.readf32(small, i * 4), 0, 1) * 255) * 0x010101)
	end
	local ok, skin = pcall(function(): SurfaceAppearance
		return (AssetService :: any):CreateSurfaceAppearanceAsync({
			ColorMap = bake(n, colour),
			NormalMap = bake(nm, normal),
			RoughnessMap = bake(gm, gloss),
		})
	end)
	if not ok then
		warn("[Road] skin: " .. tostring(skin))
		return nil
	end
	Keep.skin(skin)
	return skin
end

-- ---------------------------------------------------------------- the surfaces
-- worn slabs in rows of different width, damp: dark and shiny where water stands in the joints and hollows
local function slabs(S: number, wet: number): Pixel
	-- rows of slabs of different depth, cut at different places
	local ROWS, CUTS = { 0 }, {}
	local rng = Random.new(7)
	while ROWS[#ROWS] < 0.94 do
		table.insert(ROWS, ROWS[#ROWS] + rng:NextNumber(0.085, 0.13))
	end
	ROWS[#ROWS] = 1
	for i = 1, #ROWS - 1 do
		local cuts, x = {}, rng:NextNumber(0, 0.08)
		local first = x
		while x < first + 0.92 do
			table.insert(cuts, x % 1)
			x += rng:NextNumber(0.11, 0.21)
		end
		table.sort(cuts)
		CUTS[i] = cuts
	end
	return function(px, py)
		local u, v = px / S, py / S
		u += loop(px / 90, py / 90, S / 90 // 1, S / 90 // 1, 5) * 0.012
		v = (v + loop(px / 110, py / 80, S / 110 // 1, S / 80 // 1, 8) * 0.012) % 1
		local row = 1
		while v > ROWS[row + 1] do
			row += 1
		end
		local cuts = CUTS[row]
		local dy = min(v - ROWS[row], ROWS[row + 1] - v)
		local id, dx = 0, 1
		for i, c in cuts do
			local d = abs(u % 1 - c)
			d = min(d, 1 - d)
			dx = min(dx, d)
			if u % 1 > c then
				id = i
			end
		end
		id %= #cuts
		local gap = min(dx, dy)
		-- corners are round
		if dx < 0.012 and dy < 0.012 then
			gap = max(0, 0.012 - sqrt((0.012 - dx) ^ 2 + (0.012 - dy) ^ 2))
		end
		local stone = edge(0.0008, 0.0062, gap)
		local tone = hash(row * 3.1, id * 7.7 + row)
		local big = loop(px / 150, py / 150, S / 150 // 1, S / 150 // 1, 3)
			+ loop(px / 60, py / 60, S / 60 // 1, S / 60 // 1, 4) * 0.5
		local fine = loop(px / 7, py / 7, S / 7 // 1, S / 7 // 1, 6)
		local hollow = edge(0.05, 0.42, big * wet + (0.5 - tone) * 0.16)
		local k = (0.3 + tone * 0.17 + fine * 0.08 + big * 0.05) * (0.3 + 0.7 * stone)
		k *= 1 - hollow * 0.5
		local warm = tone * 0.1
		return k * (0.86 + warm),
			k * 0.84,
			k * (1.02 - warm),
			stone * (0.8 + tone * 0.2) + fine * 0.05 * (1 - hollow),
			0.62 - hollow * 0.5 - (1 - stone) * 0.12 + fine * 0.1
	end
end

-- small glazed tiles in greys
local function glaze(S: number): Pixel
	return function(px, py)
		local u, v = px / S * 8, py / S * 8
		local row = floor(v)
		u += (row % 2) * 0.5
		local fu, fv = u % 1, v % 1
		local id = hash(floor(u) % 8, row)
		local d = min(min(fu, 1 - fu), min(fv, 1 - fv))
		local tile = edge(0.02, 0.09, d)
		local k = 0.8 + id * 0.24 + loop(px / 30, py / 30, S / 30 // 1, S / 30 // 1, 2) * 0.1
		if id > 0.965 then
			k *= 0.55
		end
		k *= 0.42 + 0.58 * tile
		return k, k, k, edge(0.02, 0.2, d), 0.16 + (1 - tile) * 0.6 + id * 0.08
	end
end

-- varnished wood in greys
local function grain(S: number): Pixel
	return function(px, py)
		local x, y = px / S, py / S
		local bend = loop(x * 3, y * 2, 3, 2, 4) * 0.35
		local ring = abs(((x + bend) * 7 % 1) - 0.5) * 2
		local fine = loop(x * 90, y * 5, 90, 5, 6)
		local k = 0.86 + 0.14 * edge(0.05, 0.9, ring) + fine * 0.2
		return k, k, k, fine * 0.25, 0.42 + fine * 0.2
	end
end

local JOBS: { [string]: () -> SurfaceAppearance? } = {
	slabs = function()
		return make(1024, 512, 256, 2.6, slabs(1024, 1))
	end,
	glaze = function()
		return make(256, 256, 128, 2, glaze(256))
	end,
	wood = function()
		return make(256, 128, 64, 1.2, grain(256))
	end,
}

local made: { [string]: SurfaceAppearance } = {}
local busy: { [string]: boolean } = {}
function Skins.get(name: string): SurfaceAppearance?
	while busy[name] do
		task.wait()
	end
	if made[name] or not JOBS[name] then
		return made[name]
	end
	busy[name] = true
	local ok, skin = pcall(JOBS[name])
	if ok and skin then
		skin.Name = name
		made[name] = skin
	elseif not ok then
		warn("[Road] skin " .. name .. ": " .. tostring(skin))
	end
	busy[name] = nil
	return made[name]
end

-- the colours of a mesh do not come through a skin, so it takes one colour for all
function Skins.wear(part: MeshPart?, name: string, tint: Color3?): MeshPart?
	local skin = Skins.get(name)
	if part and skin then
		local own = skin:Clone();
		(own :: any).Color = tint or Color3.new(1, 1, 1)
		Surface.own(part, own)
	end
	return part
end

Skins.make, Skins.loop, Skins.edge, Skins.hash, Skins.kept = make, loop, edge, hash, kept

return Skins
