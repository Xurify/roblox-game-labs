--!strict
-- What moves by itself: the toy train with its wagon, the robot vacuum, and the cat.
--   Toys.train(parent)  -> { step = (engine pose, wagon pose or nil, dt) }
--   Toys.vacuum(parent) -> { step = (pose, dt) }
--   Toys.cat(parent)    -> { step = (x, y, z, yaw, state, left, notice, dt), head = Part }
local Look = require(script.Parent.Look)
local Things = require(script.Parent.Things)

local Toys = {}
local rgb, v3, cf, ang = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material

type Pose = { x: number, z: number, dx: number, dz: number, v: number }

local function rig(parent: Instance, name: string, list: { { any } }): (Model, (CFrame) -> ())
	local m = Look.model(parent, name)
	local parts: { BasePart }, rest: { CFrame }, out: { CFrame } = {}, {}, {}
	for i, p in list do
		local q = Look.part(m, p[1], p[2], p[3], p[4], p[5], p[6])
		parts[i], rest[i], out[i] = q, q.CFrame, q.CFrame
	end
	return m,
		function(at: CFrame)
			for i, r in rest do
				out[i] = at * r
			end
			workspace:BulkMoveTo(parts, out, Enum.BulkMoveMode.FireCFrameChanged)
		end
end

local function place(p: Pose): CFrame
	return CFrame.lookAt(v3(p.x, 0, p.z), v3(p.x + p.dx, 0, p.z + p.dz))
end

function Toys.train(parent: Instance)
	local RED, GREEN, GOLD = rgb(196, 62, 54), rgb(48, 110, 84), rgb(232, 186, 92)
	local model, move = rig(parent, "Engine", {
		{ "box", v3(3.6, 0.8, 8), cf(0, 1.3, 0), rgb(56, 48, 54), M.Metal },
		{ "tube", v3(3, 5, 3), cf(0, 3, -1.4) * ang(math.pi / 2, 0, 0), GREEN, M.Metal },
		{ "box", v3(3.6, 4, 2.6), cf(0, 3.4, 2.6), RED, M.Wood },
		{ "box", v3(4, 0.4, 3.2), cf(0, 5.5, 2.6), rgb(56, 48, 54), M.Metal },
		{ "tube", v3(1, 1.8, 1), cf(0, 4.8, -2.6), rgb(56, 48, 54), M.Metal },
		{ "ball", v3(1, 1, 1), cf(0, 3, -4), rgb(255, 226, 160), M.Neon },
		{ "tube", v3(3.2, 0.3, 3.2), cf(0, 3, -0.4) * ang(math.pi / 2, 0, 0), GOLD, M.Metal },
		{ "tube", v3(1.8, 0.4, 1.8), cf(1.8, 0.9, -2.2) * ang(0, 0, math.pi / 2), RED, M.Metal },
		{ "tube", v3(1.8, 0.4, 1.8), cf(-1.8, 0.9, -2.2) * ang(0, 0, math.pi / 2), RED, M.Metal },
		{ "tube", v3(1.8, 0.4, 1.8), cf(1.8, 0.9, 2.2) * ang(0, 0, math.pi / 2), RED, M.Metal },
		{ "tube", v3(1.8, 0.4, 1.8), cf(-1.8, 0.9, 2.2) * ang(0, 0, math.pi / 2), RED, M.Metal },
	})
	local lamp = model:FindFirstChildWhichIsA("Part")
	for _, p in model:GetChildren() do
		if p:IsA("Part") and p.Material == M.Neon then
			lamp = p
		end
	end
	if lamp then
		Look.light(lamp, rgb(255, 214, 150), 2, 22)
	end
	local wagon = Things.make("wagon", nil)
	return {
		engine = model,
		step = function(p: Pose, w: Pose?)
			move(place(p))
			if w then
				if not wagon.Parent then
					wagon.Parent = parent
				end
				wagon:PivotTo(place(w))
			elseif wagon.Parent then
				wagon.Parent = nil
			end
		end,
	}
end

function Toys.vacuum(parent: Instance)
	local _, move = rig(parent, "Vacuum", {
		{ "tube", v3(11, 2.6, 11), cf(0, 1.6, 0), rgb(230, 232, 238), M.SmoothPlastic },
		{ "tube", v3(9, 0.3, 9), cf(0, 2.95, 0), rgb(60, 64, 76), M.SmoothPlastic },
		{ "ball", v3(1.4, 1.4, 1.4), cf(0, 2.8, -2.6), rgb(90, 220, 180), M.Neon },
		{ "tube", v3(11.4, 0.6, 11.4), cf(0, 0.7, 0), rgb(60, 64, 76) },
	})
	local spin = 0
	return {
		step = function(p: Pose, dt: number)
			local want = math.atan2(-p.dx, -p.dz)
			spin += ((want - spin + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-4 * dt))
			move(cf(p.x, 0, p.z) * ang(0, spin, 0))
		end,
	}
end

