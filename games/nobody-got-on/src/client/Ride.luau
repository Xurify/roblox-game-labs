--!strict
--[[ Ride: what one player sees and does on the bus. It hears the server (docs/messages.md), moves the bus, the road and
the passengers, and offers what can be done. It decides nothing. ]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Rules = require(ReplicatedStorage.Shared.Sim.Ride)
local Depot = require(script.Parent.Plain.Depot)
local Hands = require(script.Parent.Hands)
local Hud = require(script.Parent.Hud)
local HudEnd = require(script.Parent.HudEnd)
local Parts = require(script.Parent.Plain.Parts)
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

local me = Players.LocalPlayer
local deps: Deps
local parts: Parts.Parts
local figures: { [number]: Figure } = {}
local payAtDoor: ((Figure) -> ())? = nil
local left: { Figure } = {} -- those who stand on the road behind us
local held: { [number]: { item: string, model: Model } } = {} -- what the others carry
local phase = "wait"
local leg = { kind = "town", seed = 1, length = 1, dist = 0, ending = "stop" }
local dist, speed, x, hold = 0, 0, 0, 12
local xServer = 0
local visual = 0 -- studs a second
local driver: number? = nil
local stand: StopKit.Stand? = nil
local old: { stand: StopKit.Stand?, depot: Model?, z: number }? = nil -- what rolls away behind us
local depot: Depot.Depot? = nil
local taker: Figure? = nil -- the one that has the wheel now
local brought, doneHere = 0, false
local cordOn = false
local profile: Profile.Data? = nil
local sale: { Profile.Part } = {}
local tags: { { model: Instance, use: any } } = {}
local pick = 0
local roof = false
local choice: Hud.Fork? = nil
local lampTime: { [number]: number } = {}
local BRAKE = 5 -- the last seconds before a stop the bus gets slower

Ride.phase = function(): string
	return phase
end
Ride.now = function(): any
	return {
		phase = phase,
		leg = leg,
		dist = dist,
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

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "Blink"
tint.Parent = Lighting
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
-- studs until the bus stands, with the soft brake at the end
local function ahead(rest: number): number
	local v = Rules.SPEED
	return if rest <= 0 then 0 elseif rest < BRAKE then v * rest * rest / (2 * BRAKE) else v * (rest - BRAKE / 2)
end

local before = 0 -- seconds of the leg that belong to the road before the fork
local function setLeg(l: any, start: number?)
	leg = l
	dist = l.dist
	before = start or 0
	deps.road:setLeg(l.kind, l.seed, ahead(l.length - before))
	if l.ending == "fork" then
		call(deps.road, "setFork", true)
	elseif l.ending == "depot" then
		deps.road:arrive(StopKit.area("depot")) -- keeps its ground free from the start
	end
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
	if phase ~= "depot" or not profile then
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
	old = { stand = s, depot = if phase == "depot" or phase == "home" then depot and depot.model else nil, z = 0 }
	stand = nil
	deps.road:leave()
end

local function setBus(b: any)
	parts:show(b.parts, b.paint, b.regulars)
	call(deps.bus, "setMap", b.open, b.stop or 0)
end

-- ---------------------------------------------------------------- what the server says
local on: { [string]: (any) -> () } = {}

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
	setLeg(d.leg)
	speed, visual, x, xServer, hold = 0, 0, d.x, d.x, 12
	setPhase(d.phase)
	driver = d.driver
	Hands.driving = driver == me.UserId
	for _, c in d.riders do
		local f = add(c)
		sit(f)
		want(f, c.want)
		f.folk:mood(c.mood)
	end
	for id, h in held do
		h.model:Destroy()
		held[id] = nil
	end
	Hands.carry(nil)
	setBus(d.bus)
	if d.phase == "depot" then
		local g = showDepot()
		if phase ~= "depot" then
			-- building it took so long that the bus is gone
			hideDepot(g.model)
			return
		end
		Depot.at(g, 0)
		deps.road:arrive({ id = "depot", here = true })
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
	Hud.dark(0, 0.8)
	deps.music(if d.phase == "depot" then "depot" else "road")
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
	rollAway()
	setLeg(d.leg)
	speed, visual = 0, 0
	setPhase("road")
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

function on.arrived(d)
	local s = stand
	setPhase("stop")
	brought, doneHere = 0, false
	speed, visual = 0, 0
	xServer = 0
	deps.road:arrive(StopKit.area(d.id))
	deps.sound("brake", BusPlan.DRIVER.Position)
	deps.music("stop")
	if s then
		s.seconds = d.seconds
		StopKit.arrived(s, deps.parent, d.at)
	end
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
	call(deps.bus, "setDoor", d.open)
	deps.sound(if d.open then "dooropen" else "doorshut", BusPlan.DOOR.Position)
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
		local h = held[d.who]
		if h then
			h.model:Destroy()
			held[d.who] = nil
		end
		if d.item then
			local m = Hands.model(d.item)
			m.Parent = deps.parent
			held[d.who] = { item = d.item, model = m }
		end
	end
	local gone = Hands.item() == "lamp"
	for _, h in held do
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
		Hands.shake = 0.8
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
	f.folk:leave(if d.right then "wrong" else "sad")
	if not f.folk.board then
		local path = wayOut(f)
		table.insert(path, Vector3.new(15, BusPlan.GROUND, -10))
		f.folk:walk(path)
		if d.right then
			f.folk:reveal()
		end
	end
	if d.right then
		deps.sound("reveal", seatOf(f.card).Position)
	else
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
	dark = 0.5
	for row = 0, 5 do
		call(deps.bus, "setLamp", row, 0)
		lampTime[row] = 0.35 + math.random() * 0.25
	end
	tint.Brightness = -0.75
	deps.sound("blink")
end
function on.near()
	-- somebody sits right behind the driver: the lamp above the wheel does not like it
	call(deps.bus, "setLamp", 0, 0.2)
	lampTime[0] = 2.5
	deps.sound("near", BusPlan.DRIVER.Position)
end

function on.home()
	setPhase("home")
	speed, visual = 0, 0
	Depot.at(showDepot(), 0)
	deps.road:arrive(StopKit.area("depot"))
	deps.sound("brake", BusPlan.DRIVER.Position)
	deps.music("depot")
end
function on.lost(d)
	setPhase("lost")
	deps.music(nil)
	deps.sound("lost")
	Hands.shake = 0.6
	local f = figures[d.id]
	taker = f
	if f and not call(f.folk, "take", BusPlan.DRIVER) then
		f.folk:reveal()
		f.folk:sit(BusPlan.DRIVER)
	end
	-- whoever drives sees it in the mirror, everybody else over the wheel
	Hands.look = if driver == me.UserId
		then BusPlan.MIRROR.Position
		else BusPlan.DRIVER.Position + Vector3.new(1, 3.2, 1.6)
	task.spawn(function()
		-- the lamps go out from the back; the one over the wheel lasts longest, so that you see who is there
		for row = 5, 0, -1 do
			if phase ~= "lost" then
				return
			end
			call(deps.bus, "setLamp", row, if row == 0 then 0.6 else 0)
			lampTime[row] = nil :: any
			deps.sound("lampout")
			task.wait(if row == 0 then 0.8 else 0.28)
		end
		if phase == "lost" then
			call(deps.bus, "setSteer", 1)
			call(deps.bus, "setLamp", 0, 0)
			deps.sound("lampout")
			Hud.dark(1, 0.35)
		end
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
			task.wait(2.9)
		end
		if phase == "home" or phase == "lost" then
			Hands.free(false)
			HudEnd.show(d, function()
				Hud.dark(1, 0.25)
				task.wait(0.28)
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
	dist, speed, xServer, hold, pick = t[1], t[2], t[3], t[4], t[5]
end

-- ---------------------------------------------------------------- what can be done in the bus
function Ride.start(d: Deps)
	deps = d
	parts = Parts.new(d.parent, d.bus)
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
		if phase == "road" or phase == "cord" then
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
		dist = math.min(dist + speed * dt, leg.length)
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
	local v = if phase == "road" or phase == "cord" then Rules.SPEED * speed * math.clamp(rest / BRAKE, 0, 1) else 0
	visual += (v - visual) * math.min(1, dt * 6)
	local go = visual * dt
	local studs = ahead(leg.length - before) - ahead(rest)
	local pull = Rules.bend(leg.seed, dist)
	deps.road:setTravel(studs, visual)
	deps.road:setSway(x)
	call(deps.bus, "setSpeed", visual)
	call(deps.bus, "lean", deps.road.pull or pull * speed + steer * 0.4)
	call(deps.bus, "setSteer", if mine then steer else -x * 0.6 - pull * 0.3)

	-- places roll in and out
	local s = stand
	if s and not s.opened and leg.ending == "stop" then
		StopKit.roll(s, -ahead(rest), deps.parent)
	end
	if leg.ending == "depot" and phase == "road" and rest < 9 then
		Depot.at(showDepot(), -ahead(rest))
	elseif phase == "home" and depot then
		Depot.at(depot, 0)
	end
	local o = old
	if o then
		o.z += go
		if o.stand then
			StopKit.roll(o.stand, o.z, deps.parent)
		end
		if o.depot and depot then
			Depot.at(depot, o.z)
		end
		if o.z > 420 then
			if o.stand then
				StopKit.destroy(o.stand)
			end
			if o.depot and not (leg.ending == "depot" and rest < 9) then
				hideDepot(o.depot)
			end
			old = nil
		end
	end
	if s then
		StopKit.step(s, dt)
	end

	-- light
	if dark > 0 then
		dark -= dt
		if dark <= 0 then
			tint.Brightness = 0
		end
	end
	for row, t in lampTime do
		lampTime[row] = t - dt
		if t - dt <= 0 then
			lampTime[row] = nil
			if phase ~= "lost" then
				call(deps.bus, "setLamp", row, 1)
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
		if phase ~= "road" or visual < 1 then
			if not f.drift then
				if phase == "home" then
					StopKit.hurry(f.folk, dt, 10)
					local at: CFrame? = f.folk.root or f.folk.cf
					local pay = payAtDoor
					if pay and f.owes and at and at.X > BusPlan.DOOR.Position.X - 1.5 then
						pay(f)
					end
				else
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
	for id, h in held do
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
			held[id] = nil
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

	Hud.cord((phase == "road" and next(figures) ~= nil and rest > 5 and dist > 3) or phase == "cord")
	if phase == "fork" and choice then
		choice.pick = math.clamp(pick / 0.6, -1, 1)
		choice.small = driver == me.UserId and deps.road.setFork ~= nil
		Hud.fork(choice)
	end
	parts.t += dt
end

return Ride
