--!strict
-- Save data shape, sanitising and offline progress (overnight smelter timers).

export type Slot = { parts: { any }, name: string, material: string, mutation: string, skin: string? }
export type Data = {
	v: number,
	firstJoin: number,
	lastSeen: number,
	xp: number,
	scrap: number,
	slots: { Slot },
	slotCount: number,
	equipped: number,
	materials: { [string]: boolean },
	ores: { [string]: number },
	skins: { [string]: boolean },
	catalysts: number,
	pity: number,
	smelt: { ore: string, doneAt: number }?,
	duels: number,
	duelWins: number,
	bossKills: { [string]: number },
	bestWave: number,
	royaltyDay: number,
	royaltyPaid: number,
	royaltyBank: number,
	weeklyClaimed: number,
	codex: { [string]: boolean },
	tutorial: number,
	published: { string },
	bell: { best: number, last: number, swings: number },
	renters: { { name: string, n: number, h: number } }, -- bot smiths who rented your design while you were away
	rentedName: string,
	pitBest: number, -- furthest Pit wave ever reached
	rivals: { [string]: { w: number, l: number } }, -- running duel score per named rival
}

local Profile = {}

local function copyParts(parts: { any }): { any }
	local out = {}
	for _, pl in parts do
		table.insert(out, { p = pl.p, x = pl.x, y = pl.y })
	end
	return out
end

function Profile.default(now: number, cfg: any): Data
	return {
		v = 1,
		firstJoin = now,
		lastSeen = now,
		xp = 0,
		scrap = 0,
		slots = {
			{
				parts = copyParts(cfg.Presets.starter.parts),
				name = "Scrap Stick",
				material = "iron",
				mutation = "none",
			},
		},
		slotCount = cfg.Slots.Free,
		equipped = 1,
		materials = { iron = true },
		ores = {},
		skins = {},
		catalysts = 0,
		pity = 0,
		smelt = nil,
		duels = 0,
		duelWins = 0,
		bossKills = {},
		bestWave = 0,
		royaltyDay = 0,
		royaltyPaid = 0,
		royaltyBank = 0,
		weeklyClaimed = -1,
		codex = {},
		tutorial = 0,
		published = {},
		bell = { best = 0, last = 0, swings = 0 },
		renters = {},
		rentedName = "",
		pitBest = 0,
		rivals = {},
	}
end

-- Merge stored data over defaults; drop anything with the wrong type.
function Profile.sanitize(raw: any, now: number, cfg: any): Data
	local d = Profile.default(now, cfg)
	if type(raw) ~= "table" then
		return d
	end
	for k, v in raw do
		local cur = (d :: any)[k]
		if cur == nil and k ~= "smelt" then
			continue
		end
		if k == "smelt" then
			if type(v) == "table" and type(v.ore) == "string" and type(v.doneAt) == "number" then
				d.smelt = { ore = v.ore, doneAt = v.doneAt }
			end
		elseif type(v) == type(cur) then
			(d :: any)[k] = v
		end
	end
	if #d.slots == 0 then
		d.slots = Profile.default(now, cfg).slots
	end
	local bell = d.bell :: any
	d.bell = {
		best = if type(bell.best) == "number" then math.max(0, bell.best) else 0,
		last = if type(bell.last) == "number" then math.max(0, bell.last) else 0,
		swings = if type(bell.swings) == "number" then math.max(0, bell.swings) else 0,
	}
	if type(raw.pitBest) ~= "number" then -- a save from before runs were counted
		d.pitBest = d.bestWave
	end
	-- otherwise a wave cleared on the guided visit is not a run, however often you rejoin
	d.pitBest = math.max(0, d.pitBest)
	local rivals: { [string]: { w: number, l: number } } = {}
	for name, r in d.rivals :: any do
		if type(name) == "string" and type(r) == "table" then
			rivals[name] = {
				w = if type(r.w) == "number" then math.max(0, r.w) else 0,
				l = if type(r.l) == "number" then math.max(0, r.l) else 0,
			}
		end
	end
	d.rivals = rivals
	d.equipped = math.clamp(d.equipped, 1, #d.slots)
	d.scrap = math.max(0, d.scrap)
	return d
end

-- Applies time passing while offline or skipped. Returns human-readable notes.
function Profile.offline(d: Data, now: number, cfg: any): { string }
	local notes = {}
	if d.smelt and now >= d.smelt.doneAt then
		local ore = cfg.Ores[d.smelt.ore]
		if ore then
			d.materials[ore.material] = true
			table.insert(notes, string.format("Smelter finished: %s unlocked!", cfg.Materials[ore.material].name))
		end
		d.smelt = nil
	end
	if d.royaltyBank > 0 then
		table.insert(notes, string.format("Royalties while away: +%d scrap", d.royaltyBank))
		d.scrap += d.royaltyBank
		d.royaltyBank = 0
	end
	d.lastSeen = now
	return notes
end

return Profile
