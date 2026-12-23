--!strict
-- The title sequence: a row of identical spies cut from paper, one of them the wrong colour.
-- It stands in front of everything until the museum is dressed, then opens like a camera iris.
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)
local Sounds = require(script.Parent.Sounds)
local arrived = require(script.Parent.Parent.Arrived)

local Title = {}
local INK_DEEP = Color3.fromRGB(74, 14, 26)

-- One spy in hat and trench coat, 220 x 560.
function Title.spy(): { { number } }
	return {
		{
			14,
			104,
			58,
			80,
			80,
			74,
			88,
			34,
			104,
			24,
			124,
			30,
			142,
			22,
			158,
			36,
			164,
			74,
			190,
			80,
			212,
			96,
			168,
			100,
			116,
			106,
			60,
			106,
		},
		{ 84, 98, 156, 94, 154, 128, 138, 154, 110, 156, 90, 134 },
		{
			96,
			146,
			74,
			136,
			66,
			170,
			34,
			190,
			20,
			262,
			26,
			372,
			46,
			380,
			54,
			300,
			62,
			330,
			46,
			452,
			82,
			446,
			90,
			460,
			120,
			440,
			150,
			462,
			160,
			448,
			200,
			450,
			180,
			328,
			188,
			300,
			196,
			378,
			218,
			370,
			222,
			260,
			206,
			190,
			174,
			172,
			168,
			134,
			148,
			148,
			122,
			178,
		},
		{ 78, 440, 118, 436, 108, 548, 62, 556, 60, 546, 82, 536 },
		{ 128, 436, 170, 440, 164, 536, 190, 546, 186, 556, 138, 548 },
	}
end

local function spyLayers(color: Color3, trim: Color3?): { Cut.Layer }
	local out: { Cut.Layer } = {}
	for _, poly in Title.spy() do
		table.insert(out, { poly = poly, color = color, shadow = 5 })
	end
	if trim then
		table.insert(out, { poly = { 78, 70, 166, 68, 167, 80, 79, 84 }, color = trim })
		table.insert(out, { poly = { 122, 178, 140, 200, 126, 330, 112, 330, 106, 200 }, color = trim })
		table.insert(out, { poly = { 124, 116, 150, 110, 146, 124, 126, 126 }, color = P.ivory, grain = 0 })
		table.insert(out, { poly = { 134, 112, 142, 111, 141, 124, 134, 125 }, color = P.ink, grain = 0 })
	end
	return out
end

-- A crisp iris of any size: a hollow circle with a very thick rim.
function Title.iris(order: number, color: Color3): (ScreenGui, (radius: number, time: number, closing: boolean?) -> ())
	local gui = Screen.layer("Iris", order, true)
	local hole = Instance.new("Frame")
	hole.AnchorPoint = Vector2.new(0.5, 0.5)
	hole.Position = UDim2.fromScale(0.5, 0.52)
	hole.BackgroundTransparency = 1
	hole.Size = UDim2.fromOffset(4000, 4000)
	hole.Parent = gui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(1, 0)
	round.Parent = hole
	local rim = Instance.new("UIStroke")
	rim.Thickness = 2400
	rim.Color = color
	rim.Parent = hole
	return gui,
		function(radius: number, time: number, closing: boolean?)
			Motion.tween(
				hole,
				time,
				{ Size = UDim2.fromOffset(radius * 2, radius * 2) },
				Enum.EasingStyle.Quint,
				if closing then Enum.EasingDirection.Out else Enum.EasingDirection.In
			)
		end
end

-- Close, run something in the dark, open again.
function Title.wipe(between: () -> ())
	local gui, move = Title.iris(150, P.ink)
	Sfx.play("iris")
	local v = Screen.viewport()
	move(v.Y * 0.16, 0.42, true)
	task.wait(0.55)
	move(0, 0.18, true)
	task.wait(0.2)
	between()
	task.wait(0.12)
	move(v.Magnitude * 0.62, 0.55)
	task.wait(0.56)
	gui:Destroy()
end

