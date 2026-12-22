--!strict
-- One short line for a first-timer: a key and three words, only while that is the thing to do.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Coach = {}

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
local plate: ImageLabel?
local stage = ""
local shownStage = ""
local since = 0
local wide = 0

function Coach.init(layer: ScreenGui)
	root = Theme.make("Frame", {
		Name = "Coach",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -40),
		Size = UDim2.fromOffset(720, 84),
		Parent = layer,
	})
	Screen.autoScale(root, 0.6)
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
	wide = #text * 21 + (if touch then 70 else 150)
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

function Coach.step(live: boolean)
	local want = ""
	local c = Players.LocalPlayer.Character
	if live and c and stage ~= "" and c:GetAttribute("KO") ~= true then
		local holding = (c:GetAttribute("Holding") or "") ~= ""
		want = stage
		if (stage == "throw" or stage == "back") and not holding then
			want = if os.clock() - since > 1.2 then "grab" else ""
		end
		if stage == "back" and os.clock() - since > 9 then
			stage = ""
		end
		if stage == "catch" and os.clock() - since > 7 then
			want = ""
		end
	end
	if want ~= shownStage then
		shownStage = want
		draw(want)
	end
	if plate then
		plate.Rotation = -1.5 + math.sin(os.clock() * 4) * 0.5
	end
end

return Coach
