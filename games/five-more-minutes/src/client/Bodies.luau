--!strict
--[[ Everybody's body on this screen: where it is on the way down and up, how it holds a thing, how it lies.
  Bodies.root(id), Bodies.humanoid(id)
  Bodies.set(id, cframe, dt)          this frame, only on this screen
  Bodies.pose(id, phase, ready)       sits up in bed at home
  Bodies.crouch(id, k)                0 upright, 1 flat under a fold
  Bodies.arms(things)                 hands on both sides of what somebody holds
  Bodies.loose(id)                    free again after somebody's arms
  Bodies.under[id] = fold
  Bodies.prepare()                    the night caps and night shirts
  Bodies.cap(id, slot)                everybody wears both, in the colour of their bed; the shirt swings by itself ]]
local Players = game:GetService("Players")

local Mesh = require(script.Parent.Kit.Mesh)
local Make = require(script.Parent.Look.Make)
local Things = require(script.Parent.Look.Things)

local Bodies = {}
Bodies.under = {} :: { [number]: number }

local me = Players.LocalPlayer
local function character(id: number): Model?
	local p = Players:GetPlayerByUserId(id)
	return p and p.Character
end
function Bodies.root(id: number): BasePart?
	local c = character(id)
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function Bodies.humanoid(id: number): Humanoid?
	local c = character(id)
	return c and c:FindFirstChildOfClass("Humanoid")
end

local held: { [number]: boolean } = {} -- anchored here, by us, in somebody's arms
function Bodies.set(id: number, cf: CFrame, dt: number)
	local r = Bodies.root(id)
	if not r then
		return
	end
	if not r.Anchored then
		if id == me.UserId then
			r.Anchored = true
			held[id] = true
		end
		r.AssemblyLinearVelocity = Vector3.zero
	end
	r.CFrame = if held[id] then r.CFrame:Lerp(cf, 1 - math.exp(-dt * 9)) else cf
end
function Bodies.loose(id: number)
	local r = Bodies.root(id)
	if r and held[id] then
		held[id] = nil
		r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, 0, 0)
		r.Anchored = false
	end
end

