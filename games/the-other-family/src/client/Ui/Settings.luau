--!strict
--[[ The board with the four things you can set. It comes down on ropes; the round goes on behind it.

  Settings.start(gui, changed)   changed(name, value 0 to 1)   Settings.toggle()   Settings.open -> boolean
Names: sound, music, look, shake. Arrow keys and the gamepad work too. ]]
local UserInputService = game:GetService("UserInputService")

local Painted = require(script.Parent.Painted)
local Input = require(script.Parent.Parent.Input)
local Sign = require(script.Parent.Sign)
local Sound = require(script.Parent.Parent.Sound)
local Spring = require(script.Parent.Spring)
local Ui = require(script.Parent)

local Settings = { open = false, toggle = function() end }
local ROWS = { { "sound", "Sound", 1 }, { "music", "Music", 1 }, { "look", "Mouse", 0.5 }, { "shake", "Shaking", 1 } }

function Settings.start(gui: ScreenGui, changed: (string, number) -> (), opened: (boolean) -> ())
	local sign = Sign.new(gui, "panel", 560)
	sign.body.Active = true
	-- on a phone the whole board has to fit under the edge of the screen
	local fit = Ui.make("UIScale", {}, sign.holder)
	local cam = workspace.CurrentCamera
	local function small()
		fit.Scale = math.min(1, cam.ViewportSize.Y / (890 * Ui.scale(gui)))
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(small)
	small()
	local at = 1
	local rows: { { set: (number) -> (), v: number, name: TextLabel } } = {}
	local drag: number? = nil
	for i, r in ROWS do
		local y = 116 + (i - 1) * 104
		local name = Ui.text(sign.body, r[2] :: string, 40, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(74, y),
		})
		local rail = Ui.picture(sign.body, "rail", { Position = UDim2.fromOffset(394, y + 2) }, 0.94) :: ImageLabel
		-- a thumb is thicker than the rail
		local grip = Ui.make("TextButton", {
			Name = r[2],
			Text = "",
			Size = UDim2.fromOffset(400, 104),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(394, y + 2),
			ZIndex = 5,
		}, sign.body) :: TextButton
		local stud = Ui.picture(rail, "stud", { Position = UDim2.fromScale(0.5, 0.5) }) :: ImageLabel
		local spring = Spring.new(r[3] :: number, function(v)
			stud.Position = UDim2.new(0, 22 + v * 276, 0.5, 0)
			stud.Rotation = v * 200
		end)
		local row = { v = r[3] :: number, name = name, set = function(_: number) end }
		row.set = function(v: number)
			v = math.clamp(v, 0, 1)
			if math.floor(v * 10) ~= math.floor(row.v * 10) then
				Sound.play("touch")
			end
			row.v = v
			spring:to(v, 0.1)
			changed(r[1] :: string, v)
		end
		rows[i] = row
		grip.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				drag = i
				row.set((input.Position.X - rail.AbsolutePosition.X) / rail.AbsoluteSize.X * 1.16 - 0.08)
			end
		end)
		UserInputService.InputChanged:Connect(function(input)
			if
				drag == i
				and (
					input.UserInputType == Enum.UserInputType.MouseMovement
					or input.UserInputType == Enum.UserInputType.Touch
				)
			then
				row.set((input.Position.X - rail.AbsolutePosition.X) / rail.AbsoluteSize.X * 1.16 - 0.08)
			end
		end)
	end
	UserInputService.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			drag = nil
		end
	end)
	local done = Ui.picture(
		sign.body,
		"plank",
		{ Name = "Done", Position = UDim2.new(0.5, 0, 1, -90) },
		0.8,
		"ImageButton"
	) :: ImageButton
	local word = Ui.text(done, "Done", 58, { TextColor3 = Ui.Ink, Position = UDim2.new(0.5, 0, 0.5, 2) })
	local stroke = word:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Transparency = 1
	local size = Ui.make("UIScale", {}, done)
	local near = Spring.new(1, function(v)
		size.Scale = v
	end)
	done.MouseEnter:Connect(function()
		near:to(1.05, 0.12, 0.1)
	end)
	done.MouseLeave:Connect(function()
		near:to(1, 0.15)
	end)
	done.MouseButton1Down:Connect(function()
		near:set(0.95)
	end)

	local function mark()
		for i, r in rows do
			r.name.TextColor3 = if i == at and not Input.isTouch() then Ui.Gold else Ui.Cream
		end
	end
	local PIECES = { "panel", "rail", "stud" }
	local asked = false
	function Settings.toggle()
		if not Settings.open and not Painted.ready(PIECES) then
			-- somebody is very quick: paint the board now, then let it down
			if not asked then
				asked = true
				Painted.want(PIECES, true)
				task.spawn(function()
					while not Painted.ready(PIECES) do
						task.wait()
					end
					Painted.slow()
					asked = false
					Settings.toggle()
				end)
			end
			return
		end
		Settings.open = not Settings.open
		near:to(1, 0.15)
		if Settings.open then
			mark()
			sign:say("")
		else
			sign:gone()
			Sound.play("press")
		end
		opened(Settings.open)
	end
	done.Activated:Connect(function()
		Settings.toggle()
	end)
	local K = Enum.KeyCode
	UserInputService.InputBegan:Connect(function(input)
		local k = input.KeyCode
		if k == K.P or k == K.ButtonSelect then
			Settings.toggle()
		elseif Settings.open then
			if k == K.Up or k == K.DPadUp or k == K.KeypadEight then
				at = math.max(1, at - 1)
			elseif k == K.Down or k == K.DPadDown or k == K.KeypadTwo then
				at = math.min(#rows, at + 1)
			elseif k == K.Left or k == K.DPadLeft or k == K.KeypadFour then
				rows[at].set(rows[at].v - 0.1)
			elseif k == K.Right or k == K.DPadRight or k == K.KeypadSix then
				rows[at].set(rows[at].v + 0.1)
			elseif k == K.ButtonB then
				Settings.toggle()
			end
			mark()
		end
	end)
	return sign
end

return Settings
