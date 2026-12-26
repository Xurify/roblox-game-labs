--!strict
--!native
--[[ House: the pieces that houses are put together from: windows, doors, roofs, thatch, chimneys, lanterns. A house is modelled
with its door towards +Z, standing on y = 0. It has three skins: what is painted, what always glows, and what comes on when it
gets dark (`dusk`). `hinges` are the places where shutters hang, which swing shut in the storm. ]]
local Mesh = require(script.Parent.Mesh)
local Carve = require(script.Parent.Carve)
local Tree = require(script.Parent.Parent.Parent.Kit.Tree)

local House = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp, floor = math.pi, math.cos, math.sin, math.clamp, math.floor
local WHITE = Color3.new(1, 1, 1)

export type Hinge = { at: CFrame, w: number, h: number, color: Color3, open: number } -- open: the way it turns, -1 or 1
export type Door = { frame: Color3?, arch: boolean?, steps: number?, hood: Color3?, glass: boolean? }
export type House = {
	b: Carve.Builder,
	lit: Carve.Builder,
	dusk: Carve.Builder,
	hinges: { Hinge },
	smoke: Vector3?,
	wide: number, -- along the street
	rng: Random,
}

House.CREAM, House.WOOD, House.IRON, House.STONE = c(248, 232, 206), c(112, 74, 62), c(62, 58, 84), c(196, 178, 170)
local CREAM, WOOD, IRON, STONE = House.CREAM, House.WOOD, House.IRON, House.STONE
House.PANE_LOW, House.PANE_HIGH = c(66, 62, 112), c(226, 164, 150) -- the evening stands in the glass