local CAPS = {
	Color3.fromRGB(240, 112, 88),
	Color3.fromRGB(96, 146, 214),
	Color3.fromRGB(110, 176, 130),
	Color3.fromRGB(240, 184, 90),
}
function Bodies.prepare()
	Make.shape("yourcap", "knit", function(b)
		local V = Vector3.new
		local white, pale = Color3.new(1, 1, 1), Color3.fromRGB(255, 250, 240)
		local path = Mesh.curve({
			V(0, 0, 0),
			V(0, 0.5, 0.05),
			V(0.05, 0.95, 0.25),
			V(0.25, 1.05, 0.7),
			V(0.45, 0.6, 1.05),
			V(0.5, 0.05, 1.12),
		}, 5)
		local cols = {}
		for i = 1, #path do
			table.insert(cols, if i % 6 < 3 then white else Color3.fromRGB(255, 214, 200))
		end
		b:tube(path, function(t)
			return 0.7 * (1 - t) ^ 0.75 + 0.07
		end, 18, cols)
		local rim = {}
		for i = 0, 28 do
			local a = i / 28 * 2 * math.pi
			table.insert(rim, V(math.cos(a) * 0.69, 0.02, math.sin(a) * 0.69))
		end
		b:tube(rim, 0.16, 9, pale)
		b:blob(V(0.44, 0.44, 0.44), 2, CFrame.new(0.52, -0.12, 1.14), pale)
	end, 80, 0.8)
	-- the night shirt, one stud wide and high; it is stretched over whatever body it gets
	local V = Vector3.new
	local down = CFrame.Angles(-math.pi / 2, 0, 0)
	local white, hem, pearl = Color3.new(1, 1, 1), Color3.fromRGB(120, 112, 176), Color3.fromRGB(255, 226, 170)
	Make.shape("nightchest", "flannel", function(b)
		local rings = {}
		for _, q in
			{
				{ 0.6, 0.44, 0.52 },
				{ 0.57, 0.9, 0.96 },
				{ 0.5, 1.1, 1.14 },
				{ 0.2, 1.14, 1.2 },
				{ -0.2, 1.12, 1.18 },
				{ -0.58, 1.12, 1.18 },
			}
		do
			table.insert(rings, Mesh.ring(CFrame.new(0, q[1], 0) * down, q[2], q[3], 32, 7))
		end
		b:loft(rings, white, false, false)
		-- a round collar in two halves, three buttons
		for _, x in { -1, 1 } do
			b:tube(
				Mesh.curve(
					{ V(x * 0.03, 0.5, -0.6), V(x * 0.24, 0.58, -0.46), V(x * 0.3, 0.61, 0), V(0, 0.61, 0.32) },
					4
				),
				0.055,
				8,
				hem
			)
		end
		for i = 0, 2 do
			b:blob(V(0.09, 0.09, 0.07), 1, CFrame.new(0, 0.24 - i * 0.28, -0.605), pearl)
		end
	end, 70, 0.4)
	-- the pair from beside the bed, closed behind: from the back an open one is only a bare heel
	Make.shape("yourslipper", "felt", function(b)
		local C = CFrame.new
		local red, cream = Color3.fromRGB(226, 84, 62), Color3.fromRGB(255, 240, 214)
		-- square enough for a leg made of blocks
		local rings, dyes = {}, {}
		for i, q in
			{
				{ 1.02, 0.5, 0 },
				{ 1.04, 0.62, 0 },
				{ 0.9, 0.68, 0 },
				{ 0.76, 0.66, 0 },
				{ 0.74, 0.6, 0 },
				{ 0.5, 0.62, 0.04 },
				{ 0.2, 0.64, 0.1 },
				{ 0.08, 0.66, 0.12 },
				{ 0.06, 0.7, 0.12 },
				{ -0.04, 0.7, 0.12 },
			}
		do
			table.insert(rings, Mesh.ring(C(0, q[1], q[3]) * down, q[2], q[2] + q[3], 28, 4))
			table.insert(dyes, if i < 5 or i > 8 then cream else red)
		end
		b:loft(rings, dyes, true, true)
		b:blob(V(1.22, 0.8, 1.3), 2, C(0, 0.3, 0.5), red, function(d)
			return if d.Y < -0.2 then 0.7 else 1
		end)
		b:blob(V(1.3, 0.12, 1.4), 2, C(0, 0.02, 0.5), cream)
		b:blob(V(0.4, 0.4, 0.4), 1, C(0, 0.72, 0.86), cream)
	end, 70, 0.5)
	Make.shape("nightskirt", "flannel", function(b)
		local rings, dyes = {}, {}
		for i = 0, 10 do
			local k = i / 10
			local ring = Mesh.ring(
				CFrame.new(0, 0.1 - k, 0) * down,
				1.1 + k * 0.34 + (if i > 8 then 0.04 else 0),
				1.18 + k * 0.66 + (if i > 8 then 0.04 else 0),
				44,
				2.6
			)
			for j, p in ring do
				local a = j / 44 * 2 * math.pi
				local fold = 1 + math.sin(a * 8) * 0.055 * k + math.sin(a * 3 + 1) * 0.03 * k
				ring[j] = V(p.X * fold, p.Y - math.sin(a * 2 + 0.6) * 0.03 * k, p.Z * fold)
			end
			table.insert(rings, ring)
			table.insert(dyes, if i > 8 then hem else white)
		end
		b:loft(rings, dyes, false, false)
		b:shade({ low = 0.8, high = 1.02, grain = 0, tint = Color3.fromRGB(90, 80, 160) })
	end, 70, 0.4)
	Make.shape("nightsleeve", "flannel", function(b)
		local rings, dyes = {}, {}
		for i, q in { { 0.56, 0.7 }, { 0.5, 1.08 }, { 0.1, 1.2 }, { -0.4, 1.36 }, { -0.62, 1.5 }, { -0.72, 1.54 } } do
			table.insert(rings, Mesh.ring(CFrame.new(0, q[1], 0) * down, q[2], q[2], 20, 2.4))
			table.insert(dyes, if i > 4 then hem else white)
		end
		b:loft(rings, dyes, true, false)
	end, 70, 0.4)
end
type Skirt = {
	weld: Weld,
	part: BasePart,
	shoes: { BasePart },
	base: CFrame,
	hip: BasePart,
	last: Vector3,
	lean: Vector3,
	speed: Vector3,
}
local skirts: { [Model]: Skirt } = setmetatable({}, { __mode = "k" }) :: any
local function sew(c: Model, limb: string, key: string, size: Vector3, colour: Color3, at: CFrame?): Weld?
	local to = c:FindFirstChild(limb)
	local p = if to and to:IsA("BasePart") then Make.copy(key, CFrame.identity, nil) else nil
	if not to or not p then
		return nil
	end
	local off = p:GetAttribute("Offset") :: Vector3
	p.Name = "NightShirt"
	p.Size *= size
	p.Color = colour
	p.DoubleSided = true
	p.Anchored = false
	p.Massless = true
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = to :: BasePart, p
	w.C0 = (at or CFrame.identity) * CFrame.new(off * size)
	w.Parent = p
	p.Parent = c
	return w
