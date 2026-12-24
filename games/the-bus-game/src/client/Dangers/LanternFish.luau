--!strict
--!native
--[[ The Lantern Fish: larger than the bus, and it likes light. The water turns black, a small pale lamp comes swimming, and
behind the lamp there is somebody. Every light off, until it has passed.
  right: it looks in at the windows, sees nothing to eat, yawns, and swims on.
  wrong: it presses its nose against the glass, one lamp goes out with a gulp, and it leaves with a hiccup of bubbles. ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Look = require(script.Parent.Parent.Road.Look)

local It = {}
It.__index = It
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local sin, clamp, pi = math.sin, math.clamp, math.pi
local SKIN, BELLY, FIN, DARK = c(84, 96, 156), c(160, 172, 208), c(118, 112, 182), c(20, 20, 38)
local PEARL = c(232, 240, 255)
local made: { [string]: MeshPart }? = nil

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- looks along -Z. A round, sleepy face; no teeth
local function carve(): { [string]: MeshPart }
	if made then
		return made
	end
	local list: { [string]: MeshPart } = {}
	local function keep(name: string, b: any, o: any?)
		local q = o or { smooth = 70 }
		q.name = name
		local p = b:build(q)
		if p then
			list[name] = p
		end
	end
	local body = Mesh.new()
	body:blob(v3(27, 24, 46), 4, nil, SKIN, function(d: Vector3): number
		return 1 - 0.36 * math.max(0, d.Z) ^ 1.6 + 0.05 * math.max(0, -d.Z)
	end)
	body:paint(function(p: Vector3): Color3
		return BELLY:Lerp(SKIN, smooth((p.Y + 5.5 + sin(p.Z * 0.35) * 0.8) / 5))
	end)
	-- brow, stalk of the lamp, lips
	body:tube(Mesh.curve({ v3(0, 9.5, -12), v3(0, 16, -17), v3(0, 18.5, -25), v3(0, 15.5, -32) }, 6), 0.62, 10, FIN)
	for _, y in { 0, -1.5 } do
		local lip = {}
		for i = 0, 14 do
			local a = (i / 14 - 0.5) * 1.7
			lip[i + 1] = v3(sin(a) * 9.4, -4.4 + y + (1 - math.cos(a)) * 4.4, -math.cos(a) * 20.6 - 1.7)
		end
		body:tube(lip, 0.85, 10, BELLY:Lerp(FIN, 0.45))
	end
	keep("Body", body)
	local tail = Mesh.new()
	for side = -1, 1, 2 do
		tail:blob(v3(1.6, 13, 9), 2, cf(0, side * 5, 5) * ang(side * -0.62, 0, 0), FIN)
	end
	keep("Tail", tail)
	local fin = Mesh.new()
	fin:blob(v3(11, 1.2, 7), 2, cf(5, 0, 0), FIN)
	keep("Fin", fin)
	local eye = Mesh.new()
	eye:blob(v3(6.6, 6.6, 4), 3, nil, c(222, 230, 240))
	eye:blob(v3(4.4, 4.6, 2.6), 3, cf(0, -0.1, -1.05), DARK)
	keep("Eye", eye, { smooth = 180, reflectance = 0.12 })
	local shine = Mesh.new()
	shine:blob(v3(1.7, 1.7, 0.8), 2, cf(-0.9, 1.1, -2.2), c(255, 255, 255))
	shine:blob(v3(0.8, 0.8, 0.5), 2, cf(0.8, -0.9, -2.2), c(255, 255, 255))
	keep("Shine", shine, { smooth = 180, material = Enum.Material.Neon })
	local lid = Mesh.new()
	lid:blob(v3(7.2, 7.2, 4.8), 3, nil, SKIN)
	keep("Lid", lid)
	-- pale freckles along its side
	local dots = Mesh.new()
	for side = -1, 1, 2 do
		for i = 0, 8 do
			local z = -7 + i * 2.9
			local r = 13.2 * math.sqrt(math.max(0.05, 1 - (z / 23) ^ 2)) * (1 - 0.3 * math.max(0, z / 23) ^ 1.6)
			dots:blob(
				Vector3.one * (0.95 - i * 0.05),
				1,
				cf(side * (r + 0.05), 0.4 + sin(i * 1.3) * 0.7, z),
				c(120, 150, 210)
			)
		end
	end
	keep("Dots", dots, { smooth = 180, material = Enum.Material.Neon })
	made = list
	return list
end
function It.load()
	carve()
end

function It.new(kit: any, _: any, box: Instance): any
	local self: any = setmetatable({}, It)
	self.kit, self.box = kit, box
	self.t, self.mode, self.ink, self.shut = 0, "near", 0, 0.45
	self.at, self.yaw = v3(-46, 24, -250), 0
	self.parts = {}
	return self
end
function It.sign(self: any)
	self.kit.sound("danger_lantern", v3(-20, 6, -60))
	task.spawn(function()
		local list = carve()
		if self.gone then
			return
		end
		local function add(key: string, from: string, at: CFrame, color: Color3?)
			local t = list[from]
			if t then
				local p = t:Clone()
				p.CastShadow = false
				p.Color = color or p.Color
				p.Parent = self.box
				self.parts[key] = { part = p, at = at, offset = cf(t:GetAttribute("Offset") :: Vector3) }
			end
		end
		add("Body", "Body", CFrame.identity)
		add("Tail", "Tail", cf(0, 0, 19))
		add("Dots", "Dots", CFrame.identity)
		for side = -1, 1, 2 do
			local eye = cf(side * 9.2, 3.6, -14.4) * ang(0.06, side * -0.66, 0)
			add("Eye" .. side, "Eye", eye)
			add("Shine" .. side, "Shine", eye)
			add("Lid" .. side, "Lid", eye)
			add("Fin" .. side, "Fin", cf(side * 11, -4, -1) * (if side < 0 then ang(0, pi, 0) else CFrame.identity))
		end
		local lure = Instance.new("Part")
		lure.Name = "Lure"
		lure.Shape = Enum.PartType.Ball
		lure.Material = Enum.Material.Neon
		lure.Color = PEARL
		lure.Size = Vector3.one * 3.2
		lure.Anchored, lure.CanCollide, lure.CanQuery, lure.CanTouch, lure.CastShadow = true, false, false, false, false
		lure.Parent = self.box
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = PEARL, 34, 1.5
		l.Parent = lure
		-- its own lamp shines in its face: that is what you see from the bus
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Size, glow.Transparency = Vector3.one, 1
		glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch, glow.CastShadow = true, false, false, false, false
		glow.Parent = self.box
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness = PEARL, 40, 2.2
		g.Parent = glow
		self.glow = glow
		local gui = Instance.new("BillboardGui")
		gui.Size, gui.LightInfluence, gui.Brightness = UDim2.fromScale(12, 12), 0, 1.4
		gui.MaxDistance = 600
		local halo = Instance.new("ImageLabel")
		halo.BackgroundTransparency, halo.Size = 1, UDim2.fromScale(1, 1)
		halo.Image, halo.ImageColor3, halo.ImageTransparency =
			"rbxasset://textures/particles/sparkles_main.dds", PEARL, 0.35
		halo.Parent = gui
		gui.Parent = lure
		self.lure, self.light = lure, l
	end)
end
function It.here(self: any)
	self.mode, self.t = "here", 0
	self.kit.sound("danger_lantern_near", v3(-14, 6, -10))
end
function It.right(self: any)
	self.mode, self.t = "right", 0
	self.kit.sound("danger_lantern_by", v3(-14, 6, 0))
end
function It.wrong(self: any)
	self.mode, self.t = "wrong", 0
	self.kit.sound("danger_lantern_gulp", v3(-9, 6, -4))
end
function It.step(self: any, dt: number): boolean
	self.t += dt
	local t, now = self.t, os.clock()
	local mode = self.mode
	-- where it wants to be, how black the water is, how far its eyes are shut
	local to, dark, shut, turn = v3(-46, 20, -190), 0.8, 0.45, 0.12
	if mode == "here" then
		-- it stops beside the bus and looks in at the windows, its lamp almost at the glass
		to, dark, shut = v3(-46, 6.5 + sin(now * 0.7), -5 + sin(now * 0.4) * 9), 1, 0.25
		turn = -1.4
	elseif mode == "right" then
		-- nothing here. It yawns and goes
		to = if t < 1.6 then v3(-46, 7, -4) else v3(-52, 26, 150)
		dark, shut = 1 - smooth((t - 2) / 3), if t < 2.4 then 0.45 + 0.55 * smooth(t / 0.9) else 0.5
		turn = if t < 1.6 then -1.4 else -2.9
	elseif mode == "wrong" then
		to = if t < 1.5 then v3(-37, 7, -4) else v3(-60, 28, 150)
		dark, shut = 1 - smooth((t - 2) / 3), if t < 1.2 then 0 else 0.9
		turn = if t < 1.5 then -1.5 else -2.9
	end
	local quick = if mode == "near" then 0.42 elseif mode == "here" then 0.85 elseif t < 1.6 then 1.6 else 0.55
	self.at = self.at:Lerp(to, 1 - math.exp(-dt * quick))
	self.yaw += (turn - self.yaw) * (1 - math.exp(-dt * 1.3))
	self.ink += (dark - self.ink) * (1 - math.exp(-dt * 1.1))
	self.shut += (shut - self.shut) * (1 - math.exp(-dt * 5))
	Look.under(Look.wet, self.ink)
	local wag = sin(now * 1.5)
	-- it swims along our left side with its face to the front, a little turned to the windows
	local base = cf(self.at) * ang(sin(now * 0.6) * 0.04, self.yaw, wag * 0.02)
	for key, p in self.parts do
		local at = p.at
		if key == "Tail" then
			at *= ang(0, wag * 0.42, 0)
		elseif string.sub(key, 1, 3) == "Fin" then
			at *= ang(0, 0, sin(now * 1.5 + 1) * 0.3 - 0.3)
		elseif string.sub(key, 1, 3) == "Lid" then
			-- the lid slides down over the eye
			at *= cf(0, 3.4 * (1 - self.shut) + 0.6, 0.9 * (1 - self.shut) - 0.25)
		end
		p.part.CFrame = base * at * p.offset
	end
	if self.lure then
		local sway = v3(sin(now * 1.1) * 1.6, sin(now * 1.7) * 0.8, 0)
		self.lure.CFrame = base * cf(v3(0, 14.2, -33) + sway)
		self.light.Brightness = 1.5 + sin(now * 5) * 0.2
		self.glow.CFrame = base * cf(0, 6, -37)
	end
	return (mode == "right" or mode == "wrong") and t > 7
end
function It.destroy(self: any)
	self.gone = true
	-- whatever happens, the water does not stay black
	local from = self.ink
	self.ink = 0
	Fx.run(function(dt)
		from = math.max(0, from - dt * 0.8)
		Look.under(Look.wet, from)
		return from <= 0
	end)
end

return It
