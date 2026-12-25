--!strict
--[[ Signs: everything that is drawn or written (docs/contract.md, part 7). Made of paper, enamel, felt, brass, chalk: docs/look.md.
  local s = Signs.new(kit)
In the world
  s:card(card) -> Model                1.6 x 1 studs. alive: the photograph waves
  s:route(plan, state)  s:lead(by)     the strip over the windscreen
  s:want(figure, want?, gave?)  s:doubt(figure, on)  s:paw(at, stripe)
  s:price(item, at) -> tag             tag:set(item), tag:remove(). item = { id, price, own, can }
On the screen
  s:read(card?)                        large while you look at somebody
  s:bubble(line, by, words?)  s:radio(line, words?)   ids from copy.md
  s:log(pages?)                        the log book, nil shuts it
  s:caught(left?, need, done)          nil: out of the storm, or over
  s:ticket(data, done)  s:over(data, done)            done() / done("stage" | "workshop")
  s:title(done, reached?)  s:stages(reached, done)  s:coat(now, taken, done)
  s:board(sheet?, o)                   "pause" "settings" "leave" "lost" "save": the clipboard of the driver
  s:pay(pay, at)  s:coins(n, show)
  s:job(job, item?) -> icon, word      for the badge of kit.use
  s:step(dt, drive?)                   drive = the newest { dist, speed, x, lead }
  s:clear()                            a new trip: nothing old hangs around ]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)
local Words = require(ReplicatedStorage.Shared.Words)
local Act = require(script.Parent.Act)
local Board = require(script.Parent.Board)
local Card = require(script.Parent.Card)
local Coat = require(script.Parent.Coat)
local Dash = require(script.Parent.Dash)
local Desk = require(script.Parent.Desk)
local Drawing = require(script.Parent.Drawing)
local Goods = require(script.Parent.Goods)
local Hands = require(script.Parent.Parent.Hands)
local Jobs = require(script.Parent.Jobs)
local Keep = require(script.Parent.Keep)
local Log = require(script.Parent.Log)
local Machine = require(script.Parent.Machine)
local Move = require(script.Parent.Move)
local Noise = require(script.Parent.Noise)
local Over = require(script.Parent.Over)
local Pictures = require(script.Parent.Pictures)
local Pins = require(script.Parent.Pins)
local Portrait = require(script.Parent.Portrait)
local Price = require(script.Parent.Price)
local Route = require(script.Parent.Route)
local Sense = require(script.Parent.Sense)
local Set = require(script.Parent.Set)
local Shelf = require(script.Parent.Shelf)
local Start = require(script.Parent.Start)
local Stock = require(script.Parent.Stock)
local Storm = require(script.Parent.Storm)
local Talk = require(script.Parent.Talk)
local Thumbs = require(script.Parent.Thumbs)
local Trip = require(script.Parent.Trip)

local Signs = {}
Signs.__index = Signs
Signs.PLAN = 2
Signs.yard = false -- we are in the yard of the depot: no gauges and no next step of a trip

type Hanging = Act.Target
export type Signs = typeof(setmetatable(
	{} :: {
		kit: any,
		gui: ScreenGui,
		strip: any,
		trip: number,
		mean: Hanging?,
		one: string,
		two: string,
		since: number,
		told: number?,
	},
	Signs
))

local layer: ScreenGui? = nil
-- the cog: for a finger below Roblox's own buttons, with keys beside them and with its letter, because a hidden mouse cannot
-- press it. On a gamepad the button beside the middle
local tab: TextButton? = nil
local tabKey: Frame? = nil
local papers: { [Model]: TripTypes.Card } = {}
local reading: TripTypes.Card? = nil
local known: { [string]: boolean }? = nil
local function pause(self: any)
	if Board.isOpen() then
		-- the key that opened it closes it, also from the pages behind it
		local page = Board.sheet()
		if page == "pause" or page == "keys" or page == "settings" or page == "audio" or page == "leave" then
			Board.show(nil)
		end
	elseif not self:busy() and self.kit.me ~= nil then
		Board.show("pause", {
			book = if known and next(known)
				then function()
					self:book()
				end
				else nil,
			leave = self.kit.leave or function()
				Players.LocalPlayer:Kick(Words.get("leave_body"))
			end,
		})
	end
