--!strict
-- Signs: paper tags that live in the world. One prompt at a time, small pins for keys and friends, rising words.
local Kit = script.Parent.Parent.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Felt = require(script.Parent.Felt)

local Signs = {}
local off, scl = UDim2.fromOffset, UDim2.fromScale
local V2 = Vector2.new

local layer: ScreenGui
local touch = false

local function spot(at: Vector3): (Vector2, boolean)
	local camera = workspace.CurrentCamera
	local p, on = camera:WorldToViewportPoint(at)
	return V2(p.X, p.Y), on and p.Z > 0
end

-- the prompt ----------------------------------------------------------------
type Prompt = { root: Frame, card: ImageLabel, word: TextLabel, cap: Frame, icon: TextLabel, tail: Frame, wide: number }
local prompt: Prompt
local showing = ""
local promptAt: Vector3? = nil
local wantAt: Vector3? = nil
local fitTicks = 0

local function buildPrompt()
	local root = Felt.box(layer, "Prompt", off(300, 60), nil, V2(0.5, 1))
	root.Visible = false
	local tail = Felt.box(root, "Tail", off(18, 18), UDim2.new(0.5, 0, 1, 1), V2(0.5, 0.5))
	tail.BackgroundTransparency = 0
	tail.BackgroundColor3 = Felt.Paper
	tail.BorderSizePixel = 0
	tail.Rotation = 45
	local card = Felt.cloth(root, 300, 56, Felt.Paper, {
		look = "paper",
		stitch = Color3.fromRGB(214, 150, 120),
		radius = 16,
		shadow = 6,
	})
	card.Position = scl(0.5, 0.5)
	card.AnchorPoint = V2(0.5, 0.5)
	local cap = Felt.cap(root, "E", 36)
	cap.AnchorPoint = V2(0, 0.5)
	cap.Position = UDim2.new(0, 12, 0.5, -1)
	local icon = Icons.make(root, "hand-grip", 30, Felt.Berry)
	icon.AnchorPoint = V2(0, 0.5)
	icon.Position = UDim2.new(0, 14, 0.5, 0)
	icon.Visible = false
	local word = Felt.text(root, "", 26, Felt.Ink, {
		font = Felt.Display,
		x = Enum.TextXAlignment.Left,
		position = off(58, 0),
		size = UDim2.new(1, -66, 1, -2),
	})
	root.ZIndex = 8 -- over the pins
	prompt = { root = root, card = card, word = word, cap = cap, icon = icon, tail = tail, wide = 0 }
end

-- The engine measures text a frame late, so this also runs on every step while the tag is up.
local function fitPrompt()
	local n = #prompt.word.Text
	local room = math.max(1, prompt.root.Size.X.Offset - 66)
	local ratio = math.max(0.05, prompt.word.AbsoluteSize.X / room)
	local measured = math.clamp(prompt.word.TextBounds.X / ratio, n * 11, n * 16)
	local wide = math.ceil((measured + 86) / 24) * 24
	if wide ~= prompt.wide then
		prompt.wide = wide
		prompt.root.Size = off(wide, 60)
		Felt.dye(prompt.card, wide, 56, Felt.Paper, {
			look = "paper",
			stitch = Color3.fromRGB(214, 150, 120),
			radius = 16,
			shadow = 6,
		})
	end
end

