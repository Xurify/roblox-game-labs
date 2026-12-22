--!strict
-- How a round ends, in numbers: pit runs against your own best wave, duels as a running score
-- against one named rival. Pure rules; the server saves the records, the client only prints them.
local Rounds = {}

export type Pit = {
	wave: number,
	first: boolean, -- no earlier run to compare with
	isBest: boolean,
	before: number,
	best: number,
	next: number, -- the wave to aim for on the next run
}

-- `rec.pitBest` is the furthest wave ever reached.
function Rounds.pit(rec: { pitBest: number }, wave: number): Pit
	local before = rec.pitBest
	local isBest = before > 0 and wave > before
	rec.pitBest = math.max(before, wave)
	return {
		wave = wave,
		first = before == 0,
		isBest = isBest,
		before = before,
		best = rec.pitBest,
		next = if wave < before then before else wave + 1,
	}
end

export type Score = { w: number, l: number }
local KEEP = 24 -- rivals remembered; bot names are a short list

function Rounds.duel(rivals: { [string]: Score }, name: string, won: boolean): Score
	local s = rivals[name]
	if not s then
		local n = 0
		for _ in rivals do
			n += 1
		end
		if n >= KEEP then
			table.clear(rivals)
		end
		s = { w = 0, l = 0 }
		rivals[name] = s
	end
	if won then
		s.w += 1
	else
		s.l += 1
	end
	return s
end

-- The one difference between two weapons that mattered most: the widest gap in favour of the winner.
export type Edge = { key: "damage" | "speed" | "reach" | "skill", win: number, lose: number }
function Rounds.edge(winner: any, loser: any): Edge
	local gaps: { Edge & { r: number } } = {
		{ key = "damage", win = winner.damage, lose = loser.damage, r = winner.damage / math.max(0.1, loser.damage) },
		{ key = "reach", win = winner.reach, lose = loser.reach, r = winner.reach / math.max(0.1, loser.reach) },
		{
			key = "speed",
			win = winner.cooldown,
			lose = loser.cooldown,
			r = loser.cooldown / math.max(0.05, winner.cooldown),
		},
	}
	local pick = gaps[1]
	for _, g in gaps do
		if g.r > pick.r then
			pick = g
		end
	end
	if pick.r < 1.05 then
		return { key = "skill", win = 0, lose = 0 }
	end
	return { key = pick.key, win = pick.win, lose = pick.lose }
end

-- The enemy that took most of your health this run.
function Rounds.worst(hurt: { [string]: number }): (string?, number)
	local name, most = nil, 0
	for n, v in hurt do
		if v > most or (v == most and name and n < name) then
			name, most = n, v
		end
	end
	return name, math.floor(most + 0.5)
end

return Rounds
