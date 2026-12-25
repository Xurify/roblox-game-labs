--!strict
--[[ Mess: what lies about in the bus until somebody wipes it (Sim/Mess says what and when). One can see what each one was: a
puddle, a cup of cocoa with its marshmallows, wet paws, cake, a candy paper, a tissue, a lollipop that sticks to a seat.
  Mess.new(model), m:set(list)       everything that lies there now, a new state
  m:add(id, at, what?, seat?)        one more: it runs out quickly
  m:wipe(id, shine?)                 gets smaller under the mop; then the clean place shines for a moment
  m:step(dt) ]]
local client = script.Parent.Parent.Parent
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Mesh = require(client.Kit.Mesh)

local Mess = {}
Mess.__index = Mess
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local rgb = Color3.fromRGB

type Pool = { part: MeshPart, size: Vector3, at: CFrame, k: number, gone: boolean, clear: number }
type Gleam = { part: MeshPart, size: Vector3, at: CFrame, t: number }
export type Mess = typeof(setmetatable(
	{} :: {
		model: Model,
		pools: { [number]: Pool },
		want: { [number]: string }, -- what should lie there: a piece may still be on its way when it is wiped
		gleams: { Gleam },
	},
	Mess
))
Mess.GLEAM = 1.5 -- seconds

local COCOA, COCOA_EDGE = rgb(88, 45, 23), rgb(126, 72, 40)
local WATER, WATER_EDGE = rgb(92, 150, 178), rgb(164, 208, 220)
local MUD, MUD_THIN = rgb(96, 78, 62), rgb(118, 99, 81) -- dull, and the last steps have less of it
local CREAM, CORAL, GOLD = rgb(246, 230, 194), rgb(218, 82, 60), rgb(222, 166, 88)

-- a soft flat shape on the floor. `deep` = the colour of its middle
local function flat(
	b: Mesh.Builder,
	x: number,
	z: number,
	rx: number,
	rz: number,
	turn: number,
	wild: number,
	n: number,
	edge: Color3,
	deep: Color3?
)
	local out = {}
	for i = 0, n - 1 do
		local a = i / n * 2 * pi
		local r = 1 + wild * (sin(a * 3 + 0.7) * 0.6 + sin(a * 5 + 2) * 0.45 + sin(a * 2 - 1) * 0.35)
		out[i + 1] = v2(cos(a) * rx * r, sin(a) * rz * r)
	end
	local lie = cf(x, 0, z) * ang(0, turn, 0) * ang(-pi / 2, 0, 0)
	b:extrude(out, 0.05, 0.045, lie * cf(0, 0, 0.012), edge)
	if deep then
		for i, p in out do
			out[i] = p * 0.86
		end
		b:extrude(out, 0.05, 0.04, lie * cf(0, 0, 0.026), deep)
	end
end
-- mud that has been stepped flat: no thickness anybody could see, only enough to lie clear of the floor
local PRINT = 0.012
local function stain(
	b: Mesh.Builder,
	x: number,
	z: number,
	rx: number,
	rz: number,
	wild: number,
	n: number,
	color: Color3
)
	local out = {}
	for i = 0, n - 1 do
		local a = i / n * 2 * pi
		local r = 1 + wild * (sin(a * 3 + x * 9) * 0.6 + sin(a * 5 + z * 7) * 0.5)
		out[i + 1] = v2(cos(a) * rx * r, sin(a) * rz * r)
	end
	b:extrude(out, PRINT, 0.002, cf(x, PRINT / 2, z) * ang(-pi / 2, 0, 0), color)
end
local function puddle(b: Mesh.Builder, edge: Color3, deep: Color3)
	flat(b, 0, 0, 1.1, 0.8, 0.3, 0.17, 40, edge, deep)
	flat(b, 1.22, -0.42, 0.17, 0.13, 0.4, 0.05, 12, edge)
	flat(b, 1.02, 0.5, 0.1, 0.1, 0, 0, 10, edge)
	flat(b, -1.12, -0.5, 0.13, 0.1, 0.8, 0.05, 12, edge)
