--!strict
-- Walk-up prompts drawn as little cue cards over the booths.
local ProximityPromptService = game:GetService("ProximityPromptService")

local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Ui = require(script.Parent.Ui)

local Prompts = {}

function Prompts.init(open: (string) -> ())
	local gui = Screen.layer("Prompts", 8)
	local shown: { [ProximityPrompt]: BillboardGui } = {}
	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom or shown[prompt] then
			return
		end
		local k = Screen.scale()
		local text = if prompt.ActionText ~= "" then prompt.ActionText else prompt.ObjectText
		local b = Instance.new("BillboardGui")
		b.Adornee = prompt.Parent :: any
		b.AlwaysOnTop = true
		b.LightInfluence = 0
		b.Size = UDim2.fromOffset(340 * k, 72 * k)
		b.StudsOffsetWorldSpace = Vector3.new(0, 2.2, 0)
		b.Active = true
		b.Parent = gui
		shown[prompt] = b
		local card: TextButton = Ui.new("TextButton", b, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(0, 54 * k),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = P.Cream,
			BackgroundTransparency = 0,
			Corner = 14 * k,
			Stroke = { P.ChocolateDark, 3.5 * k },
		})
		Ui.new("UIListLayout", card, {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 12 * k),
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
		Ui.new("UIPadding", card, { PaddingLeft = UDim.new(0, 12 * k), PaddingRight = UDim.new(0, 18 * k) })
		if Ui.input() == "touch" then
			Icons.make(card, "hand-dual-arrows", 28 * k, P.TomatoDark).LayoutOrder = 1
		else
			Ui.key(card, prompt.KeyboardKeyCode.Name, "xbox-x", 32 * k, { LayoutOrder = 1 })
		end
		Ui.label(card, text, 23 * k, P.ChocolateDark, { font = Ui.Strong, auto = true }).LayoutOrder = 2
		Motion.enter(card, 0.5, 4.5, 0.5)
		Sfx.play("hover")
		card.Activated:Connect(function()
			local panel = prompt:GetAttribute("Panel")
			if type(panel) == "string" then
				open(panel)
			end
		end)
	end)
	ProximityPromptService.PromptHidden:Connect(function(prompt)
		local b = shown[prompt]
		if b then
			shown[prompt] = nil
			b:Destroy()
		end
	end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local panel = prompt:GetAttribute("Panel")
		if type(panel) == "string" then
			open(panel)
		end
	end)
end

return Prompts
