--!strict
--!native
--[[ Pieces: what the later dangers are carved of (Substitute, OtherBus, FalseStation, Eye, Light). Each is made once and cloned.
  Pieces.load({ "Heron", ... })      carves them, waits until they are there
  Pieces.put(name, parent) -> { part, off }?     p:move(at) puts it where it belongs ]]
local Client = script.Parent.Parent
local Craft = require(Client.Places.Kit.Craft)
local Mesh = require(Client.Kit.Mesh)
local Wreck = require(Client.Places.Spots.Wreck)

local Pieces = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local c = Color3.fromRGB
type B = Craft.B

local PLUM, WOOL, SKIRT, COLLAR = c(112, 70, 104), c(146, 98, 130), c(76, 66, 88), c(246, 234, 206)
local FEATHER, PALE, CREST, BEAK, DARK =
	c(132, 152, 176), c(206, 214, 222), c(58, 66, 92), c(222, 158, 84), c(38, 32, 42)
local SKIN, BELLY, FLECK = c(46, 88, 108), c(108, 150, 156), c(136, 186, 186)
local STONE, CORAL, ROOF = c(238, 226, 202), c(206, 92, 74), c(70, 92, 120)

-- a ring of the coat: how high, how wide, how deep
local COAT = {
	{ 0.35, 2.3, 2.1 },
	{ 0.6, 2.42, 2.2 },
	{ 1.6, 2.2, 2 },
	{ 2.9, 1.86, 1.66 },
	{ 3.9, 1.74, 1.5 },
	{ 4.9, 1.84, 1.46 },
	{ 5.7, 1.6, 1.26 },
	{ 6.2, 1.02, 0.94 },
	{ 6.45, 0.6, 0.6 },
}
local MAKE: { [string]: () -> MeshPart? } = {
	-- a heron in a long cardigan. Feet at y = 0, she looks to -Z. The neck and the head are parts of their own
	Heron = function()
		return Craft.piece("Heron", "felt", function(b: B)
			local rings, cols = {} :: { { Vector3 } }, {} :: { Color3 }
			for i, r in COAT do
				rings[i] = Mesh.ring(cf(0, r[1], 0) * ang(pi / 2, 0, 0), r[2], r[3], 28)
				cols[i] = if r[1] < 2.95 then SKIRT else PLUM
			end
			b:loft(rings, cols)
			-- the hem of the cardigan, a knitted edge down the front, five buttons
			b:loft({
				Mesh.ring(cf(0, 2.7, 0) * ang(pi / 2, 0, 0), 2.08, 1.9, 28),
				Mesh.ring(cf(0, 3.1, 0) * ang(pi / 2, 0, 0), 2.06, 1.84, 28),
			}, { WOOL, WOOL })
			for i = 0, 4 do
				local y = 3.2 + i * 0.6
				b:blob(v3(0.2, 0.2, 0.1), 2, cf(0, y, -0.94 + math.abs(i - 1.6) * 0.03), COLLAR)
			end
			-- a scarf, wound round twice, one end down
			for i = 0, 1 do
				local ring = {}
				for k = 0, 20 do
					local a = k / 20 * 2 * pi
					ring[k + 1] =
						v3(cos(a) * (0.62 - i * 0.05), 6.2 + i * 0.34 + sin(a + i) * 0.06, sin(a) * (0.6 - i * 0.05))
				end
				b:tube(ring, 0.25, 10, c(222, 170, 84))
			end
			b:tube(
				Mesh.curve({ v3(0.3, 6.2, -0.6), v3(0.44, 5.6, -0.98), v3(0.5, 4.9, -1.06) }, 5),
				0.2,
				8,
				c(222, 170, 84)
			)
			for _, e in { -1, 1 } do
				-- wings, folded in front of her as hands would be
				b:tube(
					Mesh.curve({
						v3(e * 0.42, 5.72, 0),
						v3(e * 0.95, 5.3, 0),
						v3(e * 1.24, 4.5, -0.2),
						v3(e * 0.8, 4.1, -0.94),
					}, 7),
					function(t: number)
						return 0.38 - t * 0.12
					end,
					12,
					WOOL
				)
				-- long feathers round the edge of the book, not round hands: two balls there looked like a chest
				for i = 0, 2 do
					local y = 3.96 + i * 0.2
					b:tube(
						Mesh.curve(
							{ v3(e * 0.8, y - 0.04, -0.92), v3(e * 0.76, y, -1.3), v3(e * 0.42, y + 0.05, -1.42) },
							5
						),
						0.12,
						8,
						FEATHER
					)
				end
			end
			-- the register, held against the coat
			local book = cf(0, 4.3, -1.22) * ang(-0.25, 0, 0.06)
			b:box(v3(1.3, 1.6, 0.2), 0.06, book, c(58, 104, 96))
			b:box(v3(1.18, 1.48, 0.16), 0.03, book * cf(0.06, 0, 0.05), COLLAR)
			b:box(v3(0.7, 0.44, 0.06), 0.02, book * cf(0, 0.2, -0.1), COLLAR)
		end, { low = 0.82, high = 1.05, under = 0.2, grain = 0.04 })
	end,
	HeronFoot = function()
		return Craft.piece("HeronFoot", "soft", function(b: B)
			b:blob(v3(0.62, 0.42, 1), 3, cf(0, 0.2, -0.16), c(94, 62, 58))
			b:tube({ v3(0, 0.3, 0.1), v3(0, 1.2, 0.1) }, 0.13, 8, BEAK)
		end)
	end,
	-- one smooth neck, bent like a swan's: from the scarf (the origin) to the back of the head at 0, 2.9, -1.2
	HeronNeck = function()
		return Craft.piece("HeronNeck", "felt", function(b: B)
			b:tube(
				Mesh.curve({
					v3(0, -0.5, 0),
					v3(0, 0.6, 0.22),
					v3(0, 1.8, 0.44),
					v3(0, 2.86, 0.22),
					v3(0, 3.26, -0.5),
					v3(0, 2.96, -1.16),
				}, 8),
				function(t: number)
					return 0.52 - 0.18 * sin(math.min(1, t * 1.25) * pi / 2)
				end,
				20,
				FEATHER
			)
			-- pale in front, blue behind and towards the head
			b:paint(function(p: Vector3): Color3
				local k = clamp((0.34 - p.Z) * 1.5, 0, 1) * clamp((2.9 - p.Y) / 1.4, 0, 1)
				return FEATHER:Lerp(PALE, k * 0.85)
			end)
		end, { low = 0.9, high = 1.04, under = 0.12, grain = 0.02 })
	end,
	-- the middle of the head at the origin, the beak to -Z
	HeronHead = function()
		return Craft.piece("HeronHead", "felt", function(b: B)
			b:blob(v3(1.36, 1.28, 1.6), 4, nil, FEATHER)
			b:paint(function(p: Vector3): Color3
				return FEATHER:Lerp(PALE, clamp((-0.12 - p.Y - p.Z * 0.2) * 3.2, 0, 1))
			end)
			-- a slim beak, round at its end, with a line where it opens
			b:tube(
				Mesh.curve({ v3(0, -0.08, -0.5), v3(0, -0.12, -1.1), v3(0, -0.2, -1.5), v3(0, -0.28, -1.8) }, 6),
				function(t: number)
					return 0.31 - 0.23 * t ^ 0.8
				end,
				14,
				BEAK
			)
			-- three feathers that never lie flat
			for i = -1, 1 do
				b:tube(
					Mesh.curve({
						v3(i * 0.1, 0.5, -0.3),
						v3(i * 0.16, 0.74, 0.4),
						v3(i * 0.3, 0.52 - math.abs(i) * 0.12, 1.3),
					}, 6),
					function(t: number)
						return 0.12 * (1 - t * 0.6)
					end,
					8,
					CREST
				)
			end
			for _, e in { -1, 1 } do
				-- large calm eyes under a heavy lid that lies close to them
				local eye = cf(e * 0.55, 0.1, -0.42) * ang(0, -e * 0.42, 0)
				b:blob(v3(0.24, 0.48, 0.44), 3, eye, DARK)
				b:blob(v3(0.07, 0.12, 0.11), 2, eye * cf(e * 0.105, 0.0, -0.08), c(255, 246, 226))
				-- round and a little lower at the outer end: sleepy. Lower at the beak she looked angry
				b:blob(
					v3(0.27, 0.2, 0.46),
					3,
					eye * ang(-0.25, 0, 0) * cf(-e * 0.02, 0.17, 0),
					FEATHER:Lerp(CREST, 0.12)
				)
				-- round glasses, one ring close round each eye
				local ring = {}
				for k = 0, 20 do
					local a = k / 20 * 2 * pi
					ring[k + 1] = eye * v3(e * 0.13, cos(a) * 0.36, sin(a) * 0.36)
				end
				b:tube(ring, 0.035, 6, c(214, 172, 104))
			end
			b:tube(
				Mesh.curve({ v3(-0.44, 0.16, -0.78), v3(0, 0.3, -0.86), v3(0.44, 0.16, -0.78) }, 5),
				0.035,
				6,
				c(214, 172, 104)
			)
		end, { low = 0.9, high = 1.05, under = 0.1, grain = 0.02 })
	end,
	-- somebody behind a window of the other bus. All of them are the same one
	Rider = function()
		return Craft.piece("Rider", "soft", function(b: B)
			b:blob(v3(1.5, 1.4, 1.3), 3, cf(0, 0.6, 0), DARK)
			for _, e in { -1, 1 } do
				b:blob(v3(0.42, 0.8, 0.3), 2, cf(e * 0.5, 1.34, 0) * ang(0, 0, -e * 0.3), DARK)
			end
			b:blob(v3(1.7, 1.6, 1.2), 3, cf(0, -0.7, 0), DARK)
		end)
	end,
	RiderArm = function()
		return Craft.piece("RiderArm", "soft", function(b: B)
			b:tube({ v3(0, 0, 0), v3(0, 1.5, 0) }, 0.22, 8, DARK)
			b:blob(v3(0.6, 0.6, 0.4), 2, cf(0, 1.6, 0), DARK)
		end)
	end,
	-- what looks in: a hill of a back, turned to the bus with its -X side. The eye sits in a hollow at the origin
	Flank = function()
		return Craft.piece("Flank", "soft", function(b: B)
			b:blob(v3(26, 40, 76), 4, cf(12.4, 1, 0), SKIN, Mesh.rough(0.018, 1.7, 5))
			b:paint(function(p: Vector3): Color3
				local low = clamp((-p.Y - 4) / 9, 0, 1)
				local col = SKIN:Lerp(BELLY, low * 0.8)
				local n = math.noise(p.Z * 0.42, p.Y * 0.42, 3)
				return if n > 0.36 then col:Lerp(FLECK, clamp((n - 0.36) * 5, 0, 0.6)) else col
			end)
		end, { low = 0.9, high = 1.04, under = 0.12, grain = 0.03 })
	end,
	Iris = function()
		return Craft.piece("Iris", "soft", function(b: B)
			b:blob(v3(3.9, 3.9, 3.9), 4, nil, c(226, 158, 72))
			b:paint(function(p: Vector3): Color3
				local r = v2(p.Y, p.Z).Magnitude / 1.95
				local ray = math.noise(math.atan2(p.Y, p.Z) * 5, 2) * 0.24
				return c(240, 186, 92):Lerp(c(168, 88, 52), clamp(r * r + ray, 0, 1))
			end)
		end, { low = 1, high = 1, under = 0, grain = 0 })
	end,
	Pupil = function()
		return Craft.piece("Pupil", "soft", function(b: B)
			b:blob(v3(0.72, 2, 2), 4, nil, c(24, 26, 40))
			b:blob(v3(0.2, 0.56, 0.56), 3, cf(-0.3, 0.5, -0.36), c(255, 246, 222))
			b:blob(v3(0.2, 0.26, 0.26), 2, cf(-0.3, -0.36, 0.4), c(214, 226, 226))
		end, { low = 1, high = 1, under = 0, grain = 0 })
	end,
	-- half a shell over the eye. It turns about the Z axis: 0 = open, and falls down in front
	Lid = function()
		return Craft.piece("Lid", "soft", function(b: B)
			local rings, cols = {} :: { { Vector3 } }, {} :: { Color3 }
			for i = 0, 12 do
				-- from corner to corner of the eye
				local a = i / 12 * pi
				local ring = {}
				for k = 0, 10 do
					local t = k / 10 * pi / 2
					ring[k + 1] = v3(-cos(t) * 2.2 * sin(a), sin(t) * 2.2 * sin(a), cos(a) * 2.2)
				end
				for k = 10, 0, -1 do
					local t = k / 10 * pi / 2
					table.insert(ring, v3(-cos(t) * 1.99 * sin(a), sin(t) * 1.99 * sin(a), cos(a) * 1.99))
				end
				rings[i + 1], cols[i + 1] = ring, SKIN:Lerp(FLECK, 0.16)
			end
			b:loft(rings, cols)
		end, { low = 0.94, high = 1.04, under = 0.06, grain = 0.02 })
	end,
	-- a small lighthouse. Its foot at y = 0, the light at 17.4
	Tower = function()
		return Craft.piece("Tower", "soft", function(b: B)
			local cols: { Color3 } = {}
			local path = {}
			for i = 0, 14 do
				local t = i / 14
				path[i + 1] = v2(3.2 - 1.3 * t ^ 0.7, t * 15)
				cols[i + 1] = if (i + 1) // 3 % 2 == 1 then CORAL else STONE
			end
			b:lathe(path, 28, nil, cols)
			b:lathe({ v2(0, 15), v2(2.9, 15), v2(3, 15.5), v2(2.6, 15.7), v2(0, 15.7) }, 28, nil, STONE)
			for i = 0, 7 do
				local a = i / 8 * 2 * pi
				b:tube({ v3(cos(a) * 1.6, 15.6, sin(a) * 1.6), v3(cos(a) * 1.6, 19, sin(a) * 1.6) }, 0.12, 6, ROOF)
				b:tube({ v3(cos(a) * 2.7, 15.6, sin(a) * 2.7), v3(cos(a) * 2.7, 16.7, sin(a) * 2.7) }, 0.08, 5, ROOF)
			end
			b:lathe({ v2(2.1, 18.9), v2(2.2, 19.2), v2(1.3, 20.6), v2(0.3, 21.3), v2(0, 21.4) }, 24, nil, ROOF)
			b:blob(Vector3.one * 0.6, 2, cf(0, 21.7, 0), CORAL)
			-- a round door and two windows
			b:blob(v3(1.6, 2.8, 0.5), 3, cf(0, 1.5, 3), c(92, 66, 62))
			for i, y in { 6.4, 10.6 } do
				b:blob(v3(0.9, 1.3, 0.4), 3, cf(0, y, 2.55 - i * 0.24), c(252, 206, 124))
			end
			for i = 0, 10 do
				local a = i / 11 * 2 * pi
				b:blob(
					v3(2.4, 1.6, 2.2) * (0.8 + (i * 7 % 5) * 0.12),
					2,
					cf(cos(a) * 3.8, 0.1, sin(a) * 3.8),
					c(116, 120, 138),
					Mesh.rough(0.12, 1.6, i)
				)
			end
		end, { low = 0.84, high = 1.05, under = 0.18, grain = 0.05 })
	end,
	-- the eyes of the tower that is none: shut, two soft lines
	Asleep = function()
		return Craft.piece("Asleep", "soft", function(b: B)
			for _, e in { -1, 1 } do
				local line = {}
				for i = 0, 8 do
					local t = i / 4 - 1
					line[i + 1] = v3(
						e * 0.95 + t * 0.56,
						-0.3 + t * t * 0.34,
						-t * t * 0.1 - math.abs(e * 0.95 + t * 0.56) * 0.24
					)
				end
				b:tube(line, 0.12, 8, DARK)
			end
		end)
	end,
	Awake = function()
		return Craft.piece("Awake", "soft", function(b: B)
			for _, e in { -1, 1 } do
				b:blob(v3(0.86, 1.04, 0.4), 3, cf(e * 0.95, 0, -0.2), DARK)
				b:blob(v3(0.26, 0.3, 0.16), 2, cf(e * 0.95 - 0.14, 0.24, 0), c(255, 246, 222))
			end
		end)
	end,
	-- the bag that carries the other bus where there is no road
	Bag = function()
		return Craft.piece("Bag", "soft", function(b: B)
			b:blob(v3(17, 13, 34), 4, cf(0, 23, 0), c(74, 66, 96))
			b:paint(function(p: Vector3): Color3
				return if math.floor((math.atan2(p.Y - 23, p.X) + pi) / (pi / 6)) % 2 == 0
					then c(74, 66, 96)
					else c(92, 82, 112)
			end)
			for _, x in { -5, 5 } do
				for _, z in { -10, 0, 10 } do
					b:tube({ v3(x, 12, z), v3(x * 1.25, 19, z) }, 0.1, 5, DARK)
				end
			end
		end, { low = 0.8, high = 1.05, under = 0.2, grain = 0.02 })
	end,
}
for name, make in Wreck.washed() do
	MAKE["Bus" .. name] = make
