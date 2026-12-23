--!strict
-- Gazette: the voyage ends as tomorrow's front page. What really happened, stop by stop, beside what you did; then your
-- nose for liars; then the same crew again.
local UserInputService = game:GetService("UserInputService")
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Sheet = require(script.Parent.Sheet)
local Hud = require(script.Parent.Hud)
local Sounds = require(script.Parent.Sounds)
local P = Look.P

local Gazette = {}
local INK = Color3.fromRGB(40, 30, 28)
local GREY = Color3.fromRGB(96, 80, 68)
local W, H = 1120, 752
local LEFT, RIGHT = 40, 716
local CENTER, FAR = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
local page: Frame
local clock: TextLabel? = nil
local again: TextButton? = nil
local run = 0
local HALF = 60 / 92 / 2 -- half a beat of the waltz: tickets and stamps land in time
local SOLVED = 2.45 -- when the last stamp is dry, the number lands and the waltz comes back in major

local function at(x: number, y: number, w: number, h: number, more: Look.Props?): Look.Props
	local p: Look.Props = { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }
	for k, v in more or {} do
		p[k] = v
	end
	return p
end
local function solid(parent: Instance, color: Color3, props: Look.Props): Frame
	local f = Look.frame(parent, props)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	return f
end
local function build(s: Sheet.Sheet)
	page = Look.frame(s.body, { Size = UDim2.fromScale(1, 1) })
end
-- something that lands on the page after a moment, unless the page has been turned
local function land(delay: number, obj: GuiObject, sound: string?, strength: number?)
	local mine = run
	obj.Visible = false
	task.delay(delay, function()
		if mine ~= run or not obj.Parent then
			return
		end
		obj.Visible = true
		Motion.pop(obj, strength or 1.08)
		if sound and Bus.open == "Gazette" then
			Sfx.play(sound)
		end
	end)
end

-- One stop of the journey as a punched ticket: the truth in ink, your own evening in pencil, your vote stamped on it.
local function ticket(row: any, i: number, y: number)
	local t = Look.plate(page, "ticket", at(LEFT, y, 656, 98))
	local shade = if row.reached then INK else Color3.fromRGB(150, 128, 104)
	Look.text(
		t,
		tostring(row.stop),
		44,
		if row.reached then P.Red else shade,
		at(14, 12, 62, 50, { FontFace = Look.Display, TextXAlignment = CENTER })
	)
	Look.text(t, "stop", 18, shade, at(14, 60, 62, 22, { TextXAlignment = CENTER }))
	for k = 0, 6 do
		solid(t, Color3.fromRGB(176, 142, 100), at(84, 14 + k * 11, 2, 6))
	end
	local wide = if row.verdict then 432 else 540
	if not row.reached then
		Look.text(t, row.name, 20, shade, at(102, 26, wide, 26, { FontFace = Look.Bold }))
		Look.text(t, "The train never got this far.", 19, shade, at(102, 50, wide, 26, { FontFace = Look.Italic }))
		return t
	end
	Look.text(
		t,
		row.truth,
		22,
		if row.close then P.Red else INK,
		at(102, 11, wide, 28, { FontFace = Look.Bold, TextTruncate = Enum.TextTruncate.AtEnd })
	)
	-- once left behind there was nothing more to do or vote: say it once, then keep to what the crew did
	local away = row.away == true
	local line = if away then row.out or row.you else row.you
	Look.text(t, line, 19, GREY, at(102, 38, wide, 24, { TextTruncate = Enum.TextTruncate.AtEnd }))
	Look.text(
		t,
		if away then "" else (row.vote or "") .. (if row.out then " " .. row.out else ""),
		19,
		GREY,
		at(102, 62, wide, 24, { TextTruncate = Enum.TextTruncate.AtEnd })
	)
	if row.verdict then
		local good, skip = row.verdict == "Right", row.verdict == "Skip"
		local color = if good then P.Lacquer elseif skip then GREY else P.Red
		local mark = Look.frame(t, at(594, 48, 104, 40, { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -9 }))
		Look.line(mark, color, 3, 0.1)
		Look.round(mark, 6)
		Look.text(
			mark,
			if good then "Right" elseif skip then "Skipped" else "Wrong",
			if skip then 21 else 25,
			color,
			{ FontFace = Look.Display, Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER }
		)
		land(0.75 + i * HALF, mark, "stamp", 1.5)
	end
	return t
end

-- the paper is printed once: later snapshots belong to the next voyage
local printed: any = nil

