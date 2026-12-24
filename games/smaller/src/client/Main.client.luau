--!strict
-- Shows the evening the server runs and moves your own body in it, with the same rules (Shared/Sim) on both sides.
-- Rules: Shared/Sim. Look: Look, Things, Figure, House, Toys, Trail, TownLook, Air. This file only puts them together.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Contract = require(Shared.Contract)
local Sim = Shared.Sim
local Body = require(Sim.Body)
local Cat = require(Sim.Cat)
local Room = require(Sim.Room)
local Round = require(Sim.Round)
local Size = require(Sim.Size)
local Town = require(Sim.Town)
local Train = require(Sim.Train)
local Vacuum = require(Sim.Vacuum)

local Air = require(script.Parent.Air)
local Controls = require(script.Parent.Controls)
local Eye = require(script.Parent.Eye)
local Figure = require(script.Parent.Figure)
local House = require(script.Parent.House)
local Hud = require(script.Parent.Ui.Hud)
local Live = require(script.Parent.Ui.Live)
local Make = require(script.Parent.Kit.Make)
local Moments = require(script.Parent.Moments.Moments)
local Paper = require(script.Parent.Ui.Paper)
local Settings = require(script.Parent.Ui.Settings)
local Smooth = require(script.Parent.Smooth)
local Sound = require(script.Parent.Sound)
local Tester = require(script.Parent.Tester)
local Things = require(script.Parent.Things)
local TownLook = require(script.Parent.TownLook)
local Toys = require(script.Parent.Toys)
local Hum = require(script.Parent.Hum)
local Trail = require(script.Parent.Trail)
local Watch = require(script.Parent.Watch)
local Words = require(script.Parent.Words)

local Ask = ReplicatedStorage:WaitForChild("Ask", 20) :: RemoteEvent
local Tell = ReplicatedStorage:WaitForChild("Tell", 20) :: RemoteEvent
local Move = ReplicatedStorage:WaitForChild("Move", 20) :: UnreliableRemoteEvent
local State = ReplicatedStorage:WaitForChild("State", 20) :: UnreliableRemoteEvent

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local me = Players.LocalPlayer.UserId
for _, g in
	{ Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.PlayerList }
do
	pcall(function()
		StarterGui:SetCoreGuiEnabled(g, false)
	end)
end

-- ------------------------------------------------------------ the world
local root = Instance.new("Folder")
root.Name = "World" -- comes into the workspace when all of it stands: nobody has to draw it before
local loose = Instance.new("Folder")
loose.Name = "Loose"
loose.Parent = root
-- the title comes first: a closed matchbox in the light of a match. Behind it the world is painted and sculpted, which
-- takes some seconds (Make.progress goes from 0 to 1). Then the box opens
local front = Instance.new("Folder")
front.Name = "Moments"
front.Parent = Workspace
local opening = RunService.RenderStepped:Connect(Moments.first(front, Hud, Sound.play))
Paper.load({ "label", "table", "striker", "flame" }, 0.25)
Moments.lit()
task.spawn(function()
	Paper.load({ "tagBig", "stamp", "stampWide", "buttonSmall" }, 0.006)
	Paper.rest(0.006)
	Watch.beat("painted")
end)
Make.load()
Things.load()
Figure.load()
local home = House.new(root)
local village = TownLook.new(root)
local train = Toys.train(root)
local vacuum = Toys.vacuum(root)
local cat = Toys.cat(root)
local circle = Toys.circle(root)
local trail = Trail.new(root)
local air = Air.new(root)
Eye.see({ home.folder, village.folder })
root.Parent = Workspace
local cup = Things.make("cup", loose)
cup:PivotTo(cf(Room.Cup.x, Room.Cup.y, Room.Cup.z))

-- ------------------------------------------------------------ the evening
local state = "title" -- title, play, town (the thing flies to its place), over
local town: Contract.Town = { things = {}, count = 0, bulbs = 0, rounds = 0 }
local round: Round.Round? = nil
local my: Round.Player? = nil
local body = Body.new(Room.Spawn.x, 0, Room.Spawn.z, Size.Big)
local facing = Room.Spawn.yaw
local figures: { [number]: Figure.Figure } = {}
local paths: { [number]: Smooth.Smooth } = {}
local names: { [number]: string } = {}
local itemModels: { [number]: Model } = {}
local toolModels: { [string]: Model } = {}
local bulbModels: { [number]: Model } = {}
local catPath = Smooth.new({ 4 })
local catState, catLeft, catAt, catV = "sleep", 0, v3(Room.Bed.x, Room.Bed.y, Room.Bed.z), 0
local snapTrain: { number }? = nil
local fresh = false
local clockTo: number? = nil -- where the server's clock was when we heard of it last
local ready = false
local hinted: { [string]: boolean } = {}

-- only in the first three evenings
local TEACH = { ready = true, early = true, go = true, cat = true, ride = true, big = true, off = true, wool = true }
local function hint(id: string, text: string, seconds: number, always: boolean?)
	if hinted[id] and not always or TEACH[id] and town.rounds >= 3 then
		return
	end
	hinted[id] = true
	Hud.line(text, seconds)
	Watch.beat("line", text)
end

local function dress(r: Round.Round)
	for _, m in itemModels do
		m:Destroy()
	end
	for _, m in toolModels do
		m:Destroy()
	end
	for _, m in bulbModels do
		m:Destroy()
	end
	table.clear(itemModels)
	table.clear(toolModels)
	table.clear(bulbModels)
	for _, it in r.items do
		itemModels[it.uid] = Things.make(it.what, loose)
	end
	for id in r.tools do
		toolModels[id] = Things.make(id, loose)
	end
	for i in r.bulbs do
		local m = Things.make("bulb", loose)
		local b = Room.Bulbs[i]
		m:PivotTo(cf(b.x, b.y, b.z) * ang(0, i, 0))
		bulbModels[i] = m
	end
	cup.Parent = loose
