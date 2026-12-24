--!strict
-- Out! The whole run from above as running stitches, three stars, what it paid, and Next.
--   Result.open(result, plan, { next = fn, again = fn })     yields only if Above.prepare(plan) has not run yet
--   Result.close()
--   Result.isOpen()
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Above = require(script.Parent.Above)
local Hud = require(script.Parent.Hud)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sewing = require(script.Parent.Kit.Sewing)
local Words = require(script.Parent.Words)

export type Acts = { next: () -> (), again: () -> () }

local Result = {}
local px = Sewing.px
local v2 = Vector2.new
local ui: { Frame } = {}
local now: { result: any, plan: any, acts: Acts, first: boolean, done: boolean }? = nil

function Result.isOpen(): boolean
	return now ~= nil
end

-- dark towards the words, and a soft edge all round
function Result.shade(parent: Instance, from: number, to: number)
	local function strip(size: UDim2, at: UDim2, turn: number, keys: { NumberSequenceKeypoint })
		local f = Sewing.frame(parent, "Shade", size, at)
		f.BackgroundColor3 = Sewing.night
		f.BackgroundTransparency = 0
		local g = Instance.new("UIGradient")
		g.Rotation = turn
		g.Transparency = NumberSequence.new(keys)
		g.Parent = f
	end
	local key = NumberSequenceKeypoint.new
	if to > from then
		strip(UDim2.fromScale(1, 1), UDim2.new(), 0, { key(0, 1), key(from, 1), key(to, 0.04), key(1, 0) })
	end
	strip(UDim2.fromScale(1, 0.16), UDim2.new(), 90, { key(0, 0.1), key(1, 1) })
	strip(UDim2.fromScale(1, 0.16), UDim2.fromScale(0, 0.84), 90, { key(0, 1), key(1, 0.1) })
	strip(UDim2.fromScale(0.12, 1), UDim2.new(), 0, { key(0, 0.15), key(1, 1) })
end

