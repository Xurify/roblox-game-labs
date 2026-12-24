--!strict
--[[ The score is a small wooden house, half in autumn, half in snow. Every strong fright lights a window: honey for you or
them in autumn, ice blue in winter. When all are lit, a fright takes over a window of the others, so the house always shows
who holds more of it. The two small boards beside it say the same in numbers. ]]
local Art = require(script.Parent.Art)
local Sound = require(script.Parent.Parent.Sound)
local Spring = require(script.Parent.Spring)
local Ui = require(script.Parent)

local Score = {}
local V2 = Vector2.new
local K = 0.72

type Window = { pane: ImageLabel, glow: ImageLabel, side: number, light: Spring.Spring }

function Score.new(gui: ScreenGui)
	local root = Ui.make("Frame", {
		Name = "Score",
		Size = UDim2.fromOffset(340, 230),
		AnchorPoint = V2(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
	}, gui)
	local holder = Ui.make("Frame", { Name = "Holder", Size = UDim2.fromScale(1, 1) }, root)
	-- numbers behind the house, the time in front of its foot
	local chips, words = {}, {}
	for i, x in { 146, -146 } do -- autumn is on the right, as when you stand in the garden
		local chip = Ui.picture(holder, "chip", { Position = UDim2.new(0.5, x, 0, 116), ZIndex = 1 }, 0.72)
		chips[i] = chip
		words[i] = Ui.text(chip, "0", 40, {
			TextColor3 = Ui.side(i),
			FontFace = Ui.Number,
			Position = UDim2.new(0.5, x * 0.06, 0.5, -3),
		})
	end
	local house = Ui.picture(holder, "house", { Position = UDim2.new(0.5, 0, 0, 78), ZIndex = 2 }, K)
	local plaque = Ui.picture(holder, "chip", { Position = UDim2.new(0.5, 0, 0, 160), ZIndex = 3 }, 0.92)
	local clock = Ui.text(plaque, "4:30", 38, { FontFace = Ui.Number, Position = UDim2.new(0.5, 0, 0.5, -3) })
	local level = Ui.text(holder, "", 22, { Position = UDim2.new(0.5, 146, 0, 156), TextTransparency = 0.05 })

	local windows: { Window } = {}
	for i, w in Art.Windows do
		local at = UDim2.fromOffset(w[1] * K, w[2] * K)
		local glow = Ui.picture(house, "glow", {
			Position = at,
			Size = UDim2.fromOffset(62, 62),
			ImageTransparency = 1,
			ZIndex = 3,
		})
		local pane = Ui.picture(house, "pane", { Position = at, ImageTransparency = 1, ZIndex = 4 }, K)
		windows[i] = {
			pane = pane,
			glow = glow,
			side = 0,
			-- 1 = burns quietly, more = it was just lit
			light = Spring.new(0, function(v: number)
				pane.ImageTransparency = 1 - math.clamp(v, 0, 1)
				glow.ImageTransparency = 1 - math.clamp(v * 0.42 + math.max(0, v - 1) * 0.5, 0, 0.95)
				local s = 48 + math.max(0, v - 1) * 60
				glow.Size = UDim2.fromOffset(s, s)
			end),
		}
	end
	-- which window is lit when: from the two sides towards the middle
	local order: { number } = {}
	for i in windows do
		order[i] = i
	end
	table.sort(order, function(a, b)
		return Art.Windows[a][1] > Art.Windows[b][1]
	end)

	local self = { root = root, counts = { 0, 0 } }
	local pop = {
		Spring.new(1, function(v)
			chips[1].Rotation = (v - 1) * -22
			(words[1] :: any).TextSize = 40 * v
		end),
		Spring.new(1, function(v)
			chips[2].Rotation = (v - 1) * 22
			(words[2] :: any).TextSize = 40 * v
		end),
	}
	local shown = Spring.new(0, function(v)
		holder.Position = UDim2.fromOffset(0, (v - 1) * 260)
		holder.Visible = v > 0.005
	end)

	local function light(w: Window, side: number, flash: boolean)
		if w.side ~= side then
			w.side = side
			if side > 0 then
				local c = if side == 1 then Color3.fromRGB(255, 190, 92) else Color3.fromRGB(150, 212, 255)
				w.pane.ImageColor3, w.glow.ImageColor3 = c, c
			end
		end
		if side == 0 then
			w.light:to(0, 0.3)
		elseif flash then
			w.light:set(2.6)
			w.light:to(1, 0.9)
		elseif w.light.goal ~= 1 then
			w.light:to(1, 0.3)
		end
	end
	-- a and b = strong frights of autumn and winter; by = who gave the last one
	function self.set(a: number, b: number, by: number?)
		local n = #windows
		local la, lb = a, b
		if a + b > n then
			la = math.clamp(math.floor(n * a / (a + b) + 0.5), if a > 0 then 1 else 0, if b > 0 then n - 1 else n)
			if a ~= b and (la * 2 - n) * (a - b) <= 0 then
				la = if a > b then n // 2 + 1 else n - n // 2 - 1
			end
			lb = n - la
		end
		for i, id in order do
			local side = if i <= la then 1 elseif i > n - lb then 2 else 0
			local last = (by == 1 and i == la) or (by == 2 and i == n - lb + 1)
			light(windows[id], side, last)
		end
		self.counts = { a, b }
		words[1].Text, words[2].Text = tostring(a), tostring(b)
		if by then
			pop[by]:set(1.7)
			pop[by]:to(1, 0.4, 0.2)
			Sound.play("window")
		end
	end
	local last = -1
	function self.time(left: number)
		local s = math.max(0, math.ceil(left))
		if s ~= last then
			last = s
			clock.Text = string.format("%d:%02d", s // 60, s % 60)
			clock.TextColor3 = if s <= 20 then Ui.Gold else Ui.Cream
			if s <= 10 and s > 0 then
				Sound.play("time")
				plaque.Rotation = if s % 2 == 0 then 2 else -2
			else
				plaque.Rotation = 0
			end
		end
	end
	function self.level(n: number)
		level.Text = "Level " .. n
	end
	function self.show(on: boolean)
		if on then
			shown:to(1, 0.32, 0.1)
		else
			shown:to(0, 0.17)
		end
	end
	return self
end

return Score
