--!strict
-- One more? The door stays free in the middle of the picture. Left, above the real jar: what you have and "Stop". Right:
-- "One more", who is next, what they pay and what is at risk.
--   Choice.open(o)      o = { d = the server's "choose", text = "Nell is out!" or "", face, colour, ids = who is here,
--                             act = fn("more" | "stop") }   act is called once
--   Choice.vote(id, more)     with friends: who has pressed
--   Choice.change(till, ids)  a friend came or left while you are asked: until when (nil = no hurry), and who is here now
--   Choice.close(quick?)      the patches leave the way they came
--   Choice.isOpen()     Choice.coin(): where the button beside the number is on the glass (Vector2) or nil
-- Keys: E, Enter or Space = One more, Q = Stop. Gamepad: A on the chosen patch, left and right to change.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sewing = require(script.Parent.Kit.Sewing)
local Words = require(script.Parent.Words)

export type Options = {
	d: any,
	text: string,
	face: string,
	colour: Color3,
	ids: { number },
	act: (string) -> (),
}

local Choice = {}
local px = Sewing.px
local v2 = Vector2.new
local layer = Screen.layer("Choice", 20)
local behind = Screen.layer("ChoiceBack", 7, true)
local now: { o: Options, at: number, till: number?, done: boolean, votes: { [number]: boolean } }? = nil
local ui: { more: ImageButton, stop: ImageButton, left: Frame, right: Frame, hang: Frame?, coin: GuiObject }? = nil
local heads: { [number]: Frame } = {}
local timer: ((number) -> ())? = nil

Choice.key = function(what: "more" | "stop")
	local n = now
	if n and not n.done and os.clock() - n.at > 0.35 then
		n.done = true
		local u = ui
		if u then
			-- the one you took goes down and stays there, the other one leaves
			local mine, other = if what == "more" then u.more else u.stop, if what == "more" then u.stop else u.more
			mine.Active = false
			other.Active = false
			other.Selectable = false
			Motion.tween(Motion.scaleOf(other), 0.16, { Scale = 0.001 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Motion.pop(mine, 1.08)
		end
		n.o.act(what)
	end
end

function Choice.isOpen(): boolean
	return now ~= nil
end
function Choice.coin(): Vector2?
	local u = ui
	return if u then u.coin.AbsolutePosition + u.coin.AbsoluteSize / 2 else nil
end

local function wipe()
	layer:ClearAllChildren()
	behind:ClearAllChildren()
	ui, timer = nil, nil
	heads = {}
end

local function strip(from: number, to: number, side: number)
	local f = Sewing.frame(
		behind,
		"Shade",
		UDim2.fromScale(0.36, 1),
		UDim2.fromScale(if side < 0 then 0 else 1, 0),
		v2(if side < 0 then 0 else 1, 0)
	)
	f.BackgroundColor3 = Sewing.night
	f.BackgroundTransparency = 0
	local g = Instance.new("UIGradient")
	g.Rotation = if side < 0 then 0 else 180
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, from),
		NumberSequenceKeypoint.new(0.45, (from + to) / 2),
		NumberSequenceKeypoint.new(1, to),
	})
	g.Parent = f
end

local function head(u: Frame, id: number, size: number)
	local h = Sewing.frame(u, "Head", UDim2.fromOffset(size, size))
	local empty = Sewing.dashes(h, size)
	empty.Name = "Empty"
	local round = Sewing.frame(h, "Round", UDim2.fromScale(0.84, 0.84), UDim2.fromScale(0.5, 0.5), v2(0.5, 0.5))
	round.ClipsDescendants = true
	round.BackgroundColor3 = Sewing.navy
	round.BackgroundTransparency = 0.35
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = round
	local pic = if Hud.head then Hud.head(id) else nil
	if pic then
		pic.Size = UDim2.fromScale(1, 1)
		pic.Position = UDim2.new()
		pic.AnchorPoint = Vector2.zero
		pic.Parent = round
	elseif id == Players.LocalPlayer.UserId then
		Sewing.face(round, "", Sewing.cotton, size).Size = UDim2.fromScale(1, 1)
	end
	heads[id] = h
	return h
end

function Choice.vote(id: number, more: boolean)
	local n = now
	if not n then
		return
	end
	n.votes[id] = more
	local h = heads[id]
	if h and more and not h:FindFirstChild("Yes") then
		local ring = Sewing.hoop(h, Sewing.gold)
		ring.Name = "Yes"
		ring.Size = UDim2.fromScale(1.16, 1.16)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		ring.AnchorPoint = v2(0.5, 0.5)
		Motion.pop(h, 1.3)
	end
