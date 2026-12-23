--!strict
--!native
--[[ Gloves: two knitted gloves on the wheel while I drive, so that sitting down means something. They come up from below, take
hold of the rim and turn with it. Only on my own screen.
  Gloves.load()        Gloves.hold(on)        Gloves.step(bus, dt) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = script.Parent.Parent.Road.Kit
local Glide = require(ReplicatedStorage.Shared.Sim.Glide)
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Paints = require(script.Parent.Parent.Bus.Paints)

local Gloves = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos

local RIM = 1.25
local WOOL = Enum.Material.Fabric
local RED, CREAM, COAT, BRASS = c(196, 66, 54), c(240, 222, 186), c(40, 66, 98), c(222, 168, 78)

local function knitted(p: MeshPart?): MeshPart?
	return Carve.dress(p, Paints.weave())
end

-- One hand (s = 1 the right, -1 the left) around a rim that runs along X through 0,0,0. Y points away from the hub, Z at the
-- driver. The wrist leaves it along the rim and a little towards the driver.
local WRIST = v3(0.52, -0.2, 0.42)
local function hand(s: number): MeshPart?
	local b = Mesh.new()
	-- four fingers around the rim, from behind over the top
	for i = 0, 3 do
		local x = s * (i - 1.7) * 0.16
		local r = 0.18 - math.abs(i - 1.4) * 0.012
		local pts = {}
		for k = 0, 7 do
			local a = 0.2 + k / 7 * 3.7
			pts[k + 1] = v3(x + sin(a) * 0.012, sin(a) * r, cos(a) * r * 1.05)
		end
		b:tube(pts, 0.093, 8, if i % 2 == 0 then RED else c(208, 78, 62))
		b:blob(v3(0.18, 0.18, 0.18), 2, cf(pts[8]), RED)
	end
	-- a thick mitten back from the knuckles to the wrist, the thumb lies along the rim
	local to = v3(WRIST.X * s, WRIST.Y, WRIST.Z)
	local back = cf(to * 0.3 + v3(0, 0.05, 0.08)) * ang(0.35, -0.62 * s, -0.18 * s)
	b:blob(v3(0.98, 0.62, 0.62), 4, back, RED)
	b:blob(v3(0.62, 0.56, 0.56), 3, cf(to * 0.86), RED)
	b:tube({ v3(0.06 * s, 0.08, 0.32), v3(-0.2 * s, 0.17, 0.29), v3(-0.42 * s, 0.2, 0.17) }, function(k)
		return 0.15 - k * 0.03
	end, 10, RED)
	b:blob(v3(0.25, 0.25, 0.25), 3, cf(-0.42 * s, 0.2, 0.17), RED)
	-- a knitted star of cream stitches on the back
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		local x, y = cos(a) * 0.15, sin(a) * 0.12
		local lift = math.sqrt(math.max(0, 1 - (x / 0.49) ^ 2 - (y / 0.31) ^ 2)) * 0.31
		b:box(v3(0.1, 0.035, 0.03), 0.01, back * cf(x, y, lift) * ang(0, 0, a), CREAM)
	end
	b:shade({ low = 0.82, high = 1.08, under = 0.2, grain = 0.12 })
	return knitted(b:build({ smooth = 60, name = "Glove", uv = 1.3, material = WOOL }))
end

-- The forearm, from the wrist along +Z to the elbow.
local function sleeve(): MeshPart?
	local b = Mesh.new()
	local arm = ang(pi / 2, 0, 0)
	b:lathe({ v2(0.2, -0.1), v2(0.27, -0.06), v2(0.285, 0.05), v2(0.28, 0.3), v2(0.24, 0.36) }, 18, arm, CREAM)
	for i = 0, 13 do
		local a = i / 14 * 2 * pi
		b:box(v3(0.045, 0.045, 0.32), 0.012, ang(0, 0, a) * cf(0, 0.28, 0.12), c(222, 198, 156))
	end
	b:lathe({ v2(0.3, 0.26), v2(0.36, 0.3), v2(0.385, 0.42), v2(0.42, 1.4), v2(0.5, 3.3), v2(0.3, 3.4) }, 20, arm, COAT)
	b:lathe({ v2(0.365, 0.4), v2(0.4, 0.44), v2(0.405, 0.52), v2(0.385, 0.57) }, 20, arm, BRASS)
	b:shade({ low = 0.8, high = 1.08, under = 0.24, grain = 0.14 })
	return knitted(b:build({ smooth = 60, name = "Sleeve", uv = 1.7, material = WOOL }))
end

local hands: { { part: MeshPart, sleeve: MeshPart, side: number, off: CFrame, offSleeve: CFrame } } = {}
local model: Model? = nil
local x, v, to = 0, 0, 0
-- and the small lamp over the seat goes on
local lamp = Instance.new("Part")
lamp.Name = "SeatLamp"
lamp.Anchored, lamp.CanCollide, lamp.CanTouch, lamp.CanQuery = true, false, false, false
lamp.Transparency, lamp.Size = 1, v3(0.2, 0.2, 0.2)
local glow = Instance.new("PointLight")
glow.Color, glow.Range, glow.Brightness, glow.Shadows = c(255, 190, 118), 7, 0, false
glow.Parent = lamp

local function still(p: MeshPart, m: Model): CFrame
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.CastShadow = false
	p.Parent = m
	return cf(p:GetAttribute("Offset") :: Vector3)
end

function Gloves.load()
	if model then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Gloves"
	model = m
	lamp.Parent = m
	for side = -1, 1, 2 do
		local p, q = hand(side), sleeve()
		if p and q then
			table.insert(hands, { part = p, sleeve = q, side = side, off = still(p, m), offSleeve = still(q, m) })
		end
	end
end

function Gloves.hold(on: boolean)
	to = if on then 1 else 0
end

function Gloves.step(bus: any, dt: number)
	local m = model
	local wheel = bus.inside and bus.inside.wheel
	if not m or not wheel then
		return
	end
	local dx, dv = Glide.settle(x - to, v, Glide.rate(if to > 0.5 then 0.5 else 0.3), dt)
	x, v = to + dx, dv
	if to == 0 and x < 0.01 then
		x, v = 0, 0
		if m.Parent then
			m.Parent = nil
		end
		return
	end
	if not m.Parent then
		m.Parent = workspace
	end
	local home: CFrame = wheel.home
	local turn = -(bus.steer :: number) * 0.8
	local late = 1 - x
	lamp.CFrame = cf(home.Position + v3(0.9, 3.6, 2.4))
	glow.Brightness = 0.85 * x
	for _, h in hands do
		-- ten to two. They come up from the lap, the left one a little earlier
		local a = h.side * 0.94 - turn
		local far = v3(h.side * 0.25, -2.3, 1.5) * late * (if h.side > 0 then 1.15 else 1)
		local rim = home * ang(0, 0, -a) * cf(0, RIM, 0) + far
		h.part.CFrame = rim * h.off
		local wrist = rim * v3(WRIST.X * h.side, WRIST.Y, WRIST.Z)
		local elbow = home.Position + v3(h.side * 2.15 + turn * 0.25, -1.75, 3.1) + far * 0.7
		h.sleeve.CFrame = CFrame.lookAt(wrist, wrist * 2 - elbow) * h.offSleeve
	end
end

return Gloves