end
local function gui(): ScreenGui
	local have = layer
	if have then
		return have
	end
	Stock.fill()
	-- what is only there for rare moments is painted when somebody looks at it
	Goods.lazy = true
	Shelf.fill()
	Pictures.fill()
	Goods.lazy = false
	-- the title hangs there first, then the first things in the bus
	local first = { "badge", "eye", "tin", "label_job", "cog", "round", "bulb_on", "bulb_off", "bokeh" }
	for _, name in first do
		Goods.hurry(name)
	end
	local g = Instance.new("ScreenGui")
	g.Name = "Signs"
	g.IgnoreGuiInset = true
	g.ClipToDeviceSafeArea = false -- what slides in and what darkens goes to the very edge
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = 3
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	layer = g
	Move.fit()
	-- the lowest first
	Act.build(g)
	Sense.build(g)
	Talk.build(g)
	Card.build(g)
	Dash.build(g)
	Storm.build(g)
	Trip.build(g)
	Coat.build(g)
	Start.build(g)
	Log.build(g)
	Board.build(g)
	Keep.build(g)
	return g
end

function Signs.new(kit: any): Signs
	local s = setmetatable({
		kit = kit,
		gui = gui(),
		strip = nil :: any,
		trip = 1,
		mean = nil :: Hanging?,
		one = "E",
		two = "Q",
		since = 0,
		told = nil :: number?,
	}, Signs)
	UserInputService.InputBegan:Connect(function(i, used)
		-- Tab lies beside the hand that walks. P stays for whoever knows it
		local key = i.KeyCode
		if not used and (key == Enum.KeyCode.Tab or key == Enum.KeyCode.P or key == Enum.KeyCode.ButtonSelect) then
			pause(s)
		end
	end)
	-- Masking-tape wall notes removed: objects in the bus explain themselves visually.
	-- the server says why a button on my coat went out or came back
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local tell = if remotes then remotes:FindFirstChild("Tell") else nil
	if tell and tell:IsA("RemoteEvent") then
		tell.OnClientEvent:Connect(function(topic: string, d: any)
			if (topic == "scare" or topic == "brave") and d and d.user == Players.LocalPlayer.UserId then
				s:why(d.by, d.why)
			end
		end)
	end
	local cog = Set.frame(s.gui, "Pause", 64, 64, 46, 108, 4)
	Set.image(cog, "round", 32, 33, 1, 0.52)
	Set.image(cog, "cog", 32, 32, 2, 0.9)
	tab = Desk.touch(cog, 32, 32, 64, 64, function()
		pause(s)
	end, cog)
	cog.Visible = false
	local letter = Set.frame(cog, "Key", 60, 40, 94, 32, 3)
	letter.BackgroundTransparency, letter.BackgroundColor3 = 0, Color3.fromHex("F2B63A")
	Instance.new("UICorner", letter).CornerRadius = UDim.new(0, 9)
	Set.text(letter, "Tab", 25, Color3.fromHex("2A2145"), 30, 20, 54, 34, { z = 4 })
	tabKey = letter
	local play: any = kit.sound
	if play then
		Move.sound = function(name: string, volume: number?)
			local is = Noise[name]
			if is then
				(play :: any)(is[1], nil, is[2])
			else
				(play :: any)(name, nil, volume)
			end
		end
	end
	Portrait.folk = kit.folk
	-- the figures of the crew for the coat pictures; without that part the painted faces stay
	local crew = script.Parent.Parent:FindFirstChild("Crew")
	local figure = crew and crew:FindFirstChild("Figure")
	if figure then
		task.spawn(function()
			local ok, made = pcall(require :: any, figure)
			Portrait.crew = if ok then made else nil
		end)
	end
	s.strip = Route.new(kit.parent, BusPlan.ROUTE)
	return s
end

-- ---------------------------------------------------------------- in the world
function Signs.card(_: Signs, card: TripTypes.Card): Model
	local m = Card.model(card)
	papers[m] = card
	return m
end
function Signs.route(self: Signs, plan: TripTypes.Plan?, state: TripTypes.State)
	if plan then
		self.trip = plan.trip
		Card.plan = plan
	end
	self.strip.set(plan, state)
end
function Signs.lead(self: Signs, by: number)
	self.strip.lead(by)
end
function Signs.want(self: Signs, figure: any, want: string?, gave: boolean?)
	local rings = (self :: any).rings
	if rings and want ~= "frozen" then
		rings[figure] = nil -- it may also come home, or be carried off, before the clock is over
	end
	Over.want(figure, want, gave)
end
function Signs.doubt(_: Signs, figure: any, on: boolean)
	Over.doubt(figure, on)
