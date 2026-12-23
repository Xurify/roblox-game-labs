--!strict
-- Trees, stumps, rocks, logs, ferns and mushrooms: sculpted once, planted hundreds of times from Layout.
local RunService = game:GetService("RunService")

local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Look = require(script.Parent.Look)

local Flora = {}

local pi, cos, sin = math.pi, math.cos, math.sin
local hex = Color3.fromHex
local BARK, BARK2 = hex("5C5146"), hex("3C3A38")
local MOSS, MOSS2 = hex("45786A"), hex("2F6B58")
local LEAF, LEAF2 = hex("2F6E60"), hex("1F5450")

local function mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, math.clamp(t, 0, 1))
end

-- A flared, ridged trunk. sway bends it, k is the number of buttress roots.
local function trunk(
	b: Mesh.Builder,
	height: number,
	radius: number,
	k: number,
	seed: number,
	sides: number,
	moss: number
)
	local ys = { -4, 0, 1.6, 3.6, 6.4, 10, 16, 25, 38, 54, 72, height }
	local rings: { { Vector3 } } = {}
	for i, y in ys do
		local t = math.clamp(y / height, 0, 1)
		local lean = Vector3.new(math.noise(t * 1.7, seed) * 9 * t, 0, math.noise(t * 1.7, seed + 9) * 9 * t)
		local ring: { Vector3 } = {}
		for s = 1, sides do
			local a = -(s - 0.5) / sides * 2 * pi
			local ridge = math.max(0, cos(a * k + seed)) ^ 1.6
			local flare = math.exp(-math.max(y, 0) / 3.4)
			local r = radius * (1 - 0.62 * t ^ 0.8) * (1 + flare * (0.3 + ridge * 1.05))
			r *= 1 + math.noise(cos(a) * 2.2 + seed, y / 9, sin(a) * 2.2) * 0.34
			ring[s] = Vector3.new(cos(a) * r, y, sin(a) * r) + lean
		end
		rings[i] = ring
	end
	-- loft wants the ring order seen from the end it heads to; reverse for +Y
	for i, ring in rings do
		local rev = {}
		for s = #ring, 1, -1 do
			table.insert(rev, ring[s])
		end
		rings[i] = rev
	end
	b:loft(rings, BARK, false, true)
	b:paint(function(p: Vector3): Color3
		local n = math.noise(p.X * 0.7 + seed, p.Y * 0.16, p.Z * 0.7)
		local c = mix(BARK, BARK2, 0.5 + n * 1.1)
		local side = p.X * 0.12 + p.Z * 0.05
		local m = moss * (math.exp(-math.max(p.Y, 0) / 9) * 1.25 + side * 0.4) + n * 0.7 - 0.12
		return mix(c, mix(MOSS, MOSS2, 0.5 + n), m)
	end)
end

