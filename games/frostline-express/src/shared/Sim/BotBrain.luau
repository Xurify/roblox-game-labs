--!strict
-- BotBrain: utility-style decisions for crew and traitor bots. Pure; the Match
-- API is injected as `api` so this module never requires another Sim module.
--   Crew: repair > investigate alarms > abilities > keep meters up > scavenge.
--   Traitors: sabotage when unwatched, Cold Snap isolated crew, frame innocents,
--   blend in with half-effort jobs.

type Rng = { float: () -> number, int: (number, number) -> number, chance: (number) -> boolean, seed: number }

local BotBrain = {}

local function suspicion(state: any, api: any, viewer: any, target: any): number
	local hard = api.evidence(state, target)
	local soft = math.clamp(viewer.soft[target.id] or 0, -1, 2)
	return hard + soft
end

-- Highest suspect from this bot's point of view, plus the runner-up score.
local function topSuspect(state: any, api: any, viewer: any): (any, number, number)
	local best, bestS, second = nil, -math.huge, -math.huge
	for _, m in state.members do
		if m.id ~= viewer.id and m.status == "Active" then
			local s = suspicion(state, api, viewer, m)
			if s > bestS then
				best, second, bestS = m, bestS, s
			elseif s > second then
				second = s
			end
		end
	end
	return best, bestS, second
end

local ALARMS = { Repair = true, FixBrakes = true, Investigate = true, Apprehend = true }

-- How many crew are already busy with trouble in this car. Two is enough:
-- the others keep their own jobs instead of crowding one doorway.
local function atAlarm(state: any, car: number): number
	local n = 0
	for _, other in state.members do
		if ALARMS[other.task or ""] and other.car == car and other.status == "Active" and not other.traitor then
			n += 1
		end
	end
	return n
end

local function crewThink(state: any, m: any, rng: Rng, api: any): ...string?
	local phase = state.phase
	local t = state.t
	local M = state.cfg.Match

	-- a hard case: two independent clues point at one person
	local suspect, score, second = topSuspect(state, api, m)
	if
		suspect
		and score >= M.BotApprehendScore
		and score - second >= M.BotApprehendMargin
		and api.isActive(state, suspect)
	then
		if api.countTask(state, "Apprehend", suspect.id) == 0 then
			return "Apprehend", suspect.id
		end
	end
	-- bounty hunting: stop mutineers
	for _, other in state.members do
		if
			other.mutineer
			and other.id ~= m.id
			and api.isActive(state, other)
			and api.countTask(state, "Apprehend", other.id) < 2
			and rng.chance(0.3)
		then
			return "Apprehend", other.id
		end
	end

	if
		state.engineBroken
		and api.countTask(state, "Repair") < (if m.role == "Engineer" and atAlarm(state, 1) < 2 then 2 else 1)
	then
		return "Repair"
	end
	if state.brakesCut and api.countTask(state, "FixBrakes") < 1 then
		return "FixBrakes"
	end
	-- a dying fire is an emergency at any phase
	if state.firebox < 15 and state.coalStock >= 1 and api.countTask(state, "Shovel") < 1 then
		return "Shovel"
	end
	for _, c in state.clues do
		if c.known and not c.discovered and t < c.expiresAt and c.car <= 5 then
			if atAlarm(state, c.car) < 2 then
				return "Investigate", tostring(c.id)
			end
		end
	end

	-- abilities
	if t >= m.abilityReadyAt then
		if
			m.role == "Engineer"
			and phase == "Travel"
			and state.coalStock > 40
			and state.firebox > 40
			and not state.engineBroken
			and state.t >= state.overdriveUntil
		then
			return "Ability"
		elseif m.role == "Cook" and (state.food < 60 or (state.poisonAt ~= nil and rng.chance(0.35))) then
			return "Ability"
		elseif m.role == "Hunter" then
			for _, c in state.clues do
				if c.known and not c.discovered and t < c.expiresAt then
					return "Ability"
				end
			end
		elseif m.role == "Conductor" then
			for _, s in state.sabotages do
				if t - s.t < 40 then
					return "Ability"
				end
			end
		elseif m.role == "Doctor" then
			for _, other in state.members do
				if other.status == "Active" and other.koUntil > t then
					return "Ability", other.id
				end
			end
			if suspect and score >= 3 and rng.chance(0.5) then
				return "Ability", suspect.id
			end
		end
	end

	if phase == "Travel" or phase == "Depot" then
		if state.firebox < 45 and state.coalStock >= 1 and api.countTask(state, "Shovel") < 2 then
			return "Shovel"
		end
		if state.warmth < 65 and state.coalStock >= 3 and api.countTask(state, "Stoke") < 1 then
			return "Stoke"
		end
		if state.food < 55 and state.meat >= 1 and api.countTask(state, "Cook") < 1 then
			return "Cook"
		end
		if state.firebox < 70 and state.coalStock >= 1 and api.countTask(state, "Shovel") < 1 then
			return "Shovel"
		end
		return "Patrol"
	elseif phase == "Stop" then
		if
			state.route == "Junction"
			and state.leg == M.JunctionLeg - 1
			and not state.switchThrown
			and state.warmth >= 55
			and api.countTask(state, "ThrowSwitch") == 0
		then
			return "ThrowSwitch"
		end
		if state.firebox < 35 and state.coalStock >= 1 and api.countTask(state, "Shovel") < 1 then
			return "Shovel"
		end
		if state.warmth < 45 and state.coalStock >= 3 and api.countTask(state, "Stoke") < 1 then
			return "Stoke"
		end
		if state.food < 40 and state.meat >= 1 and api.countTask(state, "Cook") < 1 then
			return "Cook"
		end
		if m.role == "Hunter" and state.meat < 6 then
			return "GatherMeat"
		end
		if state.coalStock < 90 then
			return "GatherCoal"
		end
		if state.meat < 5 then
			return "GatherMeat"
		end
		return "Search"
	end
	return "Patrol"
