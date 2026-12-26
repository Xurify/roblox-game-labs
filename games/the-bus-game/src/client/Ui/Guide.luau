--!strict
--[[ Guide: the one next step. Pure: only the state counts, and what this player has learned already.
  Guide.pick(state, plan?, user, seen, Places) -> (id, at: Vector3)?     id = "job_..." of copy.md
seen[id] = how often this step was taken. After two times it is not shown again. Places = BusPlan.
  Guide.urgent(state, now, Places, user?, loose?) -> { { id, at, k } }           at most three, the shortest time first; k = 1 to 0.
user = me: that I lie on the floor myself is no news. loose: an alien is being chased through the bus ]]
local Guide = {}
Guide.VAGUE_FROM = 11 -- Tune.AIL_FROM: from this trip on nobody says why a kid shivers
Guide.FIRE_LOW = 0.35 -- Tune.BLIMP.LOW
Guide.TIMES = 2
-- where the trip stands still until somebody does it: always said
local ALWAYS: { [string]: boolean } = {
	job_drive = true,
	job_drive_off = true,
	job_nobody_drives = true,
	job_let_on = true,
	job_get_in = true,
	job_board = true,
	job_grab_alien = true,
	job_box_alien = true,
	job_carry = true,
	job_clear_tree = true,
	job_mud = true,
	job_tyre = true,
	job_geese = true,
	job_hole = true,
	job_steam = true,
	job_headlamps = true,
	job_door = true,
	job_nozzle = true,
	job_nozzle_out = true,
	job_pull_over = true,
	job_steer_curb = true,
	job_frozen = true,
	job_ice = true,
}
-- what has to be done when the bus stands still, by the id of the trouble
local FIX: { [string]: string } = {
	tree = "job_clear_tree",
	mud = "job_mud",
	tyre = "job_tyre",
	geese = "job_geese",
	hole = "job_hole",
	boil = "job_steam",
	lamps = "job_headlamps",
	door = "job_door",
}