end
-- { how it is built, how much it mirrors, how much one sees through it }
local MAKE: { [string]: { any } } = {
	water = {
		function(b: Mesh.Builder)
			puddle(b, WATER_EDGE, WATER)
			-- the window in it
			b:blob(v3(0.62, 0.02, 0.2), 3, cf(-0.35, 0.062, -0.24) * ang(0, 0.5, 0), rgb(222, 240, 242))
		end,
		0.12,
		0.18,
	},
	cocoa = {
		function(b: Mesh.Builder)
			puddle(b, COCOA_EDGE, COCOA)
			for i, p in { v3(0.3, 0.09, 0.12), v3(-0.18, 0.09, -0.2), v3(0.02, 0.09, 0.3) } do
				b:blob(v3(0.2, 0.15, 0.2), 2, cf(p) * ang(0, i, 0.15), CREAM)
			end
		end,
		0.04,
	},
	paws = {
		-- four steps to the back of the bus, left and right
		function(b: Mesh.Builder)
			for i = 0, 3 do
				local side = if i % 2 == 0 then -1 else 1
				local x, z = side * 0.46, -1.2 + i * 0.8
				local k = 1.3 - i * 0.08 -- the first one has most of it
				local color = MUD:Lerp(MUD_THIN, i / 3)
				stain(b, x, z, 0.22 * k, 0.18 * k, 0.09, 20, color)
				for toe = -1, 1 do
					local dz = 0.34 - math.abs(toe) * 0.08
					stain(b, x + toe * 0.19 * k, z + dz * k, 0.08 * k, 0.1 * k, 0.07, 12, color)
				end
			end
		end,
		0,
		0.16, -- the floor shows through
	},
	boots = {
		-- one wet print of a boot, a sole and a heel, with a few drops. Always the left one
		function(b: Mesh.Builder)
			flat(b, 0.02, 0.2, 0.36, 0.52, 0.12, 0.05, 26, WATER_EDGE, WATER)
			flat(b, 0.06, -0.62, 0.27, 0.26, 0, 0.04, 20, WATER_EDGE, WATER)
			for i = 0, 2 do
				b:box(v3(0.44, 0.02, 0.07), 0.01, cf(0.03, 0.075, 0.02 + i * 0.2), WATER_EDGE)
			end
			for i = 1, 5 do
				local a = i * 2.2
				b:blob(v3(0.12, 0.06, 0.12), 2, cf(cos(a) * 0.62, 0.03, sin(a) * 0.9), WATER_EDGE)
			end
		end,
		0.12,
		0.12,
	},
	crumbs = {
		function(b: Mesh.Builder)
			-- a corner of the cake, and what fell off it
			b:blob(v3(0.5, 0.3, 0.42), 3, cf(-0.1, 0.12, 0) * ang(0, 0.5, 0), GOLD, Mesh.rough(0.1, 3, 4))
			b:blob(v3(0.46, 0.14, 0.38), 2, cf(-0.1, 0.25, 0) * ang(0, 0.5, 0), CREAM, Mesh.rough(0.06, 2, 9))
			for i = 1, 14 do
				local a, r = i * 2.4, 0.34 + (i % 5) * 0.13
				local s = 0.12 + (i % 3) * 0.05
				b:blob(
					v3(s, s * 0.7, s),
					1,
					cf(cos(a) * r * 1.15, s * 0.35, sin(a) * r),
					if i % 4 == 0 then CREAM else GOLD
				)
			end
		end,
		0,
	},
	wrapper = {
		-- the paper of a candy, open: striped, with a twisted end on each side
		function(b: Mesh.Builder)
			b:blob(v3(0.62, 0.2, 0.46), 3, cf(0, 0.1, 0), CREAM, function(d: Vector3)
				return 1 + 0.07 * sin(d.X * 9 + d.Z * 5)
			end)
			for i = -1, 1 do
				local x = i * 0.17
				b:tube(
					Mesh.curve({
						v3(x - 0.03, 0.05, -0.22),
						v3(x, 0.205 - math.abs(i) * 0.03, 0),
						v3(x + 0.03, 0.05, 0.22),
					}, 4),
					0.04,
					6,
					CORAL
				)
			end
			for side = -1, 1, 2 do
				b:blob(v3(0.12, 0.11, 0.13), 2, cf(side * 0.33, 0.1, 0), CORAL)
				-- a small fan
				b:blob(v3(0.3, 0.09, 0.42), 3, cf(side * 0.46, 0.08, 0), CREAM, function(d: Vector3)
					local out = 0.5 + 0.5 * d.X * side
					return (0.55 + 0.45 * out) * (1 + 0.12 * out * cos(d.Z * 11))
				end)
			end
		end,
		0.03,
	},
	tissue = {
		function(b: Mesh.Builder)
			local white = rgb(240, 238, 232)
			b:blob(v3(0.62, 0.42, 0.56), 3, cf(0, 0.17, 0), white, Mesh.rough(0.16, 2.6, 2))
			-- two corners stick out
			b:blob(v3(0.42, 0.07, 0.3), 2, cf(0.3, 0.07, 0.14) * ang(0.1, 0.5, 0.25), white)
			b:blob(v3(0.36, 0.07, 0.26), 2, cf(-0.26, 0.3, -0.1) * ang(0, 0.2, -0.7), white)
		end,
		0,
	},
	sticky = {
		-- on a cushion: a pink patch, and the lollipop that made it
		function(b: Mesh.Builder)
			-- round on top, as the cushion is
			local pink = rgb(240, 140, 148)
			b:blob(v3(1.25, 0.2, 0.95), 4, cf(0, 0.03, 0), pink, function(d: Vector3)
				local a = math.atan2(d.Z, d.X)
				return 1 + 0.14 * sin(a * 3 + 0.7) + 0.08 * sin(a * 5 + 2)
			end)
			b:blob(v3(0.2, 0.1, 0.16), 2, cf(0.7, 0.03, 0.3), pink)
			b:blob(v3(0.52, 0.2, 0.52), 3, cf(-0.06, 0.19, -0.04), CORAL)
			b:tube(
				Mesh.curve(
					{ v3(-0.2, 0.28, -0.04), v3(-0.06, 0.3, 0.1), v3(0.08, 0.28, -0.04), v3(-0.06, 0.3, -0.14) },
					4
				),
				0.025,
				5,
				CREAM
			)
			b:tube({ v3(0.12, 0.2, 0.06), v3(0.74, 0.36, 0.36) }, 0.045, 6, CREAM)
		end,
		0.08,
	},
	-- three stars and a soft ring, for a place that has just become clean
	gleam = {
		function(b: Mesh.Builder)
			for _, s in { { 0, 0, 0.78 }, { 0.8, -0.55, 0.4 }, { -0.72, 0.6, 0.32 } } do
				local out = {}
				for i = 0, 47 do
					local a = i / 48 * 2 * pi
					-- a twinkle: four points, drawn in between them
					local r = s[3] / (math.abs(cos(a)) ^ 0.58 + math.abs(sin(a)) ^ 0.58) ^ 1.72
					out[i + 1] = v2(cos(a) * r, sin(a) * r)
				end
				b:extrude(out, 0.03, 0.012, cf(s[1], 0.03, s[2]) * ang(-pi / 2, 0, 0), rgb(255, 240, 200))
			end
		end,
		0,
	},
}