end

local function traitorThink(state: any, m: any, rng: Rng, api: any): ...string?
	local t = state.t
	local phase = state.phase
	if phase == "Hearing" or phase == "Depot" then
		return "Patrol"
	end
	-- lay low while the crew has hard evidence on you
	local heat = api.evidence(state, m)
	local eager = if heat >= 6 then 0.25 elseif heat >= 3 then 0.55 else 0.85
	if t >= m.sabotageReadyAt and t >= state.sabotageLockUntil and rng.chance(eager) then
		local options: { string } = {}
		if not state.engineBroken and api.carOccupants(state, 1, m.id) <= 2 then
			table.insert(options, "SabEngine")
			table.insert(options, "SabEngine")
			table.insert(options, "SabEngine")
		end
		if phase == "Travel" then
			if not state.brakesCut and api.carOccupants(state, 5, m.id) <= 1 then
				table.insert(options, "SabBrakes")
			end
		end
		if state.poisonAt == nil and api.carOccupants(state, 3, m.id) <= 1 then
			table.insert(options, "Poison")
		end
		if #options > 0 then
			return options[rng.int(1, #options)]
		end
	end
	if t >= m.snapReadyAt and rng.chance(0.7) then
		local victims = {}
		for _, v in state.members do
			if not v.traitor and api.isActive(state, v) and v.car <= 5 and not (v.rookie and state.rookie) then
				if api.carOccupants(state, v.car, v.id) == 0 then
					table.insert(victims, v)
				end
			end
		end
		if #victims > 0 then
			return "ColdSnap", victims[rng.int(1, #victims)].id
		end
	end
	-- blend in
	if phase == "Stop" then
		return if rng.chance(0.6) then "GatherCoal" else "Search"
	end
	local roll = rng.float()
	if roll < 0.35 and state.coalStock >= 1 then
		return "Shovel"
	elseif roll < 0.5 and state.coalStock >= 3 then
		return "Stoke"
	end
	return "Patrol"
end

function BotBrain.think(state: any, m: any, rng: Rng, api: any): ...string?
	if m.traitor then
		return traitorThink(state, m, rng, api)
	end
	return crewThink(state, m, rng, api)
end

function BotBrain.vote(state: any, m: any, rng: Rng, api: any): string
	if m.traitor then
		-- protect the team: vote for an innocent who shares a clue with a traitor
		local best, bestS = nil, 2
		for _, other in state.members do
			if other.status == "Active" and not other.traitor then
				local s = api.evidence(state, other) + rng.float()
				if s > bestS then
					best, bestS = other, s
				end
			end
		end
		if best then
			return best.id
		end
		return "skip"
	end
	local suspect, score, second = topSuspect(state, api, m)
	score += rng.float() * 0.8
	if suspect and score >= 3.5 and score - second >= 1 then
		return suspect.id
	end
	return "skip"
end

-- When a clue is found: honest crew bots name a unique match, traitor bots
-- frame the innocent who shares the clue with the culprit.
function BotBrain.onClue(state: any, clue: any, rng: Rng, api: any)
	local matches = {}
	for _, m in state.members do
		if m.status == "Active" then
			if (clue.kind == "Tread" and m.tread == clue.value) or (clue.kind == "Fibre" and m.coat == clue.value) then
				table.insert(matches, m)
			end
		end
	end
	for _, bot in state.members do
		if bot.isBot and bot.status == "Active" and not bot.pinged[tostring(clue.id)] then
			if bot.traitor then
				for _, x in matches do
					if not x.traitor and x.id ~= bot.id and rng.chance(0.6) then
						bot.pinged[tostring(clue.id)] = true
						api.ping(state, bot.id, "Suspect", x.id)
						break
					end
				end
			elseif clue.discoveredBy == bot.id then
				bot.pinged[tostring(clue.id)] = true
				local suspect, score, second = topSuspect(state, api, bot)
				if suspect and score >= 6 and score - second >= 3 then
					api.ping(state, bot.id, "Suspect", suspect.id)
				else
					api.ping(state, bot.id, "Clue")
				end
			end
		end
	end
end

return BotBrain