end
local function shirt(c: Model, slot: number)
	local h = c:FindFirstChildOfClass("Humanoid")
	local chest, hip = c:FindFirstChild("UpperTorso") :: BasePart?, c:FindFirstChild("LowerTorso") :: BasePart?
	local thigh = c:FindFirstChild("LeftUpperLeg") :: BasePart?
	if not h or h.RigType ~= Enum.HumanoidRigType.R15 or not chest or not hip or not thigh then
		return
	end
	-- coats and dresses stay on the hook at night
	for _, a in c:GetChildren() do
		if a:IsA("Accessory") then
			local handle = a:FindFirstChild("Handle")
			if handle and handle:FindFirstChildOfClass("WrapLayer") then
				(handle :: BasePart).LocalTransparencyModifier = 1
				handle:SetAttribute("Hung", true)
			end
		end
	end
	for _, q in c:GetChildren() do
		if q:IsA("Shirt") then
			q.ShirtTemplate = ""
		elseif q:IsA("Pants") then
			q.PantsTemplate = ""
		elseif q:IsA("ShirtGraphic") then
			q.Graphic = ""
		elseif q:IsA("BodyColors") then
			-- under it thin wool, and red stockings: at every step the leg swings out over the slipper
			local wool, red = Color3.fromRGB(196, 206, 238), Color3.fromRGB(206, 74, 58)
			q.TorsoColor3, q.LeftLegColor3, q.RightLegColor3 = wool, red, red
		end
	end
	local colour = Color3.new(1, 1, 1):Lerp(CAPS[slot] or CAPS[1], 0.1)
	local s = chest.Size
	sew(c, "UpperTorso", "nightchest", s, colour)
	local long = hip.Size.Y + thigh.Size.Y * 0.5 -- short enough to see the slippers run
	local w =
		sew(c, "LowerTorso", "nightskirt", Vector3.new(s.X, long, s.Z), colour, CFrame.new(0, hip.Size.Y * 0.5, 0))
	for _, side in { "Left", "Right" } do
		local arm = c:FindFirstChild(side .. "UpperArm") :: BasePart?
		if arm then
			sew(c, side .. "UpperArm", "nightsleeve", arm.Size, colour)
		end
	end
	local shoes: { BasePart } = {}
	for _, side in { "Left", "Right" } do
		local foot = c:FindFirstChild(side .. "Foot") :: BasePart?
		if foot then
			local k = foot.Size.X * 0.98
			local at = CFrame.new(0, -foot.Size.Y * 0.5, -0.16 * k) * CFrame.Angles(0, math.pi, 0)
			local shoe = sew(c, side .. "Foot", "yourslipper", Vector3.one * k, Color3.new(1, 1, 1), at)
			if shoe then
				foot.Transparency = 1
				table.insert(shoes, shoe.Part1 :: BasePart)
			end
		end
	end
	if w then
		local part = w.Part1 :: BasePart
		skirts[c] = {
			weld = w,
			part = part,
			shoes = shoes,
			base = w.C0,
			hip = hip,
			last = hip.Position,
			lean = Vector3.zero,
			speed = Vector3.zero,
		}
	end
end
-- the hem stays behind when you run and swings on when you stop
local before = os.clock()
local tucked: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local function swing()
	local now = os.clock()
	local dt = math.min(now - before, 0.05)
	before = now
	if dt <= 0 then
		return
	end
	for c, k in skirts do
		if c.Parent and k.hip.Parent then
			local v = k.hip.CFrame:VectorToObjectSpace((k.hip.Position - k.last) / dt)
			k.last = k.hip.Position
			local want = Vector3.new(math.clamp(v.X * 0.014, -0.2, 0.2), 0, math.clamp(v.Z * 0.014, -0.26, 0.26))
			k.speed += ((want - k.lean) * 90 - k.speed * 9) * dt
			k.lean += k.speed * dt
			local flat = 1 - math.clamp(k.hip.CFrame.UpVector.Y * 1.6, 0, 1)
			-- under the blanket of a bed nobody sees it, and it would come through
			k.part.LocalTransparencyModifier = if flat > 0.4 and tucked[c] then 1 else 0
			for _, shoe in k.shoes do
				shoe.LocalTransparencyModifier = if tucked[c] then 1 else 0
			end
			local top = CFrame.new(0, k.hip.Size.Y * 0.5, 0)
			k.weld.C0 = top * CFrame.Angles(k.lean.Z, 0, -k.lean.X) * top:Inverse() * k.base
		else
			skirts[c] = nil
		end
	end
