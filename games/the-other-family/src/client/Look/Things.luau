--!strict
--[[ What every thing of the house looks like and how it moves. Plain shapes; replace a builder and nothing else changes.

  local prop = Things.build(def, parent, CFrame, season)     CFrame = foot of the thing, front looks to -z
  prop.set(on, instant?)   prop.pulse()   prop.place(CFrame)   prop.step(dt) -> still moving?   prop.shed(family)
]]
local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Make = require(script.Parent.Make)
local Paint = require(script.Parent.Paint)

local Things = {}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local BALL, ROD = Enum.PartType.Ball, Enum.PartType.Cylinder

export type Prop = {
	id: string,
	kind: string,
	model: Model,
	rig: Make.Rig,
	on: boolean,
	light: PointLight?,
	flame: { BasePart },
	set: (boolean, boolean?) -> (),
	pulse: () -> (),
	place: (CFrame) -> (),
	step: (number) -> boolean,
	shed: (number) -> (),
	season: (number) -> (),
	middle: () -> Vector3,
}
type Pose = (rig: Make.Rig, v: number, t: number) -> () -- v 0 to 1 = off to on (may overshoot), t = seconds since a pulse
type Builder = (rig: Make.Rig) -> Pose?

local function legs(rig: Make.Rig, w: number, d: number, h: number, color: Color3, thick: number?)
	local t = thick or 0.3
	for _, x in { -w / 2 + t / 2, w / 2 - t / 2 } do
		for _, z in { -d / 2 + t / 2, d / 2 - t / 2 } do
			rig.add(nil, V(t, h, t), C(x, h / 2, z), color, M.Wood)
		end
	end
end

local flames: { [Make.Rig]: { BasePart } } = {}
local lights: { [Make.Rig]: PointLight } = {}
local function flame(rig: Make.Rig, at: CFrame, size: number, range: number, bright: number)
	local f = rig.add(nil, V(size * 0.6, size, size * 0.6), at, Paint.Flame[1], M.Neon, BALL)
	flames[rig] = flames[rig] or {}
	table.insert(flames[rig], f)
	if not lights[rig] then
		local l = Instance.new("PointLight")
		l.Range = range
		l.Brightness = bright
		l.Color = Paint.Glow[1]
		l.Parent = f
		lights[rig] = l
	end
end

