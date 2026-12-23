--!strict
-- One line of coaching at a time for the first shows, and the phone-in card for swap calls.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Timber = require(script.Parent.Set.Timber)
local Ui = require(script.Parent.Ui)

local Coach = {}
local new, label = Ui.new, Ui.label
local off, V2 = UDim2.fromOffset, Vector2.new
local player = Players.LocalPlayer

local gui: ScreenGui
local root: Frame
local fit: UIScale
local card: Frame? = nil
local now = ""
local profile: any = nil
local done: { [string]: boolean } = {}

type Line = { id: string, text: string, key: string?, pad: string?, icon: string? }
local function say(line: Line?)
	local id = if line then line.id .. Ui.input() else ""
	if id == now then
		return
	end
	now = id
	local old = card
	card = nil
	if old then
		-- clear the desk at once: the next line may already be on its way in
		Motion.tween(Motion.scaleOf(old), 0.12, { Scale = 0 })
		task.delay(0.13, function()
			old:Destroy()
		end)
	end
	if not line then
		return
	end
	local c: Frame = new("Frame", root, {
		Name = "CueCard",
		AnchorPoint = V2(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, 40),
		Size = off(0, 58),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = P.Cream,
		Corner = 14,
		Stroke = { P.ChocolateDark, 3 },
	})
	new("UIListLayout", c, {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	new("UIPadding", c, { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 22) })
	if line.key and Ui.input() ~= "touch" then
		Ui.key(c, line.key, line.pad, 38).LayoutOrder = 1
	elseif line.icon then
		Icons.make(c, line.icon, 32, P.TomatoDark).LayoutOrder = 1
	end
	label(c, line.text, 25, P.ChocolateDark, { font = Ui.Strong, auto = true }).LayoutOrder = 2
	Motion.spring(c, { Position = UDim2.fromScale(0.5, 1) }, 3.6, 0.6)
	Sfx.play("ticket")
	card = c
end

local wallUntil, wallKind = 0, "wall"
local function pick(): Line?
	if player:GetAttribute("IsDirector") == true then
		return nil
	end
	local p = profile
	if not p then
		return nil
	end
	if Hud.fighting() then
		if (p.matches or 0) > 2 then
			return nil
		end
		local m = Hud.combat()
		if (m.kills or 0) > 0 then
			done.bonk = true
		end
		if (m.wood or 0) + (m.scrap or 0) > 0 or m.hasBow or m.sharpAxe then
			done.trunk = true
		end
		if m.hasBow or m.sharpAxe then
			done.make = true
		end
		if not done.bonk then
			return { id = "bonk", text = "Bonk the Stagehand", key = "LMB", pad = "xbox-rt", icon = "hammer-code" }
		elseif not done.trunk then
			return { id = "trunk", text = "Run into a prize trunk", icon = "gift-box" }
		elseif not done.make and (m.wood or 0) >= 3 then
			return { id = "make", text = "Make the plunger launcher", key = "2", pad = "xbox-y", icon = "crosshairs" }
		end
		local near = if Timber.dropped then nil else Timber.near()
		if near then
			wallUntil, wallKind = os.clock() + 4, near
		end
		-- stays up while you walk around the thing
		if os.clock() < wallUntil and not Timber.dropped then
			return {
				id = "wall",
				text = if wallKind == "card" then "Bonk a card, start the countdown" else "Knock the wall down on them",
				key = "LMB",
				pad = "xbox-rt",
				icon = "hammer-code",
			}
		end
		return nil
	end
	if player:GetAttribute("Eliminated") == true then
		return nil -- the studio is showing next week's cards there
	end
	if not p.starterOpened then
		return { id = "starter", text = "Your first costume is in the gold trunk", key = "W", icon = "gift-box" }
	end
	return nil
end

-- A bouncing cue arrow over the thing the card is talking about.
local arrow: BillboardGui? = nil
local function aim(line: Line?)
	local ch = player.Character
	local mine = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	local best: BasePart? = nil
	if line and mine and (line.id == "trunk" or line.id == "bonk") then
		local near = 90
		local stage = Workspace:FindFirstChild("MatchRuntime")
		for _, x in if stage then stage:GetDescendants() else {} do
			local part: BasePart? = nil
			if
				line.id == "trunk"
				and x.Name == "LootChest"
				and x:IsA("BasePart")
				and x:GetAttribute("Open") ~= true
			then
				part = x
			elseif line.id == "bonk" and x:IsA("Model") and x.Name == "Stagehand" then
				part = x:FindFirstChild("HumanoidRootPart") :: BasePart?
			end
			if part then
				local d = (part.Position - mine.Position).Magnitude
				if d < near then
					near, best = d, part
				end
			end
		end
	end
	if not best then
		if arrow then
			arrow:Destroy()
			arrow = nil
		end
		return
	end
	if not arrow then
		local k = Screen.scale()
		local b = Instance.new("BillboardGui")
		b.Name = "CueArrow"
		b.AlwaysOnTop = true
		b.LightInfluence = 0
		b.Size = off(64 * k, 64 * k)
		b.Parent = gui
		local disc = new("Frame", b, {
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.8, 0.8),
			BackgroundColor3 = P.Mustard,
			Corner = 40,
			Stroke = { P.ChocolateDark, 4 * k },
		})
		Icons.make(disc, "arrow-large-down", 34 * k, P.ChocolateDark)
		arrow = b
		task.spawn(function()
			while arrow == b do
				b.StudsOffsetWorldSpace = Vector3.new(0, 6.6 + math.abs(math.sin(os.clock() * 4)) * 1.1, 0)
				task.wait()
			end
		end)
	end
	if arrow then
		arrow.Adornee = best
	end
