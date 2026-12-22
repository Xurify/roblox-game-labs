--!strict
-- "Previously on Chaos Channel": a four second cold open from the player's own last show.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Booth = require(script.Parent.Booth)
local Cast = require(script.Parent.Cast.Cast)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Ui = require(script.Parent.Ui)

local Previously = {}
local new, label = Ui.new, Ui.label
local off, scale, V2 = UDim2.fromOffset, UDim2.fromScale, Vector2.new
local player = Players.LocalPlayer
local SKY = { P.Mustard, P.Tomato, P.Teal }
local LENGTH = 4.6
local rolling = false

function Previously.rolling(): boolean
	return rolling
end

local function snapshot(parent: Instance, i: number, n: number, line: string, d: any)
	local W, GAP = 400, 44
	local x = 700 + (i - (n + 1) / 2) * (W + GAP)
	local card: Frame = new("Frame", parent, {
		Name = "Snap" .. i,
		AnchorPoint = V2(0.5, 0.5),
		Position = off(x, 520 + (if i % 2 == 0 then 22 else 0)),
		Size = off(W, 392),
		BackgroundColor3 = P.Cream,
		Corner = 8,
		Stroke = { P.ChocolateDark, 5 },
		Rotation = ({ -4, 2.5, 5 })[i],
		ZIndex = 4,
	})
	local photo: Frame = new("Frame", card, {
		Position = off(16, 16),
		Size = off(W - 32, 278),
		BackgroundColor3 = SKY[i],
		ClipsDescendants = true,
		ZIndex = 5,
	})
	Ui.wash(photo, 1, 0.6)
	-- the painted sun behind the star of the picture
	new("Frame", photo, {
		AnchorPoint = V2(0.5, 0.5),
		Position = scale(0.5, 0.56),
		Size = off(236, 236),
		BackgroundColor3 = P.Cream,
		BackgroundTransparency = 0.35,
		Corner = 118,
		ZIndex = 5,
	})
	local slot: Frame = new("Frame", photo, { Size = UDim2.new(1, 0, 1, 8), BackgroundTransparency = 1, ZIndex = 6 })
	local villain = i == 2 and d.by ~= nil
	local ch = player.Character
	local look = if villain then Cast.look(d.outfit, nil, Cast.seedOf(d.by)) else ch and Cast.lookOf(ch)
	if look then
		Booth.show(slot, look, {
			dance = if villain then 2 else i,
			zoom = if villain then 1.3 else 1.12,
			gear = true,
			yaw = ({ -14, 12, 18 })[i],
		})
	end
	if i == 1 and d.place then
		local medal: Frame = new("Frame", photo, {
			AnchorPoint = V2(1, 0),
			Position = UDim2.new(1, -12, 0, 12),
			Size = off(92, 92),
			BackgroundColor3 = if d.place <= 3 then P.Mustard else P.Teal,
			Corner = 46,
			Stroke = { P.ChocolateDark, 4 },
			ZIndex = 8,
		})
		label(medal, tostring(d.place), 50, P.ChocolateDark, { font = Ui.Display, z = 9 })
	end
	label(card, line, if #line > 28 then 25 else 31, P.ChocolateDark, {
		font = Ui.Display,
		pos = off(14, 302),
		size = off(W - 28, 78),
		wrap = true,
		line = 0.92,
		z = 6,
	})
	Motion.enter(card, 1.7, 3.6, 0.6)
	Motion.shake(0.12)
	Sfx.play("ticket", { pitch = 0.9 + i * 0.1 })
	Sfx.play("thump", { pitch = 1.3 })
	Sfx.play("vote", { pitch = 0.9 + i * 0.1 })
end

function Previously.show(d: any)
	local lines: { string } = d.lines or {}
	if rolling or #lines == 0 then
		return
	end
	rolling = true
	Hud.hide("previously", true)
	Fx.hush(true)
	local gui = Screen.layer("Previously", 36, true)
	local back: Frame =
		new("Frame", gui, { Size = scale(1, 1), BackgroundColor3 = P.ChocolateDark, BackgroundTransparency = 1 })
	Motion.tween(back, 0.25, { BackgroundTransparency = 0 })
	-- the channel's stripes run behind the pictures
	for i = 1, 4 do
		local band: Frame = new("Frame", back, {
			AnchorPoint = V2(0, 0.5),
			Position = scale(if i % 2 == 0 then 1.1 else -1.6, 0.44 + i * 0.075),
			Size = scale(1.5, 0.076),
			BackgroundColor3 = Ui.Four[i],
			Rotation = -4,
		})
		task.delay(i * 0.05, function()
			Motion.spring(band, { Position = scale(-0.25, 0.44 + i * 0.075) }, 2.2, 0.8)
		end)
	end
	local fit: Frame = new("Frame", gui, {
		AnchorPoint = V2(0.5, 0.5),
		Position = scale(0.5, 0.5),
		Size = off(1400, 860),
		BackgroundTransparency = 1,
	})
	local v = Screen.viewport()
	local k = Instance.new("UIScale")
	k.Scale = math.min(v.Y / 860, v.X / 1400)
	k.Parent = fit

	local over = false
	local con = UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if
			t == Enum.UserInputType.Keyboard
			or t == Enum.UserInputType.MouseButton1
			or t == Enum.UserInputType.Touch
			or t == Enum.UserInputType.Gamepad1
		then
			over = true
		end
	end)
	local t0 = os.clock()
	local function wait(sec: number)
		while os.clock() - t0 < sec and not over do
			task.wait()
		end
	end

	Sfx.play("brass")
	local head = Ui.lettering(fit, "PREVIOUSLY ON", 62, {
		size = off(1200, 74),
		pos = off(700, 74),
		anchor = V2(0.5, 0.5),
		z = 6,
	}, { P.ChocolateDark, P.Teal }, 5)
	Motion.enter(head.root, 0.4, 3.6, 0.5)
	local logo = Ui.lettering(fit, "CHAOS CHANNEL", 122, {
		size = off(1380, 140),
		pos = off(700, 184),
		anchor = V2(0.5, 0.5),
		z = 6,
	}, { P.ChocolateDark, P.Teal, P.Orange, P.Tomato }, 6)
	logo.root.Rotation = -2
	Motion.enter(logo.root, 0.3, 3.2, 0.45)
	label(
		fit,
		"Press anything to skip",
		24,
		P.Cream,
		{ font = Ui.Strong, pos = off(500, 800), size = off(400, 34), z = 6 }
	)
	for i, line in lines do
		wait(0.2 + i * 0.55)
		if over or i > 3 then
			break
		end
		snapshot(fit, i, math.min(#lines, 3), line, d)
	end
	wait(LENGTH)
	con:Disconnect()
	Sfx.play("whoosh")
	Motion.tween(fit, 0.28, { Position = scale(0.5, -0.6) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	task.wait(0.2)
	Motion.tween(back, 0.3, { Position = scale(0, -1.2) }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
	task.wait(0.32)
	gui:Destroy()
	rolling = false
	Fx.hush(false)
	Hud.hide("previously", false)
end

return Previously
