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
local Sound = require(script.Parent.Parent.Sound)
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
	step: number, -- how far through her walk
	pace: number,
	tail: { Model },
	knots: { Vector3 },
	was: { Vector3 },
	at: CFrame,
	seed: number,
}
Tuckers.list = {} :: { One }

local rgb, V, C, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, sqrt, abs = math.pi, math.sin, math.cos, math.sqrt, math.abs
Tuckers.HIGH = 21
local BACK = 3.6 -- her hands are where the rules say she is, she herself comes behind them
local SHOULDER = V(5.1, 13.4, -1.4)
local REACH = 10.6

-- sewn from the darkest cloth there is; only face, hands and shawl are pale
local GOWN = { rgb(74, 58, 132), rgb(110, 62, 126), rgb(48, 74, 138), rgb(52, 98, 120), rgb(92, 78, 168) }
local FACE, CREAM, BERRY, LILAC = rgb(255, 222, 200), rgb(255, 240, 216), rgb(196, 84, 104), rgb(126, 72, 132)
local NIGHT, STRAW = rgb(58, 84, 156), rgb(240, 186, 98) -- her cap

-- how wide she is at each height, and how far she bends forward there
local BODY = {
	{ 0, 8.9, 8.6, 1.2 },
	{ 0.7, 8.7, 8.4, 1.2 },
	{ 2.4, 7.8, 7.5, 1.0 },
	{ 5, 7.0, 6.7, 0.7 },
	{ 8, 6.7, 6.2, 0.2 },
	{ 11, 6.4, 5.7, -0.5 },
	{ 13.4, 5.7, 5.0, -1.3 },
	{ 15.4, 4.4, 3.9, -2.1 },
	{ 16.9, 2.7, 2.6, -2.7 },
	{ 17.8, 1.0, 1.0, -3.0 },
}
local function body(y: number, a: number, out: number): Vector3
	local i = 1
	while i < #BODY - 1 and y > BODY[i + 1][1] do
		i += 1
	end
	local p, q = BODY[i], BODY[i + 1]
	local k = math.clamp((y - p[1]) / (q[1] - p[1]), 0, 1)
	k = k * k * (3 - 2 * k) * 0.4 + k * 0.6
	local rx, rz, cz = p[2] + (q[2] - p[2]) * k, p[3] + (q[3] - p[3]) * k, p[4] + (q[4] - p[4]) * k
	-- falls in heavy folds, more of them towards the hem
	local loose = math.clamp(1 - y / 13, 0, 1) ^ 1.3
	local f = 1 + loose * (0.075 * cos(a * 10 + 0.4) + 0.04 * sin(a * 6 + 1) + 0.025 * sin(a * 17))
	return V(cos(a) * (rx * f + out), y, sin(a) * (rz * f + out) + cz)
end

