--!strict
-- Sculpts things in code: one drawing, one mesh for each stuff it is made of, copied as often as you like.
--   Make.load()                                         paint the surfaces first (yields)
--   local m = Make.put("matchbox", draw, at, parent, scale?)   draw(pen) runs once; pen("wood") gives a Mesh builder
local Mesh = require(script.Parent.Mesh)
local Weave = require(script.Parent.Weave)

local Make = {}
export type B = Mesh.Builder
export type Pen = (stuff: string) -> Mesh.Builder
export type Draw = (Pen) -> ()
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
Make.Mesh = Mesh

export type Stuff = {
	skin: string?,
	material: Enum.Material?,
	uv: number?, -- studs for one picture
	smooth: number?,
	shine: number?,
	clear: number?,
	dark: boolean?, -- throws no shadow
	shade: { any }?, -- low, high, under, grain: light painted into the colours
}
Make.stuffs = {
	-- the engine's own surfaces: every shape can have its own colour
	wood = { material = M.Wood },
	paper = { material = M.Cardboard },
	cloth = { material = M.Fabric, smooth = 70 },
	hide = { material = M.Leather, smooth = 50 },
	plaster = { material = M.Plaster, smooth = 50 },
	earth = { material = M.Sand, smooth = 60 },
	paint = { material = M.SmoothPlastic, smooth = 55 },
	china = { material = M.SmoothPlastic, shine = 0.07, smooth = 60 },
	stone = { material = M.Slate, smooth = 40 },
	leaf = { material = M.SmoothPlastic, smooth = 60 },
	glow = { material = M.Neon, dark = true, smooth = 60 },
	glass = { material = M.Glass, clear = 0.72, dark = true, smooth = 60, shine = 0.1 },
	ink = { material = M.SmoothPlastic, shine = 0.12, smooth = 60 },
	-- painted surfaces take ONE colour for a whole part, the colour of their first shape.
	-- For a second colour use a second pen: pen("knit#2")
	fine = { skin = "wood", uv = 14 },
	knit = { skin = "knit", uv = 2.6, smooth = 80 },
	bigknit = { skin = "knit", uv = 6.5, smooth = 80 },
	velvet = { skin = "velvet", uv = 6, smooth = 70 },
	fur = { skin = "fur", uv = 5, smooth = 80 },
	linen = { skin = "linen", uv = 4, smooth = 70 },
	brass = { skin = "brass", uv = 4, smooth = 50 },
	silver = { skin = "silver", uv = 4, smooth = 50 },
	brick = { skin = "brick", uv = 22 },
	wall = { skin = "plaster", uv = 30 },
	print = { skin = "prints" },
	boards = { skin = "boards", uv = 24 },
	tiles = { skin = "tiles", uv = 24 },
	sprigs = { skin = "sprigs", uv = 15 },
	sprigsCold = { skin = "sprigsCold", uv = 18 },
	rug = { skin = "rug", uv = 16 },
} :: { [string]: Stuff }

Make.took = 0
local made: { [string]: Model } = {}
local waiting: { [string]: boolean } = {}

