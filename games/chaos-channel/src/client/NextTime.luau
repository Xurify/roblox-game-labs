--!strict
-- "Next time on...": three picture cards for the next episode, and the trailer of the winning one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Burst = require(script.Parent.Live.Burst)
local Cast = require(script.Parent.Cast.Cast)
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10).Config)
local Icons = require(script.Parent.Kit.Icons)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Show = require(script.Parent.Set.Show)
local Stage = require(script.Parent.Kit.Stage)
local Ui = require(script.Parent.Ui)

local NextTime = {}
local new, label = Ui.new, Ui.label
local off, scale, V2, V3, CF = UDim2.fromOffset, UDim2.fromScale, Vector2.new, Vector3.new, CFrame.new
local player = Players.LocalPlayer

export type Card = { id: string, arena: string, opener: string, twist: string }
export type Next = {
	cards: { Card },
	counts: { [string]: number },
	rolled: number,
	need: number,
	pick: string?,
}

local send: (string, any?) -> () = function(_: string, _: any?) end
local mine: string? = nil -- the card this player voted for
local dealt = ""

local PLACE = {
	Backlot = { name = "Sunset Backlot", at = V3(0, 0, 900), sky = P.Mustard, low = P.Tomato, ground = P.Walnut },
	Marsh = {
		name = "Glowshroom Marsh",
		at = V3(900, 0, 900),
		sky = P.TealDark,
		low = P.Teal,
		ground = Color3.fromRGB(24, 58, 52),
	},
} :: { [string]: any }
-- mesh, yaw, pitch, roll, zoom
local OPENER = {
	SupplyDrop = { "PrizeTrunk", 30, 14, 0, 1.1 },
	LowGravity = { "Balloon", 20, 0, 8, 1 },
	GiantSize = { "Shoe", 62, 12, -8, 1.15 },
	MeteorShower = { "Rock", 30, 20, 0, 1.05 },
	SuddenDeath = { "Bullseye", 0, 72, 0, 1.1 },
} :: { [string]: { any } }
-- The house rule is a flat stamp, so it reads at 50 px and never waits for a viewport.
local TWIST = {
	Moon = "moon",
	Peels = "person-falling",
	Launchers = "crosshairs",
	Rush = "clock",
	Refill = "two-arrows-loop-clockwise",
	Giants = "person-with-smaller-person",
} :: { [string]: string }
local SCENERY = {
	Backlot = { { "Palm", 0.16, 0.5, 1.1 }, { "Diner", 0.36, 0.7, 0.62 } },
	Marsh = { { "ShroomA", 0.15, 0.52, 1.05 }, { "ShroomB", 0.36, 0.72, 0.62 } },
} :: { [string]: { { any } } }
local INK = { P.Tomato, P.Mustard, P.Teal }
local KEYS = { "1", "2", "3" }

local function openerName(id: string): string
	local ev = (Config.Director.Events :: any)[id]
	return (string.upper(if ev then ev.name else id):gsub(" ZONE", ""))
end
local function twistOf(id: string): any
	return (Config.Trailer.Twists :: any)[id] or { name = id, line = "" }
end

local function picture(parent: Instance, art: { any }, pos: UDim2, size: UDim2, z: number)
	local t: MeshPart? = Cast.templates[art[1]]
	if not t then
		return
	end
	local slot: Frame = new("Frame", parent, {
		AnchorPoint = V2(0.5, 0.5),
		Position = pos,
		Size = size,
		BackgroundTransparency = 1,
		ZIndex = z,
	})
	Stage.show(slot, t, { yaw = art[2], pitch = art[3], roll = art[4], zoom = art[5] })
end

