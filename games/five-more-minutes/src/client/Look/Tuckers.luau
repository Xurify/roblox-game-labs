--!strict
--[[ The ones who tuck in: huge, soft, slow. The server says where they are ten times a second; this makes one smooth walk of it.
  Tuckers.prepare()               makes the shapes, once (yields)
  Tuckers.push(flat)              Contract "tuckers"
  Tuckers.step(t, dt, origin, parent)       t = seconds since the dream began
  Tuckers.veil(eye, you, dt, never)   whoever stands between the camera and you gets thin, but not `never`; you = nil: nobody
  Tuckers.list[i]                 { x, z, yaw, mode, who, alert, near }   alert 0..1 = arms up, has heard somebody
  Tuckers.arms(i) -> CFrame?      where somebody in its arms lies
  Tuckers.hands(i) -> CFrame?     where a thing it carries hangs
  Tuckers.clear() ]]
local Look = script.Parent
local Ground = require(Look.Ground)
local Cloth = require(Look.Cloth)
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
	head: Model,
	left: Model,
	right: Model,
	throw: Model, -- the blanket between her hands
	parts: { Model },
	turn: number, -- the head comes round a little later than the rest
	at: CFrame,
	seed: number,
}
Tuckers.list = {} :: { One }

local rgb, V, C, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
Tuckers.HIGH = 15

-- she is made of the same quilt as the land, only of its darkest squares
local GOWN = { rgb(92, 78, 170), rgb(120, 84, 176), rgb(70, 84, 170), rgb(150, 92, 160), rgb(84, 104, 190) }
local FACE, CREAM, CORAL = rgb(255, 232, 214), rgb(255, 243, 222), rgb(240, 112, 88)

