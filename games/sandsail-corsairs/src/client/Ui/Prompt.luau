--!strict
-- Prompt: every ProximityPrompt becomes an inked speech tag with a drawn key.
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)
local Float = require(script.Parent.Float)
local C = Theme.C

local Prompt = {}
Prompt.hidden = false
local shown: { [ProximityPrompt]: Frame } = {}

-- Prompts stay out of the way while you steer, read a page or watch the title.
function Prompt.hide(on: boolean)
	if on == Prompt.hidden then
		return
	end
	Prompt.hidden = on
	-- a hidden tag must not answer its key
	ProximityPromptService.Enabled = not on
	for _, b in shown do
		local tag = b:FindFirstChildWhichIsA("GuiObject")
		if tag then
			tag.Visible = not on
			if not on then
				Motion.enter(tag, 0.5, 5, 0.55)
			end
		end
	end
end

function Prompt.start()
	local function style(p: Instance)
		if p:IsA("ProximityPrompt") then
			p.Style = Enum.ProximityPromptStyle.Custom
			p.RequiresLineOfSight = false
			-- F and E belong to sailing and salvage at sea; ashore everything answers to E
		end
	end
	for _, d in workspace:GetDescendants() do
		style(d)
	end
	workspace.DescendantAdded:Connect(style)
	ProximityPromptService.PromptShown:Connect(function(p, input)
		local at = p.Parent
		if not at or shown[p] then
			return
		end
		local w = math.max(Theme.width(p.ActionText, 25), Theme.width(p.ObjectText, 18, Theme.Body)) + 116
		local b = Float.new(at :: any, w + 30, 116, 1.5, true)
		local tag = Theme.panel(b, "box1", C.cream, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(w, 74),
		})
		Theme.panel(tag, "tail", C.cream, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.fromOffset(30, 30),
			ZIndex = 0,
		})
		local key = if input == Enum.ProximityPromptInputType.Touch
			then "TAP"
			elseif input == Enum.ProximityPromptInputType.Gamepad then "X"
			else UserInputService:GetStringForKeyCode(p.KeyboardKeyCode)
		Theme.key(tag, key, 44, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), ZIndex = 3 })
		Theme.text(tag, p.ActionText, 25, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(74, 11),
			Size = UDim2.new(1, -86, 0, 28),
			ZIndex = 3,
		})
		Theme.text(tag, p.ObjectText, 18, C.plum, {
			Position = UDim2.fromOffset(74, 38),
			Size = UDim2.new(1, -86, 0, 22),
			ZIndex = 3,
		})
		local hit = Instance.new("TextButton")
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.Size = UDim2.fromScale(1, 1)
		hit.ZIndex = 5
		hit.Parent = tag
		hit.InputBegan:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then
				p:InputHoldBegin()
			end
		end)
		hit.InputEnded:Connect(function(io)
			if io.UserInputType == Enum.UserInputType.Touch or io.UserInputType == Enum.UserInputType.MouseButton1 then
				p:InputHoldEnd()
			end
		end)
		shown[p] = b
		tag.Visible = not Prompt.hidden
		Motion.enter(tag, 0.5, 5, 0.55)
		Sfx.play("ui_hover")
	end)
	ProximityPromptService.PromptHidden:Connect(function(p)
		local b = shown[p]
		if b then
			shown[p] = nil
			Float.drop(b)
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(p)
		local b = shown[p]
		local tag = b and b:FindFirstChildWhichIsA("GuiObject")
		if tag then
			Motion.pop(tag, 1.5)
		end
		Sfx.play("ui_click")
	end)
end

return Prompt