-- the cat looks along +x at yaw 0; built looking along -z
function Toys.cat(parent: Instance)
	local FUR, LIGHT, INK = rgb(224, 138, 62), rgb(252, 226, 190), rgb(44, 34, 38)
	local model = Look.model(parent, "Cat")
	local function p(shape: string, size: Vector3, c: Color3, m: Enum.Material?): Part
		return Look.part(model, shape, size, cf(), c, m or M.Fabric)
	end
	local body, chest, head =
		p("egg", v3(6.4, 6, 12), FUR), p("egg", v3(5.6, 6, 6), LIGHT), p("egg", v3(5.4, 4.8, 4.8), FUR)
	local snout = p("egg", v3(2.6, 1.8, 1.6), LIGHT)
	local nose = p("ball", v3(0.6, 0.6, 0.6), rgb(220, 110, 110))
	local earL, earR = p("wedge", v3(1, 2.2, 1.8), FUR), p("wedge", v3(1, 2.2, 1.8), FUR)
	local eyeL, eyeR = p("egg", v3(1, 1.1, 0.5), INK, M.SmoothPlastic), p("egg", v3(1, 1.1, 0.5), INK, M.SmoothPlastic)
	local collar = p("egg", v3(4.6, 1.2, 4.6), rgb(70, 130, 190))
	local bell = p("ball", v3(1.1, 1.1, 1.1), rgb(240, 196, 90), M.Metal)
	local legs, tail = {}, {}
	for i = 1, 4 do
		legs[i] = p("egg", v3(1.9, 5.4, 1.9), if i < 3 then FUR else LIGHT)
	end
	for i = 1, 6 do
		tail[i] = p("ball", v3(1, 1, 1) * (1.9 - i * 0.12), if i > 4 then LIGHT else FUR)
	end
	local phase, low, curl, time = 0, 0, 1, 0
	return {
		model = model,
		head = head,
		bell = bell,
		step = function(
			x: number,
			y: number,
			z: number,
			yaw: number,
			state: string,
			_left: number,
			v: number,
			dt: number
		)
			time += dt
			phase += v * dt * 0.42
			local lies = state == "sleep" or state == "nap"
			local k = 1 - math.exp(-7 * dt)
			curl += ((if lies then 1 else 0) - curl) * k
			low += ((if state == "crouch" then 1 elseif state == "sit" or state == "purr" then -0.4 else 0) - low) * k
			local hunts = state == "run" or state == "crouch" or state == "leap"
			local wag = if state == "crouch" then math.sin(time * 26) * 0.1 else 0
			local breath = if lies then math.sin(time * 1.6) * 0.2 else 0
			local root = cf(x, y, z) * ang(0, -yaw - math.pi / 2, 0)
			local sit = math.max(0, -low)
			local tall = 5.6 - low * 2.4 - curl * 3.2 + breath * 0.5
			local at = root
				* cf(0, tall, 0)
				* ang(sit * 0.9 - (if state == "leap" then 0.25 else 0) - low * 0.1, wag, 0)
			body.CFrame = at * cf(0, 0, 1)
			chest.CFrame = at * cf(0, -0.2, -3.2)
			local look = root
				* cf(curl * 2.4, tall + 2.8 - curl * 2.6 + sit * 2.6, -6.4 + curl * 1.6 + sit * 2)
				* ang(-curl * 0.2, -curl * 0.7, curl * 0.2)
			head.CFrame = look
			snout.CFrame = look * cf(0, -0.8, -2.1)
			nose.CFrame = look * cf(0, -0.4, -2.9)
			earL.CFrame = look * cf(-1.7, 2.6, 0.2) * ang(if hunts then 0.7 else 0, math.pi / 2, 0)
			earR.CFrame = look * cf(1.7, 2.6, 0.2) * ang(if hunts then -0.7 else 0, -math.pi / 2, 0)
			local open = if lies then 0.12 elseif state == "purr" then 0.2 else 1
			for i, eye in { eyeL, eyeR } do
				eye.CFrame = look * cf(if i == 1 then -1.2 else 1.2, 0.4, -2.15)
				eye.Size = v3(1, 1.1 * open, 0.5)
				eye.Color = if hunts then rgb(170, 255, 120) else INK
				eye.Material = if hunts then M.Neon else M.SmoothPlastic
			end
			collar.CFrame = look * cf(0, -1.9, 1.5) * ang(0.5, 0, 0)
			bell.CFrame = look * cf(0, -2.6, -0.6)
			for i, leg in legs do
				local fx, fz = if i % 2 == 0 then 1.9 else -1.9, if i < 3 then 4.6 else -3.6
				local s = math.sin(phase + (if i == 1 or i == 4 then 0 else math.pi)) * math.min(1, v / 12)
				if state == "leap" then
					s = if i < 3 then -1.2 else 1.3
				end
				local up = 2.6 - low * 0.9 - curl * 1.7
				leg.CFrame = root * cf(fx, up + math.max(0, s) * 0.6, fz) * ang(s * 0.7 + curl * 1.4, 0, 0)
			end
			for i, t in tail do
				local u = i / 6
				local side = math.sin(time * (if hunts then 5 else 1.6) - i * 0.6) * u * (if hunts then 2.4 else 1.6)
				t.CFrame = root
					* cf(
						side + curl * 4.5 * u,
						math.max(1, tall + u * 4 * (1 - curl) - curl * 1.5),
						6.4 + i * 1.1 * (1 - curl * 1.5)
					)
			end
		end,
	}
end

-- the red circle on the floor where the cat comes down
function Toys.circle(root: Instance): Part
	local p = Look.part(
		root,
		"tube",
		Vector3.new(1, 0.08, 1),
		CFrame.new(),
		Color3.fromRGB(255, 70, 52),
		Enum.Material.Neon,
		1
	)
	p.Name = "Circle"
	p.CastShadow = false
	p.Parent = nil
	return p
end

return Toys
