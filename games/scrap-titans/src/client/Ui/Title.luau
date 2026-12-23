--!strict
-- The opening: lid lifts off, a low slow look at the fallen titan with the name over it, any key goes on.
-- Also owns the printed wipe that covers every jump between places.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local CameraDrive = require(script.Parent.Parent.CameraDrive)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Scene = require(script.Parent.Parent.Scene)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)
local Logo = require(ReplicatedFirst.First.Logo)

local Title = {}
local rgb = Color3.fromRGB
Title.Done = false
Title.Hold = 4.2

local wipeGui: ScreenGui
local strips: { Frame } = {}
local wiping = 0

local function lid(): ScreenGui?
	local pg = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local l = pg and pg:FindFirstChild("Lid")
	return if l and l:IsA("ScreenGui") then l else nil
end

function Title.progress(v: number)
	local l = lid()
	if l then
		l:SetAttribute("Done", v)
	end
end

-- Low over the puddles, sliding towards the titan. It stands right of centre so the name never covers it.
function Title.view(t: number): (CFrame, number?)
	local k = 1 - math.exp(-t * 0.35)
	local eye = Vector3.new(-46 + 40 * k, 6.5 + 3 * k, 96 - 26 * k)
	return CFrame.lookAt(eye, Vector3.new(-142 + 6 * k, 52 + 8 * k, -330)), 58
end

function Title.play(onDone: () -> ())
	CameraDrive.cine(Title.view)
	local waited = os.clock()
	while not Scene.Ready and os.clock() - waited < 30 do -- a slow phone waits a little longer rather than see bare blocks
		Title.progress(0.55 + math.min(0.4, (os.clock() - waited) * 0.12))
		task.wait()
	end
	Title.progress(1)
	task.wait(0.15)
	local gui = Screen.layer("Title", 60, true)
	local host = Box.frame(gui, { anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.36, 0.38) })
	host.Size = UDim2.fromOffset(1000, 430)
	Screen.autoScale(host, 0.5)
	local inner = Box.frame(host, { anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5) })
	local mark = Logo.build(inner)
	mark.root.Position = UDim2.fromScale(0.5, 0.5)

	local foot = Box.cluster(gui, Vector2.new(0.5, 1), UDim2.new(0.36, 0, 1, -46), 520, 90, 0.6)
	local go = Box.button(foot, {
		text = "PLAY",
		px = 34,
		color = "yellow",
		anchor = Vector2.new(0.5, 0),
		pos = UDim2.fromScale(0.5, 0),
		size = UDim2.fromOffset(400, 78),
		name = "OpenBox",
	})
	local l = lid()
	-- Someone who already pressed on the lid sees it lift and goes straight in.
	local early = l ~= nil and l:GetAttribute("Pressed") == true
	if l then
		l:SetAttribute("Lifted", true)
		local top = l:FindFirstChild("Top")
		if top and top:IsA("Frame") then
			Sfx.play("open")
			Motion.tween(
				top,
				0.55,
				{ Position = UDim2.fromScale(0.04, -1.25), Rotation = -7 },
				Enum.EasingStyle.Quart,
				Enum.EasingDirection.In
			)
		end
		task.delay(0.6, function()
			l:Destroy()
		end)
	end
	task.delay(0.55, function()
		Logo.snap(mark, function()
			Sfx.play("logo")
		end)
	end)
	Motion.enter(go.root, 0.4, 4, 0.5)

	local over = false
	local links: { RBXScriptConnection } = {}
	local function leave()
		if over then
			return
		end
		over = true
		for _, c in links do
			c:Disconnect()
		end
		Sfx.play("snap")
		local s = Motion.scaleOf(inner)
		Motion.tween(s, 0.2, { Scale = 0.6 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		Motion.tween(
			inner,
			0.22,
			{ Position = UDim2.fromScale(0.5, -1.4) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		Motion.tween(
			go.root,
			0.16,
			{ Position = UDim2.fromScale(0.5, 2) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(0.24, function()
			gui:Destroy()
		end)
		Title.Done = true
		onDone()
	end
	go.root.Activated:Connect(leave)
	task.wait(0.15)
	table.insert(
		links,
		UserInputService.InputBegan:Connect(function(io: InputObject)
			local t = io.UserInputType
			if
				t == Enum.UserInputType.Keyboard
				or t == Enum.UserInputType.MouseButton1
				or t == Enum.UserInputType.Touch
				or t == Enum.UserInputType.Gamepad1
			then
				leave()
			end
		end)
	)
	task.delay((if early then 1.5 else Title.Hold) - 0.15, leave)
end

-- Box printing sweeps over the window, the jump happens behind it, and it sweeps on.
function Title.wipe(swap: (() -> ())?)
	wiping += 1
	local id = wiping
	local colors = { Art.RedDeep, Art.Red, rgb(241, 237, 226), Art.Blue }
	if #strips == 0 then
		for i, c in colors do
			local f = Box.frame(wipeGui, {
				anchor = Vector2.new(0.5, 0.5),
				rot = 18,
				z = i,
				size = UDim2.fromScale(1.6, 2.4),
				pos = UDim2.fromScale(-1.5, 0.5),
			}, c)
			table.insert(strips, f)
		end
	end
	wipeGui.Enabled = true
	for i, f in strips do
		f.Position = UDim2.fromScale(-1.35, 0.5)
		task.delay((i - 1) * 0.035, function()
			if id == wiping then
				Motion.tween(f, 0.2, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Quad)
			end
		end)
	end
	Sfx.play("wipe")
	task.wait(0.31)
	if swap then
		swap()
	end
	task.wait(0.12)
	for i = #strips, 1, -1 do
		local f = strips[i]
		task.delay((#strips - i) * 0.035, function()
			if id == wiping then
				Motion.tween(
					f,
					0.26,
					{ Position = UDim2.fromScale(2.35, 0.5) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
			end
		end)
	end
	task.delay(0.45, function()
		if id == wiping then
			wipeGui.Enabled = false
		end
	end)
end

function Title.init()
	wipeGui = Screen.layer("Wipe", 80, true)
	wipeGui.Enabled = false
end

return Title