function Tuckers.prepare()
	Make.shape("gown", "quilt", function(b)
		-- 10 patches round, 3 rows
		local round, rows, n = 10, 3, 4
		for row = 0, rows - 1 do
			for s = 0, round - 1 do
				local tint = GOWN[(s * 2 + row * 3) % #GOWN + 1]
				local stuff = (s * 3 + row * 2 + 1) % 5
				for cz = 0, n - 1 do
					for cx = 0, n - 1 do
						local cell = Cloth.cell(stuff, (s + row) % 4 == 0, cx, 3 - cz, nil, 2)
						for k = 0, 1 do -- twice as fine as the pieces of the picture
							for l = 0, 1 do
								local ids = {}
								for m = 0, 3 do
									local dx, dz = (k + m % 2) / 2, (l + m // 2) / 2
									local up = (row + (cz + dz) / n) / rows
									local round1 = (s + (cx + dx) / n) / round
									local puff = 0.24 * sqrt(abs(sin(up * rows * pi) * sin(round1 * round * pi)))
									local id = b:vert(body(up * 11.6, -round1 * 2 * pi, puff), tint)
									b.u[id] = cell(dx, 1 - dz)
									ids[m + 1] = id
								end
								b:tri(ids[1], ids[2], ids[4])
								b:tri(ids[1], ids[4], ids[3])
							end
						end
					end
				end
			end
		end
		-- a rolled hem
		local hem = {}
		for i = 0, 80 do
			hem[i + 1] = body(0.25, i / 80 * 2 * pi, 0.1)
		end
		local from = #b.p
		b:tube(hem, 0.42, 7, BERRY)
		Make.cord(b, from, 7)
	end, 80)
	Make.shape("shawl", "knit", function(b)
		local cols, rows = 60, 14
		local ids = {}
		local function low(a: number): number -- hangs lower at the back and in a point at the front
			return 9.9 - 1.5 * math.max(0, sin(a)) ^ 2 - 2.6 * math.max(0, -sin(a)) ^ 5
		end
		for r = 0, rows do
			ids[r] = {}
			for c = 0, cols do
				local a = -c / cols * 2 * pi
				local k = r / rows
				local y = low(a) + (17.5 - low(a)) * k
				local tint = if r < 1 then CREAM elseif r == 2 or r == 4 then BERRY else LILAC
				local id = b:vert(body(y, a, 0.52 - 0.2 * k + 0.12 * sin(a * 9) * (1 - k)), tint)
				b.u[id] = Vector2.new(c / cols * 9, (y - 6) / 4)
				ids[r][c] = id
			end
		end
		for r = 0, rows - 1 do
			for c = 0, cols - 1 do
				b:quad(ids[r][c], ids[r][c + 1], ids[r + 1][c + 1], ids[r + 1][c])
			end
		end
		for i = 0, 53 do
			local a = i / 54 * 2 * pi
			local y = low(a)
			local out = 0.5 + 0.12 * sin(a * 9)
			b:tube(
				{ body(y + 0.2, a, out), body(y - 0.6, a, out + 0.25), body(y - 1.5 - (i % 3) * 0.16, a, out + 0.12) },
				function(t)
					return 0.17 + 0.05 * t
				end,
				5,
				if i % 2 == 0 then CREAM else rgb(236, 216, 226)
			)
		end
	end, 80, 1)
	Make.shape("tuckface", "felt", function(b)
		b:blob(V(6.9, 6.2, 6.2), 3, nil, FACE, function(d)
			return 1 + 0.05 * math.max(0, -d.Y) * (1 - abs(d.X)) -- a soft chin
		end)
		b:blob(V(1.05, 0.85, 0.85), 2, C(0, -0.35, -3.2), rgb(255, 190, 172))
		local ink = rgb(84, 52, 84)
		for _, s in { -1, 1 } do
			b:blob(V(1.7, 1.15, 0.4), 2, C(s * 2.0, -0.95, -2.42) * A(0.14, s * -0.68, 0), rgb(255, 146, 134))
			-- heavy lids, sewn shut
			b:blob(V(1.75, 1.35, 0.6), 2, C(s * 1.42, 0.42, -2.62) * A(-0.08, s * -0.48, 0), rgb(255, 214, 190))
			local at = C(s * 1.46, 0.42, -2.86) * A(0, s * -0.5, 0)
			local lid = {}
			for i = 0, 12 do
				local w = pi * (1.06 + 0.88 * i / 12)
				table.insert(lid, at * V(cos(w) * 0.92, sin(w) * 0.56, abs(cos(w)) * 0.16))
			end
			b:tube(lid, 0.12, 6, ink)
			for i = 0, 4 do
				local p = lid[2 + i * 2 + (if i > 2 then 1 else 0)]
				local way = (p - at.Position) * V(1, 1, 0)
				b:tube(
					{ p, p + way.Unit * 0.3 + V(0, -0.1, -0.12), p + way.Unit * 0.52 + V(0, -0.06, -0.2) },
					0.065,
					5,
					ink
				)
			end
			b:tube(
				{ V(s * 0.85, 1.62, -2.74), V(s * 1.5, 1.86, -2.5), V(s * 2.15, 1.52, -2.12) },
				0.13,
				6,
				rgb(206, 150, 142)
			)
		end
		local smile = {}
		for i = 0, 12 do
			local w = pi * (1.2 + 0.6 * i / 12)
			table.insert(smile, V(cos(w) * 1.5, -1.0 + sin(w) * 0.72, -2.94 + abs(cos(w)) * 0.42))
		end
		b:tube(smile, 0.1, 6, rgb(176, 72, 88))
		for _, s in { -1, 1 } do
			local p = smile[if s < 0 then 1 else 13]
			b:tube({ p + V(s * 0.05, 0.22, 0.02), p + V(0, -0.2, 0) }, 0.08, 5, rgb(176, 72, 88))
		end
		-- grey curls under the cap
		for i = 0, 8 do
			local w = pi * (0.02 + 0.96 * i / 8)
			b:blob(V(1.25, 1.1, 1.1), 1, C(cos(w) * 3.0, 1.75 + sin(w) * 0.35, -sin(w) * 2.35), rgb(222, 214, 240))
		end
	end, 80, 3)
	Make.shape("tuckcap", "knit", function(b)
		local path = Mesh.curve({ V(0, 0.9, 0), V(0, 2.2, 0.15), V(0, 3.4, 0.8), V(0, 4.1, 2.0), V(0, 4.0, 3.2) }, 6)
		local tones = {}
		for i = 1, #path do
			table.insert(tones, if i % 6 < 3 then NIGHT else rgb(150, 176, 236))
		end
		b:tube(path, function(t)
			return 3.55 * (1 - t) ^ 0.7 * (1 - 0.35 * t) + 1.25 * t
		end, 26, tones)
		local rim = {}
		for i = 0, 44 do
			local a = i / 44 * 2 * pi
			table.insert(rim, V(cos(a) * 3.42, 1.35 + sin(a) * 0.3, sin(a) * 3.2))
		end
		b:tube(rim, 0.66, 10, CREAM)
	end, 80, 2.4)
	-- the tail of the cap, a piece at a time: it drags behind her over the hills
	Make.shape("captail", "knit", function(b)
		b:tube({ V(0, 0, 1.75), V(0, 0, 0.9), V(0, 0, 0), V(0, 0, -0.9), V(0, 0, -1.75) }, function(t)
			return 1.06 + 0.12 * sin(t * pi)
		end, 16, { NIGHT, NIGHT, rgb(150, 176, 236), rgb(150, 176, 236), rgb(150, 176, 236) })
	end, 80, 2.4)
	Make.shape("pompom", "felt", function(b)
		for i = 0, 46 do
			local y = 1 - (i + 0.5) / 47 * 2
			local r, a = sqrt(1 - y * y), i * 2.39996
			local d = V(cos(a) * r, y, sin(a) * r)
			b:tube({ d * 0.7, d * 1.5, d * (1.95 + 0.2 * sin(i * 5)) }, function(t)
				return 0.36 - 0.14 * t
			end, 5, if i % 3 == 0 then rgb(255, 236, 226) else rgb(255, 255, 255))
		end
	end, 80, 3)
	Make.shape("sleeve", "knit", function(b)
		local rings, tones = {}, {}
		for i = 0, 18 do
			local k = i / 18
			local r = 2.15 - 0.45 * sin(k * pi) + k ^ 3 * 0.75 + 0.07 * sin(k * 40)
			table.insert(rings, Mesh.ring(C(0, -sin(k * pi) * 0.5, 1.0 - k * (REACH - 1.2)), r * 1.85, r * 2.05, 20))
			table.insert(tones, if k > 0.86 then CREAM elseif k > 0.72 and k < 0.8 then BERRY else rgb(104, 82, 164))
		end
		b:loft(rings, tones)
	end, 80, 3.4)
	-- mittens as big as beds
	Make.shape("mitten", "knit", function(b)
		local ink = rgb(206, 150, 140)
		b:blob(V(4.7, 2.7, 6.2), 3, C(0, -0.35, -REACH - 1.5) * A(0.12, 0, 0), FACE, function(d)
			return 1 + 0.1 * math.max(0, -d.Z)
		end)
		for i = -1, 1 do -- the fingers are only sewn in
			local line = {}
			for k = 0, 8 do
				local z = -REACH - 2.3 - k * 0.3
				table.insert(line, V(i * 1.12, 1.0 - k * k * 0.024 - abs(i) * 0.14, z))
			end
			Make.dashes(b, line, ink, 0.09, 0.42, 0.2)
		end
		b:blob(V(1.7, 1.7, 3.2), 2, C(2.2, 0.35, -REACH - 0.7) * A(0.3, 0.55, 0), FACE)
	end, 80, 3.2)
	Make.shape("mitten2", "knit", function(b)
		local ink = rgb(206, 150, 140)
		b:blob(V(4.7, 2.7, 6.2), 3, C(0, -0.35, -REACH - 1.5) * A(0.12, 0, 0), FACE, function(d)
			return 1 + 0.1 * math.max(0, -d.Z)
		end)
		for i = -1, 1 do
			local line = {}
			for k = 0, 8 do
				local z = -REACH - 2.3 - k * 0.3
				table.insert(line, V(i * 1.12, 1.0 - k * k * 0.024 - abs(i) * 0.14, z))
			end
			Make.dashes(b, line, ink, 0.09, 0.42, 0.2)
		end
		b:blob(V(1.7, 1.7, 3.2), 2, C(-2.2, 0.35, -REACH - 0.7) * A(0.3, -0.55, 0), FACE)
	end, 80, 3.2)
	-- the blanket she brings: a small quilt of pale squares
	Make.shape("throw", "quilt", function(b)
		local tints = { CREAM, rgb(244, 170, 160), rgb(190, 206, 255), rgb(255, 226, 190) }
		local wide, rows, n = 4, 3, 4
		local W, H = 12.4, 9.2
		for j = 0, rows - 1 do
			for i = 0, wide - 1 do
				local tint = tints[(i + j * 3) % #tints + 1]
				for cz = 0, n - 1 do
					for cx = 0, n - 1 do
						local cell = Cloth.cell((i + j * 2) % 5, (i + j) % 3 == 1, cx, cz, nil, 2)
						local ids = {}
						for m = 0, 3 do
							local dx, dz = m % 2, m // 2
							local u, v = (i + (cx + dx) / n) / wide, (j + (cz + dz) / n) / rows
							local x = (u - 0.5) * W
							local fold = sin(x * 1.5) * (0.15 + v * 0.55) + sin(x * 0.62 + 1) * v * 0.6
							local sag = (1 - (2 * u - 1) ^ 2) * 1.3 * (1 - v * 0.6)
							local id = b:vert(V(x * (1 - 0.06 * v), -v * H - sag, fold), tint)
							b.u[id] = cell(dx, dz)
							ids[m + 1] = id
						end
						b:tri(ids[1], ids[3], ids[2])
						b:tri(ids[2], ids[3], ids[4])
					end
				end
			end
		end
	end, 80)
end

local LINKS = 6
local function make(i: number): One
	local gown = Make.figure("Tucker")
	Cloth.glows(Make.sew(gown, "gown"))
	Make.sew(gown, "shawl")
	local head = Make.figure("Head")
	Make.sew(head, "tuckface")
	Make.sew(head, "tuckcap")
	local function arm(hand: string): Model
		local m = Make.figure("Arm")
		Make.sew(m, "sleeve")
		Make.sew(m, hand)
		return m
	end
	local throw = Make.figure("Throw")
	local cloth = Make.sew(throw, "throw")
	if cloth then
		cloth.DoubleSided = true
	end
	local tail = {}
	for k = 1, LINKS + 1 do
		local m = Make.figure("Tail")
		if k > LINKS then
			local ball = Make.sew(m, "pompom")
			if ball then
				ball.Color = STRAW
			end
		else
			local s = 1.18 - 0.62 * k / LINKS
			Make.sew(m, "captail", nil, V(s, s, 1))
		end
		tail[k] = m
	end
	local left, right = arm("mitten"), arm("mitten2")
	local parts = { gown, head, left, right, throw }
	for _, m in tail do
		table.insert(parts, m)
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
		body = gown,
		head = head,
		left = left,
		right = right,
		throw = throw,
		tail = tail,
		knots = {},
		was = {},
		step = i * 1.3,
		pace = 0,
		parts = parts,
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

local LINK = 2.7
local function drag(k: One, from: Vector3, dt: number, origin: Vector3, t: number)
	-- a rope of wool: falls, is held by the piece before it, lies down on the hills
	local g = V(0, -38, 0) * dt * dt
	local slow = 0.9 ^ (dt * 60) -- the same on a fast and a slow computer
	for i = 1, LINKS + 1 do
		local p = k.knots[i]
		if not p or (p - from).Magnitude > 60 then
			p = from - V(0, i * LINK * 0.8, 0)
			k.knots[i], k.was[i] = p, p
		end
		local v = (p - k.was[i]) * slow
		k.was[i] = p
		k.knots[i] = p + v + g
	end
	local mid = k.at.Position
	for _ = 1, 3 do
		local prev = from
		for i = 1, LINKS + 1 do
			local p = k.knots[i]
			local far = p - prev
			if far.Magnitude > 0.01 then
				p = prev + far.Unit * LINK
			end
			-- it slides down her back, not through it
			local rel = (p - mid) * V(1, 0, 1)
			local high = p.Y - mid.Y
			local fat = 7.6 - math.clamp(high / 17, 0, 1) ^ 2 * 3.4 + 1
			if high < 16 and rel.Magnitude < fat and rel.Magnitude > 0.01 then
				p += rel.Unit * (fat - rel.Magnitude)
			end
			local low = origin.Y + Ground.y(p.X - origin.X, p.Z - origin.Z, t) + 0.7
			if p.Y < low then
				p = V(p.X, low, p.Z)
			end
			k.knots[i] = p
			prev = p
		end
	end
	local prev = from
	for i, m in k.tail do
		local p = k.knots[i]
		if i > LINKS then
			Make.move(m, CFrame.new(prev:Lerp(p, 0.4)))
		else
			Make.move(m, CFrame.lookAt(prev:Lerp(p, 0.5), p, V(0.1, 1, 0.1)))
		end
		prev = p
	end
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
		local ox, oz = k.x, k.z
		k.x += (to[1] - k.x) * ease
		k.z += (to[2] - k.z) * ease
		local turning = (to[3] - k.yaw + math.pi) % (2 * math.pi) - math.pi
		k.yaw += turning * ease
		k.turn += (math.clamp(turning * 1.6, -0.7, 0.7) - k.turn) * math.min(1, dt * 3)
		k.alert += ((if k.mode == 1 then 1 else 0) - k.alert) * math.min(1, dt * 2.5)
		k.hug += ((if k.mode == 2 then 1 else 0) - k.hug) * math.min(1, dt * 5)
		-- a step for every 6 studs she covers: heavy, from one side to the other
		local gone = sqrt((k.x - ox) ^ 2 + (k.z - oz) ^ 2)
		k.pace += (math.clamp(gone / math.max(dt, 1e-3) / 9, 0, 1.2) - k.pace) * math.min(1, dt * 4)
		local before = k.step // pi
		k.step += math.min(gone, 3) / 6 * pi
		if k.step // pi ~= before and k.pace > 0.2 then
			Sound.play("tread", V(k.x, Ground.y(k.x, k.z, t), k.z) + origin)
		end
		local lift = abs(sin(k.step)) ^ 0.8 * 0.7 * k.pace
		local roll = sin(k.step) * 0.075 * k.pace
		local breath = sin(t * 0.9 + k.seed)
		local y = Ground.y(k.x, k.z, math.max(t, 0))
		-- leans forward when she has heard you, bends over you, dozes when she is dazed
		local lean = -0.03
			- 0.13 * k.alert
			- 0.3 * k.hug
			+ (if k.mode == 3 then 0.12 else 0)
			+ sin(k.step * 2) * 0.02 * k.pace
		k.at = CFrame.new(origin + V(k.x, y - 0.8 + lift, k.z)) * A(0, k.yaw + pi, 0) * C(0, 0, BACK) * A(lean, 0, roll)
		Make.move(k.body, k.at * C(0, breath * 0.06, 0))
		-- the head follows a little late, and tilts when she listens
		local head = k.at
			* C(-roll * 6, 18.3 + breath * 0.12 - lift * 0.35, -3.9)
			* A(
				-0.12 - 0.34 * k.hug + 0.1 * k.alert + sin(k.step * 2 - 0.9) * 0.05 * k.pace,
				k.turn,
				-roll * 1.3 + 0.16 * (1 - k.alert) * sin(t * 0.4 + k.seed)
			)
		Make.move(k.head, head)
		drag(k, (head * C(0, 4.0, 3.6)).Position, math.min(dt, 1 / 30), origin, math.max(t, 0))
		-- the arms: low and close, then up and wide with the blanket open between them
		local up = -0.74 + 0.72 * k.alert + 0.18 * k.hug
		local wide = -0.02 + 0.13 * k.alert - 0.3 * k.hug
		for _, s in { -1, 1 } do
			local swing = sin(k.step + s * 0.6) * 0.07 * k.pace * (1 - k.hug) + breath * 0.02
			Make.move(
				if s < 0 then k.left else k.right,
				k.at * C(s * SHOULDER.X, SHOULDER.Y, SHOULDER.Z) * A(0, -s * wide, 0) * A(up + swing, 0, 0)
			)
		end
		local hand = k.at * C(0, SHOULDER.Y, SHOULDER.Z) * A(up + breath * 0.02, 0, 0) * C(0, -0.7, -REACH - 1.6)
		Make.move(
			k.throw,
			C(hand.Position)
				* k.at.Rotation
				* A(0.1 + sin(k.step * 2 + 1) * 0.08 * k.pace + 0.1 * k.alert - 0.4 * k.hug, 0, 0)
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
			if side < 10 and along > -8 and along < way.Magnitude - 1 then
				want = 0.75
			end
			local hand = (k.at * C(0, 9, -12)).Position - eye
			if hand.Magnitude < 11 or rel.Magnitude < (if never then 28 else 13) then -- the lens is in her wool, or she stands before the one who holds you
				want = 0.95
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
	return k and k.at * CFrame.new(0, 10.3, -12) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
end
function Tuckers.hands(i: number): CFrame?
	local k = Tuckers.list[i]
	return k and k.at * CFrame.new(0, 9, -12)
end

return Tuckers
