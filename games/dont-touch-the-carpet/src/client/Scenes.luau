--!strict
-- The moments of the mock-up. Each one builds its set and returns a step(t) that moves it.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Swell = require(Shared.Sim.Swell)
local Lounge = require(script.Parent.Lounge)
local Corridor = require(script.Parent.Corridor)
local Looks = require(script.Parent.Looks)
local Cast = require(script.Parent.Cast)
local Make = require(script.Parent.Make)
local Hud = require(script.Parent.Hud)
local Props = require(script.Parent.Props)

local Scenes = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, exp, pi = math.rad, math.sin, math.cos, math.exp, math.pi

export type View = { eye: Vector3, look: Vector3, fov: number, first: boolean? }
export type Scene = {
	step: (t: number) -> number,
	view: (t: number) -> View,
	hud: (g: ScreenGui) -> (),
	triangles: number,
	you: Model?,
}
type Where = (behind: number) -> (number, number)

local B = Config.Beast
local function beast(k: number?, wake: number?): Swell.Body
	local s = k or 1
	return { length = B.length * s, width = B.width * s, height = B.height * s, wake = wake or 1, knuckles = 1 }
end

-- round and round between the furniture
local function circle(t: number, speed: number, rx: number, rz: number, x0: number, z0: number): Where
	local r = (rx + rz) / 2
	return function(s)
		local a = (t * speed - s) / r
		local sway = sin(s * 0.36 - t * 4) * math.min(1, s / 20) * 0.8
		return x0 + cos(a) * (rx + sway), z0 + sin(a) * (rz + sway)
	end
end
-- along points, nose first; straight on past the last one
local function along(points: { Vector2 }, bend: number, t: number): Where
	local len = { 0 }
	for i = 2, #points do
		len[i] = len[i - 1] + (points[i] - points[i - 1]).Magnitude
	end
	return function(s)
		local i = 1
		while i < #points - 1 and s > len[i + 1] do
			i += 1
		end
		local a, b = points[i], points[i + 1]
		local f = (s - len[i]) / (len[i + 1] - len[i])
		local p0, p3 = points[i - 1] or (a * 2 - b), points[i + 2] or (b * 2 - a)
		local q
		if f <= 1 then
			local f2, f3 = f * f, f * f * f
			q = 0.5 * ((2 * a) + (b - p0) * f + (2 * p0 - 5 * a + 4 * b - p3) * f2 + (3 * a - p0 - 3 * b + p3) * f3)
		else
			q = b + (b - a) * (f - 1)
		end
		local d = (b - a).Unit
		local sway = sin(s * 0.36 - t * 4) * math.min(1, s / 20) * bend
		return q.X - d.Y * sway, q.Y + d.X * sway
	end
end

local CROUCH: Cast.Pose = {
	root = { -8 },
	waist = { -10, -8 },
	neck = { -4, -14 },
	lShoulder = { 12, 0, -46 },
	rShoulder = { 18, 0, 40 },
	lElbow = { 34 },
	rElbow = { 40 },
	lHip = { 28, 6, -8 },
	rHip = { 12, -6, 10 },
	lKnee = { -34 },
	rKnee = { -24 },
	lAnkle = { 12 },
	rAnkle = { 12 },
}
-- both hands before the mouth
local SCARED: Cast.Pose = {
	waist = { -14, 6 },
	neck = { -10, 6 },
	lShoulder = { 60, 0, -8 },
	rShoulder = { 62, 0, 8 },
	lElbow = { 100 },
	rElbow = { 100 },
	lHip = { 34, 0, -4 },
	rHip = { 34, 0, 4 },
	lKnee = { -60 },
	rKnee = { -60 },
	lAnkle = { 26 },
	rAnkle = { 26 },
}
local function person(parent: Instance, name: string, at: CFrame, pose: Cast.Pose, free: boolean?): Cast.Actor?
	local a = Cast.new(parent, name)
	if a then
		a:pose(at, pose, free)
	end
	return a
end
local function modelOf(a: Cast.Actor?): Model?
	return if a then a.model else nil
end

