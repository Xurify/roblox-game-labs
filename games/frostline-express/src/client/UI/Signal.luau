--!strict
-- Signal: the engine-room telegraph. Swing the brass handle to an order and it rings through the train.
local UserInputService = game:GetService("UserInputService")
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Sheet = require(script.Parent.Sheet)
local P = Look.P

local Signal = {}
local ORDERS = {
	{ "Engine", "Engine down", "gear" },
	{ "Coal", "Need coal", "flame" },
	{ "Clue", "Clue here", "fingerprint" },
	{ "Follow", "Follow me", "person-running" },
	{ "Skip", "Vote skip", "check-large" },
	{ "Suspect", "I suspect...", "eye" },
}
local handle: Frame
local name: TextLabel
local busy = false

local function send(i: number)
	if busy then
		return
	end
	busy = true
	local o = ORDERS[i]
	local goal = (i - 1) * 60
	local now = handle.Rotation
	goal = now + ((goal - now + 180) % 360 - 180)
	Motion.spring(handle, { Rotation = goal }, 4.5, 0.55)
	Sfx.play("clang", { vol = 0.4 })
	name.Text = o[2]
	Motion.pop(name, 0.4)
	task.delay(0.38, function()
		busy = false
		Bus.close("Ping")
		if o[1] == "Suspect" then
			Bus.show("Manifest")
		else
			Sfx.play("bell")
			Bus.act("Ping", o[1])
		end
	end)
end

local function build(s: Sheet.Sheet)
	local dial = Look.picture(s.body, "telegraph", { Size = UDim2.fromScale(1, 1) })
	for i, o in ORDERS do
		-- odd wedges are enamelled dark, even ones brass
		local ink = if i % 2 == 1 then P.Cream else P.Ink
		local hot = if i % 2 == 1 then P.BrassLight else P.Red
		local a = math.rad((i - 1) * 60)
		local at = UDim2.new(0.5, math.sin(a) * 196, 0.5, -math.cos(a) * 196)
		local b = Look.button(
			dial,
			nil,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Position = at, Size = UDim2.fromOffset(170, 116), ZIndex = 3 },
			function()
				send(i)
			end
		)
		local ic = Look.icon(
			b,
			o[3],
			46,
			ink,
			{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.04), ZIndex = 4 }
		)
		local t = Look.text(b, o[2], 23, ink, {
			FontFace = Look.Bold,
			Position = UDim2.fromOffset(-10, 54),
			Size = UDim2.new(1, 20, 0, 28),
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 4,
		})
		Look.key(b, tostring(i), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), ZIndex = 4 })
		b.MouseEnter:Connect(function()
			ic.TextColor3 = hot
			t.TextColor3 = hot
			if not busy then
				local goal = (i - 1) * 60
				local now = handle.Rotation
				Motion.spring(handle, { Rotation = now + ((goal - now + 180) % 360 - 180) }, 4, 0.6)
			end
		end)
		b.MouseLeave:Connect(function()
			ic.TextColor3 = ink
			t.TextColor3 = ink
		end)
	end
	handle = Look.frame(dial, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(40, 270),
		ZIndex = 5,
	})
	local arm = Look.frame(handle, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(20, 6),
		Size = UDim2.fromOffset(18, 130),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.Brass,
		ZIndex = 5,
	})
	Look.round(arm, 9)
	Look.fade(arm, P.BrassLight, P.BrassDark, 0)
	Look.line(arm, P.Ink, 2)
	local tip = Look.frame(handle, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(20, 10),
		Size = UDim2.fromOffset(34, 34),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.Red,
		ZIndex = 6,
	})
	Look.round(tip)
	Look.fade(tip, Color3.fromRGB(255, 226, 214), Color3.fromRGB(150, 100, 100), 60)
	Look.line(tip, P.Ink, 2)
	local hub = Look.picture(dial, "knob", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(150, 150),
		ZIndex = 7,
	})
	name = Look.text(hub, "Signal", 23, P.Cream, {
		FontFace = Look.Display,
		Size = UDim2.new(1, -20, 1, -8),
		Position = UDim2.fromOffset(10, 0),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 8,
	})
end

function Signal.init()
	Sheet.new({
		name = "Ping",
		w = 600,
		h = 600,
		key = "P",
		sound = "open",
		tilt = 30,
		build = build,
		refresh = function()
			busy = false
			name.Text = "Signal"
		end,
	})
	UserInputService.InputBegan:Connect(function(i, used)
		if used or Bus.open ~= "Ping" then
			return
		end
		local n = i.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if n >= 1 and n <= #ORDERS then
			send(n)
		end
	end)
end

return Signal
