--!strict
--[[ The ones who tuck in: huge, soft, slow. The server says where they are ten times a second; this makes one smooth walk of it.
  Tuckers.push(flat)              Contract "tuckers"
  Tuckers.step(t, dt, origin, parent)       t = seconds since the dream began
  Tuckers.veil(eye, you, dt, never)   whoever stands between the camera and you gets thin, but not `never`; you = nil: nobody
  Tuckers.list[i]                 { x, z, yaw, mode, who, alert, near }   alert 0..1 = arms up, has heard somebody
  Tuckers.arms(i) -> CFrame?      where somebody in its arms lies
  Tuckers.hands(i) -> CFrame?     where a thing it carries hangs
  Tuckers.clear() ]]
local Look = script.Parent
local Ground = require(Look.Ground)
local Make = require(Look.Make)
local Mesh = require(Look.Parent.Kit.Mesh)

local Tuckers = {}

export type One = {
	x: number,
	z: number,
	yaw: number,
	mode: number,
	who: number,
	alert: number,
	hug: number,
	thin: number,
	from: { number },
	to: { number },
	t0: number,
	t1: number,
	body: Model,
	left: Model,
	right: Model,
	at: CFrame,
	seed: number,
}
Tuckers.list = {} :: { One }

local rgb, V, C, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local FABRIC = Enum.Material.SmoothPlastic
local robe: MeshPart? = nil
Tuckers.HIGH = 15

local function sew()
	if robe then
		return
	end
	local b = Mesh.new()
	local blue, pale = rgb(150, 158, 206), rgb(214, 214, 236)
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(5, 0.2),
		Vector2.new(5.4, 1),
		Vector2.new(4.6, 3.6),
		Vector2.new(4, 6.4),
		Vector2.new(3.5, 8.6),
		Vector2.new(2.5, 10.2),
		Vector2.new(1.2, 11),
		Vector2.new(0, 11.1),
	}, 28, nil, { blue, blue, pale, blue, blue, blue, pale, pale, pale })
	b:shade({ low = 0.62, high = 1.08, grain = 0.03, tint = rgb(60, 60, 120) })
	robe = b:build({ smooth = 70, material = FABRIC })
end

local function make(i: number): One
	sew()
	local body = Make.figure("Tucker")
	if robe then
		local r = robe:Clone()
		Make.quiet(r)
		Make.weld(body, r, C(0, r.Size.Y / 2, 0))
	end
	local skin, cap = rgb(236, 224, 214), rgb(110, 116, 176)
	Make.part(body, "ball", V(4.6, 4.2, 4.4), C(0, 12.2, -0.3), skin, FABRIC)
	Make.part(body, "ball", V(4.9, 2.4, 4.8), C(0, 13.7, 0.1), cap, FABRIC)
	Make.part(body, "ball", V(3.2, 2.6, 3.2), C(0.4, 14.9, 0.6) * A(0.3, 0, -0.3), cap, FABRIC)
	Make.part(body, "ball", V(1.9, 2.8, 1.9), C(1.6, 15.2, 1.7) * A(0.9, 0, -0.9), cap, FABRIC)
	Make.part(body, "ball", V(1.3, 1.3, 1.3), C(2.7, 14.2, 2.4), rgb(244, 236, 220), FABRIC)
	for _, s in { -1, 1 } do
		-- eyes shut, a little smile: it means well
		for k = -1, 1 do
			Make.part(
				body,
				"block",
				V(0.34, 0.12, 0.12),
				C(s * 0.95 + k * 0.3, 12.35 - (1 - math.abs(k)) * 0.12, -2.42) * A(0, 0, k * 0.5),
				rgb(70, 56, 70)
			)
		end
		Make.part(body, "ball", V(0.7, 0.45, 0.2), C(s * 1.35, 11.7, -2.25), rgb(232, 176, 168), FABRIC)
	end
	for k = -2, 2 do
		Make.part(
			body,
			"block",
			V(0.3, 0.1, 0.1),
			C(k * 0.24, 11.15 + k * k * 0.05, -2.32) * A(0, 0, k * 0.3),
			rgb(120, 70, 80)
		)
	end
	local function arm(): Model
		local m = Make.figure("Arm")
		Make.part(m, "ball", V(2.4, 2.4, 5.2), C(0, 0, -2), rgb(166, 172, 214), FABRIC)
		Make.part(m, "ball", V(2, 2, 4), C(0, 0, -5), rgb(166, 172, 214), FABRIC)
		Make.part(m, "ball", V(2.3, 1.7, 2.6), C(0, 0, -7.3), skin, FABRIC)
		return m
	end
	return {
		x = 0,
		z = 0,
		yaw = 0,
		mode = 0,
		who = 0,
		alert = 0,
		hug = 0,
		thin = 0,
		from = {},
		to = {},
		t0 = 0,
		t1 = 0,
		body = body,
		left = arm(),
		right = arm(),
		at = CFrame.identity,
		seed = i * 1.7,
	}
