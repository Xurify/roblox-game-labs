--!strict
-- Vote: the crew's cork board in the dining car. Portraits are pinned up; every vote lands as a wax seal.
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Hud = require(script.Parent.Hud)
local Sheet = require(script.Parent.Sheet)
local Flaps = require(script.Parent.Flaps)
local Casebook = require(script.Parent.Casebook)
local Notebook = require(script.Parent.Notebook)
local P = Look.P

local Vote = {}
local RED = Color3.fromRGB(176, 42, 44)
type Card = { b: TextButton, seals: Frame, n: number, stamp: TextLabel, note: TextLabel, id: any, tilt: number }
local cards: { Card } = {}
local timer: Flaps.Row? = nil
local skip: TextButton
local skipSeals: Frame
local skipCount = -1
local lead: TextLabel
local grid: Frame

local function seals(holder: Frame, n: number)
	for _, d in holder:GetChildren() do
		if d:IsA("ImageLabel") then
			d:Destroy()
		end
	end
	for i = 1, n do
		local s = Look.picture(
			holder,
			"seal",
			{ LayoutOrder = i, Size = UDim2.fromOffset(38, 38), Rotation = i * 47 % 60 - 30 }
		)
		if i == n then
			Motion.pop(s, 0.9)
		end
	end
end

local function build(s: Sheet.Sheet)
	local frame = Look.frame(s.body, { Size = UDim2.fromScale(1, 1) })
	Look.dress(frame, "wood")
	local cork = Look.picture(s.body, "cork", { Position = UDim2.fromOffset(22, 22), Size = UDim2.new(1, -44, 1, -44) })
	Look.round(cork, 8)
	local sign = Look.plate(s.body, "signRed", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, -60, 0, -26),
		Size = UDim2.fromOffset(620, 84),
		ZIndex = 5,
	})
	Look.text(sign, "Who sabotaged the train?", 36, P.Cream, {
		FontFace = Look.Display,
		Size = UDim2.new(1, 0, 1, -4),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 6,
	})
	local box = Look.plate(
		s.body,
		"slot",
		{ Position = UDim2.new(1, -216, 0, -18), Size = UDim2.fromOffset(150, 72), ZIndex = 5 }
	)
	timer = Flaps.row(box, 4, 30, 52, P.Amber, { Position = UDim2.fromOffset(13, 10), ZIndex = 6 })
	lead = Look.text(s.body, "", 21, P.Cream, {
		FontFace = Look.Bold,
		Position = UDim2.new(0, 50, 1, -76),
		Size = UDim2.fromOffset(620, 44),
		TextWrapped = true,
	})
	Look.ink(lead, P.Ink, 2)
	grid = Look.frame(s.body, { Position = UDim2.fromOffset(42, 74), Size = UDim2.fromOffset(1036, 500) })
	skip = Look.button(
		s.body,
		"slip",
		{ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -40, 1, -26), Size = UDim2.fromOffset(330, 60) },
		function()
			Bus.act("Vote", "skip")
			Sfx.play("stamp")
		end
	)
	Look.text(
		skip,
		"Not enough proof. Skip.",
		21,
		P.Ink,
		{ FontFace = Look.Bold, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -30, 1, 0) }
	)
	skipSeals = Look.frame(
		skip,
		{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0, 4), Size = UDim2.fromOffset(160, 40) }
	)
	local l = Look.list(skipSeals, -14, true)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Right
end

