--!strict
--[[ HudEnd: the three beats when a night is over. The truth (where the one who never got on really sat), the number
(people home), the next thing (Again). Takes about four seconds, but Again works after one and a half.
  HudEnd.show(result, again)      result = "end" from the server, docs/messages.md
  HudEnd.hide() ]]
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")

local Hud = require(script.Parent.Hud)
local Icons = Hud.icon

local HudEnd = {}
local current: Frame? = nil
local run = 0

local function pop(o: GuiObject, time: number)
	local s = Instance.new("UIScale")
	s.Scale = 0.3
	s.Parent = o
	TweenService:Create(s, TweenInfo.new(time, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function HudEnd.hide()
	run += 1
	if current then
		current:Destroy()
		current = nil
	end
	ContextActionService:UnbindAction("Again")
end

-- the bus from above: ten seats, the wheel, and a small face that hops from seat to seat
local function plan(parent: Instance, result: any): (Frame, () -> ())
	local f = Hud.box(parent, "Plan", UDim2.fromOffset(560, 190), UDim2.fromScale(0.5, 0.27), Vector2.new(0.5, 0.5))
	Icons.shape(f, 0.5, 0.5, 1, 0.92, "2A2438", 0.35)
	local bus = Icons.shape(f, 0.5, 0.5, 0.982, 0.86, "4F84B8", 0.32)
	Icons.shape(bus, 0.52, 0.5, 0.92, 0.84, "E9D6B0", 0.2)
	-- the front is on the left
	local seats: { [string]: Frame } = {}
	for row = 1, 5 do
		for _, side in { "L", "R" } do
			local s = Icons.shape(f, 0.24 + row * 0.135, if side == "L" then 0.72 else 0.28, 0.09, 0.26, "B4473F", 0.4)
			seats[row .. side] = s
		end
	end
	local w = Hud.box(f, "Wheel", UDim2.fromOffset(46, 46), UDim2.fromScale(0.13, 0.7), Vector2.new(0.5, 0.5))
	Icons.shape(w, 0.5, 0.5, 1, 1, "2A2438", 1)
	Icons.shape(w, 0.5, 0.5, 0.66, 0.66, "E9D6B0", 1)
	local function play()
		local trail = result.trail or {}
		-- the last one that sat here
		local id: number? = nil
		for _, t in trail do
			id = t.id
		end
		if result.lost then
			id = result.lost.id
		end
		if not id then
			return
		end
		local ghost = Hud.box(f, "It", UDim2.fromOffset(50, 50), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
		ghost.ZIndex = 5
		Icons.shape(ghost, 0.5, 0.5, 1, 1, "191427", 1)
		Icons.shape(ghost, 0.34, 0.45, 0.16, 0.24, "FFE9A8", 1)
		Icons.shape(ghost, 0.66, 0.45, 0.16, 0.24, "FFE9A8", 1)
		local first = true
		local mine = run
		local hops = {}
		for _, t in trail do
			if t.id == id then
				table.insert(hops, seats[t.row .. t.side].Position)
			end
		end
		if result.lost then
			table.insert(hops, UDim2.fromScale(0.13, 0.7))
		end
		for _, to in hops do
			if run ~= mine then
				return
			end
			if first then
				ghost.Position = to
				pop(ghost, 0.25)
				first = false
				task.wait(0.35)
			else
				local mark = Icons.shape(f, ghost.Position.X.Scale, ghost.Position.Y.Scale, 0.03, 0.09, "191427", 1)
				mark.BackgroundTransparency = 0.35
				TweenService:Create(ghost, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { Position = to }):Play()
				task.wait(0.3)
			end
		end
	end
	return f, play
end

function HudEnd.show(result: any, again: () -> ())
	HudEnd.hide()
	run += 1
	local mine = run
	local page = Instance.new("Frame")
	page.Name = "End"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = Color3.fromHex("0B1024")
	page.BackgroundTransparency = 0.35
	page.BorderSizePixel = 0
	page.ZIndex = 4
	page.Parent = Hud.gui
	current = page
	local fit = Instance.new("UIScale")
	fit.Scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 800, 0.5, 1.6)
	local inner = Hud.box(page, "Inner", UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	inner.Size = UDim2.fromScale(1 / fit.Scale, 1 / fit.Scale)
	fit.Parent = inner

	local busPlan, play = plan(inner, result)
	pop(busPlan, 0.35)
	local function next_()
		if run == mine then
			HudEnd.hide()
			again()
		end
	end
	local function offer()
		local b = Instance.new("TextButton")
		b.Name = "Again"
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.82)
		b.Size = UDim2.fromOffset(270, 84)
		b.BackgroundColor3 = Color3.fromHex("D3574A")
		b.AutoButtonColor = true
		b.FontFace = Hud.FONT
		b.TextSize = 42
		b.TextColor3 = Hud.CREAM
		b.Text = "Again"
		b.Modal = true
		b.Parent = inner
		Instance.new("UICorner", b).CornerRadius = UDim.new(0.35, 0)
		local s = Instance.new("UIStroke")
		s.Thickness = 6
		s.Color = Hud.INK
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Parent = b
		pop(b, 0.3)
		b.Activated:Connect(next_)
		ContextActionService:BindActionAtPriority(
			"Again",
			function(_, state)
				if state == Enum.UserInputState.Begin then
					next_()
				end
				return Enum.ContextActionResult.Sink
			end,
			false,
			3000,
			Enum.KeyCode.E,
			Enum.KeyCode.Return,
			Enum.KeyCode.Space,
			Enum.KeyCode.ButtonA,
			Enum.KeyCode.ButtonX
		)
	end
	task.delay(1.5, function()
		if run == mine then
			offer()
		end
	end)
	task.spawn(function()
		task.wait(0.3)
		play()
		if run ~= mine then
			return
		end
		local number = Hud.text(inner, "Home", tostring(result.people) .. " home", 92, Hud.CREAM)
		number.AnchorPoint = Vector2.new(0.5, 0.5)
		number.Position = UDim2.fromScale(0.5, 0.52)
		number.Size = UDim2.fromOffset(700, 110)
		Hud.outline(number, 6)
		pop(number, 0.35)
		task.wait(0.5)
		if run ~= mine then
			return
		end
		-- the best so far, or right after a new best the next one
		if result.best > 0 or result.isBest then
			local best = Hud.text(
				inner,
				"Best",
				"Best " .. tostring(math.max(result.best, result.people)),
				40,
				Color3.fromHex(if result.isBest then "FFD978" else "B9C4E0")
			)
			best.AnchorPoint = Vector2.new(0.5, 0.5)
			best.Position = UDim2.fromScale(if result.isBest then 0.44 else 0.5, 0.635)
			best.Size = UDim2.fromOffset(260, 50)
			Hud.outline(best, 4)
			pop(best, 0.3)
			if result.isBest then
				local mark = Hud.text(inner, "Next", tostring(result.mark), 40, Color3.fromHex("7F8CB4"))
				mark.AnchorPoint = Vector2.new(0.5, 0.5)
				mark.Position = UDim2.fromScale(0.57, 0.635)
				mark.Size = UDim2.fromOffset(90, 50)
				mark.TextTransparency = 0.2
				task.delay(0.5, pop, mark, 0.3)
			end
		end
		if result.coins > 0 then
			local purse =
				Hud.box(inner, "Coins", UDim2.fromOffset(200, 50), UDim2.fromScale(0.5, 0.715), Vector2.new(0.5, 0.5))
			local t = Hud.text(purse, "Sum", "+" .. tostring(result.coins), 34, Color3.fromHex("FFD978"))
			t.Size = UDim2.fromScale(0.52, 1)
			t.TextXAlignment = Enum.TextXAlignment.Right
			Hud.outline(t, 3)
			local c = Hud.box(purse, "Coin", UDim2.fromOffset(42, 42), UDim2.fromScale(0.56, 0.45), Vector2.new(0, 0.5))
			Icons.draw(c, "coin")
		end
	end)
end

function HudEnd.isOpen(): boolean
	return current ~= nil
end

return HudEnd
