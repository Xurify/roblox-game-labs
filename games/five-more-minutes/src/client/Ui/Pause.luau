--!strict
--[[ Settings: a patch of cloth hung up with two safety pins. Three tapes with a button to slide, one button to do up.
  Pause.toggle()  Pause.open: boolean  Pause.on.change(name, value)      "music", "sounds", "mouse" 0..1, "shake" boolean ]]
local Client = script.Parent.Parent
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local Letters = require(script.Parent.Letters)
local Sew = require(script.Parent.Sew)
local Woven = require(script.Parent.Woven)
local Watch = require(Client.Watch)

local Pause = {}
Pause.open = false
Pause.on = { change = function(_: string, _: any) end, sound = function(_: string) end }
Pause.values = { music = 0.7, sounds = 0.8, mouse = 0.5, shake = true } :: { [string]: any }

local D = UDim2.new
local layer = Screen.layer("Settings", 9)
layer.Enabled = false
local sheet: Frame? = nil

local function image(parent: Instance, p: Sew.Piece, at: UDim2): ImageLabel
	local l = Instance.new("ImageLabel")
	Sew.on(l, p)
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = at
	l.Size = UDim2.fromOffset(p.w, p.h)
	l.Parent = parent
	return l
end

-- a safety pin, closed, lying a little aslant
local function pin(): Sew.Piece
	return Sew.once("pin", function()
		local c = { r = 0, g = 0, b = 0, a = 0 }
		local image2 = Sew.paint(260, 84, function(x, y)
			c.r, c.g, c.b, c.a = 0, 0, 0, 0
			local function d(px: number, py: number): number
				local top, low = Sew.line(px, py, 40, 24, 214, 30) - 4, Sew.line(px, py, 40, 58, 212, 46) - 3.4
				local coil = math.abs(math.sqrt((px - 36) ^ 2 + (py - 41) ^ 2) - 15) - 4
				local cap = Sew.box(px - 224, py - 37, 20, 17, 13)
				return math.min(top, low, coil, cap)
			end
			Sew.over(c, 0.03, 0.02, 0.07, 0.45 * (1 - Sew.edge(-3, 8, d(x - 3, y - 7))))
			local e = d(x, y)
			local up = d(x, y - 2)
			local k = 0.66 + 0.16 * math.clamp(up - e, -2, 2) + 0.1 * math.noise(x * 0.05, y * 0.1, 2)
			Sew.over(c, k * 1.02, k * 0.96, k * 0.86, 1 - Sew.edge(-0.7, 0.7, e))
			return c.r, c.g, c.b, c.a
		end)
		return { image = image2, w = 130, h = 42, slice = nil, pad = 0 }
	end)
end
-- a yellow tape measure
local function tape(w: number): Sew.Piece
	return Sew.once("tape" .. w, function()
		local W, H = w * 2, 72
		local c = { r = 0, g = 0, b = 0, a = 0 }
		local image2 = Sew.paint(W, H, function(x, y)
			c.r, c.g, c.b, c.a = 0, 0, 0, 0
			local cy = 34
			Sew.over(
				c,
				0.03,
				0.02,
				0.07,
				0.4 * (1 - Sew.edge(-4, 9, Sew.box(x - W / 2 - 2, y - cy - 7, W / 2 - 14, 20, 3)))
			)
			local e = Sew.box(x - W / 2, y - cy, W / 2 - 14, 20, 3)
			local k = Sew.linen(x, y, 2.2) * (1.04 - 0.1 * (y - cy) / 20)
			Sew.over(c, 0.96 * k, 0.8 * k, 0.42 * k, 1 - Sew.edge(-0.6, 0.6, e))
			local s = (x - 22) / 16
			local n = math.floor(s + 0.5)
			local long = if n % 5 == 0 then 19 else 10
			if e < 0 and math.abs(s - n) * 16 < 1.5 and y < cy - 20 + long then
				Sew.over(c, 0.24, 0.16, 0.2, 0.85)
			end
			return c.r, c.g, c.b, c.a
		end)
		return { image = image2, w = w, h = H / 2, slice = nil, pad = 0 }
	end)
end