local function deal()
	for _, c in cards do
		c.b:Destroy()
	end
	table.clear(cards)
	skipCount = -1
	local s = Bus.snap
	local across = 4
	for i, c in s.crew do
		local col, row = (i - 1) % across, (i - 1) // across
		local tilt = ((i * 37) % 7) - 3
		local b = Look.button(grid, "card", {
			Position = UDim2.fromOffset(col * 260 + 10, row * 250 + 6),
			Size = UDim2.fromOffset(236, 236),
			Rotation = tilt,
		}, function()
			local now = Bus.crew(c.id)
			if now and now.status == "Active" and Bus.snap.me and Bus.snap.me.status == "Active" then
				Bus.act("Vote", c.id)
				Sfx.play("stamp")
				Motion.shake(0.08)
			elseif now and now.status == "Active" then
				Bus.act("Lamp", c.id) -- left behind: point at them instead
				Sfx.play("bell")
			else
				Sfx.play("error")
			end
		end)
		local face = Casebook.solid(
			b,
			Casebook.coat(c):Lerp(P.Ink, 0.35),
			{ Position = UDim2.fromOffset(14, 14), Size = UDim2.new(1, -28, 0, 110), ClipsDescendants = true }
		)
		Look.round(face, 3)
		Look.fade(face, Color3.new(1, 1, 1), Color3.fromRGB(110, 110, 130))
		-- one toy a time: seven portraits in a single frame made the hearing stutter
		task.delay(i * 0.05, function()
			if face:IsDescendantOf(game) then
				Hud.portrait(face, c, 2, 18 - (i % 3) * 18)
			end
		end)
		Look.text(
			b,
			c.name,
			23,
			P.Ink,
			{ FontFace = Look.Display, Position = UDim2.fromOffset(16, 126), Size = UDim2.new(1, -32, 0, 30) }
		)
		local note = Look.text(
			b,
			`{c.coat} coat, {string.lower(c.tread or "")} boots`,
			19,
			Color3.fromRGB(110, 82, 62),
			{ Position = UDim2.fromOffset(16, 154), Size = UDim2.new(1, -28, 0, 24) }
		)
		-- what your own notebook says about them tonight
		local habit, times = Notebook.tonight(c)
		if habit then
			Look.icon(b, "eye", 24, if times > 1 then RED else P.Ink, { Position = UDim2.fromOffset(15, 182) })
			Look.text(b, habit, 19, if times > 1 then RED else P.Ink, {
				FontFace = Look.Bold,
				Position = UDim2.fromOffset(44, 177),
				Size = UDim2.new(1, -56, 0, 46),
				TextWrapped = true,
				TextYAlignment = Enum.TextYAlignment.Top,
				LineHeight = 0.95,
			})
		end
		local pin = Casebook.solid(b, P.Red, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 5),
			Size = UDim2.fromOffset(20, 20),
			ZIndex = 4,
		})
		Look.round(pin)
		Look.fade(pin, Color3.fromRGB(255, 220, 210), Color3.fromRGB(170, 120, 120), 45)
		Look.line(pin, P.VelvetDark, 1.5)
		local stamp = Look.text(b, "", 25, RED, {
			FontFace = Look.Bold,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(118, 70),
			Size = UDim2.fromOffset(176, 44),
			Rotation = -12,
			TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false,
			ZIndex = 5,
			BackgroundColor3 = P.Cream,
			BackgroundTransparency = 0.12,
		})
		Look.line(stamp, RED, 3)
		Look.round(stamp, 6)
		local row2 = Look.frame(b, { Position = UDim2.fromOffset(8, 90), Size = UDim2.fromOffset(222, 40), ZIndex = 6 })
		local l = Look.list(row2, -12, true)
		l.HorizontalAlignment = Enum.HorizontalAlignment.Right
		cards[i] = { b = b, seals = row2, n = -1, stamp = stamp, note = note, id = c.id, tilt = tilt }
		b.Position += UDim2.fromOffset(0, 500)
		task.delay(0.15 + i * 0.05, function()
			Motion.spring(b, { Position = UDim2.fromOffset(col * 260 + 10, row * 250 + 6) }, 4, 0.7)
			Sfx.play("slip")
		end)
	end
end

local function update()
	local s = Bus.snap
	if not s or not grid then
		return
	end
	local mine = s.myVote
	for _, card in cards do
		local c = Bus.crew(card.id)
		if c then
			local n = c.votes or 0
			if n ~= card.n then
				if n > math.max(card.n, 0) then
					Sfx.play("stamp", { vol = 0.6 })
				end
				card.n = n
				seals(card.seals, n)
			end
			local out = c.status ~= "Active"
			local text = if out
				then (if c.status == "Brig" then "IN BRIG" else "FROZEN")
				elseif mine == c.id then "YOUR VOTE"
				else ""
			if card.stamp.Text ~= text then
				card.stamp.Text = text
				card.stamp.Visible = text ~= ""
				if text ~= "" then
					Motion.pop(card.stamp, 1)
				end
			end
			local proof = Casebook.count(c)
			if proof > 0 then
				card.note.Text = Casebook.why(c)
				card.note.TextColor3 = RED
				card.note.FontFace = Look.Bold
			end
		end
	end
	if (s.skipVotes or 0) ~= skipCount then
		skipCount = s.skipVotes or 0
		seals(skipSeals, skipCount)
	end
	skip.Visible = not s.me or s.me.status == "Active"
	lead.Text = if s.me and s.me.status ~= "Active"
		then "You lost your vote, not your lamp. Tap a portrait to hang it."
		elseif mine then "Vote sealed. You can still change it."
		else "Tap a portrait to seal your vote."
end

function Vote.init()
	Sheet.new({
		name = "Vote",
		w = 1120,
		h = 660,
		sticky = true,
		sound = "knock",
		tilt = 2,
		build = build,
		refresh = function()
			deal()
			update()
		end,
	})
end
function Vote.snapshot(s: any)
	if s.phase == "Hearing" then
		if Bus.open ~= "Vote" then
			Bus.show("Vote")
		end
		update()
	elseif Bus.open == "Vote" then
		Bus.close("Vote")
	end
end
function Vote.step()
	local s = Bus.snap
	if Bus.open == "Vote" and timer and s and s.phaseLeft then
		local left = s.phaseLeft - Bus.age()
		timer.set(Look.clock(left), true)
		timer.color(if left < 6 then P.Flame else P.Amber)
		if left < 6 and left > 0 then
			Sfx.play("tick")
		end
	end
end

return Vote
