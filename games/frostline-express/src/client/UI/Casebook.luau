--!strict
-- Casebook: a leather notebook. Passengers on the left page, evidence pinned on the right. Pick a name and the
-- evidence that fits them lights up.
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Hud = require(script.Parent.Hud)
local Sheet = require(script.Parent.Sheet)
local Notebook = require(script.Parent.Notebook)
local P = Look.P

local Casebook = {}
Casebook.seen = 0

local RED = Color3.fromRGB(176, 42, 44)
local FADED = Color3.fromRGB(124, 96, 74)
type Row =
	{ b: TextButton, mark: Frame, note: TextLabel, count: Frame, countText: TextLabel, stamp: TextLabel, id: any }
local rows: { Row } = {}
local picked: any = nil
local evidence: ScrollingFrame
local empty: Frame
local verdict: TextLabel
local accuse: TextButton
local special: TextButton
local shown = ""

function Casebook.fits(clue: any, c: any): boolean
	local t = string.lower(clue.text)
	return (clue.kind == "Tread" and string.find(t, string.lower(c.tread or "?"), 1, true) ~= nil)
		or (clue.kind == "Fibre" and string.find(t, string.lower(c.coat or "?"), 1, true) ~= nil)
end
function Casebook.count(c: any): number
	local n = 0
	for _, clue in Bus.snap.clues do
		if Casebook.fits(clue, c) then
			n += 1
		end
	end
	return n
end
-- which clue points at this passenger, in words
function Casebook.why(c: any): string
	local coat, boots = false, false
	for _, clue in Bus.snap.clues do
		if Casebook.fits(clue, c) then
			coat = coat or clue.kind == "Fibre"
			boots = boots or clue.kind == "Tread"
		end
	end
	local tread = string.lower(c.tread or "")
	return if coat and boots
		then `{c.coat} fibre, {tread} print fit`
		elseif coat then `{c.coat} fibre fits`
		else `{c.tread} print fits`
end
function Casebook.coat(c: any): Color3
	local rgb = (Config :: any).CoatRGB[c.coatId]
	return if rgb then Color3.new(rgb[1], rgb[2], rgb[3]) else P.Velvet
end

local function solid(parent: Instance, color: Color3, props: Look.Props): Frame
	local f = Look.frame(parent, props)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	return f
end
Casebook.solid = solid