end
local capped: { [Model]: BasePart } = setmetatable({}, { __mode = "k" }) :: any
function Bodies.cap(id: number, slot: number)
	local c = character(id)
	if not c or (capped[c] and capped[c].Parent) then
		return
	end
	local head = c:FindFirstChild("Head") :: BasePart?
	local p = head and Make.copy("yourcap", CFrame.identity, nil)
	if head and p then
		local k = math.clamp(head.Size.X / 1.2, 0.7, 1.6) * 1.06
		local off = p:GetAttribute("Offset") :: Vector3
		p.Size *= k
		p.Color = CAPS[slot] or CAPS[1]
		p.Anchored = false
		p.Massless = true
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = head, p
		w.C0 = CFrame.new(0, head.Size.Y * 0.34, 0.02) * CFrame.Angles(0.16, 0, 0) * CFrame.new(off * k)
		w.Parent = p
		p.Parent = c
		capped[c] = p
		shirt(c, slot)
	end
end

local sits: { [number]: boolean } = {}
function Bodies.pose(id: number, phase: string, ready: boolean)
	local c = character(id)
	if c then
		tucked[c] = phase == "home" or phase == "fall"
	end
	if id ~= me.UserId then
		return
	end
	local h = Bodies.humanoid(id)
	if not h then
		return
	end
	if phase ~= "dream" then
		held[id] = nil
	end
	local want = phase == "home" and not ready
	if h.Sit ~= want and (sits[id] ~= want or want) then
		sits[id] = want
		h.Sit = want
	end
end

local tall: { [Humanoid]: number } = setmetatable({}, { __mode = "k" }) :: any
function Bodies.crouch(id: number, k: number)
	local h = Bodies.humanoid(id)
	if h then
		local full = tall[h]
		if not full then
			full = h.HipHeight
			tall[h] = full
		end
		h.HipHeight = full * (1 - 0.72 * k)
	end
end

-- Two hands on the thing. Works for every R15 body.
type Grip = { left: IKControl, right: IKControl, part: Part, a: Attachment, b: Attachment }
local grips: { [number]: Grip } = {}
local function grip(id: number): Grip?
	local g = grips[id]
	local h = Bodies.humanoid(id)
	local c = character(id)
	if g and h and g.left.Parent == h then
		return g
	end
	if g then
		g.part:Destroy()
		g.left:Destroy()
		g.right:Destroy()
		grips[id] = nil
	end
	if not h or not c or h.RigType ~= Enum.HumanoidRigType.R15 then
		return nil
	end
	local part = Instance.new("Part")
	part.Name = "Grip"
	part.Size = Vector3.one * 0.2
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = workspace
	local function arm(side: string): (IKControl, Attachment)
		local at = Instance.new("Attachment")
		at.Parent = part
		local ik = Instance.new("IKControl")
		ik.Type = Enum.IKControlType.Position
		ik.ChainRoot = c:FindFirstChild(side .. "UpperArm") :: Instance
		ik.EndEffector = c:FindFirstChild(side .. "Hand") :: Instance
		ik.Target = at
		ik.SmoothTime = 0.06
		ik.Weight = 1
		ik.Parent = h
		return ik, at
	end
	local left, a = arm("Left")
	local right, b = arm("Right")
	local new: Grip = { left = left, right = right, part = part, a = a, b = b }
	grips[id] = new
	return new
end

local wide: { [string]: number } = {}
function Bodies.arms(things: { [number]: any })
	swing()
	local busy: { [number]: boolean } = {}
	for _, t in things do
		for _, id in t.by do
			local g = grip(id)
			local root = Bodies.root(id)
			if g and root then
				busy[id] = true
				local w = wide[t.id]
				if not w then
					w = math.min(t.model:GetExtentsSize().X * 0.4, 1.7)
					wide[t.id] = w
				end
				local spot = t.model.PrimaryPart.Position
				local under = Things.size[t.id] * 0.55
				g.part.CFrame = CFrame.new(spot) * root.CFrame.Rotation
				g.a.Position = Vector3.new(-w, -t.model.PrimaryPart.Size.Y - under, 0)
				g.b.Position = Vector3.new(w, -t.model.PrimaryPart.Size.Y - under, 0)
				g.left.Enabled, g.right.Enabled = true, true
			end
		end
	end
	for id, g in grips do
		if not busy[id] and g.left.Enabled then
			g.left.Enabled, g.right.Enabled = false, false
		end
	end
end

return Bodies