end
function Signs.paw(_: Signs, at: Vector3, stripe: number)
	Over.paw(at, stripe)
end
-- a ring that runs out around the wish of this one: clock(figure, 1 to 0), clock(figure) takes it away.
-- clock(seconds) is the one over the gate at Lou's
function Signs.clock(_: Signs, what: any, k: number?)
	if type(what) == "table" then
		Over.ring(what, k)
	else
		Storm.gate(what)
	end
end
-- the same for a kid stiff with cold: it runs down by itself from now on. Ride only says when it begins
function Signs.ring(self: Signs, figure: any, seconds: number?)
	local running = self :: any
	running.rings = running.rings or {}
	running.rings[figure] = seconds and { left = seconds, all = math.max(seconds, Tune.FROZEN_TIME) } or nil
	Over.ring(figure, if seconds then running.rings[figure].left / running.rings[figure].all else nil)
end
function Signs.price(_: Signs, item: Price.Item, at: Vector3 | CFrame): Price.Tag
	return Price.new(item, at)
end

-- ---------------------------------------------------------------- on the screen
-- the card somebody holds up: whoever looks at it from near sees it large in front of him, until he looks away
local function look(self: any, cam: Camera, hide: boolean)
	local best: TripTypes.Card? = nil
	local most = 0.982
	-- whoever can be stopped, let on or grabbed now: that one, wherever its card is
	local mean: Hanging? = self.mean
	local asks = mean ~= nil and (mean.icon == "card_stop" or mean.icon == "grab_kid")
	local asked = if mean and asks and not hide then mean.at else nil
	if asked then
		local near = 7
		for m, card in papers do
			local p = m.PrimaryPart
			local far = if p then (p.Position - asked).Magnitude else 99
			if far < near then
				best, near, most = card, far, 2
			end
		end
	end
	for m, card in papers do
		local p = m.PrimaryPart
		if not p then
			papers[m] = nil
		elseif not hide and m:IsDescendantOf(workspace) then
			local to = p.Position - cam.CFrame.Position
			local far = to.Magnitude
			if far < 11 and far > 0.1 then
				-- the one that is large already stays a little longer
				local k = cam.CFrame.LookVector:Dot(to / far) + (if reading == card then 0.012 else 0)
				if k > most then
					best, most = card, k
				end
			end
		end
	end
	if best ~= reading then
		reading = best
		self:read(best)
	end
end
function Signs.read(_: Signs, card: TripTypes.Card?)
	Card.read(card)
end
function Signs.bubble(self: Signs, line: string, by: any, words: { [string]: any }?)
	if by == "radio" or by == nil then
		self:radio(line, words, by)
	else
		Talk.bubble(Words.get(line, words), by)
	end
end
function Signs.radio(_: Signs, line: string, words: { [string]: any }?, by: string?)
	Talk.radio(Words.get(line, words), by)
end
-- what you can do now: Ride tells it every frame. target = { icon, alt?, at, rim? }
function Signs.badge(self: Signs, target: Hanging?, one: string?, two: string?)
	self.mean, self.one, self.two = target, one or "", two or ""
end
function Signs.work(_: Signs, _: string, done: number, _: any?)
	Act.work(done)
end
function Signs.jump(self: Signs, by: number, _: string?)
	self.strip.lead(by)
