--!strict
-- World prompts: a stamped iron tag with a key-cap that swings up over whatever you can use.
local ProximityPromptService = game:GetService("ProximityPromptService")

local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local UI = require(script.Parent.UI)
local P = UI.P

local Prompts = {}
Prompts.hidden = false
local live: { [ProximityPrompt]: { gui: BillboardGui, swing: Frame } } = {}

local function show(prompt: ProximityPrompt, device: Enum.ProximityPromptInputType)
	local host = prompt.Parent
	if not host or live[prompt] then
		return
	end
	local touch = device == Enum.ProximityPromptInputType.Touch
	local k = math.clamp(Screen.scale(), 0.75, 1.4)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Prompt"
	gui.Size = UDim2.fromOffset(300 * k, 110 * k)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.2, 0)
	gui.AlwaysOnTop = true
	gui.Active = true
	gui.ResetOnSpawn = false
	if host:IsA("Attachment") or host:IsA("BasePart") then
		gui.Adornee = host
	end
	gui.Enabled = not Prompts.hidden

	local board = UI.group(gui, UDim2.fromOffset(300, 110), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local s = Instance.new("UIScale")
	s.Scale = k
	s.Parent = board
	local swing = UI.group(board, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local w = math.max(150, 74 + #prompt.ActionText * 14)
	local tag = UI.plate(swing, "tag", UDim2.fromOffset(w, 52), UDim2.new(0.5, 0, 0.5, 8), Vector2.new(0.5, 0.5))
	if touch then
		UI.icon(tag, "chevron-large-right", 28, P.Molten, UDim2.new(0, 32, 0.5, -1))
	else
		local key = if device == Enum.ProximityPromptInputType.Gamepad then "X" else prompt.KeyboardKeyCode.Name
		UI.keycap(tag, key, 36, UDim2.new(0, 30, 0.5, -1))
	end
	UI.label(tag, prompt.ActionText, 24, P.Bone, {
		x = "left",
		size = UDim2.new(1, -62, 1, -2),
		pos = UDim2.fromOffset(56, 0),
	})
	if prompt.ObjectText ~= "" then
		UI.label(swing, prompt.ObjectText, 19, P.Molten, {
			face = "display",
			size = UDim2.new(1, 0, 0, 22),
			pos = UDim2.new(0, 0, 0.5, -44),
			outline = 2.5,
		})
	end
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 9
	hit.Parent = board
	hit.MouseButton1Down:Connect(function()
		prompt:InputHoldBegin()
	end)
	hit.MouseButton1Up:Connect(function()
		prompt:InputHoldEnd()
	end)
	gui.Parent = UI.playerGui()
	live[prompt] = { gui = gui, swing = swing }
	Motion.enter(swing, 0.5, 4.5, 0.5)
	swing.Rotation = -9
	Motion.spring(swing, { Rotation = 0 }, 2.6, 0.25)
	Sfx.play("hover")
end

local function hide(prompt: ProximityPrompt)
	local e = live[prompt]
	if e then
		live[prompt] = nil
		Motion.tween(Motion.scaleOf(e.swing), 0.1, { Scale = 0.3 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.11, function()
			e.gui:Destroy()
		end)
	end
end

function Prompts.hide(on: boolean)
	Prompts.hidden = on
	ProximityPromptService.Enabled = not on
	for _, e in live do
		e.gui.Enabled = not on
	end
end

function Prompts.start()
	ProximityPromptService.PromptShown:Connect(show)
	ProximityPromptService.PromptHidden:Connect(hide)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local e = live[prompt]
		if e then
			Motion.pop(e.swing, 0.2)
			UI.sparks(UI.center(e.swing), 12, 0.8)
		end
		Sfx.play("clangUi")
	end)
end

return Prompts
