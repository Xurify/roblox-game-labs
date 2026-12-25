--!strict
--[[ Card: the bus card of a kid. On a fake one the photograph is alive: the real kid reaches out of the picture and waves.
  Card.model(card, trip) -> Model    1.6 x 1 studs, foot of the pivot in the middle, front = LookVector
  Card.build(parent)                 where the large one lives
  Card.read(card?, trip)             the large one while you look at somebody
  Card.step(dt)
card = TripTypes.Card. A line that is nonsense stands in the field it belongs to (docs/copy.md, "Mistakes on fake bus cards"). ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Town = require(ReplicatedStorage.Shared.Town)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local Words = require(ReplicatedStorage.Shared.Words)
local Faces = require(script.Parent.Faces)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Portrait = require(script.Parent.Portrait)
local Set = require(script.Parent.Set)

local Card = {}
Card.plan = nil :: any -- the plan knows how each kid looks today
type Card = TripTypes.Card
type Live = {
	kid: Frame,
	hand: Frame,
	every: number,
	t: number,
	root: Instance,
	home: UDim2,
	base: UDim2,
	real: Portrait.Shown,
	waved: boolean,
	owed: number,
}
local live: { Live } = {}
-- which field a nonsense line belongs to
local FIELD = {
	a_crd_01 = "name",
	a_crd_02 = "home",
	a_crd_03 = "stop",
	a_crd_04 = "kind",
	a_crd_05 = "trip",
	a_crd_06 = "sign",
} :: { [string]: string }

local function wave(l: Live)
	local t = l.t
	if l.real.ready() then
		-- the real one: it waves in the picture
		l.hand.Visible = false
		if not l.waved then
			l.waved = true
			l.real.wave()
		end
		return
	end
	-- up, three times to and fro, down again
	local up = math.clamp(t / 0.16, 0, 1) * math.clamp((1.15 - t) / 0.2, 0, 1)
	up = up * up * (3 - 2 * up)
	l.hand.Visible = up > 0.01
	l.hand.Position = l.home + UDim2.fromOffset(0, 46 * (1 - up))
	l.hand.Rotation = 14 + math.sin(t * 17) * 24 * up
	l.kid.Position = l.base + UDim2.fromOffset(math.sin(t * 17) * 1.6 * up, -5 * up)
	l.kid.Rotation = math.sin(t * 17 + 0.6) * 3.4 * up
end

-- the photograph, 164 x 190
local function photo(parent: Instance, card: Card, x: number, y: number, k: number, z: number): Frame
	local f = Set.frame(parent, "Photo", 164, 190, x, y, z)
	Move.scale(f, k)
	Set.image(f, "snap", 82, 95, 1)
	local kid = Set.kid(f, card.kid, 80, 105, 116, { z = 2, today = true })
	local real = Portrait.put(
		f,
		Portrait.look(Card.plan, card.kid),
		80,
		90,
		124,
		144,
		{ z = 2, painted = kid, near = 1.12, up = 0.16 }
	)
	Set.image(f, "snapglass", 82, 95, 3)
	if card.alive then
		local info = Town.KIDS[card.kid]
		local is = Town.kind(card.kid)
		local kind = if info and is and Faces.draw[is] then is else "hare"
		-- in front of the glass: it reaches out of the picture. Turns around the wrist
		local hand = Set.frame(f, "Hand", 56, 116, 134, 146, 4)
		Set.image(hand, "hand_" .. kind, 28, 29, 1, 1.12)
		hand.Visible = false
		table.insert(live, {
			kid = kid,
			hand = hand,
			every = math.max(1.4, card.alive),
			t = 0.4 - math.random() * 0.5,
			root = parent,
			home = hand.Position,
			base = kid.Position,
			real = real,
			waved = false,
			owed = 0,
		})
	end
	return f
end

-- everything on it, 344 x 224. far: for somebody who stands there and holds it: fewer and larger things
local function fill(f: Frame, card: Card, trip: number, far: boolean)
	local info = Town.KIDS[card.kid] or { kind = "hare", home = "lantern" }
	if card.home then
		info = { kind = info.kind, home = card.home } -- it lives with friends
	end
	local home = Town.HOMES[info.home]
	local field = FIELD[card.line or ""]
	local line = if card.line then Words.get(card.line) else ""
	local ink, red = Look.INK, Color3.fromHex("B4302A")
	Set.image(f, "buscard", 172, 112, 1)
	Set.image(f, "buscard_edge", 172, 112, 2, 1, Set.colour(info.home))
	local name = if field == "name" then line else Words.get(card.kid)
	if far then
		photo(f, card, 98, 114, 0.98, 4)
		if field and field ~= "name" then
			-- the nonsense is what you should see first
			Set.text(f, line, 33, ink, 246, 160, 138, 78, { z = 3 })
			Set.text(f, name, 44, ink, 222, 46, 90, 50, { z = 3 })
			Set.mark(f, info.home, 291, 48, 54, 4)
		else
			Set.text(f, name, 58, ink, 247, 57, 140, 74, { z = 3 })
			Set.mark(f, info.home, 247, 142, 88, 4)
		end
		return
	end
	photo(f, card, 96, 113, 0.98, 4)
	local grey = Color3.fromHex("8A6A50")
	local function row(id: string, text: string, y: number, size: number, w: number)
		Set.text(f, Words.get(id), 15, grey, 178 + 60, y, 120, 16, { font = Look.CALM, left = true, z = 3 })
		Set.text(f, text, size, ink, 178 + w / 2, y + 7 + size * 0.55, w, size * 1.1, { left = true, z = 3 })
	end
	row("ui_card_name", name, 36, 34, if field == "name" then 136 else 100)
	Set.mark(f, info.home, 299, if field == "name" then 172 else 46, 46, 4)
	local family = if info.home == "lantern" then "plc_03" else info.home
	row("ui_card_home", if field == "home" then line else Words.get(family), 88, 21, 140)
	row(
		"ui_card_stop",
		if field == "stop" then line else Words.get(if home then home.place else "plc_03"),
		129,
		21,
		140
	)
	if field == "kind" then
		row("ui_card_kind", line, 172, 17, 136)
	elseif field == "sign" then
		Set.text(f, line, 17, red, 246, 187, 138, 34, { left = true, z = 3 })
	else
		-- stamped, never quite straight
		local s = Set.text(
			f,
			if field == "trip" then line else Words.get("ui_run_reached", { n = trip }),
			20,
			red,
			if field == "trip" then 236 else 216,
			178,
			if field == "trip" then 100 else 72,
			24,
			{ z = 3 }
		)
		s.Rotation = -4
		s.TextTransparency = 0.12
		local edge = Instance.new("UIStroke")
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Color, edge.Thickness, edge.Transparency = red, 2, 0.25
		edge.Parent = s
	end
end

function Card.model(card: Card, trip: number): Model
	local m = Instance.new("Model")
	m.Name = "BusCard"
	local p = Instance.new("Part")
	p.Name = "Card"
	p.Size = Vector3.new(1.72, 1.12, 0.03)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Name = face.Name
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		g.CanvasSize = Vector2.new(344, 224)
		-- a little light of its own: in the storm you still have to see it
		g.LightInfluence = 0.45
		g.MaxDistance = 90
		g.ClipsDescendants = false
		local f = Set.frame(g, "Card", 344, 224, 172, 112)
		if face == Enum.NormalId.Front then
			fill(f, card, trip, true)
		else
			local info = Town.KIDS[card.kid]
			Set.image(f, "buscard", 172, 112, 1)
			Set.image(f, "buscard_edge", 172, 112, 2, 1, Set.colour(card.home or if info then info.home else nil))
		end
		-- the photograph only shows when the gui hangs in PlayerGui
		local mine = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if face == Enum.NormalId.Front and mine then
			g.Adornee, g.ResetOnSpawn = p, false
			g.Parent = mine
			p.Destroying:Once(function()
				g:Destroy()
			end)
		else
			g.Parent = p
		end
	end
	p.Parent = m
	m.PrimaryPart = p
	return m
end

-- ---------------------------------------------------------------- large
local parent: Instance
local shown: { frame: Frame, size: UIScale, k: Move.Spring, turn: Move.Spring, id: string, going: boolean }? = nil
local old: { typeof(shown) } = {}
function Card.build(p: Instance)
	parent = p
end
function Card.read(card: Card?, trip: number)
	local id = if card then `{card.id} {card.kid} {card.line}` else ""
	local now = shown
	if now and now.id == id then
		return
	end
	if now then
		now.going = true
		now.k.to, now.k.speed, now.k.bounce = 0, 22, 1
		table.insert(old, now)
		shown = nil
		if not card then
			Move.sound("signs_card_away", 0.5)
		end
	end
	if card then
		local f = Set.frame(parent, "ReadCard", 344, 224, 0, 0, 5)
		fill(f, card, trip, false)
		local s = {
			frame = f,
			size = Move.scale(f, 0.01),
			k = Move.spring(0, 15, 0.62),
			turn = Move.spring(-16, 9, 0.42),
			id = id,
			going = false,
		}
		s.k.to = 1
		s.turn.to = 2.5
		shown = s
		Move.sound("signs_card", 0.6)
	end
end
local function place(s: any, dt: number)
	local small = Set.small()
	local f = Set.fit(344, 224, if small then 0.86 else 0) * (if small then 1 else 1.5)
	local k = s.k:step(dt)
	s.size.Scale = math.max(0.01, f)
	-- at the right, so that the one who holds it stays free
	s.frame.Position = UDim2.fromScale(if small then 0.77 else 0.8, (if small then 0.36 else 0.64) + (1 - k) * 0.85)
	s.frame.Rotation = s.turn:step(dt) + (if Move.calm() then 0 else math.sin(os.clock() * 1.1) * 0.7)
end
function Card.step(dt: number)
	if shown then
		place(shown, dt)
	end
	for i = #old, 1, -1 do
		local s = old[i] :: any
		place(s, dt)
		if s.k.x < 0.03 then
			s.frame:Destroy()
			table.remove(old, i)
		end
	end
	for i = #live, 1, -1 do
		local l = live[i]
		if not l.root.Parent then
			table.remove(live, i)
		else
			l.t += dt
			-- the one before my eyes moves with every frame. The small ones in the world: 20 times a second, and only near me
			local gui = l.root:FindFirstAncestorOfClass("SurfaceGui")
			local on = if gui then gui.Adornee else nil
			l.owed += dt
			if not on then
				l.real.step(l.owed)
				l.owed = 0
			elseif l.owed > 0.05 then
				local cam = workspace.CurrentCamera
				if cam and ((on :: BasePart).Position - cam.CFrame.Position).Magnitude < 22 then
					l.real.step(math.min(l.owed, 0.1))
				end
				l.owed = 0
			end
			if l.t > l.every then
				l.waved = false
				l.t -= l.every
				if l.t > 0.2 then
					l.t = 0
				end
			end
			if l.t >= 0 and l.t < 1.3 then
				wave(l)
			end
		end
	end
end

return Card
