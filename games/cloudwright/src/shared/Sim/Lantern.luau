--!strict
-- The paper lantern a captain leaves burning somewhere in the sky. Salvage drifts to its light on a plain
-- clock, also while the captain is away, and other skippers who fly past add a small flame. Pure.
export type Flame = { name: string, real: boolean }
export type Lantern = {
	lit: boolean,
	x: number,
	y: number,
	z: number,
	zone: string,
	at: number, -- when it was lit
	flames: { Flame },
	toldCrates: number, -- what the captain has already heard about
	toldFlames: number,
}

local Lantern = {}

function Lantern.none(): Lantern
	return { lit = false, x = 0, y = 0, z = 0, zone = "calm", at = 0, flames = {}, toldCrates = 0, toldFlames = 0 }
end

-- Whatever an old or damaged save holds, give back a lantern that cannot error.
function Lantern.sane(raw: any): Lantern
	local l = Lantern.none()
	if type(raw) ~= "table" or raw.lit ~= true then
		return l
	end
	for _, k in { "x", "y", "z", "at" } do
		if type(raw[k]) ~= "number" or raw[k] ~= raw[k] then
			return l
		end
		(l :: any)[k] = raw[k]
	end
	l.lit = true
	l.zone = if type(raw.zone) == "string" then raw.zone else "calm"
	l.toldCrates = tonumber(raw.toldCrates) or 0
	l.toldFlames = tonumber(raw.toldFlames) or 0
	if type(raw.flames) == "table" then
		for _, f in raw.flames do
			if type(f) == "table" and type(f.name) == "string" then
				table.insert(l.flames, { name = f.name, real = f.real == true })
			end
		end
	end
	return l
end

-- One lantern per captain: the new one replaces whatever burned before.
function Lantern.leave(x: number, y: number, z: number, zone: string, now: number): Lantern
	local l = Lantern.none()
	l.lit = true
	l.x, l.y, l.z, l.zone, l.at = x, y, z, zone, now
	return l
end

-- Crates gathered so far: one for every mark in cfg.Gather that has passed, and never more.
function Lantern.crates(cfg: any, l: Lantern, now: number): number
	if not l.lit then
		return 0
	end
	local n = 0
	for _, after in cfg.Gather :: { number } do
		if now - l.at >= after then
			n += 1
		end
	end
	return n
end

-- Seconds until the next crate drifts in, or nil when it is full or out.
function Lantern.nextIn(cfg: any, l: Lantern, now: number): number?
	if l.lit then
		for _, after in cfg.Gather :: { number } do
			if now - l.at < after then
				return after - (now - l.at)
			end
		end
	end
	return nil
end

function Lantern.near(l: Lantern, x: number, y: number, z: number, range: number): boolean
	return l.lit and (l.x - x) ^ 2 + (l.y - y) ^ 2 + (l.z - z) ^ 2 <= range * range
end

-- A passing skipper adds one flame, once per lantern.
function Lantern.flame(cfg: any, l: Lantern, name: string, real: boolean): boolean
	if not l.lit or #l.flames >= cfg.MaxFlames then
		return false
	end
	for _, f in l.flames do
		if f.name == name then
			return false
		end
	end
	table.insert(l.flames, { name = name, real = real })
	return true
end

-- Every flame makes the gathered crates worth a little more.
function Lantern.worth(cfg: any, value: number, flames: number): number
	return math.floor(value * (1 + cfg.FlameWorth * math.min(flames, cfg.MaxFlames)) + 0.5)
end

-- "2 skippers and Marrow Gull": real players are counted, rivals are named.
function Lantern.who(l: Lantern): string
	local real, names = 0, {}
	for _, f in l.flames do
		if f.real then
			real += 1
		else
			table.insert(names, f.name)
		end
	end
	if real > 0 then
		table.insert(names, 1, if real == 1 then "1 skipper" else real .. " skippers")
	end
	if #names <= 1 then
		return names[1] or ""
	end
	local last = table.remove(names) :: string
	return table.concat(names, ", ") .. " and " .. last
end

-- What to tell a captain who comes back: nil when nothing happened. Telling it marks it told.
function Lantern.news(cfg: any, l: Lantern, now: number): string?
	local crates, flames = Lantern.crates(cfg, l, now), #l.flames
	if not l.lit or (crates <= l.toldCrates and flames <= l.toldFlames) then
		return nil
	end
	l.toldCrates, l.toldFlames = crates, flames
	local c = if crates == 1 then "1 crate" else crates .. " crates"
	local f = if flames == 1 then "1 passing flame" else flames .. " passing flames"
	if crates == 0 then
		return "Your lantern drew " .. f
	end
	return "Your lantern drew " .. c .. (if flames > 0 then " and " .. f else "")
end

return Lantern
