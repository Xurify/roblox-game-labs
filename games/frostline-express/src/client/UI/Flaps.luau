--!strict
-- Flaps: a split-flap row, as on a departure board. Each cell riffles through letters before it settles.
--   local row = Flaps.row(parent, 16, 21, 32, color)   row.set("CINDER HOLLOW")
local RunService = game:GetService("RunService")
local Look = require(script.Parent.Look)
local Sfx = require(script.Parent.Parent.Kit.Sfx)
local P = require(script.Parent.Parent.Art.Palette)

local Flaps = {}

type Cell = {
	top: TextLabel,
	low: TextLabel,
	leaf: Frame,
	leafText: TextLabel,
	now: string,
	want: string,
	left: number,
	t: number,
	wait: number,
	next: string,
	h: number,
}
export type Row = { frame: Frame, set: (text: string, quiet: boolean?) -> (), color: (c: Color3) -> () }

local FLIP = 0.075
local busy: { [Cell]: boolean } = {}
local LETTERS = "ABCDEFGHIKLMNOPRSTUVWY0123456789"
local lastTick = 0

local function finish(c: Cell)
	c.now = c.next
	c.top.Text = c.now
	c.low.Text = c.now
	c.leaf.Visible = false
end
local function start(c: Cell)
	c.left -= 1
	if c.left <= 0 then
		c.next = c.want
	else
		local i = math.random(1, #LETTERS)
		c.next = string.sub(LETTERS, i, i)
	end
	c.t = 0
	c.leafText.Text = c.now
	c.top.Text = c.next
	c.leaf.Visible = true
	c.leaf.AnchorPoint = Vector2.new(0, 1)
	c.leafText.Position = UDim2.new()
	local now = os.clock()
	if now - lastTick > 0.035 then
		lastTick = now
		Sfx.play("flap")
	end
end

RunService.Heartbeat:Connect(function(dt)
	for c in busy do
		if c.wait > 0 then
			c.wait -= dt
			if c.wait <= 0 then
				start(c)
			end
		else
			c.t += dt / FLIP
			local half = c.h / 2
			if c.t < 0.5 then
				c.leaf.Size = UDim2.new(1, 0, 0, half * (1 - c.t * 2))
			else
				if c.leaf.AnchorPoint.Y == 1 then
					c.leaf.AnchorPoint = Vector2.zero
					c.leafText.Text = c.next
					c.leafText.Position = UDim2.fromOffset(0, -half)
				end
				c.leaf.Size = UDim2.new(1, 0, 0, half * math.min(1, c.t * 2 - 1))
			end
			if c.t >= 1 then
				finish(c)
				if c.now ~= c.want then
					start(c)
				else
					busy[c] = nil
				end
			end
		end
	end
end)

function Flaps.row(parent: Instance, count: number, w: number, h: number, color: Color3, props: { [string]: any }?): Row
	local row = Look.frame(parent, props)
	row.Size = UDim2.fromOffset(count * (w + 2) - 2, h)
	local cells: { Cell } = {}
	local size = math.floor(h * 0.86)
	for i = 1, count do
		local box = Look.frame(row, {
			Size = UDim2.fromOffset(w, h),
			Position = UDim2.fromOffset((i - 1) * (w + 2), 0),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(20, 17, 20),
		})
		Look.round(box, 3)
		local function halfOf(y: number, shade: Color3): (Frame, TextLabel)
			local clip = Look.frame(box, {
				Size = UDim2.fromOffset(w, h / 2),
				Position = UDim2.fromOffset(0, y),
				ClipsDescendants = true,
				BackgroundTransparency = 0,
				BackgroundColor3 = shade,
			})
			Look.round(clip, 3)
			local t = Look.text(clip, "", size, color, {
				FontFace = Look.Flap,
				Size = UDim2.fromOffset(w, h),
				Position = UDim2.fromOffset(0, -y),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.None,
			})
			return clip, t
		end
		local _, top = halfOf(0, Color3.fromRGB(52, 46, 50))
		local _, low = halfOf(h / 2, Color3.fromRGB(38, 33, 38))
		local leaf, leafText = halfOf(0, Color3.fromRGB(60, 53, 57))
		leaf.Position = UDim2.fromOffset(0, h / 2)
		leaf.Visible = false
		Look.frame(box, {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.fromOffset(0, h / 2),
			BackgroundTransparency = 0.2,
			BackgroundColor3 = Color3.fromRGB(8, 6, 9),
			ZIndex = 4,
		})
		cells[i] = {
			top = top,
			low = low,
			leaf = leaf,
			leafText = leafText,
			now = "",
			want = "",
			left = 0,
			t = 0,
			wait = 0,
			next = "",
			h = h,
		}
	end
	local shown = ""
	return {
		frame = row,
		set = function(text: string, quiet: boolean?)
			if text == shown then
				return
			end
			shown = text
			for i, c in cells do
				local ch = string.sub(text, i, i)
				if ch == " " then
					ch = ""
				end
				if ch ~= c.want then
					c.want = ch
					c.left = if quiet then 1 else 2 + i % 3
					if not busy[c] then
						c.wait = if quiet then 0.001 else 0.001 + i * 0.022
						busy[c] = true
					end
				end
			end
		end,
		color = function(col: Color3)
			for _, c in cells do
				c.top.TextColor3 = col
				c.low.TextColor3 = col
				c.leafText.TextColor3 = col
			end
		end,
	}
end

Flaps.Cream = P.Cream
return Flaps
