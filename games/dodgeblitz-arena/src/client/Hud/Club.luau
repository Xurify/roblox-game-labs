--!strict
-- The clubhouse: your level sticker, the countdown to the next game, one menu button and the stall signs.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Icons = require(Kit:WaitForChild("Icons", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local World = require(Client:WaitForChild("World", 10) :: ModuleScript) :: any

local Club = { onMenu = function(_tab: string?) end }

local card: Frame
local level: TextLabel
local nextName: TextLabel
local sparks: TextLabel
local bars: { Frame } = {}
local star: ImageLabel
local story: ImageLabel
local storyText: TextLabel
local count: Frame
local countDigits: TextLabel
local countPlate: ImageLabel
local menuButton: ImageButton
local shown = false
local lastSparks: number? = nil
local lastLevel: number? = nil
local BARS = 12

function Club.init(layer: ScreenGui)
	card = Theme.make("Frame", {
		Name = "Card",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(-460, 72),
		Size = UDim2.fromOffset(400, 130),
		Parent = layer,
	})
	Screen.autoScale(card, 0.62)
	local plate =
		Theme.panel(card, Theme.slant(Theme.paper, Theme.ink), UDim2.fromOffset(316, 92), UDim2.fromOffset(62, 14))
	nextName = Theme.text(plate, "big", "", 20, Theme.ink, {
		Position = UDim2.fromOffset(54, 9),
		Size = UDim2.fromOffset(250, 26),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for i = 1, BARS do
		local b = Theme.make("Frame", {
			Position = UDim2.fromOffset(56 + (i - 1) * 19, 40),
			Size = UDim2.fromOffset(15, 14),
			Rotation = 12,
			BackgroundColor3 = Theme.paperDark,
			BorderSizePixel = 0,
			Parent = plate,
		})
		Theme.make("UICorner", { CornerRadius = UDim.new(0, 3), Parent = b })
		bars[i] = b
	end
	local coin = Icons.make(plate, "star", 24, Theme.gold)
	coin.Position = UDim2.fromOffset(48, 58)
	Theme.stroke(coin, Theme.ink, 1.5, true)
	sparks = Theme.text(plate, "big", "0", 24, Theme.ink, {
		Position = UDim2.fromOffset(78, 56),
		Size = UDim2.fromOffset(160, 28),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	-- what is still open: the feud, or the run
	story = Theme.panel(card, Theme.brush(Theme.ink, 6), UDim2.fromOffset(330, 48), UDim2.fromOffset(52, 112))
	story.Visible = false
	storyText = Theme.text(story, "marker", "", 26, Theme.gold, { Size = UDim2.fromScale(1, 1) })
	star = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(62, 60),
		Size = UDim2.fromOffset(128, 128),
		ImageColor3 = Theme.coral,
		ZIndex = 3,
		Parent = card,
	})
	Images.apply(star, "star")
	level = Theme.text(card, "big", "1", 46, Theme.paper, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(60, 60),
		Size = UDim2.fromOffset(90, 60),
		ZIndex = 4,
	})
	Theme.stroke(level, Theme.ink, 3, true)

	count = Theme.make("Frame", {
		Name = "Countdown",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -140),
		Size = UDim2.fromOffset(340, 100),
		Parent = layer,
	})
	Screen.autoScale(count, 0.62)
	countPlate =
		Theme.panel(count, Theme.slant(Theme.teal, Theme.ink), UDim2.fromOffset(330, 72), UDim2.fromScale(0.5, 0))
	countPlate.AnchorPoint = Vector2.new(0.5, 0)
	local l = Theme.text(countPlate, "big", "NEXT GAME", 26, Theme.paper, {
		Position = UDim2.fromOffset(30, 0),
		Size = UDim2.new(0, 190, 1, -4),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	Theme.stroke(l, Theme.ink, 2.5, true)
	countDigits = Theme.text(countPlate, "big", "", 48, Theme.paper, {
		Position = UDim2.new(1, -112, 0, 0),
		Size = UDim2.new(0, 88, 1, -4),
	})
	Theme.stroke(countDigits, Theme.ink, 3, true)

	menuButton = Theme.button(layer, {
		name = "MenuButton",
		text = "CLUBHOUSE",
		icon = "three-stacked-squares-tilted",
		color = Theme.coral,
		size = UDim2.fromOffset(250, 68),
		position = UDim2.new(1, 320, 1, -30),
		anchor = Vector2.new(1, 1),
		textSize = 26,
	}, function()
		Club.onMenu()
	end)
	Screen.autoScale(menuButton, 0.72)
	if UserInputService.KeyboardEnabled then
		local cap = Theme.keycap(menuButton, "M", 34)
		cap.AnchorPoint = Vector2.new(0.5, 0.5)
		cap.Position = UDim2.new(0, -20, 0.5, 0)
	end
	Club.prompts(layer)
end

-- Drawn prompts for the stalls: a key-cap and a painted name that pop up over the counter.
function Club.prompts(_layer: ScreenGui)
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	ProximityPromptService.PromptShown:Connect(function(prompt)
		if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
			return
		end
		local board = Theme.make("BillboardGui", {
			Name = "StallPrompt",
			Adornee = prompt.Parent,
			Size = UDim2.fromOffset(330, 76),
			StudsOffsetWorldSpace = Vector3.new(0, 1, 0),
			AlwaysOnTop = true,
			Active = true,
			ResetOnSpawn = false,
			Parent = gui,
		})
		local btn = Theme.button(board, {
			name = "Open",
			text = tostring(prompt.ObjectText ~= "" and prompt.ObjectText or prompt.ActionText):upper(),
			color = Theme.coral,
			size = UDim2.fromOffset(270, 62),
			position = UDim2.fromScale(0.56, 0.5),
			anchor = Vector2.new(0.5, 0.5),
			textSize = 26,
		}, function()
			prompt:InputHoldBegin()
			task.wait()
			prompt:InputHoldEnd()
		end)
		if not UserInputService.TouchEnabled then
			local cap = Theme.keycap(btn, "E", 40)
			cap.AnchorPoint = Vector2.new(0.5, 0.5)
			cap.Position = UDim2.new(0, -14, 0.5, 0)
		end
		Motion.enter(btn, 0.4, 5, 0.55)
		Sound.play("uiHover")
		prompt.PromptHidden:Once(function()
			board:Destroy()
		end)
	end)
end

function Club.show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	local f, d = if on then 3.2 else 5, if on then 0.65 else 1
	Motion.spring(card, { Position = UDim2.fromOffset(if on then 14 else -460, 72) }, f, d)
	Motion.spring(count, { Position = UDim2.new(0.5, 0, 0, if on then 12 else -140) }, f, d)
	Motion.spring(menuButton, { Position = UDim2.new(1, if on then -30 else 320, 1, -30) }, f, d)
end

function Club.meta(s: any)
	local fd, run = s.feud, tonumber(s.winStreak) or 0
	local tale = if fd
		then `YOU {fd.me} - {fd.them} {tostring(fd.name):upper()}`
		elseif run >= 2 then `{run} IN A ROW`
		elseif (tonumber(s.bestStreak) or 0) >= 2 then `BEST RUN: {s.bestStreak} WINS`
		else ""
	story.Visible = tale ~= ""
	storyText.Text = tale
	story.Size = UDim2.fromOffset(math.clamp(#tale * 17 + 50, 200, 380), 48)
	local n = s.nextUnlock
	nextName.Text = if n then "NEXT: " .. (tostring(n.name):gsub(" badge$", "")):upper() else "EVERYTHING UNLOCKED"
	local k = if n then math.clamp(tonumber(n.progress) or 0, 0, 1) else 1
	for i, b in bars do
		local on = i <= math.floor(k * BARS + 0.5)
		task.delay(i * 0.03, function()
			b.BackgroundColor3 = if on then Theme.coral else Theme.paperDark
		end)
	end
	local money = tonumber(s.sparks) or 0
	local from = lastSparks or money
	lastSparks = money
	if money ~= from then
		Motion.count(sparks, from, money, 0.6)
		Motion.pop(sparks, 1.4)
	else
		sparks.Text = tostring(money)
	end
	local lv = tonumber(s.level) or 1
	level.Text = tostring(lv)
	if lastLevel and lv > lastLevel then
		Motion.pop(star, 2.5)
		Motion.pop(level, 2)
	end
	lastLevel = lv
end

local last = -1
function Club.count(seconds: number, phase: string)
	local t = math.max(0, math.ceil(seconds))
	if t ~= last then
		last = t
		countDigits.Text = tostring(t)
		Motion.pop(countDigits, 1)
		local gate = World.Hub.gate
		if gate then
			gate.Text = if phase == "intermission" then "NEXT GAME  " .. t else "GAME ON"
		end
		if shown and t <= 3 and t > 0 then
			Sound.play("tick", { pitch = 1.2 })
			Motion.pop(countPlate, 1)
		end
	end
end

function Club.step()
	if not shown then
		return
	end
	star.Rotation = os.clock() * 9 % 360
end

return Club
