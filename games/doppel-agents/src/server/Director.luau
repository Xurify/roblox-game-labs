--!strict
-- Reads the round and tells each player one thing: what to do next and where.
-- Also runs the guards who notice people: point, follow, search, and be fooled.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Chase = require(Shared.Sim.Chase)
local Config = require(Shared.Config)
local Crowd = require(Shared.Sim.Crowd)
local Maps = require(Shared.Sim.Maps)

local Director = {}

export type Goal = {
	kind: string,
	title: string,
	detail: string,
	pos: { number }?,
	via: { number }?,
	path: { { number } }?,
}
-- The live round, handed over by GameService each call.
export type Context = {
	def: Maps.MapDef,
	handles: any,
	heist: any,
	crowd: Crowd.Crowd,
	npcs: { any },
	spies: { [string]: any },
	dropPosition: Vector3?,
	intermission: boolean,
	world: Instance,
	caught: ((spy: any, pos: Vector3) -> { name: string, pos: Vector3 }?)?, -- the nearest rival whose mask can be taken
}

Director.RoleNames = { guest = "GUEST", staff = "WAITER", security = "GUARD", vip = "PATRON" }

local function trip(a: Vector3, b: Vector3): number
	local d = b - a
	return Vector3.new(d.X, 0, d.Z).Magnitude + math.abs(d.Y) * 3
end

local function xyz(v: Vector3): { number }
	return { v.X, v.Y, v.Z }
end

local function nearestNpc(ctx: Context, pos: Vector3, ok: (any) -> boolean): Vector3?
	local best, bestD = nil, math.huge
	for _, npc in ctx.npcs do
		if ok(npc) then
			local d = trip(pos, npc.root.Position)
			if d < bestD then
				best, bestD = npc.root.Position, d
			end
		end
	end
	return best
end