end

local kept: { [string]: MeshPart } = {}
local busy: { [string]: boolean } = {}
function Pieces.load(names: { string })
	for _, name in names do
		while busy[name] do
			task.wait()
		end
		if kept[name] or not MAKE[name] then
			continue
		end
		busy[name] = true
		local ok, part = pcall(MAKE[name])
		busy[name] = nil
		if ok and part then
			kept[name] = part
		elseif not ok then
			warn("[Dangers] " .. name .. ": " .. tostring(part))
		end
	end
end

export type Piece = { part: MeshPart, off: CFrame, size: Vector3 }
function Pieces.put(name: string, parent: Instance): Piece?
	local t = kept[name]
	if not t then
		return nil
	end
	local p = t:Clone()
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.CFrame = cf(0, -400, 0)
	p.Parent = parent
	return { part = p, off = cf((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero), size = t.Size }
end
function Pieces.move(p: Piece?, at: CFrame)
	if p then
		p.part.CFrame = at * p.off
	end
end

-- a soft light far away. Mist swallows whatever stands behind it, so it is drawn nearer, and smaller by as much
function Pieces.glow(parent: Instance, color: Color3): (at: Vector3, wide: number, k: number) -> ()
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Transparency, p.Size = 1, Vector3.one * 0.1
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence, gui.Brightness, gui.Adornee = 0, 1.5, p
	gui.MaxDistance = 2000
	local rings: { { any } } = {}
	for i, r in { 1, 0.78, 0.58, 0.4, 0.24 } do
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position, f.Size = v2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(r, r)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color:Lerp(c(255, 250, 230), (i - 1) / 5)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = f
		f.Parent = gui
		rings[i] = { f, ({ 0.07, 0.1, 0.18, 0.4, 1 })[i] }
	end
	gui.Parent = p
	p.Parent = parent
	return function(at: Vector3, wide: number, k: number)
		local cam = workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else Vector3.zero
		local way = at - eye
		local far = math.max(way.Magnitude, 1)
		local near = math.min(far, 90 + far * 0.08)
		p.CFrame = cf(eye + way / far * near)
		gui.Size = UDim2.fromScale(wide * near / far, wide * near / far)
		gui.Enabled = k > 0.01
		for _, r in rings do
			r[1].BackgroundTransparency = 1 - r[2] * k
		end
	end
end

return Pieces
