--!strict
--[[ A painted board that comes down on two ropes, says something and goes up again.

  local s = Sign.new(gui, "sign", drop)     drop = how far the middle hangs below the edge of the screen
  s:say("Waiting", "small line", seconds?)     s:gone()
  s.body                                    the board, for more things on it ]]
local Sound = require(script.Parent.Parent.Sound)
local Spring = require(script.Parent.Spring)
local Ui = require(script.Parent)

local Sign = {}
Sign.__index = Sign

export type Sign = typeof(setmetatable(
	{} :: {
		holder: Frame,
		body: ImageLabel,
		big: TextLabel,
		small: TextLabel,
		down: Spring.Spring,
		tilt: Spring.Spring,
		shown: boolean,
		turn: number,
	},
	Sign
))

function Sign.new(parent: Instance, piece: string, drop: number, scale: number?): Sign
	local k = scale or 1
	-- the holder turns round its middle, which lies on the upper edge of the screen
	local holder = Ui.make("Frame", {
		Name = "Sign",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(960 * k, drop * 2),
		Visible = false,
	}, parent)
	local body = Ui.picture(holder, piece, { Position = UDim2.fromScale(0.5, 1), ZIndex = 2 }, k)
	local wide, high = body.Size.X.Offset, body.Size.Y.Offset
	for _, side in { -1, 1 } do
		local x = side * (wide / 2 - 44 * k)
		Ui.picture(holder, "rope", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, x, 1, -high / 2 + 34 * k),
			Size = UDim2.fromOffset(18, drop + 260),
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(18, 64),
		})
	end
	local big = Ui.text(body, "", 100 * k, { Name = "Big" })
	local small = Ui.text(body, "", 38 * k, { Name = "Small", FontFace = Ui.Small, RichText = true })
	local self: Sign
	self = setmetatable({
		holder = holder,
		body = body,
		big = big,
		small = small,
		shown = false,
		turn = 0,
		down = Spring.new(0, function(v: number)
			holder.Position = UDim2.new(0.5, 0, 0, (v - 1) * (drop + high / 2 + 20))
			holder.Visible = v > 0.005
		end),
		tilt = Spring.new(0, function(v: number)
			holder.Rotation = v
		end),
	}, Sign) :: Sign
	return self
end

function Sign.say(self: Sign, big: string, small: string?, seconds: number?)
	local two = small ~= nil and small ~= ""
	self.big.Text, self.small.Text = big, small or ""
	local k = self.body.Size.X.Offset / 900
	self.big.TextSize = (if two then 84 else 100) * k
	self.big.Position = UDim2.new(0.5, 0, 0.5, if two then -25 * k else 0)
	self.small.Position = UDim2.new(0.5, 0, 0.5, 39 * k)
	self.turn += 1
	if not self.shown then
		self.shown = true
		self.down:to(1, 0.3, 0.1)
		self.tilt:to(0, 0.7, 0.5)
		self.tilt:kick(if math.random() < 0.5 then 13 else -13)
		Sound.play("knock")
	end
	if seconds then
		local mine = self.turn
		task.delay(seconds, function()
			if mine == self.turn then
				self:gone()
			end
		end)
	end
end

function Sign.gone(self: Sign)
	self.turn += 1
	if self.shown then
		self.shown = false
		self.down:to(0, 0.17)
	end
end

return Sign
