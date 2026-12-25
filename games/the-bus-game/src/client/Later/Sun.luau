--!strict
--[[ Sun: what one sees of the quiet trip (the rules: Shared/Sim/Sunny): large puddles on the road, and the splash when the bus goes
through one. Light and sky: Road.plan. The storm is not there: Storm asks for state.sunny itself.
  Sun.new(o) -> self      o = { kit, road, laugh = () -> () }
  self:lay(leg)           the puddles of this road. Call it after Road.setLeg
  self:splash(d) ]]
local Client = script.Parent.Parent
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Fx = require(Client.Trouble.Fx)

local Sun = {}
Sun.__index = Sun
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local c = Color3.fromRGB
local LANE = 3.5 -- as Road.LANE
local STREET = -1.66 -- the cobbles
local DROPS = { c(214, 234, 244), c(240, 248, 250), c(172, 208, 230) }

-- as wide as the bus, so both rows of wheels go through it
local function shape(k: number): (MeshPart?, MeshPart?)
	local water, wet = Mesh.new(), Mesh.new()
	local n = 64
	local function edge(a: number): number
		return 1 + 0.13 * sin(a * 3 + k * 2.1) + 0.08 * sin(a * 5 + k) + 0.04 * sin(a * 9 + k * 3)
	end
	-- the stones round it are dark with wet, softly towards the dry ones
	local inner, outer = {}, {}
	for i = 1, n do
		local a = i / n * 2 * pi
		local e = edge(a)
		inner[i] = wet:vert(v3(cos(a) * 8.6 * e, 0.03, sin(a) * 5.4 * e), c(122, 104, 112))
		outer[i] = wet:vert(v3(cos(a) * 9.9 * e, 0.01, sin(a) * 6.5 * e), c(176, 148, 142))
	end
	local rows: { { number } } = {}
	for q, r in { 0.45, 0.85, 1.02 } do
		rows[q] = {}
		for i = 1, n do
			local a = i / n * 2 * pi
			local e = edge(a) * r
			rows[q][i] = water:vert(
				v3(cos(a) * 8.6 * e, if q == 3 then 0.05 else 0.07, sin(a) * 5.4 * e),
				if q == 3 then c(150, 178, 196) else c(160, 200, 226)
			)
		end
	end
	local mid = water:vert(v3(0, 0.07, 0), c(176, 212, 234))
	for i = 1, n do
		local j = i % n + 1
		Carve.tri(water, mid, rows[1][i], rows[1][j], Vector3.yAxis)
		for q = 1, 2 do
			Carve.face(water, rows[q][i], rows[q][j], rows[q + 1][j], rows[q + 1][i], Vector3.yAxis)
		end
		Carve.face(wet, inner[i], inner[j], outer[j], outer[i], Vector3.yAxis)
	end
	return water:build({ smooth = 180, name = "SunPuddle", reflectance = 0.3 }),
		wet:build({ smooth = 180, name = "SunWet" })
end

-- the sheet of water a wheel throws up: thin, bent outwards, torn into round tongues at the top. Origin: the ground beside the wheel
local LONG, HIGH, OUT = 10, 5, 4.4
local function wing(side: number): MeshPart?
	local b = Mesh.new()
	local nu, nv = 40, 7
	local faces: { { { number } } } = {}
	for layer = 1, 2 do
		faces[layer] = {}
		for u = 0, nu do
			local a = u / nu
			-- steep in front, long towards the back, and nothing at both ends
			local body = sin(a ^ 0.62 * pi)
			local tongue = 1 + 0.2 * math.abs(sin(a * 17)) - 0.1 * cos(a * 7 + 1)
			local h = body * tongue
			faces[layer][u + 1] = {}
			for v = 0, nv do
				local w = v / nv
				local thick = (if layer == 1 then 0.5 else -0.5) * 0.34 * (1 - w ^ 3) * body
				local x = 0.1 + OUT * h * w ^ 1.5
				local y = HIGH * h * sin(w * pi * 0.52)
				faces[layer][u + 1][v + 1] = b:vert(
					v3(side * (x + thick), y, (a - 0.12) * LONG + w * 0.9),
					c(168, 206, 228):Lerp(c(246, 251, 252), w ^ 1.6)
				)
			end
		end
	end
	for layer = 1, 2 do
		local out = v3(if layer == 1 then side else -side, if layer == 1 then -0.4 else 0.4, 0)
		for u = 1, nu do
			for v = 1, nv do
				local f = faces[layer]
				Carve.face(b, f[u][v], f[u + 1][v], f[u + 1][v + 1], f[u][v + 1], out)
			end
		end
	end
	return b:build({ smooth = 180, name = "SunSplash", reflectance = 0.08 })
