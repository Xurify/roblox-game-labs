--!strict
--!native
--[[ The Lantern Fish: larger than the bus, and it likes light. The water turns dark, a small pale lamp comes swimming, and
behind the lamp there is somebody. Every light off, until it has passed.
  right: it looks in at the windows, sees nothing to eat, yawns, and swims on.
  wrong: it presses its nose against the glass, one lamp goes out with a gulp, and it leaves with a hiccup of bubbles. ]]
local Ink = require(game:GetService("ReplicatedStorage").Shared.Sim.Ink)
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Look = require(script.Parent.Parent.Road.Look)
local Pictures = require(script.Parent.Parent.Water.Pictures)
local Body = require(script.Parent.LanternFishBody)

local It = {}
It.__index = It
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local sin, clamp = math.sin, math.clamp
local WARM, LIGHT = c(255, 164, 92), c(255, 214, 184)
local LAMP, FACE = 1.25, 1.15
local ROOT, HANG, HINGE = Body.ROOT, Body.HANG, Body.HINGE

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- turns `turn` around a place
local function about(at: Vector3, turn: CFrame): CFrame
	return cf(at) * turn * cf(-at)
end

function It.load()
	Body.load()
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
		local list = Body.load()
		if self.gone then
			return
		end
		local function add(key: string, from: string, at: CFrame)
			local t = list[from]
			if not t then
				return
			end
			local p = t:Clone()
			p.CastShadow = false
			p.Parent = self.box
			local offset = cf(t:GetAttribute("Offset") :: Vector3)
			local bones: { [string]: { bone: Bone, at: Vector3 } } = {}
			for _, b in (p :: Instance):GetChildren() do
				if b:IsA("Bone") then
					bones[b.Name] = { bone = b, at = b.Position }
				end
			end
			self.parts[key] = { part = p, at = at, offset = offset, bones = bones }
		end
		add("Body", "Body", CFrame.identity)
		add("Stalk", "Stalk", CFrame.identity)
		for side = -1, 1, 2 do
			local eye = Body.eyeAt(side)
			add("Eye" .. side, "Eye", eye)
			add("Lid" .. side, "Lid", eye)
			add("Under" .. side, "Under", eye)
		end
		for _, fin in Body.fins do
			add(fin.name, fin.name, fin.at)
			if string.sub(fin.name, -1) == "1" then
				-- the same fin on the other side: its front goes to the back, which nobody sees
				local x, y = fin.at.XVector, fin.at.YVector
				local over = v3(-1, 1, 1)
				add(
					string.sub(fin.name, 1, -2) .. "-1",
					fin.name,
					CFrame.fromMatrix(fin.at.Position * over, x * over, y * over)
				)
			end
		end
		-- a small bright heart inside a bulb you can see into
		local lure = (list.Core and list.Core:Clone() or Instance.new("MeshPart")) :: MeshPart
		lure.Name, lure.Color, lure.CastShadow = "Lure", c(242, 136, 70), false
		lure.Parent = self.box
		if list.Bulb then
			local bulb = list.Bulb:Clone()
			bulb.Color, bulb.Transparency, bulb.CastShadow = c(212, 106, 50), 0.35, false
			bulb.Parent = self.box
			self.bulb = bulb
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = LIGHT, 34, LAMP
		l.Parent = lure
		-- its own lamp shines in its face: that is what you see from the bus
		local glow = Instance.new("Part")
		glow.Name = "Glow"
		glow.Size, glow.Transparency = Vector3.one, 1
		glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CanTouch, glow.CastShadow = true, false, false, false, false
		glow.Parent = self.box
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness = LIGHT, 38, FACE
		g.Parent = glow
		self.glow, self.face = glow, g
		local gui = Instance.new("BillboardGui")
		gui.Size, gui.LightInfluence, gui.Brightness = UDim2.fromScale(11, 11), 0, 1
		gui.MaxDistance = 600
		local halo = Instance.new("ImageLabel")
		halo.BackgroundTransparency, halo.Size = 1, UDim2.fromScale(1, 1)
		halo.ImageColor3, halo.ImageTransparency = WARM, 0.5
		local soft = Pictures.soft()
		if soft then
			(halo :: any).ImageContent = soft
		end
		halo.Parent = gui
		gui.Parent = lure
		self.lure, self.light, self.halo = lure, l, halo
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
	-- where it wants to be, how dark the water is, how far its eyes are shut
	local to, dark, shut, turn = v3(-46, 20, -190), 0.8, 0.45, 0.12
	if mode == "here" then
		-- it stops beside the bus and looks in at the windows, its lamp almost at the glass
		to, dark, shut = v3(-46, 6.5 + sin(now * 0.7), -5 + sin(now * 0.4) * 9), 1, 0.25
		turn = -1.4
	elseif mode == "right" then
		-- nothing here. It yawns and goes
		to = if t < 1.6 then v3(-46, 8.5, -4) else v3(-52, 26, 150)
		dark, shut = 1 - smooth((t - 2) / 3), if t < 2.4 then 0.45 + 0.7 * smooth(t / 0.8) else 0.5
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
	-- a yawn before it leaves, a round mouth when it has swallowed the lamp
	local open = 0
	if mode == "right" then
		open = smooth(t / 0.7) * (1 - smooth((t - 1.7) / 0.8))
	elseif mode == "wrong" then
		open = 0.42 * smooth(t / 0.4) * (1 - smooth((t - 1.4) / 0.5))
	end
	-- one long bend runs through the body to the tail, the fins follow a little later
	local tail1 = about(Body.JOINTS[1], ang(0, sin(now * 1.5 - 0.3) * 0.09, 0))
	local tail2 = tail1 * about(Body.JOINTS[2], ang(0, sin(now * 1.5 - 0.9) * 0.2, 0))
	local breath = sin(now * 0.9) * 0.012
	local pose: { [string]: CFrame } = {
		Jaw = about(HINGE, ang(-0.25 * open + breath, 0, 0)),
		Snout = about(v3(0, 2, -8), ang(0.1 * open, 0, 0)),
		Tail1 = tail1,
		Tail2 = tail2,
	}
	local nod = about(ROOT, ang(sin(now * 1.1) * 0.035, sin(now * 0.8) * 0.05, 0))
	for key, p in self.parts do
		local at = p.at
		if key == "Body" then
			for name, bend in pose do
				local b = p.bones[name]
				if b then
					b.bone.CFrame = p.offset:Inverse() * bend * p.offset * cf(b.at)
				end
			end
		elseif key == "TailFin" then
			at = tail2 * at
		elseif key == "Stalk" then
			at = nod
		elseif string.sub(key, 1, 3) == "Lid" then
			at *= ang(math.max(-0.88, 0.95 - 1.85 * self.shut), 0, 0)
		elseif string.sub(key, 1, 5) == "Under" then
			at *= ang(-0.86, 0, 0) * ang(0, 0, math.pi)
		elseif string.sub(key, 1, 7) == "SideFin" then
			local side = if key == "SideFin1" then 1 else -1
			at *= ang(0, side * (sin(now * 1.5 + 1) * 0.2 - 0.08), 0)
		end
		if p.bones.TipA then
			-- a slow ripple along the edge
			local late = #key
			p.bones.TipA.bone.CFrame = cf(p.bones.TipA.at) * ang(0, sin(now * 1.7 + late) * 0.2, 0)
			p.bones.TipB.bone.CFrame = cf(p.bones.TipB.at) * ang(0, sin(now * 1.7 + late - 1.3) * 0.2, 0)
		end
		p.part.CFrame = base * at * p.offset
	end
	if self.lure then
		local lamp = base * nod * cf(HANG)
		self.lure.CFrame = lamp
		if self.bulb then
			self.bulb.CFrame = lamp
		end
		local burn = Ink.lamp(self.ink)
		self.light.Brightness = (LAMP + sin(now * 2.3) * 0.15) * burn
		self.face.Brightness = FACE * burn
		self.halo.ImageTransparency = 0.5 - 0.25 * self.ink
		self.glow.CFrame = base * cf(0, 5, -36)
	end
	return (mode == "right" or mode == "wrong") and t > 7
end
function It.destroy(self: any)
	self.gone = true
	-- whatever happens, the water does not stay dark
	local from = self.ink
	self.ink = 0
	Fx.run(function(dt)
		from = math.max(0, from - dt * 0.8)
		Look.under(Look.wet, from)
		return from <= 0
	end)
end

return It