local function first(parent: Instance, look: Looks.Look): Scene
	Cast.load({ "you", "ada" })
	local room = Lounge.build(parent, look)
	Lounge.furnish(room, { chair = { 21.8, 1.5, 68 } })
	local you = person(room.folder, "you", cf(-8.2, 2.85, 16.9) * ang(0, rad(-14), 0), CROUCH)
	person(room.folder, "ada", cf(21.4, 2.85, 1.5) * ang(0, rad(70), 0), SCARED)
	Make.point(room.folder, v3(-4.5, 8.5, 20), Color3.fromRGB(255, 206, 150), 0.7, 11)
	local body = beast()
	return {
		triangles = room.rug.triangles,
		you = modelOf(you),
		view = function()
			return { eye = v3(-4.2, 9.8, 26.2), look = v3(1.2, 3.4, -4), fov = 68 }
		end,
		step = function(t)
			Lounge.sway(room, t, 0.05, 4)
			return Lounge.swim(room, body, circle(t, 11, 11.5, 9.5, 0.5, -1), 26)
		end,
		hud = function(g)
			Hud.task(g, "Stay off the carpet", 400)
			Hud.money(g, "0")
			Hud.bag(g, room.props, { false, false, false })
			Hud.thumbs(g, "Jump") -- nothing to throw yet
		end,
	}
end

local function throw(parent: Instance): Scene
	Cast.load({ "you", "ada" })
	local room = Lounge.build(parent, Looks.night)
	Lounge.furnish(room, { low = { -31, 8, 90 }, plinth = { 11, -20, 0, 1 }, chair = { 24, 9, 60 } })
	local hand, hit = v3(-6.2, 9.4, 14.2), v3(12.5, 0.4, -3.4)
	local you = person(room.folder, "you", cf(-8.2, 2.85, 16.7) * ang(0, rad(-38), 0), {
		waist = { -20, 24 },
		neck = { 4, -10 },
		rShoulder = { 118, 0, 8 },
		rElbow = { 12 },
		rWrist = { -30 },
		lShoulder = { -38, 0, -34 },
		lElbow = { 30 },
		lHip = { 34 },
		lKnee = { -30 },
		rHip = { -16 },
		rKnee = { -12 },
		lAnkle = { 4 },
		rAnkle = { 24 },
	})
	person(room.folder, "ada", cf(23.6, 2.85, 9) * ang(0, rad(62), 0), SCARED)
	-- the way the vase flew
	for i = 1, 19 do
		local f = i / 20
		local p = hand:Lerp(hit, f) + v3(0, 22 * f * (1 - f), 0)
		local dot = Make.part(
			room.folder,
			Vector3.one * (0.2 + 0.26 * f),
			cf(p),
			Color3.fromRGB(255, 232, 180),
			Enum.Material.Neon,
			"Arc"
		)
		dot.Shape = Enum.PartType.Ball
		dot.CastShadow = false
		dot.Transparency = 0.25 - 0.2 * f
	end
	-- pieces in the air
	local rng = Random.new(5)
	for i = 1, 26 do
		local a = i * 2.399
		local out = 0.8 + rng:NextNumber() * 5
		local up = math.max(0.1, 4.6 - out * 0.75) * rng:NextNumber(0.25, 1)
		local size = rng:NextNumber(0.7, 1.7)
		local shard = room.props:put(
			"shard",
			cf(hit + v3(cos(a) * out, up, sin(a) * out))
				* ang(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
			room.folder,
			size
		)
		for _, d in shard:GetDescendants() do
			if i % 3 == 0 and d:IsA("BasePart") then
				d.Color = Color3.fromRGB(28, 62, 150) -- the blue band of the vase
			end
		end
	end
	local puff = Make.part(room.folder, v3(3, 0.4, 3), cf(hit), Color3.new(), nil, "Puff")
	puff.Transparency = 1
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(255, 238, 214))
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 1) })
	dust.Size = NumberSequence.new(1.6, 4.6)
	dust.Speed = NumberRange.new(2, 7)
	dust.SpreadAngle = Vector2.new(80, 80)
	dust.Lifetime = NumberRange.new(0.6, 1.1)
	dust.Rate = 26
	dust.LightInfluence = 1
	dust.Rotation = NumberRange.new(0, 360)
	dust.Parent = puff
	Make.point(room.folder, hit + v3(-3, 7, 6), Color3.fromRGB(255, 220, 170), 0.9, 18)
	local body = beast(1.06)
	return {
		triangles = room.rug.triangles,
		you = modelOf(you),
		view = function()
			return { eye = v3(-5.2, 12, 30), look = v3(3.6, 2.4, -6), fov = 60 }
		end,
		step = function(t)
			Lounge.sway(room, t, 0.05, 4)
			local go = math.min(6, t * 14)
			local at = along({
				Vector2.new(0.5 + go, -5.4),
				Vector2.new(-10 + go, -6.4),
				Vector2.new(-24, -10),
				Vector2.new(-34, -22),
				Vector2.new(-30, -40),
			}, 0.5, t)
			local path = Swell.path(at, body.length + 40, 0.7)
			return room.rug:shape(function(x, z)
				local y, dx, dz = Swell.at(body, path, x, z)
				local d = math.sqrt((x - hit.X) ^ 2 + (z - hit.Z) ^ 2)
				if d < 12 then
					y += 0.42 * cos(d * 1.9 - t * 5) * exp(-d / 3.4)
				end
				return y, dx, dz
			end)
		end,
		hud = function(g)
			Hud.money(g, "340")
			Hud.bag(g, room.props, { { name = "candle" }, { name = "crown" }, false })
			Hud.action(g, "F", "Throw")
			Hud.thumbs(g, "Jump", "Throw")
		end,
	}
