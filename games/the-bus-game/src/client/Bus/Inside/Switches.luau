--!strict
--!native
--[[ Switches: the control panel beside the wheel, the fuse box at the back, the letter of each row on the aisle side of its
benches, and the soft glow under a heated row. Painted metal; every kind of switch has its own shape. A switch that does not
work yet is there already, paler and without its light. What sits where: Sim/Dash.

  Switches.build(model) -> board       yields while the shapes are made
  Switches.set(board, panel, open)     panel = state.panel, open = benches that can be used
  Switches.lock(board, on)             the lamp of the wheel lock
  Switches.press(board, id)            a cap goes down and comes back
  Switches.step(board, dt, t) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Dash = require(ReplicatedStorage.Shared.Sim.Dash)
local Surface = require(script.Parent.Parent.Parent.Kit.Surface)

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
	lid: BasePart?, -- the same switch, paler, while it does not work yet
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
	needle: { part: BasePart, off: CFrame, k: number, want: number }?, -- how much power is in use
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
local GAUGE = cf(-0.72, Dash.LAMP_Y, 0.03) -- before the lamps: both say how much power is in use
local SMALL = 0.62 -- of the size it is drawn in
local SWING = 1.15 -- how far the needle goes to each side
local function board(model: Model)
	local b = Mesh.new()
	-- a slanted metal desk on a broad foot, so that it stands on the shelf and does not hover over it
	slab(b, P * cf(0, 0, -0.18), Dash.WIDE + 0.06, Dash.HIGH + 0.06, 0.2, 0.17, C.teal)
	b:box(v3(1.5, 0.5, 0.42), 0.12, cf(P.X, 3.27, P.Z - 0.02), C.navy)
	for s = -1, 1, 2 do
		b:tube({ P * v3(s * 0.62, 0.5, -0.14), v3(P.X + s * 0.62, 3.1, P.Z - 0.86) }, 0.075, 6, C.navy)
	end
	b:shade({ low = 0.86, high = 1.05, under = 0.2, grain = 0.03 })
	Art.set(b, model, "Panel", { smooth = 40 })
	local f = Mesh.new()
	slab(f, P * cf(0, 0, -0.02), Dash.WIDE - 0.1, Dash.HIGH - 0.1, 0.05, 0.11, C.cream)
	for i = 0, 3 do
		local x, y = if i % 2 == 0 then -1 else 1, if i < 2 then -1 else 1
		f:lathe(
			{ v2(0.026, 0), v2(0.022, 0.012), v2(0, 0.014) },
			8,
			P * cf(x * 0.815, y * 0.745, 0.028) * UP,
			C.cream:Lerp(C.navy, 0.45)
		)
	end
	-- a strip of its own for the lamps, with the gauge before it
	slab(f, P * cf(0.14, Dash.LAMP_Y, 0.02), 1.34, 0.24, 0.025, 0.11, C.navy)
	for i, x in Dash.LAMP_X do
		local r = if i == 4 then 0.075 else 0.1
		f:lathe(
			{ v2(r, 0), v2(r, 0.03), v2(r * 0.72, 0.04), v2(0, 0.03) },
			14,
			P * cf(x, Dash.LAMP_Y, 0.04) * UP,
			C.navy:Lerp(C.cream, 0.25)
		)
	end
	-- how much power is in use: green, yellow, red
	local g = P * GAUGE
	local small = SMALL
	f:lathe(
		{ v2(0.215 * small, 0), v2(0.22 * small, 0.045), v2(0.19 * small, 0.06), v2(0.185 * small, 0.03), v2(0, 0.03) },
		28,
		g * UP,
		{
			C.navy,
			C.navy,
			C.navy,
			C.cream:Lerp(Color3.new(1, 1, 1), 0.5),
			C.cream:Lerp(Color3.new(1, 1, 1), 0.5),
		}
	)
	for k, color in { C.moss, C.mustard, C.coral } do
		local path = {}
		for i = 0, 6 do
			local a = SWING * (1 - 2 * (k - 1 + 0.06 + i / 6 * 0.88) / 3)
			path[i + 1] = g * v3(-sin(a) * 0.14 * small, cos(a) * 0.14 * small, 0.036)
		end
		f:tube(path, 0.018 * small, 6, color)
	end
	for _, s in Dash.SWITCHES do
		local at = P * cf(s.x, s.y, 0.022)
		if s.id == "red" then
			-- yellow and dark stripes around it: think first
			for i = 0, 15 do
				local a0, a1 = i / 16 * 2 * pi, (i + 1) / 16 * 2 * pi
				local function q(a: number, r: number): Vector2
					return v2(cos(a) * r, sin(a) * r)
				end
				f:extrude(
					{ q(a0, 0.14), q(a0, 0.2), q(a1, 0.2), q(a1, 0.14) },
					0.03,
					0.002,
					at * cf(0, 0, 0.012),
					if i % 2 == 0 then C.mustard else C.navy
				)
			end
		elseif s.id == "lock" then
			f:lathe({ v2(0.2, 0), v2(0.195, 0.025), v2(0, 0.025) }, 24, at * UP, C.navy)
		elseif s.job then
			slab(f, at, if #s.id == 1 then 0.33 else 0.39, 0.4, 0.03, 0.07, C.navy)
		end
	end
	f:shade({ low = 0.95, high = 1.03, under = 0.08, grain = 0.04 })
	Art.set(f, model, "PanelFace", { smooth = 40 })
end

-- pale: how a switch looks that does not work yet
local function capShape(id: string, pale: boolean): Mesh.Builder
	local b = Mesh.new()
	local function ink(c: Color3): Color3
		return if pale then c:Lerp(Color3.fromRGB(168, 172, 164), 0.62) else c
	end
	if id == "red" then
		-- a fat round button. Nothing stands on it
		b:lathe(
			{ v2(0.135, 0), v2(0.14, 0.09), v2(0.128, 0.13), v2(0.09, 0.155), v2(0, 0.165) },
			24,
			UP,
			ink(Color3.fromRGB(222, 58, 48))
		)
		return b
	elseif id == "lock" then
		-- a small steering wheel that turns
		b:lathe({ v2(0.05, 0), v2(0.05, 0.1), v2(0.07, 0.11), v2(0.06, 0.145), v2(0, 0.155) }, 16, UP, ink(C.mustard))
		ring(b, cf(0, 0, 0.11), 0.148, 0.03, ink(C.mustard))
		for i = 0, 2 do
			local a = pi / 2 + i * 2 * pi / 3
			b:tube({ v3(0, 0, 0.11), v3(cos(a) * 0.14, sin(a) * 0.14, 0.11) }, 0.022, 6, ink(C.mustard))
		end
		return b
	end
	local face = cf(0, 0.045, DEEP)
	local cream, navy = ink(C.cream), ink(C.navy)
	slab(
		b,
		CFrame.identity,
		if #id == 1 then 0.27 else 0.33,
		0.35,
		DEEP,
		0.05,
		ink(if #id == 1 then C.coral else C.teal)
	)
	if #id == 1 then
		letter(b, face * cf(-0.05, 0.005, 0), id, 0.14, cream)
		-- warm air that rises: these are the heated rows
		for i = 0, 1 do
			local path = {}
			for k = 0, 8 do
				path[k + 1] = face * v3(0.055 + i * 0.042 + sin(k / 8 * 2 * pi) * 0.012, -0.065 + k / 8 * 0.14, 0)
			end
			b:tube(path, 0.009, 5, ink(C.mustard))
		end
	elseif id == "head" then
		-- a head lamp from the side, and its light
		local round = {}
		for i = 0, 10 do
			local a = pi / 2 + i / 10 * pi
			round[i + 1] = v2(cos(a) * 0.07 + 0.005, sin(a) * 0.08)
		end
		b:extrude(round, 0.02, 0.006, face * cf(-0.01, 0, 0.004), cream)
		for i = -1, 1 do
			b:tube({ face * v3(0.03, i * 0.05, 0), face * v3(0.115, i * 0.05 - 0.02, 0) }, 0.012, 5, ink(C.mustard))
		end
	elseif id == "wipers" then
		-- the glass, and what the blade has wiped
		local rim = {}
		for i = 0, 10 do
			local a = pi * (0.16 + i / 10 * 0.68)
			rim[i + 1] = face * v3(cos(a) * 0.135, sin(a) * 0.135 - 0.07, 0)
		end
		table.insert(rim, face * v3(-0.045, -0.022, 0))
		table.insert(rim, face * v3(0.045, -0.022, 0))
		table.insert(rim, rim[1])
		b:tube(rim, 0.012, 5, cream)
		b:tube({ face * v3(-0.005, -0.07, 0.008), face * v3(0.062, 0.045, 0.008) }, 0.014, 5, ink(C.mustard))
		b:lathe({ v2(0.022, 0), v2(0, 0.012) }, 10, face * cf(-0.005, -0.07, 0) * UP, ink(C.mustard))
	elseif id == "door" then
		-- a padlock
		b:tube({
			face * v3(-0.05, 0, 0),
			face * v3(-0.05, 0.05, 0),
			face * v3(-0.028, 0.085, 0),
			face * v3(0.028, 0.085, 0),
			face * v3(0.05, 0.05, 0),
			face * v3(0.05, 0, 0),
		}, 0.014, 6, cream)
		slab(b, face * cf(0, -0.04, -0.004), 0.16, 0.115, 0.02, 0.022, ink(C.mustard))
		b:lathe({ v2(0.018, 0), v2(0, 0.004) }, 10, face * cf(0, -0.03, 0.016) * UP, navy)
		b:tube({ face * v3(0, -0.035, 0.016), face * v3(0, -0.068, 0.016) }, 0.008, 5, navy)
	elseif id == "radio" then
		-- two notes that hold hands
		for x = -1, 1, 2 do
			b:lathe(
				{ v2(0.03, 0), v2(0.026, 0.012), v2(0, 0.016) },
				12,
				face * cf(x * 0.05 - 0.02, -0.07 + (x + 1) * 0.01, 0) * UP,
				cream
			)
			b:tube({
				face * v3(x * 0.05 + 0.006, -0.07 + (x + 1) * 0.01, 0.004),
				face * v3(x * 0.05 + 0.006, 0.065 + (x + 1) * 0.01, 0.004),
			}, 0.01, 5, cream)
		end
		b:tube({ face * v3(-0.044, 0.066, 0.004), face * v3(0.056, 0.086, 0.004) }, 0.017, 5, cream)
	else
		-- a window with its pane on the way up
		b:box(v3(0.18, 0.18, 0.012), 0.004, face * cf(0, 0, 0.002), navy)
		for s = -1, 1, 2 do
			b:tube({ face * v3(s * 0.09, -0.09, 0), face * v3(s * 0.09, 0.09, 0) }, 0.015, 5, cream)
			b:tube({ face * v3(-0.09, s * 0.09, 0), face * v3(0.09, s * 0.09, 0) }, 0.015, 5, cream)
		end
		b:tube({ face * v3(0, -0.045, 0.01), face * v3(0, 0.045, 0.01) }, 0.013, 5, ink(C.mustard))
		b:tube(
			{ face * v3(-0.04, 0.008, 0.01), face * v3(0, 0.05, 0.01), face * v3(0.04, 0.008, 0.01) },
			0.013,
			5,
			ink(C.mustard)
		)
	end
	return b
end

-- where a switch is: k = 0 off, 1 on; hit = the moment it is pressed
local function pose(id: string, home: CFrame, k: number, hit: number): CFrame
	local deep = sin(hit * pi) * 0.05
	if id == "red" then
		return home * cf(0, 0, -deep * 1.3)
	elseif id == "lock" then
		return home * cf(0, 0, -deep * 0.4) * ang(0, 0, -k * pi / 3)
	end
	return home * cf(0, 0, -deep) * ang(0.13 - 0.26 * k, 0, 0)
end

local function caps(model: Model): { [string]: Cap }
	local out: { [string]: Cap } = {}
	for _, s in Dash.SWITCHES do
		local home = P * cf(s.x, s.y, 0.036)
		if not s.job then
			continue
		end
		local early = capShape(s.id, true)
		early:shade({ low = 0.95, high = 1.03, under = 0.06, grain = 0.02 })
		local pale = Art.loose(early, model, "Later_" .. s.id, { smooth = 45 })
		local lid = pale and pale.part
		if pale and lid then
			lid.CastShadow = false
			lid.CFrame = pose(s.id, home, 0, 0) * pale.off
		end
		local b = capShape(s.id, false)
		b:shade({ low = 0.95, high = 1.04, under = 0.06, grain = 0.03 })
		local l = Art.loose(b, model, "Switch_" .. s.id, { smooth = 45 })
		if not l then
			continue
		end
		l.part.CastShadow = false
		local pilot: BasePart? = nil
		local pilotAt = cf(0, -0.115, DEEP + 0.002)
		if s.id ~= "red" and s.id ~= "lock" then
			pilot = Carve.part(model, v3(0.17, 0.045, 0.022), home * pilotAt, C.out)
			pilot.Name, pilot.CastShadow = "Pilot", false
		end
		l.part.CFrame = pose(s.id, home, 0, 0) * l.off
		if pilot then
			pilot.CFrame = pose(s.id, home, 0, 0) * pilotAt
		end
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
		needle = nil,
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
	local n = Mesh.new()
	n:tube({ v3(0, -0.03 * SMALL, 0), v3(0, 0.125 * SMALL, 0) }, 0.01, 6, C.navy)
	n:lathe({ v2(0.024, -0.01), v2(0.021, 0.016), v2(0, 0.02) }, 12, UP, C.navy)
	local needle = Art.loose(n, model, "PowerNeedle", { smooth = 45 })
	if needle then
		needle.part.CastShadow = false
		needle.part.CFrame = P * GAUGE * cf(0, -0.012, 0.05) * ang(0, 0, SWING) * needle.off
		out.needle = { part = needle.part, off = needle.off, k = 0, want = 0 }
	end
	local plug = Mesh.new()
	plug:lathe({ v2(0.085, 0), v2(0.08, 0.05), v2(0, 0.06) }, 14, UP, C.navy)
	out.plug = Carve.set(plug, model, P * cf(Dash.LAMP_X[4], Dash.LAMP_Y, 0.075), { smooth = 50, name = "LampPlug" })
	return out
end

local function lamp(p: BasePart, on: boolean, color: Color3)
	p.Color = if on then color else C.out
	Surface.put(p, if on then "glow" else "plain")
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
	local more = panel.more or { has = {} }
	local later: { [string]: boolean } = {
		windows = panel.windows,
		lock = panel.lock,
		red = panel.red,
		head = more.has.head == true,
		wipers = more.has.wipers == true,
		door = more.has.bolt == true,
		radio = more.has.radio == true,
	}
	for id, has in later do
		if b.caps[id] then
			there(b.caps[id], has)
		end
	end
	if b.caps.windows then
		light(b.caps.windows, panel.motor)
	end
	for id, on in { head = more.head, wipers = more.wipers, door = more.bolt, radio = more.radio } :: { [string]: any } do
		if b.caps[id] then
			light(b.caps[id], on == true)
		end
	end
	for i, p in b.lamps do
		lamp(p, not panel.out and i <= panel.used, ON)
		p.Transparency = if i > panel.power then 1 else 0
	end
	if b.needle then
		b.needle.want = if panel.out then 0 else math.clamp(panel.used / math.max(panel.power, 1), 0, 1)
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
			local at = pose(id, c.home, c.k, c.hit)
			c.part.CFrame = at * c.off
			if c.pilot then
				c.pilot.CFrame = at * c.pilotAt
			end
		end
	end
	local n = b.needle
	if n and n.k ~= n.want then
		n.k += (n.want - n.k) * (1 - math.exp(-dt * 6))
		if math.abs(n.want - n.k) < 0.004 then
			n.k = n.want
		end
		n.part.CFrame = P * GAUGE * cf(0, -0.012, 0.05) * ang(0, 0, SWING * (1 - 2 * n.k)) * n.off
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