function Tuckers.prepare()
	Make.shape("gown", "quilt", function(b)
		-- 12 squares round, 5 rows high; the hem is wide and falls in folds
		local prof = {
			{ 0, 6.0 },
			{ 0.5, 5.9 },
			{ 1.4, 5.35 },
			{ 2.8, 4.85 },
			{ 4.4, 4.4 },
			{ 6.2, 3.85 },
			{ 7.8, 3.3 },
			{ 9.2, 2.6 },
			{ 10.2, 1.7 },
			{ 10.7, 0.7 },
		}
		local function at(row: number): (number, number)
			local x = row / 5 * (#prof - 1)
			local i = math.min(math.floor(x) + 1, #prof - 1)
			local k = x - (i - 1)
			local p, q = prof[i], prof[i + 1]
			return p[1] + (q[1] - p[1]) * k, p[2] + (q[2] - p[2]) * k
		end
		local n = 4
		for row = 0, 4 do
			for s = 0, 11 do
				local tint = GOWN[(s * 2 + row * 3) % #GOWN + 1]
				for cz = 0, n - 1 do
					for cx = 0, n - 1 do
						local cell = Cloth.cell((s + row * 2) % 5, (s + row) % 3 == 0, cx, 3 - cz)
						local ids = {}
						for k = 0, 3 do
							local dx, dz = k % 2, k // 2
							local up = row + (cz + dz) / n
							local a = -(s + (cx + dx) / n) / 12 * 2 * pi
							local y, r = at(up)
							local loose = (1 - up / 5) ^ 1.4
							r *= 1 + 0.075 * loose * cos(a * 12) + 0.03 * loose * sin(a * 5 + 1)
							local puff = 0.16 * math.sqrt(math.abs(sin(up * pi) * sin(a * 6)))
							local id = b:vert(V(cos(a) * (r + puff), y, sin(a) * (r + puff)), tint)
							b.u[id] = cell(dx, 1 - dz)
							ids[k + 1] = id
						end
						b:tri(ids[1], ids[2], ids[4])
						b:tri(ids[1], ids[4], ids[3])
					end
				end
			end
		end
	end, 80)
	Make.shape("apron", "linen", function(b)
		-- a cream front with a pocket, and a frill at the neck and the hem
		local rows = {}
		for i = 0, 10 do
			local k = i / 10
			local y = 1.2 + k * 7.6
			local r = 5.62 - k * 2.9 + sin(k * pi) * 0.42
			local wide = 0.62 - k * 0.12
			local row = {}
			for j = 0, 12 do
				local a = -pi / 2 + (j / 12 - 0.5) * 2 * wide
				table.insert(row, b:vert(V(cos(a) * (r + 0.12), y, sin(a) * (r + 0.12)), CREAM))
			end
			table.insert(rows, row)
		end
		for i = 1, #rows - 1 do
			for j = 1, 12 do
				b:quad(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1])
			end
		end
		for edge = 0, 1 do
			local frill = {}
			for i = 0, 60 do
				local a = i / 60 * 2 * pi
				local r = (if edge == 0 then 2.35 else 6.1) + 0.24 * cos(a * 15) * (if edge == 0 then 1 else 1.5)
				table.insert(frill, V(cos(a) * r, (if edge == 0 then 10.0 else 0.35) + 0.12 * sin(a * 15), sin(a) * r))
			end
			b:tube(frill, if edge == 0 then 0.42 else 0.34, 7, CREAM)
		end
	end, 80, 5)
	Make.shape("tuckface", "felt", function(b)
		b:blob(V(5, 4.7, 4.7), 3, nil, FACE)
		b:blob(V(0.8, 0.62, 0.6), 2, C(0, -0.25, -2.36), rgb(255, 206, 190))
		for _, s in { -1, 1 } do
			b:blob(V(1.15, 0.8, 0.3), 2, C(s * 1.42, -0.6, -1.78) * A(0.1, s * -0.66, 0), rgb(255, 160, 146))
			-- eyes sewn shut
			local lid = {}
			for i = 0, 10 do
				local a = pi * (1.1 + 0.8 * i / 10)
				table.insert(lid, C(s * 1.02, 0.28, -2.18) * A(0, s * -0.42, 0) * V(cos(a) * 0.56, sin(a) * 0.42, 0))
			end
			b:tube(lid, 0.085, 6, rgb(92, 62, 88))
			for i = 1, 4 do
				local p = lid[i * 2 + 1]
				b:tube({ p + V(0, 0.16, 0), p + V(0, -0.2, -0.04) }, 0.05, 5, rgb(92, 62, 88))
			end
			b:tube(
				{ V(s * 0.65, 0.98, -2.18), V(s * 1.1, 1.12, -2.02), V(s * 1.5, 0.98, -1.78) },
				0.07,
				5,
				rgb(196, 150, 140)
			)
			b:blob(V(0.7, 1, 0.5), 1, C(s * 2.4, 0, 0), rgb(255, 214, 196))
		end
		local smile = {}
		for i = 0, 10 do
			local a = pi * (1.18 + 0.64 * i / 10)
			table.insert(smile, V(cos(a) * 0.95, -0.62 + sin(a) * 0.5, -2.2 + math.abs(cos(a)) * 0.22))
		end
		b:tube(smile, 0.075, 6, rgb(190, 84, 92))
	end, 80, 3)
	Make.shape("tuckcap", "knit", function(b)
		local path = Mesh.curve({
			V(0, 0.75, 0.15),
			V(0, 1.9, 0.25),
			V(0.3, 3.0, 0.7),
			V(1.4, 3.7, 1.5),
			V(2.9, 3.0, 2.2),
			V(3.6, 1.2, 2.5),
		}, 7)
		local cols = {}
		for i = 1, #path do
			table.insert(cols, if i % 8 < 4 then CORAL else CREAM)
		end
		b:tube(path, function(t)
			return 2.62 * (1 - t) ^ 0.8 + 0.2
		end, 22, cols)
		local rim = {}
		for i = 0, 40 do
			local a = i / 40 * 2 * pi
			table.insert(rim, V(cos(a) * 2.5, 0.85 + sin(a) * 0.14, sin(a) * 2.42 + 0.1))
		end
		b:tube(rim, 0.5, 10, CREAM)
		b:blob(V(1.5, 1.5, 1.5), 2, C(3.65, 0.6, 2.55), CREAM, function(d)
			return 1 + 0.12 * math.noise(d.X * 5, d.Y * 5, d.Z * 5)
		end)
	end, 80, 2.2)
	Make.shape("sleeve", "linen", function(b)
		local rings, cols = {}, {}
		for i = 0, 10 do
			local k = i / 10
			local r = 1.05 + k ^ 1.6 * 0.95 + sin(k * 14) * 0.05
			table.insert(rings, Mesh.ring(C(0, -k * k * 0.7, 0.4 - k * 6.4), r * 1.8, r * 2.1, 18))
			table.insert(cols, if k > 0.82 then CREAM else rgb(120, 96, 186):Lerp(rgb(92, 84, 176), k))
		end
		b:loft(rings, cols)
	end, 80, 4)
	Make.shape("mitten", "felt", function(b)
		b:blob(V(2.3, 1.7, 2.9), 2, C(0, -0.7, -7), FACE)
		b:blob(V(0.9, 0.9, 1.7), 2, C(0, 0.25, -6.6) * A(0.5, 0, 0), FACE)
	end, 80, 3)
	-- the blanket she brings
	Make.shape("throw", "linen", function(b)
		b:sheet(7.4, 6, 26, 8, function(x, z)
			local k = z / 6 + 0.5
			local fold = sin(x * 2.6) * (0.16 + k * 0.32) + sin(x * 0.85) * k * 0.4
			local sag = (1 - (x / 3.7) ^ 2) * 0.7 * (1 - k)
			return fold, if k > 0.9 or k < 0.08 then CREAM else CORAL:Lerp(rgb(214, 84, 96), k * 0.6 + sag * 0.1)
		end, A(-pi / 2, 0, 0), true)
	end, 80, 4)
end

local function make(i: number): One
	local body = Make.figure("Tucker")
	Cloth.glows(Make.sew(body, "gown"))
	Make.sew(body, "apron")
	local head = Make.figure("Head")
	Make.sew(head, "tuckface")
	Make.sew(head, "tuckcap")
	local function arm(): Model
		local m = Make.figure("Arm")
		Make.sew(m, "sleeve")
		Make.sew(m, "mitten")
		return m
	end
	local throw = Make.figure("Throw")
	local cloth = Make.sew(throw, "throw")
	if cloth then
		cloth.DoubleSided = true
	end
	local left, right = arm(), arm()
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
		head = head,
		left = left,
		right = right,
		throw = throw,
		parts = { body, head, left, right, throw },
		at = CFrame.identity,
		turn = 0,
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
		for _, m in k.parts do
			m:Destroy()
		end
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
			for _, m in k.parts do
				m.Parent = parent
			end
		end
		local to = k.to
		k.x += (to[1] - k.x) * ease
		k.z += (to[2] - k.z) * ease
		local turning = (to[3] - k.yaw + math.pi) % (2 * math.pi) - math.pi
		k.yaw += turning * ease
		k.turn += (math.clamp(turning * 1.6, -0.7, 0.7) - k.turn) * math.min(1, dt * 3)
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
		-- the head nods after the steps, and tilts when it listens
		Make.move(
			k.head,
			k.at
				* CFrame.new(0, 12.1 + math.abs(sin(t * 1.5 + k.seed + 0.5)) * 0.12, -0.35)
				* CFrame.Angles(
					-0.1 - 0.3 * k.hug + 0.12 * k.alert,
					k.turn,
					sin(t * 0.75 + k.seed) * 0.09 + 0.16 * (1 - k.alert)
				)
		)
		local up = -0.62 + 0.72 * k.alert + 0.3 * k.hug
		local swing = math.sin(t * 1.5 + k.seed + 1) * 0.12 * (1 - k.hug)
		local close = 0.12 - 0.05 * k.alert - 0.62 * k.hug
		Make.move(
			k.left,
			k.at * CFrame.new(-2.7, 9.1, -0.5) * CFrame.Angles(0, close, 0) * CFrame.Angles(up + swing, 0, 0)
		)
		Make.move(
			k.right,
			k.at * CFrame.new(2.7, 9.1, -0.5) * CFrame.Angles(0, -close, 0) * CFrame.Angles(up + swing, 0, 0)
		)
		-- the blanket hangs from both hands
		local hand = k.at * CFrame.new(0, 9.1, -0.5) * CFrame.Angles(up + swing, 0, 0) * CFrame.new(0, -0.9, -7.4)
		local lean2 = CFrame.new(hand.Position) * k.at.Rotation
		Make.move(
			k.throw,
			lean2
				* CFrame.Angles(0.12 + sin(t * 1.5 + k.seed) * 0.08 - 0.35 * k.hug, 0, 0)
				* CFrame.new(0, -2.9, 0.4 * k.hug)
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
			for _, m in k.parts do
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