end

local function friends(parent: Instance): Scene
	Cast.load({ "you", "ben", "cleo" })
	local room = Lounge.build(parent, Looks.night)
	Lounge.furnish(
		room,
		{ sofa = { -23, 15, 20 }, table = { 17, 17, 0 }, chair = { 27, 5, 60 }, low = { -31, -2, 84 } }
	)
	local X, EDGE = 2, 26
	local grip: Cast.Pose = {
		root = { 10 },
		waist = { 8 },
		neck = { -34 },
		lShoulder = { 74, 0, 6 },
		rShoulder = { 74, 0, -6 },
		lElbow = { 26 },
		rElbow = { 26 },
		lHip = { 58, 0, -8 },
		lKnee = { -48 },
		rHip = { 4, 0, 10 },
		rKnee = { -30 },
		lAnkle = { -4 },
		rAnkle = { 16 },
	}
	person(room.folder, "you", cf(X - 3.6, 0, EDGE + 1.7) * ang(0, rad(-16), 0), grip)
	person(room.folder, "ben", cf(X + 3.8, 0, EDGE + 1.7) * ang(0, rad(18), 0), grip)
	person(room.folder, "cleo", cf(X + 0.1, 1.05, 20.6) * ang(rad(97), 0, 0) * ang(0, pi, 0), {
		waist = { 14 },
		neck = { 62 },
		lShoulder = { 168, 0, 10 },
		rShoulder = { 152, 0, -12 },
		lElbow = { 14 },
		rElbow = { 30 },
		lHip = { -6, 0, -8 },
		rHip = { 6, 0, 8 },
	}, true)
	Make.spot(room.folder, v3(X, 9, 37), v3(X, 1.2, 20), Color3.fromRGB(255, 214, 160), 1.3, 30, 40, true)
	local body = beast(1.2)
	local small: Swell.Body = { length = 13, width = 2.1, height = 2.8, wake = 0, knuckles = 0 }
	local legs = Swell.path(function(s)
		return X + 0.1 - s * 0.05, 19.6 - s
	end, 14, 0.7)
	return {
		triangles = room.rug.triangles,
		view = function()
			return { eye = v3(1.4, 8.2, 37), look = v3(2, 3, 15), fov = 62 }
		end,
		step = function(t)
			Lounge.sway(room, t, 0.05, 4)
			local tug = sin(t * 3) * 0.25
			local at = along({
				Vector2.new(-17, -12 + tug),
				Vector2.new(-9, -11),
				Vector2.new(-1, -6),
				Vector2.new(2, 2),
				Vector2.new(2, 12),
				Vector2.new(X, 26),
			}, 0.4, t)
			local path = Swell.path(at, body.length + 24, 0.7)
			return room.rug:shape(function(x, z)
				local y, dx, dz = Swell.at(body, path, x, z)
				local ys = Swell.at(small, legs, x, z)
				y = math.max(y, ys) + math.min(y, ys) * 0.35
				-- the edge in four hands
				local f = math.clamp((z - 18.6) / (EDGE - 18.6), 0, 1.25)
				if f > 0 then
					local a, b = (x - X + 3.6) / 2.7, (x - X - 3.8) / 2.7
					local w = math.max(exp(-a * a), exp(-b * b), 0.86 * exp(-(((x - X) / 4.4) ^ 4)))
					w = math.max(w, 0.5 * exp(-(((x - X) / 8) ^ 2)))
					local lift = w * (4.5 + tug * 0.4) * f ^ 1.25
					y = y * (1 - 0.8 * w * math.min(1, f * 2)) + lift
					dz -= w * f * f * 1.9
				end
				return y, dx, dz
			end)
		end,
		hud = function(g)
			Hud.action(g, "E", "Pull", UDim2.new(0.5, 0, 1, -40))
			Hud.thumbs(g, "Pull", "Jump")
		end,
	}
