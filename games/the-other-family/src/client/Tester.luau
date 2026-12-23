--!strict
-- Studio only: F2 or the small button opens a list that brings up every moment of the game at once.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Input = require(script.Parent.Input)
local Ui = require(script.Parent.Ui)
local Watch = require(script.Parent.Watch)

local Tester = {}

function Tester.start(ask: RemoteEvent, clip: () -> ())
	local gui = Ui.screen("Tester", 60)
	local box = Ui.make("ScrollingFrame", {
		Name = "Box",
		Size = UDim2.fromOffset(300, 440), -- fits on a phone too
		Position = UDim2.fromOffset(16, 146),
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		Visible = false,
	}, gui)
	Ui.round(box, 10)
	Ui.make("UIListLayout", { Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center }, box)
	Ui.make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, box)
	local function row(text: string, f: () -> ())
		local b = Ui.make("TextButton", {
			Name = text,
			Text = text,
			FontFace = Ui.Font,
			TextSize = 19,
			TextColor3 = Ui.Ink,
			BackgroundColor3 = Ui.Cream,
			BackgroundTransparency = 0,
			Size = UDim2.new(1, -20, 0, 34),
		}, box) :: TextButton
		Ui.round(b, 7)
		b.Activated:Connect(function()
			f()
		end)
	end
	local function test(text: string, what: string, value: any?)
		row(text, function()
			ask:FireServer("test", what, value)
		end)
	end
	test("Frighten me", "scareme", 85)
	test("Frighten one of them", "scarethem", 85)
	test("One of them comes to me", "guest")
	test("All of them outside", "allout")
	test("End the round in 5 s", "end", 5)
	test("Play 1 minute rounds", "seconds", 60)
	test("Play full rounds", "seconds", 270)
	test("Level 1 from the next round", "level", 1)
	test("Level 8 from the next round", "level", 8)
	test("3 rounds played (music box)", "rounds", 3)
	test("6 rounds played (jack-in-the-box)", "rounds", 6)
	test("Leave and come back", "rejoin")
	test("Forget everything", "forget")
	row("Show the end again", clip)
	local function toggle()
		box.Visible = not box.Visible
		if Watch.state == "play" then
			Input.play(not box.Visible)
		end
	end
	UserInputService.InputBegan:Connect(function(i)
		if i.KeyCode == Enum.KeyCode.F2 then
			toggle()
		end
	end)
	local small = Ui.make("TextButton", {
		Name = "TesterButton",
		Text = "F2",
		FontFace = Ui.Font,
		TextSize = 18,
		TextColor3 = Ui.Cream,
		BackgroundColor3 = Ui.Ink,
		BackgroundTransparency = 0.5,
		Size = UDim2.fromOffset(44, 34),
		Position = UDim2.fromOffset(16, 104), -- below Roblox's own buttons, also on a phone
	}, gui) :: TextButton
	Ui.round(small, 8)
	small.Activated:Connect(toggle)
end
Tester.Storage = ReplicatedStorage

return Tester