end
-- the whole list each time. Who meets something new sees its page at the side
function Signs.log(_: Signs, pages: { string }?)
	if not pages then
		Log.show(nil)
		return
	end
	local before = known
	local now: { [string]: boolean } = {}
	for i, id in pages do
		now[id] = true
		-- the first list we ever hear has the new one at its end
		if (before and not before[id]) or (not before and i == #pages) then
			Log.new_(id)
		end
	end
	known = now
end
function Signs.book(_: Signs)
	local list: { string } = {}
	local have: { [string]: boolean } = known or {}
	for id in have do
		table.insert(list, id)
	end
	table.sort(list)
	Log.show(list)
end
function Signs.caught(_: Signs, left: number?, need: number?, done: number?)
	-- the run is over: the clock has nothing to say any more
	Dash.caught(if Trip.isOpen() then nil else left, need or 0, done or 0)
end
-- me and the coats of the others
local function now_(self: Signs): any
	local read: any = self.kit.state
	return if read then (read :: any)() else nil
end
local function people(self: Signs): Trip.Me
	local state: any = now_(self)
	local id = Players.LocalPlayer.UserId
	local me: Trip.Me = { user = tostring(id), animal = "bear", stripe = 1, crew = {}, plan = Card.plan }
	for _, m in (if state then state.crew else {}) :: { any } do
		me.crew[m.user] = { animal = m.animal, stripe = m.stripe }
		if m.user == id then
			me.animal, me.stripe = m.animal, m.stripe
		end
	end
	return me
end
function Signs.ticket(self: Signs, data: any, done: (() -> ())?)
	local me = people(self)
	Trip.ticket(data, done or function() end, me)
	-- and later it hangs in the bus
	local star = data.star
	if star then
		local who = me.crew[star.user] or { animal = me.animal, stripe = me.stripe }
		Pins.drawing(self.kit.parent, self:drawing(who.animal, who.stripe, star.what))
	end
end
function Signs.over(_: Signs, data: any, done: (string) -> ())
	Dash.caught(nil, 0, 0)
	Talk.clear()
	Trip.over(data, done)
end
-- The title before there is a bus: kit needs only `state` ({ crew, reached, best }) and `ask`
function Signs.early(kit: any): Signs
	return setmetatable({ kit = kit, gui = gui() } :: any, Signs)
end
-- there: the first picture has shown the same name and buttons, so nothing slides in
function Signs.title(self: Signs, done: () -> (), there: boolean?, others: (() -> ())?)
	if Start.isOpen() then
		return
	end
	local me = people(self)
	local state: any = now_(self)
	local reached = if state then state.reached or 1 else 1
	local best = if state then state.best else nil
	local ask: any = self.kit.ask
	Start.title(done, reached, {
		there = there,
		others = others,
		animal = me.animal,
		stripe = me.stripe,
		coat = function()
			self:coat(me, nil, function(animal, stripe)
				if ask then
					(ask :: any)("crew", animal, stripe)
				end
				me.animal, me.stripe = animal, stripe
				Start.wear(animal, stripe)
			end)
		end,
		set = function()
			Board.show("settings")
		end,
		stage = function()
			Start.stages(reached, best, function(n)
				if n then
					if ask then
						(ask :: any)("begin", n)
					end
					Start.drive()
				end
			end)
		end,
	})
end
function Signs.stages(_: Signs, reached: number, done: (number?) -> ())
	Start.stages(reached, nil, done)
end
-- the roll comes down: Trip 4
function Signs.newTrip(_: Signs, n: number)
	Start.trip(n)
end
function Signs.coat(
	_: Signs,
	now: Coat.Now,
	taken: { string }?,
	done: (string, number) -> (),
	try: ((string, number) -> ())?
)
	Coat.show(now, taken or {}, done, try)
end
function Signs.board(_: Signs, sheet: string?, o: Board.Hooks?)
	Board.show(sheet, o)
end
-- why a button on my coat went out (by below 0) or came back. why = "danger" "wrong" "sad" "mug" "kid" "calm" "box" "song"
function Signs.why(_: Signs, by: number, why: string)
	Sense.why(by, why)
end
-- masking tape with handwriting on something in the bus or in the hall
function Signs.note(self: Signs, at: CFrame, id: string): Part
	return Sense.note(self.kit.parent, at, if string.sub(id, 1, 5) == "note_" then id else "note_" .. id)
end
-- a drawing to pin up: { animal, stripe, what, line? }
function Signs.drawing(_: Signs, animal: string, stripe: number, what: string): Model
	return Drawing.model(animal, stripe, what, "")
end
function Signs.pay(self: Signs, pay: number, at: Vector3)
	Trip.pay(self.gui, pay, at)
end
function Signs.coins(self: Signs, n: number, show: boolean)
	Trip.coins(self.gui, n, show)
end
function Signs.record(_: Signs, n: number, _: boolean?)
	Dash.calls(n)
end
-- the horn was found: its key need not be shown again
function Signs.horn(_: Signs)
	Dash.honked()
end
function Signs.job(_: Signs, job: string, item: string?): (string, string)
	return Jobs.of(job, item)
end
-- something large is on the screen and the mouse belongs to it
function Signs.busy(_: Signs): boolean
	return Trip.isOpen() or Start.isOpen() or Coat.isOpen() or Board.isOpen() or Log.isOpen()
end
function Signs.hide(_: Signs, what: string)
	if what == "ticket" or what == "over" then
		Trip.hide()
	elseif what == "title" or what == "stages" then
		Start.hide()
	elseif what == "coat" then
		Coat.hide()
	elseif what == "log" then
		Log.show(nil)
	elseif what == "board" then
		Board.show(nil)
	end
end

-- how many kids there are to bring home on this trip. Nobody waits for you under the tree of a kid whose card you do not have
function Signs.kids(self: Signs, state: any): number
	local read: any = self.kit.plan
	local plan: any = if read then (read :: any)() else nil
	if not plan or not plan.legs then
		return 0
	end
	local n = 0
	for _, list in Route.belongs(plan) do
		n += #list
	end
	for _, leg in plan.legs do
		local s = leg.stop
		if s.kind == "rescue" and not table.find(state.cards, s.card) then
			local out = true
			for _, w in s.waiting do
				for _, r in state.riders do
					out = out and r.rider.id ~= w.rider.id
				end
				out = out and not table.find(state.home, w.rider.id)
			end
			n -= if out then 1 else 0
		end
	end
	return math.max(n, #state.home)
end
function Signs.step(self: Signs, dt: number, drive: { dist: number?, lead: number? }?)
	Move.fit()
	dt = math.min(dt, 0.1) / Move.slow
	local busy = self:busy() or Trip.covers()
	local outside = Hands.outside > 0.5
	local quiet = busy or Signs.yard
	Act.step(dt, if busy or outside then nil else self.mean, self.one, self.two)
	local cam = workspace.CurrentCamera
	local state: any = now_(self)
	if state and cam then
		self.since += dt
		if self.since > 0.25 then
			self.since = 0
			local plan: any = self.kit.plan
			local id = Players.LocalPlayer.UserId
			local playing = not quiet and self.kit.me ~= nil
			if playing then
				Sense.guide(state, if plan then (plan :: any)() else nil, id)
				Sense.urgent(state, workspace:GetServerTimeNow(), id, false)
			end
		end
		Sense.step(dt, cam, quiet)
		Dash.step(dt, state, function()
			return self:kids(state)
		end, Players.LocalPlayer.UserId, not quiet and not outside and self.kit.me ~= nil)
	end
	if cam and next(papers) then
		look(self, cam, busy or Trip.isOpen())
	end
	local mine = Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local mean = self.mean
	Thumbs.step(
		dt,
		if mine then mine:FindFirstChild("Thumbs") else nil,
		if mean then mean.icon else nil,
		if mean then mean.alt else nil
	)
	-- a new trip: its number rolls down once, on the first piece of road
	if state and state.phase == "road" and not quiet and self.kit.me ~= nil then
		local plan: any = self.kit.plan
		local p: any = if plan then (plan :: any)() else nil
		if p and p.trip and self.told ~= p.trip then
			self.told = p.trip
			if (state.leg or 1) <= 1 then
				Start.trip(p.trip)
			end
		end
	end
	if tab then
		local input = UserInputService.PreferredInput
		local cog = tab.Parent :: Frame
		cog.Visible = not busy and self.kit.me ~= nil and input ~= Enum.PreferredInput.Gamepad
		local finger = input == Enum.PreferredInput.Touch
		if tabKey then
			tabKey.Visible = not finger
		end
		local free = GuiService.TopbarInset
		cog.Position = if finger
			then UDim2.fromOffset(46, 108)
			else UDim2.fromOffset(free.Min.X + 40, math.max(32, (free.Min.Y + free.Max.Y) / 2))
	end
	self.strip.step(dt, if drive then drive.dist else nil, if drive then drive.lead else nil)
	Over.patience = Tune.WAIT
	if state then
		local plan: any = self.kit.plan
		local p: any = if plan then (plan :: any)() else nil
		local leg = if p and p.legs then p.legs[state.leg or 0] else nil
		Over.hold = state.phase ~= "road" or (leg ~= nil and leg.wave ~= nil)
	end
	if not state or state.phase ~= "caught" then -- the rules stop this clock in the storm as well
		for figure, r in (self :: any).rings or {} do
			r.left = math.max(0, r.left - dt)
			Over.ring(figure, r.left / r.all)
		end
	end
	Over.step(dt)
	Card.step(dt)
	Talk.step(dt)
	Storm.step(dt)
	Keep.step(dt, self:busy()) -- also over the report: that is when the trip is being saved
end
function Signs.clear(self: Signs)
	(self :: any).rings = nil
	Over.clear()
	Card.read(nil)
	Dash.clear()
	Talk.clear()
	Sense.clear()
end
function Signs.destroy(self: Signs)
	self:clear()
	self.strip.destroy()
end
Signs.machine = Machine
Signs.menu = GuiService

return Signs