local refresh: () -> ()
local turn: (number) -> ()
local tab = 1
local function build(s: Sheet.Sheet)
	local body = s.body
	for i, x in { 24, 566 } do
		local page = Look.plate(body, "page", { Position = UDim2.fromOffset(x, 22), Size = UDim2.fromOffset(530, 616) })
		local fold = solid(page, Color3.fromRGB(96, 60, 40), {
			Size = UDim2.new(0, 46, 1, -12),
			Position = if i == 1 then UDim2.new(1, -46, 0, 6) else UDim2.fromOffset(0, 6),
		})
		local g = Look.fade(fold, Color3.new(1, 1, 1), Color3.new(1, 1, 1), if i == 1 then 0 else 180)
		g.Transparency = NumberSequence.new(1, 0.62)
	end
	local train = Look.frame(body, { Size = UDim2.fromScale(1, 1) })
	Look.text(
		train,
		"Passengers",
		36,
		P.Ink,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(56, 38), Size = UDim2.fromOffset(300, 44) }
	)
	Look.text(
		train,
		"Evidence",
		36,
		P.Ink,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(610, 38), Size = UDim2.fromOffset(300, 44) }
	)
	solid(train, FADED, { Position = UDim2.fromOffset(56, 84), Size = UDim2.fromOffset(460, 2) })
	solid(train, FADED, { Position = UDim2.fromOffset(610, 84), Size = UDim2.fromOffset(450, 2) })
	evidence = Look.scroll(train, { Position = UDim2.fromOffset(600, 96), Size = UDim2.fromOffset(474, 424) })
	Look.list(evidence, 10)
	empty = Look.frame(train, { Position = UDim2.fromOffset(640, 190), Size = UDim2.fromOffset(390, 220) })
	Look.icon(
		empty,
		"magnifying-glass",
		84,
		Color3.fromRGB(196, 164, 122),
		{ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0) }
	)
	Look.text(empty, "Nothing pinned yet", 25, FADED, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(0, 100),
		Size = UDim2.new(1, 0, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Look.text(
		empty,
		"A saboteur leaves boot prints and coat threads. Look for the glow on the floor after something breaks.",
		19,
		FADED,
		{
			Position = UDim2.fromOffset(0, 138),
			Size = UDim2.new(1, 0, 0, 72),
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Center,
		}
	)
	verdict = Look.text(
		train,
		"",
		19,
		P.Ink,
		{ FontFace = Look.Italic, Position = UDim2.fromOffset(612, 526), Size = UDim2.fromOffset(450, 30) }
	)
	accuse = Look.sign(
		train,
		"signRed",
		"Voice suspicion",
		"megaphone",
		P.Cream,
		{ Position = UDim2.fromOffset(608, 560), Size = UDim2.fromOffset(220, 58) },
		function()
			if picked then
				Bus.act("Ping", "Suspect", picked)
				Sfx.play("stamp")
				Bus.close("Manifest")
			end
		end
	)
	special = Look.sign(
		train,
		"sign",
		"Track",
		"star",
		P.Cream,
		{ Position = UDim2.fromOffset(842, 560), Size = UDim2.fromOffset(220, 58) },
		function()
			if picked then
				Bus.act("Ability", picked)
				Bus.close("Manifest")
			end
		end
	)
	local regularsBuilt = false
	-- two ribbons at the head of the book
	local ribbons: { TextButton } = {}
	function turn(to: number)
		tab = to
		train.Visible = to == 1
		if to == 2 and not regularsBuilt then
			regularsBuilt = true
			Notebook.build(body)
		end
		Notebook.show(to == 2)
		for i, r in ribbons do
			Motion.spring(r, { Position = UDim2.fromOffset(60 + (i - 1) * 224, if i == to then -44 else -30) }, 4, 0.7)
		end
	end
	for i, t in { { "This train", "fingerprint", "signRed" }, { "The regulars", "three-people", "sign" } } do
		ribbons[i] = Look.sign(body, t[3], t[1], t[2], P.Cream, {
			Position = UDim2.fromOffset(60 + (i - 1) * 224, -30),
			Size = UDim2.fromOffset(212, 60),
			ZIndex = 0,
		}, function()
			Sfx.play("page")
			turn(i)
		end)
	end
	turn(1)
	refresh()
end

local function makeRows(parent: Instance, crew: { any })
	for _, r in rows do
		r.b:Destroy()
	end
	table.clear(rows)
	for i, c in crew do
		local b = Look.button(
			parent,
			nil,
			{ Position = UDim2.fromOffset(46, 92 + (i - 1) * 66), Size = UDim2.fromOffset(486, 62) },
			function()
				picked = c.id
				Sfx.play("page")
				refresh()
			end
		)
		local mark = Look.frame(b, { Size = UDim2.fromScale(1, 1), Visible = false })
		Look.dress(mark, "tag")
		local face = solid(
			b,
			Casebook.coat(c):Lerp(P.Ink, 0.45),
			{ Position = UDim2.fromOffset(30, 5), Size = UDim2.fromOffset(50, 52), ClipsDescendants = true }
		)
		Look.round(face, 5)
		Look.line(face, P.Ink, 2)
		task.defer(Hud.portrait, face, c, 2)
		local mine = Bus.snap.me and c.id == Bus.snap.me.id
		Look.text(
			b,
			c.name .. (if mine then ", you" elseif c.role then `, {string.lower(c.role)}` else ""),
			22,
			P.Ink,
			{ FontFace = Look.Bold, Position = UDim2.fromOffset(94, 7), Size = UDim2.fromOffset(250, 26) }
		)
		local dot = solid(b, Casebook.coat(c), { Position = UDim2.fromOffset(95, 38), Size = UDim2.fromOffset(13, 13) })
		Look.round(dot)
		Look.line(dot, P.Ink, 1.5)
		local note =
			Look.text(b, "", 19, FADED, { Position = UDim2.fromOffset(114, 33), Size = UDim2.fromOffset(250, 22) })
		local stamp = Look.text(b, "", 20, RED, {
			FontFace = Look.Bold,
			Position = UDim2.fromOffset(352, 3),
			Size = UDim2.fromOffset(116, 28),
			Rotation = -4,
			TextXAlignment = Enum.TextXAlignment.Center,
			Visible = false,
		})
		Look.line(stamp, RED, 2)
		Look.round(stamp, 5)
		local count = Look.frame(b, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -22, 0.5, 0),
			Size = UDim2.fromOffset(40, 40),
			Visible = false,
		})
		Look.picture(count, "seal", { Size = UDim2.fromScale(1, 1) })
		local countText = Look.text(
			count,
			"",
			20,
			P.Cream,
			{ FontFace = Look.Bold, Size = UDim2.fromScale(1, 0.96), TextXAlignment = Enum.TextXAlignment.Center }
		)
		rows[i] = { b = b, mark = mark, note = note, count = count, countText = countText, stamp = stamp, id = c.id }
	end
