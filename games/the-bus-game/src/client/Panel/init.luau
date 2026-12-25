--!strict
--[[ Panel: everything of the control panel that is seen, heard and pressed, and what came with it: the fuse box, the red button,
the locked wheel, things that roll into the aisle, the kid that walks to the front and the fake that sneaks there. Decides
nothing: the rules are in Sim/Panel, Silly, Lock, Loose, Rover.

  Panel.start(api)              what it needs from Ride, see Api
  Panel.hear[topic](data)       Ride puts these to its own
  Panel.everything()            a new trip, or I have just come in
  Panel.offers(add, seen)       what can be done now. seen[id] = true for a kid that must get no other prompt
  Panel.badge() -> target?      the words while leaning, with the keys
  Panel.step(dt) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Config = require(ReplicatedStorage.Shared.Config)
local Dash = require(ReplicatedStorage.Shared.Sim.Dash)
local Hands = require(script.Parent.Hands)
local Lean = require(script.Lean)

local Panel = {}
local v3, cf = Vector3.new, CFrame.new
local AT: Vector3 = BusPlan.PANEL.Position

export type Api = {
	call: (any, string, ...any) -> any,
	kit: any,
	parent: Instance,
	inside: () -> any,
	state: () -> any,
	figures: { [number]: any },
	position: (any) -> Vector3,
	toSeat: (any, number, boolean) -> (),
	friend: (number) -> any, -- the drawn animal of a friend
	me: number,
	item: () -> string?,
	act: any, -- Ui/Act, for the place of the words
}
local A: Api = nil :: any

type Roll = { model: Model, from: Vector3, to: Vector3, t: number, turn: number, id: number }
local rolls: { [number]: Roll } = {}
local soon = 0 -- the lamp of the lock blinks for so long
local tune: { at: number, i: number }? = nil
local hops = 0 -- so long the seats hop
local hopAt = 0
local before: any = nil -- the panel as it was before the last news
Panel.lean = Lean

local function panel(): any
	local s = A and A.state()
	return s and s.panel
end
-- what a switch would do now, as the words of the prompt (Words: act_...). nil: it is not there on this trip, or dark
local function meaning(id: string): string?
	local s, p = A.state(), panel()
	if not p or p.out then
		return nil
	end
	local row = table.find(BusPlan.ROW_NAME, id)
	if row then
		return if p.heat then (if p.rows[row] then "heat_off_" else "heat_on_") .. row else nil
	elseif id == "windows" then
		return if p.windows and not p.motor and not p.rest then "shut_all" else nil
	elseif id == "lock" then
		if not p.lock or not Hands.driving then
			return nil
		end
		return if s.lock then "unlock" else "lock"
	elseif id == "red" then
		return if p.red then "red" else nil
	end
	local m = p.more
	if not m then
		return nil
	elseif id == "head" then
		return if m.has.head then (if m.head then "head_off" else "head_on") else nil
	elseif id == "wipers" then
		return if m.has.wipers and not m.wipers then "wipe_glass" else nil
	elseif id == "door" then
		-- in front of kids who are getting off nobody shuts it
		return if not m.has.bolt then nil elseif m.bolt then "bolt_off" elseif s.phase == "road" then "bolt_on" else nil
	elseif id == "radio" then
		return if not m.has.radio or m.tired and not m.radio then nil elseif m.radio then "radio_off" else "radio_on"
	end
	return nil
end
local function press(id: string)
	local s = Dash.BY[id]
	if s and s.job then
		A.call(A.inside(), "press", id)
		A.kit.sound("signs_press", AT)
		A.kit.ask("use", s.job)
	end
end

-- ---------------------------------------------------------------- what the server says
local hear: { [string]: (any) -> () } = {}
Panel.hear = hear
local function show()
	local s = A.state()
	A.call(A.inside(), "panel", s.panel)
	A.call(A.inside(), "locked", s.lock ~= nil)
end
function hear.panel(d)
	local old = before
	before = d
	show()
	if not old or old.out or d.out then
		return
	end
	for row, on in d.rows do
		if old.rows[row] ~= on then
			A.kit.sound(if on then "lamp_on" else "lamp_out", AT)
			if on then
				-- a breath of warm air from under the benches
				A.kit.sound("rack_dry", v3(0, 1, BusPlan.ROW_Z[row]))
			end
		end
	end
	if d.more and old.more then
		if d.more.head ~= old.more.head then
			A.kit.sound(if d.more.head then "lamp_on" else "lamp_out", AT)
		end
		if d.more.bolt ~= old.more.bolt then
			A.kit.sound("places_bolt", BusPlan.DOOR.Position)
		end
	end
	if d.motor and not old.motor then
		A.kit.sound("ratchet", v3(0, 7, 4))
	end
end
function hear.fuse(d)
	if d.out then
		A.kit.sound("lamps_fail", AT)
		A.kit.sound("danger_fire_pop", BusPlan.FUSE.Position)
	else
		A.kit.sound("lamps_back", BusPlan.FUSE.Position)
	end
end
function hear.lean(d)
	if d.user ~= A.me then
		A.call(A.friend(d.user), "work", if d.on then "panel" else nil)
	end
end
-- a tune for somebody who has never held a horn: each note at the wrong height, and a breath in the wrong place
local NOTES =
	{ { 0, 0.8 }, { 0.32, 0.92 }, { 0.6, 1.07 }, { 0.82, 0.78 }, { 1.25, 1.22 }, { 1.5, 1.18 }, { 2.1, 0.62 } }
function hear.silly(d)
	A.call(A.inside(), "silly", d.what, d.seconds)
	tune, hops = nil, 0
	if d.id then
		A.call(A.inside(), "press", "red")
	end
	if d.what == "tune" then
		tune = { at = os.clock(), i = 1 }
	elseif d.what == "bounce" then
		hops, hopAt = d.seconds, 0
		A.kit.sound("prank_box", v3(0, 2, 4))
	elseif d.what == "colours" then
		A.kit.sound("lamps_flicker", v3(0, 8, 2))
	elseif d.what == "sneeze" then
		local n = 0
		for _, fig in A.figures do
			if fig.seat and not fig.alien and not fig.frozen and fig.want ~= "asleep" then
				n += 1
				task.delay(n * 0.22, function()
					if A.figures[fig.id] == fig then
						A.call(fig.f, "sneeze")
						A.kit.sound("folk_sneeze", A.position(fig), 0.6)
					end
				end)
			end
		end
	end
	if d.what and d.what ~= "sneeze" then
		for _, fig in A.figures do
			if fig.seat and not fig.alien and not fig.frozen and fig.want ~= "asleep" then
				A.call(fig.f, "giggle")
			end
		end
	end
end
function hear.lock(d)
	if d.left then
		soon = d.left
		A.kit.sound("lever_ready", BusPlan.DRIVER.Position)
		for i = 0, 2 do
			task.delay(i * d.left / 3, function()
				A.kit.sound("clock_tick")
			end)
		end
	elseif d.seconds > 0 then
		soon = 0
		A.call(A.inside(), "locked", true)
		A.kit.sound("places_bolt", BusPlan.DRIVER.Position)
	else
		soon = 0
		A.call(A.inside(), "locked", false)
		A.kit.sound("gear", BusPlan.DRIVER.Position)
	end
end

-- ---------------------------------------------------------------- what rolls into the aisle
local function forget(id: number)
	local r = rolls[id]
	if r then
		r.model:Destroy()
		rolls[id] = nil
	end
end
-- how a thing is called that is drawn: a bag has the mark of its owner's house
function Panel.look(what: string, owner: number?): string
	if what == "satchel" then
		local fig = owner and A.figures[owner]
		local home = fig and fig.rider.home
		return if home then "bag_" .. home else "lunchbox"
	end
	return if what == "mug" then "kidmug" else what
end
function hear.roll(d)
	local old = rolls[d.id]
	local to = v3(d.at.X, 0, d.at.Z)
	local tin = d.what == "mug"
	if old then
		old.from, old.to, old.t = old.model:GetPivot().Position, to, 0
		A.kit.sound(if tin then "clink" else "put_back", to)
		return
	end
	-- it may have to be carved first: until then nobody misses it, and by then it may be gone again
	local model = A.kit.things(Panel.look(d.what, d.owner))
	local still = false
	for _, x in A.state().loose or {} do
		still = still or x.id == d.id
	end
	if not still or rolls[d.id] then
		model:Destroy()
		return
	end
	local from = if d.from then v3(d.from.X, 1.4, d.from.Z) else to
	model:PivotTo(cf(from))
	model.Parent = A.parent
	rolls[d.id] = { model = model, from = from, to = to, t = if d.from then 0 else 1, turn = d.id * 1.7, id = d.id }
	A.kit.sound(if tin then "clink" else "put_back", from)
end
function hear.rolled(d)
	forget(d.id)
end

-- ---------------------------------------------------------------- who walks to the front
local function forth(fig: any, speed: number, done: (() -> ())?)
	local way = BusPlan.way(fig.seat)
	local points = {}
	for i = #way, 3, -1 do
		table.insert(points, way[i])
	end
	table.insert(points, BusPlan.PANEL_STAND)
	A.call(fig.f, "up")
	A.call(fig.f, "walk", points, done, speed)
end
local function sits(fig: any, fast: boolean)
	if fig.seat and not fig.up and not fig.arms then
		A.toSeat(fig, 3, fast)
	end
end
function hear.rover(d)
	local fig = A.figures[d.id]
	if not fig or not fig.seat then
		return
	end
	if d.step == "wait" then
		-- it holds up its card
		A.call(fig.f, "eager", false)
		A.call(fig.f, "place", cf(d.at) * CFrame.Angles(0, math.pi, 0))
	elseif d.step == "go" and d.at then
		A.call(fig.f, "eager", true)
		A.call(fig.f, "walk", { BusPlan.PANEL_STAND }, nil, BusPlan.KID_WALK)
	elseif d.step == "go" then
		-- upright, slowly, one paw out for the button all the way, and it hums
		A.call(fig.f, "eager", true)
		A.kit.sound("kid_hum", A.position(fig))
		forth(fig, BusPlan.KID_WALK)
	elseif d.step == "reach" then
		A.call(fig.f, "turn", AT)
		A.kit.sound("kid_ask", A.position(fig))
	elseif d.step == "press" then
		A.call(A.inside(), "press", "red")
		A.call(fig.f, "giggle")
	elseif d.step == "back" then
		A.call(fig.f, "eager", false)
		sits(fig, false)
	elseif d.step == "led" then
		A.call(fig.f, "eager", false)
	end
end
function hear.fiddle(d)
	local fig = A.figures[d.id]
	if not fig or not fig.seat or fig.alien then
		return
	end
	if d.step == "go" then
		-- bent over, fast, without a sound: that is how one knows it
		A.call(fig.f, "sneak", true)
		forth(fig, BusPlan.KID_RUN)
	elseif d.step == "press" then
		A.call(A.inside(), "press", BusPlan.ROW_NAME[d.row])
	else
		A.call(fig.f, "sneak", true)
		sits(fig, true)
		task.delay(3, function()
			A.call(fig.f, "sneak", false)
		end)
	end
end

-- ---------------------------------------------------------------- everything from the beginning
function Panel.everything()
	Lean.leave()
	for id in rolls do
		forget(id)
	end
	tune, hops, soon = nil, 0, 0
	local s = A.state()
	before = s.panel
	show()
	A.call(A.inside(), "silly", s.silly and s.silly.what, s.silly and s.silly.seconds)
	for _, x in s.loose or {} do
		task.spawn(hear.roll, { id = x.id, what = x.what, owner = x.owner, at = x.at })
	end
	local rover = s.rover
	local fig = rover and A.figures[rover.id]
	if fig and (rover.step == "go" or rover.step == "reach") and rover.at then
		A.call(fig.f, "place", cf(rover.at))
		A.call(fig.f, "eager", true)
		A.call(fig.f, "walk", { BusPlan.PANEL_STAND }, nil, BusPlan.KID_WALK)
	end
end
-- the figures of the friends are there: whoever leans
function Panel.friends()
	for _, user in A.state().leans or {} do
		hear.lean({ user = user, on = true })
	end
end

-- ---------------------------------------------------------------- what I can do now
type Add = (string, any, string, any?) -> ()
function Panel.offers(add: Add, seen: { [number]: boolean })
	local s, p = A.state(), panel()
	local item = A.item()
	if
		p
		and p.heat
		and not Lean.on
		and item ~= "kid"
		and item ~= "alien"
		and s.phase ~= "workshop"
		and s.phase ~= "over"
	then
		-- the switch I look at goes with the second key, without leaning in
		local alt: any = nil
		local cam = workspace.CurrentCamera
		local root = Hands.root()
		local close = root ~= nil and ((root.Position - AT) * v3(1, 0, 1)).Magnitude < 5.6
		local id = if close and cam then Lean.under(Ray.new(cam.CFrame.Position, cam.CFrame.LookVector)) else nil
		local icon = id and meaning(id)
		if id and icon then
			alt = {
				icon = icon,
				act = function()
					press(id)
				end,
			}
		end
		add("panel", AT, "panel", { range = 7.5, near = 0.05, wheel = true, act = Lean.enter, alt = alt })
	end
	if p and p.out and item ~= "kid" and item ~= "alien" then
		add("fuse", BusPlan.FUSE.Position, "fuse", { range = 8, near = 0.15 })
	end
	if item == nil or item == "mop" then
		for _, x in s.loose or {} do
			add("pick:" .. x.id, v3(x.at.X, 0.4, x.at.Z), "pick", { range = 7, near = 0.06 })
		end
	end
	local own = item and string.match(item, "^own_")
	if own then
		for _, m in s.crew do
			local fig = m.user == A.me and m.thing and A.figures[m.thing]
			if fig and fig.seat then
				add("own:" .. m.thing, function()
					return A.position(fig) + v3(0, 1.6, 0)
				end, "return", { near = 0.25, range = 8, rim = fig.f.model })
			end
		end
	end
	local rover = s.rover
	if rover then
		seen[rover.id] = true
		local fig = A.figures[rover.id]
		if fig and (rover.step == "go" or rover.step == "reach") and item ~= "kid" and item ~= "alien" then
			add(
				"paw:" .. rover.id,
				function()
					return A.position(fig) + v3(0, 1.6, 0)
				end,
				"paw",
				{
					near = 0.2,
					range = 8,
					rim = fig.f.model,
					alt = if Config.PART_B.check and not item
						then {
							icon = "check_card",
							act = function()
								A.kit.ask("use", "check:" .. rover.id)
							end,
						}
						else nil,
				}
			)
		end
	end
end
-- while leaning: what the switch under the pointer does, and the way back
function Panel.badge(): (any, string, string)
	local id = Lean.chosen
	local icon = id and meaning(id)
	local one, two = Hands.key()
	local back = if one == "" then nil else "panel_back"
	if id and icon then
		local first = if one == "X" then "A" else ""
		return { icon = icon, alt = back, at = AT }, first, one
	end
	return { icon = back or "", at = AT }, one, two
end

function Panel.step(dt: number)
	if not A then
		return
	end
	Lean.step(dt)
	local place = A.act and A.act.lift
	if place then
		place(if Lean.on then Lean.above() else nil)
	end
	for id, r in rolls do
		if r.t < 1 then
			r.t = math.min(1, r.t + dt / 0.7)
			-- out of the row, over the floor, a last wobble
			local k = 1 - (1 - r.t) ^ 2
			local at = r.from:Lerp(r.to, k)
			local high = if r.from.Y > 0.5 then r.from.Y * math.max(0, 1 - r.t * 2.2) ^ 2 else 0
			local spin = (1 - k) * 7
			r.model:PivotTo(
				cf(at.X, high + math.abs(math.sin(spin * 1.5)) * 0.25 * (1 - k), at.Z)
					* CFrame.Angles(0, r.turn + spin, 0)
					* CFrame.Angles(0, 0, math.sin(spin * 2) * 0.35 * (1 - k))
			)
			rolls[id] = r
		end
	end
	local x = tune
	if x then
		local note = NOTES[x.i]
		if not note then
			tune = nil
		elseif os.clock() - x.at >= note[1] then
			x.i += 1
			A.kit.sound("bus_horn", BusPlan.DRIVER.Position, 0.55, note[2])
		end
	end
	if hops > 0 then
		hops -= dt
		hopAt -= dt
		if hopAt <= 0 then
			hopAt = 0.45
			A.call(A.inside(), "hop", 0.7)
			A.kit.sound("body_creak", v3(0, 1, 4), 0.5)
			Hands.shake = math.max(Hands.shake, 0.25)
		end
	end
	if soon > 0 then
		soon -= dt
		A.call(A.inside(), "locked", soon % 0.4 > 0.2)
	end
end

-- what brings my head back up at once: something has me, or something bigger than a switch is going on
local ENDS: { [string]: (any) -> boolean } = {
	phase = function()
		return true
	end,
	over = function()
		return true
	end,
	mode = function(d)
		return d.pull == "done"
	end,
	wreck = function(d)
		return d.step == "flies"
	end,
	curl = function(d)
		return d.user == A.me
	end,
	inbox = function(d)
		return d.user == A.me
	end,
	rope = function(d)
		return d.user == A.me
	end,
	scare = function(d)
		return d.user == A.me and d.why == "danger"
	end,
	wrong = function(d)
		return d.by == A.me
	end,
	sat = function(d)
		return table.find(d.users, A.me) ~= nil
	end,
}
function Panel.before(topic: string, data: any)
	local ends = ENDS[topic]
	if Lean.on and ends and ends(data) then
		Lean.leave()
	end
end

function Panel.start(api: Api)
	A = api
	Hands.onLeanBack = Lean.leave
	Lean.start({
		press = press,
		may = function(id)
			return meaning(id) ~= nil
		end,
		told = function(on)
			A.kit.ask("use", if on then "lean:1" else "lean:0")
			A.kit.sound(if on then "badge_in" else "signs_away", nil, 0.5)
		end,
	})
end

return Panel