local BUILD: { [string]: Builder } = {
	door = function(rig)
		rig.joint("leaf", C(0, 0, 2.5))
		rig.add("leaf", V(0.35, 8.8, 4.9), C(0, 4.4, 0), Paint.WoodLight, M.WoodPlanks)
		for _, y in { 2.2, 6.4 } do
			rig.add("leaf", V(0.5, 2.8, 3.4), C(0, y, 0), Paint.Wood, M.Wood)
		end
		rig.add("leaf", V(1, 0.4, 0.4), C(0, 4.3, -1.9), Paint.Brass, M.Metal, BALL)
		return function(r: Make.Rig, v: number)
			r.turn("leaf", A(0, -1.62 * v, 0))
		end
	end,
	stand = function(rig)
		rig.add(nil, V(0.3, 1.5, 1.5), C(0, 0.15, 0) * A(0, 0, math.pi / 2), Paint.Iron, M.Metal, ROD)
		rig.add(nil, V(4.4, 0.25, 0.25), C(0, 2.3, 0) * A(0, 0, math.pi / 2), Paint.Iron, M.Metal, ROD)
		rig.add(nil, V(0.2, 1, 1), C(0, 4.4, 0) * A(0, 0, math.pi / 2), Paint.Brass, M.Metal, ROD)
		rig.add(nil, V(1.1, 0.5, 0.5), C(0, 5, 0) * A(0, 0, math.pi / 2), Paint.Cream, nil, ROD)
		flame(rig, C(0, 5.95, 0), 0.75, 22, 1.15)
		return nil
	end,
	candle = function(rig)
		rig.add(nil, V(0.2, 1.1, 1.1), C(0, 0.1, 0) * A(0, 0, math.pi / 2), Paint.Brass, M.Metal, ROD)
		rig.add(nil, V(1, 0.5, 0.5), C(0, 0.6, 0) * A(0, 0, math.pi / 2), Paint.Cream, nil, ROD)
		flame(rig, C(0, 1.5, 0), 0.7, 22, 1.15)
		return nil
	end,
	stove = function(rig)
		rig.add(nil, V(5, 4, 3), C(0, 2, 0), Paint.Iron, M.Metal)
		rig.add(nil, V(5.4, 0.3, 3.3), C(0, 4.1, 0), Paint.WoodDark, M.Metal)
		rig.add(nil, V(8, 0.9, 0.9), C(1.3, 8, 0.6) * A(0, 0, math.pi / 2), Paint.Iron, M.Metal, ROD)
		rig.add(nil, V(1.2, 1.3, 1.3), C(-1.2, 4.9, 0) * A(0, 0, math.pi / 2), Paint.Red, nil, ROD)
		rig.add(nil, V(2.2, 1.6, 0.2), C(0, 1.9, -1.5), Paint.Ink)
		flame(rig, C(0, 1.9, -1.55), 1.1, 24, 1.4)
		return nil
	end,
	hearth = function(rig)
		local brick = Make.hex("8C5A4A")
		rig.add(nil, V(1.6, 5, 2.4), C(-2.8, 2.5, 0), brick, M.Brick)
		rig.add(nil, V(1.6, 5, 2.4), C(2.8, 2.5, 0), brick, M.Brick)
		rig.add(nil, V(7.4, 1.3, 2.6), C(0, 5.6, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(4, 5, 0.3), C(0, 2.5, 1), Paint.Ink, M.Slate)
		rig.add(nil, V(3, 0.6, 0.6), C(0, 0.4, 0) * A(0, 0.3, 0), Paint.WoodDark, M.Wood, ROD)
		rig.add(nil, V(3, 0.6, 0.6), C(0, 0.6, 0.2) * A(0, -0.3, 0), Paint.WoodDark, M.Wood, ROD)
		flame(rig, C(0, 1.6, 0), 1.9, 30, 1.8)
		flame(rig, C(-0.7, 1.2, 0), 1.2, 30, 0)
		flame(rig, C(0.75, 1.2, 0), 1.1, 30, 0)
		return nil
	end,
	dresser = function(rig)
		rig.add(nil, V(7, 3.6, 2.4), C(0, 1.8, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(7, 5.2, 0.3), C(0, 6.2, 1), Paint.WoodDark, M.Wood)
		rig.add(nil, V(0.3, 5.2, 1.8), C(-3.35, 6.2, 0.2), Paint.Wood, M.Wood)
		rig.add(nil, V(0.3, 5.2, 1.8), C(3.35, 6.2, 0.2), Paint.Wood, M.Wood)
		rig.add(nil, V(7.4, 0.3, 2.2), C(0, 8.9, 0.1), Paint.Wood, M.Wood)
		for i = -2, 2 do
			rig.add(nil, V(0.15, 1.1, 1.1), C(i * 1.2, 6.8, 0.7) * A(0, math.pi / 2, 0), Paint.White, nil, ROD)
			rig.add(nil, V(0.7, 0.7, 0.7), C(i * 1.2, 4.3, 0.5), Paint.Blue, nil, ROD)
		end
		rig.add(nil, V(6.6, 0.2, 1.6), C(0, 6, 0.2), Paint.Wood, M.Wood)
		rig.joint("l", C(-3.2, 0, -0.75))
		rig.joint("r", C(3.2, 0, -0.75))
		rig.add("l", V(3.15, 4.7, 0.25), C(-1.62, 6.3, -0.75), Paint.Green, M.Wood)
		rig.add("r", V(3.15, 4.7, 0.25), C(1.62, 6.3, -0.75), Paint.Green, M.Wood)
		rig.add("l", V(0.3, 0.3, 0.3), C(-0.4, 6.1, -1), Paint.Brass, M.Metal, BALL)
		rig.add("r", V(0.3, 0.3, 0.3), C(0.4, 6.1, -1), Paint.Brass, M.Metal, BALL)
		return function(r: Make.Rig, v: number)
			r.turn("l", A(0, 1.9 * v, 0))
			r.turn("r", A(0, -1.9 * v, 0))
		end
	end,
	wardrobe = function(rig)
		rig.add(nil, V(6, 9, 0.3), C(0, 4.5, 1.1), Paint.WoodDark, M.Wood)
		rig.add(nil, V(0.35, 9, 2.4), C(-2.85, 4.5, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(0.35, 9, 2.4), C(2.85, 4.5, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(6.5, 0.6, 2.8), C(0, 9.2, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(6, 0.4, 2.4), C(0, 0.2, 0), Paint.Wood, M.Wood)
		for i, col in { Paint.Red, Paint.Blue, Paint.Cream, Paint.Green } do
			rig.add(nil, V(0.9, 5.4, 1.6), C(-1.9 + (i - 1) * 1.25, 4.6, 0.2), col, M.Fabric)
		end
		rig.joint("l", C(-2.7, 0, -1.1))
		rig.joint("r", C(2.7, 0, -1.1))
		rig.add("l", V(2.7, 8.3, 0.25), C(-1.36, 4.6, -1.1), Paint.WoodLight, M.Wood)
		rig.add("r", V(2.7, 8.3, 0.25), C(1.36, 4.6, -1.1), Paint.WoodLight, M.Wood)
		rig.add("l", V(0.3, 0.3, 0.3), C(-0.35, 4.6, -1.35), Paint.Brass, M.Metal, BALL)
		rig.add("r", V(0.3, 0.3, 0.3), C(0.35, 4.6, -1.35), Paint.Brass, M.Metal, BALL)
		return function(r: Make.Rig, v: number)
			r.turn("l", A(0, 1.8 * v, 0))
			r.turn("r", A(0, -1.8 * v, 0))
		end
	end,
	flour = function(rig)
		rig.joint("sack", C(0, 0, 0.9))
		rig.add("sack", V(2, 2.6, 1.8), C(0, 1.3, 0), Paint.Cream, M.Fabric)
		rig.add("sack", V(1.2, 0.8, 1), C(0, 2.8, 0), Paint.Cream, M.Fabric)
		rig.add("sack", V(1.3, 0.2, 1.1), C(0, 2.5, 0), Paint.Red, M.Fabric)
		rig.joint("spill", CFrame.identity)
		local heap =
			rig.add("spill", V(0.24, 5, 5), C(-1.6, 0.05, 2.6) * A(0, 0, math.pi / 2), Paint.White, M.Sand, ROD)
		return function(r: Make.Rig, v: number)
			r.turn("sack", A(1.45 * v, 0, 0))
			heap.Transparency = 1 - math.clamp(v, 0, 1)
		end
	end,
	chair = function(rig)
		legs(rig, 2, 2, 1.9, Paint.Wood)
		rig.add(nil, V(2.2, 0.3, 2.2), C(0, 2, 0), Paint.WoodLight, M.Wood)
		rig.add(nil, V(0.3, 2.8, 0.3), C(-0.9, 3.4, 0.95), Paint.Wood, M.Wood)
		rig.add(nil, V(0.3, 2.8, 0.3), C(0.9, 3.4, 0.95), Paint.Wood, M.Wood)
		rig.add(nil, V(1.8, 0.5, 0.2), C(0, 4.4, 0.95), Paint.WoodLight, M.Wood)
		rig.add(nil, V(1.8, 0.4, 0.2), C(0, 3.5, 0.95), Paint.WoodLight, M.Wood)
		return nil
	end,
	rocking = function(rig)
		rig.joint("all", CFrame.identity)
		for _, x in { -1, 1 } do
			rig.add("all", V(0.25, 0.3, 4.2), C(x, 0.25, 0.2), Paint.WoodDark, M.Wood)
			rig.add("all", V(0.25, 1.8, 0.25), C(x, 1.2, -0.9), Paint.Wood, M.Wood)
			rig.add("all", V(0.25, 1.8, 0.25), C(x, 1.2, 0.9), Paint.Wood, M.Wood)
			rig.add("all", V(0.25, 3.4, 0.25), C(x, 3.7, 1.2) * A(0.16, 0, 0), Paint.Wood, M.Wood)
			rig.add("all", V(0.3, 0.2, 2), C(x, 3.2, 0), Paint.WoodLight, M.Wood)
		end
		rig.add("all", V(2.3, 0.4, 2.3), C(0, 2.1, 0), Paint.Red, M.Fabric)
		for i = -1, 1 do
			rig.add("all", V(0.3, 3, 0.15), C(i * 0.6, 3.8, 1.2) * A(0.16, 0, 0), Paint.WoodLight, M.Wood)
		end
		rig.add("all", V(2.4, 0.5, 0.3), C(0, 5.3, 1.45), Paint.Wood, M.Wood)
		return function(r: Make.Rig, _: number, t: number)
			r.turn("all", A(math.sin(t * 5.2) * 0.34 * math.exp(-t * 0.55), 0, 0))
		end
	end,
	horse = function(rig)
		rig.joint("all", CFrame.identity)
		for _, x in { -0.8, 0.8 } do
			rig.add("all", V(0.25, 0.3, 5), C(x, 0.2, 0), Paint.Red, M.Wood)
			rig.add("all", V(0.3, 1.9, 0.3), C(x * 0.8, 1.2, -1.1), Paint.White, M.Wood)
			rig.add("all", V(0.3, 1.9, 0.3), C(x * 0.8, 1.2, 1.1), Paint.White, M.Wood)
		end
		rig.add("all", V(1.2, 1.3, 3), C(0, 2.7, 0), Paint.White, M.Wood)
		rig.add("all", V(1.3, 0.3, 1.2), C(0, 3.4, 0.1), Paint.Blue, M.Fabric)
		rig.add("all", V(0.8, 2, 0.9), C(0, 3.9, -1.5) * A(0.4, 0, 0), Paint.White, M.Wood)
		rig.add("all", V(0.75, 0.8, 1.5), C(0, 4.8, -2.1) * A(-0.2, 0, 0), Paint.White, M.Wood)
		rig.add("all", V(0.3, 1.9, 0.4), C(0, 4.3, -0.95) * A(0.4, 0, 0), Paint.WoodDark, M.Fabric)
		rig.add("all", V(0.3, 1.5, 0.3), C(0, 2.6, 1.8) * A(-0.4, 0, 0), Paint.WoodDark, M.Fabric)
		return function(r: Make.Rig, _: number, t: number)
			r.turn("all", A(math.sin(t * 5.6) * 0.36 * math.exp(-t * 0.55), 0, 0))
		end
	end,
	clock = function(rig)
		rig.add(nil, V(2.6, 1.4, 2), C(0, 0.7, 0), Paint.WoodDark, M.Wood)
		rig.add(nil, V(1.9, 5, 1.6), C(0, 3.9, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(2.6, 2.6, 2), C(0, 7.6, 0), Paint.WoodDark, M.Wood)
		rig.add(nil, V(0.1, 2, 2), C(0, 7.6, -1.03) * A(0, math.pi / 2, 0), Paint.Cream, nil, ROD)
		rig.joint("hand", C(0, 7.6, -1.1))
		rig.add("hand", V(0.14, 0.9, 0.08), C(0, 7.95, -1.12), Paint.Ink)
		rig.joint("swing", C(0, 5.9, -0.85))
		rig.add("swing", V(0.12, 2.6, 0.08), C(0, 4.6, -0.86), Paint.Brass, M.Metal)
		rig.add("swing", V(0.12, 0.9, 0.9), C(0, 3.3, -0.86) * A(0, math.pi / 2, 0), Paint.Brass, M.Metal, ROD)
		return function(r: Make.Rig, _: number, t: number)
			local k = math.exp(-t * 0.8)
			r.turn("swing", A(0, 0, math.sin(t * 5) * 0.4 * k))
			r.turn("hand", A(0, 0, -math.min(t, 1.2) * 5.2))
		end
	end,
	picture = function(rig)
		rig.joint("all", C(0, 0, 0))
		rig.add("all", V(3, 3.8, 0.25), C(0, 0, 0), Paint.Brass, M.Wood)
		rig.add("all", V(2.4, 3.2, 0.1), C(0, 0, -0.12), Paint.Blue)
		rig.add("all", V(1.1, 1.3, 0.1), C(0, 0.4, -0.18), Paint.Cream, nil, BALL)
		rig.add("all", V(1.7, 1.2, 0.1), C(0, -1, -0.18), Paint.Ink)
		rig.add("all", V(2.4, 3.2, 0.1), C(0, 0, 0.12), Paint.WoodDark, M.Wood)
		return function(r: Make.Rig, v: number)
			r.turn("all", C(0, 0, -0.5 * math.sin(math.clamp(v, 0, 1) * math.pi)) * A(0, math.pi * v, 0))
		end
	end,
	bell = function(rig)
		rig.joint("all", CFrame.identity)
		rig.add("all", V(0.5, 1.2, 1.2), C(0, 0, -0.5) * A(0, 0, math.pi / 2), Paint.Brass, M.Metal, ROD)
		rig.add("all", V(0.9, 0.9, 0.9), C(0, 0.4, -0.5), Paint.Brass, M.Metal, BALL)
		rig.add("all", V(0.1, 1.4, 0.1), C(0, 1.3, -0.5), Paint.Cream)
		return function(r: Make.Rig, v: number, t: number)
			r.turn("all", C(0, 1.6 * v, 0) * A(0, 0, math.sin(t * 16) * 0.5 * math.exp(-t * 2)))
		end
	end,
	piano = function(rig)
		rig.add(nil, V(7, 5, 1.9), C(0, 2.6, 0.5), Paint.WoodDark, M.Wood)
		rig.add(nil, V(7.3, 0.3, 2.2), C(0, 5.2, 0.5), Paint.Ink, M.Wood)
		rig.add(nil, V(7, 0.4, 1.5), C(0, 2.9, -1), Paint.WoodDark, M.Wood)
		rig.add(nil, V(6.4, 0.2, 1), C(0, 3.15, -1.15), Paint.White)
		for i = 0, 8 do
			rig.add(nil, V(0.25, 0.2, 0.6), C(-2.9 + i * 0.72, 3.3, -0.95), Paint.Ink)
		end
		rig.joint("key", C(0.4, 3.2, -0.6))
		rig.add("key", V(1.3, 0.24, 1.15), C(0.4, 3.18, -1.2), Paint.Cream)
		rig.add(nil, V(0.4, 2.7, 0.4), C(-3.2, 1.35, -1.4), Paint.WoodDark, M.Wood)
		rig.add(nil, V(0.4, 2.7, 0.4), C(3.2, 1.35, -1.4), Paint.WoodDark, M.Wood)
		rig.add(nil, V(2.6, 0.4, 1.4), C(0, 1.9, -3.4), Paint.Red, M.Fabric)
		rig.add(nil, V(2.2, 1.7, 0.4), C(0, 0.85, -3.4), Paint.WoodDark, M.Wood)
		return function(r: Make.Rig, _: number, t: number)
			r.turn("key", A(-0.22 * math.exp(-t * 3) * (if t < 9 then 1 else 0), 0, 0))
		end
	end,
	ball = function(rig)
		rig.joint("all", C(0, 1, 0))
		rig.add("all", V(2, 2, 2), C(0, 1, 0), Paint.Red, nil, BALL)
		rig.add("all", V(0.5, 2.04, 2.04), C(0, 1, 0), Paint.Cream, nil, ROD)
		return nil
	end,
	doll = function(rig)
		rig.add(nil, V(1.3, 1.3, 0.9), C(0, 0.7, 0), Paint.Red, M.Fabric)
		rig.add(nil, V(1.1, 1.1, 1.1), C(0, 1.8, 0), Paint.Cream, nil, BALL)
		rig.add(nil, V(1.2, 0.6, 1.2), C(0, 2.15, 0.12), Paint.WoodDark, M.Fabric, BALL)
		rig.add(nil, V(0.18, 0.18, 0.1), C(-0.22, 1.85, -0.54), Paint.Ink, nil, BALL)
		rig.add(nil, V(0.18, 0.18, 0.1), C(0.22, 1.85, -0.54), Paint.Ink, nil, BALL)
		rig.add(nil, V(0.3, 1.1, 0.3), C(-0.8, 0.8, 0) * A(0, 0, -0.5), Paint.Cream, M.Fabric)
		rig.add(nil, V(0.3, 1.1, 0.3), C(0.8, 0.8, 0) * A(0, 0, 0.5), Paint.Cream, M.Fabric)
		return nil
	end,
	vase = function(rig)
		rig.add(nil, V(1.6, 1.5, 1.5), C(0, 0.8, 0) * A(0, 0, math.pi / 2), Paint.Blue, nil, BALL)
		rig.add(nil, V(1.2, 0.8, 0.8), C(0, 1.7, 0) * A(0, 0, math.pi / 2), Paint.Blue, nil, ROD)
		for i = 0, 2 do
			rig.add(
				nil,
				V(0.6, 0.6, 0.6),
				C(math.cos(i * 2.1) * 0.4, 2.9, math.sin(i * 2.1) * 0.4),
				Paint.Brass,
				nil,
				BALL
			)
			rig.add(nil, V(0.08, 1, 0.08), C(math.cos(i * 2.1) * 0.25, 2.4, math.sin(i * 2.1) * 0.25), Paint.Green)
		end
		return nil
	end,
	toybox = function(rig)
		rig.add(nil, V(5, 2.4, 2.8), C(0, 1.2, 0), Paint.Blue, M.Wood)
		rig.add(nil, V(4.4, 0.4, 2.2), C(0, 2.25, 0), Paint.Ink)
		rig.joint("lid", C(0, 2.5, 1.4))
		rig.add("lid", V(5.2, 0.4, 3), C(0, 2.7, 0), Paint.Red, M.Wood)
		return function(r: Make.Rig, v: number)
			r.turn("lid", A(1.5 * v, 0, 0))
		end
	end,
	trunk = function(rig)
		rig.add(nil, V(5, 2.4, 2.8), C(0, 1.2, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(4.4, 0.4, 2.2), C(0, 2.25, 0), Paint.Ink)
		rig.joint("lid", C(0, 2.5, 1.4))
		rig.add("lid", V(5.2, 0.9, 3), C(0, 2.9, 0), Paint.WoodDark, M.Wood)
		for _, x in { -1.6, 1.6 } do
			rig.add(nil, V(0.5, 2.5, 2.9), C(x, 1.2, 0), Paint.Brass, M.Metal)
			rig.add("lid", V(0.5, 1, 3.1), C(x, 2.9, 0), Paint.Brass, M.Metal)
		end
		return function(r: Make.Rig, v: number)
			r.turn("lid", A(1.5 * v, 0, 0))
		end
	end,
	books = function(rig)
		rig.add(nil, V(7, 9, 0.3), C(0, 4.5, 0.95), Paint.WoodDark, M.Wood)
		rig.add(nil, V(0.4, 9, 2.2), C(-3.3, 4.5, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(0.4, 9, 2.2), C(3.3, 4.5, 0), Paint.Wood, M.Wood)
		local colors = { Paint.Red, Paint.Blue, Paint.Green, Paint.Cream, Paint.Brass, Paint.WoodLight }
		for shelf = 0, 3 do
			rig.add(nil, V(6.4, 0.3, 2), C(0, 0.3 + shelf * 2.3, 0), Paint.Wood, M.Wood)
			for i = 0, 7 do
				if shelf ~= 2 or i < 3 or i > 5 then
					local h = 1.4 + ((i * 7 + shelf * 5) % 5) * 0.1
					rig.add(
						nil,
						V(0.62, h, 1.4),
						C(-2.66 + i * 0.76, 0.45 + shelf * 2.3 + h / 2, 0),
						colors[(i * 5 + shelf * 3) % 6 + 1],
						M.Fabric
					)
				end
			end
		end
		rig.add(nil, V(7.2, 0.4, 2.4), C(0, 9.1, 0), Paint.Wood, M.Wood)
		for i = 1, 3 do
			local x = -1.14 + i * 0.76
			rig.joint("b" .. i, C(x, 5.8, 0))
			rig.add("b" .. i, V(0.62, 1.6, 1.4), C(x, 5.85, 0), colors[i], M.Fabric)
		end
		return function(r: Make.Rig, v: number)
			for i = 1, 3 do
				local w = math.clamp(v * 1.5 - (i - 1) * 0.2, 0, 1)
				r.turn(
					"b" .. i,
					C((i - 2) * 1.3 * w, -5.5 * w * w, -2.6 * math.sqrt(w)) * A(-1.57 * w, 0, (i - 2) * 0.6 * w)
				)
			end
		end
	end,
	bed = function(rig)
		rig.add(nil, V(6.5, 1.4, 9), C(0, 1, 0), Paint.Wood, M.Wood)
		rig.add(nil, V(6.1, 0.9, 8.6), C(0, 2, 0), Paint.White, M.Fabric)
		rig.add(nil, V(6.7, 5, 0.5), C(0, 2.5, 4.3), Paint.WoodDark, M.Wood)
		rig.add(nil, V(6.7, 2.8, 0.5), C(0, 1.4, -4.3), Paint.WoodDark, M.Wood)
		rig.add(nil, V(2.4, 0.7, 1.6), C(-1.5, 2.7, 3.1) * A(0.2, 0, 0), Paint.Cream, M.Fabric)
		rig.add(nil, V(2.4, 0.7, 1.6), C(1.5, 2.7, 3.1) * A(0.2, 0, 0), Paint.Cream, M.Fabric)
		rig.joint("sheet", C(0, 2.6, -1))
		rig.add("sheet", V(6.5, 0.5, 6.2), C(0, 2.6, -1), Paint.Red, M.Fabric)
		rig.add("sheet", V(6.6, 0.55, 1), C(0, 2.62, 1.7), Paint.Cream, M.Fabric)
		return function(r: Make.Rig, v: number)
			local w = math.clamp(v, 0, 1)
			r.turn(
				"sheet",
				C(4.6 * w, 1.6 * math.sin(w * math.pi) - 1.9 * w, -2.2 * w)
					* A(0.3 * math.sin(w * math.pi), 0.5 * w, -0.5 * w)
			)
		end
	end,
	sheet = function(rig)
		rig.add(nil, V(0.4, 4.4, 0.4), C(0, 2.2, 0), Paint.WoodDark, M.Wood)
		rig.add(nil, V(1.9, 2.2, 1.1), C(0, 3.9, 0), Paint.WoodLight, M.Fabric)
		rig.add(nil, V(1, 1.1, 1), C(0, 5.7, 0), Paint.WoodLight, M.Wood, BALL)
		rig.joint("cloth", CFrame.identity)
		local a = rig.add("cloth", V(2.5, 4.6, 2.2), C(0, 2.4, 0), Paint.White, M.Fabric)
		local b = rig.add("cloth", V(1.7, 1.9, 1.7), C(0, 5.5, 0), Paint.White, M.Fabric, BALL)
		return function(r: Make.Rig, v: number)
			local w = math.clamp(v, 0, 1)
			a.Size = V(2.5 + 1.6 * w, 4.6 - 4.1 * w, 2.2 + 1.8 * w)
			b.Transparency = if w > 0.5 then 1 else 0
			r.turn("cloth", C(1.4 * w, -2.1 * w, -2.4 * w) * A(0, 0.6 * w, 0))
		end
	end,
	music = function(rig)
		legs(rig, 2.2, 2.2, 2.6, Paint.Wood)
		rig.add(nil, V(2.4, 0.3, 2.4), C(0, 2.7, 0), Paint.WoodLight, M.Wood)
		rig.add(nil, V(1.8, 1, 1.5), C(0, 3.35, 0), Paint.Red, M.Wood)
		rig.joint("lid", C(0, 3.85, 0.75))
		rig.add("lid", V(1.9, 0.2, 1.6), C(0, 3.95, 0), Paint.Brass, M.Wood)
		rig.joint("girl", C(0, 4, 0))
		rig.add("girl", V(0.7, 0.8, 0.7), C(0, 4.3, 0), Paint.White, M.Fabric)
		rig.add("girl", V(0.4, 0.4, 0.4), C(0, 4.9, 0), Paint.Cream, nil, BALL)
		rig.add("girl", V(0.9, 0.12, 0.12), C(0, 4.6, 0), Paint.Cream)
		return function(r: Make.Rig, _: number, t: number)
			local up = math.clamp(t * 3, 0, 1) * math.clamp((5.5 - t) * 2, 0, 1)
			r.turn("lid", A(1.9 * up, 0, 0))
			r.turn("girl", C(0, -0.9 * (1 - up), 0) * A(0, t * 4, 0))
		end
	end,
	jack = function(rig)
		rig.add(nil, V(2.4, 2.4, 2.4), C(0, 1.2, 0), Paint.Red, M.Wood)
		rig.add(nil, V(1.4, 1.4, 0.1), C(0, 1.2, -1.22), Paint.Brass, M.Wood)
		rig.joint("lid", C(0, 2.4, 1.2))
		rig.add("lid", V(2.5, 0.25, 2.5), C(0, 2.5, 0), Paint.Blue, M.Wood)
		rig.joint("head", CFrame.identity)
		rig.add("head", V(2.2, 0.8, 0.8), C(0, 0.6, 0) * A(0, 0, math.pi / 2), Paint.Cream, M.Metal, ROD)
		rig.add("head", V(1.6, 1.6, 1.6), C(0, 2, 0), Paint.White, nil, BALL)
		rig.add("head", V(1.4, 1.2, 1.4), C(0, 2.8, 0), Paint.Green, M.Fabric, BALL)
		rig.add("head", V(0.45, 0.45, 0.45), C(0, 2, -0.8), Paint.Red, nil, BALL)
		rig.add("head", V(0.25, 0.4, 0.1), C(-0.35, 2.3, -0.72), Paint.Ink)
		rig.add("head", V(0.25, 0.4, 0.1), C(0.35, 2.3, -0.72), Paint.Ink)
		return function(r: Make.Rig, v: number)
			r.turn("lid", A(2.2 * math.min(v, 1.1), 0, 0))
			r.turn("head", C(0, -0.7 + 3.1 * v, 0))
		end
	end,
}

local PULSE = { rocker = true, piano = true, clock = true, music = true }
local SPRING: { [string]: { number } } = { -- stiffness, damping
	door = { 190, 17 },
	jack = { 260, 9 },
	blanket = { 60, 15 },
	picture = { 60, 13 },
	cupboard = { 120, 12 },
	trunk = { 110, 12 },
	books = { 60, 15 },
}

function Things.build(def: House.Thing, parent: Instance, at: CFrame, season: number): Prop
	local rig = Make.rig(def.id, at, parent)
	local pose = (BUILD[def.model] or BUILD.chair)(rig)
	local fl: { BasePart } = flames[rig] or {}
	local light: PointLight? = lights[rig]
	flames[rig], lights[rig] = nil, nil
	local v, speed, aim, t = 0, 0, 0, 99
	local spring = SPRING[def.kind] or { 100, 14 }
	local burning = def.kind == "lamp" or def.kind == "fire"
	local bright = if light then light.Brightness else 0
	local flick = 0
	local emit: ParticleEmitter? = nil
	local prop: Prop
	prop = {
		id = def.id,
		kind = def.kind,
		model = rig.model,
		rig = rig,
		on = false,
		light = light :: PointLight?,
		flame = fl,
		set = function(on: boolean, instant: boolean?)
			prop.on = on
			aim = if on then 1 else 0
			if burning then
				for _, f in fl do
					f.Transparency = if on then 0 else 1
				end
				if light then
					light.Enabled = on
				end
			end
			if instant then
				v, speed = aim, 0
				if pose then
					pose(rig, v, 99)
				end
			else
				flick = 1
			end
		end,
		pulse = function()
			t = 0
		end,
		place = function(cf: CFrame)
			rig.place(cf)
		end,
		step = function(dt: number)
			dt = math.min(dt, 0.05)
			local busy = false
			if t < 9 then
				t += dt
				busy = true
			end
			if v ~= aim or speed ~= 0 then
				-- two half steps keep a stiff spring calm at low frame rates
				for _ = 1, 2 do
					speed += ((aim - v) * spring[1] - speed * spring[2]) * dt / 2
					v += speed * dt / 2
				end
				if math.abs(aim - v) < 0.002 and math.abs(speed) < 0.02 then
					v, speed = aim, 0
				end
				busy = true
			end
			if flick > 0 and light then
				flick = math.max(0, flick - dt * 2)
				light.Brightness = bright * (1 + flick * 1.2)
				busy = true
			end
			if busy and pose then
				pose(rig, v, t)
			end
			return busy
		end,
		shed = function(family: number)
			local e = emit
			if not e then
				local spot = Instance.new("Attachment")
				spot.Position = Vector3.new(0, 0.5, 0)
				spot.Parent = rig.groups.body.parts[1] and rig.groups.body.parts[1].part
					or rig.model:FindFirstChildWhichIsA("BasePart")
				local n = Instance.new("ParticleEmitter")
				n.Rate = 0
				n.Lifetime = NumberRange.new(0.9, 1.9)
				n.Speed = NumberRange.new(3, 9)
				n.SpreadAngle = Vector2.new(180, 180)
				n.Acceleration = Vector3.new(0, -7, 0)
				n.Drag = 2.5
				n.Rotation = NumberRange.new(0, 360)
				n.RotSpeed = NumberRange.new(-160, 160)
				n.Size = NumberSequence.new(0.42, 0.12)
				n.LightEmission = 0.35
				n.Parent = spot
				emit = n
				e = n
			end
			local n = e :: ParticleEmitter
			n.Color = ColorSequence.new(Paint.Shed[family])
			n:Emit(18)
		end,
		season = function(s: number)
			for _, f in fl do
				f.Color = Paint.Flame[s]
			end
			if light then
				light.Color = Paint.Glow[s]
			end
		end,
		middle = function()
			return (rig.base * C(0, 0, 0)).Position
		end,
	}
	if def.kind == "carry" then
		rig.model:AddTag("Carry")
	end
	prop.season(season)
	prop.set(def.on, true)
	return prop
end

function Things.isPulse(kind: string): boolean
	return PULSE[kind] == true
end

return Things