local function build(first: boolean)
	for _, f in ui do
		f:Destroy()
	end
	local n = now
	if not n then
		ui = {}
		return
	end
	local r = n.result
	local calm = GuiService.ReducedMotionEnabled or not first
	local back = Sewing.frame(Hud.back, "ResultBack", UDim2.fromScale(1, 1))
	Result.shade(back, 0.55, 0.72)
	local f = Sewing.frame(Hud.menu, "Result", UDim2.fromScale(1, 1))
	ui = { back, f }
	local wide = px(276, 645)
	local col = Sewing.frame(f, "Column", UDim2.new(0, wide, 1, 0), UDim2.new(1, -px(12, 36), 0, 0), v2(1, 0))
	-- the tape on two threads
	local tapeW, tapeH = px(262, 585), px(52, 120)
	local hang = Sewing.frame(col, "Hang", UDim2.fromOffset(tapeW, tapeH), UDim2.new(0.5, 0, 0, px(14, 99)), v2(0.5, 0))
	hang.Rotation = -1.3
	for i = -1, 1, 2 do
		local t = Sewing.frame(
			hang,
			"Thread",
			UDim2.fromOffset(math.max(1, px(1, 2)), px(80, 160)),
			UDim2.new(0.5 + i * 0.38, 0, 0, 2),
			v2(0.5, 1)
		)
		t.BackgroundColor3 = Color3.fromHex("C6CFEC")
		t.BackgroundTransparency = 0.4
	end
	local tape = Sewing.tape(hang, {
		text = Words.out(r.name),
		h = tapeH,
		size = px(30, 70),
		face = r.name,
		colour = Color3.fromHex((n.plan and n.plan.colour) or "#FFC94A"),
		width = tapeW,
	})
	-- long names must not hang over the edge
	task.defer(function()
		local over = tape.label.TextBounds.X + tapeH * 1.5 - tapeW
		if over > 0 and tape.label.Parent then
			tape.label.TextSize *= (tapeW - tapeH * 1.6) / tape.label.TextBounds.X
		end
	end)
	-- stars
	local star, step = px(76, 189), px(91, 212)
	local starY, wordY = px(76, 268), px(152, 476)
	for i, w in Words.goals(r.night, r.name, r.goal) do
		local x = (i - 2) * step
		local won = r.stars[i] == true
		local lift = if i == 2 then -px(3, 12) else 0
		local out = Sewing.star(col, star, false)
		out.AnchorPoint = v2(0.5, 0.5)
		out.Position = UDim2.new(0.5, x, 0, starY + star / 2 + lift)
		if won then
			local s = Sewing.star(col, star, true)
			s.AnchorPoint = v2(0.5, 0.5)
			s.Position = out.Position
			s.ZIndex = 2
			if not calm then
				s.Visible = false
				task.delay(0.4 + (i - 1) * 0.35, function()
					if not s.Parent then
						return
					end
					out.Visible = false
					s.Visible = true
					local k = Motion.scaleOf(s)
					k.Scale = 1.7
					s.ImageTransparency = 1
					Motion.tween(s, 0.12, { ImageTransparency = 0 })
					Motion.tween(k, 0.19, { Scale = 0.94 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed
						:Once(function()
							Motion.tween(k, 0.13, { Scale = 1 }, Enum.EasingStyle.Back)
							Sewing.sound("star")
							Motion.impulse(hang, "Rotation", 14, 3, 0.35)
						end)
				end)
			else
				out.Visible = false
			end
		end
		local t = Sewing.text(col, w, px(18, 31), Sewing.cotton, true)
		t.TextWrapped = true
		t.LineHeight = 0.86
		t.TextSize = if Screen.compact() then 18 * Sewing.scale() else t.TextSize
		t.TextYAlignment = Enum.TextYAlignment.Top
		t.AnchorPoint = v2(0.5, 0)
		t.Size = UDim2.fromOffset(step - px(3, 8), px(40, 78))
		t.Position = UDim2.new(0.5, x, 0, wordY)
		if i == 3 and not won and (r.goalNeed or 0) > 1 then
			local c =
				Sewing.text(col, string.format("%d / %d", r.goalHave or 0, r.goalNeed), px(18, 31), Sewing.gold, true)
			c.AnchorPoint = v2(0.5, 0)
			c.TextSize = t.TextSize
			c.Size = UDim2.fromOffset(step, px(22, 40))
			c.Position = UDim2.new(0.5, x, 0, wordY + (if #w > 11 then px(32, 72) else px(18, 38)))
		end
	end
	-- what it paid
	local coin = px(38, 108)
	local payY = px(212, 616)
	local pay =
		Sewing.frame(col, "Pay", UDim2.fromOffset(px(150, 400), coin), UDim2.new(0.5, -px(8, 20), 0, payY), v2(0.5, 0))
	local b = Sewing.button(pay, coin)
	b.Position = UDim2.fromOffset(px(18, 40), 0)
	local num = Sewing.text(pay, "+" .. r.buttons, px(36, 92), Sewing.cotton, true)
	num.TextXAlignment = Enum.TextXAlignment.Left
	num.Size = UDim2.fromOffset(px(110, 280), coin)
	num.Position = UDim2.fromOffset(px(18, 40) + coin * 1.2, 0)
	Sewing.big(num, px(36, 92))
	if not calm then
		num.Text = "+0"
		task.delay(1.4, function()
			if num.Parent then
				Sewing.sound("count")
				Motion.count(num, 0, r.buttons, 0.7, function(x)
					return "+" .. math.round(x)
				end)
				task.wait(0.7)
				if b.Parent then
					Motion.pop(b, 1.2)
				end
			end
		end)
	end
	-- on
	local h = px(60, 126)
	local y = -px(16, 72)
	local again = Sewing.coat(col, "again", px(60, 132))
	again.Name = "Again"
	again.AnchorPoint = v2(0, 1)
	again.Position = UDim2.new(0, px(4, 30), 1, y + px(0, 3))
	local on = Sewing.patch(col, "Next", px(190, 420), h)
	on.Name = "Next"
	on.AnchorPoint = v2(1, 1)
	on.Position = UDim2.new(1, -px(4, 0), 1, y)
	on.Modal = true -- frees the mouse; destroyed with the screen
	local opened = os.clock()
	local function act(what: "next" | "again")
		local m = now
		if m and not m.done and os.clock() - opened > 0.3 then
			m.done = true
			if what == "next" then
				m.acts.next()
			else
				m.acts.again()
			end
			task.delay(3, function()
				m.done = false
			end)
		end
	end
	on.Activated:Connect(function()
		act("next")
	end)
	again.Activated:Connect(function()
		act("again")
	end)
	Sewing.focus(on)
	if not calm then
		local at = hang.Position
		hang.Position = at - UDim2.fromOffset(0, px(90, 220))
		Motion.tween(hang, 0.34, { Position = at }, Enum.EasingStyle.Back)
	end
	Result.key = act
end
Result.key = function(_what: "next" | "again") end

function Result.open(result: any, plan: any, acts: Acts)
	Result.close()
	now = { result = result, plan = plan, acts = acts, first = true, done = false }
	Hud.show(false)
	UserInputService.MouseIconEnabled = true
	-- the house keeps to the free part of the picture
	Above.open(plan, 0.03, if Screen.compact() then 0.62 else 0.65, 0.1, 0.93)
	build(true)
	Sewing.sound("tape")
	local mine: any = nil
	for _, r in result.routes do
		if r.owner == Players.LocalPlayer.UserId or not mine then
			mine = r
		end
	end
	if mine and #mine.path > 1 then
		-- what happened is counted from the first line's first step, a walk from its own
		local first = mine.began or 0
		for _, r in result.routes do
			first = math.min(first, r.began or first)
		end
		local events = {}
		for _, e in result.events do
			table.insert(
				events,
				{ t = e.t - ((mine.began or 0) - first), what = e.what, x = e.x, z = e.z, pay = e.pay }
			)
		end
		Above.play({
			path = mine.path,
			from = 0,
			to = math.max(mine.path[#mine.path][1], 0.5),
			seconds = 8,
			loop = true,
			events = events,
			dolls = if plan then plan.most else 8,
			person = result.name,
			colour = Color3.fromHex((plan and plan.colour) or "#FFC94A"),
			shirt = Sewing.shirt(mine.owner),
		})
	end
end

function Result.close()
	if not now then
		return
	end
	now = nil
	for _, f in ui do
		f:Destroy()
	end
	ui = {}
	GuiService.SelectedObject = nil
	Above.close()
end
Screen.Changed:Connect(function()
	if now then
		build(false)
	end
end)
UserInputService.InputBegan:Connect(function(i, taken)
	if
		now
		and not taken
		and (i.KeyCode == Enum.KeyCode.Return or i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.E)
	then
		Result.key("next")
	end
end)

return Result
