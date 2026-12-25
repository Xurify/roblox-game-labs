--!strict
--!native
--[[ Kerb: the small islands of light where kids wait in the storm. Each holds on to something else. The light on the road
shows the driver where to shave past.
  Kerb.new(parent, dist, n) -> { model, stand: () -> CFrame (where the kid's feet are now), done(), remove(), step(time) } ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local RoadFolder = script.Parent.Parent.Road
local Road = require(RoadFolder) :: any
local Carve = require(RoadFolder.Kit.Carve)
local Paint = require(RoadFolder.Kit.Paint)
local Homes = require(RoadFolder.Kit.Homes)

local Kerb = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi = math.pi
local WHITE = Color3.new(1, 1, 1)
local tone = Homes.tone
type B = Carve.Builder

local IRON, WOOD = c(74, 64, 84), c(176, 116, 78)

-- what a kid holds on to; its foot at 0,0,0, the street is toward -x
local function mailbox(): B
	local b = Mesh.new()
	b:tube({ v3(0, -0.4, 0), v3(0.3, 4.4, 0) }, 0.32, 7, WOOD)
	local at = cf(0.3, 4.9, 0) * ang(0, 0, -0.12)
	b:box(v3(2.8, 1.1, 1.7), 0.14, at, c(214, 78, 60))
	b:lathe({ v2(0.85, -1.4), v2(0.85, 1.4) }, 14, at * cf(0, 0.5, 0) * ang(0, 0, pi / 2), c(214, 78, 60))
	b:box(v3(0.1, 1.3, 0.24), 0.03, at * cf(0.6, 1.4, -0.92), c(250, 214, 110))
	b:box(v3(0.1, 0.5, 0.7), 0.03, at * cf(0.6, 2, -1.1), c(250, 214, 110))
	b:box(v3(0.5, 0.8, 1.2), 0.02, at * cf(-1.5, 0.3, 0.1) * ang(0.2, 0, 0.3), c(255, 240, 212))
	return b
end
local function stump(): B
	local b = Mesh.new()
	b:lathe(
		{ v2(2.5, -0.4), v2(1.8, 0.5), v2(1.6, 2.1), v2(1.65, 2.3), v2(0, 2.35) },
		14,
		nil,
		{ c(110, 74, 62), c(110, 74, 62), c(140, 96, 76), c(236, 196, 146), c(236, 196, 146) }
	)
	for i = 0, 4 do
		local a = i / 5 * pi * 2
		b:tube(
			{ v3(math.cos(a) * 1.4, 0.8, math.sin(a) * 1.4), v3(math.cos(a) * 3.2, -0.4, math.sin(a) * 3.2) },
			0.45,
			5,
			c(110, 74, 62)
		)
	end
	b:blob(v3(1.6, 1, 1.6), 2, cf(1.7, 1.1, 0.8), c(224, 90, 66))
	b:lathe({ v2(0.34, 0), v2(0.28, 1) }, 7, cf(1.7, 0, 0.8), c(255, 240, 212))
	return b
end
local function boat(): B
	-- a rowing boat upside down on two trestles: a roof the size of a kid
	local b = Mesh.new()
	local rings = {}
	for i = 0, 8 do
		local t = i / 8 * 2 - 1
		local w = 3.4 * (1 - math.abs(t) ^ 2.6) + 0.3
		rings[i + 1] = Mesh.ring(cf(0, 3.6 + (1 - w / 4) * 0.4, t * 4.6), w, 2.3, 12, 2.4)
	end
	b:loft(rings, c(92, 146, 156))
	b:box(v3(0.3, 0.5, 8.6), 0.08, cf(0, 4.9, 0), c(250, 234, 204))
	for _, z in { -2.6, 2.6 } do
		for _, s in { -1, 1 } do
			b:tube({ v3(s * 0.4, 3.6, z), v3(s * 1.3, -0.3, z) }, 0.2, 5, WOOD)
		end
	end
	return b
end
local function phone(): B
	local b = Mesh.new()
	local red = c(206, 62, 52)
	b:box(v3(3.6, 0.6, 3.6), 0.1, cf(0, 0, 0), tone(red, 0.8))
	b:box(v3(3.8, 0.9, 3.8), 0.2, cf(0, 8.2, 0), red)
	b:box(v3(3, 0.7, 3), 0.2, cf(0, 8.9, 0), red)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:box(v3(0.44, 8, 0.44), 0.08, cf(x * 1.5, 4.2, z * 1.5), red)
		end
	end
	for i = 1, 4 do
		b:box(v3(0.16, 0.16, 3), 0.03, cf(1.5, i * 1.6, 0), red)
		for _, z in { -1, 1 } do
			b:box(v3(3, 0.16, 0.16), 0.03, cf(0, i * 1.6, z * 1.5), red)
		end
	end
	b:box(v3(2.4, 0.5, 0.1), 0.03, cf(0, 8.2, -1.92), c(255, 240, 212))
	b:box(v3(0.8, 1.5, 0.7), 0.1, cf(0.9, 4.6, 0), c(70, 58, 74))
	return b
end
local function post(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	b:tube(
		Mesh.curve({ v3(0, -0.5, 0), v3(0.1, 5, 0), v3(-0.2, 8.4, 0), v3(-1.6, 9.6, 0), v3(-3, 9, 0) }, 4),
		function(t)
			return 0.34 - t * 0.14
		end,
		7,
		WOOD
	)
	local at = cf(-3, 7.6, 0)
	b:tube({ at * v3(0, 0.9, 0), v3(-3, 9.1, 0) }, 0.07, 4, IRON)
	b:lathe({ v2(1.05, 0.7), v2(0.3, 1.2), v2(0, 1.25) }, 8, at, IRON)
	b:lathe({ v2(0, -1), v2(0.7, -0.9), v2(0.72, -0.7) }, 8, at, IRON)
	g:lathe({ v2(0, -0.7), v2(0.62, -0.7), v2(0.8, 0.7), v2(0, 0.7) }, 8, at, WHITE)
	return b, g
end

local kit: { [string]: MeshPart } = {}
local spot: Content? = nil
local loading, loaded = false, false
function Kerb.load()
	if loading then
		while not loaded do
			task.wait()
		end
		return
	end
	loading = true
	for i, f in { mailbox, stump, boat, phone } do
		local b = f()
		b:shade({ low = 0.68, high = 1.08, grain = 0.04, tint = c(60, 60, 80) })
		kit["hold" .. i] = b:build({ smooth = 40 }) :: any
	end
	-- in the air the street has come apart: a doorstep with a bit of earth below holds the kid, its lamp and what it holds on to
	local s = Mesh.new()
	s:box(v3(10, 1, 13), 0.24, cf(0, -0.52, 0), c(214, 196, 190))
	s:lathe(
		{ v2(5.4, -0.9), v2(5, -2.4), v2(3.2, -5), v2(1.4, -8.4), v2(0, -10) },
		11,
		cf(0, 0, 0),
		{ c(136, 154, 80), c(150, 108, 88), c(124, 88, 84), c(104, 76, 88), c(86, 66, 90) }
	)
	kit.step = s:build({ smooth = 40 }) :: any
	local b, g = post()
	kit.post = b:build({ smooth = 50 }) :: any
	kit.lit = g:build({ material = Enum.Material.Neon, color = c(196, 132, 66) }) :: any
	spot = Paint.image(128, 128, function(px: number, py: number)
		local x, y = px / 64 - 1, py / 64 - 1
		local d = math.sqrt(x * x + y * y)
		local ring = math.clamp((0.09 - math.abs(d - 0.8)) * 16, 0, 1)
		-- the ring is a row of short strokes, as if somebody had drawn it with chalk
		local a = math.atan2(y, x) / (2 * pi) * 16
		ring *= math.clamp((math.abs(a % 1 - 0.5) - 0.12) * 12, 0, 1)
		return 1, 0.86, 0.56, math.max(math.max(0, 1 - d) ^ 1.4 * 0.7, ring * 0.9)
	end)
	loaded = true
end

function Kerb.new(parent: Instance, dist: number, n: number): any
	local model = Instance.new("Model")
	model.Name = "Kerb"
	model.Parent = parent
	local road = Road.now
	local carry: any = nil
	local lamp: Part? = nil
	local light: PointLight? = nil
	local glass: MeshPart? = nil
	local gone, done = false, false
	task.spawn(function()
		Kerb.load()
		if gone then
			return
		end
		local at = cf(16.9, -1.5, -14.4)
		local step = kit.step
		if road and road.kind == "SKY" and step then
			Mesh.place(step, cf(17.4, -1.5, -16), model)
		end
		if kit["hold" .. (n - 1) % 4 + 1] then
			Mesh.place(kit["hold" .. (n - 1) % 4 + 1], cf(17.8, -1.5, -17.4), model)
		end
		if kit.post then
			Mesh.place(kit.post, at * cf(0.6, 0, 0.4), model)
		end
		if kit.lit then
			glass = Mesh.place(kit.lit, at * cf(0.6, 0, 0.4), model)
		end
		-- half on the road, half on the pavement: this near you have to come
		local mark = Carve.part(model, v3(11, 0.05, 15), cf(13.4, -1.4, -16), WHITE)
		mark.Transparency = 1
		mark.CastShadow = false
		local d = Carve.decal(mark, Enum.NormalId.Top, spot, WHITE)
		if d then
			(d :: any).ZIndex = 2
		end
		local p = Carve.part(model, Vector3.one * 0.2, cf(14.4, 5.6, -14.2), WHITE)
		p.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color = c(255, 190, 110)
		l.Range = 26
		l.Brightness = 2.6
		l.Parent = p
		lamp, light = p, l
		-- a warm haze round it that you see from far away
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromScale(17, 17)
		gui.LightInfluence = 0
		gui.MaxDistance = 700
		gui.Adornee = p
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency = 1
		i.Size = UDim2.fromScale(1, 1)
		i.ImageColor3 = c(255, 180, 96)
		i.ImageTransparency = 0.45
		local soft = (require(script.Parent.Clouds) :: any).glow()
		if soft then
			(i :: any).ImageContent = soft
		end
		i.Parent = gui
		gui.Parent = p
		if road then
			road:clear(dist, 11, 24, -34, 4)
			carry = road:carry(model, dist, 80)
		end
	end)
	return {
		model = model,
		stand = function(): CFrame
			local here = if road then road:at(dist) else CFrame.identity
			return here * cf(15, -1.5, -16) * ang(0, pi / 2, 0)
		end,
		-- it is on board, or it has run home: the lantern goes out, softly
		done = function()
			done = true
		end,
		step = function(time: number, dt: number)
			local l = light
			if l then
				local want = if done then 0 else 2.5 + math.sin(time * 7 + n) * 0.25 + math.sin(time * 17) * 0.15
				l.Brightness += (want - l.Brightness) * math.min(1, dt * (if done then 5 else 20))
				if done and glass then
					glass.Color = glass.Color:Lerp(c(84, 66, 60), math.min(1, dt * 5))
				end
				if done and lamp then
					local gui = lamp:FindFirstChildOfClass("BillboardGui")
					if gui then
						gui.Enabled = l.Brightness > 0.4
					end
				end
			end
		end,
		remove = function()
			gone = true
			if carry then
				carry.remove()
			end
			model:Destroy()
		end,
	}
end

return Kerb