local function treeMesh(seed: number, k: number, boughs: number): MeshPart?
	local b = Mesh.new()
	trunk(b, 98, 4.4, k, seed, 22, 1)
	for i = 1, boughs do
		local a = i * 2.4 + seed
		local y = 34 + i * 8.5
		local out = Vector3.new(cos(a), 0, sin(a))
		local base =
			Vector3.new(math.noise(y / 98 * 1.7, seed) * 9 * y / 98, y, math.noise(y / 98 * 1.7, seed + 9) * 9 * y / 98)
		local reach = 26 - i * 1.6
		local path = Mesh.curve({
			base,
			base + out * reach * 0.4 + Vector3.new(0, 3, 0),
			base + out * reach * 0.8 + Vector3.new(0, 9, 0),
			base + out * reach + Vector3.new(0, 15, 0),
		}, 3)
		b:tube(path, function(t: number): number
			return 1.7 * (1 - t * 0.8)
		end, 7, BARK2)
		-- Bearded lichen hangs from the lower boughs.
		if i <= 3 then
			for v = 1, 3 do
				local p = path[2 + v * 2]
				local len = 7 + (seed * v * 3.7) % 9
				b:tube(
					{ p, p - Vector3.new(0.6, len * 0.5, 0.3), p - Vector3.new(0.2, len, 0) },
					function(t: number): number
						return 0.42 * (1 - t * 0.85)
					end,
					4,
					MOSS2
				)
			end
		end
		local tip = path[#path]
		local shape = Mesh.rough(0.3, 1.6, seed + i)
		b:blob(
			Vector3.new(27, 9, 25),
			2,
			CFrame.new(tip) * CFrame.Angles(0.1, a, 0.12),
			mix(LEAF, LEAF2, (i % 3) / 2),
			shape
		)
	end
	b:blob(Vector3.new(36, 15, 36), 2, CFrame.new(3, 99, 1), LEAF, Mesh.rough(0.3, 1.8, seed))
	b:shade({ low = 0.92, high = 1.02, under = 0.4, grain = 0.07, tint = Look.Teal })
	return b:build({ smooth = 60, material = Enum.Material.Concrete, uv = 16, name = "Tree" })
end

local function stumpMesh(): MeshPart?
	local b = Mesh.new()
	local rings: { { Vector3 } } = {}
	local ys = { -4, 0, 1.5, 4, 8, 12.4, 13.6, 12.7, 12.5 }
	local rs = { 9, 9, 8.6, 8.4, 8.2, 8.3, 7.9, 7.2, 0.4 }
	for i, y in ys do
		local ring = {}
		for s = 30, 1, -1 do
			local a = -(s - 0.5) / 30 * 2 * pi
			local ridge = math.max(0, cos(a * 5)) ^ 1.5
			local r = rs[i] * (1 + math.exp(-math.max(y, 0) / 3) * ridge * 0.8)
			r *= 1 + math.noise(cos(a) * 2, y / 8, sin(a) * 2) * 0.22
			local jag = if i == 6 or i == 7 then math.noise(cos(a) * 3, sin(a) * 3, 4) * 3.4 else 0
			table.insert(ring, Vector3.new(cos(a) * r, y + jag, sin(a) * r))
		end
		rings[i] = ring
	end
	b:loft(rings, BARK, false, true)
	b:paint(function(p: Vector3): Color3
		local d = math.sqrt(p.X * p.X + p.Z * p.Z)
		local n = math.noise(p.X * 0.6, p.Y * 0.2, p.Z * 0.6)
		if p.Y > 12 and d < 7.4 then
			return mix(MOSS, hex("55937A"), 0.4 + n)
		end
		return mix(mix(BARK, BARK2, 0.5 + n), MOSS, math.exp(-math.max(p.Y, 0) / 4) + n)
	end)
	b:shade({ low = 0.75, high = 1.12, under = 0.4, tint = Look.Teal })
	return b:build({ smooth = 50, material = Enum.Material.Concrete, uv = 16, name = "Stump" })
end

local function rockMesh(seed: number, flat: number): MeshPart?
	local b = Mesh.new()
	b:blob(Vector3.new(7.4, 5.4 * flat, 6.2), 3, CFrame.new(0, 1.2, 0), hex("6E8A8A"), Mesh.rough(0.26, 1.5, seed))
	b:blob(Vector3.new(3.6, 2.6, 3.2), 2, CFrame.new(3.6, 0.3, 1.4), hex("6E8A8A"), Mesh.rough(0.26, 1.7, seed + 3))
	b:paint(function(p: Vector3, c: Color3): Color3
		local n = math.noise(p.X * 0.5 + seed, p.Y * 0.5, p.Z * 0.5)
		return mix(mix(c, hex("4F6B70"), 0.4 + n), MOSS, (p.Y - 1.6) * 0.42 + n * 1.3)
	end)
	b:shade({ low = 0.55, high = 1.12, under = 0.45, tint = Look.Teal })
	return b:build({ smooth = 32, material = Enum.Material.Slate, uv = 9, name = "Rock" })
end

local function logMesh(): MeshPart?
	local b = Mesh.new()
	local path = Mesh.curve(
		{ Vector3.new(-10, 1.4, 0), Vector3.new(-3, 1.8, 0.5), Vector3.new(4, 1.5, -0.4), Vector3.new(10, 1.3, 0) },
		4
	)
	b:tube(path, function(t: number): number
		return 2.3 - t * 0.6 + math.noise(t * 9, 3) * 0.4
	end, 14, BARK)
	b:tube({ Vector3.new(-2, 2.6, 0), Vector3.new(-1, 5, 1), Vector3.new(0.4, 6.4, 1.2) }, function(t: number): number
		return 0.7 - t * 0.5
	end, 6, BARK2)
	b:paint(function(p: Vector3): Color3
		local n = math.noise(p.X * 0.5, p.Y * 0.8, p.Z * 0.8)
		return mix(mix(BARK, BARK2, 0.5 + n), MOSS, (p.Y - 0.9) * 0.6 + n * 1.4)
	end)
	b:shade({ low = 0.6, high = 1.15, tint = Look.Teal })
	return b:build({ smooth = 50, material = Enum.Material.Concrete, uv = 16, name = "Log" })
end

local function fernMesh(seed: number, fronds: number, tall: number): MeshPart?
	local b = Mesh.new()
	for i = 1, fronds do
		local a = i / fronds * 2 * pi + math.noise(i, seed) * 0.9
		local len = 4.4 + math.noise(i * 1.7, seed) * 2.2
		local rise = tall * (0.8 + math.noise(i * 2.3, seed + 4) * 0.6)
		local at = CFrame.Angles(0, a, 0)
		local tone = mix(hex("35735F"), hex("235850"), 0.5 + math.noise(i, seed + 8))
		b:sheet(1, 1, 2, 8, function(x: number, z: number): (number, Color3?)
			local _ = x
			return z, tone
		end, nil, true)
		-- Reshape the sheet just added into an arching, saw-edged frond.
		local count = 3 * 9 * 2
		for v = #b.p - count + 1, #b.p do
			local p = b.p[v]
			local t = p.Z + 0.5
			local saw = if math.floor(t * 8 + 0.5) % 2 == 0 then 1 else 0.55
			local w = sin(math.min(t * 1.25 + 0.12, 1) * pi) ^ 0.7 * 1.25 * saw * (1 - t * 0.55)
			local q = Vector3.new(p.X * w * 2, sin(t * 2.2) * rise - math.abs(p.X) * 0.7 * w, -t * len)
			b.p[v] = at:PointToWorldSpace(q)
			b.c[v] = mix(b.c[v], hex("5FA98C"), t * 0.45 - math.abs(p.X) * 0.4)
		end
	end
	b:shade({ low = 0.45, high = 1.1, under = 0.1, grain = 0.04, tint = Look.Teal })
	return b:build({ smooth = 70, material = Enum.Material.Concrete, uv = 16, name = "Fern" })
end

local function shroomMesh(seed: number, cap: Color3): MeshPart?
	local b = Mesh.new()
	for i, s in { { 0, 0, 1.25 }, { 1.9, 0.7, 0.75 }, { -1.3, 1.5, 0.55 }, { 0.7, -1.7, 0.42 } } do
		local k = s[3]
		local lean = CFrame.new(s[1], -0.3, s[2])
			* CFrame.Angles(math.noise(i, seed) * 0.5, 0, math.noise(i, seed + 5) * 0.6)
		b:lathe({
			Vector2.new(0.55 * k, 0),
			Vector2.new(0.34 * k, 1.2 * k),
			Vector2.new(0.4 * k, 3 * k),
		}, 10, lean, { hex("8FB9A0"), hex("C9E8CF"), hex("E6FFF0") })
		b:lathe(
			{
				Vector2.new(0.3 * k, 2.75 * k),
				Vector2.new(1.5 * k, 2.5 * k),
				Vector2.new(1.95 * k, 2.6 * k),
				Vector2.new(1.75 * k, 3.2 * k),
				Vector2.new(1.0 * k, 3.85 * k),
				Vector2.new(0.05, 4.05 * k),
			},
			16,
			lean,
			{
				hex("E9FFE6"),
				hex("B8FFDC"),
				cap:Lerp(Color3.new(1, 1, 1), 0.35),
				cap,
				cap:Lerp(Look.Teal, 0.2),
				cap:Lerp(Look.Teal, 0.3),
			}
		)
	end
	return b:build({ smooth = 60, name = "Shroom" })
end

local templates: { [string]: MeshPart } = {}
local sway: { { part: MeshPart, base: CFrame, phase: number, amount: number, trunk: boolean } } = {}
local shrooms: { { part: MeshPart, light: PointLight?, base: CFrame, lit: number } } = {}
local trees: { { part: MeshPart, base: CFrame, x: number, z: number, r: number, bend: Vector2 } } = {}
Flora.trees = trees

function Flora.sculpt()
	templates = Mesh.all({
		tree1 = function()
			return treeMesh(1.3, 5, 6)
		end,
		tree2 = function()
			return treeMesh(4.9, 4, 5)
		end,
		tree3 = function()
			return treeMesh(8.2, 6, 5)
		end,
		stump1 = stumpMesh,
		rock1 = function()
			return rockMesh(1.5, 1)
		end,
		rock2 = function()
			return rockMesh(6.5, 1.5)
		end,
		log1 = logMesh,
		log2 = logMesh,
		fern1 = function()
			return fernMesh(2, 9, 3)
		end,
		fern2 = function()
			return fernMesh(7, 7, 4.2)
		end,
		shroom1 = function()
			return shroomMesh(1, hex("58E6B6"))
		end,
		shroom2 = function()
			return shroomMesh(5, hex("4CC9D8"))
		end,
	})
end

function Flora.template(name: string): MeshPart?
	return templates[name]
end

function Flora.plant(props: { any }, land: any, parent: Instance)
	local count = 0
	for _, p in props do
		local t = templates[p.kind .. p.v] or templates[p.kind .. "1"]
		if t then
			local y = land.height(p.x, p.z)
			local cf = CFrame.new(p.x, y, p.z) * CFrame.Angles(0, -p.r, 0)
			if p.kind == "fern" then
				cf = CFrame.new(p.x, y - 0.25, p.z) * CFrame.Angles(0, -p.r, 0)
			end
			local part = Mesh.place(t, cf, nil, p.s)
			part.CastShadow = p.kind == "tree" or p.kind == "stump"
			part.Parent = parent
			p.part = part
			if p.kind == "tree" then
				table.insert(
					trees,
					{ part = part, base = part.CFrame, x = p.x, z = p.z, r = 4.4 * p.s, bend = Vector2.zero }
				)
			elseif p.kind == "fern" then
				table.insert(
					sway,
					{ part = part, base = part.CFrame, phase = p.x * 0.07 + p.z * 0.05, amount = 0.05, trunk = false }
				)
			elseif p.kind == "shroom" then
				local light: PointLight? = nil
				if p.s > 0.85 then
					light = Instance.new("PointLight")
					light.Color = Look.Glow
					light.Range = 15
					light.Brightness = 0.9
					light.Shadows = false
					light.Parent = part
				end
				table.insert(shrooms, { part = part, light = light, base = part.CFrame, lit = 0 })
			end
			count += 1
			if count % 60 == 0 then
				RunService.Heartbeat:Wait()
			end
		end
	end
end

-- Things that brush past: { pos, radius, push }. Ferns lean away, mushrooms flare, trunks shudder.
local moveParts: { BasePart } = {}
local moveFrames: { CFrame } = {}
local nearSway: { number } = {}
local nearShrooms: { number } = {}
local bentTrees: { [number]: boolean } = {}
local bentCount = 0
local lastNearEye = Vector3.new(1e9, 1e9, 1e9)
local shroomClock = 0
local cursor = 0

local function refreshNear(eye: Vector3)
	lastNearEye = eye
	table.clear(nearSway)
	table.clear(nearShrooms)
	local ex, ey, ez = eye.X, eye.Y, eye.Z
	for i, s in sway do
		local p = s.base.Position
		local dx, dy, dz = p.X - ex, p.Y - ey, p.Z - ez
		if dx * dx + dy * dy + dz * dz < 146 * 146 then
			table.insert(nearSway, i)
		end
	end
	for i, s in shrooms do
		local p = s.base.Position
		local dx, dy, dz = p.X - ex, p.Y - ey, p.Z - ez
		if dx * dx + dy * dy + dz * dz < 176 * 176 then
			table.insert(nearShrooms, i)
		end
	end
end

function Flora.step(dt: number, eye: Vector3, movers: { { pos: Vector3, r: number, heavy: boolean } })
	local now = os.clock()
	table.clear(moveParts)
	table.clear(moveFrames)
	if (eye - lastNearEye).Magnitude > 14 then
		refreshNear(eye)
	end
	local ex, ey, ez = eye.X, eye.Y, eye.Z
	local cam = workspace.CurrentCamera
	local look = if cam then cam.CFrame.LookVector * Vector3.new(1, 0, 1) else Vector3.zero
	look = if look.Magnitude > 0.05 then look.Unit else Vector3.zero
	local nearCount = #nearSway
	if nearCount > 0 then
		local budget = math.min(nearCount, 260)
		for _ = 1, budget do
			cursor = cursor % nearCount + 1
			local s = sway[nearSway[cursor]]
			local p = s.base.Position
			local dx, dy, dz = p.X - ex, p.Y - ey, p.Z - ez
			if dx * dx + dy * dy + dz * dz < 130 * 130 then
				local a = sin(now * 1.3 + s.phase) * s.amount + sin(now * 3.1 + s.phase * 3) * s.amount * 0.3
				local cf: CFrame = s.base * CFrame.Angles(a, 0, a * 0.7)
				for _, m in movers do
					local mx, mz = p.X - m.pos.X, p.Z - m.pos.Z
					local lim = m.r + 5
					local d2 = mx * mx + mz * mz
					if d2 < lim * lim and d2 > 0.01 then
						local dist = math.sqrt(d2)
						local k = (1 - dist / lim) * 1.1
						local axis = Vector3.new(mz / dist, 0, -mx / dist)
						cf = CFrame.new(p) * CFrame.fromAxisAngle(axis, k) * s.base.Rotation
					end
				end
				-- A fern between the lens and the hunter ducks out of the picture.
				local dot = math.clamp(dx * look.X + dz * look.Z, 0, 13)
				local ox, oz = dx - look.X * dot, dz - look.Z * dot
				local off = math.sqrt(ox * ox + oz * oz)
				local duck = math.clamp((s.part.Size.X * 0.5 + 2.5 - off) / 2.5, 0, 1)
				if duck > 0 then
					cf = CFrame.new(0, -s.part.Size.Y * 0.9 * duck, 0) * cf
				end
				table.insert(moveParts, s.part)
				table.insert(moveFrames, cf)
			end
		end
	end
	shroomClock += dt
	local pulseShrooms = shroomClock >= 0.05
	if pulseShrooms then
		shroomClock = 0
	end
	for _, idx in nearShrooms do
		local s = shrooms[idx]
		local p = s.base.Position
		local dx, dy, dz = p.X - ex, p.Y - ey, p.Z - ez
		if dx * dx + dy * dy + dz * dz < 160 * 160 then
			local want = 0
			for _, m in movers do
				local mx, my, mz = m.pos.X - p.X, m.pos.Y - p.Y, m.pos.Z - p.Z
				local lim = m.r + 9
				if mx * mx + my * my + mz * mz < lim * lim then
					want = 1
					break
				end
			end
			if want ~= 0 or s.lit > 0.001 then
				s.lit += (want - s.lit) * math.min(1, dt * (if want > s.lit then 9 else 1.2))
				if want == 0 and s.lit < 0.002 then
					s.lit = 0
				end
			end
			if s.light and (pulseShrooms or s.lit > 0.001) then
				local pulse = 0.5 + 0.5 * sin(now * 1.6 + p.X)
				local bright = 0.55 + pulse * 0.45 + s.lit * 1
				local rng = 14 + s.lit * 5
				if math.abs(s.light.Brightness - bright) > 0.01 then
					s.light.Brightness = bright
				end
				if math.abs(s.light.Range - rng) > 0.05 then
					s.light.Range = rng
				end
			end
			if s.lit > 0.02 then
				table.insert(moveParts, s.part)
				table.insert(moveFrames, s.base * CFrame.Angles(0, 0, sin(now * 14) * 0.1 * s.lit))
			end
		end
	end
	local hasHeavy = false
	for _, m in movers do
		if m.heavy then
			hasHeavy = true
			break
		end
	end
	if hasHeavy or bentCount > 0 then
		for i, t in trees do
			local want = Vector2.zero
			if hasHeavy then
				for _, m in movers do
					if m.heavy then
						local tx, tz = t.x - m.pos.X, t.z - m.pos.Z
						local lim = m.r + t.r + 7
						local d2 = tx * tx + tz * tz
						if d2 < lim * lim and d2 > 0.01 then
							local dist = math.sqrt(d2)
							want += Vector2.new(tx / dist, tz / dist) * (1 - dist / lim) * 0.16
						end
					end
				end
			end
			if want ~= Vector2.zero or bentTrees[i] then
				t.bend = t.bend:Lerp(want, math.min(1, dt * 5))
				local mag = t.bend.Magnitude
				if mag > 0.002 then
					if not bentTrees[i] then
						bentTrees[i] = true
						bentCount += 1
					end
					local foot = Vector3.new(t.x, t.base.Position.Y - t.part.Size.Y / 2, t.z)
					local turn = CFrame.fromAxisAngle(Vector3.new(t.bend.Y / mag, 0, -t.bend.X / mag), mag)
					table.insert(moveParts, t.part)
					table.insert(moveFrames, CFrame.new(foot) * turn * CFrame.new(-foot) * t.base)
				elseif bentTrees[i] then
					t.bend = Vector2.zero
					bentTrees[i] = nil
					bentCount -= 1
					table.insert(moveParts, t.part)
					table.insert(moveFrames, t.base)
				end
			end
		end
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Flora