local made: { [string]: MeshPart } = {}
local making: { [string]: { thread } } = {}
local function piece(what: string): MeshPart?
	if made[what] then
		return made[what]
	end
	if making[what] then
		-- two mugs tip over in the same moment, and the piece is still being made
		table.insert(making[what], coroutine.running())
		coroutine.yield()
		return made[what]
	end
	making[what] = {}
	local spec = MAKE[what]
	local ok, part = pcall(function()
		local b = Mesh.new()
		spec[1](b)
		return b:build({
			smooth = 60,
			name = if what == "gleam" then "Gleam" else "Mess",
			reflectance = spec[2],
			material = if what == "gleam"
				then Enum.Material.Neon
				elseif what == "paws" then Enum.Material.Sand
				else Enum.Material.SmoothPlastic,
		})
	end)
	if ok and part then
		made[what] = part :: MeshPart
	end
	local waiting = making[what]
	making[what] = nil :: any
	for _, co in waiting do
		task.defer(co)
	end
	return made[what]
end

function Mess.new(model: Model): Mess
	return setmetatable({ model = model, pools = {}, want = {}, gleams = {} }, Mess)
end
-- on the runner, on the boards or on a cushion. Each one lies differently, and none reaches under a bench
-- small things are shown a bit bigger, or nobody finds them from the other end of the bus
local BIG: { [string]: number } = { wrapper = 1.7, tissue = 1.45, crumbs = 1.35 }
local function lies(id: number, at: Vector3, what: string, seat: number?): CFrame
	local s = seat and BusPlan.SEATS[seat]
	if s then
		return s.at * cf(0, 0.12, -0.25) * ang(0, (id * 2.4) % 1.2 - 0.6, 0)
	end
	local turn = if what == "paws" then 0 else (id * 2.4) % 0.9 - 0.45 + (if at.Z > 8 then pi else 0)
	return cf(at.X, if math.abs(at.X) < 3.5 then 0.115 else 0.03, at.Z) * ang(0, turn, 0)