function Director.goal(ctx: Context, spy: any, pos: Vector3?): Goal
	if ctx.intermission or ctx.heist.packageState == "extracted" then
		return { kind = "wait", title = "NEXT JOB", detail = "The car leaves soon" }
	end
	local hs = ctx.heist.spies[spy.id]
	if not hs or not pos then
		return { kind = "wait", title = "STAND BY", detail = "" }
	end
	if hs.downed then
		return { kind = "down", title = "KNOCKED OUT", detail = "Back on your feet in a moment" }
	end
	local chase = spy.chase
	local close = chase ~= nil and (chase.seen or chase.state.stage == "spot")
	-- Exposed and out of sight, the order is to change clothes: "HE LOST YOU" under a red EXPOSED band read as a bug.
	if chase and (close or spy.suspicion.exposed <= 0) then
		local cover = if close then Director.cover(ctx, chase, pos) else nil
		return {
			kind = "hide",
			title = if close then "LOSE THE GUARD" else "HE LOST YOU",
			detail = if close then "Slip into a crowd" else "Now! Steal a look",
			pos = if cover then xyz(cover) else nil,
		}
	end
	if spy.suspicion.exposed > 0 then
		local p = nearestNpc(ctx, pos, function()
			return true
		end)
		return { kind = "copy", title = "BLEND BACK IN", detail = "Steal any look", pos = if p then xyz(p) else nil }
	end
	local heist = ctx.heist
	-- Nothing in the building is worth as much as a rival with his hands up.
	local caught = if ctx.caught and not hs.package then ctx.caught(spy, pos) else nil
	if caught then
		return {
			kind = "mask",
			title = "TAKE THE MASK",
			detail = caught.name .. " is caught out. Quick!",
			pos = xyz(caught.pos),
		}
	end
	if hs.package then
		local best, bestD = nil, math.huge
		for _, extract in ctx.handles.extracts do
			local d = trip(pos, extract.position)
			if d < bestD then
				best, bestD = extract.position, d
			end
		end
		return {
			kind = "extract",
			title = "SLIP OUT",
			detail = "Carry the case to the red carpet",
			pos = if best then xyz(best) else nil,
		}
	end
	if heist.packageState == "dropped" and ctx.dropPosition then
		return { kind = "case", title = "GRAB THE CASE", detail = "Somebody dropped it", pos = xyz(ctx.dropPosition) }
	end
	if heist.carrier and ctx.spies[heist.carrier] and heist.carrier ~= spy.id then
		local other = ctx.spies[heist.carrier]
		if other.root and other.root.Parent then
			return {
				kind = "thief",
				title = "STOP THE THIEF",
				detail = other.name .. " has the case",
				pos = xyz(other.root.Position),
			}
		end
	end
	if heist.vaultOpen and heist.packageState == "vault" and hs.intel >= Config.Heist.CrackIntelRequired then
		return {
			kind = "vault",
			title = "CRACK THE VAULT",
			detail = "It is open. Go!",
			pos = xyz(ctx.handles.vault.position),
		}
	end
	if hs.score.copies == 0 then
		local p = nearestNpc(ctx, pos, function(npc)
			return npc.look.role == "guest" or npc.look.role == "vip"
		end)
		return { kind = "copy", title = "STEAL A LOOK", detail = "Walk up to a guest", pos = if p then xyz(p) else nil }
	end
	local role = spy.look.role
	local best, bestD, bestZone = nil, math.huge, "public"
	-- The desk on your orders stays the same until it is searched or clearly out of the way, and a new
	-- agent is not sent for a uniform while an open room still has one.
	local before = spy.desk
	spy.desk = nil
	local detour = if hs.rookie then 400 else 45
	if before and (heist.terminals[before] or 0) > 0 then
		spy.lastDesk = before
	end
	for _, term in ctx.handles.terminals do
		if (heist.terminals[term.index] or 0) <= 0 then
			local room = Maps.room(ctx.def, term.room)
			local zone = if room then room.zone else "public"
			local d = trip(pos, term.position) + (if Crowd.zoneAllowed(role, zone) then 0 else detour)
			if term.index == before then
				d -= 30
			end
			-- Orders send you somewhere new while anywhere else will do.
			if term.index == spy.lastDesk then
				d += 90
			end
			if d < bestD then
				best, bestD, bestZone = term.position, d, zone
				spy.desk = term.index
			end
		end
	end
	if not best then
		return { kind = "wait", title = "LIE LOW", detail = "The desks are being watched" }
	end
	if not Crowd.zoneAllowed(role, bestZone) then
		local p = nearestNpc(ctx, pos, function(npc)
			return Crowd.zoneAllowed(npc.look.role, bestZone)
		end)
		local want = if bestZone == "staff" then "waiter" elseif bestZone == "vip" then "patron" else "guard"
		return {
			kind = "copy",
			title = "BORROW A UNIFORM",
			detail = "Copy a " .. want .. " to get past",
			pos = if p then xyz(p) else nil,
		}
	end
	local need = Config.Heist.CrackIntelRequired
	return {
		kind = "intel",
		title = if hs.intel == 0 then "LIFT THE INTEL" else "LIFT MORE INTEL",
		detail = if hs.intel < need
			then if heist.vaultOpen
				then string.format("%d secrets crack the vault", need)
				else "Search the writing desk"
			else string.format("%d secrets open the vault", Config.Heist.VaultIntelThreshold),
		pos = xyz(best),
	}
end

-- The next doorway or stair on the way, so the arrow never points through a wall.
function Director.via(ctx: Context, from: Vector3, to: Vector3): { number }?
	local a = Maps.roomAt(ctx.def, from.X, from.Y - 3, from.Z)
	local b = Maps.roomAt(ctx.def, to.X, to.Y - 3, to.Z)
	if not a or not b or a.id == b.id then
		return nil
	end
	local nav = ctx.crowd.nav
	local ra, rb = nav.roomById[a.id], nav.roomById[b.id]
	if not ra or not rb then
		return nil
	end
	for _, index in Maps.navPath(nav :: any, ra.center, rb.center) do
		local node = nav.nodes[index]
		local at = Vector3.new(node.x, node.y + 3, node.z)
		if node.kind ~= "center" and (at - from).Magnitude > 5 then
			return xyz(at)
		end
	end
	return nil
end

