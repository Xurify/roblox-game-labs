--!strict
--[[ Loading: the wet windscreen in the dark, lights far away, the wipers.
  Loading.show(parent, name)     Loading.clear(seconds)  one last wipe, then it is gone ]]
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Loading = {}
local page: CanvasGroup? = nil
local last: (() -> ())? = nil

type Drop = { o: ImageLabel, x: number, y: number, s: number, v: number, k: number }

function Loading.show(parent: Instance, name: string)
	if page then
		return
	end
	local p = Instance.new("CanvasGroup")
	p.Name = "Loading"
	p.Size = UDim2.fromScale(1, 1)
	p.BackgroundColor3 = Color3.new(1, 1, 1)
	p.BorderSizePixel = 0
	p.ZIndex = 30
	p.Parent = parent
	page = p
	local sky = Instance.new("UIGradient")
	sky.Rotation = 90
	sky.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("060A1E")),
		ColorSequenceKeypoint.new(0.55, Color3.fromHex("16255A")),
		ColorSequenceKeypoint.new(0.72, Color3.fromHex("28366E")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("070914")),
	})
	local far = Instance.new("Frame")
	far.Name = "Far"
	far.Size = UDim2.fromScale(1, 1)
	far.BackgroundColor3 = Color3.new(1, 1, 1)
	far.BorderSizePixel = 0
	far.ZIndex = 1
	far.Parent = p
	sky.Parent = far
	local rng = Random.new(5)
	-- lamps of the town, out of focus
	local lights = {}
	for i = 1, 17 do
		local warm = i % 4 ~= 0
		local s = rng:NextNumber(0.05, 0.17)
		local o = Goods.image(p, "bokeh", 0, 0)
		o.SizeConstraint = Enum.SizeConstraint.RelativeYY
		o.Size = UDim2.fromScale(s, s)
		o.ImageColor3 = Color3.fromHex(if warm then "FFC988" elseif i % 8 == 0 then "FF8470" else "A9C4FF")
		o.ImageTransparency = rng:NextNumber(0.12, 0.6)
		o.Position = UDim2.fromScale(rng:NextNumber(0, 1), rng:NextNumber(0.42, 0.7))
		o.ZIndex = 2
		table.insert(
			lights,
			{ o = o, x = o.Position.X.Scale, y = o.Position.Y.Scale, a = rng:NextNumber(0, 6), t = o.ImageTransparency }
		)
	end
	local word = Instance.new("TextLabel")
	word.Name = "Name"
	word.BackgroundTransparency = 1
	word.AnchorPoint = Vector2.new(0.5, 0.5)
	word.Position = UDim2.fromScale(0.5, 0.36)
	word.Size = UDim2.fromScale(0.8, 0.16)
	word.FontFace = Look.BIG
	word.TextScaled = true
	word.TextColor3 = Color3.fromHex("FFEBC2")
	word.Text = name
	word.ZIndex = 3
	word.Parent = p
	-- drops, some of them run
	local drops: { Drop } = {}
	for _ = 1, 74 do
		local s = rng:NextNumber(0.012, 0.042)
		local o = Goods.image(p, "drop", 0, 0)
		o.SizeConstraint = Enum.SizeConstraint.RelativeYY
		o.Size = UDim2.fromScale(s, s * 1.15)
		o.ZIndex = 4
		local d = {
			o = o,
			x = rng:NextNumber(0, 1),
			y = rng:NextNumber(-0.05, 0.86),
			s = s,
			v = if s > 0.03 then rng:NextNumber(0.03, 0.12) else 0,
			k = 1,
		}
		o.Position = UDim2.fromScale(d.x, d.y)
		table.insert(drops, d)
	end
	-- the board below the glass and the two wipers
	local board = Goods.image(p, "dash", 0, 0)
	board.AnchorPoint = Vector2.new(0.5, 1)
	board.Position = UDim2.fromScale(0.5, 1.005)
	board.Size = UDim2.fromScale(1.04, 0.2)
	board.ZIndex = 7
	local arms: { Frame } = {}
	for _, x in { 0.27, 0.73 } do
		-- turns around its middle, the blade is in the upper half
		local a = Instance.new("Frame")
		a.Name = "Wiper"
		a.AnchorPoint = Vector2.new(0.5, 0.5)
		a.SizeConstraint = Enum.SizeConstraint.RelativeYY
		a.Position = UDim2.fromScale(x, 0.9)
		a.Size = UDim2.fromScale(0.06, 1.46)
		a.BackgroundTransparency = 1
		a.ZIndex = 6
		a.Parent = p
		local i = Goods.image(a, "wiper", 0, 0)
		i.AnchorPoint = Vector2.new(0.5, 0)
		i.Position = UDim2.fromScale(0.5, 0)
		i.Size = UDim2.fromScale(1, 0.5)
		table.insert(arms, a)
	end
	local t = 0
	local speed, leaving = 1.9, -1
	last = function()
		leaving = t
		Move.sound("ui_wiper")
	end
	local before = -62
	Move.run(function(dt)
		if not p.Parent then
			return false
		end
		dt = math.min(dt, 0.05) -- while everything is being built a picture may take long: no jumps then
		t += dt
		local cycle = (t / speed) % 1
		-- there and back, then a breath
		local k = if cycle < 0.74 then 0.5 - 0.5 * math.cos(cycle / 0.74 * math.pi * 2) else 0
		local angle = -62 + 112 * k
		for _, a in arms do
			a.Rotation = angle
		end
		local v = p.AbsoluteSize
		local wide = v.X / math.max(1, v.Y)
		for i, d in drops do
			if d.v > 0 then
				d.y += d.v * dt * (0.4 + math.abs(math.sin(t * 1.3 + i)))
				if d.y > 0.88 then
					d.y = -0.05
				end
			end
			-- a blade went over it
			for n, x in { 0.27, 0.73 } do
				local dx, dy = (d.x - x) * wide, 0.9 - d.y
				local r = math.sqrt(dx * dx + dy * dy)
				local at = math.deg(math.atan2(dx, dy))
				if
					r < 0.73
					and r > 0.1
					and ((at > before and at <= angle) or (at < before and at >= angle))
					and n > 0
				then
					d.k = 0
				end
			end
			d.k = math.min(1, d.k + dt * 0.75)
			local s = d.s * math.max(0.001, if d.k < 0.25 then 0 else (d.k - 0.25) / 0.75)
			d.o.Position = UDim2.fromScale(d.x, d.y)
			d.o.Size = UDim2.fromScale(s, s * 1.15)
		end
		before = angle
		for _, l in lights do
			l.o.Position = UDim2.fromScale(l.x + math.sin(t * 0.13 + l.a) * 0.012, l.y)
			l.o.ImageTransparency = l.t + math.sin(t * 1.1 + l.a) * 0.05
		end
		if leaving >= 0 and t - leaving > 0 then
			p.GroupTransparency = math.clamp((t - leaving) / 0.5, 0, 1)
			if p.GroupTransparency >= 1 then
				p:Destroy()
				page = nil
				last = nil
				return false
			end
		end
		return true
	end)
end

function Loading.isOpen(): boolean
	return page ~= nil
end
function Loading.clear()
	if last then
		last()
		last = nil
	end
end

return Loading