Make.progress = 0 -- 0..1 while the world is made, for the loading picture
local SKINS = {
	"wood",
	"brass",
	"silver",
	"velvet",
	"linen",
	"knit",
	"fur",
	"paper",
	"plaster",
	"brick",
	"boards",
	"tiles",
	"sprigs",
	"sprigsCold",
	"rug",
	"prints",
}
-- Painting goes on by itself; a shape that needs a surface waits for that one only.
local MESHES = 760 -- about so many are built at the start
local painted, built, painting = 0, 0, false
Make.built = 0
local function count()
	Make.built = built
	Make.progress = math.min(0.99, 0.4 * painted / #SKINS + 0.6 * built / MESHES)
end
-- the match of the title keeps burning while all this is made: never more than one frame's worth of work in one go
-- (at least 12 ms; on a slow machine more than half of the frame, or it would load forever)
Weave.slice = 0.03
local since, picture, share = os.clock(), -1, 0.012
Mesh.pace = function()
	while true do
		if time() ~= picture then -- the first one in this frame
			share = math.clamp((time() - picture) * 0.6, 0.012, 0.05)
			picture, since = time(), os.clock()
			return
		elseif os.clock() - since < share then
			return
		end
		task.wait()
	end
end
function Make.load()
	painting = true
	task.spawn(function()
		for _, name in SKINS do
			Weave.load({ name })
			painted += 1
			count()
			task.wait()
		end
		painting = false
	end)
end

-- a drawing becomes a model standing on its own origin
function Make.sculpt(name: string, fn: Draw): Model
	local pens: { [string]: Mesh.Builder } = {}
	fn(function(stuff: string): Mesh.Builder
		local b = pens[stuff]
		if not b then
			b = Mesh.new()
			pens[stuff] = b
		end
		return b
	end)
	local model = Instance.new("Model")
	model.Name = name
	for stuff, b in pens do
		local k: Stuff = Make.stuffs[string.match(stuff, "^%a+") :: string]
		assert(k, "no such stuff: " .. stuff)
		if #b.f > 0 then
			while k.skin and painting and not Weave.get(k.skin) do
				task.wait()
			end
			local part = b:build({
				name = stuff,
				smooth = k.smooth or 38,
				uv = k.uv or 4,
				material = k.material,
				reflectance = k.shine,
				skin = if k.skin then Weave.get(k.skin) else nil,
			})
			built += 1
			count()
			if part then
				local skin = part:FindFirstChildOfClass("SurfaceAppearance")
				if skin then
					skin.Color = b.c[1]
				end
				if k.clear then
					part.Transparency = k.clear
				end
				part.CastShadow = not k.dark
				part.CFrame = cf(part:GetAttribute("Offset") :: Vector3)
				part.Parent = model
			end
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

-- the finished model to copy from. Yields the first time.
function Make.get(name: string, fn: Draw): Model
	while waiting[name] do
		task.wait()
	end
	if not made[name] then
		waiting[name] = true
		local ok, m = pcall(Make.sculpt, name, fn)
		waiting[name] = nil
		if not ok then
			warn("[Make] " .. name .. ": " .. tostring(m))
			m = Instance.new("Model")
		end
		made[name] = m :: Model
	end
	return made[name]
end

function Make.put(name: string, fn: Draw, at: CFrame, parent: Instance?, scale: number?): Model
	local m = Make.get(name, fn):Clone()
	if scale and scale ~= 1 then
		m:ScaleTo(scale)
	end
	m:PivotTo(at)
	m.Parent = parent
	return m
end

-- many jobs at once, and wait for all of them
function Make.all(jobs: { () -> () })
	local left = #jobs
	for i, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Make] job " .. i .. ": " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
end

-- ------------------------------------------------------------ shapes that come back everywhere
function Make.ball(b: B, r: number, at: Vector3, colour: Color3?, detail: number?)
	b:blob(v3(r, r, r) * 2, detail or 2, cf(at), colour)
end
function Make.cone(b: B, r0: number, r1: number, h: number, at: CFrame, colour: Color3?, sides: number?)
	b:lathe({ v2(r0, 0), v2(r1, h) }, sides or 16, at, colour)
end
-- a flat picture of the print page. It faces -z of `at`, w wide, h high, its middle at the origin
function Make.card(b: B, cell: number, w: number, h: number, at: CFrame, colour: Color3?)
	local a, c = Weave.print(cell)
	local base = #b.p
	for _, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do
		local i = b:vert(at:PointToWorldSpace(v3(q[1] * w / 2, q[2] * h / 2, 0)), colour)
		b.u[i] = v2(if q[1] > 0 then a.X else c.X, if q[2] > 0 then a.Y else c.Y)
	end
	b:quad(base + 1, base + 4, base + 3, base + 2)
end
-- a print wrapped around a round thing, `times` side by side
function Make.band(b: B, cell: number, r: number, y0: number, y1: number, times: number, at: CFrame, colour: Color3?)
	local a, c = Weave.print(cell)
	local n = math.max(1, math.round(24 / times))
	for t = 0, times - 1 do
		for i = 0, n - 1 do
			local ids = {}
			for _, q in { { i, y0 }, { i + 1, y0 }, { i + 1, y1 }, { i, y1 } } do
				local u = (t + q[1] / n) / times * math.pi * 2
				local k = b:vert(at:PointToWorldSpace(v3(math.cos(u) * r, q[2], -math.sin(u) * r)), colour)
				b.u[k] = v2(a.X + (c.X - a.X) * q[1] / n, if q[2] == y0 then c.Y else a.Y)
				table.insert(ids, k)
			end
			b:quad(ids[1], ids[2], ids[3], ids[4])
		end
	end
end
-- a rope or wire that hangs between two points
function Make.hang(a: Vector3, b: Vector3, sag: number, steps: number): { Vector3 }
	local out = {}
	for i = 0, steps do
		local t = i / steps
		table.insert(out, a:Lerp(b, t) - v3(0, sag * 4 * t * (1 - t), 0))
	end
	return out
end
function Make.rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
function Make.dim(c: Color3, k: number): Color3
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
local _ = ang

return Make