end

local function build(fresh: boolean)
	wipe()
	local n = now
	if not n then
		return
	end
	local o = n.o
	local d = o.d
	local calm = GuiService.ReducedMotionEnabled or not fresh
	strip(0.12, 1, -1)
	strip(0.12, 1, 1)
	local root = Sewing.frame(layer, "Root", UDim2.fromScale(1, 1))
	-- who is out, on two threads over the door
	local hang: Frame? = nil
	if o.text ~= "" then
		local h = px(46, 96)
		local f = Sewing.frame(root, "Hang", UDim2.fromOffset(100, h), UDim2.new(0.5, 0, 0, px(10, 40)), v2(0.5, 0))
		hang = f
		for i = -1, 1, 2 do
			local t = Sewing.frame(
				f,
				"Thread",
				UDim2.fromOffset(math.max(1, px(1, 2)), px(60, 140)),
				UDim2.new(0.5 + i * 0.38, 0, 0, 2),
				v2(0.5, 1)
			)
			t.BackgroundColor3 = Color3.fromHex("C6CFEC")
			t.BackgroundTransparency = 0.4
		end
		local tape = Sewing.tape(f, { text = o.text, face = o.face, colour = o.colour, h = h, size = px(26, 54) })
		local function fit()
			f.Size = UDim2.fromOffset(tape.root.AbsoluteSize.X, h)
		end
		tape.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		fit()
		f.Rotation = -0.8
	end
	-- ------------------------------------------------ left: this is yours
	local leftW, rightW = px(150, 320), px(224, 470)
	local base = px(-24, -112)
	local left =
		Sewing.frame(root, "Left", UDim2.fromOffset(leftW, px(150, 330)), UDim2.new(0, px(16, 84), 1, base), v2(0, 1))
	local coinSize = px(40, 88)
	local coin = Sewing.button(left, coinSize)
	local have = Sewing.text(left, tostring(d.have), px(38, 84), Sewing.cotton, true)
	Sewing.big(have, px(38, 84))
	have.TextXAlignment = Enum.TextXAlignment.Left
	have.Size = UDim2.fromOffset(leftW, coinSize)
	local function centre()
		local w = have.TextBounds.X
		local x = (leftW - coinSize * 1.16 - w) / 2
		coin.Position = UDim2.fromOffset(x, px(6, 30))
		have.Position = UDim2.fromOffset(x + coinSize * 1.16, px(6, 28))
	end
	have:GetPropertyChangedSignal("TextBounds"):Connect(centre)
	centre()
	local stop = Sewing.patch(left, Words.stop, px(132, 256), px(58, 100))
	stop.Name = "Stop"
	stop.AnchorPoint = v2(0.5, 1)
	stop.Position = UDim2.fromScale(0.5, 1)
	-- ------------------------------------------------ right: go back in
	local right = Sewing.frame(
		root,
		"Right",
		UDim2.fromOffset(rightW, px(180, 400)),
		UDim2.new(1, -px(14, 64), 1, base),
		v2(1, 1)
	)
	local moreH = px(74, 146)
	local more = Sewing.patch(right, Words.more, rightW, moreH)
	more.Name = "OneMore"
	more.Position = UDim2.fromOffset(0, px(34, 92))
	more.Modal = true -- frees the mouse; destroyed with the screen
	-- who is waiting looks over the edge of the patch
	local faceSize = px(52, 118)
	local face = Sewing.face(right, d.next.name, Color3.fromHex(d.next.colour), faceSize)
	face.Name = "Next one"
	face.AnchorPoint = v2(0.5, 1)
	face.Position = UDim2.fromOffset(rightW * 0.2, px(34, 92) + px(8, 20))
	face.ZIndex = 0
	local payY = px(34, 92) + moreH + px(6, 16)
	local pay = Sewing.text(right, "+" .. d.next.pay, px(30, 66), Sewing.gold, true)
	pay.TextXAlignment = Enum.TextXAlignment.Left
	pay.Size = UDim2.fromOffset(rightW * 0.6, px(32, 70))
	local coin2 = Sewing.button(right, px(30, 64))
	local function centre2()
		local w = pay.TextBounds.X
		local x = (rightW - w - px(36, 78)) / 2
		pay.Position = UDim2.fromOffset(x, payY)
		coin2.Position = UDim2.fromOffset(x + w + px(6, 14), payY + px(1, 4))
	end
	pay:GetPropertyChangedSignal("TextBounds"):Connect(centre2)
	centre2()
	if d.lose > 0 then
		local risk = Sewing.text(right, Words.lose(d.lose), px(20, 38), Sewing.cotton, true)
		risk.Name = "Risk"
		risk.Size = UDim2.fromOffset(rightW, px(26, 48))
		risk.Position = UDim2.fromOffset(0, payY + px(33, 76))
	end
	-- friends: whose turn it is to say something, and until when
	if #o.ids > 1 then
		local size = px(38, 76)
		local gap = px(8, 14)
		local row = Sewing.frame(
			root,
			"Friends",
			UDim2.fromOffset(#o.ids * (size + gap) - gap, size),
			UDim2.new(0.5, 0, 0, px(66, 164)),
			v2(0.5, 0)
		)
		for i, id in o.ids do
			local h = head(row, id, size)
			h.Position = UDim2.fromOffset((i - 1) * (size + gap), 0)
			if n.votes[id] then
				Choice.vote(id, true)
			end
		end
	end
	if n.till then
		timer = Sewing.timer(more)
	end
	more.Activated:Connect(function()
		Choice.key("more")
	end)
	stop.Activated:Connect(function()
		Choice.key("stop")
	end)
	ui = { more = more, stop = stop, left = left, right = right, hang = hang, coin = coin }
	Sewing.focus(more)
	if not calm then
		if hang then
			local at = hang.Position
			hang.Position = at - UDim2.fromOffset(0, px(90, 220))
			Motion.tween(hang, 0.34, { Position = at }, Enum.EasingStyle.Back)
			Sewing.sound("tape")
		end
		for i, f in { right, left } do
			local at = f.Position
			local far = if f == right then px(300, 640) else -px(220, 480)
			f.Position = at + UDim2.fromOffset(far, 0)
			task.delay(0.16 + (i - 1) * 0.1, function()
				if f.Parent then
					Motion.tween(f, 0.36, { Position = at }, Enum.EasingStyle.Back)
				end
			end)
		end
		face.Position += UDim2.fromOffset(0, faceSize * 0.6)
		task.delay(0.62, function()
			if face.Parent then
				Motion.tween(
					face,
					0.34,
					{ Position = face.Position - UDim2.fromOffset(0, faceSize * 0.6) },
					Enum.EasingStyle.Back
				)
			end
		end)
	end
end

function Choice.close(quick: boolean?)
	if not now then
		return
	end
	now = nil
	GuiService.SelectedObject = nil
	local u = ui
	ui, timer = nil, nil
	if quick or not u or GuiService.ReducedMotionEnabled then
		wipe()
		return
	end
	u.more.Modal = false
	local QUAD, IN = Enum.EasingStyle.Quad, Enum.EasingDirection.In
	Motion.tween(u.right, 0.24, { Position = u.right.Position + UDim2.fromOffset(px(320, 700), 0) }, QUAD, IN)
	Motion.tween(u.left, 0.24, { Position = u.left.Position - UDim2.fromOffset(px(240, 520), 0) }, QUAD, IN)
	if u.hang then
		Motion.tween(u.hang, 0.24, { Position = u.hang.Position - UDim2.fromOffset(0, px(110, 260)) }, QUAD, IN)
	end
	for _, f in behind:GetChildren() do
		Motion.tween(f, 0.24, { BackgroundTransparency = 1 })
	end
	task.delay(0.26, function()
		if not now then
			wipe()
		end
	end)
end

-- the thread round "One more" runs out
local function clock(till: number?)
	local mine = now
	if not mine then
		return
	end
	mine.till = if till then os.clock() + (till - workspace:GetServerTimeNow()) else nil
	local ends = mine.till
	if ends then
		task.spawn(function()
			local from = os.clock()
			local all = math.max(0.5, ends - from)
			while now == mine and mine.till == ends do
				local fill = timer
				if fill then
					fill((os.clock() - from) / all)
				end
				task.wait()
			end
		end)
	end
end

function Choice.open(o: Options)
	Choice.close(true)
	now = { o = o, at = os.clock(), till = nil, done = false, votes = {} }
	clock(o.d.till)
	UserInputService.MouseIconEnabled = true
	build(true)
end

function Choice.change(till: number?, ids: { number })
	local n = now
	if n then
		n.o.ids = ids
		clock(till)
		if not n.done then
			build(false)
		end
	end
end

Screen.Changed:Connect(function()
	if now then
		build(false)
	end
end)
UserInputService.InputBegan:Connect(function(i, taken)
	if not now or taken then
		return
	end
	if i.KeyCode == Enum.KeyCode.E or i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.Space then
		Choice.key("more")
	elseif i.KeyCode == Enum.KeyCode.Q then
		Choice.key("stop")
	end
end)

return Choice
