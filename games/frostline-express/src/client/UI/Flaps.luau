--!strict
-- Flaps: a split-flap row, as on a departure board. Each cell riffles through letters before it settles.
--   local row = Flaps.row(parent, 16, 21, 32, color)   row.set("CINDER HOLLOW")
local RunService = game:GetService("RunService")
local Look = require(script.Parent.Look)
local Sfx = require(script.Parent.Parent.Kit.Sfx)
local P = require(script.Parent.Parent.Art.Palette)

local Flaps = {}

type Cell = {
	full: TextLabel,
	topClip: Frame,
	lowClip: Frame,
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
local function settleCell(c: Cell)
	c.full.Text = c.now
	c.full.Visible = true
	c.topClip.Visible = false
	c.lowClip.Visible = false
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
	c.full.Visible = false
	c.topClip.Visible = true
	c.lowClip.Visible = true
	c.leafText.Text = c.now
	c.top.Text = c.next
	c.leaf.Visible = true
	c.leaf.AnchorPoint = Vector2.new(0, 1)
	c.leafText.Position = UDim2.new()
	local now = os.clock()
	if now - lastTick > 0.07 then
		lastTick = now
		Sfx.play("flap")
	end
end

RunService.Heartbeat:Connect(function(dt)
	if next(busy) == nil then
		return
	end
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
					settleCell(c)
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
	local TOP_SHADE = Color3.fromRGB(52, 46, 50)
	local LOW_SHADE = Color3.fromRGB(38, 33, 38)
	local LEAF_SHADE = Color3.fromRGB(60, 53, 57)
	for i = 1, count do
		local box = Look.frame(row, {
			Size = UDim2.fromOffset(w, h),
			Position = UDim2.fromOffset((i - 1) * (w + 2), 0),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(20, 17, 20),
		})
		Look.round(box, 3)
		local topBg = Look.frame(box, {
			Size = UDim2.fromOffset(w, h / 2),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 0,
			BackgroundColor3 = TOP_SHADE,
			ZIndex = 1,
		})
		Look.round(topBg, 3)
		local lowBg = Look.frame(box, {
			Size = UDim2.fromOffset(w, h / 2),
			Position = UDim2.fromOffset(0, h / 2),
			BackgroundTransparency = 0,
			BackgroundColor3 = LOW_SHADE,
			ZIndex = 1,
		})
		Look.round(lowBg, 3)
		local full = Look.text(box, "", size, color, {
			FontFace = Look.Flap,
			Size = UDim2.fromOffset(w, h),
			Position = UDim2.fromOffset(0, 0),
			TextXAlignment = Enum.TextXAlignment.Center,
			TextTruncate = Enum.TextTruncate.None,
			ZIndex = 2,
		})
		local function halfOf(y: number, shade: Color3, z: number): (Frame, TextLabel)
			local clip = Look.frame(box, {
				Size = UDim2.fromOffset(w, h / 2),
				Position = UDim2.fromOffset(0, y),
				ClipsDescendants = true,
				BackgroundTransparency = 0,
				BackgroundColor3 = shade,
				Visible = false,
				ZIndex = z,
			})
			Look.round(clip, 3)
			local t = Look.text(clip, "", size, color, {
				FontFace = Look.Flap,
				Size = UDim2.fromOffset(w, h),
				Position = UDim2.fromOffset(0, -y),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextTruncate = Enum.TextTruncate.None,
				ZIndex = z,
			})
			return clip, t
		end
		local topClip, top = halfOf(0, TOP_SHADE, 3)
		local lowClip, low = halfOf(h / 2, LOW_SHADE, 3)
		local leaf, leafText = halfOf(0, LEAF_SHADE, 4)
		leaf.Position = UDim2.fromOffset(0, h / 2)
		Look.frame(box, {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.fromOffset(0, h / 2),
			BackgroundTransparency = 0.2,
			BackgroundColor3 = Color3.fromRGB(8, 6, 9),
			ZIndex = 5,
		})
		cells[i] = {
			full = full,
			topClip = topClip,
			lowClip = lowClip,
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
	local currentColor = color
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
			if col == currentColor then
				return
			end
			currentColor = col
			for _, c in cells do
				c.full.TextColor3 = col
				c.top.TextColor3 = col
				c.low.TextColor3 = col
				c.leafText.TextColor3 = col
			end
		end,
	}
end

Flaps.Cream = P.Cream
return Flaps
