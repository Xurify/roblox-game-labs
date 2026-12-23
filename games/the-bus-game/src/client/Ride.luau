--!strict
--[[ Ride: what one player sees and does on the bus. It hears the server (docs/messages.md), moves the bus, the road and
the passengers, and offers what can be done. It decides nothing. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Rules = require(ReplicatedStorage.Shared.Sim.Ride)
local Travel = require(ReplicatedStorage.Shared.Sim.Travel)
local Depot = require(script.Parent.Plain.Depot)
local Hands = require(script.Parent.Hands)
local Hud = require(script.Parent.Hud)
local HudEnd = require(script.Parent.HudEnd)
local Moments = require(script.Parent.Moments)
local Parts = require(script.Parent.Plain.Parts)
local Scenes = require(script.Parent.Moments.Scenes)
local Portal = require(script.Parent.Moments.Portal)
local StopKit = require(script.Parent.StopKit)

local Ride = {}

export type Deps = {
	parent: Instance,
	bus: any,
	road: any,
	folk: any,
	ask: (string, any?, any?) -> (),
	sound: (string, Vector3?, number?) -> (),
	music: (string?) -> (),
	hurry: any?, -- more of every frame may go into building the road
}
type Figure = {
	id: number,
	card: any,
	folk: any,
	seated: boolean,
	want: string?,
	care: { item: string, honest: boolean, slow: number, t: number, done: boolean }?,
	use: any,
	stood: CFrame?,
	owes: any?, -- what this one pays when it is in the door
	drift: number?, -- left behind on the road: how far it is behind the bus
}

Ride.begun = false -- the first word of the server was heard and is built
local me = Players.LocalPlayer
local deps: Deps
local parts: Parts.Parts
local real = false -- the real road, not the stand-in
local figures: { [number]: Figure } = {}
local payAtDoor: ((Figure) -> ())? = nil
local left: { Figure } = {} -- those who stand on the road behind us
local carried: { [number]: { item: string, model: Model } } = {} -- what the others carry
local phase = "wait"
local leg = { kind = "town", seed = 1, length = 1, dist = 0, ending = "stop" }
local dist, speed, x, hold = 0, 0, 0, 12
local xServer = 0
local travel = Travel.new(Rules.SPEED) -- where the bus is seen, in studs of this leg
local late = 0 -- the last word of the server about dist, not yet shown
local away = 0 -- studs driven after a night was lost
local visual = 0 -- studs a second
local first: string? = nil -- the landscape behind the gate of the depot
local building = 0 -- landscapes that are being put up behind it
local laid = true -- the road of this leg is there
local held = false -- the bus waits for its road, or for the gate
local driver: number? = nil
local stand: StopKit.Stand? = nil
local old: { stand: StopKit.Stand?, depot: Model?, z: number, mark: any }? = nil -- what rolls away behind us
local depot: Depot.Depot? = nil
local taker: Figure? = nil -- the one that has the wheel now
local brought, doneHere = 0, false
local cordOn = false
local profile: Profile.Data? = nil
local sale: { Profile.Part } = {}
local tags: { { model: Instance, use: any } } = {}
local pick = 0
local droveUntil = 0 -- I had the wheel a moment ago
local walker: { figure: Figure, right: boolean }? = nil -- who gets off now
local roof = false
local choice: Hud.Fork? = nil
local lampTime: { [number]: number } = {}
local lampRest = 1 -- how bright the lamps of the bus are when nothing happens

Ride.phase = function(): string
	return phase
end
Ride.now = function(): any
	return {
		phase = phase,
		leg = leg,
		dist = dist,
		studs = travel.studs,
		speed = speed,
		x = x,
		hold = hold,
		driver = driver,
		figures = figures,
		brought = brought,
		done = doneHere,
		cord = cordOn,
		stop = stand and stand.id,
		open = stand ~= nil and stand.opened ~= nil,
		profile = profile,
		roof = roof,
	}
end

Ride.stand = function(): StopKit.Stand?
	return stand
end

local dark = 0 -- seconds the light is out

-- the stand-ins know fewer words than the real bus, road and passengers
local function call(o: any, name: string, ...: any): boolean
	if o[name] == nil then
		return false
	end
	o[name](o, ...)
	return true
end

-- ---------------------------------------------------------------- passengers
local ON_BUS = Vector3.new(0, 0, BusPlan.DOOR.Position.Z)
local function seatOf(card: any): CFrame
	return BusPlan.seat(card.row, card.side)
end

local function offer(f: Figure)
	f.use = Hands.add({
		at = function()
			local c = seatOf(f.card)
			return if f.seated then c.Position + Vector3.new(0, 2, 0) else nil
		end,
		range = 8.5,
		icon = function()
			return if cordOn then "off" else (f.want or "take")
		end,
		ok = function()
			return if cordOn then true else f.want ~= nil and Hands.item() == Rules.BRINGS[f.want]
		end,
		act = function()
			if cordOn then
				deps.ask("off", f.id)
			else
				deps.ask("give", f.id)
			end
		end,
	})
end

local function add(card: any, folk: any?): Figure
	local f: Figure = {
		id = card.id,
		card = card,
		folk = folk or deps.folk.new(deps.parent, card.kind, card.seed, card.version),
		seated = false,
		want = nil,
		care = nil,
		use = nil,
		stood = nil,
		owes = nil,
		drift = nil,
	}
	figures[card.id] = f
	offer(f)
	return f
end

local function sit(f: Figure)
	f.seated = true
	f.folk:sit(seatOf(f.card), true)
end

local function want(f: Figure, what: string?)
	f.want = what
	f.folk:want(what)
	if what then
		f.care = nil
		call(deps.bus, "fogWindow", f.card.row, f.card.side, 0)
	end
end

local function board(card: any)
	local from: Vector3? = card.from
	local folk = nil
	local s = stand
	if s and card.guest then
		folk = s.figures[card.guest]
		s.figures[card.guest] = nil
		StopKit.hear(s, "aboard", card.guest)
		if folk then
			folk.walk = nil -- StopKit's own one
			StopKit.halt(folk)
			if folk.model then
				folk.model.Parent = deps.parent
			end
		end
	end
	local f = add(card, folk)
	brought += 1
	if from then
		if not folk then
			f.folk:sit(CFrame.new(from + Vector3.new(0, 1.5, 0)), true)
		end
		deps.sound("aboard", from)
		local function there()
			f.seated = true
			deps.sound("sit", seatOf(card).Position)
		end
		-- the real passengers know the way themselves
		if call(f.folk, "board", card.row, card.side, there) then
			return
		end
		local z = BusPlan.ROW_Z[card.row]
		local sx = if card.side == "L" then -1 else 1
		f.folk:walk({
			BusPlan.STEP_OUT.Position,
			BusPlan.DOOR.Position + Vector3.new(1, 0, 0),
			ON_BUS,
			Vector3.new(0, 0, z - 1),
			Vector3.new(sx * 2, 0, z - 1),
		}, function()
			sit(f)
			deps.sound("sit", seatOf(card).Position)
		end)
	else
		sit(f)
	end
end

local function drop(f: Figure)
	if f.use then
		f.use.remove()
	end
	f.folk:destroy()
	figures[f.id] = nil
	call(deps.bus, "fogWindow", f.card.row, f.card.side, 0)
end

local function wayOut(f: Figure): { Vector3 }
	local z = BusPlan.ROW_Z[f.card.row]
	return {
		Vector3.new(0, 0, z - 1),
		ON_BUS,
		BusPlan.DOOR.Position + Vector3.new(1, 0, 0),
		BusPlan.STEP_OUT.Position,
	}
end

-- ---------------------------------------------------------------- the road
-- the bus stands in the hall, whatever the night calls it
local function inHall(): boolean
	return phase == "depot" or phase == "home" or (phase == "lost" and away < 0)
end
local function setLeg(l: any, start: number?)
	leg = l
	dist, late = l.dist, 0
	travel:leg(start or 0, l.length, l.ending)
	if l.dist > (start or 0) then
		travel:step(l.dist, 1, true)
	end
	local function lay()
		-- the depot stands wherever we are: what lies behind it changes while its gates are down
		local kind = if l.ending == "depot" and deps.road.kind ~= "" then deps.road.kind else l.kind
		deps.road:setLeg(kind, l.seed, travel.total)
		if l.ending == "fork" then
			call(deps.road, "setFork", true)
		elseif l.ending == "depot" then
			deps.road:arrive(StopKit.area("depot")) -- keeps its ground free from the start
		end
	end
	held = inHall()
	if building == 0 and deps.road.kind ~= "" then
		lay()
		laid = true
		return
	end
	-- somebody was quicker than the landscape: the bus waits behind its gate, and makes up for it afterwards
	held, laid = true, false
	call(deps, "hurry", true)
	task.spawn(function()
		while building > 0 do
			task.wait()
		end
		call(deps, "hurry", false)
		if leg == l then
			lay()
			laid = true
		end
	end)
end

local function clearTags()
	for _, t in tags do
		t.use.remove()
		t.model:Destroy()
	end
	tags = {}
end

local function showTags()
	clearTags()
	if phase ~= "depot" or not profile or not Scenes.inside then
		return
	end
	for _, p in sale do
		local at = Parts.TAGS[p.id]
		local anchor = Instance.new("Attachment")
		anchor.WorldPosition = at.Position
		anchor.Parent = workspace.Terrain
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromScale(2.2, 1.1)
		tag.LightInfluence = 0
		tag.MaxDistance = 40
		tag.Adornee = anchor
		tag.Parent = anchor
		local can = (profile :: Profile.Data).coins >= p.price
		local back = Hud.icon.shape(tag, 0.5, 0.5, 1, 1, "2A2438", 0.35)
		Hud.icon.shape(back, 0.5, 0.5, 0.95, 0.9, if can then "FFF3DC" else "B8AFA6", 0.32)
		local coin = Hud.box(tag, "Coin", UDim2.fromScale(0.42, 0.84), UDim2.fromScale(0.08, 0.5), Vector2.new(0, 0.5))
		Hud.icon.draw(coin, "coin")
		local label = Hud.text(tag, "Price", tostring(p.price), 30, Hud.INK)
		label.TextScaled = true
		label.Size = UDim2.fromScale(0.46, 0.62)
		label.Position = UDim2.fromScale(0.5, 0.2)
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.ZIndex = 4
		local id = p.id
		table.insert(tags, {
			model = anchor,
			use = Hands.add({
				at = at.Position + Vector3.new(0, 0.2, 0),
				range = 10,
				icon = "coin",
				act = function()
					deps.ask("buy", id)
				end,
				ok = function()
					return phase == "depot" and can
				end,
			}),
		})
	end
end

local function setPhase(to: string)
	phase = to
	if to ~= "depot" then
		clearTags()
	end
	Hud.cord(false)
	if to ~= "fork" then
		Hud.fork(nil)
	end
	if to ~= "lost" then
		Hands.look, taker = nil, nil
	end
end

-- Not out of the game, only out of sight: a depot without a parent counts as gone and the road builds a second one
local function hideDepot(m: Model)
	m.Parent = ReplicatedStorage
end
local function showDepot()
	if not depot then
		depot = Depot.new(deps.parent, deps.road.depot)
	end
	local d = depot :: Depot.Depot
	d.model.Parent = deps.parent
	return d
end

local function rollAway()
	-- a second old place would only be in the way
	if old then
		if old.stand then
			StopKit.destroy(old.stand)
		end
		if old.depot then
			hideDepot(old.depot)
		end
	end
	local s = stand
	if s then
		StopKit.leaving(s)
	end
	old = {
		stand = s,
		depot = if inHall() then depot and depot.model else nil,
		z = 0,
		mark = if real then deps.road:mark() else nil,
	}
	stand = nil
	deps.road:leave()
end

local function setBus(b: any)
	parts:show(b.parts, b.paint, b.regulars)
	call(deps.bus, "setMap", b.open, b.stop or 0)
end

-- Behind the closed gates of the depot the next landscape is put up. Yields
local function outside(kind: string, seed: number)
	first = kind
	if real and string.lower(deps.road.kind) ~= string.lower(kind) then
		building += 1
		deps.road:jump(kind, seed, 1, 1)
		building -= 1
	end
	if first == kind and (phase == "depot" or phase == "home" or phase == "lost") then
		deps.road:arrive({ id = "depot", here = true })
	end
end

-- ---------------------------------------------------------------- what the server says
local on: { [string]: (any) -> () } = {}
local again = false -- I pressed Again: the next night begins at the wheel
local shopping: () -> boolean

-- is there something with a price that I could buy now
function shopping(): boolean
	local coins = if profile then profile.coins else 0
	for _, p in sale do
		if coins >= p.price then
			return true
		end
	end
	return false
end

function on.night(d)
	HudEnd.hide()
	for _, f in figures do
		drop(f)
	end
	for _, f in left do
		f.folk:destroy()
	end
	left = {}
	if stand then
		StopKit.destroy(stand)
		stand = nil
	end
	if old then
		if old.stand then
			StopKit.destroy(old.stand)
		end
		old = nil
	end
	cordOn, brought, doneHere, dark = false, 0, false, 0
	for row = 0, 5 do
		call(deps.bus, "setLamp", row, 1)
	end
	speed, visual, x, xServer, hold, away = 0, 0, d.x, d.x, 12, 0
	setPhase(d.phase)
	if d.phase ~= "depot" then
		setLeg(d.leg)
		while not laid do
			task.wait()
		end
	else
		leg, dist, late = d.leg, 0, 0
		travel:leg(0, 1, "depot")
	end
	driver = d.driver
	Hands.driving = driver == me.UserId
	for _, c in d.riders do
		local f = add(c)
		sit(f)
		want(f, c.want)
		f.folk:mood(c.mood)
	end
	for id, h in carried do
		h.model:Destroy()
		carried[id] = nil
	end
	Hands.carry(nil)
	setBus(d.bus)
	if d.phase == "depot" then
		local g = showDepot()
		if phase == "depot" then
			Depot.at(g, 0)
			task.spawn(outside, d.leg.kind, d.leg.seed)
		else
			hideDepot(g.model) -- building it took so long that the bus is gone
		end
	elseif depot then
		hideDepot(depot.model)
	end
	if d.stop then
		stand = StopKit.prepare(deps, d.stop)
		for i in d.stop.left do
			brought += if i then 1 else 0
		end
	end
	Hands.free(true)
	deps.music(if d.phase == "depot" then "depot" else "road")
	Ride.begun = true
	if again then
		again = false
		if not shopping() then
			deps.ask("wheel", true)
		end
	end
end

function on.profile(d)
	profile, sale = d.data, d.sale
	Hud.coins(d.data.coins, phase == "depot" and d.data.home > 0)
	showTags()
end
function on.bus(d)
	setBus(d)
end
function on.bought(d)
	deps.sound("buy")
	local at = Parts.TAGS[d.id]
	if at then
		Hud.pop("!", at.Position)
	end
end

function on.wheel(d)
	if driver == me.UserId and d.who ~= driver then
		droveUntil = os.clock() + 0.5
	end
	driver = d.who
	local mine = driver == me.UserId
	Hands.driving = mine
	Hud.wheel(mine)
	if d.who then
		deps.sound("seat", BusPlan.DRIVER.Position)
	end
end

-- whoever is still on the step when the bus drives off is inside
local function allIn()
	for _, f in figures do
		local at: CFrame? = f.folk.root or f.folk.cf
		if not f.seated and at and at.X > 4 then
			local z = BusPlan.ROW_Z[f.card.row] - 1.75
			local door = CFrame.new(0.4, 0, BusPlan.DOOR.Position.Z)
			if not call(f.folk, "place", door) then
				f.folk:sit(door, true)
			end
			f.folk:walk({ Vector3.new(0, 0, z), Vector3.new(seatOf(f.card).X * 0.8, 0, z) }, function()
				if figures[f.id] == f then
					sit(f)
				end
			end)
		end
	end
end
function on.left(d)
	if d.soon then
		-- the tester jumps about
		if stand then
			StopKit.destroy(stand)
			stand = nil
		end
	end
	local from = inHall()
	rollAway()
	setLeg(d.leg)
	speed, visual = 0, 0
	setPhase("road")
	if from then
		Scenes.leave()
	end
	lampRest = Scenes.STEP
	allIn()
	brought, doneHere, cordOn = 0, false, false
	Hud.coins(0, false)
	deps.sound("engine", BusPlan.DRIVER.Position)
	deps.music("road")
	HudEnd.hide()
end

function on.soon(d)
	if stand then
		StopKit.destroy(stand)
	end
	stand = StopKit.prepare(deps, d)
end

-- what comes after this stop is carved while everybody is outside
local function ahead(kind: string?)
	if kind and real then
		local name = string.upper(kind)
		deps.road:load({ name })
		if name ~= deps.road.kind then
			Portal.load(name)
		end
	end
end
function on.arrived(d)
	task.delay(3, ahead, d.after)
	local s = stand
	local drove = driver == me.UserId or droveUntil > os.clock()
	setPhase("stop")
	brought, doneHere = 0, false
	speed, visual = 0, 0
	xServer = 0
	deps.road:arrive(StopKit.area(d.id))
	deps.music("stop")
	if s then
		s.seconds = d.seconds
		StopKit.arrived(s, deps.parent, d.at)
	end
	Scenes.arrived(s, drove)
end
function on.stop(d)
	if stand then
		StopKit.hear(stand, d.what, d.data)
	end
end
function on.done()
	doneHere = true
	deps.sound("horn", BusPlan.DRIVER.Position)
end
function on.horn(d)
	deps.sound("horn", BusPlan.DRIVER.Position)
	task.delay(d.seconds * 0.6, function()
		if phase == "stop" then
			deps.sound("horn", BusPlan.DRIVER.Position)
		end
	end)
end
function on.honk()
	deps.sound("horn", BusPlan.DRIVER.Position)
end
function on.door(d)
	Scenes.door(d.open)
end

on.board = board
function on.sit(d)
	-- it was never there before. A blink, if somebody kept looking
	if d.dark then
		on.blink()
	end
	sit(add(d))
end
function on.seat(d)
	local f = figures[d.id]
	if f then
		call(deps.bus, "fogWindow", f.card.row, f.card.side, 0)
		f.card.row, f.card.side = d.row, d.side
		sit(f)
		deps.sound("creak", seatOf(f.card).Position)
	end
end
function on.want(d)
	local f = figures[d.id]
	if f then
		want(f, d.want)
		if d.want and f.seated then
			deps.sound("want_" .. d.want, seatOf(f.card).Position)
		end
	end
end
function on.care(d)
	local f = figures[d.id]
	if f then
		want(f, nil)
		f.care = { item = d.item, honest = d.honest, slow = d.slow, t = 0, done = false }
		f.folk:receive(d.item, d.honest, d.slow)
		f.folk:mood(d.mood)
		deps.sound("give_" .. d.item, seatOf(f.card).Position)
	end
end
function on.moods(d)
	for id, k in d do
		local f = figures[tonumber(id) :: number]
		if f then
			f.folk:mood(k)
		end
	end
end
function on.carry(d)
	if d.who == me.UserId then
		Hands.carry(d.item)
		deps.sound(if d.spilt then "spill" elseif d.item then "take_" .. d.item else "put")
	else
		local h = carried[d.who]
		if h then
			h.model:Destroy()
			carried[d.who] = nil
		end
		if d.item then
			local m = Hands.model(d.item)
			m.Parent = deps.parent
			carried[d.who] = { item = d.item, model = m }
		end
	end
	local gone = Hands.item() == "lamp"
	for _, h in carried do
		gone = gone or h.item == "lamp"
	end
	call(deps.bus, "setLantern", not gone)
end

function on.fork(d)
	setPhase("fork")
	choice = { home = d.home, next = d.next, can = d.can, pick = 0 }
	deps.sound("fork")
end
function on.way(d)
	call(deps.road, "take", if d.way == "next" then "L" else "R")
	setLeg(d.leg, d.leg.dist)
	setPhase("road")
	deps.sound("way")
end
function on.cord(d)
	cordOn = d.on
	phase = if d.on then "cord" else "road"
	if d.on then
		call(deps.bus, "ringCord")
		deps.sound("bell", Vector3.new(0, BusPlan.CORD_Y, 0))
		deps.sound("brake", BusPlan.DRIVER.Position)
	end
	Scenes.cord(d.on, figures)
	local f = walker
	walker = nil
	if not d.on and f and driver ~= me.UserId and not roof then
		Scenes.tail(f.figure, f.right)
	end
end
function on.off(d)
	local f = figures[d.id]
	if not f then
		return
	end
	want(f, nil)
	f.seated = false
	if f.use then
		f.use.remove()
		f.use = nil
	end
	figures[d.id] = nil
	table.insert(left, f)
	walker = { figure = f, right = d.right }
	Scenes.off(f, d.right)
	if not f.folk.board then
		local path = wayOut(f)
		table.insert(path, Vector3.new(15, BusPlan.GROUND, -10))
		f.folk:walk(path)
		if d.right then
			f.folk:reveal()
		end
	end
	if not d.right then
		deps.sound("sad", seatOf(f.card).Position)
	end
	cordOn = false
end

function on.rattle()
	deps.sound("rattle", BusPlan.DRIVER.Position)
	Hands.shake = math.max(Hands.shake, 0.35)
end
function on.bump()
	call(deps.road, "bump", 1)
	deps.sound("bump")
	Hands.shake = 1
end
function on.blink()
	-- every lamp in the bus is out, and for that moment there is only the night in the windows
	dark = 0.5
	for row = 0, 5 do
		call(deps.bus, "setLamp", row, 0)
		lampTime[row] = 0.35 + math.random() * 0.25
	end
	Moments.mood.set("world", 0.08)
	Moments.mood.to({ bright = -0.4, world = 0.08 }, 0.08)
	deps.sound("blink")
end
function on.near()
	-- somebody sits right behind the driver: the lamp above the wheel does not like it
	call(deps.bus, "setLamp", 0, 0.2)
	lampTime[0] = 2.5
	deps.sound("near", BusPlan.DRIVER.Position)
end

function on.home()
	local drove = driver == me.UserId or droveUntil > os.clock()
	setPhase("home")
	speed, visual = 0, 0
	Depot.at(showDepot(), 0)
	deps.music("depot")
	lampRest = 1
	Scenes.home(drove)
end
function on.lost(d)
	setPhase("lost")
	deps.music(nil)
	deps.sound("lost")
	Hands.shake = 0.6
	away = 0
	local f = figures[d.id]
	taker = f
	if f and not call(f.folk, "take", BusPlan.DRIVER) then
		f.folk:reveal()
		f.folk:sit(BusPlan.DRIVER)
	end
	table.clear(lampTime)
	lampRest, dark = 1, 0
	Scenes.lost(driver == me.UserId, function()
		-- nothing can be seen now: everybody is home, the bus stands in the depot, it is the same night again
		taker = nil
		for _, o in figures do
			drop(o)
		end
		for _, o in left do
			o.folk:destroy()
		end
		left = {}
		if stand then
			StopKit.destroy(stand)
			stand = nil
		end
		if old and old.stand then
			StopKit.destroy(old.stand)
		end
		old, away, speed, visual, x, xServer = nil, -1, 0, 0, 0, 0
		travel:leg(0, 1, "depot")
		Depot.at(showDepot(), 0)
		call(deps.bus, "setSteer", 0)
		task.spawn(outside, first or leg.kind, leg.seed)
	end)
end

on["end"] = function(d: any)
	Hands.free(true)
	task.spawn(function()
		if d.won then
			-- off they go, one by one, and each pays in the door
			task.wait(0.6)
			local total: number = (if profile then profile.coins else 0) - d.coins
			local owing = 0
			local function pay(f: Figure)
				local r = f.owes
				if not r then
					return
				end
				f.owes = nil
				owing -= 1
				total += r.pay
				local odds = r.version > 1 and Profile.ODDS[r.version]
				local rare = if odds then "    1 in " .. odds else ""
				Hud.pop("+" .. r.pay .. rare, BusPlan.DOOR.Position + Vector3.new(-1, 6.4, 0))
				Hud.coins(total, true)
				deps.sound("coin", nil, 1)
			end
			payAtDoor = pay
			table.sort(d.riders, function(a: any, b: any)
				local fa, fb = figures[a.id], figures[b.id]
				return (fa and fa.card.row or 9) < (fb and fb.card.row or 9)
			end)
			for _, r in d.riders do
				local f = figures[r.id]
				if f and phase == "home" then
					want(f, nil)
					f.seated = false
					figures[r.id] = nil
					f.owes = r
					owing += 1
					table.insert(left, f)
					if f.use then
						f.use.remove()
						f.use = nil
					end
					f.folk:leave("home")
					if not f.folk.board then
						local path = wayOut(f)
						table.insert(
							path,
							Vector3.new(26 + math.random() * 10, BusPlan.GROUND, -30 + math.random() * 24)
						)
						f.folk:walk(path)
					end
					task.wait(0.6)
				end
			end
			local since = os.clock()
			while phase == "home" and owing > 0 and os.clock() - since < 7 do
				task.wait()
			end
			for _, f in left do
				pay(f)
			end
			task.wait(0.9)
		else
			-- first the whole picture of it, then the ticket
			repeat
				task.wait()
			until Moments.playing() ~= "lost"
			task.wait(0.4)
		end
		if phase == "home" or phase == "lost" then
			Hands.free(false)
			HudEnd.show(d, function()
				again = true
				Scenes.again()
				deps.ask("again")
			end)
			if d.won and #d.regular > 0 then
				deps.sound("regular")
			end
			deps.sound(if d.won then "won" else "gone")
		end
	end)
end
function on.no()
	deps.sound("no")
end

function Ride.hear(topic: string, data: any)
	local f = on[topic]
	if f then
		f(data)
	end
end

function Ride.drive(t: { number })
	-- a small difference is made up softly, so that the road never jerks
	late = t[1] - dist
	if math.abs(late) > 0.6 then
		dist, late = t[1], 0
	end
	speed, xServer, hold, pick = t[2], t[3], t[4], t[5]
end

-- ---------------------------------------------------------------- what can be done in the bus
function Ride.start(d: Deps)
	deps = d
	parts = Parts.new(d.parent, d.bus)
	real = d.road.mark ~= nil
	Scenes.start(d)
	Moments.kindOf = function()
		return d.road.kind
	end
	Scenes.entered = showTags
	local function busy(): boolean
		return phase == "road" or phase == "fork" or phase == "cord"
	end
	Hands.add({
		at = BusPlan.DRIVER.Position + Vector3.new(0, 2, -2),
		range = 11,
		icon = "wheel",
		act = function()
			d.ask("wheel", true)
		end,
		ok = function()
			return driver == nil
				and not roof
				and (
					phase == "depot"
					or phase == "road"
					or phase == "fork"
					or (phase == "stop" and (brought > 0 or doneHere))
				)
		end,
	})
	for item, at in { tea = BusPlan.TEA, blanket = BusPlan.BLANKETS, lamp = BusPlan.LAMP } :: { [string]: CFrame } do
		Hands.add({
			at = at.Position + Vector3.new(0, 0.8, 0),
			range = 8.5,
			icon = item,
			act = function()
				d.ask("take", item)
			end,
			ok = function()
				return busy() and Hands.item() ~= item and next(figures) ~= nil
			end,
		})
	end
	Hands.add({
		at = function()
			return if roof
				then Vector3.new(0, BusPlan.ROOF_Y + 1, 12)
				else BusPlan.LADDER.Position + Vector3.new(0, 6.5, 0)
		end,
		range = 11,
		icon = "ladder",
		act = function()
			roof = not roof
			d.ask("roof")
		end,
	})
	Hands.onCord = function()
		if (phase == "road" and not held) or phase == "cord" then
			d.ask("cord")
		end
	end
	Hands.onLeave = function()
		d.ask("wheel", false)
	end
end

local mirrorAt = 0
function Ride.step(dt: number)
	local mine = driver == me.UserId
	local steer = if mine then Hands.steer() else 0
	-- the driver steers without waiting for the server, which has the last word
	if phase == "road" then
		local more = late * (1 - math.exp(-dt * 8))
		late -= more
		dist = math.min(dist + speed * dt + more, leg.length)
		if mine then
			x += (Rules.bend(leg.seed, dist) * 0.42 * speed + steer * Rules.STEER) * dt
			x += (xServer - x) * math.min(1, dt * 2.5)
		else
			x += (xServer - x) * math.min(1, dt * 7)
		end
		x = math.clamp(x, -Rules.OFF, Rules.OFF)
	else
		x += ((if phase == "fork" or phase == "cord" then xServer else 0) - x) * math.min(1, dt * 3)
	end
	local rest = leg.length - dist
	local pull = Rules.bend(leg.seed, dist)
	local before = travel.studs
	if held and (phase == "road" or phase == "fork") then
		travel:hold(dist, dt)
		if laid and Scenes.free() then
			held = false
			if old and real then
				old.mark = deps.road:mark()
			end
		end
	elseif phase == "road" or phase == "cord" then
		travel:step(dist, dt, phase == "road")
	elseif phase == "lost" then
		travel.speed = if away < 0 then 0 else travel.speed
	else
		travel:step(leg.length, dt, true)
		travel.speed = 0
	end
	local studs, go = travel.studs, travel.studs - before
	if phase == "lost" and away >= 0 then
		-- it drives on without us, and turns off the road
		away += travel.speed * dt
		studs, go = travel.studs + away, travel.speed * dt
		x += (1.3 - x) * math.min(1, dt * 0.8)
	end
	visual = travel.speed
	deps.road:setTravel(studs, visual)
	deps.road:setSway(x)
	call(deps.bus, "setSpeed", visual)
	call(deps.bus, "lean", deps.road.pull or pull * speed + steer * 0.4)
	if phase == "lost" and away >= 0 then
		call(deps.bus, "setSteer", 1)
	else
		call(deps.bus, "setSteer", if mine then steer else -x * 0.6 - pull * 0.3)
	end

	-- places roll in and out, on the same winding road
	local s = stand
	local far = travel.total - studs
	local pose: CFrame? = if real then deps.road:ending() else nil
	if s and not s.opened and leg.ending == "stop" then
		StopKit.roll(s, -far, deps.parent, pose)
	end
	if leg.ending == "depot" and phase == "road" and rest < 9 then
		Depot.at(showDepot(), -far, pose)
	elseif phase == "home" and depot then
		Depot.at(depot, 0)
	end
	local o = old
	if o then
		o.z += go
		local spot: CFrame? = if o.mark then deps.road:spot(o.mark) else nil
		-- another landscape has come: we are in the middle of the tunnel, and nobody sees what was before it
		local passed = o.mark ~= nil and spot == nil
		if o.stand then
			StopKit.roll(o.stand, o.z, deps.parent, spot)
		end
		if o.depot and depot then
			Depot.at(depot, o.z, spot)
		end
		if o.z > 520 or passed then
			if o.stand then
				StopKit.destroy(o.stand)
			end
			if o.depot and not (leg.ending == "depot" and rest < 9) then
				hideDepot(o.depot)
			end
			old = nil
		end
	end
	Scenes.step(dt, {
		phase = phase,
		studs = studs,
		rest = far,
		speed = visual,
		pull = deps.road.pull or 0,
		ending = leg.ending,
		laid = laid,
		depot = depot,
		stand = stand,
		mine = mine,
	})
	if s then
		StopKit.step(s, dt)
	end

	-- light
	if dark > 0 then
		dark -= dt
		if dark <= 0 then
			Moments.mood.to({ bright = 0, world = 1 }, 0.3)
		end
	end
	for row, t in lampTime do
		lampTime[row] = t - dt
		if t - dt <= 0 then
			lampTime[row] = nil
			if phase ~= "lost" then
				call(deps.bus, "setLamp", row, if row == 0 then 1 else lampRest)
			end
		end
	end

	-- passengers
	for _, f in figures do
		if f == taker then
			-- it unfolds in two seconds here, not in four
			f.folk:step(dt)
			f.folk:step(dt)
		elseif f.seated or f.drift or f.stood then
			f.folk:step(dt)
		else
			StopKit.hurry(f.folk, dt, 9)
		end
		local c = f.care
		if c and not c.done then
			c.t += dt
			if c.t > c.slow + 0.6 then
				c.done = true
				if c.honest and c.item == "tea" then
					call(deps.bus, "fogWindow", f.card.row, f.card.side, 1)
				end
				if c.honest then
					deps.sound("content", seatOf(f.card).Position, 0.7)
				end
			end
		end
		if f.seated then
			f.folk:lean(pull * speed * 0.5)
		end
	end
	for i = #left, 1, -1 do
		local f = left[i]
		local seen = if phase == "road" then Scenes.behind(f.folk, go) else nil
		if seen then
			if seen == "gone" then
				f.folk:destroy()
				table.remove(left, i)
			end
		elseif phase ~= "road" or visual < 1 then
			if not f.drift then
				if phase == "home" then
					StopKit.hurry(f.folk, dt, 10)
					local at: CFrame? = f.folk.root or f.folk.cf
					local pay = payAtDoor
					if pay and f.owes and at and at.X > BusPlan.DOOR.Position.X - 1.5 then
						pay(f)
					end
				elseif not Scenes.walk(f.folk) then
					f.folk:step(dt)
				end
			end
		else
			-- it stands on the road behind us and gets smaller
			local m = f.folk.model
			local function gone()
				f.folk:destroy()
			end
			if m and not f.stood and call(deps.road, "drop", m, gone) then
				table.remove(left, i)
				continue
			end
			f.stood = f.stood or (if m then m:GetPivot() else CFrame.identity)
			f.drift = (f.drift or 0) + go
			if m then
				m:PivotTo((f.stood :: CFrame) + Vector3.new(0, 0, f.drift))
			end
			if (f.drift :: number) > 260 then
				f.folk:destroy()
				table.remove(left, i)
			end
		end
	end
	for id, h in carried do
		local p = Players:GetPlayerByUserId(id)
		local c = p and p.Character
		local hand = c and (c:FindFirstChild("RightHand") or c:FindFirstChild("Right Arm")) :: BasePart?
		if hand then
			h.model:PivotTo(
				CFrame.new(hand.Position + hand.CFrame.LookVector * 0.6)
					* CFrame.Angles(0, 0, if h.item == "tea" then math.pi / 2 else 0)
			)
		else
			h.model:Destroy()
			carried[id] = nil
		end
	end
	mirrorAt += dt
	if mirrorAt > 0.25 then
		mirrorAt = 0
		local list = {}
		for _, f in figures do
			if f.folk.model then
				table.insert(list, f.folk.model)
			end
		end
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(list, p.Character)
			end
		end
		call(deps.bus, "setMirror", list)
	end

	Hud.cord(
		((phase == "road" and not held and next(figures) ~= nil and rest > 5 and dist > 3) or phase == "cord")
			and not Moments.big()
	)
	if phase == "fork" and choice then
		choice.pick = math.clamp(pick / 0.6, -1, 1)
		choice.small = driver == me.UserId and deps.road.setFork ~= nil
		Hud.fork(choice)
	end
	parts.t += dt
end

return Ride
