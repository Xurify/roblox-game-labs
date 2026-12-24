--!strict
--!native
--[[ Bridge: the covered bridge at the end of the storm wave. An old wooden barn of a bridge, 28 wide and 26 high inside.
Built around 0,0,0, it goes from z = -LONG / 2 to LONG / 2. ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Road = script.Parent.Parent.Road
local Carve = require(Road.Kit.Carve)
local Homes = require(Road.Kit.Homes)

local Bridge = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi = math.pi
local WHITE = Color3.new(1, 1, 1)
local tone = Homes.tone
type B = Carve.Builder

local BAY = 28 -- one piece, four of them make the bridge
Bridge.LONG = BAY * 4
local X, TOP = 14.6, 26.4 -- inner faces
local RED, BEAM, PLANK, SHINGLE, CREAM =
	c(176, 74, 58), c(150, 98, 70), c(206, 150, 104), c(108, 82, 104), c(250, 232, 198)

local function bay(seed: number): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local rng = Random.new(seed)
	-- the floor: thick planks across
	for i = 0, 13 do
		b:box(
			v3(X * 2 + 1, 0.5, 1.94),
			0.06,
			cf(0, -1.75 + rng:NextNumber(-0.03, 0.03), -BAY / 2 + 1 + i * 2) * ang(0, rng:NextNumber(-0.01, 0.01), 0),
			tone(PLANK, rng:NextNumber(0.62, 0.92))
		)
	end
	for _, s in { -1, 1 } do
		-- boards outside, with a long gap to look out of
		for i = 0, 13 do
			local z = -BAY / 2 + 1 + i * 2
			local k = rng:NextNumber(0.8, 1.06)
			b:box(v3(0.4, 6.4, 1.9), 0.05, cf(s * (X + 1.1), 1.2, z), tone(RED, k))
			b:box(v3(0.4, 14, 1.9), 0.05, cf(s * (X + 1.1), 18.4, z), tone(RED, k * 0.97))
		end
		for _, y in { 4.5, 11.3 } do
			b:box(v3(1.4, 0.7, BAY), 0.1, cf(s * (X + 0.7), y, 0), tone(BEAM, 1.1))
		end
		-- posts and crossed beams
		for i = 0, 1 do
			local z = -BAY / 4 + i * BAY / 2
			b:box(v3(1.2, TOP + 2, 1.3), 0.12, cf(s * (X + 0.4), TOP / 2 - 1, z), BEAM)
			for _, q in { -1, 1 } do
				local from, to = v3(s * (X + 0.5), 11.8, z - q * 6.4), v3(s * (X + 0.5), 25, z + q * 6.4)
				local mid = (from + to) / 2
				b:box(v3(0.7, 0.9, (to - from).Magnitude), 0.1, CFrame.lookAt(mid, to), tone(BEAM, 0.92))
			end
			-- knee braces under the roof
			local a, e = v3(s * X, 20.5, z), v3(s * 8.4, TOP + 0.6, z)
			b:box(v3(0.8, 0.9, (e - a).Magnitude), 0.1, CFrame.lookAt((a + e) / 2, e), tone(BEAM, 1.04))
		end
		-- the roof, in courses
		for i = 0, 5 do
			local x0 = X + 3.4 - i * 3.02
			local y0 = TOP - 1.6 + i * 2.1
			for k = 0, 6 do
				b:box(
					v3(3.9, 0.45, 3.9),
					0.08,
					cf(s * (x0 - 1.5), y0 + 1.1 + rng:NextNumber(-0.06, 0.06), -BAY / 2 + 2 + k * 4)
						* ang(0, 0, -s * 0.61),
					tone(SHINGLE, rng:NextNumber(0.72, 1.1))
				)
			end
		end
	end
	for i = 0, 1 do
		local z = -BAY / 4 + i * BAY / 2
		b:box(v3(X * 2 + 2, 1.1, 1.2), 0.12, cf(0, TOP + 0.7, z), BEAM)
		b:box(v3(1, 11, 1), 0.1, cf(0, TOP + 6, z), BEAM)
		for _, s in { -1, 1 } do
			local a, e = v3(0, TOP + 1.4, z), v3(s * 9, TOP + 6, z)
			b:box(v3(0.7, 0.8, (e - a).Magnitude), 0.1, CFrame.lookAt((a + e) / 2, e), tone(BEAM, 0.9))
		end
	end
	-- a row of pigeons who had the same idea
	for i = 1, 5 do
		if (i + seed) % 3 ~= 0 then
			local at = cf(-10 + i * 3 + (i * seed) % 3, TOP + 1.25, BAY / 4) * ang(0, (i % 3 - 1) * 0.5, 0)
			local grey = ({ c(196, 190, 208), c(160, 156, 186), c(232, 222, 222) })[(i + seed) % 3 + 1]
			b:blob(v3(1, 1.05, 1.5), 1, at * cf(0, 0.5, 0), grey)
			b:blob(Vector3.one * 0.72, 1, at * cf(0, 1.15, 0.45), tone(grey, 0.86))
			b:box(v3(0.16, 0.14, 0.3), 0.02, at * cf(0, 1.1, 0.88), c(240, 176, 84))
		end
	end
	-- a lantern on a chain
	local at = cf(0, TOP - 3.4, -BAY / 4)
	b:tube({ at * v3(0, 1.3, 0), at * v3(0, 4, 0) }, 0.08, 4, c(70, 60, 76))
	b:lathe({ v2(1.3, 1), v2(0.4, 1.6), v2(0, 1.7) }, 8, at, c(70, 60, 76))
	b:lathe({ v2(0, -1.3), v2(0.8, -1.2), v2(0.8, -0.9) }, 8, at, c(70, 60, 76))
	for i = 0, 3 do
		local a = i / 4 * pi * 2
		b:tube(
			{ at * v3(math.cos(a) * 0.8, -1, math.sin(a) * 0.8), at * v3(math.cos(a), 1.1, math.sin(a)) },
			0.07,
			4,
			c(70, 60, 76)
		)
	end
	g:lathe({ v2(0, -0.9), v2(0.7, -0.9), v2(0.9, 1), v2(0, 1) }, 8, at, WHITE)
	return b, g
end

-- the gate you see from far away: a painted gable with a round arch and two lamps
local function gate(): (B, B)
	local b, g = Mesh.new(), Mesh.new()
	local n = 22
	local R = X
	local spring = TOP - 9
	-- the front wall round the opening
	local outer, inner = {}, {}
	for i = 0, n do
		local t = i / n
		local a = pi * t
		inner[i + 1] = v3(math.cos(a) * R, spring + math.sin(a) * (TOP - spring + 0.8), 0)
		local x = math.cos(a) * (X + 5)
		local roof = TOP - 0.6 + (X + 5 - math.abs(x)) * 0.7
		outer[i + 1] = v3(x, roof, 0)
	end
	table.insert(inner, 1, v3(R, -2, 0))
	table.insert(outer, 1, v3(X + 5, -2, 0))
	table.insert(inner, v3(-R, -2, 0))
	table.insert(outer, v3(-X - 5, -2, 0))
	for i = 1, #inner - 1 do
		for _, z in { 0.6, -0.6 } do
			local col = tone(RED, if i % 2 == 0 then 1 else 0.9)
			local q = v3(0, 0, z)
			Carve.face(
				b,
				b:vert(inner[i] + q, col),
				b:vert(inner[i + 1] + q, col),
				b:vert(outer[i + 1] + q, col),
				b:vert(outer[i] + q, col),
				q
			)
		end
		-- white boards round the arch
		local p, e = inner[i], inner[i + 1]
		b:box(v3(1.4, 1.3, (e - p).Magnitude + 0.25), 0.12, CFrame.lookAt((p + e) / 2, e, v3(0, 0, 1)), CREAM)
	end
	for _, s in { -1, 1 } do
		local a, e = v3(s * (X + 6.4), TOP - 2, 0), v3(0, TOP + 13.4, 0)
		b:box(v3(1.2, 2.2, (e - a).Magnitude), 0.14, CFrame.lookAt((a + e) / 2, e), CREAM)
		b:box(v3(6.6, 7, 7), 0.4, cf(s * (X + 3.4), -0.6, 0), c(188, 166, 156))
		for i = 0, 5 do
			b:box(
				v3(3.1, 2.1, 7.4),
				0.3,
				cf(s * (X + 1.9 + (i % 2) * 3.2), -3 + (i // 2) * 2.2, 0),
				tone(c(206, 184, 168), 0.84 + (i * 7 % 5) * 0.05)
			)
		end
		local at = cf(s * (X + 2.6), 12, 2.4)
		b:tube({ at * v3(0, 0, -2), at * v3(0, 1.8, -1), at * v3(0, 1.8, 0) }, 0.16, 5, c(70, 60, 76))
		b:lathe({ v2(1.5, 1), v2(0.4, 1.8), v2(0, 1.9) }, 8, at, c(70, 60, 76))
		g:lathe({ v2(0, -1.4), v2(0.8, -1.3), v2(1.1, 1), v2(0, 1) }, 8, at, WHITE)
	end
	-- a round window in the gable
	local at = cf(0, TOP + 5.6, 0.5) * ang(pi / 2, 0, 0)
	b:lathe({ v2(2.6, 0), v2(2.6, 0.5), v2(1.9, 0.6), v2(0, 0.6) }, 20, at, CREAM)
	g:lathe({ v2(1.9, 0.5), v2(1.9, 0.7), v2(0, 0.75) }, 20, at, WHITE)
	b:box(v3(3.6, 0.3, 0.3), 0.04, cf(0, TOP + 5.6, 1.3), CREAM)
	b:box(v3(0.3, 3.6, 0.3), 0.04, cf(0, TOP + 5.6, 1.3), CREAM)
	return b, g
end

local kit: { [string]: MeshPart } = {}
local loading = false
function Bridge.load()
	if loading then
		return
	end
	loading = true
	local neon: Mesh.BuildOptions = { material = Enum.Material.Neon, color = c(168, 116, 62) }
	for i = 1, 2 do
		local b, g = bay(i)
		b:shade({ low = 0.62, high = 1.04, grain = 0.05, tint = c(80, 44, 70) })
		kit["bay" .. i] = b:build({ smooth = 30, name = "Bay" }) :: any
		kit["bayLit" .. i] = g:build(neon) :: any
	end
	local b, g = gate()
	kit.gate = b:build({ smooth = 40, name = "Gate" }) :: any
	kit.gateLit = g:build(neon) :: any
end

function Bridge.build(): Model
	Bridge.load()
	while not kit.gateLit do
		task.wait()
	end
	local model = Instance.new("Model")
	model.Name = "CoveredBridge"
	local function put(name: string, at: CFrame)
		if kit[name] then
			Mesh.place(kit[name], at, model)
		end
	end
	for i = 0, 3 do
		local at = cf(0, 0, (i - 1.5) * BAY)
		put("bay" .. i % 2 + 1, at)
		put("bayLit" .. i % 2 + 1, at)
		local lamp = Carve.part(model, Vector3.one * 0.2, at * cf(0, TOP - 5, -BAY / 4), WHITE)
		lamp.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color = c(255, 188, 112)
		l.Range = 30
		l.Brightness = 1.1
		l.Shadows = false
		l.Parent = lamp
	end
	for _, s in { -1, 1 } do
		local at = cf(0, 0, s * (Bridge.LONG / 2 + 0.6)) * ang(0, if s > 0 then 0 else pi, 0)
		put("gate", at)
		put("gateLit", at)
	end
	return model
end

return Bridge
