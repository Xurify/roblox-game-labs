--!strict
-- A rival is unmasked in the middle of the party: the paper mask is torn off his face and tumbles away.
local RunService = game:GetService("RunService")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Sounds = require(script.Parent.Sounds)
local Unmask = require(script.Parent.Unmask)

local MaskOff = {}

local function headOf(model: Model): BasePart?
	local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
	return if head and head:IsA("BasePart") then head else nil
end

-- For everybody else in the room: a small mask flies up from his head.
local function seen(model: Model)
	local head = headOf(model)
	if not head then
		return
	end
	local b = Instance.new("BillboardGui")
	b.Name = "MaskOff"
	b.Size = UDim2.fromScale(7, 7)
	b.StudsOffsetWorldSpace = Vector3.new(0, 1.6, 0)
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.MaxDistance = 140
	b.Adornee = head
	local m = Unmask.mask(b)
	m.AnchorPoint = Vector2.new(0.5, 0.5)
	m.Size = UDim2.fromScale(0.5, 0.25)
	m.Position = UDim2.fromScale(0.5, 0.7)
	b.Parent = head
	Motion.spring(m, { Position = UDim2.fromScale(0.72, 0.2), Rotation = 50 }, 2, 0.6)
	task.delay(0.9, function()
		Motion.tween(m, 0.4, { ImageTransparency = 1 })
		task.wait(0.45)
		b:Destroy()
	end)
end

-- For the one who took it: it comes off his face at you, and is thrown out of the picture.
local function taken(model: Model)
	local head = headOf(model)
	local cam = workspace.CurrentCamera
	if not (head and cam) then
		return
	end
	local gui = Screen.layer("MaskOff", 33, true)
	local at, on = cam:WorldToViewportPoint(head.Position)
	local v = cam.ViewportSize
	local from = if on and at.Z > 0 then Vector2.new(at.X, at.Y) else v * 0.5
	local m = Unmask.mask(gui)
	m.AnchorPoint = Vector2.new(0.5, 0.5)
	local wide = v.Y * 0.34
	local side = if from.X > v.X * 0.5 then 1 else -1
	local t0 = os.clock()
	local con: RBXScriptConnection
	con = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 1.25 then
			con:Disconnect()
			gui:Destroy()
			return
		end
		-- Up to the lens, a held breath, then away.
		local up = 1 - (1 - math.min(1, t / 0.22)) ^ 3
		local away = math.max(0, t - 0.62) / 0.6
		local x = from.X + side * (up * v.X * 0.05 + away * away * v.X * 0.7)
		local y = from.Y + up * (v.Y * 0.52 - from.Y) - away * v.Y * 0.35 + away * away * v.Y * 0.5
		local w = wide * (0.22 + 0.78 * up) * (1 + t * 0.12)
		m.Position = UDim2.fromOffset(x, y)
		m.Size = UDim2.fromOffset(w, w * 74 / 150)
		m.Rotation = side * (-14 * up + 5 * t + away * 200)
	end)
end

function MaskOff.play(model: Model, mine: boolean)
	Sfx.play("unmask")
	if mine then
		taken(model)
		Sounds.reveal(true, 0)
		Motion.shake(0.5)
		Motion.kickFov(-14)
	else
		seen(model)
	end
end

return MaskOff