end

function refresh()
	local s = Bus.snap
	if not s or not evidence then
		return
	end
	local key = ""
	for _, c in s.crew do
		key ..= tostring(c.id) .. ","
	end
	if key ~= shown then
		shown = key
		makeRows(evidence.Parent :: Frame, s.crew)
	end
	local who: any = picked and Bus.crew(picked)
	for i, r in rows do
		local c = Bus.crew(r.id)
		if c then
			r.mark.Visible = picked == r.id
			r.note.Text = (Notebook.tonight(c)) or `{c.coat} coat, {string.lower(c.tread or "")} boots`
			local n = Casebook.count(c)
			r.stamp.Visible = c.status ~= "Active" or c.mutineer == true
			r.stamp.Text = if c.mutineer then "MUTINEER" elseif c.status == "Brig" then "IN BRIG" else "FROZEN"
			r.count.Visible = n > 0 and not r.stamp.Visible
			r.countText.Text = tostring(n)
		end
		local _ = i
	end
	for _, d in evidence:GetChildren() do
		if d:IsA("Frame") then
			d:Destroy()
		end
	end
	empty.Visible = #s.clues == 0
	for i = #s.clues, 1, -1 do
		local clue = s.clues[i]
		local hit = who ~= nil and Casebook.fits(clue, who)
		local card = Look.plate(evidence, "slip", { LayoutOrder = #s.clues - i, Size = UDim2.fromOffset(450, 76) })
		local badge = solid(
			card,
			if hit then RED else P.Lacquer,
			{ Position = UDim2.fromOffset(16, 15), Size = UDim2.fromOffset(46, 46) }
		)
		Look.round(badge)
		Look.line(badge, P.Ink, 2)
		Look.icon(
			badge,
			if clue.kind == "Tread" then "shoe-left" elseif clue.kind == "Fibre" then "jacket" else "fingerprint",
			28,
			P.Cream,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }
		)
		Look.text(card, (string.gsub(clue.text, "^%l", string.upper)), 20, P.Ink, {
			FontFace = Look.Bold,
			Position = UDim2.fromOffset(76, 6),
			Size = UDim2.fromOffset(if hit then 270 else 356, 62),
			TextWrapped = true,
		})
		if hit then
			local fit = Look.text(card, "FITS", 20, RED, {
				FontFace = Look.Bold,
				Position = UDim2.fromOffset(362, 22),
				Size = UDim2.fromOffset(68, 30),
				Rotation = -8,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			Look.line(fit, RED, 2)
			Look.round(fit, 5)
			Motion.pop(fit, 0.5)
		end
	end
	local role = s.me and s.me.role
	local aimed = role == "Doctor" or role == "Hunter"
	special.Visible = aimed and s.me.status == "Active"
	local words = special:FindFirstChild("Words", true) :: TextLabel?
	if words then
		words.Text = tostring(s.me and s.me.roleAbility)
	end
	accuse.Visible = who ~= nil and s.me ~= nil and picked ~= s.me.id
	if not accuse.Visible then
		special.Visible = false
	end
	if who then
		local n = Casebook.count(who)
		verdict.Text = if n == 0
			then `Nothing points to {who.name}.`
			elseif n == 1 then `One clue fits {who.name}. It could be chance.`
			else `{n} clues fit {who.name}.`
	else
		verdict.Text = if #s.clues > 0 then "Pick a passenger to compare." else ""
	end
end

function Casebook.init()
	Sheet.new({
		name = "Manifest",
		plate = "leather",
		w = 1120,
		h = 660,
		head = 44,
		key = "M",
		build = build,
		refresh = function()
			Casebook.seen = if Bus.snap then #Bus.snap.clues else 0
			refresh()
			-- waiting at the depot there is no case yet, so the book opens at the people
			turn(if Bus.snap and Bus.snap.phase == "Depot" then 2 else 1)
		end,
	})
end
local last = -1
function Casebook.snapshot(s: any)
	if Bus.open == "Manifest" and tab == 2 then
		Notebook.refresh()
	end
	if Bus.open == "Manifest" and #s.clues ~= last then
		last = #s.clues
		Casebook.seen = last
		refresh()
	end
end

return Casebook