local function photograph(file: any, crew: { any })
	local photo = solid(page, Color3.fromRGB(150, 138, 122), at(RIGHT, 196, 364, 168, { ClipsDescendants = true }))
	Look.fade(photo, Color3.fromRGB(255, 250, 235), Color3.fromRGB(120, 108, 100), 90)
	Look.line(photo, INK, 3)
	local n = #file.liars
	for i, liar in file.liars do
		local who = nil
		for _, c in crew do
			if c.id == liar.id then
				who = c
			end
		end
		local slot = Look.frame(photo, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new((i - 0.5) / n, 0, 0, 2),
			Size = UDim2.new(1 / n, 0, 1, -2),
		})
		task.defer(function()
			local v = if who and slot.Parent then Hud.portrait(slot, who, 2, if i == 1 then 18 else -18) else nil
			if v then
				v.ImageColor3 = Color3.fromRGB(236, 218, 190)
			end
		end)
		local x, w = RIGHT + (i - 1) * 364 / n, 364 / n
		Look.text(
			page,
			if liar.you then "You" else liar.name,
			22,
			INK,
			at(x, 370, w, 26, { FontFace = Look.Display, TextXAlignment = CENTER })
		)
		local regular = if liar.cast then Config.CastById[liar.cast] else nil
		local note = if liar.you
			then "Nobody suspected a thing?"
			elseif regular and liar.shown > 0 then `{regular.habit}, {if liar.shown == 1
				then "once"
				else liar.shown .. " times"}. You saw {liar.caught}.`
			elseif regular and file.ashore then "Gave nothing away before you left."
			elseif regular then "Gave nothing away tonight."
			else "Signed on for one night."
		Look.text(
			page,
			note,
			18,
			GREY,
			at(x + 6, 396, w - 12, 42, {
				TextXAlignment = CENTER,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextWrapped = true,
			})
		)
	end
end

local function score(r: any, first: boolean)
	local file, mark = r.file, r.mark
	local big, of, label
	if file.traitor then
		label, big, of = "You went unsuspected for", file.hidden, `of {math.max(1, file.stops)} hearings`
	elseif file.of == 0 then
		label, big, of = "Your nose for liars", 0, "names given"
	else
		label, big, of = "Your nose for liars", file.right, `of {file.of} right`
	end
	Look.text(page, label, 22, INK, at(RIGHT, 446, 364, 28, { FontFace = Look.Bold, TextXAlignment = CENTER }))
	local row = Look.frame(page, at(RIGHT, 468, 364, 88))
	Look.list(row, 12, true, true)
	local num = Look.text(row, "0", 84, P.Red, {
		FontFace = Look.Display,
		Size = UDim2.fromOffset(0, 88),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 1,
	})
	Look.text(row, of, 32, INK, {
		FontFace = Look.Display,
		Size = UDim2.fromOffset(0, 60),
		AutomaticSize = Enum.AutomaticSize.X,
		LayoutOrder = 2,
	})
	local mine = run
	task.delay(SOLVED, function()
		if mine == run and num.Parent then
			Motion.count(num, 0, big, 0.5)
			Motion.pop(num, 1.25)
			Sfx.play(if big > 0 then "reward" else "coin")
		end
	end)
	if mark then
		local text = if first then mark.next else `Best {mark.best}. {mark.next}`
		Look.text(page, text, 19, GREY, at(RIGHT - 8, 556, 380, 26, { TextXAlignment = CENTER }))
		if mark.stamp then
			local st =
				Look.frame(page, at(RIGHT + 306, 486, 116, 40, { AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 10 }))
			Look.line(st, P.Lacquer, 3, 0.1)
			Look.round(st, 6)
			Look.text(
				st,
				mark.stamp,
				21,
				P.Lacquer,
				{ FontFace = Look.Display, Size = UDim2.fromScale(1, 1), TextXAlignment = CENTER }
			)
			land(SOLVED + 0.65, st, "stamp", 1.6)
		end
	end
end

local function ride()
	local a = Bus.snap.again
	if Bus.snap.phase == "Ended" and not (a and a.mine) then
		Bus.act("SameCrew")
		Sfx.play("bell")
	elseif Bus.snap.phase ~= "Ended" then
		Bus.close("Gazette")
	end
end