end

function Tuckers.push(flat: { number })
	local n = (#flat - 1) // 5
	for i = 1, n do
		local o = (i - 1) * 5
		local k = Tuckers.list[i]
		local new = { flat[o + 2], flat[o + 3], flat[o + 4] }
		if not k then
			k = make(i)
			k.x, k.z, k.yaw = new[1], new[2], new[3]
			k.to = new
			k.t1 = flat[1] - 0.1
			Tuckers.list[i] = k
		end
		k.from = { k.x, k.z, k.yaw }
		k.t0 = flat[1]
		k.t1 = flat[1] + 0.16 -- drawn this much late, so there is always a next place to go to
		k.to = new
		k.mode, k.who = flat[o + 5], flat[o + 6]
	end
	for i = #Tuckers.list, n + 1, -1 do
		local k = Tuckers.list[i]
		k.body:Destroy()
		k.left:Destroy()
		k.right:Destroy()
		table.remove(Tuckers.list, i)
	end
end

function Tuckers.clear()
	Tuckers.push({ 0 })
end

function Tuckers.step(t: number, dt: number, origin: Vector3, parent: Instance)
	local ease = 1 - math.exp(-dt * 9)
	for _, k in Tuckers.list do
		if k.body.Parent ~= parent then
			k.body.Parent = parent
			k.left.Parent = parent
			k.right.Parent = parent
		end
		local to = k.to
		k.x += (to[1] - k.x) * ease
		k.z += (to[2] - k.z) * ease
		k.yaw += ((to[3] - k.yaw + math.pi) % (2 * math.pi) - math.pi) * ease
		k.alert += ((if k.mode == 1 then 1 else 0) - k.alert) * math.min(1, dt * 2.5)
		k.hug += ((if k.mode == 2 then 1 else 0) - k.hug) * math.min(1, dt * 5)
		local sway = math.sin(t * 1.5 + k.seed)
		local y = Ground.y(k.x, k.z, math.max(t, 0))
		-- bends over you, leans forward when it has heard you, dozes when it is dazed
		local lean = -0.05 - 0.1 * k.alert - 0.3 * k.hug + (if k.mode == 3 then 0.14 else 0)
		k.at = CFrame.new(origin + Vector3.new(k.x, y - 0.6 + math.abs(sway) * 0.35, k.z))
			* CFrame.Angles(0, k.yaw + math.pi, 0)
			* CFrame.Angles(lean, 0, sway * 0.045)
		Make.move(k.body, k.at)
		local up = -0.9 + 0.95 * k.alert + 0.35 * k.hug
		local swing = math.sin(t * 1.5 + k.seed + 1) * 0.12 * (1 - k.hug)
		local close = 0.28 * k.alert - 0.62 * k.hug
		Make.move(
			k.left,
			k.at * CFrame.new(-3, 8.6, -0.6) * CFrame.Angles(0, close, 0) * CFrame.Angles(up + swing, 0, 0)
		)
		Make.move(
			k.right,
			k.at * CFrame.new(3, 8.6, -0.6) * CFrame.Angles(0, -close, 0) * CFrame.Angles(up - swing, 0, 0)
		)
	end
end

function Tuckers.veil(eye: Vector3, you: Vector3?, dt: number, never: number?)
	for i, k in Tuckers.list do
		local want = 0
		if you and i ~= never then
			local way = (you - eye) * V(1, 0, 1)
			local rel = (k.at.Position - eye) * V(1, 0, 1)
			local along = rel:Dot(way.Unit)
			local side = (rel - way.Unit * along).Magnitude
			if side < 8.5 and along > -6 and along < way.Magnitude - 1 then
				want = 0.75
			end
		end
		local thin = k.thin + math.clamp(want - k.thin, -dt * 4, dt * 4)
		if math.abs(thin - k.thin) > 1e-3 then
			k.thin = thin
			for _, m in { k.body, k.left, k.right } do
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						p.LocalTransparencyModifier = thin
					end
				end
			end
		end
	end
end

function Tuckers.arms(i: number): CFrame?
	local k = Tuckers.list[i]
	return k and k.at * CFrame.new(0, 5.6, -5.4) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
end
function Tuckers.hands(i: number): CFrame?
	local k = Tuckers.list[i]
	return k and k.at * CFrame.new(0, 5, -6)
end

return Tuckers
