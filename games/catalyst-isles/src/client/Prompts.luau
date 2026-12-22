--!strict
-- Stall signs: a porcelain plaque that pops up beside a stall in place of Roblox's default prompt.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Motion = require(script.Parent.Kit.Motion)
local Sfx = require(script.Parent.Kit.Sfx)
local Theme = require(script.Parent.Theme)

local Prompts = {}
local ICON: { [string]: string } = {
	Merchant = "building-store",
	["Relic Forge"] = "flame",
	["Relic Exchange"] = "two-arrows-switch-right",
	Archipelago = "compass",
}

local function show(prompt: ProximityPrompt)
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local at = prompt.Parent
	if not pg or not at then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Sign"
	g.Size = UDim2.fromOffset(300, 92)
	g.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
	g.AlwaysOnTop = true
	g.Active = true
	g.LightInfluence = 0
	g.ResetOnSpawn = false
	if at:IsA("Attachment") or at:IsA("BasePart") then
		g.Adornee = at
	end
	g.Parent = pg
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local b = Theme.press(
		g,
		"card",
		UDim2.fromOffset(276, 74),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5),
		function()
			prompt:InputHoldBegin()
			task.wait()
			prompt:InputHoldEnd()
		end
	)
	local left = if touch then 22 else 72
	if not touch then
		Theme.keycap(b, "E", UDim2.new(0, 42, 0.5, 0), Vector2.new(0.5, 0.5))
	end
	Theme.text(
		b,
		{
			text = prompt.ObjectText,
			size = Theme.M,
			font = Theme.Display,
			color = Theme.Cobalt,
			box = UDim2.new(1, -left - 14, 0, 28),
			pos = UDim2.fromOffset(left, 11),
		} :: any
	)
	Theme.text(
		b,
		{
			text = prompt.ActionText,
			size = 17,
			color = Theme.Soft,
			box = UDim2.new(1, -left - 14, 0, 22),
			pos = UDim2.fromOffset(left, 39),
		} :: any
	)
	Motion.enter(b, 0.6, 5, 0.6)
	Sfx.play("brush")
	prompt.PromptHidden:Once(function()
		Motion.tween(Motion.scaleOf(b), 0.12, { Scale = 0.6 })
		task.wait(0.12)
		g:Destroy()
	end)
end

function Prompts.start()
	local function adopt(i: Instance)
		if i:IsA("ProximityPrompt") then
			i.Style = Enum.ProximityPromptStyle.Custom
			i.KeyboardKeyCode = Enum.KeyCode.E
		end
	end
	for _, i in Workspace:GetDescendants() do
		adopt(i)
	end
	Workspace.DescendantAdded:Connect(adopt)
	ProximityPromptService.PromptShown:Connect(function(prompt)
		show(prompt)
	end)
end
Prompts.Icon = ICON

return Prompts
