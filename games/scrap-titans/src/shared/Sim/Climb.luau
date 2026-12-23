--!strict
-- THE CLIMB in numbers: five foes, how tall everyone is, what it takes to tear an arm off, and a fight
-- without an arena that shows how far a player of a given skill gets. Pure: Graft and gun data are passed in.

export type Part = { gun: string, paint: string, big: number, size: number, rung: number, power: number }
export type Worn = { [string]: Part }
export type Foe = {
	rung: number,
	name: string, -- the one thing said about it
	loot: string, -- what its part is called
	paint: string,
	height: number, -- metres, and studs
	hull: number,
	limb: number, -- what its big part takes before it tears off
	dps: number, -- everything it throws at you in a second, if it all lands
	part: Part,
	side: Part, -- the small gun it keeps when the big one is gone
	speed: number,
	range: number,
	accuracy: number,
	reaction: number,
	lag: number, -- seconds its aim trails you
}

local Climb = {}

Climb.Rungs = 5
Climb.Start = 9 -- metres you stand at with one arm
Climb.HeadCells = 6.55 -- how many cells tall a robot is, sole to crown
Climb.ShelfSize = 12

-- Seconds.
Climb.Drop = 1.0 -- fall of a foe from the sky
Climb.FirstDrop = 1.2 -- after you can move
Climb.Wake = 0.9 -- it stands there a moment after landing
Climb.LearnWait = 7 -- the first foe of a first run waits this long for your first shot
Climb.Gap = 2.6 -- shortest pause after a wreck
Climb.Bail = 3.5 -- after you lost: time to climb out before the end screen
Climb.LootWait = 9 -- longest pause while the part still lies there
Climb.Fly = 0.32 -- a limb on its way to your shoulder
Climb.Reach = 75 -- studs a torn limb can be from you when you press the key

-- With his big arm gone he runs at you instead. A line on the ground shows where; miss and he is dizzy.
Climb.Charge = {
	At = { { 0.55 }, { 0.7, 0.35 } }, -- hull left when he does it: foe 2, then every later foe
	Warn = 1.1, -- the line is on the ground before he moves
	Lead = 0.6, -- seconds of your walk he aims ahead, so standing still and strolling on both get hit
	LeadMax = 24,
	Past = 26, -- studs he runs on behind you
	Speed = 95,
	Hit = 0.17, -- of your whole hull
	Floor = 0.06, -- a charge alone never finishes you
	Dizzy = 2.4,
	Soft = 2, -- damage he takes while dizzy
	Rest = 3.5, -- shortest time between two
}
function Climb.charges(rung: number): { number }
	return if rung <= 1 then {} elseif rung == 2 then Climb.Charge.At[1] else Climb.Charge.At[2]
end
-- How near he has to pass to hit you, from his middle to yours.
function Climb.chargeReach(his: number, yours: number): number
	return 0.26 * his + 0.2 * yours
end

Climb.StartArm = { gun = "blaster", paint = "", big = 0.95, size = 0, rung = 0, power = 0.85 } :: Part
-- What a run starts with: one arm. The empty shoulder next to it is the tutorial.
function Climb.startWorn(): Worn
	return { armR = table.clone(Climb.StartArm) }
end