type Step = { id: string, at: any }
function Guide.pick(state: any, plan: any?, user: number, seen: { [string]: number }, P: any): (string?, any)
	local me: any = nil
	for _, m in state.crew do
		if m.user == user then
			me = m
		end
	end
	if not me or me.curled or (state.danger and state.danger.step ~= "sign") or state.phase == "over" then
		return nil, nil
	end
	if state.phase == "caught" then
		-- held by the storm: every one of these is a job, so there is always one to name
		for _, r in state.riders do
			if r.want == "scared" then
				return "job_sit_beside", P.SEATS[r.seat].at.Position
			end
		end
		for n, w in state.windows do
			if w.open then
				return "act_window_shut", P.WINDOWS[n].at.Position
			end
		end
		for n, on in state.lamps do
			if not on then
				return "act_relight", P.LAMPS[n]
			end
		end
		return nil, nil
	end
	local list: { Step } = {}
	local function add(id: string, at: any)
		if ALWAYS[id] or (seen[id] or 0) < Guide.TIMES then
			table.insert(list, { id = id, at = at })
		end
	end
	local function looseAlien(): any
		for _, entry in state.exposed or {} do
			if not entry.by then
				return entry
			end
		end
		return nil
	end
	-- a fake at the wheel or in the door stops everything else
	if state.bold and state.bold.on then
		add("job_grab_alien", if state.bold.what == "wheel" then P.DRIVER.Position else P.IN)
	end
	-- somebody lies on the floor
	for _, m in state.crew do
		if m.user ~= user and m.curled then
			add("job_pull_up", P.IN)
		end
	end
	local driving = state.driver == user
	if state.phase ~= "workshop" then
		if me.item == "alien" then
			add("job_box_alien", P.LOST_BOX.Position)
		elseif me.item == "wet" then
			add("job_hang_blanket", P.BLANKETS.Position)
		end
	end
	-- a kid stiff with cold, or a block of ice already: a blanket or a cocoa for it. The driver has the switch of its row
	if state.phase ~= "workshop" and (not driving or #state.crew == 1) then
		for _, r in state.riders do
			if r.iced or r.want == "frozen" then
				local warm = me.item == "blanket" or me.item == "cocoa"
				local at = if warm
					then P.SEATS[r.seat].at.Position
					elseif driving then P.PANEL.Position
					else P.BLANKETS.Position
				add(if r.iced then "job_ice" else "job_frozen", at)
				break
			end
		end
		if state.packer then
			add("job_stay", P.IN)
		end
	end
	if state.phase == "stop" then
		-- a kid that sleeps at its own stop: wake it, then walk it to its door
		for _, r in state.riders do
			if r.up and r.want == "asleep" and not r.arms then
				add("job_wake", P.SEATS[r.seat].at.Position)
				break
			elseif r.up and (r.woke or r.arms) and (not r.arms or r.arms == user or r.friend == user) then
				add("job_carry", if r.arms then P.FRONT_DOOR.Position else P.SEATS[r.seat].at.Position)
				break
			end
		end
	end
	-- something big goes onto the nearest shelf that is empty, the thing a kid points at to the kid
	local function addOwn(r: any, at: any)
		local full, th = {}, nil :: any
		for _, x in if state.shelf then state.shelf.list else {} do
			if x.where == "shelf" then
				full[x.n] = true
			end
			if x.owner == r.rider.id then
				th = x
			end
		end
		if not th then
			return -- it is only what somebody says: the number tells
		end
		if r.want == "mine" then
			add("job_own", if string.sub(me.item or "", 1, 4) == "own_" then at else P.SHELVES[th.n] or at)
			return
		end
		local n = P.shelf(r.seat)
		for i = 1, #P.SHELVES do
			n = if full[n] then i else n
		end
		add("job_shelf", if string.sub(me.item or "", 1, 4) == "own_" then P.SHELVES[n] else at)
	end
	local function addRiderWishes()
		local ordered = table.clone(state.riders)
		table.sort(ordered, function(a: any, b: any)
			return (a.seat or 99) < (b.seat or 99)
		end)
		for _, r in ordered do
			local at = P.SEATS[r.seat].at.Position
			if r.want == "asleep" then
				add("job_wake", at)
			elseif r.want == "scared" then
				add("job_sit_beside", at)
			elseif r.want == "shelf" or r.want == "mine" then
				addOwn(r, at)
			elseif r.want == "fight" then
				add("act_break_fight", at)
			elseif r.want == "cold" and (not plan or (plan.trip or 1) < Guide.VAGUE_FROM) then
				add("job_blanket", if me.item == "blanket" then at else P.BLANKETS.Position)
			elseif r.want == "hot" then
				local seat = P.SEATS[r.seat]
				local n = seat.row + (if seat.side == "L" then 0 else 5)
				local danger = state.danger
				if state.windows and state.windows[n].curtain or danger and danger.id == "tapper" and danger.n == n then
					n = if n > 5 then n - 5 else n + 5 -- the one across the aisle does it, too
				end
				add("act_window_open", P.WINDOWS[n].at.Position)
			elseif r.want == "thirsty" then
				add("job_cocoa", if me.item == "cocoa" then at else P.TEA.Position)
			elseif r.want == "dry" then
				add("act_bowl_fill", if me.item == "water" then at else P.PUMP.Position)
			end
		end
		for n, on in state.lamps do
			if not on then
				add("job_relight", P.LAMPS[n])
				break
			end
		end
	end
	if state.phase == "workshop" then
		if not driving then
			add(
				if me.inside then "job_drive_off" else "job_board",
				if me.inside then P.DRIVER.Position else P.STEP_OUT.Position
			)
		end
	elseif state.phase == "trouble" then
		local job = state.work
		local ready = not job or job.done >= 1
		if job and job.id == "petrol" and not ready then
			if not state.flow then
				add("job_nozzle", P.PETROL)
			elseif (state.fuel or 0) >= 97 then
				add("job_nozzle_out", P.FILLER)
			end
		elseif job and not ready and FIX[job.id] then
			add(FIX[job.id], (P.FIX[job.id] or P.HANDLES)[1])
		end
		if ready and state.loo then
			add("job_knock", P.LOO)
		end
		if ready and not state.driver then
			add(
				if me.inside then "job_drive_off" else "job_get_in",
				if me.inside then P.DRIVER.Position else P.STEP_OUT.Position
			)
		end
	elseif state.phase == "stop" then
		local leg = plan and plan.legs[state.leg]
		local kind = leg and leg.stop.kind
		-- one kid under the tree. With a twist there can be three of them, then it is a stop like any other
		if leg and kind == "rescue" and #leg.stop.waiting > 1 then
			kind = "home"
		end
		-- everybody who wants in is in: on we go
		local rescued = kind == "rescue"
			and leg
			and leg.stop.card
			and table.find(state.cards or {}, leg.stop.card) ~= nil
		local left = if leg and (kind ~= "rescue" or rescued) then #leg.stop.waiting else 0
		for _, w in if leg then leg.stop.waiting else {} do
			for _, r in state.riders do
				if r.rider.id == w.rider.id and left > 0 then
					left -= 1
					break
				end
			end
		end
		if state.waiting ~= nil then
			left = if type(state.waiting) == "table" then #state.waiting else state.waiting
		end
		-- whoever stands there with a card is out of the queue, but not on the bus
		local first = 2
		for n, c in state.spots or {} do
			left += 1
			first = if n == 1 and kind ~= "rescue" then c.spot or first else first
		end
		local loose = looseAlien()
		if loose and (me.inside or left == 0) then
			add("job_grab_alien", loose.at or P.IN)
		elseif left > 0 then
			add("job_let_on", if leg and kind == "school" then P.linePlace(leg.stop, 1) else P.CARD_SPOTS[first])
		elseif kind == "wreck" and (not state.wreck or state.wreck.step ~= "gone") then
			-- nobody drives off before the little bus has flown
			for n, k in if state.wreck and state.wreck.step == "broken" then state.wreck.done else {} do
				if k < 1 then
					add("job_mend", P.MEND[n])
					break
				end
			end
			if state.wreck and state.wreck.step == "choose" then
				add("job_lever", P.ROUTE.Position)
			end
		elseif not state.driver then
			if me.inside then
				add("job_drive_off", P.DRIVER.Position)
			else
				add("job_get_in", P.STEP_OUT.Position)
			end
		end
	elseif state.phase == "road" and driving then
		local leg = plan and plan.legs[state.leg]
		local loose = looseAlien()
		if (state.walker and not state.walker.missed) or state.waving then
			add("job_steer_curb", P.STEP_OUT.Position)
		elseif state.station and state.station.step == "sign" then
			add("job_petrol_turn", P.PETROL)
		elseif state.broken and not (leg and leg.wave) and not state.waving then
			add("job_pull_over", P.DRIVER.Position)
		elseif #state.crew == 1 and loose then
			add("job_grab_alien", loose.at or P.IN)
		elseif #state.crew == 1 then
			addRiderWishes()
		end
	elseif state.phase == "road" then
		local leg = plan and plan.legs[state.leg]
		local loose = looseAlien()
		if loose then
			add("job_grab_alien", loose.at or P.IN)
		elseif state.waving and not state.driver then
			add("job_nobody_drives", P.DRIVER.Position)
		elseif state.broken and not state.driver and not state.waving and not (leg and leg.wave) then
			add("job_pull_over", P.DRIVER.Position)
		else
			addRiderWishes()
		end
		if not state.driver and #list == 0 and (not state.lock or state.lock.soon) then
			add("job_nobody_drives", P.DRIVER.Position)
		end
	end
	local first = list[1]
	if first then
		return first.id, first.at
	end
	return nil, nil
end

-- how many seconds each of them may take, for the ring. A guess, until RULES tells the real end
type Alarm = { id: string, at: any, k: number }
Guide.SECONDS = {
	urg_fire = 20,
	urg_friend_down = 11,
	urg_alien_loose = 15,
	urg_leak = 30,
	urg_late = 18,
	urg_windows = 14,
	urg_lights = 15,
	urg_curtains = 14,
	urg_honk = 11,
	urg_still = 11,
	urg_prints = 16,
	urg_left = 12,
	urg_blink = 12,
	urg_kid_leaving = 20,
	urg_frozen = 25,
	urg_complain = 14,
	urg_leaving = 3,
	urg_aloft = 14,
	urg_burner = 30,
	urg_sew = 30,
	urg_sack = 22,
	urg_strap = 11,
	urg_fuse = 20,
	urg_lock = 3,
	urg_bolt = 3,
	urg_dark = 2,
	urg_run = 3,
}
local since: { [string]: number } = {}
function Guide.urgent(state: any, now: number, P: any, user: number?, loose: boolean?): { Alarm }
	local list: { Alarm } = {}
	local here: { [string]: boolean } = {}
	local function add(id: string, key: string, at: any, from: number?)
		here[key] = true
		since[key] = from or since[key] or now
		local all: number = (Guide.SECONDS :: any)[id] or 20
		table.insert(list, { id = id, at = at, k = math.clamp(1 - (now - since[key]) / all, 0, 1) })
	end
	-- the horn: the door stays open so long. Only who is outside has to know
	local leaving = state.leaving
	if leaving and now < leaving.till then
		for _, m in state.crew do
			if m.user == user and not m.inside then
				add("urg_leaving", "leaving", P.DOOR.Position, leaving.till - Guide.SECONDS.urg_leaving)
			end
		end
	end
	if state.phase ~= "over" and state.phase ~= "workshop" then
		if state.danger and state.danger.id == "fire" then
			add("urg_fire", "fire" .. (state.danger.step or ""), P.TEA.Position, state.danger.at)
		end
		for _, m in state.crew do
			if m.curled and m.user ~= user then
				add("urg_friend_down", "down" .. m.user, P.IN)
			end
		end
		if state.hurry and state.phase == "stop" then
			local kids = #(state.waiting or {}) > 0 or next(state.spots or {}) ~= nil
			local out = false
			for _, m in state.crew do
				out = out or not m.inside
			end
			if kids then
				add("urg_stop_wait", "hurry", P.DOOR.Position, state.hurry)
			elseif out then
				add("job_get_in", "hurry", P.DOOR.Position, state.hurry)
			end
		end
		if state.tells then
			add("urg_complain", "tells", state.tells.at, state.tells.since)
		end
		if loose or state.bold and state.bold.on then
			add("urg_alien_loose", "loose", nil)
		end
		if state.water == "dive" or state.dives then
			for n, w in state.windows do
				if w.open then
					add("urg_windows", "windows", P.WINDOWS[n].at.Position)
					break
				end
			end
		end
		if state.danger and state.danger.id == "lanternfish" and state.lit then
			add("urg_lights", "lights" .. (state.danger.step or ""), P.LIGHT_SWITCH.Position, state.danger.at)
		end
		local d = state.danger
		if d then
			-- each for whoever can do it. Whoever is alone does everything
			local drives = state.driver == user
			local free = not drives or #state.crew == 1
			if d.id == "eye" and d.side and d.step == "here" and free then
				for n, w in P.WINDOWS do
					if w.row <= 3 and (w.side == "L") == (d.side < 0) and not state.windows[n].curtain then
						add("urg_curtains", "curtains", w.at.Position)
						break
					end
				end
			elseif d.id == "otherbus" and drives and d.step == "here" then
				add("urg_honk", "honk", nil)
			elseif d.id == "substitute" and not drives then
				add("urg_still", "still", nil)
			elseif d.id == "boots" and d.step == "here" and free then
				local last: any = nil
				for _, m in state.mess do
					last = if m.what == "boots" and (not last or m.id > last.id) then m else last
				end
				if last then
					add("urg_prints", "prints", last.at)
				end
			elseif (d.id == "falsestation" or d.id == "light") and drives then
				add(if d.id == "light" then "urg_blink" else "urg_left", "steer", nil)
			end
		end
		-- one of them is enough to say what to do; the others are seen from there
		for _, r in state.riders do
			if r.want == "aloft" then
				add("urg_aloft", "aloft" .. r.rider.id, P.SEATS[r.seat].at.Position)
				break
			end
		end
		if state.panel and state.panel.out then
			add("urg_fuse", "fuse", P.FUSE.Position)
		end
		if state.lock and state.lock.soon and not state.driver then
			add("urg_lock", "lock", P.DRIVER.Position)
		end
		local more = state.panel and state.panel.more
		if more and more.bolt and state.phase == "stop" then
			add("urg_bolt", "bolt", P.PANEL.Position)
		elseif state.runner and more and more.has.bolt and not more.bolt then
			add("urg_run", "run", P.PANEL.Position)
		end
		if more and state.dim and more.has.head and not more.head and not state.panel.out then
			add("urg_dark", "dark", P.PANEL.Position)
		end
		if state.late then
			add("urg_late", "late", P.BACK_LOCK.Position)
		end
		local fire = state.blimp
		if fire and fire.heat < Guide.FIRE_LOW then
			add("urg_burner", "burner", P.BURNER)
		end
		if fire and fire.hole then
			add("urg_sew", "sew", P.HATCH)
		elseif fire and fire.heavy > 0 then
			add("urg_sack", "sack", P.HATCH)
		end
		if state.roof and state.roof.step == "loose" then
			add("urg_strap", "strap", P.HATCH)
		end
		if #state.leaks > 0 then
			add("urg_leak", "leak", P.LEAKS[state.leaks[1]])
		end
		for _, r in state.riders do
			if r.want == "frozen" and not r.iced then
				add("urg_frozen", "frozen" .. r.rider.id, P.SEATS[r.seat].at.Position)
			elseif r.mood < 0.12 and r.want and not r.iced then
				add("urg_kid_leaving", "leave" .. r.rider.id, P.SEATS[r.seat].at.Position)
			end
		end
	end
	for key in since do
		if not here[key] then
			since[key] = nil
		end
	end
	table.sort(list, function(a: Alarm, b: Alarm)
		return a.k < b.k
	end)
	while #list > 3 do
		table.remove(list)
	end
	return list
end

return Guide