-- A printed postcard: rainbow sun, the arena's silhouette, the opening disaster up front.
local function postcard(parent: GuiObject, c: Card, tall: number)
	local a = PLACE[c.arena] or PLACE.Backlot
	local art: Frame = new("Frame", parent, {
		Name = "Art",
		Position = off(8, 8),
		Size = UDim2.new(1, -16, 0, tall),
		BackgroundColor3 = Color3.new(1, 1, 1),
		ClipsDescendants = true,
	})
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(a.sky, a.low)
	g.Parent = art
	for i, col in { P.Tomato, P.Orange, P.Mustard, P.Light } do
		local r = tall * (1.5 - i * 0.24)
		new("Frame", art, {
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.fromScale(0.68, 0.62),
			Size = off(r, r),
			BackgroundColor3 = col,
			Corner = r / 2,
			ZIndex = 1,
		})
	end
	new("Frame", art, {
		AnchorPoint = V2(0, 1),
		Position = scale(0, 1),
		Size = scale(1, 0.16),
		BackgroundColor3 = a.ground,
		ZIndex = 2,
	})
	for _, s in SCENERY[c.arena] or SCENERY.Backlot do
		picture(art, { s[1], 24, 4, 0, 1.05 }, scale(s[2], s[3]), off(tall * s[4], tall * s[4]), 2)
	end
	-- Printed under the prop: a busy machine can take seconds to draw a viewport.
	local mark = Icons.make(art, Show.EVENT_ICON[c.opener] or "flame", math.floor(tall * 0.36), P.ChocolateDark)
	mark.AnchorPoint = V2(0.5, 0.5)
	mark.Position = scale(0.68, 0.56)
	mark.ZIndex = 3
	picture(art, OPENER[c.opener] or OPENER.MeteorShower, scale(0.68, 0.54), off(tall * 0.96, tall * 0.96), 4)
end

export type Deck = { root: Frame, set: (Next?) -> (), pick: (number) -> () }

