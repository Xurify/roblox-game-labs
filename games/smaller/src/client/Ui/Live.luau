--!strict
-- Gives any piece its five states: coming (about 250 ms, a little too far), resting, touched, pressed (in the same
-- frame), going (about 150 ms). All of it can be interrupted, nothing jumps.
--   local l = Live.new(gui, angle?)    l:set(true)    Live.step(dt) once a frame
local Spring = require(script.Parent.Spring)

local Live = {}
Live.__index = Live
Live.sound = function(_: string, _pitch: number?) end -- set by Main
type Kind = {
	gui: GuiObject,
	scale: UIScale,
	on: boolean,
	show: Spring.Spring,
	hover: Spring.Spring,
	press: Spring.Spring,
	turn: Spring.Spring,
	angle: number,
	k: number, -- its own size on top of all this
	free: boolean?, -- somebody else turns it
}
export type Live = typeof(setmetatable({} :: Kind, Live))
local all: { Live } = {}

function Live.new(gui: GuiObject, angle: number?): Live
	local s = Instance.new("UIScale")
	s.Scale = 0
	s.Parent = gui
	gui.Visible = false
	local self = setmetatable(
		{
			gui = gui,
			scale = s,
			on = false,
			show = Spring.new(0, 2.6, 0.62),
			hover = Spring.new(0, 5, 0.8),
			press = Spring.new(0, 4.5, 0.5),
			turn = Spring.new(0, 1.9, 0.28),
			angle = angle or 0,
			k = 1,
		} :: Kind,
		Live
	)
	table.insert(all, self)
	return self
end

function Live.set(self: Live, on: boolean, quiet: boolean?)
	if self.on == on then
		return
	end
	self.on = on
	local s = self.show
	if on then
		s.f, s.z, s.goal = 2.6 * 2 * math.pi, 0.62, 1
		self.turn.v += 3 + math.random() * 3
		if not quiet then
			Live.sound("paper")
		end
	else
		s.f, s.z, s.goal = 3.6 * 2 * math.pi, 1, 0
	end
end

-- makes it answer to mouse, finger and gamepad
function Live.button(self: Live, pressed: () -> ())
	local b = self.gui :: GuiButton
	local function over(on: boolean)
		if on and self.hover.goal == 0 and self.on then
			Live.sound("touch")
			self.turn.v += 2.4
		end
		self.hover.goal = if on then 1 else 0
	end
	b.MouseEnter:Connect(function()
		over(true)
	end)
	b.MouseLeave:Connect(function()
		over(false)
		self.press.goal = 0
	end)
	b.SelectionGained:Connect(function()
		over(true)
	end)
	b.SelectionLost:Connect(function()
		over(false)
	end)
	b.InputBegan:Connect(function(i)
		if
			i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch
			or i.KeyCode == Enum.KeyCode.ButtonA
		then
			self:down()
		end
	end)
	b.InputEnded:Connect(function()
		self.press.goal = 0
	end)
	b.Activated:Connect(function()
		if self.on then
			self:down()
			self.press.goal = 0
			pressed()
		end
	end)
end
-- pressed by a key: the same answer
function Live.down(self: Live)
	self.press.x, self.press.goal, self.press.v = 1, 1, 0
end

function Live.step(dt: number)
	for _, l in all do
		local x = l.show:step(dt)
		local see = l.on or x > 0.02
		if l.gui.Visible ~= see then
			l.gui.Visible = see
		end
		if see then
			local s = math.max(0.001, x * l.k * (1 + 0.05 * l.hover:step(dt) - 0.08 * l.press:step(dt)))
			if math.abs(l.scale.Scale - s) > 1e-4 then
				l.scale.Scale = s
			end
			if not l.free then
				local a = l.angle + l.turn:step(dt)
				if math.abs(l.gui.Rotation - a) > 0.01 then
					l.gui.Rotation = a
				end
			end
		end
	end
end

return Live
