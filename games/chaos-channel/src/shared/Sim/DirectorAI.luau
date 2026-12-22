--!strict
-- Bot Show Director. Reads "heat" (time since contestants last met) and picks an event.
-- Pure: deps (Director rules, rng) are injected.

export type View = {
	now: number,
	alive: number,
	coldestSeconds: number, -- longest time any live contestant has gone without an encounter
	recentEncounters: number, -- encounters (pairs) in the last 10 s
	zoneRadius: number,
	matchSeconds: number,
}

local DirectorAI = {}

-- Returns an event id or nil. `director` is the Director module, `cfg` its config.
function DirectorAI.choose(director: any, cfg: any, state: any, view: View, rng: any): string?
	if view.alive < 2 then
		return nil
	end
	if view.now - state.lastEventAt < cfg.GlobalCooldown then
		return nil
	end
	local scores: { [string]: number } = {
		SupplyDrop = 1,
		LowGravity = 1.2,
		GiantSize = 1,
		MeteorShower = 1.3,
		SuddenDeath = 0.6,
	}
	local cold = view.coldestSeconds >= 12
	if cold then
		scores.SupplyDrop += 3
		scores.SuddenDeath += 2
	end
	if view.recentEncounters >= 3 then
		scores.MeteorShower += 2
		scores.GiantSize += 1.5
	end
	if view.zoneRadius < 45 or view.alive <= 2 then
		scores.SuddenDeath = 0 -- never squeeze an already tiny ring
	end
	if view.matchSeconds < 25 then
		scores.SuddenDeath = 0
		scores.MeteorShower *= 0.3
		scores.LowGravity *= 2 -- open on something silly, not something deadly
		scores.GiantSize *= 2
	end
	-- Save up for something good unless the show is going cold
	if not cold and state.energy < 55 and rng:next() < 0.5 then
		return nil
	end
	local total = 0
	local options: { { id: string, w: number } } = {}
	for _, id in cfg.EventOrder do
		local w = scores[id] or 0
		if w > 0 and director.canFire(cfg, state, id, view.now) then
			table.insert(options, { id = id, w = w })
			total += w
		end
	end
	if total <= 0 then
		return nil
	end
	local roll = rng:next() * total
	for _, o in options do
		roll -= o.w
		if roll <= 0 then
			return o.id
		end
	end
	return options[#options].id
end

return DirectorAI