end

-- arcs beside the bell, like the lines round a ringing bell in a comic
local function rings(props: Props.Set, parent: Instance): Model
	local m = props:sculpt("rings", function(p: Props.Drawing)
		local b = p("shade")
		for side = -1, 1, 2 do
			for i = 1, 2 do
				local r = 1.75 + i * 0.75
				local path = {}
				for k = -6, 6 do
					local a = k / 6 * 0.62
					table.insert(path, v3(side * cos(a) * r, sin(a) * r, 0))
				end
				b:tube(path, function(t: number)
					return 0.015 + 0.055 * sin(t * pi)
				end, 6)
			end
		end
	end)
	m.Parent = parent
	return m
end

local function bell(parent: Instance): Scene
	Cast.load({ "you", "ada" })
	local folder, props, rug = Corridor.build(parent, Looks.night)
	local W = Corridor.W
	props:put("console", cf(-W / 2 + 1.3, 0, -9) * ang(0, -pi / 2, 0), folder)
	local you = person(folder, "you", cf(-W / 2 + 1.1, 3.2, -9.6) * ang(0, rad(-100), 0), {
		waist = { 4, -10 },
		neck = { -6, 50 },
		lShoulder = { -22, 0, -28 },
		rShoulder = { -22, 0, 28 },
		lElbow = { 4 },
		rElbow = { 4 },
		lHip = { 4, 0, -7 },
		rHip = { 4, 0, 7 },
		lKnee = { -8 },
		rKnee = { -8 },
	})
	props:put("vase", cf(-W / 2 + 1.3, 3.2, -6.9), folder)
	props:put("cases", cf(W / 2 - 1.5, 0, -15) * ang(0, pi / 2, 0), folder, 0.85)
	props:put("plinth", cf(W / 2 - 1.6, 0, -38), folder)
	local pin = props:put("pin", cf(0, 0, 0), folder, 1.35)
	local ding = props:put("bell", cf(0, 0, 0), folder, 1.35)
	local arcs = rings(props, folder)
	local glow = Make.point(folder, v3(), Color3.fromRGB(255, 206, 130), 1.6, 15)
	Make.point(folder, v3(-3.6, 8.6, -3.4), Color3.fromRGB(255, 206, 150), 0.9, 12)
	Make.spot(folder, v3(0, 13, -46), v3(0, 2, -24), Color3.fromRGB(255, 190, 110), 5, 40, 60, true)
	local body = beast(0.95)
	body.width, body.height = 4.3, 5.1
	local mid = Corridor.mid
	return {
		triangles = rug.triangles,
		you = modelOf(you),
		view = function()
			return { eye = v3(2.8, 5.6, 6), look = v3(-0.4, 4.5, -24), fov = 54 }
		end,
		step = function(t)
			local nose = -21 + math.min(5, t * 3)
			local at: Where = function(s)
				return sin(s * 0.13 + 0.6) * 1.1 * math.min(1, s / 14), nose - s - mid
			end
			local path = Swell.path(at, body.length + 46, 0.7)
			local bx, bz = at(9)
			local y = Swell.at(body, path, bx, bz)
			local wob = sin(t * 7)
			local base = cf(bx, y + 0.1, bz + mid) * ang(rad(-12), rad(-20), rad(4) + wob * 0.05)
			pin:PivotTo(base)
			local top = base * cf(1.45 * 1.35, 3.1 * 1.35, 0)
			ding:PivotTo(top * ang(wob * 0.14, 0, 0.12 + wob * 0.42))
			arcs:PivotTo(CFrame.lookAt((top * cf(0, -1.4, 0)).Position, v3(3.6, 7.4, 6)))
			local holder = glow.Parent
			if holder and holder:IsA("BasePart") then
				holder.Position = (top * cf(1, -0.6, 3)).Position
			end
			return rug:shape(function(x, z)
				return Swell.at(body, path, x, z)
			end, function(x, z, r)
				return Swell.stirs(body, path, x, z, r)
			end)
		end,
		hud = function(g)
			Hud.money(g, "340")
			Hud.bag(g, props, { { name = "candle" }, { name = "crown" }, false })
			Hud.thumbs(g, "Jump", "Throw")
		end,
	}