type Row = {
	name: string,
	loot: string,
	paint: string,
	gun: string,
	big: number,
	size: number,
	power: number,
	height: number,
	hull: number,
	limb: number,
	dps: number,
	speed: number,
	range: number,
	accuracy: number,
	reaction: number,
	lag: number, -- seconds its aim trails you
}
local ROWS: { Row } = {
	{
		name = "TINPOT",
		loot = "RAIL ARM",
		paint = "cobalt",
		gun = "rail",
		big = 1.45,
		size = 1.6,
		power = 1.3,
		height = 12,
		hull = 520,
		limb = 260,
		dps = 18,
		speed = 17,
		range = 34,
		accuracy = 0.45,
		reaction = 0.9,
		lag = 0.22,
	},
	{
		name = "FUSEBOX",
		loot = "LIGHTNING ARM",
		paint = "plum",
		gun = "arc",
		big = 1.4,
		size = 2.2,
		power = 0.9,
		height = 16,
		hull = 2500,
		limb = 800,
		dps = 55,
		speed = 23,
		range = 36,
		accuracy = 0.6,
		reaction = 0.6,
		lag = 0.19,
	},
	{
		name = "POTSHOT",
		loot = "MORTAR ARM",
		paint = "ember",
		gun = "mortar",
		big = 1.45,
		size = 2.8,
		power = 2,
		height = 22,
		hull = 4900,
		limb = 1300,
		dps = 82,
		speed = 19,
		range = 46,
		accuracy = 0.65,
		reaction = 0.5,
		lag = 0.16,
	},
	{
		name = "HAILSTONE",
		loot = "TWIN GUN ARM",
		paint = "mint",
		gun = "blaster",
		big = 1.5,
		size = 3.4,
		power = 0.62,
		height = 30,
		hull = 7200,
		limb = 1800,
		dps = 112,
		speed = 24,
		range = 52,
		accuracy = 0.7,
		reaction = 0.4,
		lag = 0.14,
	},
	{
		name = "OLD BRASS",
		loot = "BRASS CANNON",
		paint = "gold",
		gun = "rail",
		big = 1.6,
		size = 4,
		power = 2.3,
		height = 42,
		hull = 11500,
		limb = 2600,
		dps = 140,
		speed = 21,
		range = 62,
		accuracy = 0.75,
		reaction = 0.35,
		lag = 0.12,
	},
}

-- One foe. Every full climb makes the next set 8% taller and 14% tougher, so there is always a taller you.
-- `roll` (0 to 1) decides how big a specimen it is: its part is worth up to 12% more or less.
function Climb.foe(rung: number, clears: number, roll: number): Foe
	local r = ROWS[math.clamp(rung, 1, Climb.Rungs)]
	local up = math.min(clears, 12)
	local tall, tough = 1 + 0.08 * up, 1 + 0.14 * up
	local spread = 0.88 + 0.24 * roll
	return {
		rung = rung,
		name = r.name,
		loot = r.loot,
		paint = r.paint,
		height = math.floor(r.height * tall * (0.98 + 0.04 * roll) * 10 + 0.5) / 10,
		hull = r.hull * tough,
		limb = r.limb * tough,
		dps = r.dps * tough,
		part = {
			gun = r.gun,
			paint = r.paint,
			big = r.big,
			size = math.floor(r.size * tall * spread * 10 + 0.5) / 10,
			rung = rung,
			power = r.power * (1 + 0.05 * up),
		},
		side = { gun = "blaster", paint = r.paint, big = 0.9, size = 0, rung = 0, power = 0.5 },
		speed = r.speed,
		range = r.range,
		accuracy = r.accuracy,
		reaction = r.reaction,
		lag = r.lag,
	}
end

function Climb.loot(rung: number): string
	local r = ROWS[rung]
	return if r then r.loot else "ARM"
end

function Climb.height(worn: Worn): number
	local h = Climb.Start
	for _, p in worn do
		h += p.size
	end
	return math.floor(h * 10 + 0.5) / 10
end

function Climb.cell(height: number): number
	return height / Climb.HeadCells
end

-- Your own numbers follow your height: a taller robot takes more and strides further.
function Climb.hull(height: number): number
	return 50 * height
end
function Climb.limb(height: number): number
	return 38 * height
end
function Climb.speed(height: number): number
	return 27 + 0.55 * height
end

export type Gun = { dmg: number?, cooldown: number? }

-- Damage per second of one part if every shot lands.
function Climb.partDps(part: Part, gun: Gun): number
	local shots = if part.gun == "blaster" and part.rung > 0 then 2 else 1
	return (gun.dmg or 0) / (gun.cooldown or 1) * part.power * shots
end

function Climb.dps(worn: Worn, guns: { [string]: Gun }): number
	local sum = 0
	for _, p in worn do
		sum += Climb.partDps(p, guns[p.gun] or {})
	end
	return sum
end

-- How hard a foe's guns have to hit so that everything together is its `dps`. 60% of it leaves with the big part.
function Climb.foeMults(f: Foe, guns: { [string]: Gun }): (number, number)
	local main = Climb.partDps(f.part, guns[f.part.gun] or {})
	local side = Climb.partDps(f.side, guns[f.side.gun] or {})
	return f.dps * 0.6 / math.max(1, main), f.dps * 0.4 / math.max(1, side)