end

function Sun.new(o: any): any
	return setmetatable({ o = o, items = {}, shapes = nil }, Sun)
end
function Sun.model(self: any, n: number): Model
	self.shapes = self.shapes or {}
	local k = n % 3 + 1
	if not self.shapes[k] then
		local water, wet = shape(k)
		self.shapes[k] = { water, wet }
	end
	local m = Instance.new("Model")
	m.Name = "SunPuddle"
	for _, template in self.shapes[k] do
		local p = Mesh.place(template, cf(0, STREET, 0), m)
		p.CastShadow = false
	end
	m.WorldPivot = CFrame.identity
	return m
end
-- the water beside one wheel, `k` = 0 to 1 how far it is up
function Sun.wing(self: any, side: number): (k: number) -> ()
	self.wings = self.wings or {}
	self.wings[side] = self.wings[side] or wing(side)
	local template: MeshPart? = self.wings[side]
	if not template then
		return function() end
	end
	local part = Mesh.place(template, CFrame.identity, self.o.kit.parent)
	part.CastShadow, part.Transparency = false, 0.1
	local size, off = template.Size, template:GetAttribute("Offset") :: Vector3
	return function(k: number, z: number?)
		if k <= 0 then
			part:Destroy()
			return
		end
		local grown = v3(0.45 + 0.55 * k, k, 0.7 + 0.3 * k)
		part.Size = size * grown
		part.CFrame = cf(side * 9.3, STREET, z or 0) * cf(off * grown)
	end :: any
end
function Sun.lay(self: any, leg: any)
	for _, x in self.items do
		x.carry.remove()
		x.model:Destroy()
	end
	table.clear(self.items)
	local puddles = leg and leg.puddles
	if not puddles then
		return
	end
	local length = leg.seconds * 46
	-- carved the first time: nobody waits for it, they lie far ahead
	local wish = {}
	self.wish = wish
	task.spawn(function()
		for n, p in puddles do
			local model = Sun.model(self, n)
			if self.wish ~= wish then
				model:Destroy()
				return
			end
			model:PivotTo(cf(p.x * LANE, 0, 0) * ang(0, (n % 2) * pi, 0))
			model.Parent = self.o.road.folder
			table.insert(self.items, { model = model, carry = self.o.road:carry(model, p.at * length, 60) })
		end
	end)
end
function Sun.splash(self: any, d: any)
	local kit, road = self.o.kit, self.o.road
	local k = d.k or 1
	road:bump(0.18 * k)
	kit.sound("water_puddle", v3(0, -1, -9))
	self.o.laugh()
	local drift = v3(0, 0, math.min(road.speed or 0, 46) * 0.7)
	-- first the front wheels, then the back ones
	for i, z in { -9.2, 14.2 } do -- Shell.AXLES
		task.delay((i - 1) * 0.6, function()
			if i == 2 then
				kit.sound("water_puddle", v3(0, -1, 14), 0.7)
			end
			for side = -1, 1, 2 do
				local set: any = Sun.wing(self, side)
				local high = (0.55 + 0.45 * k) * (if i == 1 then 1 else 0.8)
				Fx.run(function(_, t: number)
					-- up at once, down more slowly
					local up = if t < 0.16 then sin(t / 0.16 * pi / 2) else 1 - ((t - 0.16) / 0.5) ^ 2
					set(if t < 0.66 then math.max(up, 0.02) * high else 0, z + t * 5)
					return t >= 0.66
				end)
				Fx.fling(kit.parent, {
					n = math.floor(12 * k),
					at = v3(side * 11.4, STREET + 2.2 * high, z + 2),
					spread = v3(1.4, 1, 3.4),
					dir = v3(side * 0.8, 1.1, 0.1),
					speed = { 7, 17 },
					cone = 0.4,
					size = { 0.18, 0.5 },
					color = DROPS,
					life = { 0.6, 1 },
					fall = 38,
					drift = drift,
					shape = "drop",
					clear = 0.1,
				})
			end
		end)
	end
end

return Sun