end

local function lift(parent: Instance): Scene
	Cast.load({ "you", "ada", "ben" })
	local room = Lounge.build(parent, Looks.night)
	Lounge.furnish(room, { plinth = { 24, -8, 0, 1 }, trolley = { -31, -20, 40 } })
	local f, props = room.folder, room.props
	local Z = -Lounge.D / 2
	local you = person(f, "you", cf(0.1, 0.12, Z - 2.2) * ang(0, pi, 0), {
		waist = { 4 },
		neck = { -4 },
		lShoulder = { 34, 0, 12 },
		rShoulder = { 34, 0, -12 },
		lElbow = { 50 },
		rElbow = { 50 },
		lHip = { 2, 0, -6 },
		rHip = { 2, 0, 6 },
	})
	props:put("vase", cf(0.1, 2.2, Z - 0.75), f, 0.9)
	person(f, "ada", cf(-3, 0.12, Z - 3.4) * ang(0, pi - 0.25, 0), {
		neck = { 2, -10 },
		waist = { 2 },
		rShoulder = { 78, 0, 10 },
		rElbow = { 50 },
		lShoulder = { 8, 0, -10 },
		lElbow = { 20 },
		lHip = { 2, 0, -5 },
		rHip = { 2, 0, 5 },
	})
	person(f, "ben", cf(3.1, 0.12, Z - 3.2) * ang(0, pi + 0.3, 0), {
		waist = { -10 },
		neck = { 8, 14 },
		lShoulder = { 20, 0, -24 },
		rShoulder = { 100, 0, 10 },
		lElbow = { 40 },
		rElbow = { 20 },
		lHip = { 16, 0, -6 },
		rHip = { 2, 0, 6 },
		lKnee = { -20 },
	})
	props:put("candle", cf(-2.5, 0.15, Z - 1.1), f, 1.05)
	props:put("box", cf(2.2, 0.15, Z - 1) * ang(0, 0.3, 0) * ang(0, pi, 0), f, 1.05)
	props:put("mantel", cf(-4, 0.15, Z - 1.3) * ang(0, pi + 0.3, 0), f, 0.9)
	props:put("crown", cf(3.95, 0.15, Z - 1.4), f, 1.1)
	Make.point(f, v3(0, 7, Z + 5), Color3.fromRGB(255, 220, 170), 1.3, 16)
	local body = beast(1.05)
	return {
		triangles = room.rug.triangles,
		you = modelOf(you),
		view = function()
			return { eye = v3(3.6, 12, -3), look = v3(-0.4, 5.4, -26), fov = 51 }
		end,
		step = function(t)
			Lounge.sway(room, t, 0.05, 4)
			local at = along({
				Vector2.new(-2.5 + sin(t) * 0.5, -24.5),
				Vector2.new(-10, -21),
				Vector2.new(-19, -14),
				Vector2.new(-26, -4),
				Vector2.new(-28, 12),
			}, 0.5, t)
			return Lounge.swim(room, body, at)
		end,
		hud = function(g)
			Hud.money(g, "640")
			Hud.choice(g, "Keep $640", "Floor 2")
		end,
	}
end

