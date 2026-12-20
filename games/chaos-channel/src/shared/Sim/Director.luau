--!strict
-- Show Director rules: Chaos Energy, event costs, cooldowns and perks. Shared by the
-- human Director, the bot Director and the Lune sims.

export type EventDef = { name: string, cost: number, cooldown: number, duration: number, scope: string }
export type DirectorCfg = {
	MaxEnergy: number,
	StartEnergy: number,
	RegenPerSecond: number,
	GlobalCooldown: number,
	Events: { [string]: EventDef },
	EventOrder: { string },
}
export type State = {
	energy: number,
	lastEventAt: number,
	readyAt: { [string]: number },
	perks: { [string]: boolean },
	eventsFired: number,
	history: { string },
}

local Director = {}

function Director.new(cfg: DirectorCfg, perks: { [string]: boolean }?): State
	return {
		energy = cfg.StartEnergy,
		lastEventAt = -math.huge,
		readyAt = {},
		perks = perks or {},
		eventsFired = 0,
		history = {},
	}
end

function Director.regenRate(cfg: DirectorCfg, state: State): number
	local rate = cfg.RegenPerSecond
	if state.perks.Overclock then
		rate *= 1.25
	end
	return rate
end

function Director.tick(cfg: DirectorCfg, state: State, dt: number)
	state.energy = math.min(cfg.MaxEnergy, state.energy + Director.regenRate(cfg, state) * dt)
end

function Director.cost(cfg: DirectorCfg, state: State, id: string): number
	local def = cfg.Events[id]
	if not def then
		return math.huge
	end
	local cost = def.cost
	if id == "MeteorShower" and state.perks.Pyro then
		cost = math.floor(cost * 0.8)
	end
	return cost
end

-- Returns ok, reason
function Director.canFire(cfg: DirectorCfg, state: State, id: string, now: number): (boolean, string?)
	local def = cfg.Events[id]
	if not def then
		return false, "unknown event"
	end
	if now - state.lastEventAt < cfg.GlobalCooldown then
		return false, "global cooldown"
	end
	if now < (state.readyAt[id] or -math.huge) then
		return false, "cooling down"
	end
	if state.energy < Director.cost(cfg, state, id) then
		return false, "not enough energy"
	end
	return true, nil
end

-- Spends energy and starts cooldowns. Free events (audience picks) skip energy and global cooldown.
function Director.fire(cfg: DirectorCfg, state: State, id: string, now: number, free: boolean?)
	local def = cfg.Events[id]
	if not free then
		state.energy -= Director.cost(cfg, state, id)
		state.lastEventAt = now
		state.eventsFired += 1
		if state.perks.SecondAct and state.eventsFired % 3 == 0 then
			state.energy = math.min(cfg.MaxEnergy, state.energy + 15)
		end
	end
	state.readyAt[id] = now + def.cooldown
	table.insert(state.history, id)
end

function Director.secondsUntilReady(cfg: DirectorCfg, state: State, id: string, now: number): number
	local wait = math.max(0, (state.readyAt[id] or 0) - now, cfg.GlobalCooldown - (now - state.lastEventAt))
	local missing = Director.cost(cfg, state, id) - state.energy
	if missing > 0 then
		wait = math.max(wait, missing / Director.regenRate(cfg, state))
	end
	return wait
end

return Director
