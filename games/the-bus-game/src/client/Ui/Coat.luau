--!strict
--[[ Coat: who you are and which stripe your coat has. Five photographs hang on hooks, below them six ribbons.
  Coat.show({ animal, stripe }, taken, done, try?)     taken = animals of friends. done(animal, stripe), try = every change
  Coat.hide()   Coat.isOpen() ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Desk = require(script.Parent.Desk)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Portrait = require(script.Parent.Portrait)
local Set = require(script.Parent.Set)

local Coat = {}
export type Now = { animal: string, stripe: number }
local ANIMALS = { "bear", "goose", "toad", "badger", "goat" }
local parent: Instance
local open: Desk.Desk? = nil

function Coat.build(p: Instance)
	parent = p
end
function Coat.isOpen(): boolean
	return open ~= nil
end
function Coat.hide()
	local d = open
	if d then
		open = nil
		d.close("above")
	end
end

function Coat.show(now: Now, taken: { string }, done: (string, number) -> (), try: ((string, number) -> ())?)
	Coat.hide()
	local animal, stripe = now.animal, now.stripe
	local phone = Set.small()
	local d: Desk.Desk
	local function finish()
		if open == d then
			Coat.hide()
			Move.sound("signs_coat", 0.8)
			done(animal, stripe)
		end
	end
	local cards: { [string]: { frame: Frame, lift: Move.Spring, turn: Move.Spring, stripe: ImageLabel, k: number, real: any } } =
		{}
	local ribbons: { { size: UIScale, ring: UIStroke, s: Move.Spring } } = {}
	local clock = 0
	d = Desk.open(parent, {
		name = "Coat",
		w = 1060,
		h = 720,
		y = 0.5,
		from = "above",
		speed = 8,
		least = if Set.small() then 0.52 else 0.48,
		key = finish,
		back = function()
			if open == d then
				Coat.hide()
				done(now.animal, now.stripe)
			end
		end,
		step = function(dt)
			clock += dt
			for kind, c in cards do
				c.lift.to = if kind == animal then 1 else 0
				local k = c.lift:step(dt)
				c.real.step(dt)
				local sway = if Move.calm() then 0 else math.sin(clock * 1.2 + c.k) * 0.9
				c.frame.Rotation = c.turn:step(dt) + sway * (1 - k * 0.5)
				c.frame.Position = UDim2.fromOffset(530 + (c.k - 3) * 200, 118 - k * 6)
				local s = c.frame:FindFirstChildOfClass("UIScale") :: UIScale
				s.Scale = 0.94 + k * 0.13
			end
			for i, r in ribbons do
				r.s.to = if i == stripe then 1 else 0
				local k = r.s:step(dt)
				r.size.Scale = 1 + k * 0.16
				r.ring.Transparency = 1 - math.clamp(k, 0, 1)
			end
		end,
	})
	open = d
	local f = d.frame
	-- one calm dark panel, and on it only the photographs and the colours
	local back = Set.frame(f, "Back", if phone then 1030 else 1100, 690, 530, if phone then 372 else 385, 0)
	back.BackgroundColor3 = Color3.fromHex("2B1D22")
	back.BackgroundTransparency = 0.12
	Instance.new("UICorner", back).CornerRadius = UDim.new(0, 26)
	Set.text(f, Words.get("ui_crew_title"), 44, Color3.fromHex("FFF1D2"), 530, 88, 700, 52, { z = 3 })
	local function changed()
		for _, c in cards do
			c.stripe.ImageColor3 = Look.STRIPE[stripe]
			c.real.dye(Look.STRIPE[stripe])
		end
		if try then
			try(animal, stripe)
		end
	end
	for i, kind in ANIMALS do
		-- hangs from its hook: the frame is twice as high
		local h = Set.frame(f, "Card", 200, 560, 530 + (i - 3) * 200, 118, if i == 3 then 4 else 2)
		Move.scale(h, 1)
		local p = Set.frame(h, "Photo", 190, 240, 100, 280 + 134, 1)
		local size = Set.frame(p, "Size", 150, 176, 95, 112, 1)
		Move.scale(size, 1.24)
		Set.image(size, "polaroid", 75, 88, 1)
		local me = Set.frame(size, "Me", 120, 120, 72, 71, 2)
		Move.scale(me, 0.95)
		Set.image(me, "coat", 60, 87, 1)
		local band = Set.image(me, "coatstripe", 60, 87, 2, 1, Look.STRIPE[stripe])
		Set.image(me, "face_" .. kind, 60, 54, 3, 0.92)
		local real = Portrait.put(
			size,
			{ kind = kind, look = stripe, crew = true },
			72,
			72,
			114,
			114,
			{ z = 2, painted = me, turn = 10, near = 1.3, up = -0.7 }
		)
		Set.image(size, "polaglass", 75, 88, 3)
		Set.text(
			size,
			Words.get("ui_crew_" .. kind),
			if phone then 36 else 21,
			Look.INK,
			72,
			146,
			128,
			if phone then 38 else 24,
			{ z = 4 }
		)
		cards[kind] = {
			frame = h,
			lift = Move.spring(if kind == animal then 1 else 0, 14, 0.45),
			turn = Move.spring((i % 2) * 8 - 4, 5, 0.14),
			stripe = band,
			real = real,
			k = i,
		}
		local used = table.find(taken, kind) ~= nil
		if used then
			-- a friend already wears it: allowed, but you see it
			Set.image(size, "do_paw", 124, 26, 5, 0.6, Color3.fromHex("E9A52A"))
		end
		Desk.touch(h, 100, 280 + 134, 190, 230, function()
			if animal ~= kind then
				animal = kind
				cards[kind].turn.v += 70
				cards[kind].real.wave()
				Move.sound("signs_pick", 0.7)
				changed()
			end
		end, p, { hover = 1.03 })
	end
	-- the colours, on a phone as far apart as thumbs need
	local apart, wide = if phone then 140 else 92, if phone then 112 else 88
	for i, colour in Look.STRIPE do
		local r = Set.frame(f, "Colour", 60, 60, 530 + (i - 3.5) * apart, 508, 3)
		r.BackgroundColor3 = colour
		r.BackgroundTransparency = 0
		Instance.new("UICorner", r).CornerRadius = UDim.new(1, 0)
		local ring = Instance.new("UIStroke")
		ring.Color, ring.Thickness, ring.Transparency = Color3.fromHex("FFF1D2"), 5, 1
		ring.Parent = r
		ribbons[i] = {
			size = Move.scale(r, 1),
			ring = ring,
			s = Move.spring(if i == stripe then 1 else 0, 16, 0.6),
		}
		Desk.touch(f, 530 + (i - 3.5) * apart, 508, wide, wide, function()
			if stripe ~= i then
				stripe = i
				Move.sound("signs_pick", 0.5)
				changed()
			end
		end, Set.frame(f, "None", 2, 2, 0, 0))
	end
	local b = Desk.plate(
		f,
		Words.get("ui_crew_confirm"),
		530,
		if phone then 618 else 640,
		340,
		if phone then 108 else 100,
		finish,
		"E"
	)
	Desk.first(b)
end

return Coat
