--!strict
-- The morning paper: how the night went, told as a front page.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)
local Title = require(script.Parent.Title)

local Results = {}
local CENTER = Enum.TextXAlignment.Center
local gui: ScreenGui? = nil

local function slashes(parent: Instance?): ImageLabel
	return Cut.picture(parent, "resultSlash", 400, 225, {
		{ poly = { 0, 150, 160, 128, 400, 40, 400, 225, 0, 225 }, color = P.ink },
		{ poly = { 230, 0, 330, 0, 180, 225, 30, 225 }, color = P.ochre, alpha = 0.9 },
	}, 1)
end

local function newsprint(parent: Instance?): ImageLabel
	return Cut.scrap(parent, { w = 1120, h = 780, color = P.ivory, seed = 90, jag = 9, cuts = 3, shadow = 10, res = 1 })
end

local function frontPage(parent: Instance?, won: boolean): ImageLabel
	return Cut.picture(
		parent,
		if won then "photoWon" else "photoLost",
		400,
		400,
		(function(): { Cut.Layer }
			local layers: { Cut.Layer } = {
				{ poly = { 4, 6, 392, 2, 396, 390, 2, 394 }, color = if won then P.teal else P.night, shadow = 5 },
				{ poly = { 200, 396, 250, 2, 392, 2, 396, 390 }, color = if won then P.ochre else P.burgundy },
				{ poly = { 4, 330, 396, 300, 396, 390, 2, 394 }, color = P.ink },
			}
			for i, poly in Title.spy() do
				local moved = {}
				for k = 1, #poly, 2 do
					table.insert(moved, poly[k] * 0.62 + (if won then 206 else 60))
					table.insert(moved, poly[k + 1] * 0.62 + 12)
				end
				table.insert(
					layers,
					{ poly = moved, color = if won then P.ivory else P.ink, shadow = if i == 1 then 4 else 3 }
				)
			end
			return layers
		end)(),
		1
	)
end

-- Printed ahead of time, so the page never slides in blank.
function Results.warm()
	slashes(nil):Destroy()
	newsprint(nil):Destroy()
	frontPage(nil, true):Destroy()
	frontPage(nil, false):Destroy()
end

function Results.close()
	local g = gui
	if not g then
		return
	end
	gui = nil
	Sfx.play("paperAway")
	local sheet = g:FindFirstChild("Sheet") :: Frame?
	if sheet then
		Motion.tween(sheet, 0.2, { Position = UDim2.fromScale(0.5, -0.7), Rotation = 8 })
	end
	local back = g:FindFirstChild("Back") :: Frame?
	if back then
		Motion.tween(back, 0.2, { BackgroundTransparency = 1 })
	end
	task.delay(0.22, function()
		g:Destroy()
	end)
end

function Results.open(): boolean
	return gui ~= nil
end