end
function Mess.add(self: Mess, id: number, at: Vector3, what: string?, seat: number?)
	local kind = if what and MAKE[what] then what else "water"
	local old = self.pools[id]
	if old then
		-- a new run counts from 1 again
		old.part:Destroy()
		self.pools[id] = nil
	end
	self.want[id] = kind
	task.spawn(function()
		local t = piece(kind)
		if not t or self.pools[id] or self.want[id] ~= kind or not self.model.Parent then
			return
		end
		local part = t:Clone()
		part.CastShadow = false
		part.Parent = self.model
		local big = BIG[kind] or 1
		self.pools[id] = {
			part = part,
			size = t.Size * big,
			at = lies(id, at, kind, seat) * cf(t.CFrame.Position * big),
			k = 0.05,
			gone = false,
			clear = MAKE[kind][3] or 0,
		}
	end)
end
function Mess.wipe(self: Mess, id: number, shine: boolean?)
	self.want[id] = nil
	local p = self.pools[id]
	if not p or p.gone then
		return
	end
	p.gone = true
	if shine then
		task.spawn(function()
			local t = piece("gleam")
			if t and self.model.Parent then
				local part = t:Clone()
				part.CastShadow, part.Transparency = false, 1
				part.Parent = self.model
				table.insert(self.gleams, { part = part, size = t.Size, at = cf(p.at.Position) * t.CFrame, t = 0 })
			end
		end)
	end
end
function Mess.set(self: Mess, list: { any }?)
	local seen: { [number]: boolean } = {}
	for _, m in list or {} do
		seen[m.id] = true
		if self.want[m.id] ~= (m.what or "water") then
			self:add(m.id, m.at, m.what, m.seat)
		end
	end
	for id in table.clone(self.want) do
		if not seen[id] then
			self:wipe(id)
		end
	end
end
function Mess.step(self: Mess, dt: number)
	for id, p in self.pools do
		local want = if p.gone then 0 else 1
		if p.k ~= want then
			p.k = if p.gone then math.max(p.k - dt * 3, 0) else math.min(p.k + dt * 2.6, 1)
			if p.gone and p.k <= 0 then
				p.part:Destroy()
				self.pools[id] = nil
				continue
			end
			local k = 1 - (1 - p.k) ^ 3
			p.part.Size = p.size * v3(0.1 + 0.9 * k, 1, 0.1 + 0.9 * k)
			p.part.CFrame = p.at
			p.part.Transparency = 1 - (1 - p.clear) * (if p.gone then k else 1)
		end
	end
	for i = #self.gleams, 1, -1 do
		local g = self.gleams[i]
		g.t += dt / Mess.GLEAM
		if g.t >= 1 then
			g.part:Destroy()
			table.remove(self.gleams, i)
			continue
		end
		-- up quickly, then it rises a little and is gone
		local k = sin(math.min(g.t * 2.2, 1) * pi / 2)
		g.part.Size = g.size * v3(0.3 + 0.7 * k, 1, 0.3 + 0.7 * k)
		g.part.CFrame = cf(0, g.t * 0.25, 0) * g.at
		g.part.Transparency = 1 - 0.85 * k * (1 - g.t) ^ 0.8
	end
end
return Mess