-- the pay is small print: it never stands between you and the next train
local function pay(r: any)
	local bits = { { "flame", `{r.embers} embers` }, { "star", `{r.xp} experience` } }
	if (r.bond or 1) > 1 then
		table.insert(bits, { "three-people", `{math.floor((r.bond - 1) * 100 + 0.5)}% crew bonus` })
	end
	if r.lamp then
		table.insert(bits, 1, { "eye", if r.lamp.right then `Your lamp found {r.lamp.name}!` else "Your lamp erred" })
	end
	if r.drop then
		table.insert(bits, { "gift-box", r.drop.name .. (if r.drop.mut then ` ({r.drop.mut})` else "") })
	end
	local row = Look.frame(page, at(LEFT + 4, 644, 652, 30))
	Look.list(row, 8, true)
	for i, b in bits do
		Look.icon(row, b[1], 22, P.Red, { LayoutOrder = i * 2 })
		Look.text(row, b[2] .. "   ", 20, INK, {
			FontFace = Look.Bold,
			TextSize = 20,
			Size = UDim2.fromOffset(0, 28),
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = i * 2 + 1,
		})
	end
	local track = solid(page, Color3.fromRGB(196, 178, 146), at(LEFT + 4, 680, 210, 16))
	Look.round(track, 5)
	Look.line(track, INK, 2)
	local fill = solid(track, P.Red, { Size = UDim2.fromScale(0, 1) })
	Look.round(fill, 5)
	task.delay(SOLVED + 0.3, function()
		if fill.Parent then
			Motion.tween(fill, 1, { Size = UDim2.fromScale(math.clamp(r.progress or 0, 0.03, 1), 1) })
		end
	end)
	Look.text(
		page,
		"Next, " .. tostring(r.nextGoal or r.nextUnlock),
		18,
		GREY,
		at(LEFT + 226, 672, 440, 44, {
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	)
end

local function draw()
	local live = Bus.snap
	if live.phase == "Ended" and live.result or not printed then
		printed = live
	end
	local s = printed
	run += 1
	page:ClearAllChildren()
	clock, again = nil, nil
	local r = s.result
	local won = s.winner == "Crew"
	Look.text(page, "The Frostline Gazette", 25, INK, at(LEFT, 20, 400, 34, { FontFace = Look.Display }))
	Look.text(
		page,
		if won then "Night train arrives safely" else "Mutiny on the night train",
		21,
		GREY,
		at(W - LEFT - 456, 22, 420, 30, { FontFace = Look.Italic, TextXAlignment = FAR })
	)
	solid(page, INK, at(LEFT, 58, W - LEFT * 2, 3))
	local file = r and r.file
	-- beat one: the thing you could not have known
	Look.text(page, if file then file.truth else (s.endReason or "The night is over."), 40, INK, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(LEFT, 66),
		Size = UDim2.fromOffset(W - LEFT * 2, 112),
		TextWrapped = true,
		TextXAlignment = CENTER,
	})
	solid(page, INK, at(LEFT, 182, W - LEFT * 2, 1))
	if r and file then
		for i, row in file.rows do
			land(0.2 + i * HALF, ticket(row, i, 194 + (i - 1) * 106), "punch", 1.04)
		end
		Look.text(
			page,
			if file.last and s.leg > #file.rows then "Last stretch, " .. file.last else (s.endReason or ""),
			18,
			GREY,
			at(LEFT + 4, 616, 652, 24, { FontFace = Look.Italic, TextTruncate = Enum.TextTruncate.AtEnd })
		)
		photograph(file, s.crew)
		score(r, (Bus.prof and Bus.prof.voyages or 1) <= 1)
		pay(r)
		Sounds.solved(SOLVED, r.won == true or won)
	end
	-- beat three: one button, a train with people you now know
	again =
		Look.sign(page, "signRed", "Same crew, next train", "three-people", P.Cream, at(RIGHT - 4, 590, 372, 84), ride)
	Look.key(again, "E", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0) })
	local words = (again :: any).Row.Words :: TextLabel
	words.TextSize = 27
	clock = Look.text(page, "", 19, GREY, at(RIGHT, 678, 364, 28, { FontFace = Look.Bold, TextXAlignment = CENTER }))
end

function Gazette.init()
	Sheet.new({
		name = "Gazette",
		plate = "news",
		w = W,
		h = H,
		tilt = -5,
		sound = "page",
		build = build,
		refresh = draw,
		closed = Sounds.unsolved,
	})
	UserInputService.InputBegan:Connect(function(i, used)
		local k = i.KeyCode
		if
			not used
			and Bus.open == "Gazette"
			and (k == Enum.KeyCode.E or k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA)
		then
			ride()
		end
	end)
end
local said = ""
function Gazette.step()
	local s = Bus.snap
	if Bus.open ~= "Gazette" or not clock or not again or not s then
		return
	end
	local a = s.again
	local mine = s.phase == "Ended" and a ~= nil and a.mine
	local text = if mine
		then `Waiting for {a.waiting} more`
		elseif s.phase == "Ended" and s.phaseLeft then "Or meet strangers in " .. Look.clock(
			s.phaseLeft - Bus.age()
		)
		else "The train is at the platform"
	if text ~= said then
		said = text;
		(clock :: TextLabel).Text = text
		local words = (again :: any).Row.Words :: TextLabel
		words.Text = if mine
			then "Seats kept"
			elseif s.phase == "Ended" then "Same crew, next train"
			else "Back to the platform"
	end
end

return Gazette
