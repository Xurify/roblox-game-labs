--!strict
-- The player's festival coat over their own avatar, the palest thing in the ring: cream hide, gloves, brass goggles and one
-- iron shoulder. Both hands are pinned to the haft with IK so the weapon is really held.
local Players = game:GetService("Players")

local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Palette = require(script.Parent.Palette)
local Shapes = require(script.Parent.Shapes)
local P = Palette.C
local V2, V3, CF, ANG = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local Metal, Smooth = Enum.Material.Metal, Enum.Material.SmoothPlastic

-- cream hide with sea-green trim; allies are teal, foes are iron, only heroes are this light
local HIDE, TRIM = Color3.fromRGB(255, 246, 226), Color3.fromRGB(58, 132, 140)

local Smith = {}
local T: { [string]: MeshPart } = {}
local jobs: { [string]: () -> MeshPart? } = {}

-- built around an R15 UpperTorso (about 2 x 1.6 x 1), centre at the origin
jobs.apron = function()
	local b = Mesh.new()
	local function ring(y: number, w: number, d: number)
		return Mesh.ring(CF(0, y, 0), w, d, 14, 5)
	end
	b:loft(
		{ ring(-2.0, 2.5, 1.7), ring(-1.2, 2.26, 1.42), ring(-0.72, 2.2, 1.28), ring(-0.5, 2.16, 1.24) },
		HIDE,
		false,
		false
	)
	b:loft(
		{ ring(-0.98, 2.3, 1.42), ring(-0.95, 2.4, 1.5), ring(-0.68, 2.4, 1.5), ring(-0.65, 2.3, 1.42) },
		TRIM,
		false,
		false
	)
	b:box(V3(1.5, 1.2, 0.14), 0.05, CF(0, 0, -0.62), HIDE)
	b:box(V3(0.56, 0.44, 0.16), 0.06, CF(0, -0.81, -0.8), P.Brass)
	b:box(V3(0.8, 0.5, 0.14), 0.05, CF(0.42, -1.45, -0.88), TRIM)
	for _, s in { -1, 1 } do
		b:box(V3(0.26, 0.14, 1.4), 0.04, CF(s * 0.62, 0.84, 0), TRIM)
		b:box(V3(0.26, 1.0, 0.12), 0.04, CF(s * 0.62, 0.4, -0.66), TRIM)
		-- coat tails, front and back: this pale coat is what tells you apart from everyone in the ring
		b:box(V3(1.04, 1.5, 0.14), 0.05, CF(s * 0.54, -1.56, 0.86) * ANG(-0.2, s * 0.16, s * 0.05), HIDE)
		b:box(V3(1.06, 0.22, 0.17), 0.05, CF(s * 0.57, -2.18, 0.99) * ANG(-0.2, s * 0.16, s * 0.05), TRIM)
		b:box(V3(0.14, 1.35, 1.2), 0.05, CF(s * 1.22, -1.48, 0.06) * ANG(0, 0, s * 0.14), HIDE)
		Shapes.rivet(b, CF(s * 0.62, 0.34, -0.74) * ANG(-pi / 2, 0, 0), 0.13, P.Brass)
	end
	-- the back of the coat carries the guild's anvil
	b:box(V3(2.1, 1.64, 0.16), 0.07, CF(0, 0, 0.6), HIDE)
	b:box(V3(1.16, 0.26, 0.1), 0.04, CF(-0.04, 0.3, 0.7), TRIM)
	b:box(V3(0.4, 0.3, 0.1), 0.03, CF(0, 0.04, 0.7), TRIM)
	b:box(V3(0.8, 0.2, 0.1), 0.03, CF(0, -0.18, 0.7), TRIM)
	-- a small hammer hangs at the back of the belt
	b:tube({ V3(-0.5, -0.8, 1.0), V3(-0.5, -1.7, 1.14) }, 0.09, 6, P.Wood)
	b:box(V3(0.7, 0.34, 0.34), 0.06, CF(-0.5, -0.78, 1.06), P.IronPale)
	b:shade({ low = 0.82, high = 1.1, grain = 0.05 })
	return b:build({ smooth = 34, material = Smooth })
