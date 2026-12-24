--!strict
-- Two trestles with a storm lantern each, at the edges of the road: the first thing one sees of a trouble from far away.
-- The lanterns take turns. When the way is clear they are blown out, one after the other.
local Fx = require(script.Parent.Fx)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local v3, v2, cf, ang, c = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local WOOD, CREAM, RUST, IRON = c(150, 104, 70), c(236, 222, 198), c(206, 92, 58), c(70, 66, 78)
-- on the kerb: the bus is steered up to 3.5 studs to each side when it drives through
local PLACES = { cf(-16.4, -1.5, -33) * ang(0, 0.42, 0), cf(16.6, -1.5, -35) * ang(0, -0.46, 0) }
local LAMP = v3(1.5, 4.86, 0)

local Guard = {}
Guard.__index = Guard

local wood: MeshPart?, glass: MeshPart? = nil, nil
local loading, loaded = false, false
function Guard.load()
	if loading then
		while not loaded do
			task.wait()
		end
		return
	end
	loading = true
	local b = Mesh.new()
	for _, x in { -2.5, 2.5 } do
		for _, z in { -1, 1 } do
			b:tube({ v3(x + z * 0.12, 4.1, -z * 0.06), v3(x - z * 0.12, 0, z * 1.05) }, 0.17, 6, WOOD)
		end
		b:tube({ v3(x, 1.3, -0.7), v3(x, 1.3, 0.7) }, 0.1, 5, WOOD:Lerp(IRON, 0.3))
	end
	-- the boards are laid together out of slanted pieces, so the stripes are cut wood and not paint
	for row, y in { 3.35, 2.05 } do
		local lean = -0.2
		for i = 0, 7 do
			local x = -3.1 + i * 0.78
			local z = (4.1 - y) * 0.25 + 0.2
			b:extrude(
				{ v2(x, -0.46), v2(x + 0.78, -0.46), v2(x + 1.16, 0.46), v2(x + 0.38, 0.46) },
				0.22,
				0.04,
				cf(-0.18, y, z) * ang(lean, 0, if row == 1 then 0.02 else -0.03),
				if (i + row) % 2 == 0 then CREAM else RUST
			)
		end
	end
	-- the lantern: foot, four wires, hat, handle
	local at = cf(LAMP)
	b:lathe({ v2(0, -0.74), v2(0.56, -0.74), v2(0.6, -0.5), v2(0.42, -0.42), v2(0, -0.42) }, 14, at, IRON)
	b:lathe({ v2(0.5, 0.5), v2(0.56, 0.56), v2(0.3, 0.86), v2(0.24, 1.02), v2(0, 1.06) }, 14, at, IRON)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.6
		local x, z = math.cos(a) * 0.47, math.sin(a) * 0.47
		b:tube({ at * v3(x, -0.5, z), at * v3(x * 1.12, 0, z * 1.12), at * v3(x, 0.54, z) }, 0.035, 5, IRON)
	end
	local loop: { Vector3 } = {}
	for i = 0, 8 do
		local a = i / 8 * math.pi
		loop[i + 1] = at * v3(math.cos(a) * 0.5, 0.7 + math.sin(a) * 0.72, 0)
	end
	b:tube(loop, 0.04, 5, IRON)
	b:shade({ low = 0.8, high = 1.08, grain = 0.05 })
	wood = b:build({ smooth = 30, name = "Trestle", material = Enum.Material.Wood })
	local g = Mesh.new()
	g:lathe({ v2(0, -0.42), v2(0.36, -0.42), v2(0.44, 0), v2(0.34, 0.5), v2(0, 0.5) }, 16, at)
	glass = g:build({ smooth = 80, name = "Flame", material = Enum.Material.Neon, color = c(150, 106, 62) })
	loaded = true
end

function Guard.new(box: Instance): any
	local self: any = setmetatable({}, Guard)
	self.group, self.lamps, self.t = Fx.group(), {}, 0
	task.spawn(function()
		Guard.load()
		local frame, flame = wood, glass
		if self.gone then
			return
		end
		for i, place in PLACES do
			if frame then
				Fx.join(self.group, Mesh.place(frame, place, box))
			end
			if flame then
				local p = Mesh.place(flame, place, box)
				p.CastShadow = false
				Fx.join(self.group, p)
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows = c(255, 176, 88), 15, 1, false
				l.Parent = p
				self.lamps[i] = { part = p, light = l, k = 0 }
			end
		end
	end)
	return self
end
function Guard.step(self: any, dt: number, frame: CFrame)
	self.t += dt
	Fx.move(self.group, frame)
	for i, l in self.lamps do
		local on = 0.45 + 0.55 * math.max(0, math.sin(self.t * 3 + i * math.pi)) ^ 0.6
		if self.out and self.t - self.out > i * 0.35 then
			on = 0
		end
		l.k += (on - l.k) * math.min(1, dt * 9)
		l.part.Color = c(56, 42, 40):Lerp(c(156, 110, 64), l.k)
		l.light.Brightness = l.k * 1.5
	end
end
function Guard.open(self: any)
	self.out = self.t
end
function Guard.destroy(self: any)
	self.gone = true
end
return Guard