end

function Coach.updateProfile(p: any)
	profile = p
end

-- phone-in card: another player wants to swap
function Coach.call(from: string, userId: number, send: (string, any?) -> ())
	local old = root:FindFirstChild("PhoneIn")
	if old then
		old:Destroy()
	end
	local c: Frame = new("Frame", root, {
		Name = "PhoneIn",
		AnchorPoint = V2(1, 1),
		Position = UDim2.new(1, 420, 1, -60),
		Size = off(370, 154),
		BackgroundColor3 = P.Cream,
		Corner = 18,
		Stroke = { P.ChocolateDark, 4 },
	})
	local disc: Frame =
		new("Frame", c, { Position = off(16, 16), Size = off(56, 56), BackgroundColor3 = P.Tomato, Corner = 28 })
	Icons.make(disc, "phone-volume", 32, P.Cream).Size = UDim2.fromScale(1, 1)
	label(
		c,
		`{from} is on the line`,
		23,
		P.ChocolateDark,
		{ font = Ui.Strong, pos = off(84, 14), size = off(276, 30), align = "left" }
	)
	label(c, "Wants to swap costumes", 19, P.Chocolate, { pos = off(84, 44), size = off(276, 26), align = "left" })
	local over = false
	local function close()
		if over then
			return
		end
		over = true
		Motion.spring(c, { Position = UDim2.new(1, 420, 1, -60) }, 3, 1, function()
			c:Destroy()
		end)
	end
	Ui.button(c, {
		name = "AnswerCall",
		text = "ANSWER",
		icon = "phone",
		color = P.Teal,
		size = off(164, 56),
		pos = off(16, 86),
		px = 21,
		on = function()
			send("tradeAccept", { userId = userId })
			close()
		end,
	})
	Ui.button(c, {
		name = "HangUp",
		text = "HANG UP",
		icon = "phone-x",
		color = P.Tomato,
		size = off(164, 56),
		pos = off(190, 86),
		px = 21,
		on = close,
	})
	Motion.spring(c, { Position = UDim2.new(1, 0, 1, -60) }, 3.2, 0.6)
	task.spawn(function()
		for _ = 1, 4 do
			if over then
				return
			end
			Sfx.play("ding")
			Motion.impulse(disc, "Rotation", 500, 8, 0.2)
			task.wait(1.6)
		end
	end)
	task.delay(14, close)
end

function Coach.init()
	gui = Screen.layer("Coach", 12)
	root = new("Frame", gui, {
		Name = "Root",
		AnchorPoint = V2(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -124),
		Size = off(1200, 200),
		BackgroundTransparency = 1,
	})
	fit = Instance.new("UIScale")
	fit.Parent = root
	Screen.onLayout(function()
		local compact = Screen.compact()
		fit.Scale = if compact then 0.68 else Screen.scale()
		root.Size = off(Screen.viewport().X / fit.Scale - 40, 200)
		root.Position = UDim2.new(0.5, 0, 1, -(if compact then 104 else 152) * (if compact then 1 else fit.Scale))
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			gui.Enabled = Hud.clear()
			local line = pick()
			say(line)
			aim(line)
		end
	end)
	local _ = Workspace
end

return Coach