end

local function person(id: number, k: number)
	if not figures[id] then
		figures[id] = Figure.new(root, (k - 1) % 4 + 1)
		paths[id] = Smooth.new({ 5 })
	end
end

local function begin(h: Contract.Hello)
	local old = round
	if old and old.seed == h.seed and state == "play" then
		-- somebody came in later
		old.close = h.close
		for _, p in h.players do
			if not old.players[p.id] then
				local q = Round.join(old, p.id, p.late)
				q.born, q.first, q.x, q.z = p.born, p.first, p.x, p.z
				names[p.id] = p.name
				person(p.id, #old.order)
			end
		end
		return
	end
	local shelf = {}
	for _, it in h.items do
		shelf[it.uid] = it.what
	end
	local r = Round.new(h.seed, shelf, h.kept, h.gone)
	r.t, r.close, r.vacStart = h.t, h.close, h.vacStart
	for id, f in figures do
		f:destroy()
		figures[id], paths[id] = nil, nil
	end
	for i, p in h.players do
		local q = Round.join(r, p.id, p.late)
		q.born, q.first, q.x, q.z = p.born, p.first, p.x, p.z
		q.drunk, q.town, q.inHand = p.drunk, p.town, p.inHand
		names[p.id] = p.name
		person(p.id, i)
	end
	for id, q in r.players do
		local by = q.inHand and r.players[q.inHand]
		if by then
			by.carries = id
		end
	end
	for _, it in h.items do
		local x = r.items[it.uid]
		x.state, x.x, x.y, x.z, x.size, x.by = it.state, it.x, it.y, it.z, it.size, it.by
		local who = it.by and r.players[it.by]
		if who and it.state == "held" then
			who.hold = x
		end
	end
	r.tools = h.tools
	for id, t in r.tools do
		local who = t.by and r.players[t.by]
		if who then
			who.tool = id
		end
	end
	table.clear(r.bulbs)
	for _, b in h.bulbs do
		r.bulbs[b] = true
	end
	home:reset()
	for _, d in h.done do
		r.done[d] = true
		home:prepared(d, true)
	end
	dress(r)
	round, town = r, h.town
	-- the town goes back to its evening as soon as the camera has left it
	Moments.play(function()
		village:welcome(false)
		village:show(town)
	end)
	catPath = Smooth.new({ 4 })
	snapTrain, clockTo = nil, nil
	table.clear(hinted)
	my = r.players[me]
	local p = my
	if p then
		body = Body.new(p.x, 0, p.z, Size.Big)
		Body.free(body, r.world)
	end
	facing, Eye.yaw, Eye.pitch = Room.Spawn.yaw, Room.Spawn.yaw, -0.12
	Eye.jump()
	state = "play"
	Hud.over(nil)
	Hud.title(false)
	Controls.play(not Tester.open and not Settings.isOpen)
	Sound.music("big")
	Watch.state = "play"
	Watch.beat("round", h.kept)
end

local function nameOf(uid: number?): string
	local r = round
	local it = r and uid and r.items[uid]
	return if it then Town.Of[it.what].name else ""
end
local function where(id: number?): Vector3
	local p = round and id and round.players[id]
	return if id == me then v3(body.x, body.y, body.z) elseif p then v3(p.x, p.y, p.z) else catAt
end

local function look(): Vector3
	return v3(-math.sin(Eye.yaw), 0, -math.cos(Eye.yaw))
end

-- what the server tells, one after the other
local ON: { [string]: (Round.Round, any) -> () } = {
	take = function(r, e)
		local it, p = r.items[e.uid], r.players[e.id]
		if it and p then
			it.state, it.by, p.hold = "held", e.id, it
			if not p.first then
				p.first, p.born = r.t, r.t
			end
			Sound.play("take", { at = where(e.id) })
			if e.id == me then
				Watch.beat("take", it.what)
				Moments.take(v3(body.x, body.y + body.h * 0.62, body.z) + look() * body.h * 0.4)
				Hud.line(nil)
				if r.gone then
					hint("gone", Words.gone[r.gone], 6)
				else
					hint("ready", Words.ready, 7)
				end
			end
		end
	end,
	drop = function(r, e)
		local it, p = r.items[e.uid], r.players[e.id]
		if it then
			it.state, it.by, it.x, it.y, it.z = if e.shelf then "shelf" else "ground", nil, e.x, e.y, e.z
			if e.shelf then
				it.size = Size.Big
			end
			if p then
				p.hold = nil
			end
			Sound.play("land", { at = v3(e.x, e.y, e.z), vol = 0.5 })
		end
	end,
	tool = function(r, e)
		local t, p = r.tools[e.tool], r.players[e.id]
		if t and p then
			if p.tool then
				local o = r.tools[p.tool]
				o.by, o.x, o.y, o.z = nil, t.x, t.y, t.z
			end
			t.by, p.tool = e.id, e.tool
			Sound.play("take", { at = where(e.id), pitch = 0.8, vol = 0.7 })
			if e.id == me then
				Watch.beat("tool", e.tool)
			end
		end
	end,
	prep = function(r, e)
		r.done[e.prep] = true
		local s = Room.PrepOf[e.prep]
		if s.tool then
			local t = r.tools[s.tool]
			local who = t.by and r.players[t.by]
			if who then
				who.tool = nil
			end
			t.used, t.by = true, nil
		end
		local by = r.players[e.id]
		if by then
			table.insert(by.did, e.prep)
		end
		home:prepared(e.prep)
		Sound.play(e.prep, { at = v3(s.x, s.y, s.z), reach = 300 })
		if e.id == me then
			Watch.beat("prep", e.prep)
			Eye.shake = 0.5
		end
		Hud.tied(e.prep)
	end,
	pet = function()
		Sound.play("cat", { at = catAt })
	end,
	drink = function(r, e)
		r.players[e.id].drunk = true
		Sound.play("drink", { at = where(e.id) })
		if e.id == me then
			Watch.beat("drink")
			Hud.line(nil)
			cup.Parent = nil
		end
	end,
	lift = function(r, e)
		local p, q = r.players[e.id], r.players[e.other]
		if p and q then
			p.carries, q.inHand = q.id, p.id
			Sound.play("wool", { at = where(e.id) })
		end
	end,
	set = function(r, e)
		local p, q = r.players[e.id], r.players[e.other]
		if p then
			p.carries = nil
		end
		if q then
			q.inHand = nil
			if e.other == me then
				body.x, body.y, body.z, body.vy = e.x, e.y, e.z, 0
				body.ground = false
				Body.free(body, r.world)
			end
		end
	end,
	bulb = function(r, e)
		r.bulbs[e.bulb] = nil
		local m = bulbModels[e.bulb]
		if m then
			m:Destroy()
			bulbModels[e.bulb] = nil
		end
		Sound.play("bulb", { at = where(e.id) })
		local p = r.players[e.id]
		if p then
			p.bulbs += 1
		end
		if e.id == me then
			Watch.beat("bulb", e.bulb)
		end
	end,
	town = function(r, e)
		local p = r.players[e.id]
		if not p then
			return
		end
		p.town, p.got = true, e.got
		if e.id ~= me then
			return
		end
		Watch.beat("town", e.got)
		state = "town"
		Watch.state = "town"
		Controls.play(false)
		Hud.playing(false)
		Sound.music("town")
		local what = e.got
		if what then
			local feet = cf(body.x, body.y, body.z) * ang(0, facing, 0)
			local it = p.hold
			if it and itemModels[it.uid] then
				itemModels[it.uid].Parent = nil
			end
			local k = math.min(5, (town.things[what] or 0) + 1)
			Moments.arrive(what, k, Figure.hands(feet, p.h), p.h / 50, body, function()
				Sound.play("chime")
				Sound.play("folk", { pitch = 1.2, vol = 1.4 })
			end)
		else
			Moments.arrive(nil, 0, cf(body.x, body.y, body.z), 1, body, function() end)
		end
	end,
	caught = function(r, e)
		local it, p = r.items[e.uid], r.players[e.id]
		it.state, it.by = "cat", nil
		if p then
			p.hold = nil
		end
		Sound.play("caught", { at = catAt })
		if e.id == me then
			body.stun = 1
			Eye.shake = 1.6
			Moments.caught()
			hint("caught", Words.caught, 7, true)
			Watch.beat("caught", nameOf(e.uid))
		end
	end,
	cat = function(_, e)
		if e.state == "crouch" then
			Sound.play("growl", { at = catAt, vol = if e.id == me then 1 else 0.4 })
			if e.id == me then
				hint("cat", Words.cat, 5)
				Watch.beat("crouch")
			end
		elseif e.state == "leap" then
			Sound.play("leap", { at = catAt })
		end
	end,
	basket = function(r, e)
		local it = r.items[e.uid]
		it.state, it.x, it.y, it.z = "basket", Room.Basket.x, Room.Basket.y, Room.Basket.z
	end,
	vacuum = function(_, e)
		if e.id == me then
			Eye.shake = 1
			hint("vacuum", Words.vacuum, 4, true)
			Watch.beat("vacuum")
		end
	end,
	over = function(r)
		r.over = true
		if state == "play" then
			Watch.beat("late")
			state = "town"
			Watch.state = "town"
			Controls.play(false)
			Hud.playing(false)
			Moments.late()
			Sound.music("town")
		end
	end,
	-- never told by a snapshot that lacks somebody: an old one may arrive after the message that they came
	left = function(r, e)
		if e.id ~= me and r.players[e.id] then
			Round.leave(r, e.id)
			Hud.mark("p" .. e.id, nil, "", false)
			local f = figures[e.id]
			if f then
				f:destroy()
			end
			figures[e.id], paths[e.id] = nil, nil
		end
	end,
	born = function(r, e)
		local p = r.players[e.id]
		if p then
			p.born, p.late, p.first = e.born, e.late, p.first or r.t
		end
	end,
	close = function(r, e)
		r.close = e.close
	end,
	back = function(r, e)
		body.x, body.y, body.z = e.x, e.y, e.z
		Body.free(body, r.world)
		Watch.beat("back")
	end,
}

Tell.OnClientEvent:Connect(function(e: any)
	if e.kind == "hello" then
		begin(e :: Contract.Hello)
	elseif e.kind == "result" then
		Moments.result(e :: Contract.Result)
		Watch.beat("result", e)
	elseif e.kind == "townnow" then
		town = e.town
		if state == "title" or state == "play" then
			village:show(town)
		end
	else
		local r, f = round, ON[e.kind]
		if r and f then
			f(r, e)
		end
	end
end)

State.OnClientEvent:Connect(function(s: Contract.Snap)
	local r = round
	if not r or s.seed ~= r.seed then
		return
	end
	clockTo = s.t
	if math.abs(s.t - r.t) > 1 then
		r.t = s.t
	end
	local c = s.cat
	catPath:push(s.t, { c[1], c[2], c[3], c[4] })
	catState, catLeft = Contract.CatStates[c[5]] or "sit", c[7]
	r.cat.state = catState :: any
	r.cat.ax, r.cat.az = c[8], c[9]
	r.cat.target = if s.target ~= 0 then s.target else nil
	if s.flap and not r.done.flap then
		Sound.play("flap", { at = v3(244, 3, 70), reach = 200 })
	end
	r.done.flap = s.flap
	if snapTrain and snapTrain[3] > 0 and s.train[3] <= 0 then
		Sound.play("whistle", { at = v3(body.x, body.y, body.z):Lerp(v3(80, 4, 140), 0.4) })
	end
	snapTrain, fresh = s.train, true
	for _, q in s.people do
		local path = paths[q[1]]
		if path then
			path:push(s.t, { q[2], q[3], q[4], 0, q[5], q[6], q[7] })
		end
	end
end)

-- ------------------------------------------------------------ what you can do right now
type Do = { verb: string, arg: any, at: Vector3, text: string, hold: number }
local target: Do? = nil
local held = 0 -- seconds the key has been down on this target
local spent = false -- the key must be let go before it holds again

local function search(r: Round.Round, p: Round.Player): Do?
	local best: Do?, score = nil, math.huge
	local dir, h = look(), p.h
	local function offer(verb: string, arg: any, at: Vector3, text: string, hold: number, cost: number)
		if not Round.can(r, p, verb, arg) then
			return
		end
		local d = v3(at.X - body.x, 0, at.Z - body.z)
		local side = if d.Magnitude < h * 0.12 then 0 else 1 - d.Unit:Dot(dir)
		local s = d.Magnitude / Size.reach(h) * 0.5 + side * 1.6 + cost
		if s < score then
			best, score = { verb = verb, arg = arg, at = at, text = text, hold = hold }, s
		end
	end
	for _, it in r.items do
		if it.state == "shelf" or it.state == "ground" or it.state == "basket" then
			local cost = if p.hold then 1.2 elseif it.state == "shelf" then 0 else -1
			local tall = Things.tall[it.what] * it.size / 50
			offer("take", it.uid, v3(it.x, it.y + tall * 0.6, it.z), Town.Of[it.what].name, 0, cost)
		end
	end
	for id, t in r.tools do
		offer("tool", id, v3(t.x, t.y + 1, t.z), Words.preps[id], 0, 0)
	end
	for _, s in Room.Preps do
		offer("prep", s.id, v3(s.x, s.y, s.z), if s.id == "cat" then Words.verbs.pet else s.verb, s.hold, -0.4)
	end
	-- it stands on the drawers: once a way is whole the cup is what you came for
	local early = if Round.open(r) then -1.6 else 0.4
	offer("drink", nil, v3(Room.Cup.x, Room.Cup.y + 3, Room.Cup.z), Words.verbs.drink, 0, early)
	offer("pet", nil, catAt + v3(0, 8, 0), Words.verbs.pet, 0, 0.2)
	for id, q in r.players do
		if id ~= me then
			offer("lift", id, v3(q.x, q.y + q.h, q.z), Words.verbs.lift, 0, -0.6)
		end
	end
	if p.carries then
		local yaw = math.atan2(dir.Z, dir.X)
		offer("set", yaw, v3(Round.spot(r, p, yaw)), Words.verbs.set, 0, -2)
	end
	return best
end

local function act(d: Do)
	Ask:FireServer("act", d.verb, d.arg)
	Watch.beat("ask", d.verb .. " " .. tostring(d.arg))
end
local function go()
	if state == "title" and not ready then
		if not Hud.titled then
			return
		end
		ready = true
		Sound.play("click")
		Hud.wait()
		Ask:FireServer("ready")
	elseif state == "over" and not Hud.waiting() then
		Sound.play("click")
		Hud.wait()
		Ask:FireServer("again")
	end
end
Hud.play, Hud.again = go, go
Hud.keep = function(id: string)
	Ask:FireServer("keep", id)
end
local wantJump = false
Controls.jumped = function()
	Moments.hurry()
	if Settings.isOpen then
		return
	elseif state == "play" then
		local p = my
		if p and p.inHand then
			Ask:FireServer("hop")
		else
			wantJump = true
		end
	else
		go()
	end
end
Controls.used = function()
	Moments.hurry()
	if Settings.isOpen then
		return
	elseif state == "play" then
		local d = target
		held, spent = 0, false
		if d and d.hold == 0 then
			act(d)
			spent = true
		end
	elseif not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
		go()
	end
end
Controls.putted = function()
	local r, p = round, my
	if state == "play" and r and p and p.hold then
		Ask:FireServer("act", "put")
	end
end

-- ------------------------------------------------------------ light around what can be used
local glows: { [string]: Highlight } = {}
local function glow(id: string, what: Instance?, strong: boolean)
	local g = glows[id]
	if not what then
		if g then
			g.Enabled = false
		end
		return
	end
	if not g then
		g = Instance.new("Highlight")
		g.FillColor, g.OutlineColor = Color3.fromRGB(255, 214, 130), Color3.fromRGB(255, 232, 180)
		g.DepthMode = Enum.HighlightDepthMode.Occluded
		g.Parent = root
		glows[id] = g
	end
	if g.Adornee ~= what then
		g.Adornee = what
	end
	g.Enabled = true
	g.FillTransparency = if strong then 0.7 else 0.92
	g.OutlineTransparency = if strong then 0 else 0.35 + 0.25 * math.sin(os.clock() * 4)
end

local bumped, sent, stride, bellAt = 0, 0, 0, 0
local wagonYaw: number? = nil
local onBack = 0 -- 0 the thing is in your hands, 1 on your back
local looked = 0 -- when you turned the view last

-- everybody's size, what they carry, the clock and the train, between two messages of the server
local function follow(r: Round.Round, dt: number)
	r.t += dt
	local to = clockTo
	if to then
		clockTo = to + dt
		r.t += math.clamp((to + dt + 0.04 - r.t) * dt * 1.5, -dt * 0.5, dt * 0.5)
	end
	Train.step(r.train, r.done.points == true, dt, Round.empty(r))
	local s = snapTrain
	if s and fresh then
		local goal: number? = if s[4] < 0 then nil else s[4]
		local ds = s[1] - r.train.s
		if goal ~= r.train.goal or math.abs(ds) > 8 then
			r.train.s, r.train.v, r.train.wait, r.train.goal = s[1], s[2], s[3], goal
		else
			r.train.s += ds * math.min(1, dt * 1.2)
			r.train.v, r.train.wait = s[2], s[3]
		end
		fresh = false
	end
	for _, id in r.order do
		local p = r.players[id]
		if not p.first then
			p.born = r.t
		end
		if p.drunk and Round.height(r, p) > 2.4 then
			p.born -= dt * 5
		end
		p.h = Round.height(r, p)
		if id ~= me then
			local at = paths[id] and paths[id]:at(r.t - 0.1)
			if at then
				p.x, p.y, p.z = at[1], at[2], at[3]
				p.ride = at[7] % 2 == 1
			end
		end
		local q = p.inHand and r.players[p.inHand]
		if q then
			p.x, p.y, p.z = q.x, q.y + q.h * 0.62, q.z
		end
		local it = p.hold
		if it and not p.town then
			it.x, it.y, it.z = p.x, p.y, p.z
			it.size = if it.size <= p.h * 1.04 then p.h else math.max(p.h, it.size * math.exp(-0.42 * dt))
		end
		if p.tool and p.h < Room.PrepOf[p.tool].minH then
			local t = r.tools[p.tool]
			t.by, t.x, t.y, t.z = nil, p.x, 0.3, p.z
			p.tool = nil
		end
	end
end

local function mine(r: Round.Round, p: Round.Player, dt: number)
	local down = Size.down(p.h)
	body.h = p.h
	local carrier = p.inHand and r.players[p.inHand]
	if carrier then
		body.x, body.y, body.z = p.x, p.y, p.z
		body.vx, body.vy, body.vz, body.ride, body.climb, body.ground = 0, 0, 0, false, false, true
		wantJump = false
	else
		local m = if Moments.busy() then Vector2.zero else Controls.move()
		local f = look()
		local inp = {
			x = f.X * m.Y - f.Z * m.X,
			z = f.Z * m.Y + f.X * m.X,
			jump = wantJump,
			held = Controls.held(),
		}
		wantJump = false
		local env = Round.env(r, p)
		Body.step(body, inp, dt, r.world, env)
		local w = env.wagon
		if body.ride and w then
			-- the view turns with the wagon
			local yaw = math.atan2(-w.dx, -w.dz)
			if wagonYaw then
				local d = (yaw - wagonYaw + math.pi) % (2 * math.pi) - math.pi
				Eye.yaw += d
				facing += d
			end
			wagonYaw = yaw
			-- if you do not look around yourself, you look past the engine to where it goes
			if r.train.v > 4 and os.clock() - looked > 1.5 then
				local off = (yaw + 0.55 - Eye.yaw + math.pi) % (2 * math.pi) - math.pi
				Eye.yaw += off * (1 - math.exp(-1.1 * dt))
				Eye.pitch += (-0.16 - Eye.pitch) * (1 - math.exp(-1.1 * dt))
			end
		else
			wagonYaw = nil
		end
		if body.bump == "vac" and p.hold and os.clock() - bumped > 1 then
			bumped = os.clock()
			Ask:FireServer("bump")
			Sound.play("bump", { at = where(me) })
		end
		p.x, p.y, p.z, p.vx, p.vz, p.ride = body.x, body.y, body.z, body.vx, body.vz, body.ride
	end
	onBack += ((if body.climb then 1 else 0) - onBack) * (1 - math.exp(-9 * dt))
	local v = math.sqrt(body.vx ^ 2 + body.vz ^ 2)
	if body.ride then
		v = math.min(v, Body.speed(p.h, 0)) * 0.5
	end
	if v > p.h * 0.12 and not body.ride then
		local want = math.atan2(-body.vx, -body.vz)
		facing += ((want - facing + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-13 * dt))
	end
	-- steps: more of them and lighter the smaller you are
	if body.jumped then
		Sound.play("jump", { pitch = 1 + 0.5 * down })
	end
	if body.landed > p.h * 1.5 then
		Sound.play("land", { pitch = 1 + 0.6 * down, vol = 0.4 + 0.4 * (1 - down) })
	end
	if body.ground or body.climb or body.ride then
		stride += (if body.climb then p.h * 2.4 else v) * dt / (p.h * (0.42 + 0.7 * down))
		if stride > 1 then
			stride = 0
			local on = if body.climb
				then "wool"
				elseif
					body.floor == "carpet"
					or (body.y < 0.6 and body.x > 88 and body.x < 200 and body.z > 30 and body.z < 98)
				then "carpet"
				elseif body.floor == "tiles" then "tiles"
				elseif body.floor == "wool" or body.floor == "cushion" or body.floor == "sofa" then "carpet"
				else "wood"
			Sound.play(on, { pitch = 1 + 0.75 * down, vol = 0.6 - 0.25 * down })
		end
	end
	sent += dt
	if sent > 1 / 20 and not carrier then
		sent = 0
		local flags = (if body.ride then 1 else 0)
			+ (if body.ground or body.ride then 0 else 2)
			+ (if body.climb then 4 else 0)
		Move:FireServer(body.x, body.y, body.z, body.vx, body.vz, facing, flags)
	end
	return v
end

-- which marks and lines help right now
local function guide(r: Round.Round, p: Round.Player)
	local first = p.first ~= nil
	local small = p.h < 9
	local open = Round.open(r) -- then the other preparations are only marked when you look their way
	for _, s in Room.Preps do
		if s.id ~= "cat" then
			local at: Vector3? = nil
			local strong = false
			if first and not r.done[s.id] and p.h > s.minH and Round.may(r, s.id) then
				local t = s.tool and r.tools[s.tool]
				if t and p.tool ~= s.tool then
					at = if t.by then nil else v3(t.x, t.y + 3, t.z)
				else
					at = v3(s.x, s.y + 2, s.z)
					strong = s.tool ~= nil
				end
			end
			local d = target
			if d and (d.arg == s.id or d.arg == s.tool) then
				at = nil
			end
			Hud.mark(s.id, at, Words.preps[s.id], strong, nil, open and not strong)
		end
	end
	-- a way is open and there is nothing left to wait for: the cup
	if town.rounds == 0 and first and r.t - (p.first or 0) > 14 and not open and p.h > 8.5 then
		hint("switch", Words.switch, 12)
	end
	local early = open and first and not p.drunk and p.h > 12
	Hud.mark(
		"cup",
		if early and not (target and target.verb == "drink") then v3(Room.Cup.x, Room.Cup.y + 4, Room.Cup.z) else nil,
		Words.verbs.drink,
		false
	)
	if early and (#p.did > 0 or r.t - (p.first or 0) > 8) then
		hint("early", Words.early, 7)
	end
	Hud.mark("door", if first then v3(Room.Door.x, 1.6, Room.Door.z) else nil, "", true, "door")
	local lost: Vector3?, name = nil, ""
	if first and not p.hold then
		for _, it in r.items do
			if it.state == "basket" or it.state == "ground" or it.state == "cat" then
				lost, name = v3(it.x, it.y + 1, it.z), Town.Of[it.what].name
			end
		end
	end
	Hud.mark("lost", lost, name, true)
	local hunted = r.cat.target == me and (catState == "run" or catState == "crouch")
	Hud.mark("cat", if hunted then catAt + v3(0, 7, 0) else nil, "Cat", true, "cat")
	for id, q in r.players do
		if id ~= me then
			Hud.mark("p" .. id, if q.town then nil else v3(q.x, q.y + q.h * 1.12, q.z), names[id] or "", false)
		end
	end
	if p.h < 14 and first then
		hint("go", Words.go, 6)
	end
	if
		small
		and not body.ride
		and not r.done.flap
		and look().X > 0.3
		and body.x > 236
		and body.x < 243.6
		and body.z > 60
		and body.z < 80
		and body.y < 2
	then
		hint("flap", Words.flap, 4)
	end
	if r.done.wagon and r.done.points and body.x > 76 and body.x < 98 and body.z > 110 and body.z < 138 then
		if p.h < 3.8 then
			hint("ride", Words.ride, 6)
		elseif p.h < 14 then
			hint("big", Words.big, 5)
		end
	end
	if body.ride and r.train.wait > 0 and r.train.s > Train.Long - 1 then
		hint("off", Words.off, 4)
	end
	if
		r.done.drawers
		and p.h < 5
		and body.y < 1
		and body.x > 186
		and body.x < 200
		and body.z > 100
		and body.z < 126
	then
		hint("wool", Words.wool, 5)
	end
	if r.close - r.t < 45 then
		hint("soon", Words.soon, 5)
	end
	local far = math.abs(body.x - Room.Door.x) + math.abs(body.z - Room.Door.z)
	if far < 10 and p.h > Room.Door.tall then
		hint("tall", Words.tall, 4)
	elseif far < 26 and not p.hold then
		hint("empty", Words.empty, 5)
	end
end

local function showThings(r: Round.Round)
	for _, it in r.items do
		local m = itemModels[it.uid]
		if m and m.Parent then
			Things.scale(m, it.size / 50)
			local by = it.by and r.players[it.by]
			if it.state == "held" and by then
				local feet = if it.by == me then cf(body.x, body.y, body.z) * ang(0, facing, 0) else nil
				if not feet then
					local at = paths[by.id] and paths[by.id]:at(r.t - 0.1)
					feet = cf(by.x, by.y, by.z) * ang(0, if at then at[5] else 0, 0)
				end
				m:PivotTo(Figure.hands(feet :: CFrame, by.h, if it.by == me then onBack else 0))
			elseif it.state == "cat" then
				m:PivotTo(cat.head.CFrame * cf(0, -1.6, -3.4))
				it.x, it.y, it.z = catAt.X, 4, catAt.Z
			elseif it.state == "shelf" then
				m:PivotTo(cf(it.x, it.y, it.z) * ang(0, -math.pi / 2, 0))
			else
				m:PivotTo(cf(it.x, it.y, it.z))
			end
		end
	end
	for id, t in r.tools do
		local m = toolModels[id]
		if m then
			local want = if t.used then nil else loose
			if m.Parent ~= want then
				m.Parent = want
			end
			if want then
				local by = t.by and r.players[t.by]
				if by then
					local at = paths[by.id] and paths[by.id]:at(r.t - 0.1)
					local feet = if by.id == me
						then cf(body.x, body.y, body.z) * ang(0, facing, 0)
						else cf(by.x, by.y, by.z) * ang(0, if at then at[5] else 0, 0)
					m:PivotTo(Figure.tool(feet, by.h))
				else
					m:PivotTo(cf(t.x, t.y, t.z))
				end
			end
		end
	end
end

local clock = 0
-- the red circle on the floor: here the cat comes down. It grows while the cat aims and turns solid when it stands still
local red, seenLock = 0, 0
local function spot(r: Round.Round?, dt: number)
	local c = r and r.cat
	local who = r and c and c.target and r.players[c.target]
	if not r or not c or not who or (catState ~= "crouch" and catState ~= "leap") then
		red, seenLock = 0, 0
		circle.Parent = nil
		return
	end
	catLeft -= dt
	local fixed = catState == "leap" or catLeft < Cat.Lock
	red = math.min(1, red + dt / 0.45)
	seenLock = if fixed then math.min(1, seenLock + dt / 0.08) else 0
	local y = if c.target == me then body.y else who.y
	local to = v3(c.ax, y + 0.12, c.az)
	local at = if circle.Parent and not fixed then circle.Position:Lerp(to, 1 - math.exp(-14 * dt)) else to
	local wide = Cat.Paw * 2 * red * (1 + 0.12 * (1 - seenLock))
	circle.Size = v3(0.08, wide, wide)
	circle.CFrame = cf(at) * ang(0, 0, math.pi / 2)
	circle.Transparency = 0.72 - 0.42 * seenLock
	circle.Parent = root
end

local function frame(dt: number)
	dt = math.min(dt, 0.1)
	Controls.mouse()
	local cam = Workspace.CurrentCamera
	if cam.CameraType ~= Enum.CameraType.Scriptable then
		cam.CameraType = Enum.CameraType.Scriptable
	end
	local r, p = round, my
	clock += dt
	if r then
		follow(r, dt)
	end
	-- cat, train, vacuum
	local t = if r then r.t else os.clock() % 200
	local c = catPath:at(t - 0.1)
	if c then
		local at = v3(c[1], c[2], c[3])
		local v = (at - catAt).Magnitude / math.max(dt, 1e-3)
		catV += (math.min(v, 90) - catV) * (1 - math.exp(-8 * dt))
		catAt = at
		if r then
			r.cat.x, r.cat.y, r.cat.z = at.X, at.Y, at.Z
		end
		cat.step(at.X, at.Y, at.Z, c[4], catState, catLeft, catV, dt)
	else
		catAt = v3(Room.Bed.x, Room.Bed.y, Room.Bed.z)
		cat.step(catAt.X, catAt.Y, catAt.Z, 0, "sleep", 0, 0, dt)
	end
	bellAt -= dt * math.clamp(catV / 14, 0, 2.2)
	if bellAt < 0 and catV > 2 then
		bellAt = 0.5
		Sound.play("bell", { at = catAt, vol = 0.5 + math.min(0.5, catV / 60), reach = 190 })
	end
	spot(r, dt)
	local lies = catState == "sleep" or catState == "nap" or catState == "purr"
	Sound.tune("purr", catAt, if lies then 1 else 0)
	Sound.tune("fire", v3(120, 6, 14), 1)
	local small = if p then Size.down(p.h) else 0
	local late = if r then math.clamp(1 - (r.close - r.t) / 60, 0, 1) else 0
	Hum.step(dt, Workspace.CurrentCamera.CFrame.Position, small, catAt, catV, lies, late)
	local vac = Vacuum.pose(t, if r then r.vacStart else 0)
	vacuum.step(vac, dt)
	Sound.tune("vacuum", v3(vac.x, 2, vac.z), if p and p.h < 12 then 1 else 0.35)
	if r then
		local v = r.train.v * Train.dir(r.train)
		local e = Train.pose(r.train.s, v)
		train.step(e, if r.done.wagon then Train.pose(r.train.s - Train.Gap, v) else nil)
		Sound.tune("train", v3(e.x, 2, e.z), math.clamp(r.train.v / 20, 0, 1))
	else
		train.step(Train.pose(clock * 12 % 200, 12), nil)
	end

	local focus, h = v3(526, 6, 150), 6
	local walks = 0
	if state == "play" and r and p then
		local dx, dy = Controls.look(dt)
		if Moments.busy() then
			dx, dy = 0, 0
		end
		Eye.turn(dx, dy)
		if math.abs(dx) + math.abs(dy) > 0.004 then
			looked = os.clock()
		end
		walks = mine(r, p, dt)
		h = p.h
		focus = v3(body.x, body.y, body.z)
		Eye.step(focus, h, dt, body.ground and not body.ride)
		-- what is in front of you
		local found = if Moments.busy() or Moments.quiet() then nil else search(r, p)
		local was = target
		local same = was and found and was.verb == found.verb and (was.arg == found.arg or found.verb == "set")
		if not same then
			held = 0
		end
		target = found
		if found and found.hold > 0 and Controls.using() and not spent then
			held += dt
			if held >= found.hold then
				held, spent = 0, true
				act(found)
			end
		elseif not Controls.using() then
			held, spent = 0, false
		end
		Hud.prompt(
			if found then found.text else nil,
			found and found.at,
			if found and found.hold > 0 then held / found.hold else 0
		)
		if not Moments.busy() then
			if not Hud.isPlaying() then
				Hud.playing(true)
				Hud.line(Words.take, 9999)
			end
			guide(r, p)
		end
		-- light around it
		for _, it in r.items do
			local on = (it.state == "shelf" and not p.first)
				or ((it.state == "basket" or it.state == "ground") and not p.hold)
			local hot = found ~= nil and found.verb == "take" and found.arg == it.uid
			glow("i" .. it.uid, if (on or hot) and itemModels[it.uid] then itemModels[it.uid] else nil, hot)
		end
		for id, m in toolModels do
			local tool = r.tools[id]
			local on = p.first ~= nil and not tool.used and not tool.by and h > Room.PrepOf[id].minH
			glow("t" .. id, if on then m else nil, found ~= nil and found.verb == "tool" and found.arg == id)
		end
		for id, m in home.marks do
			local s = Room.PrepOf[id]
			local on = p.first ~= nil
				and not r.done[id]
				and Round.may(r, id)
				and h > s.minH
				and (not s.tool or p.tool == s.tool)
			glow("m" .. id, if on then m else nil, found ~= nil and found.verb == "prep" and found.arg == id)
		end
		glow("cup", if cup.Parent and found and found.verb == "drink" then cup else nil, true)
		Hud.size(h, r.close - r.t)
		local new =
			trail:step(dt, r.done, h, if p.first then math.clamp(0.55 + Size.down(h) * 0.6, 0, 1) else 0, focus, r.gone)
		if new then
			Sound.play("whole")
			Watch.beat("way", new)
		end
		if h < 12 then
			Sound.music("small")
		end
		-- the draught that is nearer
		local w = Room.Winds[if body.y > 20 or body.x > 300 then 2 else 1]
		local blows, soon = Room.blow(w, r.t)
		local near = v3(math.clamp(body.x, w.x0, w.x1), body.y, math.clamp(body.z, w.z0, w.z1))
		Sound.tune("wind", near, if soon > 0 and soon < 0.5 then 0.5 else 0.1 + blows, 0.9 + 0.3 * blows)
		figures[me]:clear(math.clamp((0.75 - Eye.gap) / 0.3, 0, 1))
	else
		target = nil
		Hud.prompt(nil, nil, 0)
		if r then
			trail:step(dt, r.done, 2, 0, focus, r.gone)
			walks = 0
		end
		for _, g in glows do
			g.Enabled = false
		end
	end
	-- in the town you walk in by yourself
	local hero, heroYaw, heroV = Moments.hero()
	if hero and p then
		body.x, body.y, body.z, body.h = hero.X, 0, hero.Z, p.h
		facing += ((heroYaw - facing + math.pi) % (2 * math.pi) - math.pi) * (1 - math.exp(-8 * dt))
		walks = heroV
	end
	Moments.step(
		dt,
		h,
		body,
		if hero and p then Figure.hands(cf(body.x, body.y, body.z) * ang(0, facing, 0), p.h) else nil
	)
	if Moments.flies() or state ~= "play" then
		focus = Moments.focus(focus)
	end
	Sound.size(Size.down(h))
	air.step(focus, h)
	if r then
		showThings(r)
		for _, id in r.order do
			local f, q = figures[id], r.players[id]
			if f and q and id == me then
				f:pose(cf(body.x, body.y, body.z) * ang(0, facing, 0), q.h, dt, {
					speed = walks / q.h,
					air = not body.ground and not body.ride and not body.climb and q.inHand == nil,
					climb = body.climb,
					hold = q.hold ~= nil and not q.town,
					tool = q.tool ~= nil,
				})
			elseif f and q then
				local at = paths[id]:at(r.t - 0.1)
				local flags = if at then at[7] // 1 else 0
				local at0 = paths[id]:at(r.t - 0.16)
				local v = if at and at0 then math.sqrt((at[1] - at0[1]) ^ 2 + (at[3] - at0[3]) ^ 2) / 0.06 else 0
				f:pose(cf(q.x, q.y, q.z) * ang(0, if at then at[5] else 0, 0), q.h, dt, {
					speed = if flags % 2 == 1 then 0 else v / q.h,
					air = flags // 2 % 2 == 1,
					climb = flags // 4 % 2 == 1,
					hold = q.hold ~= nil or q.carries ~= nil,
					tool = q.tool ~= nil,
				})
			end
		end
	end
	home:step(dt, t, if r then r.close else 240, focus, h, r ~= nil and r.done.flap == true or Moments.flap())
	village:step(dt, if state == "play" and not Moments.flies() then focus else v3(500, 0, 150))
	Moments.after()
	if state == "town" and Moments.over() then
		state = "over"
		Watch.state = "over"
		Watch.beat("card")
	end
	Hud.body = if state == "play" then v3(body.x, body.y + body.h * 0.5, body.z) else nil
	Hud.step(state, p ~= nil and p.hold ~= nil, dt)
	Watch.body, Watch.round, Watch.eye = body, r, Eye
	Watch.prompt = target
end

village:show(town)
Live.sound = function(name: string, pitch: number?)
	Sound.play(name, { pitch = pitch })
end
Moments.setup(home, village)
Sound.music("town")
local function hands()
	Controls.play(state == "play" and not Tester.open and not Settings.isOpen)
end
Tester.start(hands)
Settings.changed = hands
opening:Disconnect()
frame(1 / 60) -- the very first picture is there before the first frame
RunService:BindToRenderStep("ThimbleTown", Enum.RenderPriority.Camera.Value, frame)
Make.progress = 1
print(`[{Config.title}] client ready {Config.build}`)