-- The whole way there when it crosses to another floor: the client prints footsteps along it.
function Director.stairway(ctx: Context, from: Vector3, to: Vector3): { { number } }?
	if math.abs(to.Y - from.Y) < 6 then
		return nil
	end
	local a = Maps.roomAt(ctx.def, from.X, from.Y - 3, from.Z)
	local b = Maps.roomAt(ctx.def, to.X, to.Y - 3, to.Z)
	local nav = ctx.crowd.nav
	local ra, rb = if a then nav.roomById[a.id] else nil, if b then nav.roomById[b.id] else nil
	if not ra or not rb then
		return nil
	end
	local path: { { number } } = {}
	local first = nav.nodes[ra.center]
	table.insert(path, { first.x, first.y, first.z })
	for _, index in Maps.navPath(nav :: any, ra.center, rb.center) do
		local node = nav.nodes[index]
		table.insert(path, { node.x, node.y, node.z })
	end
	table.insert(path, { to.X, to.Y - 3, to.Z })
	return path
end

-- Guards --------------------------------------------------------------------
local sight = RaycastParams.new()
sight.FilterType = Enum.RaycastFilterType.Include

local function canSee(ctx: Context, from: Vector3, to: Vector3): boolean
	sight.FilterDescendantsInstances = { ctx.world }
	local eye = from + Vector3.new(0, 1.6, 0)
	local delta = to + Vector3.new(0, 0.6, 0) - eye
	local hit = workspace:Raycast(eye, delta, sight)
	return hit == nil or not hit.Instance.CanCollide
end

-- How many guests stand close enough to hide a spy among them.
local function company(ctx: Context, at: Vector3): number
	local n = 0
	for _, npc in ctx.npcs do
		if npc.look.role ~= "security" and npc.agent.state ~= "stun" then
			local d = npc.root.Position - at
			if math.abs(d.Y) < 5 and d.X * d.X + d.Z * d.Z < Config.Chase.CrowdRadius ^ 2 then
				n += 1
			end
		end
	end
	return n
end

-- The nearest knot of guests to melt into, away from the guard. Looked up twice a second.
function Director.cover(ctx: Context, chase: any, pos: Vector3): Vector3?
	if chase.cover and os.clock() < chase.coverUntil then
		return chase.cover
	end
	local guardAt = chase.guard.root.Position
	local best, bestD = nil, 90
	for _, npc in ctx.npcs do
		local at = npc.root.Position
		if npc.look.role ~= "security" and math.abs(at.Y - pos.Y) < 6 then
			local d = (at - pos).Magnitude + math.max(0, 16 - (at - guardAt).Magnitude) * 3
			if d < bestD and company(ctx, at) >= Config.Chase.CrowdSize then
				best, bestD = at, d
			end
		end
	end
	chase.cover = best
	chase.coverUntil = os.clock() + 0.5
	return best
end

local function follow(ctx: Context, guard: any, target: Vector3, speed: number)
	local room = Maps.roomAt(ctx.def, target.X, target.Y - 3, target.Z)
	if room then
		Crowd.goTo(ctx.crowd, guard.agent, room.id, target.X, target.Y - 3, target.Z, speed)
	end
end

function Director.endChase(ctx: Context, spy: any, mood: string?)
	local chase = spy.chase
	if not chase then
		return
	end
	spy.chase = nil
	spy.chaseReadyAt = os.clock() + Config.Chase.CooldownSeconds
	local guard = chase.guard
	if not guard.model.Parent then
		return
	end
	guard.model:SetAttribute("Alert", mood)
	if mood == "fooled" and chase.last then
		-- Straight past you, to where he last saw you and on.
		local from = guard.root.Position
		local on = chase.last + (chase.last - from) * Vector3.new(0.6, 0, 0.6)
		local room = Maps.roomAt(ctx.def, on.X, on.Y - 3, on.Z)
		follow(ctx, guard, if room then on else chase.last, Config.Chase.RookieSpeed)
	else
		Crowd.resume(ctx.crowd, guard.agent, nil, 1.5)
	end
	task.delay(5, function()
		if guard.model.Parent and not guard.chasing then
			guard.model:SetAttribute("Alert", nil)
		end
	end)
	guard.chasing = false
