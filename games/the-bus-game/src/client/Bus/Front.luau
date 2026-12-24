--!strict
--!native
--[[ Front: what the driver sees over the windscreen. A night painted on the ceiling of the cab with stars and a moon cut from
tin, a few of them on threads; the carved board that carries the route strip; two sun flaps with things tucked under a strap.
  Front.new(parent, inside?) -> model      the stars on threads swing when `inside` is given (they join inside.hangs) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Parent.Inside.Art)

local Front = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local C = Art.colour
local TOP = 12.33
local GOLD = Color3.fromRGB(246, 196, 96)
local PALE = Color3.fromRGB(250, 226, 160)

local function ceiling(model: Model)
	local b = Mesh.new()
	local x0, x1, z0, z1 = -8.5, 8.5, -23.8, -12.1
	local ids = {}
	for i, q in { v2(x0, z0), v2(x1, z0), v2(x1, z1), v2(x0, z1) } do
		ids[i] = b:vert(v3(q.X, TOP, q.Y), Color3.new(1, 1, 1))
		b.u[ids[i]] = v2((q.X - x0) / (x1 - x0), (q.Y - z0) / (z1 - z0))
	end
	Carve.face(b, ids[1], ids[2], ids[3], ids[4], -Vector3.yAxis)
	local part = Art.set(b, model, "CabSky", { smooth = 20, dress = Art.night() })
	if part then
		part.CastShadow = false
	end
end

local function tin(model: Model)
	local b = Mesh.new()
	local down = ang(pi / 2, 0, 0) -- looks to the floor
	local rng = Random.new(7)
	local big = {
		v3(-6.9, 0, -14.4),
		v3(-4.4, 0, -13.4),
		v3(-1.6, 0, -14.6),
		v3(1.2, 0, -13.2),
		v3(3.6, 0, -15.2),
		v3(6.8, 0, -13.6),
		v3(5.6, 0, -18.4),
		v3(7.4, 0, -21),
		v3(-7.6, 0, -18.4),
	}
	for i, p in big do
		Art.star(b, cf(p.X, TOP - 0.06, p.Z) * down * ang(0, 0, i), 0.42 + (i % 3) * 0.1, 8, GOLD, 0.06, 0.42)
	end
	for i = 1, 46 do
		local p = v3(rng:NextNumber(-8.1, 8.1), 0, rng:NextNumber(-23, -12.7))
		Art.star(b, cf(p.X, TOP - 0.05, p.Z) * down * ang(0, 0, i), 0.1 + rng:NextNumber() * 0.1, 5, PALE, 0.04)
	end
	-- a dotted line from star to star
	for _, l in { { 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 5 }, { 5, 6 }, { 5, 7 }, { 7, 8 }, { 1, 9 } } do
		local from, to = big[l[1]], big[l[2]]
		local len = (to - from).Magnitude
		for k = 1, math.floor((len - 1.1) / 0.34) do
			local q = from + (to - from).Unit * (0.55 + k * 0.34)
			b:box(v3(0.05, 0.03, 0.17), 0.01, CFrame.lookAt(v3(q.X, TOP - 0.03, q.Z), v3(to.X, TOP - 0.03, to.Z)), GOLD)
		end
	end
	-- the moon, asleep
	local out = {}
	for i = 0, 16 do
		local a = -2.2 + i / 16 * 4.4
		table.insert(out, v2(cos(a) * 1.35, sin(a) * 1.35))
	end
	for i = 0, 12 do
		local a = 1.72 - i / 12 * 3.44
		table.insert(out, v2(cos(a) * 1.12 - 0.62, sin(a) * 1.1))
	end
	local moon = cf(0.2, TOP - 0.08, -18.3) * down * ang(0, 0, 0.5)
	b:extrude(out, 0.09, 0.03, moon, GOLD)
	b:tube(
		Mesh.curve({ moon * v3(0.72, 0.18, -0.06), moon * v3(0.86, 0.06, -0.07), moon * v3(1.02, 0.16, -0.06) }, 4),
		0.03,
		4,
		C.oak
	)
	b:blob(v3(0.24, 0.16, 0.05), 1, moon * cf(0.92, -0.2, -0.05), C.rose)
	-- a rope of twisted gold around the picture, brass nails
	local function rope(from: Vector3, to: Vector3)
		local n = math.floor((to - from).Magnitude / 0.3)
		for i = 0, n - 1 do
			local p = from + (to - from) * ((i + 0.5) / n)
			b:lathe(
				{ v2(0.09, -0.17), v2(0.15, 0), v2(0.09, 0.17) },
				6,
				CFrame.lookAt(p, to) * ang(pi / 2 + 0.55, 0, 0),
				if i % 2 == 0 then C.brass else C.old
			)
		end
	end
	rope(v3(-8.45, TOP - 0.1, -12.1), v3(8.45, TOP - 0.1, -12.1))
	rope(v3(-8.45, TOP - 0.1, -23.6), v3(-8.45, TOP - 0.1, -12.1))
	rope(v3(8.45, TOP - 0.1, -23.6), v3(8.45, TOP - 0.1, -12.1))
	b:shade({ low = 0.96, high = 1.04, under = 0.04, grain = 0.05 })
	local p = Art.set(b, model, "CabStars", { smooth = 25 })
	if p then
		p.CastShadow = false
	end
end

-- Stars on threads. Behind the driver's head and at the sides, never between eyes, mirror and road.
local function threads(model: Model): { any }
	local list = {}
	local b = Mesh.new()
	b:tube({ v3(0, 0, 0), v3(0, -1, 0) }, 0.012, 3, PALE)
	Art.star(b, cf(0, -1.2, 0), 0.26, 5, GOLD, 0.07)
	local one = b:build({ smooth = 25, name = "HangingStar" })
	if one then
		for i, q in
			{
				v3(4.6, 1.1, -13.4),
				v3(6.2, 1.6, -18.9),
				v3(3.2, 0.7, -14.2),
				v3(7.3, 1, -14.6),
				v3(-7.9, 1.2, -15.6),
				v3(5.4, 0.8, -16.6),
			}
		do
			local home = cf(q.X, TOP, q.Z) * ang(0, i * 1.9, 0)
			local part = Mesh.place(one, home, model, q.Y)
			table.insert(list, {
				part = part,
				home = home,
				off = cf((one:GetAttribute("Offset") :: Vector3) * q.Y),
				phase = i * 1.9,
				loose = 1.4,
			})
		end
	end
	return list
end

local function board(model: Model)
	local at: CFrame = BusPlan.ROUTE * ang(0, pi, 0) -- looks to the back
	local w, h = BusPlan.ROUTE_SIZE.X, BusPlan.ROUTE_SIZE.Y
	local b = Mesh.new()
	b:box(v3(w + 0.9, h + 0.6, 0.16), 0.06, at * cf(0, 0, 0.22), C.oak)
	local path = {}
	for i, q in Carve.rounded(-w / 2 - 0.12, w / 2 + 0.12, -h / 2 - 0.1, h / 2 + 0.1, 0.22, 4) do
		local d = v3(math.sign(q.X), math.sign(q.Y), 0).Unit
		path[i] = { p = at * v3(q.X, q.Y, 0.1), u = at:VectorToWorldSpace(d), v = at.LookVector }
	end
	Carve.sweep(b, path, Carve.bar(-0.05, 0.22, -0.1, 0.2, 0.05), C.honey, true)
	-- scrolls at both ends and a small sun in the middle
	for s = -1, 1, 2 do
		local curl = {}
		for i = 0, 20 do
			local t = i / 20
			local a = t * 7.4
			local r = 0.52 * (1 - t * 0.8)
			curl[i + 1] = at * v3(s * (w / 2 + 0.62 + cos(a) * r), -0.3 + sin(a) * r, 0.06)
		end
		b:tube(curl, function(t)
			return 0.13 - t * 0.05
		end, 7, C.honey)
		b:blob(Vector3.one * 0.2, 1, cf(curl[21]), C.brass)
	end
	Art.star(b, at * cf(0, h / 2 + 0.2, -0.02), 0.34, 10, C.brass, 0.1, 0.7)
	b:shade({ low = 0.84, high = 1.06, under = 0.2, grain = 0.08 })
	Art.set(b, model, "RouteBoard", { smooth = 45, material = Enum.Material.Wood })
end

-- a padded flap over the windscreen, tilted up out of the way
local function flap(b: Mesh.Builder, at: CFrame, wide: number, col: Color3)
	Carve.cushion(b, v3(wide, 0.18, 1.1), at, col, 7, 24)
	for _, z in { -0.42, 0.42 } do
		Carve.stitches(
			b,
			at * v3(-wide / 2 + 0.2, -0.09, z),
			at * v3(wide / 2 - 0.2, -0.09, z),
			-at.UpVector,
			C.cream,
			0.045,
			0.24
		)
	end
	b:box(v3(0.14, 0.22, 1.12), 0.05, at * cf(-wide * 0.18, -0.01, 0), C.oak)
	b:box(v3(0.14, 0.22, 1.12), 0.05, at * cf(wide * 0.3, -0.01, 0), C.oak)
	b:box(v3(0.72, 0.03, 0.5), 0.01, at * cf(-wide * 0.17, -0.13, 0.06) * ang(0, 0.2, 0), C.cream)
	b:box(v3(0.56, 0.03, 0.34), 0.01, at * cf(-wide * 0.17, -0.15, 0.04) * ang(0, 0.2, 0), C.petrol)
	b:box(v3(0.36, 0.03, 0.8), 0.01, at * cf(wide * 0.27, -0.13, 0.02) * ang(0, -0.24, 0), C.rose)
	b:box(v3(0.36, 0.03, 0.8), 0.01, at * cf(wide * 0.36, -0.14, 0.1) * ang(0, 0.12, 0), C.mustard)
	for s = -1, 1, 2 do
		b:tube({ at * v3(s * wide * 0.4, 0.05, -0.5), at * v3(s * wide * 0.4, 0.5, -0.9) }, 0.06, 6, C.brass)
	end
end

function Front.new(parent: Instance, inside: any?): Model
	local model = Instance.new("Model")
	model.Name = "Front"
	model.Parent = parent
	local left = 4
	local function job(fn: () -> ())
		task.spawn(function()
			local ok, err = pcall(fn)
			if not ok then
				warn("[Front] " .. tostring(err))
			end
			left -= 1
		end)
	end
	job(function()
		ceiling(model)
	end)
	job(function()
		tin(model)
	end)
	job(function()
		local list = threads(model)
		if inside then
			for _, h in list do
				table.insert(inside.hangs, h)
			end
		end
	end)
	job(function()
		board(model)
		local b = Mesh.new()
		flap(b, cf(-7.1, 9.25, -22.4) * ang(0.55, 0.12, 0), 2.6, C.teal)
		flap(b, cf(5.2, 9.3, -22.5) * ang(0.5, -0.08, 0), 3.2, C.coral)
		b:shade({ low = 0.86, high = 1.05, under = 0.12, grain = 0.08 })
		Art.set(b, model, "SunFlaps", { smooth = 45, uv = 1.5, dress = Art.weave() })
	end)
	while left > 0 do
		task.wait()
	end
	return model
end

-- the old shell calls this with its skin; the new front does not fit it
function Front.build(_: any, _: Model) end

return Front