-- size "big" is the results screen, "mini" the row in the audience.
function NextTime.deck(parent: Instance, size: "big" | "mini"): Deck
	local big = size == "big"
	local small = Screen.compact()
	local W, H, GAP = if big then 352 else 236, if big then 250 else 196, 18
	local artH = if big then 142 else 112
	local root: Frame = new("Frame", parent, {
		Name = "Cards",
		Size = off(W * 3 + GAP * 2, H),
		BackgroundTransparency = 1,
	})
	local made = ""
	type Slot = { root: TextButton, votes: Frame, n: TextLabel, stamp: Frame, id: string, home: UDim2 }
	local slots: { Slot } = {}
	local deck = { root = root } :: any

	local function build(cards: { Card })
		for _, s in slots do
			s.root:Destroy()
		end
		table.clear(slots)
		for i, c in cards do
			local twist = twistOf(c.twist)
			local home = off((i - 1) * (W + GAP), 0)
			local b: TextButton = new("TextButton", root, {
				Name = "Card" .. i,
				Position = home + off(0, 420),
				Size = off(W, H),
				BackgroundTransparency = 0,
				BackgroundColor3 = P.Cream,
				Corner = 12,
				Stroke = { P.ChocolateDark, 4 },
				Rotation = ({ -1.6, 0.7, 1.6 })[i],
			})
			postcard(b, c, artH)
			local dark = i == 2
			local ink = if dark then P.ChocolateDark else P.Cream
			local band: Frame = new("Frame", b, {
				Name = "Band",
				Position = off(8, 8 + artH),
				Size = UDim2.new(1, -16, 1, -(artH + 16)),
				BackgroundColor3 = INK[i],
				ZIndex = 5,
			})
			Ui.wash(band, 1, 0.86)
			local title = openerName(c.opener)
			local room = if big then 296 / 0.74 else 196 / 0.74
			label(band, title, math.min(if big then 33 else 23, room / #title), ink, {
				font = Ui.Display,
				pos = off(12, if big then 5 else 4),
				size = UDim2.new(1, -24, 0, if big then 38 else 28),
				align = "left",
				z = 6,
			})
			label(band, `with {twist.name}`, if big then (if small then 30 else 23) else 19, ink, {
				font = Ui.Strong,
				pos = off(12, if big then 40 else 30),
				size = UDim2.new(1, -24, 0, if big then 28 else 24),
				align = "left",
				z = 6,
			})
			if big and not small then
				label(band, twist.line, 19, ink, {
					font = Ui.Body,
					pos = off(12, 65),
					size = UDim2.new(1, -24, 0, 24),
					align = "left",
					z = 6,
				})
			end
			-- where it is filmed
			local place = PLACE[c.arena] or PLACE.Backlot
			local tag: Frame = new("Frame", b, {
				Name = "Place",
				AnchorPoint = V2(0, 1),
				Position = off(8, 8 + artH),
				Size = off(if big then 188 else 0, if big then 28 else 0),
				BackgroundColor3 = P.ChocolateDark,
				ZIndex = 5,
				Visible = big,
			})
			label(tag, place.name, if small then 22 else 18, P.Cream, { font = Ui.Strong, z = 6 })
			-- the house rule, as a sticker over the seam
			local sticker: Frame = new("Frame", b, {
				Name = "Rule",
				AnchorPoint = V2(1, 0.5),
				Position = UDim2.new(1, -14, 0, 8 + artH + (if big then 64 else 48)),
				Size = off(if big then 52 else 38, if big then 52 else 38),
				BackgroundColor3 = P.Cream,
				Corner = 40,
				Stroke = { P.ChocolateDark, 3 },
				Rotation = 8,
				ZIndex = 7,
			})
			local rule = Icons.make(sticker, TWIST[c.twist] or TWIST.Moon, if big then 34 else 25, P.TomatoDark)
			rule.AnchorPoint = V2(0.5, 0.5)
			rule.Position = scale(0.5, 0.5)
			rule.ZIndex = 8
			-- votes so far
			local votes: Frame = new("Frame", b, {
				Name = "Votes",
				AnchorPoint = V2(1, 0),
				Position = UDim2.new(1, -16, 0, 16),
				Size = off(if big then 44 else 34, if big then 44 else 34),
				BackgroundColor3 = P.Cream,
				Corner = 22,
				Stroke = { P.ChocolateDark, 3 },
				ZIndex = 7,
				Visible = false,
			})
			local n = label(votes, "0", if big then 26 else 20, P.ChocolateDark, { font = Ui.Wide, z = 8 })
			local stamp: Frame = new("Frame", b, {
				Name = "Stamp",
				AnchorPoint = V2(0.5, 0.5),
				Position = off(W * 0.36, artH * 0.5),
				Size = off(if big then 190 else 140, if big then 52 else 40),
				BackgroundColor3 = P.Cream,
				BackgroundTransparency = 0,
				Corner = 8,
				Stroke = { P.Tomato, 4 },
				Rotation = -9,
				ZIndex = 9,
				Visible = false,
			})
			label(stamp, "YOUR PICK", if big then 31 else 23, P.Tomato, { font = Ui.Display, z = 10 })
			Ui.key(b, KEYS[i], nil, if big then 34 else 28, { Position = off(16, 16), ZIndex = 7 })
			Motion.button(b, { hover = 1.03 })
			slots[i] = { root = b, votes = votes, n = n, stamp = stamp, id = c.id, home = home }
			b.Activated:Connect(function()
				deck.pick(i)
			end)
			task.delay((i - 1) * 0.09, function()
				Motion.spring(b, { Position = home }, 3, 0.62)
				Sfx.play("whoosh", { pitch = 1 + i * 0.12 })
			end)
		end
	end

	local function paint()
		for _, s in slots do
			local yes = s.id == mine
			if s.stamp.Visible ~= yes then
				s.stamp.Visible = yes
				if yes then
					Motion.enter(s.stamp, 1.9, 5, 0.6)
				end
			end
		end
	end
	function deck.pick(i: number)
		local s = slots[i]
		if s and mine ~= s.id then
			mine = s.id
			send("pickNext", { id = s.id })
			Sfx.play("vote")
			for _, o in slots do
				Motion.spring(o.root, { Position = o.home + off(0, if o == s then -14 else 6) }, 5, 0.5)
			end
			paint()
		end
	end
	function deck.set(d: Next?)
		if not d or #d.cards == 0 then
			return
		end
		local key = ""
		for _, c in d.cards do
			key ..= c.id .. ","
		end
		if key ~= dealt then
			dealt = key
			mine = nil
		end
		if key ~= made then
			made = key
			build(d.cards)
			paint()
		end
		for _, s in slots do
			local count = d.counts[s.id] or 0
			s.votes.Visible = count > 0
			if s.n.Text ~= tostring(count) then
				s.n.Text = tostring(count)
				if count > 0 then
					Motion.pop(s.votes, 0.5)
				end
			end
		end
		paint()
	end
	return deck