function Results.show(r: any, onNext: () -> ())
	if gui then
		(gui :: ScreenGui):Destroy()
	end
	local g = Screen.layer("Results", 70, true)
	gui = g
	local won = r.won == true
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.BorderSizePixel = 0
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = if won then P.teal else P.burgundy
	back.BackgroundTransparency = 1
	back.Active = true
	back.Parent = g
	Motion.tween(back, 0.25, { BackgroundTransparency = 0 })
	local slash = slashes(back)
	slash.Size = UDim2.fromScale(1, 1)

	local sheet = Cut.box(g, 1120, 780)
	sheet.Name = "Sheet"
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 1.6)
	sheet.Rotation = -24
	Screen.autoScale(sheet, 0.52)
	Motion.spring(sheet, { Position = UDim2.fromScale(0.5, 0.5), Rotation = -1.5 }, 2.6, 0.72)
	Sfx.play("paper")
	local paper = newsprint(sheet)
	Cut.head(paper, "THE MIDNIGHT GAZETTE", 58, P.ink, { x = 40, y = 16, w = 1040, h = 84, align = CENTER })
	local rule = Instance.new("Frame")
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = P.ink
	rule.Size = UDim2.fromOffset(1030, 4)
	rule.Position = UDim2.fromOffset(44, 100)
	rule.Parent = paper
	Cut.typed(paper, "Late edition", 20, P.ink, { x = 48, y = 106, w = 300, h = 30 })
	Cut.typed(
		paper,
		if won
			then "Suspect: you"
			elseif r.winner and r.winner ~= "None" then "Case taken by " .. tostring(r.winner)
			else "The case never left the vault",
		20,
		P.ink,
		{ x = 560, y = 106, w = 514, h = 30, align = Enum.TextXAlignment.Right }
	)
	Cut.head(
		paper,
		if won
			then "SPY WALKS OUT WITH THE CASE"
			elseif ((r.night or {}).vanishes or 0) > 0 then "GUARDS CHASE A GUEST WHO WASN'T THERE"
			else "EVERY GUEST SEARCHED, NOBODY FOUND",
		if won then 74 else 62,
		if won then P.burgundy else P.ink,
		{ x = 40, y = 138, w = 1040, h = 100, align = CENTER }
	)

	-- Front page picture.
	local photo = frontPage(paper, won)
	photo.Position = UDim2.fromOffset(52, 250)

	local x = 490
	-- Evidence: what you did tonight, pinned up as three exhibits.
	local night = r.night or {}
	local exhibits = {
		{ "bow-tie", night.looks or 0, "looks stolen", P.ink },
		{ "document", night.pages or 0, "secrets lifted", P.ink },
		{ "eye-slash", night.vanishes or 0, "vanishes", P.ink },
	}
	for i, e in exhibits do
		local card = Cut.scrap(paper, {
			w = 184,
			h = 142,
			color = if i == 2 then P.manila else Color3.fromRGB(232, 214, 180),
			seed = 60 + i,
			jag = 7,
			cuts = 1,
			shadow = 4,
		})
		card.Position = UDim2.fromOffset(x + (i - 1) * 194, 252)
		card.Rotation = ({ -2.5, 1.5, -1 })[i]
		Cut.icon(card, e[1] :: string, 46, P.burgundy, 18, 26)
		local n = Cut.head(card, tostring(e[2]), 66, P.ink, { x = 80, y = 6, w = 96, h = 84 })
		n.TextXAlignment = CENTER
		Cut.typed(card, e[3] :: string, 21, P.ink, { x = 0, y = 96, w = 178, h = 32, align = CENTER })
		local cs = Motion.scaleOf(card)
		cs.Scale = 0
		task.delay(0.3 + i * 0.16, function()
			if card.Parent then
				Motion.spring(cs, { Scale = 1 }, 6, 0.55)
				Sfx.play("snap")
			end
		end)
	end

	local function tally(icon: string, color: Color3, value: number, name: string, at: number, delay: number)
		local t = Cut.scrap(paper, { w = 270, h = 116, color = color, seed = at, jag = 8, cuts = 1, shadow = 5 })
		t.Position = UDim2.fromOffset(x + at, 416)
		t.Rotation = if at == 0 then -2 else 2
		Cut.icon(t, icon, 54, P.ivory, 22, 26)
		local num = Cut.head(t, "0", 60, P.ivory, { x = 94, y = 0, w = 170, h = 76 })
		Cut.typed(t, name, 20, P.ivory, { x = 96, y = 70, w = 160, h = 28 })
		local s = Motion.scaleOf(t)
		s.Scale = 0
		task.delay(delay, function()
			if not t.Parent then
				return
			end
			Motion.spring(s, { Scale = 1 }, 5, 0.55)
			Sfx.play("stamp")
			task.wait(0.15)
			Motion.count(num, 0, value, 0.8)
			for _ = 1, 8 do
				Sfx.play("tick")
				task.wait(0.09)
			end
			Sfx.play("coin")
			Motion.pop(t, 0.15)
		end)
	end
	tally("circle-dollar-sign", P.burgundy, r.cred or 0, "cred earned", 0, 0.9)
	tally("star", P.teal, r.xp or 0, "experience", 300, 1.3)

	-- The thing you are closest to getting.
	local nextUp = r.nextUnlock
	Cut.head(paper, "RANK " .. tostring(r.rank or 1), 34, P.ink, { x = x, y = 542, w = 200, h = 50 })
	if nextUp then
		Cut.typed(
			paper,
			"Next: " .. tostring(nextUp.name),
			22,
			P.burgundy,
			{ x = x + 130, y = 548, w = 440, h = 40, align = Enum.TextXAlignment.Right }
		)
	end
	local bar = Cut.picture(paper, "resultBar", 570, 34, {
		{ poly = { 2, 3, 562, 1, 565, 27, 4, 29 }, color = P.ink, shadow = 3 },
	})
	bar.Position = UDim2.fromOffset(x, 592)
	-- A tilted page cannot clip, so the strip itself grows.
	local hold = Cut.picture(paper, "resultFill", 570, 34, {
		{ poly = { 2, 7, 566, 5, 568, 23, 4, 25 }, color = P.ochre },
	})
	hold.Size = UDim2.fromOffset(0, 34)
	hold.Position = bar.Position + UDim2.fromOffset(5, 0)
	task.delay(1.8, function()
		if hold.Parent then
			Motion.tween(hold, 0.9, { Size = UDim2.fromOffset(12 + 542 * math.clamp(r.progress or 0, 0, 1), 34) })
		end
	end)
	if r.drive then
		local reel = Cut.scrap(paper, { w = 430, h = 60, color = P.manila, seed = 9, jag = 6, shadow = 4 })
		reel.Position = UDim2.fromOffset(58, 668)
		reel.Rotation = -2
		Cut.icon(reel, "floppy-disk", 32, P.burgundy, 16, 12)
		Cut.typed(reel, "New reel waiting in the decoder", 20, P.ink, { x = 60, w = 364, h = 54 })
	end
	local stampMark = Cut.stamp(paper, if won then "CLEAN AWAY" else "TRY AGAIN", 52, P.red, 300, -14)
	stampMark.Position = UDim2.fromOffset(120, 560)
	stampMark.Visible = false
	task.delay(2.1, function()
		if stampMark.Parent then
			Cut.slam(stampMark, 3)
			Sfx.play("stamp")
			Motion.shake(0.3)
		end
	end)

	local nextButton = Cut.button(paper, {
		text = "NEXT JOB",
		w = 300,
		h = 88,
		size = 42,
		color = P.burgundy,
		ink = P.ivory,
		seed = 33,
		key = if Cut.touch() then nil else "E",
		onClick = onNext,
	})
	nextButton.gui.Position = UDim2.fromOffset(x + 278, 654)
	local wait = Cut.typed(paper, "", 21, P.ink, { x = x, y = 680, w = 260, h = 36 })
	task.spawn(function()
		local left = Config.Heist.IntermissionSeconds or 14
		while g.Parent and gui == g and left > 0 do
			wait.Text = "Doors open in " .. left
			task.wait(1)
			left -= 1
		end
	end)
end

return Results