-- Call every frame. nil hides the tag.
function Signs.prompt(at: Vector3?, key: string, text: string?, icon: string?)
	wantAt = if text then at else nil
	local id = if wantAt then key .. (text :: string) else ""
	if id ~= showing then
		showing = id
		if wantAt and text then
			prompt.word.Text = text
			touch = Screen.compact()
			prompt.cap.Visible = not touch
			prompt.icon.Visible = touch
			if touch and icon then
				Icons.set(prompt.icon, icon)
			end
			local child = prompt.cap:FindFirstChild("Text", true)
			if child and child:IsA("TextLabel") then
				child.Text = key
			end
			fitPrompt()
			fitTicks = 2
			if not prompt.root.Visible then
				promptAt = wantAt
			end
			prompt.root.Visible = true
			Motion.enter(prompt.root, 0.6, 5, 0.55)
		else
			Motion.tween(
				Motion.scaleOf(prompt.root),
				0.1,
				{ Scale = 0 },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			task.delay(0.1, function()
				if showing == "" then
					prompt.root.Visible = false
				end
			end)
		end
	end
end

function Signs.press()
	Motion.pop(prompt.root, 2)
	local child = prompt.cap:FindFirstChild("Text", true)
	if child and child:IsA("TextLabel") then
		Felt.tapKey(child.Text)
	end
end

-- pins ------------------------------------------------------------------------
export type Pin = { id: string, at: Vector3, kind: string, note: string? }
type Pinned =
	{ root: Frame, arrow: Frame, note: TextLabel, scale: UIScale, lastNote: string, pos: Vector2, seen: number }
local pins: { [string]: Pinned } = {}

local function buildPin(kind: string): Pinned
	local root = Felt.box(layer, "Pin", off(58, 58), nil, V2(0.5, 0.5))
	local arrow = Felt.box(root, "Arrow", scl(1, 1), scl(0.5, 0.5), V2(0.5, 0.5))
	local tip = Felt.box(arrow, "Tip", off(18, 18), UDim2.new(1, -5, 0.5, 0), V2(0.5, 0.5))
	tip.BackgroundTransparency = 0
	tip.BorderSizePixel = 0
	tip.Rotation = 45
	local color = if kind == "key" then Felt.Butter elseif kind == "box" then Felt.Coral else Felt.Lavender
	tip.BackgroundColor3 = color
	local back = Felt.cloth(root, 58, 58, color, { radius = 29, shadow = 5, stitch = Felt.Cream })
	back.Position = scl(0.5, 0.5)
	back.AnchorPoint = V2(0.5, 0.5)
	if kind == "key" then
		local k = Felt.key(root, 27, false)
		k.AnchorPoint = V2(0.5, 0.5)
		k.Position = scl(0.5, 0.5)
	else
		local i = Icons.make(root, if kind == "box" then "gift-box" else "eye", 32, Felt.Cream)
		i.AnchorPoint = V2(0.5, 0.5)
		i.Position = scl(0.5, 0.5)
	end
	local note = Felt.text(root, "", 20, Felt.Cream, {
		font = Felt.Display,
		outline = Felt.Night,
		thick = 3,
		size = off(140, 24),
		position = UDim2.new(0.5, 0, 1, 2),
		anchor = V2(0.5, 0),
	})
	Motion.enter(root, 0.2, 4, 0.5)
	return {
		root = root,
		arrow = arrow,
		note = note,
		scale = Motion.scaleOf(root),
		lastNote = "",
		pos = V2(-1, -1),
		seen = 0,
	}
end

function Signs.pins(list: { Pin })
	if #list == 0 and next(pins) == nil then
		return
	end
	local camera = workspace.CurrentCamera
	local view = camera.ViewportSize
	local now = os.clock()
	local k = Screen.scale()
	local mx, top, bottom = 70 * k, 150 * k, 150 * k
	for _, p in list do
		local pin = pins[p.id]
		if not pin then
			pin = buildPin(p.kind)
			pins[p.id] = pin
		end
		pin.seen = now
		local rel = camera.CFrame:PointToObjectSpace(p.at)
		local s, on = spot(p.at)
		local inside = on and s.X > mx and s.X < view.X - mx and s.Y > top * 0.7 and s.Y < view.Y - bottom
		if not inside then
			-- slide round the edge towards it
			local d = V2(rel.X, if rel.Z > 0 then math.abs(rel.Y) + math.abs(rel.Z) else -rel.Y)
			if d.Magnitude < 0.01 then
				d = V2(0, 1)
			end
			local half = V2(view.X / 2 - mx, (view.Y - top - bottom) / 2)
			local mid = V2(view.X / 2, top + half.Y)
			local u = d.Unit
			local r = math.min(half.X / math.max(1e-3, math.abs(u.X)), half.Y / math.max(1e-3, math.abs(u.Y)))
			s = mid + u * r
			pin.arrow.Rotation = math.deg(math.atan2(u.Y, u.X))
		else
			pin.arrow.Rotation = 90
		end
		if math.abs(s.X - view.X / 2) < 270 * k then
			-- the toy strip and the cards live at the bottom middle
			s = V2(s.X, math.min(s.Y, view.Y - 205 * k))
		end
		pin.pos = if pin.pos.X < 0 then s else pin.pos:Lerp(s, 0.35)
		pin.root.Position = off(pin.pos.X, pin.pos.Y)
		local dist = (camera.CFrame.Position - p.at).Magnitude
		local size = math.clamp(1.12 - dist / 260, 0.66, 1) * k
		local sc = pin.scale
		sc.Scale += (size - sc.Scale) * 0.2
		local txt = p.note or ""
		if txt ~= pin.lastNote then
			pin.lastNote = txt
			pin.note.Text = txt
		end
	end
	for id, pin in pins do
		if pin.seen ~= now then
			pins[id] = nil
			pin.root:Destroy()
		end
	end
end

-- rising words -----------------------------------------------------------------
local live = 0
function Signs.float(at: Vector3, text: string, color: Color3, icon: string?, size: number?)
	if live > 8 then
		return
	end
	live += 1
	local root = Felt.box(layer, "Float", off(420, 60), nil, V2(0.5, 0.5))
	root.ZIndex = 6
	local l = Felt.text(root, text, size or 34, color, {
		font = Felt.Display,
		outline = Felt.Night,
		thick = 4,
		size = scl(1, 1),
	})
	if icon then
		local i = Icons.make(root, icon, (size or 34) + 2, color)
		i.AnchorPoint = V2(1, 0.5)
		i.Position = UDim2.new(0.5, -l.TextBounds.X / 2 - 8, 0.5, 0)
	end
	Motion.enter(root, 0.3, 4.5, 0.45)
	local t0 = os.clock()
	task.spawn(function()
		while true do
			local t = os.clock() - t0
			if t > 1.25 then
				break
			end
			local s, on = spot(at + Vector3.new(0, 1.2 + (1 - (1 - math.min(1, t / 1.1)) ^ 3) * 2.6, 0))
			root.Visible = on
			-- the clock and the keys along the top stay readable
			root.Position = off(s.X, math.max(s.Y, 128 * Screen.scale() + 16))
			root.Rotation = math.sin(t * 5) * 2
			if t > 0.95 then
				l.TextTransparency = (t - 0.95) / 0.3
				local st = l:FindFirstChildOfClass("UIStroke")
				if st then
					st.Transparency = l.TextTransparency
				end
			end
			task.wait()
		end
		live -= 1
		root:Destroy()
	end)
end

-- Four fat letters that jump out of a toy one after the other.
function Signs.boo(at: Vector3)
	local root = Felt.box(layer, "Boo", off(360, 150), nil, V2(0.5, 0.5))
	root.ZIndex = 9
	local big = if Screen.compact() then 124 else 172
	local tints = { Felt.Butter, Felt.Coral, Felt.Mint, Felt.Butter }
	for i, letter in { "B", "O", "O", "!" } do
		local spotX = (i - 2.4) * big * 0.68
		local cell = Felt.box(
			root,
			letter .. i,
			off(big, big),
			UDim2.new(0.5, spotX, 0.5, if i % 2 == 0 then -8 else 8),
			V2(0.5, 0.5)
		)
		cell.Rotation = ({ -11, -3, 5, 13 })[i]
		Felt.text(cell, letter, big, tints[i], {
			font = Felt.Display,
			outline = Felt.Night,
			thick = 11,
			size = scl(1, 1),
		})
		cell.Visible = false
		task.delay((i - 1) * 0.045, function()
			cell.Visible = true
			Motion.enter(cell, 0.1, 5, 0.38)
		end)
	end
	local t0 = os.clock()
	task.spawn(function()
		while true do
			local t = os.clock() - t0
			if t > 1.45 then
				break
			end
			local s, on = spot(at + Vector3.new(0, 1.5 + math.min(1, t) * 1.2, 0))
			root.Visible = on
			root.Position = off(s.X + math.sin(t * 60) * 5 * math.max(0, 0.4 - t), s.Y)
			if t > 1.2 then
				Motion.scaleOf(root).Scale = math.max(0.01, 1 - (t - 1.2) / 0.25)
			end
			task.wait()
		end
		root:Destroy()
	end)
end

function Signs.show(on: boolean)
	layer.Enabled = on
end

local aside = 0
function Signs.step(dt: number, me: Vector3?)
	if prompt.root.Visible then
		if fitTicks > 0 then
			fitTicks -= 1
			fitPrompt()
		end
		if wantAt then
			local from = promptAt or wantAt
			promptAt = from:Lerp(wantAt, 1 - math.exp(-dt * 18))
		end
		if promptAt then
			local s, on = spot(promptAt)
			local view = workspace.CurrentCamera.ViewportSize
			local k = Screen.scale()
			local half = prompt.wide * k / 2 + 12
			if not on then
				s = V2(view.X / 2, view.Y * 0.6)
			end
			local top = math.min(210 * k, view.Y * 0.35)
			-- never over the player's own face: step aside, away from him
			local goal = 0
			if me then
				local face, seen = spot(me + Vector3.new(0, 1.5, 0))
				local clear = half + 46 * k
				if seen and math.abs(s.Y - face.Y) < 88 * k and math.abs(s.X - face.X) < clear then
					goal = face.X + (if s.X >= face.X then clear else -clear) - s.X
				end
			end
			aside += (goal - aside) * (1 - math.exp(-dt * 12))
			prompt.root.Position = off(
				math.clamp(s.X + aside, half, math.max(half, view.X - half)),
				math.clamp(s.Y + math.sin(os.clock() * 3) * 3, top, math.max(top, view.Y - 230 * k))
			)
		end
	end
end

function Signs.start()
	layer = Screen.layer("Signs", 3, true)
	buildPrompt()
end

return Signs