local function title(parent: Instance): Scene
	Cast.load({ "you", "ada", "ben", "cleo" })
	local room = Lounge.build(parent, Looks.night, true)
	local f = room.folder
	Lounge.furnish(room, {
		sofa = {},
		table = { -22, 20.3, 0 },
		chair = { 23.4, 20.5, 30 },
		low = {},
		trolley = { -30, -17, 24 },
		wardrobe = { 30, -19, 150 },
		plinth = {},
	})
	local you = person(f, "you", cf(-20.7, 3.35, 20.4) * ang(0, rad(-40), 0), CROUCH)
	person(f, "ada", cf(23, 2.85, 20.4) * ang(0, rad(30), 0), SCARED)
	person(f, "cleo", cf(29.6, 11.4, -18.6) * ang(0, rad(150), 0), SCARED)
	local ben = Cast.new(f, "ben")
	Make.point(f, v3(-6, 25, 20), Color3.fromRGB(255, 214, 150), 1.15, 60, true)
	local body = beast(1)
	body.height = 4.2
	return {
		triangles = room.rug.triangles,
		you = modelOf(you),
		view = function()
			return { eye = v3(0, 26, 37), look = v3(0, 0.5, -1.5), fov = 60 }
		end,
		step = function(t)
			Lounge.sway(room, t, 0.07, 4)
			if ben and room.chandelier then
				local swing = sin(t / 4 * 2 * pi)
				local c = room.chandelier:GetPivot()
				ben:pose(c * cf(3.2, -13, 3.6) * ang(rad(12) + swing * 0.12, rad(30), swing * 0.1), {
					neck = { -30 },
					lShoulder = { 176, 0, 6 },
					rShoulder = { 176, 0, -6 },
					lHip = { 40, 0, -6 },
					rHip = { 12, 0, 8 },
					lKnee = { -70 },
					rKnee = { -40 },
				}, true)
			end
			local at = along({
				Vector2.new(0, -2.6),
				Vector2.new(12, -3),
				Vector2.new(23, -2),
				Vector2.new(33, 3),
				Vector2.new(44, 9),
			}, 0.6, t)
			return Lounge.swim(room, body, at)
		end,
		hud = function(g)
			Hud.play(g)
		end,
	}
end

-- The loop for the clip: in from the right, past the sofa, out to the left, and flat again after PASS seconds.
Scenes.pass = 4
local function pass(parent: Instance): Scene
	Cast.load({ "you", "ada" })
	local room = Lounge.build(parent, Looks.night)
	Lounge.furnish(
		room,
		{ chair = { 25, 13, 50 }, low = { -31, -8, 84 }, table = { 13, 18.5, 0 }, sofa = { -12.4, 18.4, 0 } }
	)
	local you = Cast.new(room.folder, "you")
	-- a lamp out of the picture, so the side you see is not black while it passes the sofa
	Make.point(room.folder, v3(-8, 11, 15), Color3.fromRGB(255, 206, 150), 1.1, 24)
	person(room.folder, "ada", cf(24.6, 2.85, 13) * ang(0, rad(50), 0), SCARED)
	local body = beast()
	return {
		triangles = room.rug.triangles,
		you = modelOf(you),
		view = function()
			return { eye = v3(0.5, 8.6, 31), look = v3(0, 3.2, -4), fov = 62 }
		end,
		step = function(t)
			t %= Scenes.pass
			local f = t / Scenes.pass
			Lounge.sway(room, t, 0.05, Scenes.pass)
			local nose = 44 - 124 * f
			local fade = math.clamp((1 - f) / 0.16, 0, 1)
			body.wake = fade * fade * (3 - 2 * fade)
			local path = Swell.path(function(s)
				local x = nose + s
				local z = 1.5 + 4.2 * cos(x / 19) - math.max(0, math.abs(x) - 26) * 0.5
				return x, z + sin(s * 0.36 - t * 2 * pi) * math.min(1, s / 20) * 0.8
			end, body.length + 46, 0.7)
			if you then
				-- the head follows it
				local look = math.clamp(math.atan2(nose + 10 + 12, 14), -1.15, 1.15)
					* (1 - math.clamp((f - 0.8) / 0.2, 0, 1) * 2)
				local p = table.clone(CROUCH)
				p.neck = { -8, -math.deg(look) * 0.75 }
				p.waist = { -10, -math.deg(look) * 0.25 }
				you:pose(cf(-11.4, 2.85, 18.3), p)
			end
			return room.rug:shape(function(x, z)
				return Swell.at(body, path, x, z)
			end, function(x, z, r)
				return Swell.stirs(body, path, x, z, r)
			end)
		end,
		hud = function(_g) end,
	}
end

local build: { [string]: (Instance) -> Scene } = {
	title = title,
	first = function(parent)
		return first(parent, Looks.night)
	end,
	throw = throw,
	friends = friends,
	bell = bell,
	lift = lift,
	firstday = function(parent)
		return first(parent, Looks.day)
	end,
	pass = pass,
}
Scenes.list = { "title", "first", "throw", "friends", "bell", "lift", "firstday", "pass" }

function Scenes.build(name: string, parent: Instance): Scene
	return (build[name] or build.first)(parent)
end

return Scenes
