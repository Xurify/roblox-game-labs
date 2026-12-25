--!strict
--[[ Ride: hears the rules and turns every word into calls of the parts: figures, crew, places, trouble, dangers, storm, water,
signs, the bus. Decides nothing. What the parts are called and what they can do: docs/contract.md, "The parts, one by one".
  Ride.start(deps), Ride.hear(topic, data), Ride.drive(data), Ride.step(dt)
  Ride.kit                       what every part gets
  Ride.now() -> table            for tests: state, plan, figures, things, shown distance
A function that is missing in a part is skipped, so an unfinished part never stops the game. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Config = require(ReplicatedStorage.Shared.Config)
local Town = require(ReplicatedStorage.Shared.Town)
local Words = require(game:GetService("ReplicatedStorage").Shared.Words)
local Follow = require(ReplicatedStorage.Shared.Sim.Follow)
local Mess = require(ReplicatedStorage.Shared.Sim.Mess)
local Belts = require(script.Parent.Bus.Belts)
local Cosy = require(script.Parent.Cosy)
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)
local SkyWay = require(ReplicatedStorage.Shared.Sim.SkyWay)
local Flight = require(script.Parent.Flight)
local Hatch = require(script.Parent.Hatch)
local Goods = require(script.Parent.Folk.Goods)
local Puff = require(script.Parent.Folk.Puff)
local Hands = require(script.Parent.Hands)
local Later = require(script.Parent.Later)
local Pair = require(script.Parent.Pair)
local Panel = require(script.Parent.Panel)
local Shelf = require(script.Parent.Shelf)
local Offers = require(script.Parent.Shelf.Offers)
local Twist = require(script.Parent.Twist)
local Clues = require(script.Parent.Clues)
local Stories = require(script.Parent.Stories)
local Surface = require(script.Parent.Kit.Surface)

local Ride = {}
Ride.begun = false
Ride.caught = nil :: any
Ride.playing = false -- the title is gone
Ride.heardState = function() end -- set by Main
Ride.yard = false -- in the yard of the depot: walking and using things, but no trip
Ride.kit = nil :: any

local me = Players.LocalPlayer
local v3, cf = Vector3.new, CFrame.new
local OUTWARD = CFrame.Angles(0, math.pi / 2, 0) -- somebody outside who looks at the bus

type Figure = {
	id: number,
	rider: any,
	f: any,
	seat: number?,
	want: string?,
	roll: number?, -- stands on the road at this place (studs since the start) until the bus is there
	base: CFrame?,
	alien: boolean?, -- in its own shape
	holder: number?,
	up: boolean?,
	blanket: boolean?,
	arms: number?, -- by the paw of this user. What else is held: Pair
	friend: number?,
	frozen: number?, -- stiff with cold until then
	out: boolean?, -- it is outside the bus already
	iced: boolean?, -- one block of ice
	ice: Part?,
	asks: boolean?, -- it wants to draw, or needs something for it (Cosy/Sketch)
}
local ON = Config.PART_B
-- the drying rack hangs over the first bench on the left. BusPlan has no place for it yet
local RACK: Vector3 = (BusPlan.SEATS[1].at.Position + BusPlan.SEATS[2].at.Position) / 2 + Vector3.new(-0.3, 4.4, 0)
local D: any -- what Main gives
local state: any = nil
local plan: any = nil
local you: any = nil
local figures: { [number]: Figure } = {}
local things: { [number]: any } = {}
local crew: { [number]: any } = {}
local held: { [number]: number } = {} -- who holds which extinguisher
local helpers: { [number]: number } = {} -- kid -> whom it is getting up
local places: { any } = {} -- rolling along: { place, model, at, parts, off, last }
local shop: any = nil
local shopList: { any } = {}
local tags: { any } = {}
local bolting: { [string]: string } = {}
local cards: { [number]: number } = {} -- id -> spot
local trouble: any = nil
local troubleRoll: any = nil
local visitors: { [string]: any } = {} -- the boss and Benno, while they ride along
local repair: any = nil -- what lies beside the broken bus
local station: any = nil -- the gas station in sight
local stationRoll: any = nil
local danger: any = nil
local dangerInfo: any = nil
local dangerRoll: any = nil
local storm: any = nil
local water: any = nil
local waterLevel: string = "dry"
local standsAt = false
local flight: any = nil
local hatch: any = nil -- the round door at the back, and who comes after the bus (Hatch)
local behind: Figure? = nil -- ... its figure, until it is on board
local signs: any = nil
local tale: any = nil -- the small stories
local GROWN: { [string]: string } = { st5 = "mch", st6 = "mrg", st7 = "boss" } -- Lou, Marge and Arthur Cole tell these three
local twist: any = nil -- cake, bags, misty mirror, wind
local clues: any = nil -- how a fake gives itself away and gets bolder
local shelf: any = nil -- the kids' own things, and what lies on the shelves
local peeks: { any } = {}
local boxPeek: any = nil -- fakes peeking out when the Lost & Found chest is opened
local room = 0 -- how much daylight the curtains keep out
local extra: { any } = {} -- families and others who only stand there
local eyes = 0
local wave = false
local pull: string? = nil
local sticky = 0
local item: string? = nil
local wet = false -- fish ride today: the pump and the jugs are there
local charge: any = { cups = 6, most = 6, ext = {} } -- what is left in the cocoa machine and the extinguishers
local sprays: { [number]: any } = {} -- who lets foam out just now
local myJob: string? = nil
local sung = 0 -- the leg in which we sang

local warned: { [string]: boolean } = {}
-- calls part:name(...) when the part has it
local function call(part: any, name: string, ...: any): any
	local f = part and part[name]
	if type(f) ~= "function" then
		return nil
	end
	local ok, back = pcall(f, part, ...)
	if not ok and not warned[name .. tostring(back)] then
		warned[name .. tostring(back)] = true
		warn(name .. ": " .. tostring(back))
	end
	return if ok then back else nil
end
-- one block of ice, with the kid inside. The block follows the figure
local function iced(fig: any)
	fig.frozen, fig.iced, fig.want = math.huge, true, nil
	call(fig.f, "frozen", 1)
	if fig.ice then
		return
	end
	local p = Instance.new("Part")
	p.Name, p.Material, p.Color = "Ice", Enum.Material.Glass, Color3.fromHex("BDE8F7")
	p.Transparency, p.Reflectance, p.Size = 0.42, 0.06, v3(2.7, 4.1, 2.6)
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.Parent = fig.f.model
	fig.ice = p
end
-- calls part.name(...) without the part itself
local function plainCall(part: any, name: string, ...: any): any
	local f = part and part[name]
	if type(f) ~= "function" then
		return nil
	end
	local ok, back = pcall(f, ...)
	if not ok and not warned[name .. tostring(back)] then
		warned[name .. tostring(back)] = true
		warn(name .. ": " .. tostring(back))
	end
	return if ok then back else nil
end

-- ---------------------------------------------------------------- how far the bus has driven
local odo, speed, sway = 0, 0, 0
local legStart, roadStart = 0, 0
local told = { dist = 0, speed = 0, x = 0, t = 0 }
local function length(i: number): number
	local l = plan and plan.legs[i]
	return if l then l.seconds * BusPlan.DRIVE else 0
end
function Ride.drive(d: any)
	if state and d.leg == state.leg then
		told = { dist = d.dist, speed = d.speed, x = d.x, t = os.clock() }
		state.lead, state.dist = d.lead, d.dist
		state.relieve = d.relieve
		call(storm, "lead", d.lead)
		-- The route strip reads state.lead. Only the stand-in needs the
		-- absolute value here. A jump ticket belongs to hear.lead alone.
		if signs and not signs.jump then
			call(signs, "lead", d.lead)
		end
	end
end
local function moves(): boolean
	return state ~= nil and (state.phase == "road" or state.phase == "caught")
end
local function travel(dt: number)
	if not state then
		return
	end
	if state.phase == "caught" then
		-- the way to the next stop does not get shorter in the storm
		speed += (told.speed - speed) * math.min(1, dt * 3)
		odo += speed * dt
		legStart += speed * dt
	elseif state.phase == "road" then
		local at = legStart + told.dist + told.speed * math.min(os.clock() - told.t, 0.4)
		local before = odo
		speed += (told.speed - speed) * math.min(1, dt * 8)
		odo += speed * dt
		odo += (at - odo) * math.min(1, dt * 5)
		odo = math.max(odo, before)
	elseif state.leg > 0 then
		-- it stands: the last hand's breadth, then snap clean so wheels do not creep
		local target = legStart + told.dist
		local gap = target - odo
		if math.abs(gap) < 0.12 and math.abs(told.speed) < 0.5 then
			odo = target
			speed = 0
		else
			odo += gap * math.min(1, dt * 8)
			speed *= math.max(0, 1 - dt * 8)
			if math.abs(speed) < 0.8 and math.abs(told.speed) < 0.5 then
				speed = 0
			end
		end
	else
		-- in the workshop
		speed *= math.max(0, 1 - dt * 8)
		if math.abs(speed) < 0.5 then
			speed = 0
		end
	end
	local to = if moves() then told.x else 0
	sway += (to - sway) * math.min(1, dt * 7)
end
-- how far something that stands at `at` is away from its place beside the bus
local function away(at: number): Vector3
	local c = call(D.road, "at", at - roadStart, 0)
	if typeof(c) == "CFrame" then
		-- the real road measures from the middle of the bus, the stand-in from the pavement in front of the door
		if D.road.distance then
			return c.Position
		end
		return c.Position - v3(0, BusPlan.GROUND, BusPlan.DOOR.Position.Z)
	end
	return v3(-sway * BusPlan.LANE, 0, -(at - odo))
end
-- a model that was built beside the standing bus and comes along with the road
local function roller(model: Model, at: number): any
	local r = { model = model, at = at, parts = {}, off = {}, last = nil :: Vector3?, n = -1 }
	return r
end
local function roll(r: any)
	local d = away(r.at)
	-- far off the road bends: what is seen from there turns with it
	local whole = if r.turns and D.road.distance then call(D.road, "at", r.at - roadStart, 0) else nil
	local to: CFrame = if typeof(whole) == "CFrame" then whole else CFrame.new(d)
	if r.last and (d - r.last).Magnitude < 0.004 and os.clock() < r.again then
		return
	end
	r.last = d
	-- parts that came later (carved in the background) join in
	if r.again == nil or os.clock() > r.again then
		r.again = os.clock() + 1
		for _, x in r.model:GetDescendants() do
			if x:IsA("BasePart") and not r.off[x] then
				r.off[x] = r.model:GetPivot():ToObjectSpace(x.CFrame)
				table.insert(r.parts, x)
			end
		end
	end
	local list: { CFrame } = {}
	for i, x in r.parts do
		list[i] = to * r.off[x]
	end
	workspace:BulkMoveTo(r.parts, list, Enum.BulkMoveMode.FireCFrameChanged)
	-- a place asks its pivot where it stands: doors, lanterns and families move by themselves and would stay behind otherwise
	r.model.WorldPivot = to
end

-- ---------------------------------------------------------------- figures
local belts: any = nil
local function newFigure(rider: any, at: CFrame): Figure
	local old = figures[rider.id]
	if old then
		old.f:destroy()
	end
	local f = D.folk.new(D.parent, rider.kind, rider.look, {
		home = rider.home,
		costume = rider.costume,
		bowl = Town.airy(rider),
	})
	f.belts = belts ~= nil and Belts.fits(f)
	call(f, "place", at)
	local fig: Figure = { id = rider.id, rider = rider, f = f }
	figures[rider.id] = fig
	return fig
end
-- the paw you hold has the fur of this kid: brothers and sisters are not all of one colour, nor of one kind
local function furOf(fig: Figure): Color3?
	local coat: any = fig.f.info and fig.f.info.coat
	if coat == nil then
		return nil
	end
	local c = (coat :: any)(fig.f.look)
	return if c then c.fur else nil
end
local function drop(id: number)
	local fig = figures[id]
	if fig then
		call(signs, "want", fig.f, nil)
		fig.f:destroy()
		figures[id] = nil
	end
end
-- a kid that will tell something at home wears a red telephone, unless it wants something just now
local function gripes(fig: Figure): { string }?
	for _, r in state.riders do
		if r.rider.id == fig.rider.id then
			return if r.gripes and #r.gripes > 0 then r.gripes else nil
		end
	end
	return nil
end
local function sweet(id: number): boolean
	for _, r in state.riders do
		if r.rider.id == id then
			return r.sweet == true
		end
	end
	return false
end
local function setWant(fig: Figure, want: string?, with: number?)
	fig.want = want
	if want == "shelf" or want == "mine" then
		-- one arm up: up there
		call(fig.f, "want", nil)
		call(fig.f, "wave", 1.8)
	else
		call(fig.f, "want", want)
	end
	if want == "asleep" then
		call(fig.f, "drowsy", false)
		call(fig.f, "asleep", true)
		if fig.seat and not fig.arms then
			call(fig.f, "buckle", true)
		end
	elseif want == "fight" then
		local o = with and figures[with]
		call(fig.f, "fight", o and o.f)
	end
	-- why it shivers is for you to see: the sign is the same
	local shivers = (want == "cold" or want == "sick") and ON.ail and plan ~= nil and plan.trip >= Tune.AIL_FROM
	call(clues, "ail", fig.f, if shivers then want else nil)
	call(
		signs,
		"want",
		fig.f,
		if shivers then "shiver" else want or if fig.asks then "draw" elseif gripes(fig) then "tell" else nil
	)
end
-- nudged awake at its stop and not asleep again
local function woken(id: number): boolean
	for _, r in state.riders do
		if r.rider.id == id then
			return r.woke == true
		end
	end
	return false
end
local cosy: any = nil -- what hums, what hangs, who waves: Cosy
local function toSeat(fig: Figure, from: number, fast: boolean, first: { Vector3 }?)
	local seat = fig.seat :: number
	local way = BusPlan.way(seat)
	local points: { Vector3 } = first or {}
	-- something big lies there: it waits in the aisle beside it
	local taken = {}
	Offers.taken(state, taken)
	for i = from, #way - (if taken[seat] then 1 else 0) do
		table.insert(points, way[i])
	end
	points = Mess.around(points, state.mess, v3)
	if taken[seat] then
		call(fig.f, "walk", points, nil, if fast then BusPlan.KID_RUN else BusPlan.KID_WALK)
		return
	end
	call(fig.f, "walk", points, function()
		call(fig.f, "sit", BusPlan.SEATS[seat].at)
	end, if fast then BusPlan.KID_RUN else BusPlan.KID_WALK)
end
local function position(fig: Figure): Vector3
	local at = fig.f.cf
	return if typeof(at) == "CFrame" then at.Position else fig.f.model:GetPivot().Position
end

local function syncCharge()
	call(D.bus.inside, "cocoaCharge", charge.cups or 6, charge.most or 6)
	local ext = charge.ext or {}
	for id, m in things do
		local pct = ext[tostring(id)]
		if pct ~= nil then
			Goods.setCharge(m, pct / 100)
		end
	end
	if state then
		for _, m in state.crew do
			if m.item == "extinguisher" and m.thing then
				local pct = ext[tostring(m.thing)]
				local level = if pct ~= nil then pct / 100 else 1
				if m.user == me.UserId then
					plainCall(D.crew.paws, "charge", level)
				else
					call(crew[m.user] and crew[m.user].c, "charge", level)
				end
			end
		end
	end
end

local function thingModel(t: any)
	local old = things[t.id]
	if old then
		old:Destroy()
	end
	local m = D.kit.things(t.kind)
	m:PivotTo(cf(BusPlan.THINGS[t.spot]) * CFrame.Angles(0, t.spot * 1.3, 0))
	m.Parent = D.parent
	things[t.id] = m
	if t.kind == "extinguisher" and charge.ext and charge.ext[tostring(t.id)] ~= nil then
		Goods.setCharge(m, charge.ext[tostring(t.id)] / 100)
	end
end
local function hideHeld()
	local gone: { [number]: boolean } = {}
	for _, id in held do
		gone[id] = true
	end
	for id, m in things do
		m.Parent = if gone[id] then nil else D.parent
	end
	local jugs = 3
	for _, m in state.crew do
		jugs -= if m.item == "water" then 1 else 0
	end
	call(D.bus.inside, "jugs", if wet then math.max(0, jugs) else nil)
end

-- what is seen in a paw: a school bag wears the number of the house it belongs to
local function seen(user: number, what: string?): string?
	if what and string.sub(what, 1, 4) == "own_" then
		for _, m in state.crew do
			if m.user == user then
				return shelf:name(m.thing)
			end
		end
	end
	local t = state and state.twist
	local owner = t and t.hands and t.hands[tostring(user)]
	local home = owner and twist and twist.homes[owner]
	local own = what and string.match(what, "^own_(%a+)$")
	if own then
		local m = nil
		for _, x in state.crew do
			m = if x.user == user then x else m
		end
		return Panel.look(own, m and m.thing)
	end
	if what and cosy and cosy.sketch then
		what = cosy.sketch:seen(user, what)
	end
	return if what == "bag" and home then "bag_" .. home else what
end

-- ---------------------------------------------------------------- the crew
local function playerOf(user: number): any
	local p = Players:GetPlayerByUserId(user)
	if p then
		return p
	end
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("User") == user then
			return { UserId = user, Name = m.Name, Character = m }
		end
	end
	return nil
end
-- where somebody of the crew sits: at the wheel, on a bench, or nowhere
local function seatOf(user: number): CFrame?
	if state.driver == user then
		return BusPlan.DRIVER
	end
	for _, m in state.crew do
		if m.user == user and m.seat then
			return BusPlan.SEATS[m.seat].at
		end
	end
	return nil
end
local function syncCrew()
	local here: { [number]: boolean } = {}
	table.clear(held)
	for _, m in state.crew do
		here[m.user] = true
		held[m.user] = if m.item == "extinguisher" then m.thing else nil
		if m.user == me.UserId then
			if item ~= m.item then
				item = m.item
				plainCall(D.crew.paws, "item", seen(m.user, item))
			end
			Hands.driving = state.driver == me.UserId
			continue
		end
		local c = crew[m.user]
		if c and (c.animal ~= m.animal or c.stripe ~= m.stripe) then
			call(c.c, "destroy")
			crew[m.user], c = nil, nil
		end
		if not c then
			local p = playerOf(m.user)
			if p then
				local ok, made = pcall(D.crew.new, D.kit, p, m.animal, m.stripe)
				if ok then
					c = { c = made, animal = m.animal, stripe = m.stripe, player = p }
					crew[m.user] = c
					call(c.c, "sit", seatOf(m.user))
				end
			end
		end
		if c and c.item ~= m.item then
			c.item = m.item
			call(c.c, "carry", seen(m.user, m.item))
		end
		if c and c.badge ~= m.badge then
			c.badge = m.badge
			call(c.c, "badges", m.badge or 0)
		end
		if c and c.hat ~= m.hat then
			c.hat = m.hat
			call(c.c, "hat", m.hat == true)
		end
		if c and c.curled ~= m.curled then
			c.curled = m.curled
			call(c.c, "curl", m.curled)
		end
		call(c and c.c, "courage", m.courage, m.top)
	end
	for user, c in crew do
		if not here[user] then
			call(c.c, "destroy")
			crew[user] = nil
		end
	end
	hideHeld()
	for id, user in helpers do
		if not here[user] then
			helpers[id] = nil
			local fig = figures[id]
			if fig and fig.seat then
				toSeat(fig, #BusPlan.way(fig.seat) - 1, true)
			end
		end
	end
end
-- how brave everybody is: the buttons on the coats and on my own sleeve
local wasCurled = false
local function brave()
	for _, m in state.crew do
		if m.user == me.UserId then
			plainCall(D.crew.paws, "courage", m.courage, m.top)
			plainCall(D.crew.paws, "hat", m.hat == true)
			if m.curled ~= wasCurled then
				wasCurled = m.curled
				Hands.curled = m.curled
				plainCall(D.crew.paws, "curl", m.curled)
			end
		else
			call(crew[m.user] and crew[m.user].c, "courage", m.courage, m.top)
		end
	end
end
local function member(user: number): any
	for _, m in state.crew do
		if m.user == user then
			return m
		end
	end
	return nil
end
-- Where a player stands and holds out a paw, the right one unless left is said, so a kid or fake can walk beside them
local function leaderOf(
	user: number
): (left: boolean?) -> { foot: Vector3, right: Vector3, look: Vector3, hand: Vector3 }
	return function(left: boolean?)
		local s = if left then -1 else 1
		if user == me.UserId then
			local c = me.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			local cam = workspace.CurrentCamera.CFrame
			local flatLook = v3(cam.LookVector.X, 0, cam.LookVector.Z)
			if flatLook.Magnitude < 0.05 then
				flatLook = -Vector3.zAxis
			else
				flatLook = flatLook.Unit
			end
			local right = flatLook:Cross(Vector3.yAxis).Unit
			local groundY = if r
					and math.abs(r.Position.X) < BusPlan.INNER_X + 1.2
					and math.abs(r.Position.Z) < 24.5
				then 0
				else BusPlan.GROUND
			local foot = if r then v3(r.Position.X, groundY, r.Position.Z) else v3(0, 0, 0)
			local hand = foot + right * 1.15 * s + flatLook * 0.55 + v3(0, 2.2, 0)
			return { foot = foot, right = right, look = flatLook, hand = hand }
		end
		local entry = crew[user]
		local p = entry and entry.player
		local c = p and p.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not r then
			return { foot = v3(0, -40, 0), right = Vector3.xAxis, look = -Vector3.zAxis, hand = v3(0, -38, 0) }
		end
		local flatLook = v3(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
		if flatLook.Magnitude < 0.05 then
			flatLook = -Vector3.zAxis
		else
			flatLook = flatLook.Unit
		end
		local right = flatLook:Cross(Vector3.yAxis).Unit
		local groundY = if math.abs(r.Position.X) < BusPlan.INNER_X + 1.2 and math.abs(r.Position.Z) < 24.5
			then 0
			else BusPlan.GROUND
		local foot = v3(r.Position.X, groundY, r.Position.Z)
		local friendHand = call(entry and entry.c, if left then "leftHand" else "rightHand")
		local hand = if typeof(friendHand) == "Vector3"
			then friendHand
			else foot + right * 1.25 * s + flatLook * 0.35 + v3(0, 2.1, 0)
		return { foot = foot, right = right, look = flatLook, hand = hand }
	end
end

-- the kids have seen it
local function laugh()
	for _, fig in figures do
		if fig.seat and not fig.alien and fig.want ~= "asleep" then
			call(fig.f, "giggle")
		end
	end
end

-- ---------------------------------------------------------------- places
local function whoWaits(i: number, at: number, remaining: { [number]: boolean }?)
	local stop = plan.legs[i].stop
	local inLine = 0
	for n, w in stop.waiting do
		if not figures[w.rider.id] and (not remaining or remaining[w.rider.id]) then
			inLine += 1
			local place = if BusPlan.inLine(stop) then inLine else n
			local spot = if place <= 3 then BusPlan.cardSpot(stop, place) else BusPlan.queueSpot(stop, 3, place - 3)
			local fig = newFigure(w.rider, cf(spot) * OUTWARD)
			fig.roll, fig.base = at, cf(spot) * OUTWARD
			-- in a long line not everybody waves at once: every third place does
			if not BusPlan.inLine(stop) or place % 3 == 1 then
				call(fig.f, "wave", 9)
			end
		end
	end
end
local making: { [number]: boolean } = {}
-- empty: only the place. The kids come when the server says "soon", for everybody in the same moment
local function build(i: number, remaining: { [number]: boolean }?, where: number?, empty: boolean?)
	local leg = plan.legs[i]
	local stop = leg.stop
	-- it is being built this moment: wait for it instead of building a second one
	while making[i] and plan.legs[i] == leg do
		task.wait()
	end
	if plan.legs[i] ~= leg then
		return
	end
	for _, p in places do
		if p.leg == i then
			if p.empty and not empty then
				p.empty = false
				whoWaits(i, p.at, remaining)
			end
			return
		end
	end
	local at = where or legStart + length(i)
	if stop.kind == "workshop" then
		if shop then
			-- both gates are shut: the back one goes up when the bus stands before it, the front one opens for the next trip
			call(shop, "gate", 0)
			call(shop, "behind", 1)
			shop.roll = roller(shop.model, at)
			shop.roll.turns = true
			shop.homeAt = function(): number
				return at - roadStart
			end
			shop.model.Parent = D.parent
			table.insert(places, { leg = i, roll = shop.roll, shop = true, at = at })
		end
		return
	end
	making[i] = true
	local ok, place = pcall(D.places.new, D.kit, stop, plan)
	making[i] = nil
	if not ok then
		if not warned.place then
			warned.place = true
			warn("place: " .. tostring(place))
		end
		return
	end
	place.model.Parent = D.parent
	table.insert(
		places,
		{ leg = i, place = place, roll = roller(place.model, at), at = at, stop = stop, empty = empty }
	)
	call(D.road, "arrive", {
		id = stop.place,
		x0 = BusPlan.STOP.x0,
		x1 = BusPlan.STOP.x1,
		z0 = BusPlan.STOP.z0,
		z1 = BusPlan.STOP.z1,
		hole = (place :: any).hole, -- it has a lake of its own
		z = function(): number
			return away(at).Z
		end,
	})
	if not empty then
		whoWaits(i, at, remaining)
	end
	-- and who opens the door
	local home = stop.home or (stop.kind == "lantern" and "lantern")
	-- (a place that brings its own family already has somebody in the door)
	if home and not (place :: any).family then
		local f = D.folk.new(
			D.parent,
			Town.all or (Town.HOMES[home] or Town.HOMES.lantern).kind,
			40,
			{ grown = true, home = home }
		)
		call(f, "wave", 20)
		table.insert(extra, { f = f, base = BusPlan.FRONT_DOOR, at = at })
	end
end
-- The garage is seen from far away: it stands there as soon as its piece of road does, not a few seconds before the bus is there
local FAR = 1100
local stopBuilt = -1
local function homeAhead()
	local n = #plan.legs
	local last = plan.legs[n]
	if not shop or state.leg < 2 or not last or last.stop.kind ~= "workshop" or shop.homeAt then
		return
	end
	local at = nil
	if state.leg == n and (state.phase == "road" or state.phase == "trouble") then
		at = legStart + length(n)
	elseif state.leg == n - 1 and plan.legs[n - 1].land == last.land and state.phase ~= "caught" then
		at = legStart + length(n - 1) + length(n)
	end
	if at and at - odo < FAR and not D.road.waiting then
		build(n, nil, at)
	end
end
-- So is every other stop: 15 s before the bus is there, not 8. Not where something still lies on the road or the water rises
local NEAR = 700
local function stopAhead()
	local l = plan.legs[state.leg]
	if state.phase ~= "road" or not l or l.stop.kind == "workshop" or l.trouble or l.change or D.road.waiting then
		return
	end
	local at = legStart + length(state.leg)
	if at - odo < NEAR and stopBuilt ~= at then
		stopBuilt = at
		task.spawn(build, state.leg, nil, nil, true)
	end
end
local function clearPlaces()
	for _, p in places do
		if p.place then
			call(p.place, "destroy")
		end
	end
	places = {}
	for _, x in extra do
		x.f:destroy()
	end
	extra = {}
end
local function here(): any
	for _, p in places do
		if state and p.leg == state.leg then
			return p.place
		end
	end
	return nil
end

-- ---------------------------------------------------------------- the workshop
-- no tags in the air: name and price stand in the prompt of the thing you look at
local function priceTags()
	if state.phase == "workshop" and shop then
		call(shop, "parts", shopList)
	end
end
local function workshop(on: boolean)
	if not shop then
		return
	end
	if on then
		call(shop, "ready", 0)
		shop.homeAt = nil
		shop.model.Parent = D.parent
		shop.roll = roller(shop.model, odo)
		-- built where it stands: forget where it was rolled to
		shop.model.WorldPivot = CFrame.identity
		for x, at in shop.home do
			x.CFrame = at
		end
		call(shop, "gate", 0)
	end
end

-- Behind the title the bus stands on the evening road: the hall is put away and the road shows a place in the village. false:
-- it is not possible now (the friends are already on the road)
local VIEW = 480
local view = 0
Ride.viewing = false
function Ride.view(on: boolean): boolean
	if on == Ride.viewing then
		return on
	end
	if on then
		if not state or state.phase ~= "workshop" or not shop or not D.road.jump then
			return false
		end
		Ride.viewing, view = true, VIEW
		shop.model.Parent = nil
		call(D.road, "jump", "HILL", 14, 2600, VIEW)
		return true
	end
	Ride.viewing, view = false, 0
	if shop and state.phase == "workshop" then
		shop.model.Parent = D.parent
	end
	local leg = plan.legs[math.max(state.leg, 1)]
	call(D.road, "jump", leg.land, leg.seed, leg.seconds * BusPlan.DRIVE, 0)
	call(D.road, "setBumps", leg.bumps)
	Later.road(leg)
	return false
end

-- ---------------------------------------------------------------- everything from the beginning
-- the few blankets: the pile, what hangs on the rack and what lies about damp
local function showRack()
	local k = state.rack
	local inside = D.bus.inside
	call(inside, "blankets", if k then k.dry else 4)
	call(inside, "rack", if k then k.hang else {}, if k then k.damp else {}, {
		five = state.parts.rack5 == true,
		fan = state.parts.rackfan == true,
		up = state.parts.rackup == true,
	}, k ~= nil and k.aside)
end
-- broom, mop and cloth hang in their places, or somebody has them
local function showTools()
	local out: { [string]: boolean } = {}
	for _, m in state.crew do
		out[m.item or ""] = true
	end
	for name in Mess.TOOLS do
		call(D.bus.inside, "tool", name, not out[name])
	end
end
-- the water that is there: none in the air
local function lake(): string
	return if state.water == nil or state.water == "air" then "dry" else state.water
end
local function dressBus()
	local inside = D.bus.inside
	for n = 1, 10 do
		call(inside, "lamp", n, if state.lamps[n] then 1 else 0)
		call(D.bus, "window", n, if state.windows[n].open then 1 else 0)
		call(inside, "curtain", n, if state.windows[n].curtain then 1 else 0)
	end
	for n, k in state.mugs do
		call(inside, "mug", n, k)
	end
	for _, x in state.missing do
		call(inside, "gone", x.what, x.n, true)
	end
	call(inside, "candy", if ON.calls then state.candy or 0 else 0)
	call(inside, "spots", state.mess)
	call(inside, "switch", state.lit)
	call(inside, "benches", BusPlan.open(state.parts))
	call(belts, "open", BusPlan.open(state.parts))
	for id in state.parts do
		call(D.bus, "part", id, 1)
		call(inside, "part", id, true)
	end
	call(D.bus, "setPaint", state.paint)
	call(D.bus, "setDoor", state.door or wave)
	showRack()
	showTools()
	call(D.bus, "mode", state.water or "dry", 1)
	call(inside, "lever", state.water or "dry")
	call(inside, "cover", state.cloth == true)
end
-- a trip that dives: the bus and the lake need more than on any other day
local function dives(leg: number)
	if not plan then
		return
	end
	call(water, "plan", plan, leg)
	call(hatch, "lock", false)
	for _, l in plan.legs do
		if l.stop.level == "dive" and D.bus.submarine then
			task.spawn(D.bus.submarine, D.bus)
			task.spawn(call, hatch, "lock", true)
			for _, road in plan.legs do
				if road.danger and road.danger.id == "lanternfish" then
					task.spawn((require :: any)(script.Parent.Dangers.LanternFish).load)
				end
			end
			break
		end
	end
end
local function clearWork()
	myJob = nil
	plainCall(D.crew.paws, "work", nil)
	for _, c in crew do
		c.job = nil
		call(c.c, "work", nil)
	end
end
-- the town in the sky takes a while to carve: begin while the trip before it is still on the road
local function skyAhead()
	local near = state.leg >= #plan.legs - 2
	if SkyWay.visits(plan.trip) or near and SkyWay.visits(plan.trip + 1) then
		task.spawn(call, D.road, "load", { "SKY" })
	end
end
-- Sim/Drawing: the case, the pencils and every picture under way
local function sketched(d: any)
	local sketch = cosy and cosy.sketch
	if not sketch then
		return
	end
	call(sketch, "set", state.draw, d.step, d)
	for id, fig in figures do
		local asks = sketch:wish(id)
		if asks ~= (fig.asks == true) then
			fig.asks = asks
			if not fig.want then
				call(signs, "want", fig.f, if asks then "draw" elseif gripes(fig) then "tell" else nil)
			end
		end
	end
end
-- somebody has missed the bus and comes after it
local function comes(rider: any)
	if behind then
		call(hatch, "clear")
	end
	-- a figure of its own: at the next stop somebody may have been put already, in case nobody pulls it in
	local there = figures[rider.id]
	figures[rider.id] = nil
	behind = newFigure(rider, cf(0, BusPlan.GROUND, 80))
	figures[rider.id] = there
	call(hatch, "comes", (behind :: Figure).f, state.mode == "boat")
end
local function everything(d: any)
	local sameTrip = plan ~= nil
		and plan.trip == d.plan.trip
		and plan.seed == d.plan.seed
		and state ~= nil
		and state.phase == d.state.phase
		-- after a lost trip everything is the same but the bus, the kids and the place have to be built anew
		and state.begun == d.state.begun
	local previous = sameTrip and state.leg == d.state.leg and plan.legs[math.max(1, state.leg)]
	plan, state, you = d.plan, d.state, d.you
	call(D.bus, "best", if you.record then you.record.bus else 0)
	Town.all, Town.guests = plan.all, Town.visits(plan)
	wet = Town.wet(plan)
	if twist then
		twist:know(state.riders)
		call(twist, "set", state.twist)
	end
	call(clues, "clear")
	if not sameTrip then
		-- A cold join needs this stop and its riders before any past stops.
		local stops, riders = {}, { { kind = "alien", look = 1 } } :: { any }
		for _, r in state.riders do
			table.insert(riders, r.rider)
		end
		for i = math.max(1, state.leg), #plan.legs do
			local l = plan.legs[i]
			table.insert(stops, l.stop)
			for _, w in l.stop.waiting do
				table.insert(riders, w.rider)
			end
		end
		task.spawn(plainCall, D.places, "load", stops)
		skyAhead()
		task.spawn(plainCall, D.folk, "load", riders)
	end
	local pending = state.bolting or {}
	for id in bolting do
		if not pending[id] or pending[id].step == "bought" then
			call(shop, "carry", id, nil)
		end
	end
	for id, b in pending do
		if b.done > 0 then
			call(shop, "bolt", id, b.done)
		elseif b.carrier and bolting[id] ~= "carried" then
			call(shop, "carry", id, b.carrier)
		end
	end
	bolting = {}
	for id, b in pending do
		bolting[id] = b.step
	end
	if sameTrip and state.phase == "workshop" then
		-- only coins, friends or the road have changed
		syncCrew()
		call(signs, "route", plan, state)
		priceTags()
		call(tale, "sync", state)
		call(tale, "shop", shop)
		call(tale, "handed", you.hand)
		return
	end
	for id in figures do
		drop(id)
	end
	for _, m in things do
		m:Destroy()
	end
	things, held, cards = {}, {}, {}
	clearWork()
	table.clear(helpers)
	dangerInfo, Ride.caught = nil, nil
	clearPlaces()
	if trouble then
		call(trouble, "destroy")
		trouble, troubleRoll = nil, nil
	end
	if danger then
		call(danger, "destroy")
		danger, dangerRoll = nil, nil
	end
	for _, p in peeks do
		p:destroy()
	end
	peeks = {}
	if boxPeek then
		call(boxPeek, "destroy")
		boxPeek = nil
	end
	pull = nil
	legStart = if state.leg > 0 then odo - state.dist else odo
	told = { dist = state.dist, speed = 0, x = 0, t = os.clock() }
	wave = state.waving == true
	call(storm, "wave", if wave then 1 else 0)
	call(storm, "caught", 0)
	call(signs, "caught", nil)
	call(D.road, "leave")
	local leg = plan.legs[math.max(state.leg, 1)]
	local sameRoad = previous
		and previous.seed == leg.seed
		and previous.land == leg.land
		and previous.seconds == leg.seconds
	roadStart = legStart
	call(water, "flood", plan.flood)
	waterLevel = state.water or "dry"
	call(water, "set", lake(), 0)
	dives(math.max(state.leg, 1))
	for _, n in state.leaks or {} do
		call(water, "leak", n, true)
	end
	if state.charge then
		charge = state.charge
	end
	call(D.road, "setSink", (BusPlan.SINK :: any)[state.water or "dry"], 0)
	call(D.bus, "blimp", SkyWay.visits(plan.trip))
	local swims = false
	for _, l in plan.legs do
		local to = if l.change then l.change.to else l.water
		swims = swims or to == "boat" or to == "roofs" or l.water == "boat" or l.water == "roofs"
	end
	D.bus.swims = swims
	call(D.bus, "aloft", state.blimp, state.sacks)
	call(hatch, "clear")
	behind = nil
	call(hatch, "open", state.hatch == true)
	if state.late then
		comes(state.late.rider)
		if state.late.step == "rope" then
			call(hatch, "rope")
		end
	end
	for _, s in state.riders do
		local fig = newFigure(s.rider, BusPlan.SEATS[s.seat].at)
		fig.seat = s.seat
		call(fig.f, "sit", BusPlan.SEATS[s.seat].at, true)
		call(fig.f, "mood", s.mood)
		if s.blanket then
			fig.blanket = true
			call(fig.f, "receive", "blanket", true)
		end
		if s.water then
			call(fig.f, "fill", s.water)
		end
		if s.bowl then
			call(fig.f, "bowl", true, nil, true)
		end
		if s.walkie then
			call(fig.f, "walkie", s.walkie)
		end
		if s.want or s.gripes and #s.gripes > 0 then
			setWant(fig, s.want, s.with)
		end
		fig.up = s.up
		if s.woke then
			call(fig.f, "buckle", false)
			call(fig.f, "drowsy", true)
		end
		if s.bag then
			(fig :: any).bag = s.bag
			call(fig.f, "bag", s.bag)
		end
		if s.arms then
			Pair.seen(fig, s)
		end
		if s.frozen then
			if s.iced then
				task.defer(iced, fig)
			else
				fig.frozen = os.clock() + s.frozen
				call(fig.f, "frozen", 1)
				call(signs, "ring", fig.f, s.frozen)
			end
		end
	end
	Ride.hear("shelf", state.shelf)
	for _, c in table.clone(state.checks or {}) do
		Ride.hear("check", { id = c.id, by = c.by, on = true, card = c.card })
	end
	for _, t in state.things do
		thingModel(t)
	end
	if state.charge then
		charge = state.charge
	end
	dressBus()
	syncCrew()
	Later.set(state, plan)
	syncCharge()
	workshop(state.phase == "workshop")
	if shop and state.phase ~= "workshop" then
		shop.homeAt = nil
		shop.model.Parent = nil
	end
	if state.phase == "stop" then
		local remaining = {}
		for _, w in state.waiting or {} do
			remaining[w.rider.id] = true
		end
		for _, c in state.spots or {} do
			remaining[c.id] = true
		end
		build(state.leg, remaining)
		call(here(), "arrived")
		Ride.hear("cards", { spots = state.spots or {} })
	elseif state.phase == "road" and length(state.leg) - state.dist < BusPlan.DRIVE * 8 then
		build(state.leg)
	end
	call(D.road, "raise", nil)
	if state.phase == "trouble" and state.work then
		local work = state.work
		Ride.hear("trouble", { id = work.id, on = true })
		Ride.hear("work", { job = "work", done = work.done, by = {} })
	end
	if state.caught then
		Ride.hear("caught", state.caught)
	end
	if state.bold and state.bold.at then
		local bold = table.clone(state.bold)
		bold.on = true
		Ride.hear("bold", bold)
	end
	if state.danger then
		local sign = table.clone(state.danger)
		sign.at = state.danger.position
		sign.step = "sign"
		Ride.hear("danger", sign)
		if state.danger.step == "here" then
			local hereNow = table.clone(sign)
			hereNow.step = "here"
			Ride.hear("danger", hereNow)
		end
	end
	for _, s in state.riders do
		if s.helps then
			Ride.hear("help", { id = s.rider.id, user = s.helps })
		elseif s.up and not s.arms then
			Ride.hear("up", { id = s.rider.id, asleep = s.want == "asleep" })
		end
	end
	Ride.hear("aliens", state)
	call(cosy, "everything", state)
	if state.draw then
		sketched({ all = state.draw })
	end
	call(tale, "sync", state)
	call(tale, "shop", shop)
	call(tale, "handed", you.hand)
	call(signs, "route", plan, state)
	priceTags()
	brave()
	Panel.everything()
	Panel.friends()
	Hands.driving = state.driver == me.UserId
	Ride.begun = true
	-- Loading a landscape can yield. Never let an old snapshot overwrite newer crew or riders.
	-- Replaying the current road makes a bank of transition mist only for the rejoining friend.
	if Ride.viewing then
		if state.phase == "workshop" then
			-- the title is still up: the road stays where it is, the hall stays away
			shop.model.Parent = nil
			return
		end
		Ride.viewing, view, sameRoad = false, 0, false
	end
	local function lay()
		if not sameRoad and state.leg > 0 and D.road.jump then
			call(D.road, "jump", leg.land, leg.seed, leg.seconds * BusPlan.DRIVE, state.dist)
		elseif not sameRoad then
			call(D.road, "setLeg", leg.land, leg.seed, leg.seconds * BusPlan.DRIVE, leg)
		end
		if state == d.state and plan.legs[math.max(state.leg, 1)] == leg then
			call(D.road, "setBumps", leg.bumps)
			Later.road(leg)
		end
	end
	if state.phase == "workshop" then
		task.spawn(lay) -- the gate is shut: nobody waits at the wet windscreen for hills that cannot be seen
	else
		call(D.road, "wait", leg.land)
		lay()
	end
end

-- ---------------------------------------------------------------- what the server says
local hear: { [string]: (any) -> () } = {}
Ride.heard = hear
hear.state = everything
function hear.phase(d)
	if Ride.viewing and d.phase ~= "workshop" then
		task.spawn(Ride.view, false) -- a friend drives off while the title is still up here
	end
	clearWork()
	local before, previous = state.phase, state.leg
	state.phase, state.leg, state.since = d.phase, d.leg, d.since
	state.hurry, state.leaving = nil, nil
	if d.phase == "road" and d.leg ~= previous then
		local prevStopAt = if previous > 0 then legStart + length(previous) else odo
		-- whoever has a seat is not left behind, whatever held it up on its way in;
		-- whoever was left outside at the stop rolls away with the stop scenery
		for _, fig in figures do
			local loose = fig.arms or fig.out or fig.alien or (fig :: any).loo
			if fig.seat and not loose and math.abs(position(fig).X) > BusPlan.INNER_X + 1.5 then
				call(fig.f, "sit", BusPlan.SEATS[fig.seat].at, true)
			elseif not fig.seat and not fig.alien and not fig.roll then
				fig.roll = prevStopAt
				fig.base = cf(position(fig)) * OUTWARD
			end
		end
		for _, e in extra do
			if not e.at and not e.gone and e.f and e.f.root then
				e.at = prevStopAt
				e.base = e.f.root
			end
		end
		-- a new leg begins where the last one ended
		legStart = if previous > 0 then legStart + length(previous) else odo
		roadStart = legStart
		told = { dist = 0, speed = told.speed, x = told.x, t = os.clock() }
		local leg = plan.legs[d.leg]
		call(D.road, "wait", leg.land)
		call(D.road, "leave")
		skyAhead()
		if before ~= "workshop" or d.leg ~= 1 then
			call(D.road, "setLeg", leg.land, leg.seed, leg.seconds * BusPlan.DRIVE, leg)
			dives(d.leg)
			call(D.road, "setBumps", leg.bumps)
			Later.road(leg)
		end
		if before == "workshop" then
			call(signs, "hide", "ticket") -- the report is put away when the bus drives out, not before
			D.kit.moment("leave")
			call(shop, "gate", 1)
			table.insert(places, { leg = 0, roll = shop and shop.roll, shop = true, at = legStart })
			for _, t in tags do
				plainCall(t, "remove")
			end
			tags = {}
		end
	end
	if d.phase == "stop" then
		state.waiting, state.spots = nil, {} -- until the first cards are told, the plan counts
		told = { dist = length(d.leg), speed = 0, x = 0, t = os.clock() }
		D.kit.moment("arrive", { stop = plan.legs[d.leg].stop })
		build(d.leg)
		call(here(), "arrived")
		call(here(), "greet", {})
	elseif d.phase == "caught" then
		D.kit.moment("caught")
	elseif d.phase == "over" then
		call(storm, "caught", 0)
		call(signs, "caught", nil)
	end
	if before == "caught" and d.phase == "road" then
		D.kit.moment("free")
	end
	call(signs, "route", plan, state)
	hear.guests()
end
function hear.soon(d)
	task.spawn(build, d.leg)
end
function hear.door(d)
	state.door = d.open
	call(D.bus, "setDoor", d.open or wave)
	D.kit.sound(if d.open then "bus_door_open" else "bus_door_shut", BusPlan.DOOR.Position)
	if not d.open then
		call(here(), "leaving")
	end
end
function hear.cards(d)
	cards = {}
	state.spots = d.spots
	state.waiting = d.waiting or state.waiting
	local stop = plan.legs[state.leg].stop
	local onSpot: { [number]: boolean } = {}
	for _, c in d.spots do
		cards[c.id] = c.spot
		onSpot[c.id] = true
	end
	local line = 0
	for _, w in stop.waiting do
		local fig = figures[w.rider.id]
		if fig and not fig.seat and not fig.alien then
			local spot = cards[fig.id]
			local at = if spot then BusPlan.cardSpot(stop, spot) else BusPlan.queueSpot(stop, #d.spots, line + 1)
			if not spot then
				line += 1
			end
			fig.roll = nil
			if (position(fig) - at).Magnitude > 0.6 then
				local calm = BusPlan.inLine(stop)
				if calm then
					call(fig.f, "walk", { at }, nil, BusPlan.KID_WALK - (spot or line) % 3 * 0.5)
					call(fig.f, "turn", at - v3(9, 0, 0))
				end
				call(fig.f, "walk", { at }, function()
					-- let on while it still walked up: `place` would wipe its way to the seat, and it would stay on the kerb
					if not fig.seat then
						call(fig.f, "place", cf(at) * OUTWARD)
					end
				end, 7)
			end
			if spot and not (fig :: any).card then
				(fig :: any).card = true
				local paper = call(signs, "card", w.card)
				if paper then
					call(fig.f, "card", paper)
				end
			end
		end
	end
end
-- where somebody looks from: my own eyes, or the head of a friend
local function eyesOf(user: number): Vector3?
	if user == me.UserId then
		return workspace.CurrentCamera.CFrame.Position
	end
	local p = playerOf(user)
	local c = p and p.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	return if root then root.Position + v3(0, 1.8, 0) else nil
end
-- whose card I look at: since when, and when I last had that kid in front of me
local looking = { from = 0, seen = 0 }
-- somebody wants to see the card of a kid in its seat. It is up as long as anybody looks
function hear.check(d)
	if d.on and d.by == me.UserId then
		looking.from, looking.seen = os.clock(), os.clock()
	end
	local fig: any = figures[d.id]
	if not fig then
		return
	end
	local by: number?, card = nil, nil
	for _, c in state.checks or {} do
		if c.id == d.id then
			-- it looks at whoever came first, at me before the others
			if not by or c.by == me.UserId then
				by, card = c.by, c.card
			end
		end
	end
	if not by or not card then
		fig.shows = nil
		call(fig.f, "card", nil)
		return
	end
	local new = not fig.shows
	fig.shows = by
	if not new then
		return
	end
	local paper = call(signs, "card", card)
	if not paper or not fig.seat then
		return
	elseif fig.frozen or fig.rider.costume then
		paper:Destroy() -- no paw free to hold it up: the big one on the screen is enough
		return
	end
	paper:ScaleTo(0.9)
	-- on the side where nobody sits beside it
	local seat = BusPlan.SEATS[fig.seat].at
	local mate = BusPlan.SEATS[if fig.seat % 2 == 1 then fig.seat + 1 else fig.seat - 1]
	local left = mate ~= nil and seat:PointToObjectSpace(mate.at.Position).X > 0
	call(fig.f, "card", paper, if left then -1 else 1, function(): Vector3?
		return if fig.shows then eyesOf(fig.shows) else nil
	end)
end
-- the one whose card I look at just now
local function myLook(): any
	for _, c in if state then state.checks or {} else {} do
		if c.by == me.UserId then
			return c
		end
	end
	return nil
end
function hear.board(d)
	for _, seated in state.riders do
		if seated.rider.id == d.rider.id then
			return
		end
	end
	-- Record the seated rider before newFigure() can yield for mesh carving so Follow.hear keeps wishes/up in sync.
	local seated: any = { rider = d.rider, seat = d.seat, mood = 0.7 }
	table.insert(state.riders, seated)
	call(signs, "route", plan, state)
	if d.how == "hatch" and behind and behind.id == d.rider.id then
		-- it hangs at the rope already. Whatever was put at the next stop for it goes away
		drop(d.rider.id)
		call(hatch, "board")
		figures[d.rider.id], behind = behind, nil
	end
	local fig = figures[d.rider.id] or newFigure(d.rider, BusPlan.STEP_OUT * OUTWARD)
	fig.seat, fig.roll = d.seat, nil
	call(fig.f, "card", nil)
	if seated.want then
		setWant(fig, seated.want, seated.with)
	end
	if seated.water then
		call(fig.f, "fill", seated.water)
	end
	if seated.bowl then
		call(fig.f, "bowl", true, nil, true)
	end
	if seated.up then
		fig.up = true
	end
	if seated.arms then
		Pair.seen(fig, seated)
	end
	D.kit.sound("kid_board", position(fig))
	if d.how == "hatch" then
		-- over the step, through the round hole, and up the aisle
		local inside = BusPlan.BACK_LOCK.Position - v3(0, 0, 2.6)
		call(fig.f, "jump", position(fig), inside, 0.6, function()
			if fig.seat then
				toSeat(fig, 4, true)
			end
		end)
	elseif d.how == "jump" then
		call(fig.f, "jump", position(fig), BusPlan.IN, 0.7, function()
			if fig.seat then
				toSeat(fig, 3, true)
			end
		end)
	elseif fig.seat then
		toSeat(fig, 1, d.how ~= "walk", BusPlan.lineOn(plan.legs[state.leg].stop, position(fig)))
	end
end
function hear.miss(d)
	local fig = figures[d.id]
	if fig then
		D.kit.sound("kid_miss", position(fig))
		call(fig.f, "wave", 6)
	end
end
function hear.up(d)
	local fig = figures[d.id]
	if fig and fig.seat then
		fig.up = true
		if not d.asleep then
			call(fig.f, "up")
			local way = BusPlan.way(fig.seat)
			call(fig.f, "walk", { way[#way] })
		end
	end
end
-- nudged at its own stop: a start, a look round, the belt open, and now it wants a hand
function hear.woke(d)
	local fig = figures[d.id]
	if not fig then
		return
	end
	fig.want = nil
	call(signs, "want", fig.f, nil)
	call(fig.f, "want", nil)
	call(fig.f, "start", "wake")
	call(fig.f, "drowsy", true)
	D.kit.sound("kid_yawn", position(fig))
	D.kit.moment("woke", d)
	task.delay(1.1, function()
		if figures[d.id] == fig and woken(d.id) and not fig.arms then
			call(fig.f, "buckle", false)
		end
	end)
end
-- The way from the pavement into the house. At the dock it goes on to the end of the boards, and from there into the water
local function toHouse(): { Vector3 }
	local place: any = here()
	return if place and place.edge
		then { place:at(CFrame.new(place.edge)).Position }
		else { BusPlan.FRONT_DOOR.Position }
end
local function goesIn(x: any)
	local place: any = here()
	if not place or not place.jump then
		x.gone = true
		return
	end
	local to = place:at(CFrame.new(place.jump)).Position
	call(x.f, "hop", to, 0.75)
	task.delay(0.6, function()
		D.kit.sound("water_puddle", to)
	end)
	task.delay(0.8, function()
		x.gone = true
	end)
end
function hear.off(d)
	local fig = figures[d.id]
	for i, s in state.riders do
		if s.rider.id == d.id then
			table.remove(state.riders, i)
			break
		end
	end
	table.insert(state.home, d.id)
	call(signs, "route", plan, state)
	if not fig then
		return
	end
	figures[d.id] = nil
	call(signs, "want", fig.f, nil)
	call(fig.f, "clear")
	if fig.out then
		-- it is outside already: given into somebody's arms, or it woke in the rain and walks the last steps
		local x = { f = fig.f, walks = true, gone = false }
		table.insert(extra, x)
		D.kit.sound("kid_off", position(fig))
		if (fig :: any).given then
			task.delay(if (here() :: any or {}).jump then 3 else 4.4, goesIn, x)
		else
			call(fig.f, "walk", toHouse(), function()
				goesIn(x)
			end, BusPlan.KID_WALK)
		end
		return
	end
	local way = BusPlan.way(fig.seat or 1)
	local points = {}
	for i = #way, 1, -1 do
		table.insert(points, way[i])
	end
	points = Mess.around(points, state.mess, v3)
	for _, at in toHouse() do
		table.insert(points, at)
	end
	local x = { f = fig.f, walks = true, gone = false }
	table.insert(extra, x)
	D.kit.sound("kid_off", position(fig))
	if d.how == "lock" and hatch and hatch.made then
		-- down there one swims home: up the aisle to the back, out through the lock, round the bus to the door
		local aisle = way[#way - 1]
		call(hatch, "leave", fig.f, { way[#way], aisle }, function()
			if fig.f.gone then
				return
			end
			local rest = toHouse()
			if not call(cosy, "leaves", d, fig, rest, function()
				goesIn(x)
			end) then
				call(fig.f, "walk", rest, function()
					goesIn(x)
				end, BusPlan.KID_RUN)
			end
		end)
		return
	end
	if call(tale, "takes", fig.rider.kid, fig.f, points, function()
		goesIn(x)
	end) then
		return -- a story needs it outside for a moment
	end
	local function home()
		goesIn(x)
	end
	if not call(cosy, "leaves", d, fig, points, home) then
		call(fig.f, "walk", points, home, BusPlan.KID_RUN)
	end
end
-- Sim/Hum, Sim/Lull, Sim/Keepsakes
function hear.hum(d)
	call(cosy, "hum", d)
end
function hear.lull(d)
	if d.step == "road" then
		-- this road is an easy one: its bumps lie somewhere else, its tree further back
		local leg = plan.legs[d.leg]
		if leg then
			leg.bumps = d.bumps
			if leg.trouble and d.trouble then
				leg.trouble.at = d.trouble
			end
		end
		return
	end
	call(cosy, "lull", d)
end
function hear.draw(d)
	sketched(d)
end
function hear.pane(d)
	call(cosy, "pane", d)
end
function hear.keeps(d)
	state.keeps = d.list
	call(cosy, "keeps", d.list)
end
function hear.bye(d)
	call(here(), "bye")
	call(cosy, "bye", d, figures[d.id])
end
-- who stands in the door here: its own family, or somebody who came with the place
local function family(): any
	for _, p in places do
		if p.leg == state.leg and p.place and p.place.family then
			return p.place.family
		end
	end
	for _, x in extra do
		if x.base == BusPlan.FRONT_DOOR and not x.gone then
			return x.f
		end
	end
	return nil
end
function hear.gripe(d)
	local fig = figures[d.id]
	if fig and not fig.want then
		call(signs, "want", fig.f, if #d.list > 0 then "tell" else nil)
	end
end
function hear.candy(d)
	local fig = d.id and figures[d.id]
	if fig then
		if d.fake then
			call(fig.f, "receive", "candy", false)
			D.kit.sound("alien_odd", position(fig), 0.7)
		else
			call(fig.f, "receive", "candy", true)
			D.kit.sound("kid_give", position(fig))
		end
	end
	if d.left ~= nil then
		call(D.bus.inside, "candy", d.left)
	end
end
-- it tells at home how the ride was: the face in the door changes at once, the telephone rings later
function hear.complain(_)
	task.delay(2.4, function()
		local f = family()
		if not f or f.gone then
			return
		end
		call(f, "want", "angry")
		call(signs, "want", f, "tell")
		task.delay(9, function()
			call(signs, "want", f, nil)
			if not f.gone then
				call(f, "want", nil)
			end
		end)
	end)
end
function hear.call(d)
	call(signs, "record", d.n)
	D.kit.sound(if d.less then "boss_tick" else "boss_cross")
end
-- takes a kid by the hand (sleeping kids wake up and walk beside you)
function hear.lift(d)
	local fig = figures[d.id]
	if not fig then
		return
	end
	call(fig.f, "asleep", false)
	call(signs, "want", fig.f, nil)
	Pair.lifted(fig, d)
	if d.over then
		return
	end
	D.kit.sound("kid_lift", position(fig))
	if d.by == me.UserId then
		D.kit.moment("lift", d)
	end
end
-- lets go of a kid's hand. how: "door" to their parent, "seat" back on a bench, "rain" outside
function hear.lay(d)
	local fig = figures[d.id]
	if not fig then
		return
	end
	Pair.free(fig)
	call(fig.f, "carried", nil)
	if d.how == "door" then
		call(fig.f, "drowsy", false)
		fig.out, fig.want = true, nil
		(fig :: any).given = true
		-- Walked right up to their parent: wave or hug on their own feet (nobody is lifted)
		local parentFig = family()
		if parentFig then
			local place: any = here()
			-- (the mother at the dock stands in the water: they meet at the edge)
			local root: CFrame = if place and place.hand
				then place:at(place.hand) * CFrame.Angles(0, math.pi, 0)
				else parentFig.root or BusPlan.FRONT_DOOR
			-- in front of it, on the side of the other parent, both looking at the bus
			local side = 1
			local other: any = place and place.father
			if other and other ~= parentFig and other.root then
				side = if root:PointToObjectSpace(other.root.Position).X >= 0 then 1 else -1
			end
			-- two came at the same time: the second one stands beside the first, not in it
			local before = 0
			for _, o in figures do
				before += if o ~= fig and (o :: any).given and (position(o) - root.Position).Magnitude < 8 then 1 else 0
			end
			side *= 1 + before * 1.9
			call(fig.f, "walk", { (root * cf(side * 0.95, 0, -1.35)).Position }, function()
				call(fig.f, "turn", (root * cf(side * 0.95, 0, -9)).Position)
				call(fig.f, "wave", 2.4)
				call(parentFig, "pat", fig.f, 3.2)
				local waves: any = place and place.waved
				if waves == parentFig then
					call(waves, "greet", 2.6, side > 0)
				elseif waves then
					call(waves, "greet", 2.6)
				else
					call(parentFig, "nod")
				end
			end, BusPlan.KID_RUN)
		else
			call(fig.f, "place", BusPlan.FRONT_DOOR * cf(0, 0, -1.8) * CFrame.Angles(0, math.pi, 0))
			call(fig.f, "wave", 2.4)
		end
		D.kit.moment("handover", d)
		D.kit.sound("kid_give", BusPlan.FRONT_DOOR.Position)
	elseif d.how == "rain" then
		setWant(fig, nil)
		call(fig.f, "asleep", false)
		call(fig.f, "place", cf(d.at.X, BusPlan.GROUND, d.at.Z) * OUTWARD)
		call(fig.f, "sulk")
		D.kit.sound("kid_wet", d.at)
		if d.home then
			fig.out = true
		else
			toSeat(fig, 1, true)
		end
	else
		fig.seat = d.seat or fig.seat
		toSeat(fig, #BusPlan.way(fig.seat or 1) - 1, false)
		D.kit.sound("kid_lay", position(fig))
	end
end
-- it slept through its stop: Lantern House has a bed
function hear.stays(d)
	local fig = figures[d.id]
	if fig then
		fig.up = nil
	end
end
-- ---------------------------------------------------------------- stiff with cold
function hear.frozen(d)
	local fig = figures[d.id]
	if not fig then
		return
	end
	fig.frozen = os.clock() + d.seconds
	call(fig.f, "frozen", 1)
	call(signs, "ring", fig.f, d.seconds)
	D.kit.sound("kid_frozen", position(fig))
	D.kit.moment("frozen", d)
end
local function sneeze(fig: any)
	call(fig.f, "sneeze")
	D.kit.sound("kid_sneeze", position(fig))
end
local function stepIce(fig: any)
	local at: Vector3 = position(fig)
	local _, yaw = fig.f.model:GetPivot():ToOrientation()
	fig.ice.CFrame = cf(at) * CFrame.Angles(0, yaw, 0) * cf(0, 1.75, 0)
end
-- something warm: the frost goes little by little
function hear.thawing(d)
	local fig = figures[d.id]
	if fig and fig.ice then
		fig.ice.Transparency = 0.42 + 0.4 * d.k
	elseif fig then
		call(fig.f, "frozen", 1 - 0.6 * d.k)
	end
end
function hear.thaw(d)
	local fig = figures[d.id]
	if not fig then
		return
	end
	if d.late then
		iced(fig)
		for _, id in d.caught do
			call(figures[id] and figures[id].f, "sniffle", true)
		end
	else
		fig.frozen, fig.iced = nil, nil
		if fig.ice then
			fig.ice:Destroy()
			fig.ice = nil
		end
		call(fig.f, "frozen", 0.4)
		task.delay(1.2, function()
			call(fig.f, "frozen", 0)
		end)
	end
	call(signs, "ring", fig.f, nil)
	if d.late then
		D.kit.sound("kid_frozen", position(fig))
		for i, id in d.caught do
			task.delay(1.2 + i * 0.8, function()
				if figures[id] then
					sneeze(figures[id])
				end
			end)
		end
	else
		D.kit.sound("kid_warm", position(fig))
		D.kit.moment("thaw", d)
	end
end
function hear.sneeze(d)
	if figures[d.id] and figures[d.id].seat then
		sneeze(figures[d.id])
	end
end
-- ---------------------------------------------------------------- the kid in the costume
-- where a thing belongs: there is a clean patch now, or it is back
local function patch(what: string, n: number?, taken: boolean)
	call(D.bus.inside, "gone", what, n, taken)
	if what == "extinguisher" and n then
		if taken then
			for i, t in state.things do
				if t.id == 100 + n then
					table.remove(state.things, i)
					break
				end
			end
			if things[100 + n] then
				things[100 + n]:Destroy()
				things[100 + n] = nil
			end
		else
			local t = { id = 100 + n, kind = "extinguisher", spot = n }
			table.insert(state.things, t)
			thingModel(t)
		end
	end
end
function hear.take(d)
	local fig = figures[d.id]
	table.insert(state.missing, { what = d.what, n = d.n, id = d.id })
	if not fig or not fig.seat then
		patch(d.what, d.n, true)
		return
	end
	(fig :: any).bag = d.what
	-- it trots there, giggles, and trots back
	local seat = BusPlan.SEATS[fig.seat].at
	local to = BusPlan.stand(v3(d.at.X, 0, math.clamp(d.at.Z, -14, 19)))
	local way = BusPlan.way(fig.seat)
	local front, aisle = way[#way], way[#way - 1]
	call(fig.f, "up")
	call(fig.f, "walk", { front, aisle, v3(0, 0, to.Z), to }, function()
		patch(d.what, d.n, true)
		call(fig.f, "giggle")
		call(fig.f, "bag", d.what)
		D.kit.sound("thief_take", to)
		call(fig.f, "walk", { v3(0, 0, to.Z), aisle, front }, function()
			if fig.seat and not fig.up then
				call(fig.f, "sit", seat)
			end
		end, BusPlan.KID_RUN)
	end, BusPlan.KID_RUN)
end
local function unmiss(what: string, n: number?)
	for i, x in state.missing do
		if x.what == what and x.n == n then
			table.remove(state.missing, i)
			break
		end
	end
end
function hear.back(d)
	local fig = figures[d.id]
	unmiss(d.what, d.n)
	patch(d.what, d.n, false)
	if fig then
		(fig :: any).bag = nil
		call(fig.f, "bag", nil)
		D.kit.sound("thief_back", position(fig))
	end
end
function hear.empty(d)
	local fig = figures[d.id]
	if fig then
		call(fig.f, "offended")
		D.kit.sound("kid_wrong", position(fig))
	end
end
-- slowly to the door, and the bag bumps against every bench
function hear.sneak(d)
	local fig = figures[d.id]
	if not fig or not fig.seat then
		return
	end
	local way = BusPlan.way(fig.seat)
	local points, far = {}, 0
	for i = #way - 1, 1, -1 do
		table.insert(points, way[i])
		far += (way[i] - way[i + 1]).Magnitude
	end
	fig.out = true
	(fig :: any).sneaks = true
	call(fig.f, "walk", points, nil, far / d.seconds)
end
function hear.lost(d)
	for _, x in state.missing do
		if x.what == d.what and x.n == d.n then
			x.id = nil
		end
	end
	D.kit.sound("thief_gone")
end
function hear.seat(d)
	local fig = figures[d.id]
	if fig then
		fig.seat = d.seat
		-- gets up, so that two sisters can sit side by side, or because its place is free of what lay there
		if d.over or shelf and shelf.stands[d.id] then
			toSeat(fig, #BusPlan.way(d.seat) - 1, false)
			if shelf then
				shelf.stands[d.id] = nil
			end
			return
		end
		call(fig.f, "sit", BusPlan.SEATS[d.seat].at)
	end
end
function hear.want(d)
	local fig = figures[d.id]
	if fig then
		setWant(fig, d.want, d.with)
		if d.gave then
			call(fig.f, "sulk")
		end
	end
end
function hear.care(d)
	local fig = figures[d.id]
	if fig then
		D.kit.sound("kid_care", position(fig))
		if d.item == "blanket" or d.item == "cocoa" or d.item == "medicine" then
			call(fig.f, "receive", d.item, true)
			fig.blanket = fig.blanket or d.item == "blanket"
		elseif d.item == "own" then
			call(fig.f, "proud")
		elseif d.item == "heat" then
			call(fig.f, "giggle")
		elseif d.item == "water" then
			call(fig.f, "receive", "water", true)
		end
	end
end
-- the bowl of a fish: 3 full, 2 half, 1 the last inch
function hear.water(d)
	local fig = figures[d.id]
	if fig then
		call(fig.f, "fill", d.level)
		if d.level == 3 then
			D.kit.sound("bowl_fill", position(fig))
		end
	end
end
-- its blanket is wet through: off it goes
function hear.kicked(d)
	local fig = figures[d.id]
	if fig and fig.blanket then
		fig.blanket = nil
		call(fig.f, "clear", "blanket")
	end
end
-- a kid that lives under water and is no fish puts on its bowl of air
function hear.bowl(d)
	local fig = figures[d.id]
	if fig then
		local by = d.by and figures[d.by]
		call(fig.f, "bowl", d.on == true, by and by.f)
		if d.on then
			D.kit.sound("clink", position(fig))
		end
	end
end
-- the toy walkie-talkie: in one paw, on both open paws, at an ear, or away. The one who hums is Benno
function hear.walkie(d)
	local fig = figures[d.id]
	if not fig then
		return
	end
	call(fig.f, "walkie", d.how, d.nika)
	if d.play == "song" then
		call(fig.f, "hums", "cow")
	elseif d.play then
		call(fig.f, "crackle")
	end
end
function hear.rack(d)
	local old = state.rack
	state.rack = d
	showRack()
	if old and #d.damp > #old.damp then
		D.kit.sound("blanket_off", BusPlan.damp(d.damp[#d.damp]))
	elseif old and #d.hang > #old.hang then
		D.kit.sound("rack_hang", RACK)
	elseif old and #d.hang < #old.hang then
		D.kit.sound("rack_dry", RACK)
	elseif old and d.aside and not old.aside then
		D.kit.sound("rack_aside", RACK)
	end
end
-- that was the wrong thing for it
function hear.ail(d)
	local fig = figures[d.id]
	if fig then
		D.kit.sound("kid_whimper", position(fig))
		call(fig.f, "offended")
	end
end
function hear.odd(d)
	local fig = figures[d.id]
	if fig then
		D.kit.sound("alien_odd", position(fig))
		call(fig.f, "receive", d.item, false)
	end
end
function hear.moods(d)
	for id, k in d do
		local fig = figures[tonumber(id) or 0]
		if fig then
			call(fig.f, "mood", k)
		end
	end
end
function hear.pop(d)
	local fig = figures[d.id]
	if not table.find(state.cards, d.card) then
		table.insert(state.cards, d.card)
	end
	if fig then
		fig.alien, fig.roll = true, nil
		call(fig.f, "card", nil)
		D.kit.sound("alien_plop", position(fig))
		D.kit.moment("plop")
		call(fig.f, "plop")
		-- over your head into the bus
		local from = position(fig)
		task.delay(0.35, function()
			if figures[d.id] == fig then
				call(fig.f, "jump", from, v3(0, 0, -13), 0.9, function()
					call(fig.f, "walk", { v3(0, 0, 6 + d.id % 9) }, nil, 16)
				end)
			end
		end)
	end
end
-- cute pastel mint-green goo blob flying from a refused fake to the player who pressed Stop
local function spitBlob(from: Vector3, toFn: () -> Vector3, onHit: () -> ())
	local p = Instance.new("Part")
	p.Name, p.Shape = "SpitGoo", Enum.PartType.Ball
	p.Size = v3(0.55, 0.55, 0.72)
	p.Color = Color3.fromHex("9BE888")
	Surface.put(p, "plain")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.CFrame = cf(from)
	p.Parent = D.parent
	task.spawn(function()
		local dur = 0.24
		local began = os.clock()
		while true do
			local k = math.clamp((os.clock() - began) / dur, 0, 1)
			local dst = toFn()
			local arc = from:Lerp(dst, k) + v3(0, math.sin(k * math.pi) * 1.4, 0)
			p.CFrame = CFrame.lookAt(arc, dst + v3(0, 0.01, 0))
			if k >= 1 then
				break
			end
			task.wait()
		end
		local hit = toFn()
		p:Destroy()
		Puff.drops(hit, Color3.fromHex("9BE888"), 8, 5, 0.14)
		onHit()
	end)
end
function hear.refuse(d)
	cards[d.id] = nil
	if d.card and not table.find(state.cards, d.card) then
		table.insert(state.cards, d.card)
	end
	local fig = figures[d.id]
	if not fig then
		return
	end
	figures[d.id] = nil
	call(signs, "want", fig.f, nil)
	call(fig.f, "card", nil)
	local x = { f = fig.f, walks = true, gone = false }
	table.insert(extra, x)
	local startPos = position(fig)
	-- out of a line it steps aside at once, because the next one moves up to where it stood
	local back = BusPlan.lineBack(plan.legs[state.leg].stop, startPos)
	if back then
		startPos = back[1]
		call(fig.f, "walk", { startPos }, nil, BusPlan.KID_RUN)
	end
	local function targetPos(): Vector3
		if d.by == me.UserId then
			return workspace.CurrentCamera.CFrame * v3(0, -0.3, -1.2)
		end
		local p = d.by and playerOf(d.by)
		local r = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		return if r then r.Position + v3(0, 0.6, 0) else startPos + v3(-4, 2, 0)
	end
	if d.fake then
		call(fig.f, "turn", targetPos())
		call(fig.f, "spit")
		D.kit.sound("alien_squeak", startPos)
		task.delay(0.18, function()
			if x.gone then
				return
			end
			local mouth = startPos + v3(0, 2.2, 0)
			spitBlob(mouth, targetPos, function()
				D.kit.sound("folk_splat", targetPos())
				local dur = d.seconds or 4.5
				if d.by == me.UserId then
					plainCall(D.crew.paws, "spit", dur)
					Hands.shake = 0.35
				elseif d.by then
					call(crew[d.by] and crew[d.by].c, "spit", dur)
				end
			end)
		end)
		task.delay(0.55, function()
			if x.gone then
				return
			end
			call(fig.f, "plop")
			task.delay(0.45, function()
				if x.gone then
					return
				end
				call(fig.f, "walk", back or { BusPlan.LINE_FROM + v3(28, 0, -8) }, function()
					x.gone = true
				end, BusPlan.KID_RUN * 1.2)
			end)
		end)
	else
		call(fig.f, "turn", targetPos())
		call(fig.f, "huff")
		D.kit.sound("kid_wrong", startPos)
		task.delay(1.4, function()
			if x.gone then
				return
			end
			call(fig.f, "sulk", true)
			call(fig.f, "walk", back or { BusPlan.LINE_FROM + v3(26, 0, 8) }, function()
				x.gone = true
			end, BusPlan.KID_WALK)
		end)
	end
end
local prank: any = nil -- where mischief has just happened, and until when
function hear.mischief(d)
	prank = { at = d.at, till = os.clock() + Tune.PRANK_OPEN }
	if d.what == "scare" then
		D.kit.sound("kid_whimper", d.at)
	elseif d.what ~= "lamp" then -- a lamp has its own sound
		D.kit.sound("mischief_" .. d.what, d.at)
	end
end
-- a fake makes a small mistake: whoever looks sees it
function hear.slip(d)
	local fig = figures[d.id]
	if fig then
		call(clues, "slip", fig.f, d.sign, d.seconds)
	end
end
-- a fake nobody has found gets bolder (Sim/Bold)
function hear.bold(d)
	local fig = d.id and figures[d.id] :: any
	if d.step == "lamp" then
		call(clues, "flicker", d.n, if d.off then nil else d.seconds)
	elseif d.step == "scare" and not d.off then
		call(clues, "whisper", fig and fig.f, d.at, d.seconds)
	elseif d.step == "front" and fig then
		if d.off then
			fig.front = nil
			call(clues, "front", nil)
			if d.seat then
				toSeat(fig, 3, false)
			end
		elseif d.on then
			fig.front = true
			call(fig.f, "place", cf(d.at) * (if d.what == "wheel" then cf() else OUTWARD))
			call(clues, "front", fig.f, d.what)
		else
			-- up from its seat and to the front, for everybody to see
			fig.front = true
			local points = {}
			for i = #d.way, 1, -1 do
				table.insert(points, d.way[i])
			end
			call(fig.f, "walk", points)
			D.kit.sound("kid_unbelt", position(fig))
		end
	end
end
function hear.eye(d)
	call(D.bus.mirror, "eye", d.at, d.seconds)
	eyes += 1
end
function hear.squeak(d)
	D.kit.sound("alien_squeak", d.at)
	for _, fig in figures do
		if (position(fig) - d.at).Magnitude < 1.5 then
			call(fig.f, "squeak")
		end
	end
end
function hear.change(d)
	local fig = figures[d.id]
	local at = if fig then position(fig) else nil
	if at then
		D.kit.sound("alien_change", at)
	end
	drop(d.id)
	for i = #state.things, 1, -1 do
		local t = state.things[i]
		if (t.id - 100) // 10 == d.id and t.id > 110 then
			if things[t.id] then
				things[t.id]:Destroy()
				things[t.id] = nil
			end
			table.remove(state.things, i)
		end
	end
	for i, s in state.riders do
		if s.rider.id == d.id then
			table.remove(state.riders, i)
			break
		end
	end
	if d.thing then
		table.insert(state.things, d.thing)
		thingModel(d.thing)
	elseif d.rider then
		local seated: any = { rider = d.rider, seat = d.seat, mood = 0.7 }
		table.insert(state.riders, seated)
		local new = newFigure(d.rider, BusPlan.SEATS[d.seat].at)
		new.seat = d.seat
		call(new.f, "sit", BusPlan.SEATS[d.seat].at, true)
		if seated.bowl then
			call(new.f, "bowl", true, nil, true)
		end
		if seated.want then
			setWant(new, seated.want, seated.with)
		end
	end
end
-- out of whatever it was
local function own(id: number, at: Vector3): Figure
	for i, t in state.things do
		-- the id of a false thing says whose it is only after it is caught
		if (t.id - 100) // 10 == id and t.id > 110 then
			if things[t.id] then
				things[t.id]:Destroy()
				things[t.id] = nil
			end
			table.remove(state.things, i)
			break
		end
	end
	for i, s in state.riders do
		if s.rider.id == id then
			table.remove(state.riders, i)
			break
		end
	end
	local fig = figures[id]
	if not fig then
		fig = newFigure({ id = id, kid = "", kind = "alien", look = id, home = nil }, cf(at))
	end
	local f = fig :: Figure
	f.alien, f.seat = true, nil
	call(signs, "want", f.f, nil)
	f.want = nil
	return f
end
function hear.plop(d)
	if d.card and not table.find(state.cards, d.card) then
		table.insert(state.cards, d.card)
	end
	if d.by == me.UserId then
		plainCall(D.crew.paws, "action", "grab", d.at)
	elseif d.by then
		call(crew[d.by] and crew[d.by].c, "action", "grab", d.at)
	end
	local fig = own(d.id, d.at)
	D.kit.sound("alien_plop", d.at)
	D.kit.moment("plop")
	call(fig.f, "clear")
	call(fig.f, "plop")
end
function hear.hop(d)
	local fig = own(d.id, d.from)
	D.kit.sound("alien_hop", d.from)
	call(fig.f, "hop", d.to, 0.6)
	task.delay(0.6, function()
		call(fig.f, "pant")
	end)
end
function hear.got(d)
	local fig = own(d.id, BusPlan.IN)
	fig.holder = d.by
	call(fig.f, "lead", leaderOf(d.by), true)
	if d.by == me.UserId then
		plainCall(D.crew.paws, "handHold", "alien")
		plainCall(D.crew.paws, "action", "grab")
	elseif d.by then
		call(crew[d.by] and crew[d.by].c, "action", "grab")
	end
	D.kit.sound("alien_got")
end
-- the box swallows it: in a turn it goes down into the light, and the lid slams shut
local function swallow()
	call(D.bus.inside, "gulp")
	local ghost = plainCall(D.folk, "new", D.parent, "alien", 1, {})
	if not ghost then
		return
	end
	table.insert(peeks, ghost)
	local from = BusPlan.LOST_BOX.Position + v3(-0.2, 3.4, 0)
	local began = os.clock()
	while os.clock() - began < 0.55 do
		local k = (os.clock() - began) / 0.55
		call(
			ghost,
			"place",
			CFrame.new(from - v3(0, 6.4 * k * k, 0)) * CFrame.Angles(0, k * k * 14, 0) * CFrame.Angles(0.5 * k, 0, 0)
		)
		task.wait()
	end
	local i = table.find(peeks, ghost)
	if i then
		table.remove(peeks, i)
		ghost:destroy()
	end
end
function hear.aliens(snapshot)
	call(D.bus.inside, "lid", if state and state.boxOpen then 1 else 0, snapshot.boxed)
	for _, a in snapshot.exposed or {} do
		local fig = own(a.id, a.at)
		fig.holder = a.by
		if a.by then
			call(fig.f, "lead", leaderOf(a.by), true)
			if a.by == me.UserId then
				plainCall(D.crew.paws, "handHold", "alien")
			end
		end
	end
end
function hear.boxed(d)
	state.boxed = d.n
	state.boxOpen = false
	if boxPeek then
		call(boxPeek, "lid", 0)
	end
	-- A friend's root can still be halfway down the aisle when this message arrives.
	drop(d.id)
	call(D.bus.inside, "lid", 1, d.n)
	D.kit.sound("alien_box", BusPlan.LOST_BOX.Position)
	task.spawn(swallow)
	task.delay(0.62, function()
		if state and not state.boxOpen then
			call(D.bus.inside, "lid", 0, d.n)
		end
	end)
end
function hear.lid(d)
	state.boxOpen = d.open == true
	local n = d.boxed or state.boxed or 0
	state.boxed = n
	call(D.bus.inside, "lid", if state.boxOpen then 1 else 0, n)
	if state.boxOpen then
		D.kit.sound(if n > 0 then "box_giggle" else "prank_box", BusPlan.LOST_BOX.Position)
		if n > 0 then
			local openCF = cf(BusPlan.LOST_BOX.Position + v3(0, 2.35, 0)) * CFrame.Angles(0, math.pi / 2, 0)
			if not boxPeek then
				boxPeek = plainCall(D.folk, "peek", D.parent, openCF, n, v3(3.6, 1.7, 2.4))
			else
				call(boxPeek, "set", n)
			end
			call(boxPeek, "lid", 1)
		end
	else
		D.kit.sound("alien_box", BusPlan.LOST_BOX.Position)
		if boxPeek then
			call(boxPeek, "lid", 0)
			local old = boxPeek
			task.delay(0.6, function()
				if boxPeek == old and state and not state.boxOpen then
					call(old, "destroy")
					boxPeek = nil
				end
			end)
		end
	end
end
-- ---------------------------------------------------------------- harmless accidents between friends
function hear.foam(d)
	local at
	if d.user == me.UserId then
		plainCall(D.crew.paws, "foam", d.seconds)
		D.kit.moment("foam", d)
	else
		call(crew[d.user] and crew[d.user].c, "foam", d.seconds)
		local p = playerOf(d.user)
		local root = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		at = root and root.Position
	end
	D.kit.sound("prank_foam", at)
	laugh()
end
function hear.inbox(d)
	local box = BusPlan.LOST_BOX.Position
	call(D.bus.inside, "lid", 1, state.boxed)
	D.kit.sound("prank_box", box)
	if d.user == me.UserId then
		D.kit.moment("inbox", d)
		plainCall(D.crew.paws, "box", true)
		Hands.sink(1.6, d.seconds)
	else
		call(crew[d.user] and crew[d.user].c, "fly", box + v3(-4, 0, -1), box, 0.35)
	end
	task.delay(0.45, function()
		call(D.bus.inside, "lid", 0, state.boxed)
	end)
	laugh()
end
function hear.outbox(d)
	local m = member(d.user)
	if m then
		m.hat = true
	end
	call(D.bus.inside, "lid", 1, state.boxed)
	D.kit.sound("prank_hat", BusPlan.LOST_BOX.Position)
	if d.user == me.UserId then
		plainCall(D.crew.paws, "box", false)
		plainCall(D.crew.paws, "hat", true)
	else
		call(crew[d.user] and crew[d.user].c, "hat", true)
	end
	task.delay(1.2, function()
		call(D.bus.inside, "lid", 0, state.boxed)
	end)
end
function hear.sat(d)
	for _, user in d.users do
		if user == me.UserId then
			plainCall(D.crew.paws, "bump")
			Hands.sink(2, d.seconds)
			Hands.shake = 1
			D.kit.moment("sat", d)
		else
			call(crew[user] and crew[user].c, "bump")
		end
	end
	D.kit.sound("prank_sat")
	laugh()
end
function hear.wrong(d)
	if d.by == me.UserId then
		sticky = os.clock() + d.sticky
		call(D.crew.paws, "sticky", d.sticky)
	else
		call(crew[d.by] and crew[d.by].c, "sticky", d.sticky)
	end
	local fig = d.id and figures[d.id]
	if fig then
		D.kit.sound("kid_wrong", position(fig))
		call(fig.f, "sulk")
	end
end
function hear.twins(d)
	for i, id in { d.a, d.b } do
		local fig = figures[id]
		if fig then
			call(fig.f, "up")
			call(fig.f, "walk", { v3(0, 0, -14), v3(6.4, 0, -17.6 + i * 1.6 - 0.8) }, nil, BusPlan.KID_RUN)
		end
	end
	call(here(), "twins", true)
end
function hear.carry(d)
	local m = member(d.user)
	if m then
		m.item = d.item
		m.thing = d.thing
	end
	showTools()
	held[d.user] = if d.item == "extinguisher" then d.thing else nil
	hideHeld()
	if d.user == me.UserId then
		item = d.item
		if d.item == "extinguisher" and d.thing and charge.ext and charge.ext[tostring(d.thing)] ~= nil then
			plainCall(D.crew.paws, "charge", charge.ext[tostring(d.thing)] / 100)
		end
		plainCall(D.crew.paws, "item", seen(d.user, d.item))
		plainCall(D.crew.paws, "action", if d.item then "grab" else "give")
	else
		local c = crew[d.user]
		if c then
			c.item = d.item
			if d.item == "extinguisher" and d.thing and charge.ext and charge.ext[tostring(d.thing)] ~= nil then
				call(c.c, "charge", charge.ext[tostring(d.thing)] / 100)
			end
			call(c.c, "carry", seen(d.user, d.item))
			call(c.c, "action", if d.item then "grab" else "give")
		end
	end
	-- something has gone up on a shelf, or come down from it
	local up = shelf and shelf:reach(d.user, d.item, d.thing)
	if up and d.user == me.UserId then
		plainCall(D.crew.paws, "action", "up", up)
	elseif up then
		call(crew[d.user] and crew[d.user].c, "action", "up", up)
	end
	if d.item ~= "alien" then
		for _, fig in figures do
			if fig.alien and fig.holder == d.user then
				-- it wriggled out of the hands
				fig.holder = nil
				call(fig.f, "lead", nil)
				call(fig.f, "carried", nil)
			end
		end
		if d.user == me.UserId and d.item ~= "kid" then
			plainCall(D.crew.paws, "handHold", nil)
		end
	end
	local theirs = d.item and string.sub(d.item, 1, 4) == "own_"
	D.kit.sound(if theirs then "take_bag" elseif d.item then "take_" .. d.item else "put_back")
end
function hear.charge(d)
	charge = d
	syncCharge()
end
-- foam out of the physical nozzle cone, as long as the button is down
local function foamAt(user: number): CFrame?
	if user == me.UserId then
		local nozzle = plainCall(D.crew.paws, "nozzleCFrame")
		if typeof(nozzle) == "CFrame" then
			return nozzle
		end
		return workspace.CurrentCamera.CFrame * cf(0.32, -0.32, -1.6)
	end
	local friendNozzle = call(crew[user] and crew[user].c, "nozzleCFrame")
	if typeof(friendNozzle) == "CFrame" then
		return friendNozzle
	end
	local p = playerOf(user)
	local c = p and p.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	return if root then root.CFrame * cf(0.6, 0.4, -1.8) else nil
end
local function hose(): any
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = "Foam", Vector3.one * 0.1, 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromHex("FFFFFF"), Color3.fromHex("E9F2F6"))
	e.LightInfluence = 0.7
	e.Lifetime = NumberRange.new(0.55, 0.85)
	e.Rate = 110
	e.Speed = NumberRange.new(13, 17)
	e.SpreadAngle = Vector2.new(7, 7)
	e.Drag = 2.2
	e.Acceleration = v3(0, -7, 0)
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
	e.EmissionDirection = Enum.NormalId.Front
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.4, 1.1),
		NumberSequenceKeypoint.new(1, 2.3),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.6, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Parent = p
	p.Parent = D.parent
	return p
end
local hoses: { [number]: any } = {}
local function stepFoam()
	for user, s in sprays do
		if os.clock() >= s.at then
			s.at = os.clock() + 0.8
			local at = foamAt(user)
			D.kit.sound("danger_fire_foam", at and at.Position)
		end
		hoses[user] = hoses[user] or hose()
	end
	for user, p in hoses do
		local at = foamAt(user)
		local e = p:FindFirstChildOfClass("ParticleEmitter")
		e.Enabled = sprays[user] ~= nil and at ~= nil
		if at then
			p.CFrame = at
		end
	end
end
function hear.spray(d)
	sprays[d.user] = if d.on then { at = os.clock() } else nil
	if d.user == me.UserId then
		plainCall(D.crew.paws, "spray", d.on == true)
	else
		call(crew[d.user] and crew[d.user].c, "spray", d.on == true)
	end
end
function hear.mug(d)
	state.mugs[d.n] = d.full
	call(D.bus.inside, "mug", d.n, d.full)
	if d.by then
		local at = BusPlan.MUGS[d.n]
		if d.by == me.UserId then
			plainCall(D.crew.paws, "action", "pour", at)
		else
			call(crew[d.by] and crew[d.by].c, "action", "pour", at)
		end
	end
end
function hear.mess(d)
	table.insert(state.mess, d)
	call(D.bus.inside, "mess", d.id, d.at, d.what, d.seat)
end
function hear.clean(d)
	for i, x in state.mess do
		if x.id == d.id then
			table.remove(state.mess, i)
			break
		end
	end
	call(D.bus.inside, "clean", d.id)
	if state.phase == "workshop" and d.at then
		D.kit.sound("mess_clean", d.at)
	end
	if d.last then
		call(cosy, "clean")
	end
end
function hear.lamp(d)
	state.lamps[d.n] = d.on
	call(D.bus.inside, "lamp", d.n, if d.on then 1 else 0)
	D.kit.sound(if d.on then "lamp_on" else "lamp_out", BusPlan.LAMPS[d.n])
end
function hear.light(d)
	state.lit = d.on
	call(D.bus.inside, "switch", d.on)
end
function hear.window(d)
	local w = state.windows[d.n]
	if w.open ~= d.open then
		call(D.bus, "window", d.n, if d.open then 1 else 0)
		D.kit.sound(if d.open then "window_open" else "window_shut", BusPlan.WINDOWS[d.n].at.Position)
	end
	if w.curtain ~= d.curtain then
		call(D.bus.inside, "curtain", d.n, if d.curtain then 1 else 0)
		D.kit.sound("curtain", BusPlan.WINDOWS[d.n].at.Position)
		if d.by then
			local kind = if d.curtain then "blind_shut" else "blind_open"
			local at = BusPlan.WINDOWS[d.n].at.Position
			if d.by == me.UserId then
				plainCall(D.crew.paws, "action", kind, at)
			else
				call(crew[d.by] and crew[d.by].c, "action", kind, at)
			end
		end
	end
	state.windows[d.n] = { open = d.open, curtain = d.curtain }
end
function hear.twist(d)
	state.twist = d
	if twist then
		twist:know(state.riders)
		call(twist, "set", d)
	end
end
-- It stands beside its place, because something lies there: it looks at the thing, then at whoever is nearest, and again
local function waitsBeside(id: number, fig: Figure)
	if (fig :: any).asks then
		return
	end
	(fig :: any).asks = true
	task.spawn(function()
		local atYou = false
		while figures[id] == fig and shelf.stands[id] and fig.seat and not fig.up and not fig.arms do
			task.wait(if atYou then 2.4 else 1.5)
			local seat = fig.seat
			if not shelf.stands[id] or not seat then
				break
			end
			atYou = not atYou
			local to = BusPlan.SEATS[seat].at.Position
			if atYou then
				local best = math.huge
				for _, m in state.crew do
					local p = playerOf(m.user)
					local root = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					local far = root and (root.Position - position(fig)).Magnitude or math.huge
					if root and far < best then
						best, to = far, root.Position
					end
				end
			end
			call(fig.f, "turn", to)
		end
		(fig :: any).asks = nil
	end)
end
function hear.shelf(d)
	if not shelf then
		return
	end
	local was = table.clone(shelf.stands)
	call(shelf, "set", d)
	for id, fig in figures do
		if not fig.seat or fig.up or fig.arms or (was[id] == true) == (shelf.stands[id] == true) then
			continue
		end
		local way = BusPlan.way(fig.seat)
		if shelf.stands[id] then
			if fig.f.seat then
				call(fig.f, "walk", { way[#way - 1] })
			end
			waitsBeside(id, fig)
		else
			toSeat(fig, #way - 1, false)
		end
	end
end
-- the number on it is another one
function hear.shrug(d)
	local fig = figures[d.id]
	if fig then
		call(fig.f, "start", "offended")
		D.kit.sound("no")
	end
end
function hear.leak(d)
	call(water, "leak", d.n, d.open)
	-- water comes in, or the cork is in its place
	D.kit.sound(if d.open then "mess_spill" else "take_cork", BusPlan.LEAKS[d.n])
end
function hear.lead(d)
	call(signs, "jump", d.by, d.why)
end
function hear.bump(d)
	Hands.shake = d.k
	call(D.road, "bump", d.k)
	D.kit.sound("bump")
	for _, fig in figures do
		if fig.seat and not fig.up then
			call(fig.f, "squeak")
		end
	end
end
function hear.wave(d)
	wave = d.on
	-- Open the visible door for rescues. The server keeps the safety wall closed.
	call(D.bus, "setDoor", state.door or wave)
	call(storm, "wave", if d.on then 1 else 0)
	D.kit.moment("wave", d)
	if not d.on and plan.legs[state.leg] and plan.legs[state.leg].bridge then
		call(storm, "bridge", length(state.leg))
		D.kit.moment("bridge")
	end
end
-- ---------------------------------------------------------------- the needle and the gas stations
local function leaveStation()
	call(station, "destroy")
	station, stationRoll = nil, nil
end
function hear.station(d)
	if d.step == "sign" then
		leaveStation()
		local ok, s = pcall(D.station.new, D.kit)
		if ok and s then
			station = s
			s.model.Parent = D.parent
			stationRoll = roller(s.model, legStart + d.at)
		end
		state.station = d
		D.kit.moment("station", d)
	elseif d.step == "in" then
		state.station = d
		D.kit.sound("station_in", BusPlan.PETROL)
		D.kit.moment("petrol", d)
	elseif d.step == "spill" then
		call(station, "spill")
		D.kit.sound("station_spill", BusPlan.PETROL)
		D.kit.moment("spill", d)
	else
		state.station = nil
	end
end
function hear.fuel(d)
	local was = state.flow
	state.fuel, state.flow = d.k, d.on
	call(D.bus.inside, "fuel", d.k, d.on)
	call(station, "fill", d.k / 100, d.on)
	if d.on and not was then
		D.kit.sound("nozzle_in", BusPlan.FILLER)
	elseif was and not d.on then
		D.kit.sound("nozzle_out", BusPlan.FILLER)
		if state.work and state.work.id == "petrol" then
			state.work.done = 1
		end
	end
	if d.on and d.k >= 100 then
		D.kit.sound("tank_full", BusPlan.FILLER)
	end
end
-- a kid runs into the little house and comes back
function hear.loo(d)
	local fig = figures[d.id]
	if not fig then
		return
	end
	if d.knock then
		D.kit.sound("knock", BusPlan.LOO)
		return
	end
	if d.back then
		(fig :: any).loo = nil
		call(station, "loo", false)
		call(fig.f, "place", cf(BusPlan.LOO) * CFrame.Angles(0, math.pi / 2, 0))
		toSeat(fig, 1, true)
		return
	end
	(fig :: any).loo = true
	local way = BusPlan.way(fig.seat or 1)
	local points = {}
	for i = #way, 1, -1 do
		table.insert(points, way[i])
	end
	table.insert(points, BusPlan.LOO)
	call(fig.f, "walk", points, function()
		if (fig :: any).loo then
			call(station, "loo", true)
			call(fig.f, "place", cf(BusPlan.LOO + v3(4, -40, 0)))
		end
	end, BusPlan.KID_RUN)
end
-- ---------------------------------------------------------------- the break at Lou's: praise, then something moves
function hear.moves(d)
	call(shop, "moves", d.what)
	D.kit.moment("moves", d)
	if d.what == "radio" then
		D.kit.sound("radio_crackle")
	elseif d.what == "gate" then
		D.kit.sound("gate_knock", BusPlan.FRONT_DOOR.Position)
	else
		D.kit.sound("box_giggle", BusPlan.LOST_BOX.Position)
		task.spawn(function()
			for i = 1, 6 do
				if not state then
					return
				end
				call(D.bus.inside, "lid", if i % 2 == 1 then 0.3 else 0, state.boxed)
				task.wait(0.22)
			end
		end)
	end
end
function hear.ready()
	call(shop, "ready", 1)
	D.kit.sound("kettle_ready")
	D.kit.moment("ready", {})
end
-- ---------------------------------------------------------------- Arthur Cole and Benno
local function visitor(name: string, kind: string, at: Vector3, look: number?): any
	local v = visitors[name]
	if not v then
		v = D.folk.new(D.parent, kind, look or 1, { grown = name == "boss" })
		visitors[name] = v
	end
	call(v, "place", cf(at) * CFrame.Angles(0, math.pi, 0))
	return v
end
local function leaves(name: string)
	local v = visitors[name]
	visitors[name] = nil
	if v then
		table.insert(extra, { f = v, walks = true, gone = false })
		local e = extra[#extra]
		call(v, "walk", { BusPlan.IN, BusPlan.FRONT_DOOR.Position + v3(0, 0, -8) }, function()
			e.gone = true
		end, 7)
	end
end
local TRAINEE = v3(2.2, 0, 1)
function hear.boss(d)
	if d.step == "on" then
		visitor("boss", "heron", v3(0, 0, -14))
		if d.trainee then
			visitor("trainee", "trainee", TRAINEE, 4) -- in the spare raincoat
		elseif state.trainee == "boss" and state.helper then
			visitor("trainee", "trainee", v3(0, 0, -17), 5) -- his assistant, with a tiny clipboard
		end
		D.kit.sound("boss_on", BusPlan.IN)
		state.boss = d
	elseif d.step == "check" then
		local v = visitors.boss
		if v and d.to then
			call(v, "walk", { v3(0, 0, d.to.Z) }, function()
				if d.at then
					call(v, "turn", d.at)
				end
				call(v, "start", "write", 2.4) -- his pencil
			end, 6)
		end
		D.kit.sound(if d.ok then "boss_tick" else "boss_cross", d.to)
	elseif d.step == "who" then
		state.boss = state.boss or {}
		state.boss.who = true
	elseif d.step == "rattle" then
		D.kit.sound("box_giggle", BusPlan.LOST_BOX.Position)
	elseif d.step == "open" then
		call(D.bus.inside, "lid", 1, state.boxed)
		task.delay(1.4, function()
			call(D.bus.inside, "lid", 0, state.boxed)
		end)
	elseif d.step == "off" then
		leaves("boss")
		state.boss = nil
	end
	D.kit.moment("boss", d)
end
function hear.trainee(d)
	if d.step == "driver" or d.step == "boss" then
		state.trainee, state.helper = d.step, true
		-- he waves and goes with the boss, or he stays for good and salutes
		if d.step == "boss" then
			call(visitors.trainee, "wave")
		else
			call(visitors.trainee, "start", "salute", 1.6)
		end
	elseif d.step == "helps" then
		local v = visitors.trainee
		if v then
			call(v, "walk", { v3(0, 0, TRAINEE.Z), v3(0, 0, BusPlan.TEA.Z - 4) }, function()
				call(v, "walk", { TRAINEE }, nil, 6)
			end, 6)
		end
		D.kit.sound("trainee_helps", BusPlan.MUGS[d.n])
	end
	call(tale, "decided")
	D.kit.moment("trainee", d)
end
function hear.caller(d)
	call(tale, "caller", d)
end
function hear.marge(d)
	call(tale, "marge", d)
end
function hear.hand(d)
	you.hand = d.id
	call(tale, "handed", d.id, d.took)
end
function hear.story(d)
	call(tale, "hear", d)
end
-- ---------------------------------------------------------------- a kid who has had enough
local ATDOOR = BusPlan.IN + v3(-1.6, 0, 2)
function hear.packs(d)
	local fig = figures[d.id] :: any
	if not fig then
		return
	end
	if d.on then
		fig.packed = true
		state.packer = d.id
		local way = BusPlan.way(fig.seat or 1)
		local points = {}
		for i = #way, 1, -1 do
			table.insert(points, way[i])
		end
		table.insert(points, ATDOOR)
		call(fig.f, "packed", true)
		call(fig.f, "walk", points)
		call(fig.f, "sulk")
		D.kit.sound("kid_packs", position(fig))
		D.kit.moment("packs", d)
	else
		fig.packed, fig.roll, fig.base = nil, nil, nil
		state.packer = nil
		call(fig.f, "packed", false)
		if d.how ~= "home" then
			toSeat(fig, 1, d.how ~= "seat")
		end
		if d.by then
			D.kit.sound("kid_care", position(fig))
		end
	end
end
function hear.walker(d)
	local fig = figures[d.id] :: any
	if not fig then
		return
	end
	if d.step == "off" then
		-- it trudges along the curb with its bag
		fig.packed = nil
		fig.base = cf(BusPlan.KERB_X + 4, BusPlan.GROUND, 0)
		fig.roll = legStart + d.at
		D.kit.moment("walker", d)
	elseif d.step == "missed" then
		D.kit.sound("kid_missed", position(fig))
		fig.roll, fig.base = nil, nil
		call(fig.f, "place", cf(0, -60, 0))
	elseif d.step == "in" then
		D.kit.sound("kid_in", BusPlan.IN)
	end
	if d.step == "in" or d.step == "waits" then
		fig.roll, fig.base = nil, nil
		call(fig.f, "place", BusPlan.STEP_OUT * OUTWARD)
	end
end
-- the one who stays: on board from the first metre, and he salutes at every stop
function hear.guests()
	if state.phase == "workshop" then
		for name in visitors do
			leaves(name)
		end
		return
	end
	if state.trainee == "driver" and state.helper and not visitors.trainee then
		visitor("trainee", "trainee", TRAINEE, 4)
	end
	if state.phase == "stop" then
		call(visitors.trainee, "start", "salute", 1.6)
	end
end
-- the bus itself breaks. It limps until somebody gets out and repairs it
function hear.broken(d)
	state.broken = if d.on then d.id else nil
	call(D.bus, "broken", d.id, d.on)
	call(D.bus.inside, "broken", d.id, d.on)
	D.kit.sound(if d.on then "break_" .. d.id else "trouble_done")
	if d.on then
		D.kit.moment("broken", d)
	end
end
function hear.kettle(d)
	call(D.bus.inside, "kettle", d.on)
	D.kit.sound(if d.on then "kettle_on" else "kettle_off")
end
function hear.trouble(d)
	if BusPlan.FIX[d.id] then
		state.work = if d.on then { id = d.id, done = 0 } else nil
		-- nil: it drives again. The road remembers it for a landscape that is not there yet
		call(D.road, "raise", if d.on then odo - legStart else nil)
		call(repair, "destroy")
		repair = nil
		if d.on then
			local ok, t = pcall(D.trouble.new, D.kit, { id = d.id, at = 0, seed = 1 })
			if ok and t then
				repair = t
				t.model.Parent = D.parent
			end
		end
		return
	end
	if d.id == "petrol" then
		state.work = if d.on then { id = d.id, done = 0 } else nil
		if not d.on then
			state.station, state.flow = nil, nil
			D.kit.sound("station_out")
		end
		return
	end
	if d.on then
		state.work = { id = d.id, done = 0 }
		if not trouble or trouble.id ~= d.id then
			local ok, t = pcall(D.trouble.new, D.kit, { id = d.id, at = 0, seed = plan.legs[state.leg].seed })
			if ok then
				trouble = t
				trouble.id = d.id
				trouble.model.Parent = D.parent
				troubleRoll = roller(trouble.model, odo)
			end
		end
	else
		call(trouble, "done")
		D.kit.sound("trouble_done", BusPlan.TROUBLE_AT.Position)
		state.work = nil
	end
end
function hear.work(d)
	if string.sub(d.job, 1, 6) == "fakes:" then
		return -- two levers, one bar: hear.wreck knows how far it is
	end
	if d.job == "work" then
		if state.work then
			state.work.done = d.done
		end
		call(repair or trouble, "work", d.done, d.by)
	elseif string.sub(d.job, 1, 5) == "part:" then
		call(shop, "bolt", string.sub(d.job, 6), d.done)
	elseif d.job == "lever" then
		call(D.bus.inside, "lever", state.water or "dry", d.done, pull)
	elseif d.job == "hatch" then
		call(hatch, "turn", d.done)
	elseif d.job == "pull" then
		call(hatch, "pull", d.done)
	end
	local mine = table.find(d.by, me.UserId)
	local active = d.done > 0 and d.done < 1
	if mine or (#d.by == 0 and (myJob == d.job or d.job == "up:" .. me.UserId)) then
		call(signs, "work", d.job, d.done, d.by)
	end
	if d.job == "sing" and d.done > 0 and #d.by > 0 then
		D.kit.sound("song")
	end
	for user, c in crew do
		local working = table.find(d.by, user)
		if working or (c.job == d.job and d.job ~= "drink") then
			c.job = if working and active then d.job else nil
			call(c.c, "work", c.job)
			if d.job == "fire" then
				local on = working ~= nil and active and c.item == "extinguisher" -- a friend only holds the hose
				sprays[user] = if on then (sprays[user] or { at = os.clock() }) else nil
				call(c.c, "spray", on)
			end
		end
	end
	if mine or (myJob == d.job and d.job ~= "drink") then
		myJob = if mine and active then d.job else nil
		plainCall(D.crew.paws, "work", myJob)
		if d.job == "fire" then
			local on = mine ~= nil and active and item == "extinguisher"
			sprays[me.UserId] = if on then (sprays[me.UserId] or { at = os.clock() }) else nil
			plainCall(D.crew.paws, "spray", on)
		end
	end
end
function hear.danger(d)
	if d.step == "sign" then
		if danger then
			call(danger, "destroy")
		end
		dangerInfo = d
		local ok, x = pcall(D.dangers.new, D.kit, d)
		danger, dangerRoll = if ok then x else nil, nil
		call(danger, "sign")
	elseif d.step == "here" then
		dangerInfo = d
		if d.id == "hitchhiker" and danger then
			dangerRoll = { at = legStart + d.dist }
		end
		call(danger, "here", d.at)
		if d.kind then
			call(danger, "kind", d.warn)
			D.kit.sound("danger_friend", d.at)
		end
	elseif d.step == "right" then
		call(danger, "right", d.by)
		D.kit.sound("danger_right")
	elseif d.step == "wrong" then
		call(danger, "wrong")
		D.kit.sound("danger_wrong")
	elseif d.step == "gone" then
		dangerInfo = nil
		local x = danger
		danger = nil
		call(x, "gone")
		local r = dangerRoll
		task.delay(if r then 6 else 1.5, function()
			call(x, "destroy")
			if dangerRoll == r then
				dangerRoll = nil
			end
		end)
		if r then
			r.model = x and x.model
			r.stay = x
		end
	end
	call(D.bus.inside, "burn", if d.id == "fire" and d.step == "here" then 1 else 0)
end
-- the kinder answer
function hear.kind(d)
	if d.id == "burnt" then
		for id, fig in figures do
			if fig.rider.id == d.kid then
				call(fig.f, "receive", "cocoa", true)
				D.kit.sound("kid_care", position(figures[id]))
			end
		end
		return
	end
	call(danger, "kind")
	D.kit.sound("danger_kind", d.at)
	D.kit.moment("kind", d)
	if d.id ~= "fire" then
		state.friends = state.friends or {}
		state.friends[d.id] = true
		laugh()
	end
end
function hear.log(d)
	table.insert(you.log, d.id)
	call(signs, "log", you.log)
end
-- somebody takes the lever for the first time: the cloth comes off
function hear.cloth(d)
	local fig = d.by and crew[d.by]
	local at = if d.by == me.UserId then BusPlan.PANEL_STAND else fig and call(fig.c, "foot")
	call(D.bus.inside, "cover", d.on == true, if typeof(at) == "Vector3" then at else nil)
	D.kit.sound("rack_aside", BusPlan.LEVER.Position)
end
-- the round door at the back
function hear.hatch(d)
	call(hatch, "open", d.open)
	if d.open and not d.by and not d.id then
		D.kit.sound("kid_shiver", BusPlan.BACK_LOCK.Position)
	end
end
function hear.late(d)
	if d.step == "runs" then
		comes(d.rider)
		D.kit.sound("knock", BusPlan.BACK_LOCK.Position)
	elseif d.step == "rope" then
		call(hatch, "rope")
	elseif d.step == "in" then
		-- the route counts it once: it is on board, not at the next stop
		for _, l in plan.legs do
			for i, w in l.stop.waiting do
				if w.rider.id == d.id then
					table.remove(l.stop.waiting, i)
					break
				end
			end
		end
		D.kit.sound("kid_in", BusPlan.BACK_LOCK.Position)
	else
		call(hatch, "gone")
		behind = nil
		D.kit.sound("kid_miss", BusPlan.BACK_LOCK.Position + v3(0, 0, 12))
	end
end
function hear.mode(d)
	if d.pull == "now" then
		pull = d.to
		if d.to == "dive" then
			call(D.bus, "arm", true)
		end
		D.kit.sound("lever_ready", BusPlan.LEVER.Position)
	else
		pull = nil
		waterLevel = d.to or "dry"
		local before = state.water or "dry"
		state.water = d.to
		state.mode = if d.to == "dry" then "wheels" elseif d.to == "dive" or d.to == "air" then d.to else "boat"
		-- from the boat to the roofs only the water rises. Nothing about the bus changes
		local FLOATS = { boat = true, roofs = true }
		if not (FLOATS[before] and FLOATS[d.to]) then
			D.kit.moment("boat", { to = d.to, from = before })
		end
		local long = if d.to == "dive" or before == "dive" then BusPlan.CHANGE_DIVE else BusPlan.CHANGE
		call(D.bus.inside, "lever", d.to)
		call(D.road, "setSink", (BusPlan.SINK :: any)[d.to], long)
		-- from the street into the air and back there is no water that could rise or fall
		if before ~= "air" and d.to ~= "air" then
			call(water, "set", d.to, long)
		end
		local since = os.clock()
		task.spawn(function()
			local k = 0
			while k < 1 do
				k = math.min(1, (os.clock() - since) / long)
				if waterLevel ~= d.to then
					return -- another change has begun
				end
				call(D.bus, "mode", d.to, k)
				task.wait()
			end
		end)
	end
end
-- Sim/Blimp. Everything it sounds like is short and soft: this is the quiet way to travel
local BLIMP_SOUNDS: { [string]: { any } } = {
	fed = { "danger_fire_breath", "BURNER", 0.5 },
	hole = { "storm_tears", "HATCH", 0.4 },
	sewn = { "blanket_off", "HATCH", 0.8 },
	heavy = { "low_curtain", "HATCH", 0.8 },
	sack = { "take_bag", "HATCH", 1 },
	light = { "take_bag", "HATCH", 1 },
}
local whistle = 0 -- which hole it is
function hear.blimp(d)
	call(D.bus, "aloft", state.blimp, d.sacks, d.what, d.n)
	local s = d.what and BLIMP_SOUNDS[d.what]
	if s then
		D.kit.sound(s[1], (BusPlan :: any)[s[2]], s[3])
	end
	if d.what == "hole" then
		-- it whistles softly now and then until somebody has sewn it, never all the time
		whistle += 1
		local mine = whistle
		task.spawn(function()
			task.wait(1.2)
			while whistle == mine and state and state.blimp and state.blimp.hole do
				D.kit.sound("kettle_on", BusPlan.HATCH, 0.5)
				task.wait(7)
			end
		end)
	end
end
-- trip 20: the broken bus of the fakes
function hear.wreck(d)
	if d.step == "broken" then
		-- everybody from the Lost and Found box comes along: they go home too
		state.boxed = 0
		call(D.bus.inside, "lid", 1, 0)
		task.delay(1.2, function()
			call(D.bus.inside, "lid", 0, 0)
		end)
	elseif d.step == "mended" then
		D.kit.sound("places_bolt", BusPlan.MEND[d.n])
	end
	if d.step == "flies" then
		D.kit.moment("wreck", d)
	elseif d.step == "lever" then
		call(signs, "work", "fakes", d.k, {})
	elseif d.step == "chosen" then
		call(signs, "work", "fakes", 0, {})
	end
	call(tale, "wreck", d)
end
function hear.caught(d)
	call(storm, "caught", if d.on then 1 else 0)
	if d.on then
		call(signs, "caught", d.left, d.need, d.done)
	else
		call(signs, "caught", nil)
	end
	Ride.caught = if d.on then { till = os.clock() + d.left, need = d.need, done = d.done } else nil
end
function hear.hurry(d)
	state.hurry = workspace:GetServerTimeNow() - (20 - d.seconds)
end
-- everybody out there who can hear it looks up and waves. A fake does it too: the horn gives nobody away
local function heard()
	for _, fig in figures do
		local at = position(fig)
		if not fig.seat and not fig.arms and not fig.out and math.abs(at.X) > 9 and at.Magnitude < 170 then
			task.delay(0.15 + math.random() * 0.4, function()
				if fig.f then
					call(fig.f, "wave", 1.6)
				end
			end)
		end
	end
	for _, x in extra do
		if not x.gone then
			call(x.f, "wave", 1.6)
		end
	end
end
function hear.horn(d)
	if d.by ~= me.UserId then
		D.kit.sound("bus_horn", BusPlan.DRIVER.Position)
	end
	heard()
	if d.seconds > 0 then
		state.hurry = nil
		state.leaving = { till = workspace:GetServerTimeNow() + d.seconds, seconds = d.seconds }
	end
end
function hear.gate(d)
	call(shop, "lift", d.seconds)
end
function hear.rope(d)
	if d.how == "back" then
		call(D.bus, "hatch", 1)
		task.delay(if d.from then 3.6 else 1.5, function()
			call(D.bus, "hatch", if state and state.hatch then 1 else 0)
		end)
	end
	if d.user == me.UserId then
		-- nothing to press while you run after the bus
		Hands.hurry = os.clock() + (if d.from then 3.6 else 1.5)
		D.kit.moment("rope", d)
	else
		local from = d.from or (BusPlan.BACK_LOCK.Position + v3(0, 0, 26))
		local to = if d.how == "back" then BusPlan.BACK_LOCK.Position - v3(0, 0, 3) else BusPlan.IN
		task.delay(0.15, function()
			local c = crew[d.user] and crew[d.user].c
			if d.how == "back" then
				call(c, "chase", from, state.mode == "boat")
			else
				call(c, "fly", from, to, 0.9)
			end
		end)
	end
end
function hear.sit(d)
	local c = crew[d.user]
	if c then
		call(c.c, "sit", seatOf(d.user))
	end
	if d.seat then
		D.kit.sound("kid_lay", BusPlan.SEATS[d.seat].at.Position)
	end
end
function hear.wheel(d)
	state.driver = d.user
	state.relieve = nil
	Hands.driving = d.user == me.UserId
	for user, c in crew do
		call(c.c, "sit", seatOf(user))
	end
	if d.user and state.phase == "workshop" then
		D.kit.moment("ignite")
	end
	if Hands.driving then
		D.kit.moment("wheel")
	end
end
function hear.crew(d)
	state.crew = d.list
	syncCrew()
	brave()
end
-- ---------------------------------------------------------------- courage
function hear.courage(d)
	for user, k in d do
		local m = member(tonumber(user) or 0)
		if m then
			m.courage = k
		end
	end
	brave()
end
function hear.scare(d)
	D.kit.sound(if d.user == me.UserId then "me_scare" else "crew_scare")
	if d.user == me.UserId then
		Hands.shake = math.max(Hands.shake, 0.6)
	end
end
function hear.brave(d)
	D.kit.sound("brave_" .. d.why)
	if d.why == "song" then
		sung = state.leg
		for _, fig in figures do
			if fig.seat and not fig.up then
				call(fig.f, "wave", 1.5)
			end
		end
	end
end
function hear.help(d)
	local fig = figures[d.id]
	local m = member(d.user)
	if not fig or not fig.seat or not m then
		return
	end
	helpers[d.id] = d.user
	local p = playerOf(d.user)
	local c = p and p.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local at = if root then root.Position else v3(0, 0, 0)
	local way = BusPlan.way(fig.seat)
	local points = { way[#way], v3(0, 0, way[#way].Z) }
	local before = if at.Z < way[#way].Z then 1.9 else -1.9
	table.insert(points, BusPlan.stand(v3(at.X, 0, at.Z + before)))
	D.kit.sound("kid_help", position(fig))
	call(fig.f, "help", points, function()
		if figures[d.id] == fig and fig.seat then
			call(fig.f, "sit", BusPlan.SEATS[fig.seat].at)
		end
	end)
end
function hear.curl(d)
	local m = member(d.user)
	if m then
		m.curled = d.on
	end
	D.kit.sound(if d.on then "curl" else "getup")
	if d.user == me.UserId then
		D.kit.moment(if d.on then "curl" else "getup", d)
	end
	local c = crew[d.user]
	if c then
		c.curled = d.on
		call(c.c, "curl", d.on)
	end
	if not d.on then
		for id, user in helpers do
			if user == d.user then
				helpers[id] = nil
				local fig = figures[id]
				-- a friend was faster: it turns round
				if fig and fig.seat and d.kid ~= id then
					toSeat(fig, #BusPlan.way(fig.seat) - 1, true)
				end
			end
		end
	end
	brave()
end
function hear.point(d)
	local m = member(d.user)
	call(signs, "paw", d.at, m and m.stripe or 1)
	call(D.bus.mirror, "paw", d.at, m and m.stripe or 1)
	call(crew[d.user] and crew[d.user].c, "point", d.at)
	D.kit.sound("point", d.at)
end
function hear.doubt(d)
	local fig = figures[d.id]
	if fig then
		call(signs, "doubt", fig.f, d.on)
	end
end
function hear.say(d)
	if call(tale, "busy", d.line) then
		return
	end
	local by: any = Later.who(d.by) or call(tale, "who", d.by) or d.by
	if type(by) == "number" then
		local fig = figures[by]
		if behind and behind.id == by then
			fig = behind
		end
		by = fig and fig.f
	elseif by == "family" then
		by = nil
		for _, p in places do
			if p.leg == state.leg and p.place then
				by = p.place.family
			end
		end
		by = by or extra[1] and extra[1].f
	end
	D.kit.say(d.line, by, d.words)
end
function hear.ticket(d)
	D.kit.moment("ticket")
	D.kit.sound("ticket")
	call(signs, "ticket", d, function() end)
end
function hear.over(d)
	Ride.caught = nil
	D.kit.moment("over", d)
	D.kit.sound("over")
	Hands.free(false)
	call(signs, "over", d, function()
		Hands.free(true)
		D.kit.moment("again")
		-- until it has begun: a lost question must never leave anybody lying there
		task.spawn(function()
			for _ = 1, 8 do
				if not state or state.phase ~= "over" then
					return
				end
				D.kit.ask("again")
				task.wait(1.2)
			end
		end)
	end)
end
function hear.shop(d)
	shopList = d.list
	call(shop, "sheet", d.sheet)
	if state then
		priceTags()
	end
end
function hear.part(d)
	bolting[d.id] = if d.step == "on" or d.small then nil else d.step
	if d.step == "bought" then
		D.kit.sound("shop_buy")
	elseif d.step == "carried" then
		call(shop, "carry", d.id, d.by)
	elseif d.step == "on" then
		state.parts[d.id] = true
		D.kit.moment("bolt", d)
		D.kit.sound("shop_on")
		call(D.bus, "part", d.id, 1)
		call(D.bus.inside, "part", d.id, true)
		if d.id == "seats" then
			call(D.bus.inside, "benches", BusPlan.open(state.parts))
			call(belts, "open", BusPlan.open(state.parts))
		end
	end
end
function hear.no(d)
	if type(d) == "table" and d.quiet then
		return -- only for the log
	end
	local kind = type(d) == "table" and type(d.job) == "string" and string.match(d.job, "^%a+") or nil
	if not Hands.refused(kind) then -- else the key is still down, and it begins as soon as you are close enough
		D.kit.sound("no")
	end
end
function hear.moment() end
function hear.duo() end
for _, part in { Panel, Pair, Later } :: { any } do
	for topic, f in part.hear do
		hear[topic] = f
	end
end

local board = hear.panel
function hear.panel(d)
	board(d)
	Later.panel(d)
end

function Ride.hear(topic: string, data: any)
	local f = hear[topic]
	if f and (state or topic == "state") then
		Panel.before(topic, data)
		local ok, why = Follow.show(state, topic, data, f, function(co)
			task.spawn(co)
		end)
		if not ok then
			warn(topic .. ": " .. tostring(why))
		end
	end
end

-- ---------------------------------------------------------------- what I can do now
local shown: { [string]: Hands.Usable } = {}
local HOLDS = {
	kid = true,
	stay = true, -- the one at the door with its bag: the server wants its paw held (Leaver)
	fire = true,
	lamp = true,
	mess = true,
	lever = true,
	hatch = true,
	pull = true,
	leak = true,
	work = true,
	part = true,
	up = true,
	fuse = true,
	drink = true,
	sing = true,
	tug = true,
	burner = true,
	sew = true,
	sack = true,
	strap = true,
	mend = true,
	fakes = true,
	cake = true,
	wipe = true,
	pane = true,
	sharpen = true,
}
-- the kid in the costume has it
local function lacks(what: string, n: number): boolean
	for _, x in state.missing do
		if x.what == what and x.n == n then
			return true
		end
	end
	return false
end
local WINDOW_REACH = 7.6 -- from the middle of the aisle to either side, not from the next row but one
local function offers(): { [string]: any }
	local list: { [string]: any } = {}
	if not state or not Ride.playing or os.clock() < sticky then
		return list
	end
	local ask = D.kit.ask
	-- job, where, what it is called (act_<icon> in copy.md)
	local function add(job: string, at: any, icon: string, o: any?)
		local opt = o or {}
		local kind = string.match(job, "^%a+") or ""
		local long = opt.hold ~= false and HOLDS[kind]
		-- a prompt is only made anew when its name changes: `key` for one that starts to matter more
		list[job .. "|" .. icon .. (if opt.alt then "|" .. opt.alt.icon else "") .. (opt.key or "")] = {
			at = at,
			range = opt.range or 7.5,
			icon = icon,
			near = opt.near,
			idle = opt.idle,
			body = opt.body,
			ok = opt.ok,
			anywhere = opt.anywhere,
			curled = opt.curled,
			note = opt.note,
			rim = opt.rim,
			alt = opt.alt,
			wheel = opt.wheel,
			goes = if long then kind else nil,
			act = opt.act or function()
				ask("use", job)
			end,
			hold = opt.held or if long
				then function(on: boolean)
					ask("hold", job, on)
				end
				else nil,
		}
	end
	local phase = state.phase
	local self_ = member(me.UserId)
	if phase == "over" then
		return list
	end
	if self_ and self_.curled then
		if #state.crew == 1 then
			-- nobody is there to help: hold the button and get up yourself, once a trip
			add("up:" .. me.UserId, BusPlan.IN, "getup_self", { anywhere = true, curled = true })
		end
		return list
	end
	-- a friend on the floor comes before everything else
	for _, m in state.crew do
		if m.curled and m.user ~= me.UserId then
			add("up:" .. m.user, function()
				local p = playerOf(m.user)
				local c = p and p.Character
				local root = c and c:FindFirstChild("HumanoidRootPart")
				return if root then root.Position - v3(0, 1, 0) else nil
			end, "getup", { range = 8, near = 0.3 })
		end
	end
	if item == "kid" then
		-- to the door, to a seat, or let go of it. With one paw still free: one more
		local alt = {
			icon = "putdown",
			act = function()
				ask("use", "down")
			end,
		}
		local at = BusPlan.FRONT_DOOR.Position + v3(-1.2, 3, 0)
		local mine = false
		for _, fig in figures do
			mine = mine or ((fig.arms == me.UserId or fig.friend == me.UserId) and fig.up == true)
		end
		if phase == "stop" and mine then
			add("give", at, "handover", { range = 13, near = 0.5, alt = alt })
		end
		Pair.offers(add, alt)
		if member(me.UserId).inside then
			local used: { [number]: boolean } = {}
			for _, r in state.riders do
				used[r.seat] = true
			end
			for _, m in state.crew do
				if m.seat then
					used[m.seat] = true
				end
			end
			Offers.taken(state, used)
			Offers.leading(add, { state = state, me = me.UserId, view = shelf })
			for _, n in BusPlan.open(state.parts or {}) do
				if not used[n] and not BusPlan.SEATS[n].upper then
					add(
						"seat:" .. n,
						BusPlan.SEATS[n].at.Position + v3(0, 0.3, 0),
						"move_seat",
						{ range = 6, near = 0.05 }
					)
				end
			end
		end
		add("down", BusPlan.IN, "putdown", { anywhere = true })
		return list
	end
	local looks = if ON.check then myLook() else nil
	local shows = looks and figures[looks.id]
	if shows then
		-- nothing else while it holds up its card. The same key began to look: a second press must not grab
		local id = looks.id
		add(
			"grab:" .. id,
			function()
				return position(shows) + v3(0, 1.8, 0)
			end,
			"grab_kid",
			{
				range = 11,
				near = 0.5,
				rim = shows.f.model,
				act = function()
					if os.clock() - looking.from > Tune.CHECK_LOOK then
						ask("use", "grab:" .. id)
					end
				end,
				alt = {
					icon = "leave",
					act = function()
						ask("use", "leave:" .. id)
					end,
				},
			}
		)
		return list
	end
	if Later.offers(add, item) then
		return list
	end
	if item == "alien" then
		add("box", BusPlan.LOST_BOX.Position + v3(0, 3, 0), "box", { range = 9, near = 0.3 })
		return list
	end
	-- nobody drives out of the gate before there is a road behind it
	local free = not state.driver or (state.driver ~= me.UserId and state.relieve == state.driver)
	if
		free
		and not (state.bold and state.bold.on and state.bold.what == "wheel")
		and (phase ~= "workshop" or D.road.scene ~= nil)
	then
		add("wheel", BusPlan.DRIVER.Position + v3(0, 1.2, -1.4), "drive", {
			range = 7,
			act = function()
				ask("wheel", true)
			end,
		})
	end
	if phase == "workshop" then
		for _, p in shopList do
			local at = shop and shop.spots and shop.spots[p.id]
			local step = bolting[p.id]
			if at and step == "bought" then
				add("part:" .. p.id, at, "part_carry", { range = 11, near = 0.1 })
			elseif at and p.can and not step then
				add("buy:" .. p.id, at, "buy", {
					range = 10,
					note = Words.get("shop_" .. p.id) .. "  " .. p.price,
					act = function()
						ask("buy", p.id)
					end,
				})
			end
		end
		for id, step in bolting do
			if step == "carried" or step == "held" then
				add("part:" .. id, BusPlan.STEP_OUT.Position + v3(-3, 5, 5), "part_bolt", { range = 11, near = 0.1 })
			end
		end
	end
	for id, spot in cards do
		local fig = figures[id]
		if fig then
			-- nobody gets on without a yes: first the yes, then the no. At a shelter in the storm all of them stand in the middle
			local stop = plan.legs[state.leg].stop
			local at = BusPlan.cardSpot(stop, spot)
			add("wave:" .. id, at + v3(0, 1.8, 0), "card_accept", {
				range = if BusPlan.inLine(stop) then 14 else 12, -- a line goes further back
				near = 0.1,
				rim = fig.f.model,
				-- never about a kid you cannot see, nor about one who has just been let on
				body = function()
					return position(fig)
				end,
				ok = function()
					return cards[id] ~= nil and figures[id] == fig and not fig.seat
				end,
				alt = {
					icon = "card_stop",
					act = function()
						ask("use", "stop:" .. id)
					end,
				},
			})
		end
	end
	if ON.calls and item == "candy" and phase == "stop" then
		for id, fig in figures do
			if not fig.seat and not fig.alien and not fig.out and not fig.arms and not fig.roll then
				add("candy:" .. id, function()
					return position(fig) + v3(0, 1.6, 0)
				end, "candy", { hold = false, range = 8, near = 0.22, rim = fig.f.model })
			end
		end
	end
	local walks: { [number]: boolean } = {}
	Panel.offers(add, walks)
	Pair.offers(add)
	local function looksAt(id: number): any
		return if ON.check and not item
			then {
				icon = "check_card",
				act = function()
					ask("use", "check:" .. id)
				end,
			}
			else nil
	end
	for id, fig in figures do
		if fig.alien and fig.holder or walks[id] then
			continue
		elseif fig.alien or (fig :: any).front then
			-- whoever walks to the wheel by itself is asked for no card
			add("grab:" .. id, function()
				return position(fig) + v3(0, 1.4, 0)
			end, "grab", { range = 9.5, near = 0.25, rim = fig.f.model })
		elseif fig.rider.costume and ON.thief and (fig.seat or (fig :: any).sneaks) then
			add(
				"bag:" .. id,
				function()
					return position(fig) + v3(0, 1.6, 0)
				end,
				"giveback",
				{
					rim = fig.f.model,
					range = 9,
					near = if (fig :: any).bag then 0.15 else 0,
					alt = if fig.seat then looksAt(id) else nil,
				}
			)
		elseif fig.arms or fig.out or (fig :: any).loo or (fig :: any).packed or fig.roll then
			continue
		elseif fig.seat and item and string.sub(item, 1, 4) == "own_" and Offers.asks(state, id) then
			add("own:" .. id, function()
				return position(fig) + v3(0, 1.6, 0)
			end, "own_give", { rim = fig.f.model, near = 0.2, range = 9 })
		elseif fig.seat then
			local function at(): Vector3
				return position(fig) + v3(0, 1.6, 0)
			end
			-- a kid in its seat is not grabbed before somebody has seen its card, except where something has just happened
			local open = not ON.check
				or fig.up
				or prank ~= nil
					and os.clock() < prank.till
					and (BusPlan.SEATS[fig.seat].at.Position - prank.at).Magnitude < Tune.PRANK_NEAR
			local alt: any = if open
				then {
					icon = "grab",
					act = function()
						ask("use", "grab:" .. id)
					end,
				}
				else looksAt(id)
			local want = fig.want
			if want == "aloft" then
				-- by its feet, whatever is in the other hand
				add("tug:" .. id, function()
					return position(fig) + v3(0, 3.4, 0)
				end, "aloft", { rim = fig.f.model, near = 0.3, range = 9.5 })
			elseif item == "blanket" or item == "cocoa" then
				-- for a sick one, too: the prompt must not know better than you
				local wants = ((want == "cold" or want == "sick") and item == "blanket")
					or (want == "thirsty" and item == "cocoa")
					or fig.frozen ~= nil
				add(
					"kid:" .. id,
					at,
					item .. "_give",
					{ hold = false, alt = alt, rim = fig.f.model, near = if wants then 0.08 else 0 }
				)
			elseif item == "medicine" then
				if want == "cold" or want == "sick" then
					add("kid:" .. id, at, "medicine_give", { hold = false, alt = alt, rim = fig.f.model, near = 0.08 })
				end
			elseif item == "water" and Town.FISH[fig.rider.kind] then
				-- the same words over every bowl, full or not: who is a fake shows only when the water is poured
				add("kid:" .. id, at, "bowl_fill", {
					hold = false,
					alt = alt,
					rim = fig.f.model,
					near = if want == "dry" then 0.08 else 0,
				})
			elseif item == "candy" and ON.calls then
				local wants = want == "scared" or want == "fight" or (gripes(fig) ~= nil and not sweet(id))
				add("candy:" .. id, at, "candy", {
					hold = false,
					alt = alt,
					rim = fig.f.model,
					near = if wants then 0.14 else 0.06,
				})
			elseif fig.frozen then
				-- it needs something warm, or the heating of its row. Its card can still be looked at
				if not item and not open then
					add("check:" .. id, at, "check_card", { rim = fig.f.model, near = -0.05 })
				end
			elseif woken(id) then
				-- first a nudge, then a hand
				add("take:" .. id, at, "carry", { rim = fig.f.model, near = 0.4 })
			elseif want == "asleep" and ON.carry then
				if fig.up then
					add("kid:" .. id, at, "wake", { rim = fig.f.model, near = 0.4 })
				end
			elseif want == "scared" or want == "fight" or want == "asleep" then
				local icon = if want == "scared" then "sit_comfort" elseif want == "fight" then "break_fight" else "wake"
				add("kid:" .. id, at, icon, { alt = alt, rim = fig.f.model, near = 0.06 })
			elseif not item and not open then
				-- awake and nothing to give it: E looks at its card, Q takes its hand to walk it
				add("check:" .. id, at, "check_card", {
					alt = {
						icon = "lead_kid",
						act = function()
							ask("use", "take:" .. id)
						end,
					},
					rim = fig.f.model,
					near = -0.05,
					idle = true,
				})
			elseif item ~= "extinguisher" and string.sub(item or "", 1, 4) ~= "own_" then
				add("take:" .. id, at, "lead_kid", { alt = alt, rim = fig.f.model, near = -0.05, idle = true })
			end
		end
	end
	for _, t in state.things do
		if things[t.id] and things[t.id].Parent and not Offers.parked(state, t.id) then
			add("ext:" .. t.id, BusPlan.THINGS[t.spot] + v3(0, 1.4, 0), "ext_take", {
				alt = {
					icon = "grab",
					act = function()
						ask("use", "grab:t" .. t.id)
					end,
				},
				rim = things[t.id],
			})
		end
	end
	-- a friend in front of you: white foam, or into the box
	if ON.pranks and phase ~= "workshop" and (item == "extinguisher" or not item) then
		for _, m in state.crew do
			if m.user ~= me.UserId and not m.curled and m.inside and state.driver ~= m.user then
				local function there(): Vector3?
					local p = playerOf(m.user)
					local c = p and p.Character
					local root = c and c:FindFirstChild("HumanoidRootPart")
					return if root then root.Position + v3(0, 0.6, 0) else nil
				end
				local at = there()
				if at and item == "extinguisher" then
					add("foam:" .. m.user, there, "exting", { range = 8 })
				elseif at and (at - BusPlan.LOST_BOX.Position).Magnitude < 9 then
					add("put:" .. m.user, there, "box", { range = 6 })
				end
			end
		end
	end
	if item == "extinguisher" then
		for spot = 1, 2 do
			add("ext:" .. spot, BusPlan.THINGS[spot] + v3(0, 1.4, 0), "put_back", {
				act = function()
					ask("use", "ext:0")
				end,
			})
		end
		-- Charge is shown physically on the extinguisher dial and sight glass (no text note).
		add("spray:1", BusPlan.IN, "spray", {
			anywhere = true,
			held = function(on: boolean)
				ask("use", if on then "spray:1" else "spray:0")
			end,
		})
	end
	if phase ~= "workshop" and self_ then
		-- without a place: only when nothing else is in front of you
		local low = false
		for _, m in state.crew do
			low = low or m.courage < math.min(80, m.top)
		end
		if item == "cocoa" and self_.courage < math.min(80, self_.top) then
			add("drink", BusPlan.IN, "drink", { anywhere = true })
		elseif
			not item
			and low
			and state.leg > 0
			and sung ~= state.leg
			and phase ~= "stop"
			and phase ~= "trouble"
			and math.abs(workspace.CurrentCamera.CFrame.Position.X) < BusPlan.INNER_X
		then
			add("sing", BusPlan.IN, "sing", { anywhere = true })
		end
	end
	if ON.calls and phase ~= "over" then
		local jarModel = D.bus and D.bus.inside and D.bus.inside.jar and D.bus.inside.jar.model
		if item == "candy" then
			add("jar", BusPlan.CANDY_JAR.Position + v3(0, 0.7, 0), "put_back", {
				range = 7,
				rim = jarModel,
			})
		elseif (state.candy or 0) > 0 then
			add("jar", BusPlan.CANDY_JAR.Position + v3(0, 0.7, 0), "candy_take", {
				range = 7,
				rim = jarModel,
				near = 0.04,
			})
		end
	end
	if phase ~= "workshop" then
		add(
			"blanket",
			BusPlan.BLANKETS.Position + v3(0, 1, 0),
			if item == "blanket" then "put_back" else "blanket_take"
		)
		local rack = state.rack
		if rack then
			if rack.dry < 1 and item ~= "blanket" then
				list["blanket|blanket_take"] = nil
			end
			for _, n in rack.damp do
				if item ~= "wet" then
					add(
						"damp:" .. n,
						BusPlan.damp(n) + v3(0, if n > 100 then 0.4 else 0.9, 0),
						"damp_take",
						{ near = 0.03 }
					)
				end
			end
			local full = #rack.hang >= (if state.parts.rack5 then 5 else 3)
			if item == "wet" and not full then
				add("rack", RACK, "rack_hang", { range = 9, near = 0.2 })
			elseif not item and #rack.hang > 0 and not rack.aside and not state.parts.rackup then
				add("rack", RACK, "rack_aside", { range = 6 })
			end
		end
		for n, at in BusPlan.MUGS do
			local k = state.mugs[n]
			local burns = dangerInfo and dangerInfo.id == "fire"
			if (k == 0 or k >= 1) and not lacks("mug", n) and not burns then
				-- Cocoa charge is shown physically on the copper kettle sight tube & brass dial (no text note).
				add("mug:" .. n, at + v3(0, 0.4, 0), if k >= 1 then "cocoa_take" else "cocoa_pour")
			end
		end
	end
	if ON.ail and plan.trip >= Tune.AIL_FROM then
		add(
			"medicine",
			BusPlan.MEDICINE.Position,
			if item == "medicine" then "put_back" else "medicine_take",
			{ range = 8 }
		)
	end
	if wet and phase ~= "workshop" then
		add("jug", BusPlan.PUMP.Position + v3(0, 0.3, 0.6), if item == "water" then "put_back" else "pump")
	end
	Offers.mess(add, { state = state, item = item })
	local hot: { [number]: boolean } = {}
	for _, r in state.riders do
		if r.want == "hot" then
			hot[BusPlan.SEATS[r.seat].row] = true
		end
	end
	-- a place to sit. The weakest of all prompts: suppressed while carrying extinguisher so spray always works
	local mine = member(me.UserId).seat
	if mine then
		add("stand", BusPlan.SEATS[mine].at.Position, "stand", { anywhere = true })
	elseif phase ~= "caught" and member(me.UserId).inside and item ~= "extinguisher" then
		local used: { [number]: boolean } = {}
		for _, r in state.riders do
			used[r.seat] = true
		end
		for _, m in state.crew do
			if m.seat then
				used[m.seat] = true
			end
		end
		Offers.taken(state, used)
		for _, n in BusPlan.open(state.parts or {}) do
			if not used[n] and not BusPlan.SEATS[n].upper then
				add("seat:" .. n, BusPlan.SEATS[n].at.Position + v3(0, 0.3, 0), "sit", { range = 6, near = -0.16 })
			end
		end
	end
	-- Open/close the glowing Lost & Found chest at any time (unless holding a fake/kid, handled above)
	if member(me.UserId).inside and item ~= "extinguisher" then
		add(
			"lid",
			BusPlan.LOST_BOX.Position + v3(0, 2.4, 0),
			if state.boxOpen then "lid_close" else "lid_open",
			{ range = 7.5, near = -0.04 }
		)
	end
	-- not through the wall, from the pavement
	local within = member(me.UserId).inside
	for n, w in if within then state.windows else {} do
		local at = BusPlan.WINDOWS[n].at.Position
		local tapped = dangerInfo
			and dangerInfo.id == "tapper"
			and dangerInfo.step == "here"
			and not dangerInfo.kind
			and dangerInfo.n == n
		if w.curtain and not tapped and hot[BusPlan.WINDOWS[n].row] then
			-- no air comes through a shut curtain: that first
			add("curtain:" .. n, at, "curtain_open", { range = WINDOW_REACH, near = 0.11 })
		elseif w.open then
			add("window:" .. n, at, "window_shut", { range = WINDOW_REACH, near = 0.08 })
		elseif tapped and ON.kind and item == "blanket" then
			-- only the picture of a blanket: nobody tells you what it does
			add("kind:tapper", at, "blanket_take", {
				near = 0.2,
				range = WINDOW_REACH,
				alt = {
					icon = "curtain_shut",
					act = function()
						ask("use", "curtain:" .. n)
					end,
				},
			})
		elseif tapped then
			add("curtain:" .. n, at, "curtain_shut", {
				near = 0.2,
				range = WINDOW_REACH,
				alt = {
					icon = "window_open",
					act = function()
						ask("use", "window:" .. n)
					end,
				},
			})
		else
			-- the blinds and the pane at any time; whatever else is there comes first. A hot kid in this row: the pane first
			local cloth = if w.curtain then "curtain_open" else "curtain_shut"
			local warm = hot[BusPlan.WINDOWS[n].row]
			if state.phase == "caught" or wave then
				add("curtain:" .. n, at, cloth, { range = WINDOW_REACH, near = -0.12, straight = true })
			elseif warm then
				add("window:" .. n, at, "window_open", {
					range = WINDOW_REACH,
					near = 0.1,
					alt = {
						icon = cloth,
						act = function()
							ask("use", "curtain:" .. n)
						end,
					},
				})
			elseif item ~= "extinguisher" then
				add("curtain:" .. n, at, cloth, {
					range = WINDOW_REACH,
					near = -0.12,
					straight = true,
					alt = {
						icon = "window_open",
						act = function()
							ask("use", "window:" .. n)
						end,
					},
				})
			end
		end
	end
	Offers.add(add, { state = state, item = item, within = within, trip = plan.trip, view = shelf })
	if within and not item and cosy and phase == "road" then
		for n in cosy.panes do
			add("pane:" .. n, BusPlan.WINDOWS[n].at.Position, "wipe", { range = WINDOW_REACH, near = 0.04 })
		end
	end
	if within and phase ~= "workshop" and cosy and cosy.sketch then
		cosy.sketch:offers(add, item, me.UserId, figures, state.keeps)
	end
	local today = state.twist
	if today and within then
		local cake = today.cake
		if cake and not cake.done and cake.left > 0 and cake.tilt > 0.12 then
			local tips = cake.tilt > 0.5
			add(
				"cake",
				Twist.cakeAt(),
				"cake_fix",
				{ range = 8, near = if tips then 0.12 else 0.08, key = if tips then "!" else nil }
			)
		end
		if today.mist then
			add("wipe", BusPlan.MIRROR.Position, "wipe", { range = 9, near = 0.06 })
		end
		if today.laps and (not item or item == "bag") then
			local bag = item == "bag" and today.hands[tostring(me.UserId)]
			for _, r in state.riders do
				local id = r.rider.id
				local owner = today.laps[tostring(id)]
				local fig = figures[id]
				local home = r.rider.home
				local wrong = owner == nil or twist.homes[owner] ~= home
				if bag and owner and twist.homes[bag] == twist.homes[owner] then
					continue -- two bags with the same mark: nothing would change
				end
				if
					fig
					and fig.seat
					and not fig.up
					and not fig.arms
					and not r.rider.costume
					and wrong
					and (bag or owner)
				then
					local right = bag and twist.homes[bag] == home
					add(
						"lap:" .. id,
						BusPlan.SEATS[fig.seat].at * v3(0, 1, -1),
						if bag then "lap_give" else "lap_take",
						{ near = if right then 0.14 else 0, key = if right then "!" else nil, rim = fig.f.model }
					)
				end
			end
		end
	end
	for n, on in if within then state.lamps else {} do
		if not on and not lacks("lamp", n) then
			add("lamp:" .. n, BusPlan.LAMPS[n] + v3(0, 1.8, 0), "relight", { range = 9 })
		end
	end
	if state.packer and figures[state.packer] then
		local id = state.packer
		local fig = figures[id]
		if item == "cocoa" then
			add("stay:" .. id, ATDOOR + v3(0, 1.8, 0), "cocoa_give", { hold = false, rim = fig.f.model, near = 0.12 })
		elseif item == "candy" and ON.calls then
			add("stay:" .. id, ATDOOR + v3(0, 1.8, 0), "candy", { hold = false, rim = fig.f.model, near = 0.14 })
		else
			-- also with a blanket or a mop in one paw: nobody should have to guess that the paws must be empty
			add("stay:" .. id, ATDOOR + v3(0, 1.8, 0), "sit_comfort", {
				hold = true,
				rim = fig.f.model,
				near = 0.12,
				alt = looksAt(id),
			})
		end
	end
	if visitors.boss and item == "cocoa" then
		add("boss", function()
			return visitors.boss and position({ f = visitors.boss } :: any) + v3(0, 3, 0) or nil
		end, "cocoa_give", { range = 9, near = 0.12 })
	end
	if visitors.trainee and state.boss and state.boss.who and not state.trainee and not item then
		add("trainee", TRAINEE + v3(0, 2, 0), "point", { range = 12, near = 0.1 })
	end
	if ON.kind and dangerInfo and dangerInfo.step == "here" and not dangerInfo.kind then
		if dangerInfo.id == "hitchhiker" and item == "cocoa" then
			local at = if state.driver == me.UserId then BusPlan.DRIVER.Position else BusPlan.FRONT_DOOR.Position
			add("kind:hitchhiker", at + v3(0, 3, 0), "cocoa_give", { range = 11, near = 0.2 })
		elseif dangerInfo.id == "fire" and not item and not dangerInfo.burnt then
			add("kind:fire", BusPlan.TEA.Position + v3(0, 0.6, 0), "cocoa_take", { range = 7 })
		end
	end
	-- there is only one extinguisher. While a friend sprays with it, two more paws at the hose help
	local sprayed = false
	for _, c in crew do
		sprayed = sprayed or (c.job == "fire" and c.item == "extinguisher")
	end
	local aims = item == "extinguisher" or sprayed
	if dangerInfo and dangerInfo.id == "fire" and dangerInfo.step == "here" and aims then
		add("fire", BusPlan.TEA.Position + v3(0, 2, 0), "exting", { range = 10, near = 0.2 })
	end
	if pull then
		local icon = if pull == "dry"
			then "lever_wheels"
			elseif pull == "air" then "lever_blimp"
			elseif pull == "dive" then "lever_sub"
			elseif state.mode == "dive" then "lever_up"
			else "lever_boat"
		add("lever", BusPlan.LEVER.Position, icon, { near = 0.2 })
	end
	if dangerInfo and dangerInfo.id == "lanternfish" and state.lit then
		add("switch", BusPlan.LIGHT_SWITCH.Position, "lights_off", { range = 9, near = 0.24 })
	end
	call(tale, "offers", add, item)
	local broken = state.wreck
	if phase == "stop" and broken and broken.step == "broken" then
		for n, at in BusPlan.MEND do
			if broken.done[n] < 1 then
				-- the sign is on the thing itself, so that you look at the little bus and not at the grass
				add("mend:" .. n, at + v3(4, 3.6, 0), "mend", { range = 9, near = 0.2 })
			end
		end
	end
	-- the round door at the back: the wheel, the rope, and shut again
	local mayTurn = ON.hatch and plan.trip >= Tune.HATCH.FROM and state.water ~= "dive" and state.water ~= "air"
	if mayTurn and pull ~= "dive" and pull ~= "air" and not Hands.driving then
		local at = BusPlan.BACK_LOCK.Position + v3(0, 2.4, -0.6)
		local late = state.late
		if late and state.hatch then
			if late.step == "rope" then
				add("pull", at, "rope_pull", { range = 8, near = 0.3 })
			else
				add("rope", at, "rope_throw", { range = 8, near = 0.3 })
			end
		elseif phase == "road" or phase == "caught" or phase == "stop" or phase == "trouble" then
			add("hatch", at, if state.hatch then "hatch_shut" else "hatch_open", {
				range = if late then 8 else 5.5,
				near = if late then 0.3 elseif state.hatch then 0.12 else 0,
				idle = not late and not state.hatch, -- nobody needs it now: the cocoa machine beside it goes first
			})
		end
	end
	if state.roof and state.roof.step == "loose" then
		add("strap", BusPlan.HATCH, "strap", { range = 8, near = 0.2 })
	end
	local fire = state.blimp
	if fire then
		if fire.heat < Tune.BLIMP.FEED_BELOW then
			add(
				"burner",
				BusPlan.BURNER,
				"burner",
				{ range = 8, near = if fire.heat < Tune.BLIMP.LOW then 0.2 else 0.04 }
			)
		end
		if fire.hole then
			add("sew", BusPlan.HATCH, "sew", { range = 8, near = 0.2 })
		elseif fire.heavy > 0 then
			add("sack", BusPlan.HATCH, "sack", { range = 8, near = 0.2 })
		end
	end
	for _, n in state.leaks or {} do
		if BusPlan.LEAKS[n] then
			add("leak:" .. n, BusPlan.LEAKS[n], "cork", { range = 8, near = 0.16 })
		end
	end
	if phase == "trouble" and state.work and state.work.id == "petrol" then
		if state.flow then
			add("nozzle", BusPlan.FILLER + v3(0.6, 0, 0), "nozzle_out", { range = 9, near = 0.1 })
		elseif state.work.done < 1 then
			add("nozzle", BusPlan.PETROL + v3(0, 3, 0), "nozzle", { range = 9, near = 0.1 })
		end
		for id, fig in figures do
			if (fig :: any).loo then
				add("knock:" .. id, BusPlan.LOO + v3(0, 3.4, 0), "knock", { range = 8 })
			end
		end
	elseif phase == "trouble" and state.work and state.work.done < 1 then
		local job = state.work
		local fix = BusPlan.FIX[job.id]
		local icon = if job.id == "tree"
			then "saw"
			elseif job.id == "tyre" then (if job.done < 0.4 then "jack" else "wheel")
			elseif job.id == "boil" then "water_bonnet"
			elseif job.id == "lamps" then "bulb"
			elseif job.id == "door" then "unjam"
			else "plank"
		for n, at in fix or BusPlan.HANDLES do
			-- the hands reach towards the bus, or towards the tree
			local to = if not fix
				then v3(0, 2.6, -1.4)
				elseif job.id == "tyre" then v3(-2.4, 1.6, 0)
				elseif job.id == "door" then v3(
					if n == 1 then -2.6 else 2.4,
					if n == 1 then 4 else 2.6,
					if n == 1 then 0 else -1.4
				)
				else v3(0, 3, 2.4)
			add("work:" .. n, at + to, icon, { range = 8 })
		end
	end
	return list
end
-- somebody gets off soon who has something to tell at home, and there is candy left
local function tells()
	local was = state.tells
	state.tells = nil
	if
		not ON.calls
		or state.phase ~= "road"
		or ((state.candy or 0) < 1 and item ~= "candy")
		or legStart + length(state.leg) - odo > 620
	then
		return
	end
	local stop = plan.legs[state.leg] and plan.legs[state.leg].stop
	for _, r in state.riders do
		local off = stop and (stop.kind == "lantern" or stop.kind == "home" and r.rider.home == stop.home)
		if off and r.gripes and #r.gripes > 0 and not r.sweet then
			state.tells = {
				at = BusPlan.SEATS[r.seat].at.Position,
				since = if was then was.since else workspace:GetServerTimeNow(),
			}
			return
		end
	end
end
local function sync()
	tells()
	if ON.calls then
		call(signs, "record", state.calls or 0, state.phase == "workshop")
	end
	local list = offers()
	for key, u in shown do
		if not list[key] then
			u.remove()
			shown[key] = nil
		end
	end
	for key, spec in list do
		if not shown[key] then
			shown[key] = Hands.add(spec)
		else
			shown[key].note(spec.note)
		end
	end
end

-- ---------------------------------------------------------------- the storm wave: who waits at the kerb
local function kerb()
	local leg = plan.legs[state.leg]
	if not leg or not leg.wave or state.phase ~= "road" then
		return
	end
	for _, k in leg.wave.kids do
		local at = legStart + k.at * length(state.leg)
		local ahead = at - odo
		if ahead < 230 and ahead > 10 and not figures[k.wait.rider.id] and not (k :: any).shown then
			(k :: any).shown = true
			local base = cf(BusPlan.KERB_X, BusPlan.GROUND, BusPlan.DOOR.Z) * OUTWARD
			local fig = newFigure(k.wait.rider, base)
			fig.roll, fig.base = at, base
			call(fig.f, "wave", 12)
			D.kit.sound("kid_kerb", base.Position)
		end
	end
end

-- ---------------------------------------------------------------- every frame
local sent, synced = 0, 0
local rises = 0 -- how long somebody who sits has been walking
local clock: number? = nil
local lit = 0
function Ride.step(dt: number)
	if not state then
		return
	end
	travel(dt)
	call(D.road, "setTravel", if Ride.viewing then view else odo - roadStart, speed)
	call(D.road, "setSway", sway)
	call(D.bus, "setSteer", if state.driver == me.UserId then Hands.steer() else sway)
	call(D.bus, "setSpeed", speed)
	-- golden evening, then the storm eats the colour
	local late = if #plan.legs > 0 then math.clamp((state.leg - 1) / #plan.legs, 0, 1) * 0.35 else 0
	late = if state.sunny then 0 elseif plan.sunny and state.phase ~= "workshop" then 0.62 else late
	local light = if state.phase == "caught" or wave
		then 1
		else math.max(
			late,
			math.clamp((25 - state.lead) / 25, 0, 1) * 0.8,
			if cosy and cosy.quiet then 0.42 else 0 -- a little darker: the lights of the town are seen going by
		)
	lit += (light - lit) * (1 - math.exp(-dt * 0.9)) -- never from one picture to the next
	call(D.road, "setLight", lit)
	kerb()
	homeAhead()
	stopAhead()
	-- with a stranger on board the break has an end. The clock over the gate is only seen for the last 30 s
	local ends = if state.phase == "workshop" then state.leaveAt else nil
	local left = if ends then math.max(0, ends - workspace:GetServerTimeNow()) else nil
	local whole = if left and left <= 30 then math.ceil(left) else nil
	if whole ~= clock then
		clock = whole
		call(signs, "clock", whole)
		if whole and whole <= 5 then
			D.kit.sound("clock_tick")
		end
	end
	for i = #places, 1, -1 do
		local p = places[i]
		if p.roll then
			roll(p.roll)
		end
		call(p.place, "step", dt)
		if odo - p.at > 260 then
			if p.place then
				call(p.place, "destroy")
			elseif p.shop and state.phase ~= "workshop" and p.leg == 0 then
				shop.model.Parent = nil
			end
			table.remove(places, i)
		end
	end
	call(shop, "step", dt)
	if stationRoll then
		roll(stationRoll)
		call(station, "step", dt)
		if odo - stationRoll.at > 160 then
			leaveStation()
		end
	end
	if troubleRoll then
		roll(troubleRoll)
		call(trouble, "step", dt)
		if odo - troubleRoll.at > 120 then
			call(trouble, "destroy")
			trouble, troubleRoll = nil, nil
		end
	elseif state.phase == "road" and plan.legs[state.leg] and plan.legs[state.leg].trouble then
		-- it can be seen from far away
		local t = plan.legs[state.leg].trouble
		local at = legStart + t.at * length(state.leg)
		if at - odo < 420 and at - odo > 2 then
			local ok, made = pcall(D.trouble.new, D.kit, t)
			if ok then
				trouble = made
				trouble.id = t.id
				trouble.model.Parent = D.parent
				troubleRoll = roller(trouble.model, at)
			end
		end
	end
	local x = danger or (dangerRoll and dangerRoll.stay)
	if x then
		call(x, "step", dt)
		if dangerRoll and x.model and x.model.Parent then
			if not dangerRoll.roll then
				dangerRoll.roll = roller(x.model, dangerRoll.at + (if x.stands then 0 else -BusPlan.DOOR.Z * 0))
			end
			roll(dangerRoll.roll)
		end
	end
	local sitting: { [number]: any } = {}
	for id, fig in figures do
		if fig.roll and fig.base then
			call(fig.f, "place", fig.base + away(fig.roll))
			if odo - fig.roll > 120 then
				drop(id)
				continue
			end
		end
		call(fig.f, "lean", sway)
		call(fig.f, "step", dt)
		if fig.seat and fig.f.seat then
			sitting[fig.seat] = fig.f
		end
		if fig.ice then
			stepIce(fig)
		end
	end
	Pair.step()
	call(belts, "step", sitting)
	if clues then
		clues:step(dt, function(n)
			return state.lamps[n] == true
		end)
	end
	call(cosy, "step", dt, figures, state)
	if twist then
		twist:step(dt, figures, function(id)
			local fig = figures[id]
			return fig ~= nil
				and fig.seat ~= nil
				and not (fig.arms or fig.up or fig.out)
				and (position(fig) - BusPlan.SEATS[fig.seat].at.Position).Magnitude < 2.2
		end)
	end
	if shelf then
		call(shelf, "step", dt, function(id: number): CFrame?
			local fig = figures[id]
			if not fig then
				return nil
			end
			local root = fig.f.root
			local at = if typeof(root) == "CFrame" then root else fig.f.model:GetPivot()
			local _, turn = at:ToOrientation()
			return cf(at.Position) * CFrame.Angles(0, turn, 0)
		end, function(id: number): number?
			local fig = figures[id]
			local n = fig and not (fig.arms or fig.up or fig.out) and fig.seat
			return if fig and n and (position(fig) - BusPlan.SEATS[n].at.Position).Magnitude < 2.2 then n else nil
		end, function(id: number): Model?
			return things[id]
		end)
	end
	call(tale, "step", dt, speed)
	for name, v in visitors do
		call(v, "step", dt)
		if name == "trainee" and not visitors.boss and state.trainee ~= "driver" then
			leaves(name)
		end
	end
	for i = #extra, 1, -1 do
		local e = extra[i]
		if e.at then
			call(e.f, "place", e.base + away(e.at))
		elseif state.phase == "road" then
			e.gone = true
		end
		call(e.f, "step", dt)
		if e.gone or (e.at and odo - e.at > 150) then
			e.f:destroy()
			table.remove(extra, i)
		end
	end
	for _, p in peeks do
		call(p, "step", dt)
	end
	if boxPeek then
		call(boxPeek, "step", dt)
	end
	-- it opens by itself for whoever brings something
	local brought = false
	for _, fig in figures do
		brought = brought or fig.holder ~= nil
	end
	call(D.bus.inside, "hungry", brought)
	-- drawn curtains keep the daylight out, for whoever is in the bus
	local drawn = 0
	for _, w in state.windows do
		drawn += if w.curtain then 0.1 else 0
	end
	local mine = member(me.UserId)
	room += ((if mine and mine.inside then drawn else 0) - room) * (1 - math.exp(-dt * 4))
	call(D.road, "setRoom", if room < 0.004 then 0 else room)
	for _, c in crew do
		call(c.c, "step", dt)
	end
	Later.step(dt)
	Hands.doorOpen = state.door == true
	Hands.wideDoor = state.parts ~= nil and state.parts.door == true
	plainCall(D.crew.paws, "wheel", Hands.steer(), Hands.slow())
	plainCall(
		D.crew.paws,
		"workAt",
		if Hands.working and Hands.target and not Hands.target.spec.anywhere then Hands.target.at else nil
	)
	Panel.step(dt)
	plainCall(D.crew.paws, "outside", math.max(Hands.outside, Panel.lean.k))
	plainCall(D.crew.paws, "step", workspace.CurrentCamera, dt)
	stepFoam()
	call(storm, "step", dt)
	if storm and storm.look then
		call(D.bus.mirror, "storm", storm.look)
		local event = storm.look.event
		if event == "reveal" then
			-- everybody on the bus turns round to the window at the back
			task.delay(2.4, plainCall, D.folk, "glance", v3(0, 10, 19), 5)
		elseif event == "blink" then
			for _, s in state.riders do
				local fig = figures[s.rider.id]
				if fig and fig.seat then
					D.kit.say("bear_kid_3", fig.f)
					call(fig.f, "talk", 2)
					break
				end
			end
		end
	end
	call(water, "step", dt)
	if state.water == "dive" then
		-- a repair on the road needs air to breathe, and nobody walks out of it
		if (state.phase == "trouble") ~= standsAt then
			standsAt = state.phase == "trouble"
			call(water, "stand", if standsAt then odo - legStart else nil)
		end
		local root = Hands.root()
		local deep = water and water.deep
		if root and deep and not Hands.driving and (state.phase == "stop" or state.phase == "trouble") then
			local back = deep:hold(root.Position)
			if back then
				root.CFrame = CFrame.new(back) * root.CFrame.Rotation
			end
		end
	end
	call(flight, "step", dt, state and state.blimp)
	call(flight, "rest", figures, os.clock())
	call(hatch, "step", dt, speed, water)
	if Ride.caught then
		call(signs, "caught", math.max(0, Ride.caught.till - os.clock()), Ride.caught.need, Ride.caught.done)
	end
	synced += dt
	if synced > 0.12 then
		synced = 0
		sync()
	end
	local target = Hands.target
	local looks = if ON.check then myLook() else nil
	if looks then
		if target and target.spec.icon == "grab_kid" then
			looking.seen = os.clock()
		elseif os.clock() - looking.seen > Tune.CHECK_AWAY then
			looking.seen = os.clock() -- asked again if the server did not hear it
			D.kit.ask("use", "leave:" .. looks.id)
		end
	end
	local one, two = Hands.key()
	local switch: any = nil
	if Panel.lean.on then
		switch, one, two = Panel.badge()
	end
	call(
		signs,
		"badge",
		if switch
			then switch
			elseif target and (Ride.playing or Ride.yard) then {
				icon = target.spec.icon,
				note = target.spec.note,
				alt = target.spec.alt and target.spec.alt.icon,
				at = target.at,
				rim = target.spec.rim,
			}
			else nil,
		one,
		two
	)
	call(signs, "step", dt)
	-- whoever sits and walks off gets up
	local walks = false
	if not Hands.driving and state.crew and member(me.UserId).seat then
		local c = me.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		walks = h ~= nil and h.MoveDirection.Magnitude > 0.4
	end
	rises = if walks then rises + dt else 0
	if rises > 0.15 then
		rises = -1
		D.kit.ask("use", "stand")
	end
	sent += dt
	if sent > 0.1 then
		sent = 0
		local root = Hands.root()
		local arms = root ~= nil
			and state.phase == "road"
			and item == nil
			and not Hands.driving
			and math.abs(root.Position.X - BusPlan.IN.X) < 4
			and math.abs(root.Position.Z - BusPlan.IN.Z) < 3.5
		plainCall(D.crew.paws, "arms", arms)
		Ride.arms = arms
		D.feel(if Hands.driving then Hands.steer() else 0, Hands.driving and Hands.slow(), arms)
	end
end
Ride.arms = false

function Ride.now(): any
	return {
		state = state,
		plan = plan,
		you = you,
		figures = figures,
		things = things,
		crew = crew,
		cards = cards,
		odo = odo,
		dist = odo - legStart,
		speed = speed,
		x = told.x,
		phase = state and state.phase,
		doorWant = D and D.bus and D.bus.doorWant,
		veil = D and D.road and D.road.veil,
		danger = dangerInfo,
		pull = pull,
		item = item,
		shop = shopList,
		spots = shop and shop.spots,
		eyes = eyes,
		wave = wave,
		waterY = if water then water.y else -40,
		waterLevel = waterLevel,
		high = if flight then flight.high else 0,
		bank = if flight then flight.bank else 0,
	}
end

function Ride.start(deps: any)
	D = deps
	local strapped = Belts.new(D.parent)
	strapped.click = function(shut: boolean, at: Vector3)
		D.kit.sound(if shut then "kid_belt" else "kid_unbelt", at)
	end
	belts = strapped
	local kit: any = {
		parent = D.parent,
		me = me,
		now = function()
			return workspace:GetServerTimeNow()
		end,
		state = function()
			return state
		end,
		plan = function()
			return plan
		end,
		ask = D.ask,
		use = function(job: string, at: any, o: any?): any
			local kind = string.match(job, "^%a+") or ""
			return Hands.add({
				at = at,
				range = o and o.range or 7.5,
				icon = o and o.icon or kind,
				rim = o and o.rim,
				act = function()
					D.ask("use", job)
				end,
				hold = if HOLDS[kind]
					then function(on: boolean)
						D.ask("hold", job, on)
					end
					else nil,
			})
		end,
		sound = D.sound,
		moment = D.moment,
		say = function(line: string, by: any?, words: any?)
			-- only Marge and Lou speak over the radio. Everybody else is heard where they are
			if by == "box" then
				by = BusPlan.LOST_BOX.Position + v3(0, 3, 0)
			elseif by == "wreck" then
				by = BusPlan.MEND[2] + v3(0, 6, 0)
			elseif by == "sign" then
				local window = dangerInfo and dangerInfo.id == "tapper" and BusPlan.WINDOWS[dangerInfo.n]
				by = if window
					then window.at.Position
					elseif danger and typeof(danger.model) == "Instance" then danger.model :: any
					else BusPlan.STEP_OUT.Position + v3(0, 5, 0)
			end
			if by == "radio" or by == "lou" or by == nil then
				call(signs, "radio", line, words, by)
			else
				call(signs, "bubble", line, by, words)
			end
			local kind = string.match(line, "^%a+") :: string
			-- the stories have the voice of the kids, the fakes of trip 20 their own
			local grown = GROWN[string.sub(line, 1, 3)]
			local ours = string.match(line, "^%a+_(%a+)_%d+$")
			local voice = if grown
				then grown
				elseif kind == "cpy" then (if ours == "alien" then "a" elseif ours == "radio" then "rad" else "k")
				elseif kind == "st" or kind == "ky" then "k"
				elseif kind == "jun" then "fam"
				elseif kind == "t" then "a"
				else kind
			D.sound("say_" .. voice)
		end,
		folk = D.folk,
		things = D.things,
		bus = D.bus,
		road = D.road,
	}
	D.kit = kit
	Ride.kit = kit
	if D.crew.paws then
		D.crew.paws.kit = kit
	end
	local mark: (string) -> () = D.mark or function() end
	signs = plainCall(D.signs, "new", kit)
	mark("signs")
	local hasAct, act = pcall(function()
		return (require :: any)((script.Parent :: any).Ui.Act)
	end)
	Panel.start({
		call = call,
		kit = kit,
		parent = D.parent,
		inside = function()
			return D.bus.inside
		end,
		state = function()
			return state
		end,
		figures = figures,
		position = position,
		toSeat = toSeat,
		friend = function(user: number): any
			return crew[user] and crew[user].c
		end,
		me = me.UserId,
		item = function()
			return item
		end,
		act = if hasAct then act else nil,
	})
	Later.start({
		laugh = laugh,
		kit = kit,
		crew = D.crew,
		bus = D.bus,
		road = D.road,
		me = me.UserId,
		signs = function(): any
			return signs
		end,
		friend = function(user: number): any
			return crew[user] and crew[user].c
		end,
		state = function(): any
			return state
		end,
	})
	Pair.start({
		call = call,
		kit = kit,
		state = function()
			return state
		end,
		figures = figures,
		position = position,
		woken = woken,
		holder = leaderOf,
		friend = function(user: number): any
			return crew[user] and crew[user].c
		end,
		fur = furOf,
		paws = function(): any
			return D.crew.paws
		end,
		me = me.UserId,
		item = function()
			return item
		end,
	})
	twist = Twist.new(kit)
	clues = Clues.new(kit)
	Ride.twist = twist
	shelf = Shelf.new(kit)
	cosy = Cosy.new({ kit = kit, bus = D.bus, road = D.road, playerOf = playerOf, sketch = ON.draw })
	tale = Stories.new(kit, {
		here = here,
		away = away,
		odo = function(): number
			return odo
		end,
		start = function(): number
			return legStart
		end,
		-- the first two of this name who waited here, else whoever of them is on board
		rider = function(kid: string): any
			for _, w in if plan and state and state.leg > 0 then plan.legs[state.leg].stop.waiting else {} do
				if w.rider.kid == kid then
					local fig = figures[w.rider.id]
					return fig and fig.f
				end
			end
			for _, fig in figures do
				if fig.rider.kid == kid and not fig.alien then
					return fig.f
				end
			end
			return nil
		end,
		trip = function(): number
			return if plan then plan.trip else 1
		end,
		-- somebody who is awake
		someone = function(): any
			for _, fig in figures do
				if fig.seat and not fig.want and not fig.up and not fig.alien then
					return fig.f
				end
			end
			return nil
		end,
		seat = function(): number?
			local mine = state and member(me.UserId)
			return mine and mine.seat
		end,
		shop = function(): any
			return shop
		end,
		visitor = function(name: string): any
			return visitors[name]
		end,
	})
	Ride.signs = signs
	-- Folded benches show chalk drawings underneath; no masking-tape sign needed.
	-- nobody sees these two before the first drive: they are built while the title is up, and then told how things stand
	local later: (() -> (), boolean?) -> () = D.later or function(f)
		task.spawn(f)
	end
	later(function()
		local made = plainCall(D.storm, "new", kit)
		storm = made
		if state then
			call(made, "lead", state.lead)
			call(made, "wave", if wave then 1 else 0)
			call(made, "caught", if state.phase == "caught" then 1 else 0)
		end
	end)
	later(function()
		local made = plainCall(D.water, "new", kit, D.bus, D.road)
		water = made
		if state and plan then
			call(made, "flood", plan.flood)
			call(made, "set", lake(), 0)
			dives(math.max(state.leg, 1))
		end
	end)
	flight = Flight.new(D.bus, D.road)
	hatch = Hatch.new(kit, D.bus)
	flight.off = function()
		-- the wheels leave the ground
		D.kit.moment("liftoff")
		D.kit.sound("suspension", v3(0, 0, 0))
		laugh()
	end
	shop = plainCall(D.places, "workshop", kit)
	mark("workshop")
	if shop then
		shop.home = {}
		for _, x in shop.model:GetDescendants() do
			if x:IsA("BasePart") then
				shop.home[x] = x.CFrame
			end
		end
		if shop.stream then
			later(function()
				call(shop, "stream")
			end, true)
		end
	end
	local press = Hands.onUse
	Hands.onUse = function()
		press()
		local t = Hands.target
		if t and not t.spec.anywhere then
			local icon = if type(t.spec.icon) == "function" then t.spec.icon() else t.spec.icon
			if icon == "cocoa_pour" then
				plainCall(D.crew.paws, "action", "pour", t.at)
			elseif icon == "curtain_shut" then
				plainCall(D.crew.paws, "action", "blind_shut", t.at)
			elseif icon == "curtain_open" then
				plainCall(D.crew.paws, "action", "blind_open", t.at)
			elseif icon == "grab" or string.sub(icon, -5) == "_take" then
				plainCall(D.crew.paws, "action", "grab", t.at)
			else
				plainCall(D.crew.paws, "reach", t.at)
			end
		end
	end
	Hands.onLeave = function()
		D.ask("wheel", false)
	end
	Hands.onSing = function(on: boolean)
		D.ask("hold", "sing", on)
	end
	local honked = 0
	Hands.onHorn = function()
		local root = Hands.root()
		local near = root and (root.Position - BusPlan.DRIVER.Position).Magnitude < 8
		if not Hands.driving and (not near or state.driver) or os.clock() - honked < Tune.HORN_AGAIN then
			return
		end
		-- under your own paw it sounds at once
		honked = os.clock()
		call(signs, "horn")
		plainCall(D.crew.paws, "horn")
		D.kit.sound("bus_horn", BusPlan.DRIVER.Position)
		D.ask("use", "horn")
	end
	Hands.onPoint = function(look: Vector3)
		plainCall(D.crew.paws, "point")
		-- at the wheel: into the mirror, when I look there
		local cam = workspace.CurrentCamera
		if Hands.driving then
			local at = call(D.bus.mirror, "pick", cam.ViewportSize / 2)
			if typeof(at) == "Vector3" then
				D.ask("point", at)
				return
			end
		end
		-- where my look meets the floor or a wall of the bus, or the ground outside
		local from = cam.CFrame.Position
		local inside = math.abs(from.X) < BusPlan.INNER_X and math.abs(from.Z) < 24
		local best = 60
		local function plane(at: number, p: number, d: number)
			if math.abs(d) > 1e-4 then
				local t = (at - p) / d
				if t > 0.5 and t < best then
					best = t
				end
			end
		end
		plane(if inside then 0.5 else BusPlan.GROUND, from.Y, look.Y)
		if inside then
			plane(BusPlan.BENCH.X, from.X, math.max(look.X, 0))
			plane(-BusPlan.BENCH.X, from.X, math.min(look.X, 0))
			plane(23, from.Z, look.Z)
		end
		D.ask("point", from + look * best)
	end
end
Ride.signs = nil :: any
Ride.twist = nil :: any

return Ride
