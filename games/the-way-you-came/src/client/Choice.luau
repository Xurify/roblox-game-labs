--!strict
-- PLACEHOLDER, to be replaced by the real porch scene (see NOTES.md, "For the next builder"). It only has to work: the tape,
-- the buttons of this night and the two patches.
--   Choice.open(d, name, face, colour, act)   d = the server's "choose"; act("more" | "stop") once
--   Choice.close()
-- Keys: E, Enter or Space = One more, Q = Stop. Gamepad: A on the chosen patch, left and right to change.
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Screen = require(script.Parent.Kit.Screen)
local Sewing = require(script.Parent.Kit.Sewing)
local Words = require(script.Parent.Words)

local Choice = {}
Choice.key = function(_what: "more" | "stop") end
local gui: ScreenGui? = nil
local keys: RBXScriptConnection? = nil

function Choice.isOpen(): boolean
	return gui ~= nil
end

function Choice.close()
	if gui then
		gui:Destroy()
		gui = nil
	end
	if keys then
		keys:Disconnect()
		keys = nil
	end
	GuiService.SelectedObject = nil
end

function Choice.open(d: any, text: string, face: string, colour: Color3, act: (string) -> ())
	Choice.close()
	local px = Sewing.px
	local layer = Screen.layer("Choice", 20)
	gui = layer
	UserInputService.MouseIconEnabled = true
	local root = Sewing.frame(layer, "Root", UDim2.fromScale(1, 1))
	if text ~= "" then
		local tape = Sewing.tape(root, {
			text = text,
			face = face,
			colour = colour,
			h = px(48, 88),
			size = px(26, 48),
		})
		tape.root.AnchorPoint = Vector2.new(0.5, 0)
		tape.root.Position = UDim2.new(0.5, 0, 0, px(12, 60))
	end
	local coin = Sewing.button(root, px(34, 64))
	coin.AnchorPoint = Vector2.new(1, 0)
	coin.Position = UDim2.new(0.5, -px(4, 8), 0, px(72, 176))
	local have = Sewing.text(root, tostring(d.have), px(30, 58), Sewing.cotton, true)
	have.TextXAlignment = Enum.TextXAlignment.Left
	have.Size = UDim2.fromOffset(px(90, 200), px(34, 64))
	have.Position = UDim2.new(0.5, px(4, 8), 0, px(72, 176))
	local opened = os.clock()
	local done = false
	local function press(what: "more" | "stop")
		if not done and os.clock() - opened > 0.35 then
			done = true
			act(what)
		end
	end
	Choice.key = press
	local more = Sewing.patch(root, Words.more, px(230, 460), px(66, 132))
	more.Name = "OneMore"
	more.AnchorPoint = Vector2.new(0.5, 1)
	more.Position = UDim2.new(0.5, 0, 1, -px(112, 270))
	more.Modal = true -- frees the mouse; destroyed with the screen
	more.Activated:Connect(function()
		press("more")
	end)
	local pay = Sewing.text(root, "+" .. d.next.pay, px(22, 42), Sewing.gold, true)
	pay.AnchorPoint = Vector2.new(0.5, 1)
	pay.Size = UDim2.fromOffset(px(230, 460), px(26, 48))
	pay.Position = UDim2.new(0.5, 0, 1, -px(84, 212))
	if d.lose > 0 then
		local risk = Sewing.text(root, Words.lose(d.lose), px(18, 32), Sewing.cotton, true)
		risk.AnchorPoint = Vector2.new(0.5, 1)
		risk.Size = UDim2.fromOffset(px(300, 600), px(24, 42))
		risk.Position = UDim2.new(0.5, 0, 1, -px(62, 170))
	end
	local stop = Sewing.patch(root, Words.stop, px(130, 230), px(56, 84))
	stop.Name = "Stop"
	stop.AnchorPoint = Vector2.new(0.5, 1)
	stop.Position = UDim2.new(0.5, 0, 1, -px(4, 60))
	stop.Activated:Connect(function()
		press("stop")
	end)
	Sewing.focus(more)
	keys = UserInputService.InputBegan:Connect(function(i, taken)
		if taken then
			return
		end
		if i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.Space then
			press("more")
		elseif i.KeyCode == Enum.KeyCode.Q then
			press("stop")
		end
	end)
end

return Choice
