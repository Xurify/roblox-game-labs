--!strict
-- Prompts: an enamel plaque that swings in beside the thing you can use. Hold the key and it fills with fire.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Sounds = require(script.Parent.Sounds)
local Track = require(script.Parent.Track)
local Crew = require(script.Parent.Parent.World.Crew)
local P = Look.P

local Prompts = {}
local layer: ScreenGui
type Shown = { hide: () -> () }
local shown: { [ProximityPrompt]: Shown } = {}

local ICON: { [string]: string } = {
	Shovel = "flame",
	Stoke = "flame",
	GatherCoal = "flame",
	Repair = "gear",
	FixBrakes = "gear",
	Cook = "beans",
	GatherMeat = "shopping-basket",
	Search = "magnifying-glass",
	Investigate = "fingerprint",
	Patrol = "clock",
	ThrowSwitch = "two-arrows-switch-right",
}

local function show(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	local host = prompt.Parent
	if not host or not (host:IsA("BasePart") or host:IsA("Attachment")) or Bus.title then
		return
	end
	local kind = tostring(prompt:GetAttribute("Kind") or "")
	local touch = input == Enum.ProximityPromptInputType.Touch
	local k = math.max(1, Screen.scale())
	local W, H = 268, 72
	local place: Vector3 = if host:IsA("BasePart") then host.Position else (host :: Attachment).WorldPosition
	place += Vector3.new(0, 1.4, 0)
	local half = Vector2.new(W, H) * k / 2
	local spot = Track.place(place, half, true)
	local g = Look.frame(layer, { Name = "Prompt", Position = UDim2.fromOffset(spot.X, spot.Y) })
	local root = Look.frame(g, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(W, H), Name = "Plaque" })
	local follow = RunService.RenderStepped:Connect(function(dt)
		local to = Track.place(place, half, true)
		spot = spot:Lerp(to, 1 - math.exp(-dt * 14))
		g.Position = UDim2.fromOffset(spot.X, spot.Y)
	end)
	local s = Instance.new("UIScale")
	s.Scale = k * 0.4
	s.Parent = root
	Motion.spring(s, { Scale = k }, 5, 0.62)
	local b = Look.button(root, "sign", { Size = UDim2.fromScale(1, 1) }, function() end)
	local fill = Look.frame(b, {
		Position = UDim2.fromOffset(6, 6),
		Size = UDim2.new(0, 0, 1, -12),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.Flame,
	})
	Look.round(fill, 8)
	Look.fade(fill, P.Amber, Color3.fromRGB(230, 120, 60))
	local key: GuiObject
	if touch then
		key = Look.icon(
			b,
			ICON[kind] or "thumb-up",
			36,
			P.BrassLight,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(38, H / 2) }
		)
	else
		local name = if input == Enum.ProximityPromptInputType.Gamepad then "X" else "E"
		key = Look.key(b, name, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(38, H / 2),
			Size = UDim2.fromOffset(44, 44),
		})
		local cap = key:FindFirstChild("Cap") :: TextLabel?
		if cap then
			cap.TextSize = 26
		end
		key.Visible = true
	end
	local a = Look.text(
		b,
		prompt.ActionText,
		23,
		P.Cream,
		{ FontFace = Look.Bold, Position = UDim2.fromOffset(74, 11), Size = UDim2.fromOffset(182, 28) }
	)
	local o = Look.text(
		b,
		prompt.ObjectText,
		17,
		P.BrassLight,
		{ Position = UDim2.fromOffset(74, 38), Size = UDim2.fromOffset(182, 22) }
	)
	Look.ink(a, P.Ink, 1.5, 0.3)

	local sweep: Tween? = nil
	local stopWork: (() -> ())? = nil
	local links: { RBXScriptConnection } = {}
	local function release()
		if sweep then
			sweep:Cancel()
			sweep = nil
		end
		if stopWork then
			stopWork()
			stopWork = nil
		end
		Crew.myWork = nil
		Motion.tween(fill, 0.18, { Size = UDim2.new(0, 0, 1, -12) })
		Motion.spring(key, { Position = UDim2.fromOffset(38, H / 2) }, 8, 0.6)
	end
	table.insert(
		links,
		prompt.PromptButtonHoldBegan:Connect(function()
			sweep = TweenService:Create(
				fill,
				TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear),
				{ Size = UDim2.new(1, -12, 1, -12) }
			)
			if sweep then
				sweep:Play()
			end
			Crew.myWork = kind
			local at = if host:IsA("BasePart") then host.Position else (host :: Attachment).WorldPosition
			stopWork = Sounds.work(kind, at)
			Motion.spring(key, { Position = UDim2.fromOffset(38, H / 2 + 4) }, 10, 0.8)
		end)
	)
	table.insert(links, prompt.PromptButtonHoldEnded:Connect(release))
	table.insert(
		links,
		prompt.Triggered:Connect(function()
			Sfx.play("done")
			if prompt.HoldDuration <= 0.01 then
				Crew.myWork = kind
				local at = if host:IsA("BasePart") then host.Position else (host :: Attachment).WorldPosition
				local stop = Sounds.work(kind, at)
				task.delay(0.32, function()
					if stop then
						stop()
					end
					if Crew.myWork == kind then
						Crew.myWork = nil
					end
				end)
			end
			Motion.pop(b, 0.5)
			fill.BackgroundColor3 = P.Cream
			task.delay(0.12, function()
				fill.BackgroundColor3 = P.Flame
			end)
		end)
	)
	table.insert(
		links,
		prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
			a.Text = prompt.ActionText
		end)
	)
	table.insert(
		links,
		prompt:GetPropertyChangedSignal("ObjectText"):Connect(function()
			o.Text = prompt.ObjectText
		end)
	)
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			prompt:InputHoldBegin()
		end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			prompt:InputHoldEnd()
		end
	end)
	shown[prompt] = {
		hide = function()
			release()
			for _, l in links do
				l:Disconnect()
			end
			Motion.tween(s, 0.12, { Scale = k * 0.5 })
			task.delay(0.12, function()
				follow:Disconnect()
				g:Destroy()
			end)
		end,
	}