end
jobs.shoulder = function()
	local b = Mesh.new()
	for i = 0, 2 do
		b:lathe(
			{ V2(0.86 - i * 0.02, -0.1), V2(0.84, 0.12), V2(0.6, 0.42), V2(0, 0.56) },
			10,
			CF(0.06 + i * 0.1, 0.2 - i * 0.34, 0) * ANG(0, 0, -0.35 - i * 0.12),
			if i == 1 then P.Brass else HIDE
		)
	end
	b:shade({ low = 0.75, high = 1.12 })
	return b:build({ smooth = 34, material = Metal })
end
jobs.glove = function()
	local b = Mesh.new()
	b:blob(V3(1.24, 0.9, 1.24), 1, CF(0, -0.05, 0), HIDE)
	b:lathe({ V2(0.5, 0.2), V2(0.72, 0.36), V2(0.78, 0.76), V2(0.66, 0.82) }, 10, nil, TRIM)
	b:shade({ low = 0.86, high = 1.1 })
	return b:build({ smooth = 40, material = Smooth })
end
jobs.goggles = function()
	local b = Mesh.new()
	b:loft(
		{ Mesh.ring(CF(0, 0.2, 0), 1.3, 1.3, 14, 3), Mesh.ring(CF(0, 0.44, 0), 1.3, 1.3, 14, 3) },
		P.LeatherDark,
		false,
		false
	)
	for _, s in { -1, 1 } do
		b:lathe(
			{ V2(0.27, 0), V2(0.33, 0.06), V2(0.33, 0.24), V2(0.25, 0.28), V2(0, 0.26) },
			12,
			CF(s * 0.3, 0.33, -0.6) * ANG(-pi / 2, 0, 0),
			{
				P.Brass,
				P.Brass,
				P.Brass,
				P.Teal,
			}
		)
	end
	b:shade({ low = 0.9, high = 1.08 })
	return b:build({ smooth = 40, material = Metal })
end

function Smith.load()
	for name, part in Mesh.all(jobs) do
		T[name] = part
	end
end

local function on(char: Model, limb: string, name: string, cf: CFrame?, fit: number?)
	local part = char:FindFirstChild(limb)
	local tpl = T[name] :: MeshPart?
	if part and part:IsA("BasePart") and tpl then
		local m = Mesh.attach(tpl, part, cf, fit or 1)
		m.Name = "Outfit"
		m.CanCollide = false
	end
end

local function hold(char: Model)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local weapon = char:FindFirstChild("Weapon")
	local grip = weapon and weapon:IsA("Model") and weapon.PrimaryPart
	if not (hum and grip) then
		return
	end
	for _, side in { "Right", "Left" } do
		local arm = char:FindFirstChild(side .. "UpperArm")
		local hand = char:FindFirstChild(side .. "Hand")
		if arm and hand and hand:IsA("BasePart") then
			local target = Instance.new("Attachment")
			target.Name = "Hold" .. side
			target.Position = V3(0, if side == "Right" then -0.35 else 0.4, 0)
			target.Parent = grip
			local old = hum:FindFirstChild("Hold" .. side)
			if old then
				old:Destroy()
			end
			local ik = Instance.new("IKControl")
			ik.Name = "Hold" .. side
			ik.Type = Enum.IKControlType.Position
			ik.ChainRoot = arm
			ik.EndEffector = hand
			ik.Target = target
			ik.SmoothTime = 0
			ik.Weight = 1
			ik.Parent = hum
		end
	end
end

local function dress(char: Model)
	local torso = char:WaitForChild("UpperTorso", 10)
	if not (torso and torso:IsA("BasePart")) then
		return
	end
	char:WaitForChild("RightHand", 5)
	char:WaitForChild("Head", 5)
	local t0 = os.clock()
	while not T.apron and os.clock() - t0 < 30 do
		task.wait(0.1)
	end
	local fit = torso.Size.X / 2
	on(char, "UpperTorso", "apron", nil, fit)
	on(char, "RightUpperArm", "shoulder", CF(0.05, 0.42, 0), fit)
	on(char, "LeftHand", "glove", nil, fit)
	on(char, "RightHand", "glove", nil, fit)
	on(char, "Head", "goggles", nil, 1)
	hold(char)
	char.ChildAdded:Connect(function(c)
		if c.Name == "Weapon" then
			task.wait(0.1)
			hold(char)
		end
	end)
end

function Smith.start()
	local function watch(p: Player)
		p.CharacterAdded:Connect(dress)
		if p.Character then
			task.spawn(dress, p.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
end

return Smith
