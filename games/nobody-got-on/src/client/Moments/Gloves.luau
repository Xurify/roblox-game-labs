--!strict
--!native
--[[ Gloves: two knitted gloves on the wheel while I drive, so that sitting down means something. They come up from below, take
hold of the rim and turn with it. Only on my own screen.
  Gloves.load()        Gloves.hold(on)        Gloves.step(bus, dt) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = script.Parent.Parent.Road.Kit
local Glide = require(ReplicatedStorage.Shared.Sim.Glide)
local Mesh = require(Kit.Mesh)

local Gloves = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos

local RIM = 1.25
local RED, CREAM, COAT, BRASS = c(196, 66, 54), c(240, 222, 186), c(40, 66, 98), c(222, 168, 78)

-- One hand (s = 1 the right, -1 the left) on a rim that runs along X through 0,0,0. The driver sits at +Z, the arm comes from +Z and below.
local function hand(s: number): MeshPart?
	local b = Mesh.new()
	-- four fingers around the rim
	for i = 0, 3 do
		local x = s * (i - 1.5) * 0.155
		local r = 0.17 - math.abs(i - 1.4) * 0.012
		local pts = {}
		for k = 0, 6 do
			local a = -0.5 + k / 6 * 3.5
			pts[k + 1] = v3(x + sin(a) * 0.01, sin(a) * r, cos(a) * r * 1.05)
		end
		b:tube(pts, 0.088, 8, if i % 2 == 0 then RED else c(206, 76, 60))
		b:blob(v3(0.17, 0.17, 0.17), 2, cf(pts[7]), RED)
	end
	-- the back of the hand, the thumb along the rim
	b:blob(v3(0.7, 0.36, 0.6), 3, cf(0, 0.1, 0.27) * ang(0.5, 0, 0), RED)
	b:tube({ v3(-0.28 * s, 0.02, 0.36), v3(-0.42 * s, 0.14, 0.2), v3(-0.5 * s, 0.17, 0.03) }, 0.095, 8, RED)
	b:blob(v3(0.19, 0.19, 0.19), 2, cf(-0.5 * s, 0.17, 0.03), RED)
	-- a snowflake is too much: two cream rows of knitting
	for k = 0, 1 do
		for i = 0, 4 do
			local x = (i - 2) * 0.115
			b:box(
				v3(0.055, 0.03, 0.07),
				0.01,
				cf(x, 0.275 - k * 0.03 - math.abs(i - 2) * 0.012, 0.24 + k * 0.12) * ang(0.42, 0, 0),
				CREAM
			)
		end
	end
	-- cuff and sleeve
	local arm = cf(0, -0.06, 0.5) * ang(pi / 2 + 0.45, 0, 0)
	b:lathe({ v2(0.24, -0.04), v2(0.31, 0.02), v2(0.32, 0.2), v2(0.27, 0.27) }, 16, arm, CREAM)
	for i = 0, 11 do
		local a = i / 12 * 2 * pi
		b:box(
			v3(0.05, 0.22, 0.03),
			0.01,
			arm * cf(cos(a) * 0.32, 0.1, sin(a) * 0.32) * ang(0, -a + pi / 2, 0),
			c(214, 190, 150)
		)
	end
	b:lathe({ v2(0.36, 0.2), v2(0.42, 0.28), v2(0.46, 1.1), v2(0.56, 3), v2(0.3, 3) }, 18, arm, COAT)
	b:lathe({ v2(0.435, 0.34), v2(0.45, 0.4), v2(0.45, 0.46), v2(0.44, 0.5) }, 18, arm, BRASS)
	b:shade({ low = 0.72, high = 1.06, under = 0.3, grain = 0.14 })
	return b:build({ smooth = 60, name = "Glove", material = Enum.Material.Fabric })
end

local hands: { { part: MeshPart, side: number } } = {}
local model: Model? = nil
local x, v, to = 0, 0, 0

function Gloves.load()
	if model then
		return
	end
	local m = Instance.new("Model")
	m.Name = "Gloves"
	model = m
	for side = -1, 1, 2 do
		local p = hand(side)
		if p then
			p.Anchored = true
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
			p.CastShadow = false
			p.Parent = m
			table.insert(hands, { part = p, side = side })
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
	local dx, dv = Glide.settle(x - to, v, Glide.rate(if to > 0.5 then 0.42 else 0.3), dt)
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
	for _, h in hands do
		-- ten to two; they give a little with the wheel
		local a = h.side * 0.98 - turn
		local rim = home * ang(0, 0, -a) * cf(0, RIM, 0) * ang(0, 0, h.side * 0.12)
		local late = 1 - x
		local at = rim * cf(h.side * late * 0.5, -late * 2.6, late * 1.7) * ang(late * 0.7, 0, 0)
		h.part.CFrame = at * cf(h.part:GetAttribute("Offset") :: Vector3)
	end
end

return Gloves