end
local function hide(prompt: ProximityPrompt)
	local s = shown[prompt]
	if s then
		shown[prompt] = nil
		s.hide()
	end
end

function Prompts.enable(on: boolean)
	ProximityPromptService.Enabled = on
end
function Prompts.any(): boolean
	return next(shown) ~= nil
end
function Prompts.init()
	layer = Screen.layer("Prompts", 4, true)
	ProximityPromptService.Enabled = false
	ProximityPromptService.PromptShown:Connect(function(p, input)
		if p.Style == Enum.ProximityPromptStyle.Custom then
			hide(p)
			show(p, input)
		end
	end)
	ProximityPromptService.PromptHidden:Connect(hide)
	local _ = UserInputService
	-- A job is offered on its own side of the carriage wall: from the platform you see the door, not the firebox.
	local reach: { [ProximityPrompt]: number } = {}
	local lastOut: boolean? = nil
	local function applyWall(prompt: ProximityPrompt, defaultReach: number, out: boolean)
		local host = prompt.Parent
		if host and host:IsA("BasePart") then
			local inside = math.abs(host.Position.Z) < Layout.HalfWidth
			local want = if out and inside then 0 else defaultReach
			if prompt.MaxActivationDistance ~= want then
				prompt.MaxActivationDistance = want
			end
		end
	end
	local function add(d: Instance)
		if d:IsA("ProximityPrompt") and not reach[d] then
			local defaultReach = d.MaxActivationDistance
			reach[d] = defaultReach
			if lastOut ~= nil then
				applyWall(d, defaultReach, lastOut)
			end
			d.Destroying:Once(function()
				reach[d] = nil
			end)
		end
	end
	Workspace.DescendantAdded:Connect(add)
	for _, d in Workspace:GetDescendants() do
		add(d)
	end
	task.spawn(function()
		while true do
			task.wait(0.15)
			local char = Players.LocalPlayer.Character
			local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local out = math.abs(root.Position.Z) > Layout.HalfWidth + 0.2
				if out ~= lastOut then
					lastOut = out
					for p, r in reach do
						applyWall(p, r, out)
					end
				end
			end
		end
	end)
end

return Prompts