local function tone(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end
House.tone = tone

function House.new(seed: number, wide: number): House
	return {
		b = Mesh.new(),
		lit = Mesh.new(),
		dusk = Mesh.new(),
		hinges = {},
		smoke = nil,
		wide = wide,
		rng = Random.new(seed),
	}
end

local function card(b: Carve.Builder, at: CFrame, w: number, h: number, low: Color3, high: Color3)
	b:quad(
		b:vert(at * v3(-w / 2, -h / 2, 0), low),
		b:vert(at * v3(w / 2, -h / 2, 0), low),
		b:vert(at * v3(w / 2, h / 2, 0), high),
		b:vert(at * v3(-w / 2, h / 2, 0), high)
	)
end
House.card = card

export type Win = {
	glow: ("on" | "dusk" | "off")?,
	frame: Color3?,
	shutter: Color3?, -- they swing
	still: Color3?, -- they do not
	box: Color3?, -- flowers of this colour
	arch: boolean?,
	bars: number?, -- upright ones
}
-- at: the middle of the window in the plane of the wall, its Z looks out
function House.window(h: House, at: CFrame, w: number, tall: number, o: Win)
	local b = h.b
	local frame = o.frame or CREAM
	b:box(v3(w + 0.7, tall + 0.7, 0.4), 0.09, at, frame)
	card(b, at * cf(0, 0, 0.23), w, tall, House.PANE_LOW, House.PANE_HIGH)
	if o.arch then
		b:lathe(
			{ v2(w / 2 + 0.35, 0), v2(w / 2 + 0.35, 0.4), v2(0, 0.4) },
			16,
			at * cf(0, tall / 2, -0.2) * ang(pi / 2, 0, 0),
			frame
		)
		b:lathe(
			{ v2(w / 2, 0.4), v2(w / 2, 0.45), v2(0, 0.45) },
			16,
			at * cf(0, tall / 2, -0.2) * ang(pi / 2, 0, 0),
			House.PANE_HIGH
		)
	end
	local glow = if o.glow == "on" then h.lit elseif o.glow == "dusk" then h.dusk else nil
	if glow then
		card(glow, at * cf(0, 0, 0.3), w - 0.04, tall - 0.04, tone(WHITE, 0.8), WHITE)
		if o.arch then
			glow:lathe(
				{ v2(w / 2 - 0.05, 0.4), v2(w / 2 - 0.05, 0.52), v2(0, 0.52) },
				14,
				at * cf(0, tall / 2, -0.2) * ang(pi / 2, 0, 0),
				WHITE
			)
		end
	end
	local bars = o.bars or 1
	for i = 1, bars do
		b:box(v3(0.18, tall, 0.2), 0.03, at * cf((i / (bars + 1) - 0.5) * w, 0, 0.32), frame)
	end
	b:box(v3(w, 0.18, 0.2), 0.03, at * cf(0, tall * 0.14, 0.32), frame)
	b:box(v3(w + 1.1, 0.34, 0.9), 0.08, at * cf(0, -tall / 2 - 0.4, 0.3), frame)
	local col = o.still
	if col then
		for _, s in { -1, 1 } do
			local p = at * cf(s * (w / 2 + 0.4 + w * 0.24), 0, 0.26) * ang(0, s * -0.16, 0)
			b:box(v3(w * 0.48, tall + 0.3, 0.2), 0.05, p, col)
			b:box(v3(w * 0.34, tall * 0.36, 0.1), 0.02, p * cf(0, tall * 0.22, 0.11), tone(col, 0.78))
			b:box(v3(w * 0.34, tall * 0.36, 0.1), 0.02, p * cf(0, -tall * 0.22, 0.11), tone(col, 0.78))
		end
	end
	local swing = o.shutter
	if swing then
		for _, s in { -1, 1 } do
			table.insert(h.hinges, {
				at = at * cf(s * (w / 2 + 0.2), 0, 0.42) * ang(0, if s > 0 then pi else 0, 0),
				w = w / 2 + 0.15,
				h = tall + 0.3,
				color = swing,
				open = s,
			})
		end
	end
	local petal = o.box
	if petal then
		b:box(v3(w + 0.3, 0.8, 0.9), 0.14, at * cf(0, -tall / 2 - 0.1, 0.9), c(166, 100, 76))
		for i = 0, 6 do
			local x = (i / 6 - 0.5) * w
			b:blob(
				Vector3.one * 0.85,
				1,
				at * cf(x, -tall / 2 + 0.42 + sin(i * 2.3) * 0.14, 0.94 + cos(i * 3) * 0.16),
				if i % 3 == 1 then c(120, 156, 86) else tone(petal, 0.86 + (i % 2) * 0.2)
			)
		end
	end
end

-- a shutter one stud wide and high, its hinge at x = 0
function House.shutter(): Carve.Builder
	local b = Mesh.new()
	b:box(v3(1, 1, 0.16), 0.012, cf(0.5, 0, 0), tone(WHITE, 0.98))
	for i = 0, 1 do
		for q = 0, 3 do
			b:box(v3(0.7, 0.07, 0.2), 0.01, cf(0.5, -0.36 + i * 0.44 + q * 0.09, 0), tone(WHITE, 0.72))
		end
	end
	return b
end

function House.door(h: House, at: CFrame, w: number, tall: number, col: Color3, o: Door?)
	local b = h.b
	local q: Door = o or {}
	local frame = q.frame or CREAM
	b:box(v3(w + 1, tall + 0.6, 0.5), 0.1, at * cf(0, tall / 2 + 0.1, 0), frame)
	b:box(v3(w, tall, 0.6), 0.08, at * cf(0, tall / 2, 0.06), col)
	if q.arch then
		b:lathe(
			{ v2(w / 2 + 0.5, 0), v2(w / 2 + 0.5, 0.5), v2(0, 0.5) },
			18,
			at * cf(0, tall, -0.25) * ang(pi / 2, 0, 0),
			frame
		)
		b:lathe({ v2(w / 2, 0.5), v2(w / 2, 0.62), v2(0, 0.62) }, 18, at * cf(0, tall, -0.25) * ang(pi / 2, 0, 0), col)
	end
	for i = 1, 3 do
		b:box(v3(0.07, tall - 0.5, 0.06), 0.01, at * cf((i / 4 - 0.5) * w, tall / 2, 0.38), tone(col, 0.68))
	end
	for _, y in { 0.24, 0.78 } do
		b:box(v3(w * 0.72, 0.24, 0.1), 0.03, at * cf(-w * 0.12, tall * y, 0.4), IRON)
	end
	if q.glass then
		card(h.dusk, at * cf(0, tall * 0.76, 0.46), w * 0.5, tall * 0.2, WHITE, WHITE)
		card(b, at * cf(0, tall * 0.76, 0.42), w * 0.5, tall * 0.2, House.PANE_LOW, House.PANE_HIGH)
	end
	b:blob(Vector3.one * 0.38, 1, at * cf(w * 0.34, tall * 0.46, 0.56), c(240, 196, 96))
	for i = 1, q.steps or 1 do
		b:box(
			v3(w + 1.4 + (i - 1) * 0.8, 0.5, 1.3 + (i - 1) * 1),
			0.12,
			at * cf(0, 0.55 * ((q.steps or 1) - i) + 0.1, 0.8 + (i - 1) * 0.5),
			STONE
		)
	end
	-- somebody waters these
	for _, s in { -1, 1 } do
		local pot = at * cf(s * (w / 2 + 1.15), 0, 1)
		local small = (if s > 0 then 1 else 0.8)
		b:lathe({ v2(0.42, 0), v2(0.6, 0.9), v2(0.7, 0.9), v2(0.7, 1.1), v2(0, 1.05) }, 8, pot, c(196, 112, 82))
		local lumps: { Tree.Lump } = { { at = pot * v3(0, 1.7 * small, 0), size = v3(1.7, 1.7 * small, 1.7) } }
		Tree.crown(b, lumps, { col = c(122, 148, 76), seed = 2 + s, leaf = 0.55 })
		for i = 1, 5 do
			local a = i * 2.4 + s
			b:blob(
				Vector3.one * 0.36,
				0,
				pot * cf(cos(a) * 0.66, 1.5 * small + (i % 3) * 0.32, sin(a) * 0.66),
				if s > 0 then c(236, 120, 104) else c(250, 214, 120)
			)
		end
	end
	local hood = q.hood
	if hood then
		b:box(
			v3(w + 2, 0.4, 2.2),
			0.1,
			at * cf(0, tall + (if q.arch then w / 2 + 0.8 else 1.1), 0.9) * ang(0.34, 0, 0),
			hood
		)
		for _, s in { -1, 1 } do
			b:tube({ at * v3(s * w * 0.6, tall - 0.6, 0.2), at * v3(s * w * 0.6, tall + 0.6, 1.6) }, 0.14, 5, WOOD)
		end
	end
end

-- Walls that lean and bulge a little. y0 to y1, front face at z = d / 2 + out
function House.wall(b: Carve.Builder, w: number, d: number, y0: number, y1: number, out: number, col: Color3)
	b:box(v3(w, y1 - y0, d + out), 0.14, cf(0, (y0 + y1) / 2, out / 2), col)
	if y0 > 0.5 then
		return
	end
	-- it stands on field stones, and dressed stones hold its corners: without them a house is a box on a lawn
	local foot = STONE:Lerp(col, 0.18)
	local function dice(k: number): number
		return clamp(math.noise(w * 1.7 + k * 0.73, d * 1.3, k * 1.9) + 0.5, 0, 1)
	end
	local n = 0
	local function row(from: Vector3, along: Vector3, long: number, turn: number)
		local x = 0
		while x < long - 0.3 do
			n += 1
			local wide = math.min(1.5 + dice(n) * 1.5, long - x)
			local high = 1 + dice(n + 40) * 0.75
			Carve.slab(
				b,
				v3(wide - 0.08, 0.36, high),
				0.1,
				cf(from + along * (x + wide / 2) + v3(0, high / 2 - 0.1, 0))
					* ang(0, turn, (dice(n + 80) - 0.5) * 0.05)
					* ang(pi / 2, 0, 0),
				tone(foot, 0.84 + dice(n + 120) * 0.26),
				true
			)
			x += wide
		end
	end
	local front, back = d / 2 + out, -d / 2
	row(v3(-w / 2, 0, front), Vector3.xAxis, w, 0)
	for _, s in { -1, 1 } do
		row(v3(s * w / 2, 0, back), Vector3.zAxis, front - back, s * pi / 2)
		for i = 1, floor((y1 - y0 - 1.6) / 1.25) do
			local long = if i % 2 == 0 then 1.5 else 0.95
			b:box(
				v3(long, 1.12, 2.45 - long),
				0.05,
				cf(s * (w / 2 + 0.1 - long / 2), 1.1 + i * 1.25, front + 0.1 - (2.45 - long) / 2),
				tone(foot, 0.96 + dice(i * s + 200) * 0.2)
			)
		end
	end
end

--[[ A roof of single tiles that swings out at the eaves. at = middle of the eaves; front = true: the gable looks at the street.
span = half the width of the slope with its overhang, long = the length of the ridge ]]
function House.roof(
	h: House,
	at: CFrame,
	span: number,
	long: number,
	rise: number,
	col: Color3,
	wall: Color3?,
	curl: number?,
	rows: number?
)
	local b, rng = h.b, h.rng
	local n = rows or 7
	local power = curl or 1.35
	local function curve(t: number): (number, number)
		return span * (1 - t), rise * t ^ power
	end
	local across = math.max(3, math.floor(long / 3.2))
	for _, s in { -1, 1 } do
		for i = 0, n - 1 do
			local x0, y0 = curve(i / n)
			local x1, y1 = curve((i + 1) / n)
			local run = v2(x1 - x0, y1 - y0)
			local mid = at * v3(s * (x0 + x1) / 2, (y0 + y1) / 2, 0)
			local face =
				CFrame.lookAt(mid, mid + at.LookVector * -1, at:VectorToWorldSpace(v3(s * run.Y, -run.X, 0)).Unit)
			for k = 1, across do
				local size = v3(run.Magnitude + 0.6, 0.42, long / across - 0.05)
				local tile = face
					* cf(
						0,
						0.1 + rng:NextNumber(-0.05, 0.07),
						((k - 0.5) / across - 0.5 + (i % 2) * 0.12 / across) * long
					)
				local own = tone(col, rng:NextNumber(0.8, 1.14) * (0.88 + i * 0.03))
				if i == 0 then
					b:box(size, 0.07, tile, own) -- one looks at the eaves from below
				else
					Carve.slab(b, size, 0.09, tile, own)
				end
			end
		end
	end
	b:tube({ at * v3(0, rise + 0.1, -long / 2), at * v3(0, rise + 0.1, long / 2) }, 0.42, 6, tone(col, 0.84))
	if wall then
		local steps = 6
		for i = 0, steps - 1 do
			local r0, h0 = curve(i / steps)
			local r1, h1 = curve((i + 1) / steps)
			local a0: number, a1: number = math.max(r0 - 1.3, 0), math.max(r1 - 1.3 * (1 - (i + 1) / steps), 0)
			for _, s in { -1, 1 } do
				local z = s * (long / 2 - 1)
				Carve.face(
					b,
					b:vert(at * v3(-a0, h0, z), wall),
					b:vert(at * v3(a0, h0, z), wall),
					b:vert(at * v3(a1, h1, z), wall),
					b:vert(at * v3(-a1, h1, z), wall),
					at:VectorToWorldSpace(v3(0, 0, s))
				)
			end
		end
	end
end

-- Straw, thick and round like a hat. The ridge runs along x of `at`
function House.thatch(b: Carve.Builder, at: CFrame, w: number, d: number, rise: number, col: Color3)
	local nx, nz = 18, 16
	local ids: { { number } } = {}
	for i = 0, nx do
		ids[i] = {}
		local u = i / nx * 2 - 1
		local ends = 1 - math.abs(u) ^ 5
		for k = 0, nz do
			local t = k / nz * 2 - 1
			local z = t * d / 2
			local y = rise * (1 - math.abs(t) ^ 1.6) * (0.72 + 0.28 * ends)
			-- brows over the windows of the front
			if t > 0.4 then
				y += math.max(0, cos(u * pi * 2.2)) * 0.7 * (t - 0.4)
			end
			local n = math.noise(u * 4, t * 3, 5) * 0.5
			local stripe = 0.86 + 0.18 * ((i * 7 + k * 3) % 4) / 3
			ids[i][k] = b:vert(at * v3(u * w / 2, y + n, z), tone(col, stripe * (0.8 + 0.25 * (1 - math.abs(t)))))
		end
	end
	local up = at.UpVector
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			Carve.face(b, ids[i][k], ids[i][k + 1], ids[i + 1][k + 1], ids[i + 1][k], up)
		end
	end
	-- the cut edge, thick
	local function rim(a: number, e: number, out: any)
		local p, q = b.p[a], b.p[e]
		local dark = tone(col, 0.6)
		local lower = up * -1.5 - out * 0.7
		Carve.face(
			b,
			b:vert(p, tone(col, 0.86)),
			b:vert(q, tone(col, 0.86)),
			b:vert(q + lower, dark),
			b:vert(p + lower, dark),
			out
		)
	end
	for i = 0, nx - 1 do
		rim(ids[i][nz], ids[i + 1][nz], -at.LookVector)
		rim(ids[i][0], ids[i + 1][0], at.LookVector)
	end
	for k = 0, nz - 1 do
		rim(ids[0][k], ids[0][k + 1], -at.RightVector)
		rim(ids[nx][k], ids[nx][k + 1], at.RightVector)
	end
	-- the ridge, laced down
	for i = 0, 8 do
		local x = (i / 8 - 0.5) * w * 0.84
		b:blob(
			v3(w / 8.4, 1.3, 2.6),
			1,
			at * cf(x, rise * (0.72 + 0.28 * (1 - math.abs(i / 4 - 1) ^ 5)) + 0.1, 0),
			tone(col, 0.74 + (i % 2) * 0.12)
		)
	end
end

function House.chimney(h: House, at: Vector3, tall: number, col: Color3, pots: number?)
	local b = h.b
	b:box(v3(2.2, tall, 2), 0.14, cf(at + v3(0, tall / 2, 0)), col)
	for i = 0, math.floor(tall / 1.6) do
		b:box(v3(1, 0.5, 0.2), 0.04, cf(at + v3((i % 2 - 0.5) * 0.9, 0.6 + i * 1.6, 1)), tone(col, 0.82))
	end
	b:box(v3(2.8, 0.6, 2.6), 0.14, cf(at + v3(0, tall, 0)), tone(col, 1.16))
	local n = pots or 2
	for i = 1, n do
		local x = (i - (n + 1) / 2) * 1
		b:lathe(
			{ v2(0.44, 0), v2(0.34, 1.5), v2(0.46, 1.7), v2(0, 1.6) },
			8,
			cf(at + v3(x, tall + 0.2, 0)),
			c(206, 122, 86)
		)
	end
	h.smoke = at + v3(0, tall + 2, 0)
end

-- a lantern on an iron arm beside the door
function House.lantern(h: House, at: CFrame)
	h.b:tube({ at * v3(0, 0, 0), at * v3(0, 0.5, 1), at * v3(0, 0.2, 1.5) }, 0.1, 5, IRON)
	h.b:lathe({ v2(0.62, 0), v2(0.2, 0.5), v2(0, 0.7) }, 6, at * cf(0, -0.3, 1.5), IRON)
	h.b:lathe({ v2(0, -0.1), v2(0.4, 0) }, 6, at * cf(0, -1.4, 1.5), IRON)
	h.lit:lathe({ v2(0.34, 0), v2(0.54, 1.1), v2(0, 1.1) }, 6, at * cf(0, -1.4, 1.5), WHITE)
end

-- beams on a wall of plaster: upright, slanted, crossed. at = lower middle of the wall
function House.timber(b: Carve.Builder, at: CFrame, w: number, tall: number, col: Color3?)
	local wood = col or WOOD
	b:box(v3(w + 0.3, 0.6, 0.5), 0.1, at * cf(0, 0.1, 0.02), wood)
	b:box(v3(w + 0.3, 0.5, 0.4), 0.1, at * cf(0, tall - 0.1, 0.02), wood)
	local n = math.floor(w / 4 + 0.5)
	for i = 0, n do
		b:box(v3(0.5, tall, 0.36), 0.06, at * cf((i / n - 0.5) * (w - 0.4), tall / 2, 0.02), wood)
	end
	for _, s in { -1, 1 } do
		local x = s * (w / 2 - w / n / 2)
		b:box(
			v3(0.36, math.sqrt(tall ^ 2 + (w / n) ^ 2) * 0.96, 0.28),
			0.05,
			at * cf(x, tall / 2, 0) * ang(0, 0, s * math.atan2(w / n, tall)),
			wood
		)
	end
end

-- A little out of true, as old houses are, but nothing that looks as if it falls over. Then the ground takes away some light
function House.finish(h: House, tall: number, lean: number, dark: number?)
	local seed = h.rng:NextNumber(0, 9)
	local function crooked(p: Vector3): Vector3
		local t = clamp(p.Y / tall, 0, 1.4)
		return p
			+ v3(p.Y * lean * 0.3 + sin(p.Y * 0.17 + seed) * 0.14 * t, sin(p.X * 0.32 + seed) * 0.1 * t, t * t * 0.4)
	end
	for _, b in { h.b, h.lit, h.dusk } do
		Carve.warp(b, crooked)
	end
	for _, q in h.hinges do
		q.at = q.at - q.at.Position + crooked(q.at.Position)
	end
	if h.smoke then
		h.smoke = crooked(h.smoke)
	end
	local low = dark or 0.7
	h.b:paint(function(p, col)
		local k = low + (1.08 - low) * clamp(p.Y / (tall * 0.6), 0, 1)
		return tone(col, k):Lerp(c(120, 70, 110), clamp(1 - k, 0, 1) * 0.35)
	end)
end

return House