function Title.run(ready: () -> number, onOpen: () -> ())
	local began = os.clock()
	local gui = Screen.layer("Title", 100, true)
	local back = Instance.new("Frame")
	back.BorderSizePixel = 0
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = P.burgundy
	back.Parent = gui
	local art = Cut.box(back, 1600, 900)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	local fit = Instance.new("UIScale")
	fit.Parent = art
	local function refit()
		local v = Screen.viewport()
		fit.Scale = math.min(v.X / 1600, v.Y / 900)
	end
	Screen.onLayout(refit)
	refit()

	-- On a phone Roblox's own buttons sit where the D would be.
	local shift = if Screen.compact() then 74 else 0
	-- One P is not like the other, one spy is not like the others.
	local top = Cut.words(art, "DOPPEL", 262, { P.ivory, P.ivory, P.ivory, P.ochre, P.ivory, P.ivory }, 11, 0.9)
	top.Position = UDim2.fromOffset(84 + shift, 44)
	if Screen.compact() then
		-- Smaller and further right, so both of those buttons stay clear of the letters.
		top.Position = UDim2.fromOffset(264, 66)
		Motion.scaleOf(top).Scale = 0.88
	end
	top.ZIndex = 4
	local bottom = Cut.words(art, "AGENTS", 236, { P.ivory }, 5, 0.9)
	bottom.Position = UDim2.fromOffset(150 + shift, 304)
	bottom.ZIndex = 5
	-- Nothing moves until every sheet is painted; the plain curtain covers the wait.
	local starts: { () -> () } = {}
	local n = 0
	for _, word in { top, bottom } do
		for _, c in word:GetChildren() do
			if c:IsA("ImageLabel") then
				n += 1
				local at = n * 0.05
				local s = Motion.scaleOf(c)
				s.Scale = 0
				table.insert(starts, function()
					task.delay(at, function()
						Motion.spring(s, { Scale = 1 }, 5, 0.5)
					end)
				end)
			end
		end
	end

	-- Cut shapes, big to small, arriving as they are cut.
	local function arrive(i: GuiObject, from: UDim2, freq: number)
		local goal = i.Position
		i.Position = goal + from
		table.insert(starts, function()
			Motion.spring(i, { Position = goal }, freq, 0.8)
		end)
	end
	local slab = Cut.picture(art, "titleSlab", 800, 200, {
		{ poly = { 0, 70, 180, 40, 420, 62, 800, 8, 800, 200, 0, 200 }, color = INK_DEEP, shadow = 6 },
	}, 1)
	slab.Size = UDim2.fromOffset(2600, 480)
	slab.Position = UDim2.fromOffset(-500, 560)
	slab.ZIndex = 1
	arrive(slab, UDim2.fromOffset(0, 420), 2)
	local beam = Cut.picture(art, "titleBeam", 460, 450, {
		{ poly = { 330, 0, 460, 0, 460, 40, 300, 450, 20, 450 }, color = P.teal },
		{ poly = { 392, 0, 460, 0, 330, 450, 170, 450 }, color = Color3.fromRGB(44, 146, 138) },
	}, 1)
	beam.Size = UDim2.fromOffset(920, 900)
	beam.Position = UDim2.fromOffset(860, 0)
	beam.ZIndex = 1
	arrive(beam, UDim2.fromOffset(700, 0), 2.2)
	local crowd = Cut.box(art, 1600, 900)
	crowd.ZIndex = 3
	local spies = {}
	for i = 1, 9 do
		local odd = i == 7
		local s = Cut.picture(
			crowd,
			if odd then "spyOdd" else "spy",
			230,
			566,
			spyLayers(if odd then P.ochre else P.ink, if odd then P.burgundy else nil),
			1
		)
		s.AnchorPoint = Vector2.new(0.5, 1)
		local k = if odd then 0.8 else 0.68
		s.Size = UDim2.fromOffset(230 * k, 566 * k)
		s.Position = UDim2.fromOffset(-130 + i * 186, if odd then 934 else 912)
		s.ZIndex = if odd then 6 else 3
		arrive(s, UDim2.fromOffset(0, 620), 2.4 - i * 0.12)
		spies[i] = s
	end

	local tag = Cut.scrap(art, { w = 520, h = 60, color = P.ink, seed = 41, jag = 7, cuts = 2, res = 1 })
	tag.Position = UDim2.fromOffset(1072 + shift, 214)
	tag.Rotation = -3
	tag.ZIndex = 7
	arrive(tag, UDim2.fromOffset(900, -60), 2)
	local line =
		Cut.typed(tag, "Every guest here looks like you.", 27, P.ivory, { align = Enum.TextXAlignment.Center, h = 50 })
	line.ZIndex = 8

	-- A paper fuse, burning while the museum is built.
	local fuse = Cut.box(art, 440, 26, 1130 + shift, 340)
	fuse.ZIndex = 7
	fuse.Visible = false
	local track = Instance.new("Frame")
	track.BorderSizePixel = 0
	track.BackgroundColor3 = P.ink
	track.Size = UDim2.new(1, 0, 0, 6)
	track.Position = UDim2.fromOffset(0, 10)
	track.Rotation = -1
	track.Parent = fuse
	local burn = Instance.new("Frame")
	burn.BorderSizePixel = 0
	burn.BackgroundColor3 = P.ivory
	burn.Size = UDim2.fromScale(0, 1)
	burn.Parent = track

	local pressed = false
	local opening = false
	local go = Cut.button(art, {
		text = "CRASH THE PARTY",
		w = 480,
		h = 116,
		size = 55,
		color = P.ivory,
		ink = P.burgundy,
		icon = "bow-tie",
		seed = 18,
		onClick = function()
			pressed = true
		end,
	})
	go.gui.Position = UDim2.fromOffset(1098 + shift, 300)
	go.gui.Rotation = -3
	go.gui.ZIndex = 9
	go.gui.Visible = false
	local input = UserInputService.InputBegan:Connect(function(i)
		if
			i.UserInputType == Enum.UserInputType.Keyboard
			or i.UserInputType == Enum.UserInputType.Touch
			or i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Gamepad1
		then
			-- An early press counts: the curtain goes up the moment the museum is ready.
			pressed = true
		end
	end)

	local sheets = Cut.pending
	task.spawn(function()
		while (Cut.done < sheets and os.clock() - began < 9) or not arrived() do
			task.wait()
		end
		local curtain = gui.Parent and (gui.Parent :: Instance):FindFirstChild("Curtain")
		if curtain then
			curtain:Destroy()
		end
		began = os.clock()
		fuse.Visible = true
		for _, start in starts do
			start()
		end
		local shown = 0
		local readyAt = 0
		while not opening do
			local dt = task.wait()
			local now = os.clock() - began
			local real = math.clamp(ready(), 0, 1)
			shown += (real - shown) * math.min(1, dt * 5)
			burn.Size = UDim2.fromScale(shown, 1)
			-- Everybody sways together, stop-motion; the odd one is half a beat late.
			for i, s in spies do
				local beat = math.floor(now * 3.4 + (if i == 7 then 0.5 else 0))
				s.Rotation = if beat % 2 == 0 then -1.3 else 1.3
			end
			if (real >= 1 or now > 16) and now > 1.7 and readyAt == 0 then
				readyAt = now
				fuse.Visible = false
				go.gui.Visible = true
				Cut.slam(go.gui, 1.8)
				Sfx.play("stamp")
			end
			if readyAt > 0 and ((pressed and now > readyAt + 0.25) or now > readyAt + 7) then
				opening = true
			end
		end
		input:Disconnect()
		Sfx.play("snap")
		local iris, move = Title.iris(120, P.burgundy)
		local v = Screen.viewport()
		move(v.Y * 0.14, 0, true)
		task.wait()
		Sfx.play("iris")
		-- The art slides off as one sheet while the iris holds a small bright hole.
		Motion.tween(gui:FindFirstChildOfClass("Frame") :: Frame, 0.34, { Position = UDim2.fromScale(0, -1.05) })
		onOpen()
		task.wait(0.42)
		move(v.Magnitude * 0.62, 0.7)
		gui:Destroy()
		task.wait(0.72)
		iris:Destroy()
		Sounds.begin()
	end)
end

return Title
