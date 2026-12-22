--!strict
-- Rival spy bot decisions. Pure: the server builds a View of what the bot can know and
-- turns the returned Intent into crowd movement, channels and gadget fire.
-- Bots walk at crowd speed and only commit to a tell (hack, crack, shoot) on arrival,
-- so they are as hard to spot as a careful human.

export type Point = { x: number, y: number, z: number, room: string }
export type Terminal = { x: number, y: number, z: number, room: string, index: number, ready: boolean }
export type Other = {
	x: number,
	y: number,
	z: number,
	room: string,
	id: string,
	exposed: boolean,
	rookie: boolean,
	carrier: boolean,
	dist: number,
}
export type Me = {
	x: number,
	y: number,
	z: number,
	room: string,
	intel: number,
	heat: number,
	package: boolean,
	tranqReady: boolean,
	decoyReady: boolean,
	empReady: boolean,
}
export type View = {
	phase: string,
	me: Me,
	terminals: { Terminal },
	vault: Point,
	vaultOpen: boolean,
	packageDropped: Point?,
	extracts: { Point },
	others: { Other },
	turretsNear: boolean,
	crackIntel: number,
	interactRange: number,
	tranqRange: number,
	aggro: number, -- 0..1 personality; rookie protection already folded in by the server
	haunt: string?, -- the room whose desk this rival always robs first
	nerve: string?, -- "decoy" | "dart" | "still": their one habit under pressure
}
export type Intent = {
	kind: string, -- "goto" | "hack" | "crack" | "extract" | "pickup" | "tranq" | "decoy" | "emp" | "blend" | "still"
	target: Point?,
	index: number?,
	victim: string?,
	urgent: boolean?, -- carrier on a countdown may sprint (and take the heat)
}

local SpyBrain = {}

local function dist(a: Me, x: number, y: number, z: number): number
	local dx, dy, dz = a.x - x, a.y - y, a.z - z
	return math.sqrt(dx * dx + dy * dy * 4 + dz * dz) -- floors count extra: stairs are slow
end

local function toPoint(x: number, y: number, z: number, room: string): Point
	return { x = x, y = y, z = z, room = room }
end

export type Manners = { RookieVaultGrace: number, RookieCaseGrace: number }

-- What a rival may go for yet. With a beginner in the building the prizes wait a while for them.
function SpyBrain.patience(
	beginner: boolean,
	vaultOpenFor: number,
	caseLooseFor: number,
	t: Manners
): { vault: boolean, case: boolean }
	return {
		vault = not beginner or vaultOpenFor >= t.RookieVaultGrace,
		case = not beginner or caseLooseFor >= t.RookieCaseGrace,
	}
end

function SpyBrain.decide(v: View, rand: () -> number, extractLeft: number): Intent
	local me = v.me
	local reach = v.interactRange

	-- 1. Carrying: get out.
	if me.package then
		local ex: Point? = nil
		local d = math.huge
		for _, p in v.extracts do
			local pd = dist(me, p.x, p.y, p.z)
			if pd < d then
				ex, d = p, pd
			end
		end
		if ex then
			if d <= reach then
				return { kind = "extract" }
			end
			return { kind = "goto", target = ex, urgent = extractLeft < 25 }
		end
	end

	-- 2. Self defence: an exposed rival right on top of us.
	for _, o in v.others do
		if o.exposed and o.dist < 10 and not o.rookie then
			if v.nerve == "decoy" and me.decoyReady then
				return { kind = "decoy" }
			elseif v.nerve == "dart" and me.tranqReady then
				return { kind = "tranq", victim = o.id }
			elseif me.tranqReady and rand() < 0.5 + v.aggro * 0.5 then
				return { kind = "tranq", victim = o.id }
			elseif me.decoyReady then
				return { kind = "decoy" }
			end
		end
	end

	-- Suspected: everybody has a tell.
	if me.heat >= 50 then
		if v.nerve == "decoy" and me.decoyReady then
			return { kind = "decoy" }
		elseif v.nerve == "still" then
			return { kind = "still" }
		end
	end

	-- 3. Loose package: grab it.
	local dropped = v.packageDropped
	if dropped then
		if dist(me, dropped.x, dropped.y, dropped.z) <= reach then
			return { kind = "pickup" }
		end
		return { kind = "goto", target = dropped }
	end

	-- 4. Hunt the carrier.
	for _, o in v.others do
		if o.carrier and not o.rookie and rand() < v.aggro then
			if o.dist <= v.tranqRange and me.tranqReady then
				return { kind = "tranq", victim = o.id }
			end
			if v.turretsNear and me.empReady and o.dist < 22 then
				return { kind = "emp" }
			end
			return { kind = "goto", target = toPoint(o.x, o.y, o.z, o.room) }
		end
	end

	-- 5. Crack the vault when it is open and we hold enough intel.
	if v.vaultOpen and v.phase == "vault" and me.intel >= v.crackIntel then
		if dist(me, v.vault.x, v.vault.y, v.vault.z) <= reach then
			return { kind = "crack" }
		end
		return { kind = "goto", target = v.vault }
	end

	-- 6. Gather intel from a ready terminal.
	local term: Terminal? = nil
	local td: number = math.huge
	for _, t in v.terminals do
		local d = dist(me, t.x, t.y, t.z)
		if t.ready and d < td then
			term, td = t, d
		end
	end
	if v.haunt and me.intel == 0 then
		for _, t in v.terminals do
			if t.ready and t.room == v.haunt then
				term = t
			end
		end
	end
	if term then
		if dist(me, term.x, term.y, term.z) <= reach then
			return { kind = "hack", index = term.index }
		end
		if me.heat < 50 then
			return { kind = "goto", target = toPoint(term.x, term.y, term.z, term.room) }
		end
	end

	-- 7. Too hot or nothing to do: melt into the crowd.
	return { kind = "blend" }
end

return SpyBrain