end

-- ------------------------------------------------------------ the trailer
local rolling = false
function NextTime.rolling(): boolean
	return rolling
end

local function ground(at: Vector3): Vector3
	local hit = Workspace:Raycast(at + V3(0, 40, 0), V3(0, -90, 0))
	return if hit then hit.Position else at
end

-- open floor near the middle of the arena: nothing tall within twelve studs
local function clearing(centre: Vector3): Vector3
	local best, flat = ground(centre), math.huge
	for i = 0, 17 do
		if i > 0 and i % 6 == 0 then
			task.wait()
		end
		local a, r = i * 2.4, 14 + i * 4.5
		local at = centre + V3(math.cos(a) * r, 0, math.sin(a) * r)
		local worst, sum = 0, 0
		for j = 0, 7 do
			local b = j * math.pi / 4
			local g = ground(at + V3(math.cos(b) * 11, 0, math.sin(b) * 11))
			worst = math.max(worst, math.abs(g.Y - best.Y))
			sum += g.Y
		end
		local score = worst + math.abs(sum / 8) * 0.2 + i * 0.05
		if score < flat then
			best, flat = ground(at), score
		end
	end
	return best
end

local OUTFITS = { "Chef", "Lifeguard", "Gardener", "Mailcarrier", "Stagehand" }

