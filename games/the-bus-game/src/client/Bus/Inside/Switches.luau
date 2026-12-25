--!strict
--!native
--[[ Switches: the control panel beside the wheel, the fuse box at the back, the letter of each row on the aisle side of its
benches, and the soft glow under a heated row. Painted wood, big round shapes, no brass. What sits where: Sim/Dash.

  Switches.build(model) -> board       yields while the shapes are made
  Switches.set(board, panel, open)     panel = state.panel, open = benches that can be used
  Switches.lock(board, on)             the lamp of the wheel lock
  Switches.press(board, id)            a cap goes down and comes back
  Switches.step(board, dt, t) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Dash = require(ReplicatedStorage.Shared.Sim.Dash)

local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Parent.Art)

local Switches = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local C = Art.colour
local UP = ang(pi / 2, 0, 0) -- a lathe that stands on the board and looks at whoever uses it
local P: CFrame = BusPlan.PANEL
local DEEP = 0.15 -- how far a cap stands out
local ON, WARM = Color3.fromRGB(255, 186, 74), Color3.fromRGB(255, 132, 48)

type Cap = {
	part: BasePart,
	off: CFrame,
	home: CFrame,
	pilot: BasePart?,
	pilotAt: CFrame,
	lid: BasePart?, -- a wooden cover while the switch does not exist yet
	k: number, -- 0 up, 1 down
	want: number,
	hit: number,
	lit: boolean?,
}
type Glow = { strip: BasePart, pill: BasePart, light: PointLight, bench: number, row: number, k: number, want: number }
export type Board = {
	caps: { [string]: Cap },
	lamps: { BasePart },
	plug: BasePart?, -- over the place of the fourth lamp
	glows: { Glow },
	lever: { part: BasePart, off: CFrame, home: CFrame }?,
	alarm: BasePart?,
	alarmLight: PointLight?,
	out: boolean,
	leverK: number,
	rest: boolean,
}

-- ---------------------------------------------------------------- letters, drawn with a thick brush
local STROKES: { [string]: { { Vector2 } } } = {
	A = { { v2(-0.42, -0.5), v2(0, 0.5), v2(0.42, -0.5) }, { v2(-0.26, -0.16), v2(0.26, -0.16) } },
	B = {
		{
			v2(-0.34, 0.03),
			v2(0.12, 0.03),
			v2(0.32, 0.14),
			v2(0.32, 0.38),
			v2(0.12, 0.5),
			v2(-0.34, 0.5),
			v2(-0.34, -0.5),
			v2(0.14, -0.5),
			v2(0.38, -0.36),
			v2(0.38, -0.1),
			v2(0.14, 0.03),
		},
	},
	C = {},
	D = {
		{
			v2(-0.34, 0.5),
			v2(-0.34, -0.5),
			v2(0.04, -0.5),
			v2(0.32, -0.32),
			v2(0.42, 0),
			v2(0.32, 0.32),
			v2(0.04, 0.5),
			v2(-0.34, 0.5),
		},
	},
	E = { { v2(0.34, 0.5), v2(-0.32, 0.5), v2(-0.32, -0.5), v2(0.34, -0.5) }, { v2(-0.32, 0), v2(0.22, 0) } },
}
do
	local round = {}
	for i = 0, 10 do
		local a = 0.75 + i / 10 * (2 * pi - 1.5)
		round[i + 1] = v2(cos(a) * 0.44 + 0.04, sin(a) * 0.5)
	end
	STROKES.C = { round }
end
-- at = the middle of the letter, +Z looks at the reader
local function letter(b: Mesh.Builder, at: CFrame, what: string, size: number, color: Color3)
	for _, line in STROKES[what] or {} do
		local path = {}
		for i, q in line do
			path[i] = at * v3(q.X * size, q.Y * size, 0)
		end
		b:tube(path, size * 0.085, 6, color)
	end
end
local function ring(b: Mesh.Builder, at: CFrame, r: number, thick: number, color: Color3)
	local path = {}
	for i = 0, 20 do
		path[i + 1] = at * v3(cos(i / 10 * pi) * r, sin(i / 10 * pi) * r, 0)
	end
	b:tube(path, thick, 6, color)
end

-- a slab with round corners. at = the middle of its back, it grows towards +Z
local function slab(b: Mesh.Builder, at: CFrame, wide: number, high: number, deep: number, round: number, color: Color3)
	b:extrude(
		Carve.rounded(-wide / 2, wide / 2, -high / 2, high / 2, round, 5),
		deep,
		math.min(0.03, deep * 0.4),
		at * cf(0, 0, deep / 2),
		color
	)
end

-- ---------------------------------------------------------------- the panel
local function board(model: Model)
	local b = Mesh.new()
	-- a slanted desk of painted wood on a broad foot, so that it stands on the shelf and does not hover over it
	slab(b, P * cf(0, 0, -0.16), Dash.WIDE, Dash.HIGH, 0.16, 0.14, C.honey)
	b:box(v3(1.56, 0.5, 0.42), 0.08, cf(P.X, 3.27, P.Z - 0.02), C.oak)
	for s = -1, 1, 2 do
		b:tube({ P * v3(s * 0.62, 0.5, -0.14), v3(P.X + s * 0.62, 3.1, P.Z - 0.86) }, 0.075, 6, C.oak)
	end
	b:shade({ low = 0.86, high = 1.05, under = 0.2, grain = 0.1 })
	Art.set(b, model, "Panel", { smooth = 40, material = Enum.Material.Wood })
	local f = Mesh.new()
	slab(f, P * cf(0, 0, -0.02), Dash.WIDE - 0.09, Dash.HIGH - 0.09, 0.05, 0.11, C.cream)
	-- a strip of its own for the lamps
	slab(f, P * cf(0.11, Dash.LAMP_Y, 0.02), 1.4, 0.24, 0.025, 0.11, C.petrol)
	for i, x in Dash.LAMP_X do
		local r = if i == 4 then 0.075 else 0.1
		f:lathe(
			{ v2(r, 0), v2(r, 0.03), v2(r * 0.72, 0.04), v2(0, 0.03) },
			14,
			P * cf(x, Dash.LAMP_Y, 0.04) * UP,
			C.navy
		)
	end
	Art.star(f, P * cf(-0.73, Dash.LAMP_Y, 0.045) * ang(0, pi, 0.3), 0.08, 5, C.mustard, 0.03)
	for _, s in Dash.SWITCHES do
		-- the hollow a cap sits in
		slab(f, P * cf(s.x, s.y, 0.022), 0.412, 0.412, 0.014, 0.1, C.cream:Lerp(C.oak, 0.35))
	end
	f:shade({ low = 0.95, high = 1.03, under = 0.08, grain = 0.04 })
	Art.set(f, model, "PanelFace", { smooth = 40 })
end

local function capShape(id: string): Mesh.Builder
	local b = Mesh.new()
	local size = Dash.CAP
	local face = cf(0, 0.028, DEEP)
	if id == "red" then
		-- a fat round button. Nothing stands on it
		b:lathe({ v2(0.18, 0), v2(0.185, 0.04), v2(0.155, 0.06), v2(0.15, 0.05) }, 22, UP, C.cream)
		b:lathe(
			{ v2(0.15, 0.02), v2(0.152, 0.09), v2(0.135, 0.125), v2(0.09, 0.145), v2(0, 0.15) },
			22,
			UP,
			Color3.fromRGB(222, 58, 48)
		)
		return b
	end
	local color = if #id == 1
		then C.coral
		elseif id == "windows" then C.teal
		elseif id == "lock" then C.mustard
		else C.honey
	slab(b, CFrame.identity, size, size, DEEP, 0.09, color)
	if #id == 1 then
		letter(b, face, id, 0.2, C.cream)
	elseif id == "windows" then
		-- a window with its pane on the way up
		b:box(v3(0.2, 0.2, 0.012), 0.004, face * cf(0, 0, 0.002), C.navy)
		for s = -1, 1, 2 do
			b:tube({ face * v3(s * 0.1, -0.1, 0), face * v3(s * 0.1, 0.1, 0) }, 0.016, 5, C.cream)
			b:tube({ face * v3(-0.1, s * 0.1, 0), face * v3(0.1, s * 0.1, 0) }, 0.016, 5, C.cream)
		end
		b:tube({ face * v3(-0.1, 0.02, 0.004), face * v3(0.1, 0.02, 0.004) }, 0.016, 5, C.cream)
		b:tube(
			{ face * v3(-0.045, -0.055, 0.008), face * v3(0, -0.02, 0.008), face * v3(0.045, -0.055, 0.008) },
			0.012,
			5,
			C.mustard
		)
	elseif id == "lock" then
		-- a wheel between two blocks
		ring(b, face, 0.085, 0.017, C.navy)
		for i = 0, 2 do
			local a = pi / 2 + i * 2 * pi / 3
			b:tube({ face * v3(0, 0, 0), face * v3(cos(a) * 0.085, sin(a) * 0.085, 0) }, 0.014, 5, C.navy)
		end
		for s = -1, 1, 2 do
			b:box(v3(0.03, 0.12, 0.03), 0.01, face * cf(s * 0.13, 0, 0), C.navy)
		end
	end
	return b
end

local function caps(model: Model): { [string]: Cap }
	local out: { [string]: Cap } = {}
	-- one plain cover for everything that is not there yet, now or later
	local plain = Mesh.new()
	slab(plain, CFrame.identity, Dash.CAP, Dash.CAP, 0.06, 0.09, C.honey)
	plain:shade({ low = 0.92, high = 1.04, under = 0.05, grain = 0.1 })
	local cover = plain:build({ smooth = 40, material = Enum.Material.Wood, name = "Cover" })
	for _, s in Dash.SWITCHES do
		local home = P * cf(s.x, s.y, 0.036)
		local lid: BasePart? = nil
		if cover then
			lid = Mesh.place(cover, home, model)
			lid.CastShadow = false
		end
		if not s.job then
			continue
		end
		local b = capShape(s.id)
		b:shade({ low = 0.95, high = 1.04, under = 0.06, grain = 0.03 })
		local l = Art.loose(b, model, "Switch_" .. s.id, { smooth = 45 })
		if not l then
			continue
		end
		l.part.CastShadow = false
		local pilot: BasePart? = nil
		local pilotAt = cf(0, -0.125, DEEP + 0.002)
		if s.id ~= "red" then
			pilot = Carve.part(model, v3(0.17, 0.045, 0.022), home * pilotAt, C.out)
			pilot.Name, pilot.CastShadow = "Pilot", false
		end
		l.part.CFrame = home * l.off
		out[s.id] = {
			part = l.part,
			off = l.off,
			home = home,
			pilot = pilot,
			pilotAt = pilotAt,
			lid = lid,
			k = 0,
			want = 0,
			hit = 0,
			lit = nil,
		}
	end
	return out
end

-- ---------------------------------------------------------------- the fuse box
local F: CFrame = BusPlan.FUSE * ang(0, pi, 0) -- +Z into the bus
local function fuseBox(model: Model): (any, BasePart, PointLight)
	local b = Mesh.new()
	slab(b, F * cf(0, 0, -0.45), 1.3, 1.6, 0.5, 0.2, C.mustard)
	slab(b, F * cf(0, 0, 0.03), 1.08, 1.38, 0.05, 0.15, C.cream)
	-- a big flash in the middle, the way of the lever beside it
	b:extrude({
		v2(0.1, 0.42),
		v2(-0.26, -0.05),
		v2(-0.04, -0.05),
		v2(-0.13, -0.46),
		v2(0.26, 0.09),
		v2(0.04, 0.09),
	}, 0.05, 0.012, F * cf(-0.2, -0.12, 0.1), C.coral)
	slab(b, F * cf(0.32, -0.04, 0.07), 0.2, 0.98, 0.03, 0.1, C.petrol)
	-- it hangs on two boards that run across the wall, and two fat wires go down into the floor
	for _, y in { -0.45, 0.45 } do
		b:box(v3(1.7, 0.2, 0.36), 0.04, F * cf(0, y, -0.58), C.oak)
	end
	for i = -1, 1, 2 do
		local x = i * 0.2
		b:tube(
			Mesh.curve({
				F * v3(x, -0.7, -0.24),
				F * v3(x, -1.3, -0.3),
				F * v3(x * 1.6, -2.4, -0.36),
				F * v3(x * 1.6, -4.5, -0.36),
			}, 4),
			0.07,
			6,
			if i < 0 then C.navy else C.petrol
		)
	end
	b:shade({ low = 0.88, high = 1.05, under = 0.15, grain = 0.06 })
	Art.set(b, model, "FuseBox", { smooth = 42 })
	local l = Mesh.new()
	l:tube({ v3(0, 0, 0), v3(0, 0, 0.26) }, 0.06, 7, C.oak)
	slab(l, cf(0, 0, 0.22), 0.44, 0.2, 0.18, 0.09, C.teal)
	l:shade({ low = 0.92, high = 1.05 })
	local loose: any = Art.loose(l, model, "FuseLever", { smooth = 50 })
	if loose then
		loose.home = F * cf(0.32, -0.04, 0.08)
		loose.part.CFrame = loose.home * cf(0, 0.28, 0) * loose.off
	end
	local lamp = Carve.part(model, Vector3.one * 0.26, F * cf(-0.26, 0.48, 0.1), C.out)
	lamp.Shape, lamp.Name, lamp.CastShadow = Enum.PartType.Ball, "FuseLamp", false
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Enabled = Color3.fromRGB(255, 92, 62), 9, 1.2, false
	light.Parent = lamp
	return loose, lamp, light
end

-- ---------------------------------------------------------------- the rows
local function signs(model: Model)
	local b = Mesh.new()
	for n = 1, 9 do
		local s = BusPlan.SEATS[n * 2]
		local side = if s.side == "L" then -1 else 1
		-- on the end of the bench beside the aisle, turned a little to the front, where the switches are
		local at = cf(side * (BusPlan.BENCH.X - BusPlan.BENCH.WIDE / 2 - 0.1), 1.9, BusPlan.ROW_Z[s.row] + 1.02)
			* ang(0, side * -(pi / 2 + 0.3), 0)
		b:box(v3(0.26, 0.3, 0.2), 0.05, at * cf(0, 0, -0.1), C.oak)
		b:lathe({ v2(0.33, -0.03), v2(0.34, 0.02), v2(0.28, 0.05), v2(0.27, 0.035), v2(0, 0.035) }, 22, at * UP, {
			C.coral,
			C.coral,
			C.coral,
			C.cream,
			C.cream,
		})
		letter(b, at * cf(0, 0, 0.045), BusPlan.ROW_NAME[s.row], 0.34, C.navy)
	end
	b:shade({ low = 0.95, high = 1.03, under = 0.06, grain = 0.03 })
	Art.set(b, model, "RowSigns", { smooth = 45 })
end
local function glows(model: Model): { Glow }
	local list: { Glow } = {}
	for n = 1, 9 do
		local s = BusPlan.SEATS[n * 2]
		local x = (if s.side == "L" then -1 else 1) * BusPlan.BENCH.X
		-- in the shadow under the front edge of the cushion
		local at = cf(x, 0.92, BusPlan.ROW_Z[s.row] - 1.08)
		local strip = Carve.part(model, v3(BusPlan.BENCH.WIDE - 0.9, 0.07, 0.07), at, WARM, Enum.Material.Neon)
		strip.Name, strip.CastShadow, strip.Transparency = "RowGlow", false, 1
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Enabled = WARM, 6, 0, false
		light.Parent = strip
		-- a small light in the arm between the two places: this seat is warm
		local arm = cf(x, BusPlan.SEAT_Y + 0.03, BusPlan.ROW_Z[s.row] - 0.66)
		local pill = Carve.part(model, v3(0.16, 0.09, 0.05), arm, WARM, Enum.Material.Neon)
		pill.Name, pill.CastShadow, pill.Transparency = "SeatWarm", false, 1
		list[n] = { strip = strip, pill = pill, light = light, bench = n, row = s.row, k = 0, want = 0 }
	end
	return list
end

function Switches.build(model: Model): Board
	local out: Board = {
		caps = {},
		lamps = {},
		plug = nil,
		glows = glows(model),
		lever = nil,
		alarm = nil,
		alarmLight = nil,
		out = false,
		leverK = 0,
		rest = false,
	}
	board(model)
	signs(model)
	out.caps = caps(model)
	out.lever, out.alarm, out.alarmLight = fuseBox(model)
	for i, x in Dash.LAMP_X do
		local l = Carve.part(model, Vector3.one * (if i == 4 then 0.12 else 0.16), P * cf(x, Dash.LAMP_Y, 0.08), C.out)
		l.Shape, l.Name, l.CastShadow = Enum.PartType.Ball, "PowerLamp" .. i, false
		out.lamps[i] = l
	end
	local plug = Mesh.new()
	plug:lathe({ v2(0.085, 0), v2(0.08, 0.05), v2(0, 0.06) }, 14, UP, C.petrol)
	out.plug = Carve.set(plug, model, P * cf(Dash.LAMP_X[4], Dash.LAMP_Y, 0.075), { smooth = 50, name = "LampPlug" })
	return out
end

local function lamp(p: BasePart, on: boolean, color: Color3)
	p.Color = if on then color else C.out
	p.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
end
local function light(c: Cap, on: boolean)
	if c.lit ~= on and c.pilot then
		lamp(c.pilot, on, ON)
	end
	c.lit = on
	c.want = if on then 1 else 0
end
local function there(c: Cap, on: boolean)
	c.part.Transparency = if on then 0 else 1
	if c.pilot then
		c.pilot.Transparency = if on then 0 else 1
	end
	if c.lid then
		c.lid.Transparency = if on then 1 else 0
	end
end
function Switches.set(b: Board, panel: any, open: { [number]: boolean })
	for row, name in BusPlan.ROW_NAME do
		local c = b.caps[name]
		if c then
			there(c, panel.heat)
			light(c, panel.rows[row] == true)
		end
	end
	local later: { [string]: boolean } = { windows = panel.windows, lock = panel.lock, red = panel.red }
	for id, has in later do
		if b.caps[id] then
			there(b.caps[id], has)
		end
	end
	if b.caps.windows then
		light(b.caps.windows, panel.motor)
	end
	for i, p in b.lamps do
		lamp(p, not panel.out and i <= panel.used, ON)
		p.Transparency = if i > panel.power then 1 else 0
	end
	if b.plug then
		b.plug.Transparency = if panel.power >= 4 then 1 else 0
	end
	for _, g in b.glows do
		g.want = if panel.rows[g.row] and open[g.bench] then 1 else 0
	end
	b.out, b.rest = panel.out, panel.rest
	if b.alarm and b.alarmLight then
		lamp(b.alarm, panel.out, Color3.fromRGB(255, 92, 62))
		b.alarmLight.Enabled = panel.out
	end
end
function Switches.lock(b: Board, on: boolean)
	if b.caps.lock then
		light(b.caps.lock, on)
	end
end
function Switches.press(b: Board, id: string)
	local c = b.caps[id]
	if c then
		c.hit = 1
	end
end

function Switches.step(b: Board, dt: number, t: number)
	for id, c in b.caps do
		local before = c.k + c.hit
		c.k += (c.want - c.k) * (1 - math.exp(-dt * 16))
		if math.abs(c.want - c.k) < 0.01 then
			c.k = c.want
		end
		c.hit = math.max(0, c.hit - dt * 5)
		if c.k + c.hit ~= before then
			-- the red one goes in, the others tip like a light switch
			local deep = sin(c.hit * pi) * 0.05
			local at = if id == "red"
				then c.home * cf(0, 0, -deep * 1.3)
				else c.home * cf(0, 0, -deep) * ang(-0.16 * c.k, 0, 0)
			c.part.CFrame = at * c.off
			if c.pilot then
				c.pilot.CFrame = at * c.pilotAt
			end
		end
	end
	for _, g in b.glows do
		if g.k ~= g.want then
			g.k += math.clamp(g.want - g.k, -dt * 0.4, dt * 0.6)
			g.strip.Transparency = 1 - 0.75 * g.k
			g.pill.Transparency = 1 - g.k
			g.light.Brightness, g.light.Enabled = 0.8 * g.k, g.k > 0.02
		end
	end
	local want = if b.out then 1 else 0
	if b.leverK ~= want and b.lever then
		b.leverK += math.clamp(want - b.leverK, -dt * 5, dt * 9)
		b.lever.part.CFrame = b.lever.home * cf(0, 0.28 - 0.56 * b.leverK, 0) * b.lever.off
	end
	if b.out and b.alarmLight then
		b.alarmLight.Brightness = 0.7 + 0.6 * sin(t * 6)
	end
end

return Switches
