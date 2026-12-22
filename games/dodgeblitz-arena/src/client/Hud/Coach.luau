--!strict
-- One short line for a first-timer: a key and three words, only while that is the thing to do.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Fx = require(Client:WaitForChild("Fx", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Coach = { showing = false }

type Line = { key: string, text: string, touch: string, color: Color3 }
local LINES: { [string]: Line } = {
	throw = { key = "LMB", text = "HOLD, THEN LET GO", touch = "HOLD THROW, THEN LET GO", color = Theme.coral },
	grab = { key = "WASD", text = "RUN OVER A BALL", touch = "RUN OVER A BALL", color = Theme.violet },
	catch = {
		key = "RMB",
		text = "CATCH WHEN THE RING CLOSES",
		touch = "CATCH WHEN THE RING CLOSES",
		color = Theme.teal,
	},
	back = { key = "LMB", text = "IT'S HOT! THROW IT BACK", touch = "IT'S HOT! THROW IT BACK", color = Theme.gold },
}

local root: Frame
local fit: UIScale
local plate: ImageLabel?
local stage = ""
local shownStage = ""
local since = 0
local wide = 0

-- On touch the strip sits between the ammo plate and the thumb buttons, so it never covers THROW.
local function place()
	local touch = UserInputService.TouchEnabled
	if touch and Screen.compact() then
		root.Position = UDim2.new(0.5, -28, 1, -10)
		fit.Scale = 0.56
	elseif touch then
		root.Position = UDim2.new(0.5, -110, 1, -170)
		fit.Scale = 0.7
	else
		root.Position = UDim2.new(0.5, 330, 1, -34)
		fit.Scale = Screen.scale() * (if Screen.compact() then 0.6 else 1)
	end
end

function Coach.init(layer: ScreenGui)
	root = Theme.make("Frame", {
		Name = "Coach",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(720, 84),
		Parent = layer,
	})
	fit = Theme.make("UIScale", { Parent = root })
	Screen.onLayout(place)
end

local function draw(id: string)
	if plate then
		local old = plate
		plate = nil
		Motion.tween(old, 0.14, { Position = UDim2.new(0.5, 0, 0, 160) })
		task.delay(0.16, function()
			old:Destroy()
		end)
	end
	local l = LINES[id]
	if not l then
		return
	end
	local touch = UserInputService.TouchEnabled
	local text = if touch then l.touch else l.text
	wide = if touch then #text * 19 + 56 else #text * 21 + 150
	place()
	local p = Theme.panel(root, Theme.slant(l.color, Theme.ink), UDim2.fromOffset(wide, 72), UDim2.new(0.5, 0, 0, 170))
	p.AnchorPoint = Vector2.new(0.5, 0)
	local label = Theme.text(p, "big", text, 32, Theme.paper, {
		Position = UDim2.fromOffset(if touch then 0 else 84, 0),
		Size = UDim2.new(1, if touch then 0 else -96, 1, -4),
	})
	Theme.stroke(label, Theme.ink, 3, true)
	if not touch then
		local cap = Theme.keycap(p, l.key, 50)
		cap.AnchorPoint = Vector2.new(0.5, 0.5)
		cap.Position = UDim2.new(0, 52, 0.5, -2)
	end
	Motion.spring(p, { Position = UDim2.fromScale(0.5, 0) }, 4, 0.55)
	Sound.play("page", { vol = 0.6 })
	plate = p
end

function Coach.set(id: string)
	stage = id
	since = os.clock()
end

local emptyAt, holdAt, wasHolding = os.clock(), os.clock(), false
local backs, wasHot = 0, false

-- What the player should do in this very moment, or nothing. Each line retires after two goes and only
-- comes back for somebody who has stood still with a ball (or without one) for a while.
local function wanted(c: Model): string
	local now = os.clock()
	local holding = (c:GetAttribute("Holding") or "") ~= ""
	local hot = c:GetAttribute("Heated") == true
	if holding ~= wasHolding then
		wasHolding = holding
		if holding then
			holdAt = now
		else
			emptyAt = now
			if wasHot then
				backs += 1
			end
		end
	end
	wasHot = hot and holding
	if holding then
		if hot then
			return if backs < 2 then "back" else ""
		end
		return if Fx.stats.throws < 2 or now - holdAt > 7 then "throw" else ""
	end
	-- the closing ring carries its own prompt once a ball is on its way
	if Fx.incomingId then
		return ""
	end
	if stage == "catch" and Fx.stats.catches < 2 and now - since < 6 then
		return "catch"
	end
	return if now - emptyAt > (if Fx.stats.throws < 2 then 1.4 else 9) then "grab" else ""
end

function Coach.step(live: boolean)
	local c = Players.LocalPlayer.Character
	local want = if live and c and c:GetAttribute("KO") ~= true then wanted(c) else ""
	if want ~= shownStage then
		shownStage = want
		Coach.showing = want ~= ""
		draw(want)
	end
	if plate then
		plate.Rotation = -1.5 + math.sin(os.clock() * 4) * 0.5
	end
end

return Coach
