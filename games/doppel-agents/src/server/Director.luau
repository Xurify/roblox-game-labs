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

export type Goal = { kind: string, title: string, detail: string, pos: { number }? }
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
	if ctx.intermission then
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
	if chase and chase.state.stage ~= "spot" then
		return {
			kind = "hide",
			title = "LOSE THE GUARD",
			detail = if chase.seen then "Get behind something solid" else "Now! Steal a look",
		}
	end
	if spy.suspicion.exposed > 0 then
		local p = nearestNpc(ctx, pos, function()
			return true
		end)
		return { kind = "copy", title = "BLEND BACK IN", detail = "Steal any look", pos = if p then xyz(p) else nil }
	end
	local heist = ctx.heist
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
	for _, term in ctx.handles.terminals do
		if (heist.terminals[term.index] or 0) <= 0 then
			local room = Maps.room(ctx.def, term.room)
			local zone = if room then room.zone else "public"
			local d = trip(pos, term.position) + (if Crowd.zoneAllowed(role, zone) then 0 else 45)
			if d < bestD then
				best, bestD, bestZone = term.position, d, zone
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
			then "Search the writing desk"
			else string.format(
				"Vault opens at %d of %d",
				math.min(heist.banked, 9),
				Config.Heist.VaultIntelThreshold
			),
		pos = xyz(best),
	}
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
function Director.pickGuard(ctx: Context, pos: Vector3, range: number, needSight: boolean): any?
	local best, bestD = nil, range
	for _, npc in ctx.npcs do
		if npc.look.role == "security" and not npc.chasing and npc.agent.state ~= "stun" then
			local d = (npc.root.Position - pos).Magnitude
			if
				d < bestD
				and d > 7
				and math.abs(npc.root.Position.Y - pos.Y) < 6
				and (not needSight or canSee(ctx, npc.root.Position, pos))
			then
				best, bestD = npc, d
			end
		end
	end
	return best
end

function Director.startChase(ctx: Context, spy: any, guard: any, rookie: boolean)
	guard.chasing = true
	guard.model:SetAttribute("Alert", "spot")
	Crowd.hold(ctx.crowd, guard.agent)
	spy.changed = false
	spy.chase = {
		guard = guard,
		state = Chase.new(),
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
	local seen = math.abs(at.Y - pos.Y) < 9 and (pos - at).Magnitude < 60 and canSee(ctx, at, pos)
	chase.seen = seen
	if seen then
		chase.last = pos
	end
	local changed = spy.changed == true
	spy.changed = false
	local out =
		Chase.step(chase.state, { seen = seen, distance = (pos - at).Magnitude, changed = changed }, dt, Config.Chase)
	local mood = chase.state.stage
	if guard.model:GetAttribute("Alert") ~= mood then
		guard.model:SetAttribute("Alert", mood)
	end
	if chase.state.stage == "spot" then
		guard.root.CFrame = guard.root.CFrame:Lerp(CFrame.lookAt(at, Vector3.new(pos.X, at.Y, pos.Z)), 0.2)
	elseif os.clock() >= chase.nextMove then
		chase.nextMove = os.clock() + 0.35
		follow(ctx, guard, chase.last, chase.speed)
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