end

-- Picks the best guard to notice this player, or nil.
function Director.pickGuard(ctx: Context, pos: Vector3, range: number, needSight: boolean, near: number?): any?
	local best, bestD = nil, range
	for _, npc in ctx.npcs do
		if npc.look.role == "security" and not npc.chasing and npc.agent.state ~= "stun" then
			local d = (npc.root.Position - pos).Magnitude
			if
				d < bestD
				and d > (near or 7)
				and math.abs(npc.root.Position.Y - pos.Y) < 6
				and (not needSight or canSee(ctx, npc.root.Position, pos))
			then
				best, bestD = npc, d
			end
		end
	end
	return best
end

function Director.startChase(ctx: Context, spy: any, guard: any, rookie: boolean, lesson: boolean?)
	guard.chasing = true
	guard.model:SetAttribute("Alert", "spot")
	Crowd.hold(ctx.crowd, guard.agent)
	spy.changed = false
	spy.chase = {
		guard = guard,
		state = Chase.new(),
		lesson = lesson == true,
		seen = true,
		last = spy.root.Position,
		speed = if rookie then Config.Chase.RookieSpeed else Config.Chase.Speed,
		nextMove = 0,
	}
end

-- Returns what happened this tick: "spotted", "start", "vanished", "sawchange", "lost", "caught" or nil.
function Director.stepChase(ctx: Context, spy: any, pos: Vector3, dt: number, rookie: boolean): string?
	local chase = spy.chase
	if not chase then
		if spy.suspicion.exposed > 0 or os.clock() < (spy.chaseReadyAt or 0) then
			return nil
		end
		if spy.suspicion.heat >= Config.Chase.HeatToNotice then
			local guard = Director.pickGuard(ctx, pos, Config.Chase.NoticeRange, true)
			if guard then
				Director.startChase(ctx, spy, guard, rookie)
				return "spotted"
			end
		end
		return nil
	end
	local guard = chase.guard
	if not guard.model.Parent or guard.agent.state == "stun" then
		Director.endChase(ctx, spy, nil)
		return "lost"
	end
	local at = guard.root.Position
	local gap = (pos - at).Magnitude
	local seen = math.abs(at.Y - pos.Y) < 9 and gap < 60 and canSee(ctx, at, pos)
	-- A crowd hides you as well as a wall does, unless he is right behind you.
	local hidden = gap > Config.Chase.CrowdBreak and company(ctx, pos) >= Config.Chase.CrowdSize
	if hidden then
		seen = false
	end
	chase.hidden = hidden
	chase.seen = seen
	if seen then
		chase.last = pos
	end
	local changed = spy.changed == true
	spy.changed = false
	local out = Chase.step(chase.state, {
		seen = seen,
		-- The first guard ever is a lesson: he cannot grab anybody for a while.
		distance = if chase.lesson and chase.state.clock < Config.Chase.LessonGrace then 99 else gap,
		changed = changed,
	}, dt, if rookie then Config.ChaseRookie else Config.Chase)
	local mood = chase.state.stage
	if guard.model:GetAttribute("Alert") ~= mood then
		guard.model:SetAttribute("Alert", mood)
	end
	if chase.state.stage == "spot" then
		guard.root.CFrame = guard.root.CFrame:Lerp(CFrame.lookAt(at, Vector3.new(pos.X, at.Y, pos.Z)), 0.2)
	elseif os.clock() >= chase.nextMove then
		chase.nextMove = os.clock() + 0.35
		local speed = chase.speed
		if chase.lesson and chase.state.clock < Config.Chase.LessonGrace then
			speed = math.clamp((gap - 7) * 0.9, 1, speed)
		end
		follow(ctx, guard, chase.last, speed)
	end
	if out == "vanished" then
		Director.endChase(ctx, spy, "fooled")
	elseif out == "lost" then
		Director.endChase(ctx, spy, "lost")
	elseif out == "caught" then
		Director.endChase(ctx, spy, nil)
	end
	return out
end

return Director
