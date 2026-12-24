--!strict
--[[ The one button of the game: a key in its lock on a plank. Pressing it turns the key.

  local k = Key.new(parent, "Play", UDim2, press)    k:show()   k:hide()   k:turn()  the same as a press
Coming: swings up with a little overshoot. Resting: the key trembles now and then. Touched: comes nearer, the key feels the
lock. Pressed: goes down in the same frame, then the key turns. Going: 0.15 s down. ]]
local Sound = require(script.Parent.Parent.Sound)
local Spring = require(script.Parent.Spring)
local Ui = require(script.Parent)

local Key = {}
Key.__index = Key

export type Key = typeof(setmetatable(
	{} :: {
		button: ImageButton,
		bow: ImageLabel,
		word: TextLabel,
		at: UDim2,
		rise: Spring.Spring, -- 0 = below the screen, 1 = there
		near: Spring.Spring, -- 1 = at rest, bigger = nearer
		angle: Spring.Spring, -- of the key, degrees
		used: boolean,
		shown: boolean,
		press: () -> (),
	},
	Key
))

function Key.new(parent: Instance, word: string, at: UDim2, press: () -> ()): Key
	local b = Ui.picture(parent, "plank", { Name = word, Position = at, Visible = false }, 1, "ImageButton")
	local plate = Ui.picture(b, "lock", { Position = UDim2.new(0, 74, 0.5, -2) }, 0.86)
	local bow = Ui.picture(plate, "bow", { Position = UDim2.fromScale(0.5, 0.5) }, 0.9)
	local text = Ui.text(b, word, 80, {
		Name = "Word",
		TextColor3 = Ui.Ink,
		Position = UDim2.new(0.5, 44, 0.5, -9),
	})
	local stroke = text:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Color, stroke.Transparency, stroke.Thickness = Color3.fromRGB(255, 226, 160), 0.62, 1.5
	local size = Ui.make("UIScale", {}, b)
	local self: Key
	self = setmetatable({
		button = b,
		bow = bow,
		word = text,
		at = at,
		used = false,
		shown = false,
		press = press,
		rise = Spring.new(0, function(v: number)
			b.Position = at + UDim2.fromOffset(0, (1 - v) * 230)
			b.Rotation = (1 - v) * -5
			b.Visible = v > 0.01
		end),
		near = Spring.new(1, function(v: number)
			size.Scale = v
		end),
		angle = Spring.new(0, function(v: number)
			bow.Rotation = v
		end),
	}, Key) :: Key
	b.MouseEnter:Connect(function()
		if not self.used then
			self.near:to(1.05, 0.12, 0.1)
			self.angle:to(11, 0.14, 0.2)
			Sound.play("touch")
		end
	end)
	b.MouseLeave:Connect(function()
		if not self.used then
			self.near:to(1, 0.16)
			self.angle:to(0, 0.2, 0.2)
		end
	end)
	b.MouseButton1Down:Connect(function()
		if not self.used then
			self.near:set(0.955)
		end
	end)
	b.Activated:Connect(function()
		self:turn()
	end)
	task.spawn(function() -- hardly alive: the key trembles in its lock every few seconds
		while b.Parent do
			task.wait(4 + math.random() * 3)
			if self.shown and not self.used and self.angle.goal == 0 then
				self.angle:kick(110)
			end
		end
	end)
	return self
end

function Key.turn(self: Key)
	if self.used or not self.shown then
		return
	end
	self.used = true
	Sound.play("key")
	self.near:to(1, 0.2, 0.15)
	self.angle:to(90, 0.24, 0.06)
	self.press()
end

function Key.show(self: Key)
	if self.shown then
		return
	end
	self.shown, self.used = true, false
	self.angle:set(0)
	self.near:set(1)
	self.rise:to(1, 0.3, 0.1)
	Sound.play("knock", 0.7)
end

function Key.hide(self: Key)
	if self.shown then
		self.shown = false
		self.rise:to(0, 0.17)
	end
end

return Key
