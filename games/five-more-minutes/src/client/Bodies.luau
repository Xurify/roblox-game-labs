--!strict
--[[ Everybody's body on this screen: where it is on the way down and up, how it holds a thing, how it lies.
  Bodies.root(id), Bodies.humanoid(id)
  Bodies.set(id, cframe, dt)          this frame, only on this screen
  Bodies.pose(id, phase, ready)       sits up in bed at home
  Bodies.crouch(id, k)                0 upright, 1 flat under a fold
  Bodies.arms(things)                 hands on both sides of what somebody holds
  Bodies.loose(id)                    free again after somebody's arms
  Bodies.under[id] = fold
  Bodies.prepare()                    the night caps
  Bodies.cap(id, slot)                everybody wears one, in the colour of their bed ]]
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
	end
end

local sits: { [number]: boolean } = {}
function Bodies.pose(id: number, phase: string, ready: boolean)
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