end

-- ---------------------------------------------------------------- the fight model
export type Skill = {
	aim: number, -- share of your shots that land
	hit: number, -- share of theirs that land on you
	walk: number, -- seconds to get going after each drop
	grab: number, -- seconds from a torn arm to the key
	seeks: boolean, -- shoots the big arm first
}
export type Outcome = {
	rung: number, -- the foe it ended on
	won: boolean,
	seconds: number,
	firstTear: number,
	firstBolt: number,
	peak: number,
	lost: number, -- parts of yours that were torn off
}
type GraftLib = {
	bolt: (Worn, Part) -> (Worn, string, Part?),
	lose: (Worn, string) -> Worn,
}

function Climb.play(
	skill: Skill,
	guns: { [string]: Gun },
	graft: GraftLib,
	kept: Part?,
	clears: number,
	rng: () -> number
): Outcome
	local worn: Worn = Climb.startWorn()
	if kept then
		worn.armL = kept
	end
	local out: Outcome = {
		rung = 1,
		won = false,
		seconds = Climb.FirstDrop + Climb.Drop,
		firstTear = math.huge,
		firstBolt = math.huge,
		peak = Climb.height(worn),
		lost = 0,
	}
	local dt = 0.1
	local hull = Climb.hull(out.peak)
	for rung = 1, Climb.Rungs do
		out.rung = rung
		local f = Climb.foe(rung, clears, rng())
		local arm, body = f.limb, f.hull
		local torn, bolted, wait = false, false, 0
		local form = 0.85 + 0.3 * rng() -- some fights go better than others
		out.seconds += skill.walk + Climb.Wake
		local limb = Climb.limb(Climb.height(worn))
		local charges, next = Climb.charges(rung), 1
		local busy, dizzy, rest = 0, 0, 0
		local function boltOn()
			worn = graft.bolt(worn, f.part)
			bolted = true
			local h = Climb.height(worn)
			hull, limb = Climb.hull(h), Climb.limb(h)
			out.peak = math.max(out.peak, h)
			out.firstBolt = math.min(out.firstBolt, out.seconds)
		end
		while body > 0 do
			out.seconds += dt
			local mine = Climb.dps(worn, guns) * skill.aim * form * dt
			rest -= dt
			dizzy -= dt
			if busy > 0 then
				busy -= dt
				if busy <= 0 then
					rest = Climb.Charge.Rest
					if rng() < skill.hit then
						local all = Climb.hull(Climb.height(worn))
						hull = math.max(math.min(hull, all * Climb.Charge.Floor), hull - all * Climb.Charge.Hit)
					else
						dizzy = Climb.Charge.Dizzy
					end
				end
			elseif bolted and rest <= 0 and charges[next] and body <= f.hull * charges[next] then
				next += 1
				busy = Climb.Charge.Warn + 0.8
			end
			if dizzy > 0 then
				mine *= Climb.Charge.Soft
			end
			if not torn and skill.seeks then
				arm -= mine
			else
				body -= mine
				if not torn then
					arm -= mine * 0.25
				end
			end
			if not torn and arm <= 0 then
				torn = true
				wait = skill.grab
				out.firstTear = math.min(out.firstTear, out.seconds)
			end
			if torn and not bolted then
				wait -= dt
				if wait <= 0 then
					boltOn()
				end
			end
			local still = busy > 0 or dizzy > 0
			local theirs = if still then 0 else f.dps * (if torn then 0.4 else 1) * skill.hit * (2 - form) * dt
			hull -= theirs * 0.8
			limb -= theirs * 0.2
			if limb <= 0 then
				-- One of yours comes off; it is picked up again a moment later, so it costs a second or two of guns.
				out.lost += 1
				limb = Climb.limb(Climb.height(worn))
			end
			-- Nobody loses before the first part is on.
			if out.firstBolt == math.huge then
				hull = math.max(hull, Climb.hull(Climb.height(worn)) * 0.2)
			end
			if hull <= 0 then
				return out
			end
		end
		if not bolted then
			out.seconds += skill.grab
			out.firstTear = math.min(out.firstTear, out.seconds)
			boltOn()
		end
		out.seconds += Climb.Gap + Climb.Drop
	end
	out.won = true
	return out
end

return Climb