-- opts.live() turns true when the show itself has started.
function NextTime.tease(
	c: Card,
	opts: { live: () -> boolean, rival: any, inShow: () -> boolean, settle: (boolean) -> () }
)
	if rolling then
		return
	end
	rolling = true
	local place = PLACE[c.arena] or PLACE.Backlot
	local twist = twistOf(c.twist)
	local cam = Workspace.CurrentCamera :: Camera
	local folder = Instance.new("Folder")
	folder.Name = "Trailer"
	folder.Parent = Workspace
	local spot = clearing(place.at)
	local T = Cast.templates

	-- cast: the player up front, their rival right behind
	type Actor = { p: Cast.Puppet, a: number, r: number, s: number }
	local actors: { Actor } = {}
	local me = player.Character
	local my = me and Cast.lookOf(me)
	for i = 1, 6 do
		local look: Cast.Look = if i == 1 and my
			then my
			elseif i == 2 and opts.rival then Cast.look(opts.rival.outfit, nil, Cast.seedOf(opts.rival.name))
			else Cast.look(OUTFITS[(i - 1) % #OUTFITS + 1], nil, i * 31)
		local p = Cast.puppet(look, CF(spot), Cast.idle(0, 0), folder, true)
		table.insert(actors, { p = p, a = i * math.pi / 3, r = 5.5 + (i % 3) * 1.9, s = 1 + (i % 2) * 0.16 })
		if i < 6 then
			task.wait()
		end
	end

	local gui = Screen.layer("Trailer", 35, true)
	local k = Screen.scale() * (if Screen.compact() then 0.66 else 1)
	local tall = if Screen.compact() then 0.13 else 0.115
	for side = 0, 1 do
		local bar: Frame = new("Frame", gui, {
			AnchorPoint = V2(0, side),
			Position = scale(0, side),
			Size = scale(1, tall),
			BackgroundColor3 = P.Ink,
		})
		Ui.stripes(
			bar,
			Ui.Four,
			{ AnchorPoint = V2(0, side), Position = scale(0, 1 - side), Size = UDim2.new(1, 0, 0, 12 * k) }
		)
		if side == 0 then
			label(bar, "Next time on Chaos Channel", 34 * k, P.Mustard, { font = Ui.Display })
		else
			label(bar, `Filmed on location at {place.name}`, 24 * k, P.Cream, { font = Ui.Strong })
		end
	end
	local flash: Frame = new("Frame", gui, { Size = scale(1, 1), BackgroundColor3 = P.Light, ZIndex = 40 })
	Motion.tween(flash, 0.35, { BackgroundTransparency = 1 })
	Sfx.play("static")
	Sfx.play("doom")
	Show.talk(4, "evil")

	-- props the scene needs
	local trunk: { Instance } = {}
	if c.opener == "SupplyDrop" then
		for _, n in { "PrizeTrunk", "Parachute" } do
			if T[n] then
				table.insert(trunk, Mesh.place(T[n], CF(spot + V3(0, 40, 0)), folder, 1.3))
			end
		end
	end
	local shoeMesh: MeshPart?, balloonMesh: MeshPart?, rockMesh: MeshPart? = T.Shoe, T.Balloon, T.Rock
	local shoe: MeshPart? = nil
	if c.opener == "GiantSize" and shoeMesh then
		shoe = Mesh.place(shoeMesh, CF(spot + V3(0, 70, 0)), folder, 11)
	end
	if shoe then
		shoe.Color = P.Tomato
	end
	local balloons: { MeshPart } = {}
	if c.opener == "LowGravity" and balloonMesh then
		for _ = 1, 6 do
			table.insert(balloons, Mesh.place(balloonMesh, CF(spot), folder, 0.8))
		end
	end
	type Rock = { m: MeshPart, born: number, to: Vector3 }
	local rocks: { Rock } = {}
	local nextRock, nextHoop, stomped = 0.15, 0.1, false

	local t0 = os.clock()
	-- start the crane where nothing on the set stands between the lens and the cast
	local from, clearest = 0.5, -1
	for i = 0, 11 do
		if i > 0 and i % 4 == 0 then
			task.wait()
		end
		local a, free = i * math.pi / 6, 0
		for j = 0, 4 do
			local b = a + j * 0.24
			local eye = spot + V3(math.sin(b) * 23, 5, math.cos(b) * 23)
			local hit = Workspace:Raycast(spot + V3(0, 5, 0), (eye - spot - V3(0, 5, 0)) * 1.1)
			free += if hit then hit.Distance else 26
			local roof = Workspace:Raycast(eye, (spot + V3(0, 3, 0) - eye) * 0.8)
			free += if roof then roof.Distance else 26
		end
		if free > clearest then
			from, clearest = a, free
		end
	end
	local step = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local now = os.clock()
		-- a low crane move round the action
		local a = from + t * 0.2
		local far = 25 - math.min(t, 4) * 1.6
		cam.CameraType = Enum.CameraType.Scriptable
		cam.FieldOfView = 52
		local lift = if c.opener == "LowGravity" then 5 else 3
		cam.CFrame = CFrame.lookAt(
			spot + V3(math.sin(a) * far, 6 - math.min(t, 4) * 0.7, math.cos(a) * far),
			spot + V3(0, lift, 0)
		)
		for i, x in actors do
			local ang = x.a + t * 1.5 * x.s
			local r, up, pose = x.r, 0, nil
			local face = CFrame.Angles(0, -ang + math.pi, 0)
			if c.opener == "LowGravity" then
				up = math.clamp(t * 3.2 - i * 0.3, 0, 6) + math.sin(t * 1.6 + i) * 0.9
				ang = x.a + t * 0.35
				face = CFrame.Angles(math.sin(t + i) * 0.5, -ang + t * 0.8, math.cos(t * 0.8 + i) * 0.5)
				pose = Cast.panic(t * 0.5 + i, 9)
			elseif c.opener == "SupplyDrop" then
				r = math.max(4.6, x.r + 6 - t * 3.4)
				ang = x.a + t * 0.12
				face = CFrame.Angles(0, -ang - math.pi / 2 + math.pi, 0)
				pose = if r > 4.7 then Cast.run(t + i, 16) else Cast.cheer(t, i)
			elseif c.opener == "SuddenDeath" then
				r = math.max(3.4, x.r + 4 - t * 2.4)
			elseif shoe and stomped then
				up = math.max(0, math.sin(math.clamp((t - 1.25) * 2.4, 0, math.pi))) * 3
			end
			local at = spot + V3(math.cos(ang) * r, 3 + up, math.sin(ang) * r)
			Cast.pose(x.p, CF(at) * face, pose or Cast.panic(t * 1.1 + i * 0.7, 17))
		end
		if c.opener == "MeteorShower" and rockMesh then
			if t > nextRock then
				nextRock = t + 0.34
				local b, r = math.random() * 6.28, 4 + math.random() * 13
				table.insert(rocks, {
					m = Mesh.place(rockMesh, CF(spot + V3(0, 60, 0)), folder, 0.7),
					born = now,
					to = spot + V3(math.cos(b) * r, 0, math.sin(b) * r),
				})
			end
			for i = #rocks, 1, -1 do
				local r = rocks[i]
				local u = (now - r.born) / 0.55
				if u >= 1 then
					Burst.fire(r.to + V3(0, 1, 0), 1.2, 16)
					Burst.chunks(r.to, 5, 0.8)
					Burst.dust(r.to, 1.3, 8)
					Sfx.play("thump", { pitch = 0.7 })
					Motion.shake(0.3)
					r.m:Destroy()
					table.remove(rocks, i)
				else
					r.m.CFrame = CF(r.to + V3(-16, 46, -10) * (1 - u)) * CFrame.Angles(u * 7, u * 5, 0)
				end
			end
		elseif c.opener == "SuddenDeath" and t > nextHoop then
			nextHoop = t + 0.42
			Burst.hoop(spot, math.max(7, 22 - t * 4.4), 0.9, P.Tomato)
			Sfx.play("count", { pitch = 1 + t * 0.1 })
		elseif c.opener == "SupplyDrop" then
			local y = math.max(0, 22 - t * 11)
			for i, m in trunk do
				(m :: BasePart).CFrame = CF(spot + V3(math.sin(t * 2) * y * 0.06, y + (if i == 1 then 1.6 else 8.5), 0))
					* CFrame.Angles(0, t * 0.6, math.sin(t * 2) * 0.08)
			end
			if y == 0 and not stomped then
				stomped = true
				Burst.confetti(spot + V3(0, 5, 0), 36, 1)
				Burst.dust(spot, 1.8, 14)
				Sfx.play("trunk")
				if trunk[2] then
					trunk[2]:Destroy()
					trunk[2] = nil
				end
			end
		end
		if shoe then
			local u = math.clamp((t - 0.8) / 0.45, 0, 1)
			local rise = if t > 2.5 then (t - 2.5) * 26 else 0
			shoe.CFrame = CF(spot + V3(0, 5.4 + (1 - u * u) * 46 + rise, 0)) * CFrame.Angles(0, 0.9, 0)
			if u >= 1 and not stomped then
				stomped = true
				Burst.dust(spot, 3, 26)
				Burst.chunks(spot, 12, 1.2)
				Sfx.play("ko", { pitch = 0.6 })
				Motion.shake(0.8)
			end
		end
		for i, b in balloons do
			local x = i * 1.05
			b.CFrame = CF(spot + V3(math.cos(x) * 11, 2 + (t * 3.4 + i * 1.7) % 15, math.sin(x) * 11))
				* CFrame.Angles(0, t + i, math.sin(t * 2 + i) * 0.14)
		end
	end)

	local function wait(sec: number)
		while os.clock() - t0 < sec and not opts.live() do
			task.wait()
		end
	end
	wait(0.15)
	local name = Ui.lettering(gui, openerName(c.opener), 112 * k, {
		size = off(1300 * k, 140 * k),
		pos = UDim2.new(0, 60 * k, 1 - tall, -150 * k),
		anchor = V2(0, 1),
		align = "left",
		z = 5,
	})
	name.root.Rotation = -3
	Motion.enter(name.root, 0.3, 3.6, 0.42)
	Sfx.play("slam")
	wait(0.65)
	local rule: Frame = new("Frame", gui, {
		Name = "HouseRule",
		AnchorPoint = V2(0, 1),
		Position = UDim2.new(0, -900 * k, 1 - tall, -44 * k),
		Size = off(700 * k, 92 * k),
		BackgroundColor3 = P.Cream,
		Corner = 14 * k,
		Stroke = { P.ChocolateDark, 5 * k },
		ZIndex = 6,
	})
	local dot: Frame = new("Frame", rule, {
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.new(0, 52 * k, 0.5, 0),
		Size = off(112 * k, 112 * k),
		BackgroundColor3 = P.Mustard,
		Corner = 56 * k,
		Stroke = { P.ChocolateDark, 5 * k },
		ZIndex = 7,
	})
	local stampIcon = Icons.make(dot, TWIST[c.twist] or TWIST.Moon, 70 * k, P.ChocolateDark)
	stampIcon.AnchorPoint = V2(0.5, 0.5)
	stampIcon.Position = scale(0.5, 0.5)
	stampIcon.ZIndex = 8
	label(rule, `House rule: {twist.name}`, 36 * k, P.ChocolateDark, {
		font = Ui.Display,
		pos = off(122 * k, 12 * k),
		size = UDim2.new(1, -136 * k, 0, 42 * k),
		align = "left",
		z = 7,
	})
	label(rule, twist.line, 25 * k, P.Chocolate, {
		font = Ui.Strong,
		pos = off(122 * k, 52 * k),
		size = UDim2.new(1, -136 * k, 0, 30 * k),
		align = "left",
		z = 7,
	})
	Motion.spring(rule, { Position = UDim2.new(0, 60 * k, 1 - tall, -44 * k) }, 2.8, 0.7)
	Sfx.play("whoosh")
	if opts.rival then
		wait(1.2)
		local r = opts.rival
		local plate: Frame = new("Frame", gui, {
			Name = "RivalBack",
			AnchorPoint = V2(1, 0),
			Position = UDim2.new(1, -60 * k, tall, 50 * k),
			Size = off(430 * k, 104 * k),
			BackgroundColor3 = P.Tomato,
			Corner = 14 * k,
			Stroke = { P.ChocolateDark, 5 * k },
			Rotation = 3,
			ZIndex = 6,
		})
		label(plate, `{string.upper(r.name)} RETURNS`, 42 * k, P.Cream, {
			font = Ui.Display,
			pos = off(0, 10 * k),
			size = UDim2.new(1, 0, 0, 48 * k),
			ink = P.ChocolateDark,
			inkWidth = 3 * k,
			z = 7,
		})
		label(plate, `You {r.you}, {r.name} {r.them}`, 28 * k, P.Cream, {
			font = Ui.Strong,
			pos = off(0, 58 * k),
			size = UDim2.new(1, 0, 0, 34 * k),
			z = 7,
		})
		Motion.enter(plate, 1.8, 4, 0.55)
		Sfx.play("rival")
	end
	wait(6)
	-- the ON AIR wipe covers the cut
	if opts.live() then
		task.wait(0.3)
	end
	step:Disconnect()
	gui:Destroy()
	folder:Destroy()
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = 70
	opts.settle(opts.inShow())
	rolling = false
end

function NextTime.init(fn: (string, any?) -> ())
	send = fn
end
function NextTime.roll()
	send("rollIt", {})
end

return NextTime
