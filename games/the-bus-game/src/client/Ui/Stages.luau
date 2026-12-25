--!strict
--[[ Stages: the choice of a stage. Five tall pictures of one town side by side fill the whole screen; the chosen one is wide.
  Stages.show(o)       o = { reached, best?, drive = (trip) -> (), back? = () -> () }
  Stages.hide()        Stages.isOpen()
  Stages.ready(reached)     unpack what this player will see first, while the title still hangs there
Which one is open, which one comes next and how wide each is: shared/Sim/Stages. The pictures: Ui/Pictures. ]]
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plan = require(ReplicatedStorage.Shared.Sim.Stages)
local Words = require(ReplicatedStorage.Shared.Words)
local Desk = require(script.Parent.Desk)
local Life = require(script.Parent.StageLife)
local Move = require(script.Parent.Move)
local Pictures = require(script.Parent.Pictures)
local Set = require(script.Parent.Set)

local Stages = {}
export type Ask = { reached: number, best: number?, drive: (number) -> (), back: (() -> ())? }

local hex = Color3.fromHex
local NIGHT, CREAM, SUN = hex("241A3C"), hex("FFF6E2"), hex("FFD48A")
-- the sky of each picture: stands there until the picture is unpacked
local SKY: { { Color3 } } = {
	{ hex("4A427E"), hex("E58F73"), hex("7D6078") },
	{ hex("4B4480"), hex("D8919A"), hex("3C5F8C") },
	{ hex("7FD8C6"), hex("2F8F98"), hex("3D6480") },
	{ hex("3F3D7C"), hex("C97A98"), hex("EDB9A0") },
	{ hex("4A427E"), hex("E0937F"), hex("1F7488") },
}
local WIDE, WIDE_PHONE = 3.4, 3.1 -- how many narrow ones the open one is worth
local GAP = 5
local SPEED = 13 -- of the spring: there after a third of a second

local shown: { close: (boolean) -> () }? = nil
function Stages.isOpen(): boolean
	return shown ~= nil
end

local function gradient(f: GuiObject, colours: { Color3 }?, clear: { number }?)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	if colours then
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, colours[1]),
			ColorSequenceKeypoint.new(0.45, colours[2]),
			ColorSequenceKeypoint.new(1, colours[3]),
		})
	end
	if clear then
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, clear[1]),
			NumberSequenceKeypoint.new(0.78, clear[2]),
			NumberSequenceKeypoint.new(1, clear[2]),
		})
	end
	g.Parent = f
