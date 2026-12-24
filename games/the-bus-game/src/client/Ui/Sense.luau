--!strict
--[[ Sense: the quiet help. Everything here goes away by itself.
  Sense.build(parent)
  Sense.guide(state, plan, user)     the next step: one cloth label at the upper right, an arrow at the edge of the picture
  Sense.urgent(list)                 at most three with a ring that runs out, below it
  Sense.why(by, id)                  beside your sleeve: why a button went out or came back
  Sense.purse(coins?)                what you have, only at Lou's
  Sense.note(parent, at, id) -> Part masking tape with handwriting, stuck on something
  Sense.step(dt, camera, busy)       busy: something large is on the screen ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Words = require(ReplicatedStorage.Shared.Words)
local Goods = require(script.Parent.Goods)
local Guide = require(script.Parent.Guide)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Ring = require(script.Parent.Ring)
local Set = require(script.Parent.Set)
local Talk = require(script.Parent.Talk)

local Sense = {}
local root: Instance
local CREAM = Color3.fromHex("FFF1D2")

-- a strip of felt with a word. pic: a small sign at its left end
type Label =
	{ frame: Frame, cloth: ImageLabel, text: TextLabel, k: Move.Spring, turn: Move.Spring, w: number, h: number }
local function label(cloth: string, size: number): Label
	local f = Set.frame(root, "Label", 200, 64, -900, -900, 4)
	Move.scale(f, 1)
	local c = Set.nine(f, cloth, 100, 32, 200, 64, 24, 1)
	local t = Set.text(f, "", size, CREAM, 100, 30, 160, 40, { z = 3, scaled = false })
	return {
		frame = f,
		cloth = c,
		text = t,
		k = Move.spring(0, 13, 0.55),
		turn = Move.spring(0, 7, 0.25),
		w = 200,
		h = 64,
	}
end
local function write(l: Label, cloth: string?, line: string, before: number)
	if cloth then
		Goods.show(l.cloth, cloth)
	end
	l.text.Text = line
	local wide = math.max(l.text.TextBounds.X, (utf8.len(line) or #line) * l.text.TextSize * 0.4) + 56 + before
	l.w = wide
	l.frame.Size = UDim2.fromOffset(wide, l.h)
	l.cloth.Size = UDim2.fromOffset(wide, l.h)
	l.cloth.Position = UDim2.fromOffset(wide / 2, l.h / 2)
	l.text.Position = UDim2.fromOffset(wide / 2 + before / 2, l.h / 2 - 2)
	l.text.Size = UDim2.fromOffset(wide - before - 20, 40)
end
local function place(l: Label, x: number, y: number, f: number, dt: number)
	local k = l.k:step(dt)
	l.frame.Visible = k > 0.01
	local s = l.frame:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = f
	end
	l.frame.Position = UDim2.fromOffset(x, y)
	l.frame.Rotation = l.turn:step(dt)
end

local guide: Label
local arrow: Frame
local arrowSize: UIScale
local shown: string? = nil
local where: Vector3? = nil
local seen: { [string]: number } = {}
local held = 0
local NONE: { [string]: number } = {}
local open: string?, openSince = nil, 0 -- the step that waits, learned or not
local PATIENCE = 25
local topY = Move.spring(0, 15, 0.8)
type Alarm = { l: Label, ring: Ring.Ring, id: string, k: number, y: Move.Spring }
local alarms: { Alarm } = {}
local why: Label
local whyT = 99
local purse: Frame
local purseText: TextLabel
local purseK = Move.spring(0, 10, 0.6)
local coins = 0
local record: Frame
local boxes: { ImageLabel } = {}
local recordK = Move.spring(0, 10, 0.6)
local calls, recordTill, recordStays = 0, 0, false

function Sense.build(parent: Instance)
	root = parent
	guide = label("label_job", 30)
	why = label("label_bad", 26)
	for i = 1, 3 do
		local l = label("label_bad", 26)
		local r = Ring.new(l.frame, 4)
		r.frame.Size = UDim2.fromOffset(46, 46)
		r.frame.Position = UDim2.fromOffset(36, 30)
		alarms[i] = { l = l, ring = r, id = "", k = 0, y = Move.spring(0, 12, 0.7) }
	end
	arrow = Set.frame(parent, "Arrow", 96, 96, 0, 0, 4)
	arrowSize = Move.scale(arrow, 1)
	Set.image(arrow, "arrowedge", 48, 48, 1)
	arrow.Visible = false
	purse = Set.frame(parent, "Purse", 170, 70, 0, 0, 4)
	Move.scale(purse, 1)
	Set.nine(purse, "tin", 92, 36, 150, 56, 18, 1)
	Set.image(purse, "coin", 30, 35, 3, 1.05)
	purseText = Set.text(purse, "0", 34, Look.INK, 104, 33, 90, 40, { z = 3 })
	purse.Visible = false
	-- the calls of parents: five receivers, red for each one that has rung
	record = Set.frame(parent, "Record", 330, 70, 0, 0, 4)
	Move.scale(record, 1)
	Set.nine(record, "tin", 165, 36, 326, 56, 18, 1)
	Set.text(record, Words.get("ui_record"), 24, Look.INK, 76, 34, 124, 40, { z = 3, font = Look.CALM })
	for i = 1, 5 do
		boxes[i] = Set.image(record, "do_phone", 126 + i * 34, 35, 3, 0.34)
	end
	record.Visible = false
end
-- n: how many there are now. stays: as long as nobody drives (the workshop); otherwise it shows for some seconds
function Sense.record(n: number, stays: boolean?)
	if n ~= calls then
		calls = n
		recordTill = os.clock() + 7
		recordK.v += 5
	end
	recordStays = stays == true
	for i, b in boxes do
		b.ImageColor3 = if i <= n then Color3.fromHex("D8402E") else Color3.fromHex("8C8272")
		b.ImageTransparency = if i <= n then 0 else 0.55
	end
end

function Sense.guide(state: any, plan: any?, user: number)
	local id, at = Guide.pick(state, plan, user, seen, BusPlan)
	-- learned it once, forgot it since: whoever stands there and does not get on is told again
	local waits, waitsAt = Guide.pick(state, plan, user, NONE, BusPlan)
	if waits ~= open then
		open, openSince = waits, os.clock()
	elseif not id and waits and os.clock() - openSince > PATIENCE then
		id, at = waits, waitsAt
	end
	if id ~= shown then
		-- it was done, or something else matters more now. Only what stood there long enough to be read counts
		if shown and held > 1.5 then
			seen[shown] = (seen[shown] or 0) + 1
		end
		held = 0
		shown = id
		if id then
			write(guide, nil, Words.get(id), 0)
			guide.turn.v += 60
			Move.sound("signs_guide", 0.5)
		end
	end
	where = at
	guide.k.to = if id then 1 else 0
end
-- not now. It does not count as learned
function Sense.hush()
	shown = nil
	guide.k.to = 0
end
function Sense.urgent(state: any, now: number, user: number, loose: boolean?)
	local list = Guide.urgent(state, now, BusPlan, user, loose)
	for i, a in alarms do
		local x = list[i]
		if x then
			if a.id ~= x.id or a.l.k.to == 0 then
				a.id = x.id
				write(a.l, nil, Words.get(x.id), 34)
				a.l.turn.v += 50
				Move.sound("signs_urgent", 0.6)
			end
			a.ring.set(x.k)
			a.l.k.to = 1
		else
			a.l.k.to = 0
		end
	end
end
local WHY = {
	danger = "why_danger",
	dark = "why_dark",
	wrong = "why_wrong_grab",
	sad = "why_sad_kids",
	storm = "why_storm",
	mug = "why_cocoa",
	kid = "why_kid",
	friend = "why_friend",
	calm = "why_calm",
	box = "why_box",
	song = "why_song",
} :: { [string]: string }
function Sense.why(by: number, id: string)
	local line = Words.get(WHY[id] or ("why_" .. id))
	if line == "" then
		return
	end
	write(why, if by < 0 then "label_bad" else "label_good", line, 0)
	why.k.x, why.k.v = 0, 0
	why.k.to = 1
	why.turn.v += if by < 0 then -90 else 60
	whyT = 0
end
function Sense.purse(n: number?)
	purseK.to = if n then 1 else 0
	if n and n ~= coins then
		if purseK.x > 0.5 then
			Move.sound("signs_coin", 0.5)
			purseK.v += 5
		end
		coins = n
	end
	purseText.Text = tostring(coins)
end

function Sense.note(parent: Instance, at: CFrame, id: string): Part
	local line = Words.get(id)
	local n = utf8.len(line) or #line
	local wide = math.clamp(n * 0.105 + 0.35, 1.2, 3)
	local p = Instance.new("Part")
	p.Name = "Note"
	p.Size = Vector3.new(wide, 0.46, 0.012)
	p.CFrame = at
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.CanvasSize = Vector2.new(wide * 140, 0.46 * 140)
	g.LightInfluence = 0.8
	g.MaxDistance = 26
	g.Parent = p
	Set.nine(g, "mask", wide * 70, 34, wide * 140, 62, 20, 1)
	Set.text(g, line, 38, Color3.fromHex("2B2440"), wide * 70, 31, wide * 140 - 34, 44, { font = Look.HAND, z = 2 })
	p.Parent = parent
	return p
end

function Sense.step(dt: number, cam: Camera, busy: boolean)
	local v = cam.ViewportSize
	local small = Set.small()
	local f = if small then math.max(Move.fitted, 0.62) else Move.fitted
	held += dt
	-- the radio hangs up there too: make room
	topY.to = math.max((if small then 34 else 46) * f, Talk.space() + 36 * f)
	if guide.k.x < 0.05 and guide.k.to < 0.5 then
		topY.x = topY.to
	end
	local top = topY:step(dt)
	local off = if busy then 0 else 1
	if busy then
		guide.k.to = 0
		for _, a in alarms do
			a.l.k.to = 0
		end
	end
	local gx = v.X - 26 * f - guide.w * f / 2 + (1 - guide.k.x) * (guide.w + 60) * f
	place(guide, gx, top, f, dt)
	local y = top + (if guide.k.to > 0 then 70 * f else 0)
	for _, a in alarms do
		a.y.to = y
		if a.l.k.x < 0.05 then
			a.y.x = y
		end
		place(a.l, v.X - 26 * f - a.l.w * f / 2 + (1 - a.l.k.x) * (a.l.w + 60) * f, a.y:step(dt), f, dt)
		if a.l.k.to > 0 then
			y += 66 * f
		end
	end
	-- beside the sleeve: it swings in from below and drops again
	whyT += dt
	if whyT > 2.2 then
		why.k.to = 0
	end
	place(why, v.X * 0.31, v.Y - (74 - (1 - why.k.x) * 170) * f, f, dt)
	-- coins
	local pk = purseK:step(dt) * off
	purse.Visible = pk > 0.01
	local ps = purse:FindFirstChildOfClass("UIScale")
	if ps then
		ps.Scale = f
	end
	purse.Position = UDim2.fromOffset(v.X - 110 * f, v.Y - (54 - (1 - pk) * 130) * f)
	recordK.to = if recordStays and calls > 0 or os.clock() < recordTill then 1 else 0
	local rk = recordK:step(dt) * off
	record.Visible = rk > 0.01
	local rs = record:FindFirstChildOfClass("UIScale")
	if rs then
		rs.Scale = f
	end
	record.Position = UDim2.fromOffset(v.X - 190 * f, v.Y - (54 + pk * 66 - (1 - rk) * 200) * f)
	-- the arrow, only when the thing is out of the picture
	local at = where
	local on = false
	if at and guide.k.to > 0 and held > 0.8 then
		local p = cam:WorldToViewportPoint(at)
		local out = p.Z < 0 or p.X < 40 or p.X > v.X - 40 or p.Y < 20 or p.Y > v.Y - 20
		if out then
			on = true
			local r = cam.CFrame:PointToObjectSpace(at)
			local a = math.atan2(-r.Y * 0.4, r.X)
			local x, yy = math.cos(a), math.sin(a)
			local k = math.min(
				(v.X / 2 - 70 * f) / math.max(math.abs(x), 0.001),
				(v.Y / 2 - 90 * f) / math.max(math.abs(yy), 0.001)
			)
			local push = if Move.calm() then 0 else math.sin(os.clock() * 5) * 7 * f
			arrow.Position = UDim2.fromOffset(v.X / 2 + x * (k + push), v.Y / 2 + yy * (k + push))
			arrow.Rotation = math.deg(a)
			arrowSize.Scale = f
		end
	end
	arrow.Visible = on
end
function Sense.clear()
	shown = nil
	guide.k.to = 0
	for _, a in alarms do
		a.l.k.to = 0
	end
end

return Sense