local WIDE = 270
local function slider(parent: Instance, name: string, text: string, y: number)
	local t = Woven.text(parent, 30, Sew.cream)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = D(0, 52, 0, y - 18)
	t.Size = UDim2.fromOffset(120, 40)
	t.Text = text
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = ""
	b.BackgroundTransparency = 1
	b.AnchorPoint = Vector2.new(0, 0.5)
	b.Position = D(0, 172, 0, y)
	b.Size = UDim2.fromOffset(WIDE, 58)
	b.Parent = parent
	image(b, tape(WIDE), UDim2.fromScale(0.5, 0.5))
	local knob = image(b, Sew.button("slide", 20, Sew.red, Sew.cream), D(0, 0, 0.5, 0))
	local function put(k: number, tell: boolean)
		k = math.clamp(math.floor(k * 20 + 0.5) / 20, 0, 1)
		knob.Position = D(0, 16 + (WIDE - 32) * k, 0.5, -1)
		if tell and Pause.values[name] ~= k then
			Pause.values[name] = k
			Motion.pop(knob, 0.2)
			Pause.on.sound("stitch")
			Pause.on.change(name, k)
		end
	end
	put(Pause.values[name], false)
	local held: InputObject? = nil
	local function follow(x: number)
		put((x - b.AbsolutePosition.X) / math.max(b.AbsoluteSize.X, 1), true)
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			held = i
			follow(i.Position.X)
		elseif i.KeyCode == Enum.KeyCode.DPadLeft or i.KeyCode == Enum.KeyCode.DPadRight then
			put(Pause.values[name] + (if i.KeyCode == Enum.KeyCode.DPadLeft then -0.1 else 0.1), true)
		end
	end)
	UserInputService.InputChanged:Connect(function(i)
		if held and (i == held or i.UserInputType == Enum.UserInputType.MouseMovement) then
			follow(i.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(i)
		if held and (i == held or i.UserInputType == Enum.UserInputType.MouseButton1) then
			held = nil
		end
	end)
end

local function build(): Frame
	local f = Instance.new("Frame")
	f.Name = "Sheet"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0)
	f.Size = UDim2.fromOffset(490, 440)
	f.Position = D(0.5, 0, 0, -520)
	f.Parent = layer
	Screen.autoScale(f, 0.78)
	image(
		f,
		Sew.strap("sheet", {
			w = 476,
			h = 436,
			cloth = Color3.fromRGB(58, 60, 118),
			thread = Color3.fromRGB(196, 178, 238),
			round = 24,
		}),
		UDim2.fromScale(0.5, 0.5)
	)
	for _, s in { -1, 1 } do
		local p = image(f, pin(), D(0.5, s * 168, 0, 10))
		p.Rotation = s * 9
		p.ZIndex = 3
	end
	slider(f, "music", "Music", 92)
	slider(f, "sounds", "Sounds", 166)
	slider(f, "mouse", "Mouse", 240)
	-- done up or undone
	local t = Woven.text(f, 30, Sew.cream)
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.Position = D(0, 52, 0, 296)
	t.Size = UDim2.fromOffset(120, 40)
	t.Text = "Shaking"
	local b = Instance.new("TextButton")
	b.Name, b.Text = "shake", ""
	b.BackgroundTransparency = 1
	b.AnchorPoint = Vector2.new(0, 0.5)
	b.Position = D(0, 172, 0, 314)
	b.Size = UDim2.fromOffset(WIDE, 58)
	b.Parent = f
	local yes, no = Woven.text(b, 26, Sew.cream), Woven.text(b, 26, Sew.cream)
	yes.Text, no.Text = "On", "Off"
	yes.Position, no.Position = D(0, 0, 0, 3), D(1, -76, 0, 3)
	yes.Size, no.Size = UDim2.fromOffset(76, 58), UDim2.fromOffset(76, 58)
	image(
		b,
		Sew.strap("hole", { w = 116, h = 46, cloth = Color3.fromRGB(240, 176, 82), thread = Sew.cream, round = 20 }),
		UDim2.fromScale(0.5, 0.5)
	)
	local knob = image(b, Sew.button("slide", 20, Sew.red, Sew.cream), UDim2.fromScale(0.5, 0.5))
	local function show()
		local v = Pause.values.shake
		Motion.spring(
			knob,
			{ Position = D(0.5, if v then -30 else 30, 0.5, -1), Rotation = if v then 0 else 180 },
			5,
			0.6
		)
		yes.TextTransparency, no.TextTransparency = if v then 0 else 0.55, if v then 0.55 else 0
	end
	show()
	b.Activated:Connect(function()
		Pause.values.shake = not Pause.values.shake
		Pause.on.sound("stitch")
		Pause.on.change("shake", Pause.values.shake)
		show()
	end)
	local back = Instance.new("ImageButton")
	back.Name = "Back"
	back.BackgroundTransparency = 1
	back.AutoButtonColor = false
	back.AnchorPoint = Vector2.new(0.5, 0.5)
	back.Position = D(0.5, 0, 1, -48)
	back.Size = UDim2.fromOffset(200, 74)
	back.Parent = f
	image(
		back,
		Sew.strap(
			"back",
			{ w = 200, h = 74, cloth = Color3.fromRGB(240, 176, 82), thread = Color3.fromRGB(255, 240, 208) }
		),
		UDim2.fromScale(0.5, 0.5)
	)
	local w = image(back, Letters.glyph("Back", 32), D(0.5, 0, 0.5, 3))
	w.ImageColor3 = Color3.fromRGB(62, 50, 104)
	Motion.button(back)
	back.Activated:Connect(function()
		Pause.toggle()
	end)
	return f
end

function Pause.toggle()
	Pause.open = not Pause.open
	Watch.testing = Pause.open -- the mouse is yours while it hangs there
	Pause.on.sound(if Pause.open then "cloth" else "touch")
	if Pause.open then
		layer.Enabled = true
		local f = sheet or build()
		sheet = f
		f.Rotation = 5
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = f:FindFirstChild("music") :: GuiObject
		end
		Motion.spring(
			f,
			{ Position = D(0.5, 0, 0.5, if Screen.compact() then -172 else -250), Rotation = 0 },
			3.2,
			0.62
		)
	elseif sheet then
		GuiService.SelectedObject = nil
		Motion.spring(sheet, { Position = D(0.5, 0, 0, -620), Rotation = -4 }, 4.5, 1, function()
			layer.Enabled = Pause.open
		end)
	end
end

return Pause