end
local function plain(parent: Instance, name: string, z: number, colour: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = z
	if colour then
		f.BackgroundColor3 = colour
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	return f
end
local function photo(parent: Instance, name: string, z: number): ImageLabel
	local l = Instance.new("ImageLabel")
	l.Name = "Picture"
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.ScaleType = Enum.ScaleType.Crop
	l.ImageTransparency = 1
	l.ZIndex = z
	Pictures.put(l, name)
	l:SetAttribute("Is", name)
	l.Parent = parent
	return l
end
local function lock(parent: Instance): Frame
	local f = Set.frame(parent, "Lock", 64, 80, 32, 40, 1)
	local arch = Set.frame(f, "Arch", 34, 48, 32, 29, 1)
	local bow = Instance.new("UIStroke")
	bow.Color, bow.Thickness = CREAM, 8
	bow.Parent = arch
	Instance.new("UICorner", arch).CornerRadius = UDim.new(0.5, 0)
	local body = Set.frame(f, "Body", 58, 44, 32, 56, 2)
	body.BackgroundTransparency, body.BackgroundColor3 = 0, CREAM
	Instance.new("UICorner", body).CornerRadius = UDim.new(0, 10)
	local hole = Set.frame(f, "Hole", 13, 13, 32, 56, 3)
	hole.BackgroundTransparency, hole.BackgroundColor3 = 0, NIGHT
	Instance.new("UICorner", hole).CornerRadius = UDim.new(0.5, 0)
	return f
end

local function trips(i: number): string
	local s = Plan.LIST[i]
	return if s.last
		then Words.get("ui_stg_trips", { a = s.trip, b = s.last })
		else Words.get("ui_stg_on", { a = s.trip })
end

-- the picture that is open first, then the narrow ones, then the others that can be opened
function Stages.ready(reached: number)
	local v = Set.view()
	local across = if Set.small() then WIDE_PHONE else WIDE
	local kind = Plan.picture(v.X * across / (across + 4), v.Y)
	local first = Plan.furthest(reached)
	local names = { "stage" .. first .. "_" .. kind }
	for i in Plan.LIST do
		table.insert(names, "stage" .. i .. "_slim" .. (if Plan.isOpen(i, reached) then "" else "_grey"))
	end
	for i = first - 1, 1, -1 do
		table.insert(names, "stage" .. i .. "_" .. kind)
	end
	Pictures.hurry(names)
end

type Panel = {
	frame: Frame,
	slim: ImageLabel,
	inside: Frame, -- the open picture and what moves in it
	wide: ImageLabel?,
	kind: string,
	veil: Frame,
	small: Frame, -- the words of a narrow one
	big: Frame?,
	lock: Frame?,
	k: Move.Spring,
	seen: number, -- how far the narrow picture has come in
	seenWide: number,
	life: Life.Life?,
	shake: Move.Spring,
}

function Stages.show(o: Ask)
	if shown then
		return
	end
	local phone = Set.small()
	local chosen = Plan.furthest(o.reached)
	local over = false
	local gui = Instance.new("ScreenGui")
	gui.Name = "Stages"
	gui.ScreenInsets = Enum.ScreenInsets.None -- the pictures go to the very edge, also beside the notch of a telephone
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 4
	local root = plain(gui, "Root", 1, NIGHT)
	local cover = plain(gui, "Cover", 9, NIGHT) -- comes over the title and goes from the pictures
	cover.BackgroundTransparency = 1
	root.Visible = false

	local desk: Desk.Desk
	local panels: { Panel } = {}
	local choose: (number) -> ()
	local function drive()
		if not over then
			over = true
			Move.sound("signs_drive", 0.9)
			o.drive(Plan.LIST[chosen].trip)
			Stages.hide()
		end
	end
	local function back()
		if not over then
			over = true
			Stages.hide()
			if o.back then
				(o.back :: any)()
			end
		end
	end

	for i in Plan.LIST do
		local open = Plan.isOpen(i, o.reached)
		local trip = Plan.LIST[i].trip
		local f = plain(root, "Stage" .. i, 1, Color3.new(1, 1, 1))
		f.ClipsDescendants = true
		gradient(f, SKY[i])
		local slim = photo(f, "stage" .. i .. "_slim" .. (if open then "" else "_grey"), 2)
		slim.Size = UDim2.fromScale(1.02, 1)
		local inside = plain(f, "Open", 3)
		inside.AnchorPoint = Vector2.new(0.5, 0.5)
		inside.Position = UDim2.fromScale(0.5, 0.5)
		local veil = plain(f, "Veil", 4, NIGHT)
		-- below it is dark, so that words can be read
		local foot = plain(f, "Foot", 5, NIGHT)
		foot.AnchorPoint = Vector2.new(0, 1)
		foot.Position = UDim2.fromScale(0, 1)
		foot.Size = UDim2.fromScale(1, if phone then 0.52 else 0.4)
		gradient(foot, nil, { 1, 0.18 })

		-- words in units, 900 for the height of the screen
		local small = Set.frame(f, "Small", 220, 120, 0, 0, 6)
		Move.scale(small)
		small.AnchorPoint = Vector2.new(0.5, 1)
		Set.text(small, Words.get("ui_stg_" .. trip), if phone then 44 else 37, CREAM, 110, 38, 204, 50, { z = 1 })
		Set.text(
			small,
			if open then trips(i) else Words.get("ui_stg_lock", { n = Plan.need(i) }),
			if phone then 37 else 25,
			SUN,
			110,
			82,
			204,
			42,
			{ z = 1 }
		)
		local p: Panel = {
			frame = f,
			slim = slim,
			inside = inside,
			wide = nil,
			kind = "",
			veil = veil,
			small = small,
			big = nil,
			lock = nil,
			k = Move.spring(if i == chosen then 1 else 0, SPEED, 1),
			seen = if Pictures.has(slim:GetAttribute("Is") :: string) then 1 else 0,
			seenWide = 0,
			life = nil,
			shake = Move.spring(0, 22, 0.25),
		}
		if open then
			local w = if phone then 700 else 560
			local big = Set.frame(f, "Big", w, 420, 0, 0, 7)
			big.AnchorPoint = Vector2.new(0, 1)
			Move.scale(big)
			local best = Plan.best(i, o.best or 0)
			local size = if phone then 38 else 28
			local line = Set.text(
				big,
				trips(i),
				size,
				SUN,
				w / 2,
				if phone then 118 else 172,
				w,
				44,
				{ left = true, z = 1, scaled = false }
			)
			if best then
				-- the same line, but light: it is this crew's own
				local own = Words.get("ui_stg_best", { n = best })
				line.RichText = true
				line.Text = trips(i) .. '    <font color="#FFF6E2">' .. own .. "</font>"
			end
			-- Roblox draws no letters above 100: the frame around them is made larger
			local name = Set.frame(big, "Name", w, 100, w / 2 + 3, if phone then 184 else 232, 1)
			Set.text(name, Words.get("ui_stg_" .. trip), if phone then 99 else 86, CREAM, w / 2, 50, w, 100, {
				left = true,
				scaled = false,
				z = 1,
			})
			Set.text(
				big,
				Words.get("ui_stg_do_" .. trip),
				if phone then 40 else 27,
				CREAM,
				w / 2,
				if phone then 252 else 297,
				w,
				50,
				{ left = true, z = 1 }
			)
			local pw, ph = if phone then 300 else 256, if phone then 134 else 88
			local go = Desk.plate(big, Words.get("ui_play"), pw / 2 + 3, 412 - ph / 2, pw, ph, drive, "E")
			go.Name = "Go"
			-- a gamepad stays on this button, left and right open another picture
			go.NextSelectionLeft, go.NextSelectionRight = go, go
			p.big = big
			if i == chosen then
				Desk.first(go)
			end
		else
			local shut = lock(f)
			shut.ZIndex = 6
			Move.scale(shut)
			p.lock = shut
		end
		local press = Instance.new("TextButton")
		press.Name = "Choose"
		press.BackgroundTransparency = 1
		press.Text = ""
		press.AutoButtonColor = false
		press.Selectable = false
		press.Size = UDim2.fromScale(1, 1)
		press.ZIndex = 6
		press.Activated:Connect(function()
			choose(i)
		end)
		press.MouseEnter:Connect(function()
			if i ~= chosen and open then
				Move.sound("ui_touch")
			end
		end)
		press.Parent = f
		panels[i] = p
	end

	local way = Set.frame(root, "Back", 150, 62, 0, 0, 8)
	way.AnchorPoint = Vector2.new(0, 0)
	way.BackgroundTransparency, way.BackgroundColor3 = 0.14, NIGHT
	Instance.new("UICorner", way).CornerRadius = UDim.new(0.26, 0)
	local wayScale = Move.scale(way)
	Set.text(way, Words.get("ui_back"), 32, CREAM, 75, 31, 130, 44, { z = 1 }).Position = UDim2.fromScale(0.5, 0.5)
	local leave = Instance.new("TextButton")
	leave.Name = "Press"
	leave.BackgroundTransparency = 1
	leave.Text = ""
	leave.Size = UDim2.fromScale(1, 1)
	leave.ZIndex = 2
	leave.Activated:Connect(back)
	leave.Parent = way

	function choose(i: number)
		if over then
			return
		end
		if not Plan.isOpen(i, o.reached) then
			-- still locked: the lock says no
			if panels[i] then
				panels[i].shake.v += 26
				Move.sound("ui_touch")
			end
			return
		end
		if i ~= chosen then
			chosen = i
			Move.sound("ui_press")
			local go = panels[i].big and (panels[i].big :: Frame):FindFirstChild("Go")
			if go and go:IsA("GuiButton") then
				Desk.first(go)
			end
		end
	end
	local function turn(by: number)
		local to = Plan.move(chosen, by, o.reached)
		choose(if to == chosen then chosen + by else to)
	end
	local pushed = false
	ContextActionService:BindActionAtPriority(
		"StagesTurn",
		function(_, state, input)
			if input.KeyCode == Enum.KeyCode.Thumbstick1 then
				local x = input.Position.X
				if math.abs(x) < 0.4 then
					pushed = false
				elseif math.abs(x) > 0.6 and not pushed then
					pushed = true
					turn(math.sign(x))
				end
			elseif state == Enum.UserInputState.Begin then
				local left = input.KeyCode == Enum.KeyCode.Left
					or input.KeyCode == Enum.KeyCode.A
					or input.KeyCode == Enum.KeyCode.DPadLeft
					or input.KeyCode == Enum.KeyCode.ButtonL1
				turn(if left then -1 else 1)
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		3700,
		Enum.KeyCode.Left,
		Enum.KeyCode.Right,
		Enum.KeyCode.A,
		Enum.KeyCode.D,
		Enum.KeyCode.DPadLeft,
		Enum.KeyCode.DPadRight,
		Enum.KeyCode.ButtonL1,
		Enum.KeyCode.ButtonR1,
		Enum.KeyCode.Thumbstick1
	)

	-- it stands beside everything else that lies in front of you, so E, Enter, Q and the free mouse work as everywhere
	local signs = Players.LocalPlayer:WaitForChild("PlayerGui", 20) :: Instance
	local below = signs:FindFirstChild("Signs")
	desk = Desk.open(below or gui, { name = "StagesDesk", w = 4, h = 4, level = true, key = drive, back = back })

	local age, leaving = 0, -1
	local stop: () -> ()
	stop = Move.run(function(dt)
		age += dt
		if leaving >= 0 then
			leaving += dt
		end
		-- in: the night comes over the title, 0.12 s, then goes from the pictures. Out: the same way back
		if leaving >= 0 then
			cover.BackgroundTransparency = if leaving < 0.12 then 1 - leaving / 0.12 else (leaving - 0.12) / 0.22
			root.Visible = leaving < 0.12
			if leaving > 0.34 then
				gui:Destroy()
				return false
			end
		else
			cover.BackgroundTransparency = if age < 0.12 then 1 - age / 0.12 else (age - 0.12) / 0.24
			root.Visible = age >= 0.12
		end
		local size = gui.AbsoluteSize
		local u = size.Y / 900
		local calm = Move.calm()
		-- what the notch and the buttons of Roblox leave free
		local left, right = 0, 0
		if below and below:IsA("ScreenGui") then
			left = math.max(0, below.AbsolutePosition.X - gui.AbsolutePosition.X)
			right = math.max(0, size.X - left - below.AbsoluteSize.X)
		end
		local top = GuiService:GetGuiInset().Y
		local open: { number } = {}
		for i, p in panels do
			p.k.to = if i == chosen then 1 else 0
			-- without movement the picture changes at once and only fades
			open[i] = if calm then p.k.to else math.clamp(p.k:step(dt), 0, 1)
		end
		local wide = if phone then WIDE_PHONE else WIDE
		local row = Plan.row(open, size.X, math.max(2, GAP * u), wide)
		local whole = (size.X - 4 * math.max(2, GAP * u)) * wide / (wide + 4)
		for i, p in panels do
			local k, at = open[i], row[i]
			-- to whole pixels, so that no thin line of the night flickers between two of them
			local x = math.round(at.x)
			p.frame.Position = UDim2.fromOffset(x, 0)
			p.frame.Size = UDim2.new(0, math.round(at.x + at.w) - x, 1, 0)
			p.seen = if Pictures.has(p.slim:GetAttribute("Is") :: string) then math.min(1, p.seen + dt * 4) else 0
			p.slim.ImageTransparency = 1 - p.seen
			p.veil.BackgroundTransparency = 0.86 + 0.14 * k
			local words = math.clamp(k * 2.6 - 1.6, 0, 1)
			local unit = (p.small :: any):FindFirstChildOfClass("UIScale") :: UIScale
			-- half of a narrow one can lie under a notch: the words keep to the part that is seen
			local from = if i == 1 then left else 0
			local till = at.w - (if i == #panels then right else 0)
			unit.Scale = math.min(u, (till - from) / 214)
			p.small.Position = UDim2.new(0, (from + till) / 2, 1, -34 * u)
			Set.fade(p.small, 1 - k * 2.6)
			if p.lock then
				local s = (p.lock :: any):FindFirstChildOfClass("UIScale") :: UIScale
				s.Scale = u * (if phone then 1.15 else 0.95)
				p.lock.Position = UDim2.new(0, (from + till) / 2 + p.shake:step(dt) * 7 * u, 0.44, 0)
			end
			if p.big then
				Set.fade(p.big, words)
				local s = (p.big :: any):FindFirstChildOfClass("UIScale") :: UIScale
				local margin = 40 * u + from
				s.Scale = math.min(u, (whole - margin - 16 * u) / p.big.Size.X.Offset)
				p.big.Position = UDim2.new(0, margin, 1, -30 * u + (if calm then 0 else (1 - words) * 14 * u))
				-- the open picture is made when it is wanted, in the shape that fits this screen
				local kind = Plan.picture(whole, size.Y)
				if k > 0.02 and p.kind ~= kind then
					if p.wide then
						p.wide:Destroy()
					end
					p.kind = kind
					p.wide = photo(p.inside, "stage" .. i .. "_" .. kind, 1)
					p.seenWide = 0
				end
				local picture = p.wide
				if picture then
					local there = Pictures.has(picture:GetAttribute("Is") :: string)
					p.seenWide = if there then math.min(1, p.seenWide + dt * 5) else 0
					picture.ImageTransparency = 1 - p.seenWide * math.clamp(k * 4, 0, 1)
					p.inside.Visible = k > 0.01
					p.inside.Size = UDim2.new(0, whole * 1.04, 1.04, 0)
					picture.Size = UDim2.fromScale(1, 1)
					local drift = if calm then 0 else 1
					p.inside.Position = UDim2.new(
						0.5,
						math.sin(age * 0.11 + i) * whole * 0.014 * drift,
						0.5,
						math.sin(age * 0.083 + i * 2) * size.Y * 0.012 * drift
					)
					if k > 0.6 and not calm and not p.life then
						p.life = Life.new(i, p.inside)
					elseif (k < 0.3 or calm) and p.life then
						p.life.remove()
						p.life = nil
					end
					if p.life then
						p.life.step(dt, whole, size.Y, math.clamp(k * 2.5 - 1.5, 0, 1) * p.seenWide)
					end
				end
			end
		end
		wayScale.Scale = math.max(u, 0) * (if phone then 1.45 else 1)
		way.Position = UDim2.fromOffset(left + 26 * u, math.max(26 * u, top + 8))
		-- a thumb needs 56 pixels, however low the screen is
		way.Size = UDim2.fromOffset(150, math.max(62, 56 / math.max(0.1, wayScale.Scale)))
		return true
	end)
	gui.Parent = signs
	shown = {
		close = function(now: boolean)
			over = true
			ContextActionService:UnbindAction("StagesTurn")
			desk.close("below")
			if now then
				stop()
				gui:Destroy()
			else
				leaving = 0
			end
		end,
	}
end

function Stages.hide(now: boolean?)
	local s = shown
	shown = nil
	if s then
		s.close(now == true)
	end
end

return Stages
