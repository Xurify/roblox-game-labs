--!strict
-- Rank curve and the unlock that waits at every rank. Past max rank, Renown stars keep
-- the bar filling forever (no content ceiling).

export type Tuning = { BaseXp: number, ScaleXp: number, Exponent: number, MaxRank: number, RenownXp: number }
export type State = { xp: number, rank: number, renown: number } -- xp is progress inside the current rank
export type Unlock = { kind: string, id: string, name: string }

local Progression = {}

function Progression.xpToNext(rank: number, t: Tuning): number
	if rank >= t.MaxRank then
		return t.RenownXp
	end
	return math.floor(t.BaseXp + t.ScaleXp * (rank - 1) ^ t.Exponent + 0.5)
end

function Progression.totalToMax(t: Tuning): number
	local total = 0
	for r = 1, t.MaxRank - 1 do
		total += Progression.xpToNext(r, t)
	end
	return total
end

-- Adds xp; returns ranks gained (list) and renown stars gained.
function Progression.addXp(s: State, amount: number, t: Tuning): ({ number }, number)
	local ups: { number } = {}
	local stars = 0
	s.xp += math.max(0, amount)
	while true do
		local need = Progression.xpToNext(s.rank, t)
		if s.xp < need then
			break
		end
		s.xp -= need
		if s.rank < t.MaxRank then
			s.rank += 1
			table.insert(ups, s.rank)
		else
			s.renown += 1
			stars += 1
		end
	end
	return ups, stars
end

function Progression.progress(s: State, t: Tuning): number
	return math.clamp(s.xp / Progression.xpToNext(s.rank, t), 0, 1)
end

local Titles = {
	"Recruit",
	"Lookout",
	"Shadow",
	"Operative",
	"Field Agent",
	"Infiltrator",
	"Mimic",
	"Specialist",
	"Phantom",
	"Spymaster",
	"Legend",
	"Myth",
}
local TitleNumerals = { "I", "II", "III", "IV", "V" }

function Progression.title(rank: number): string
	local tier = math.min(#Titles, math.floor((rank - 1) / 5) + 1)
	local step = ((rank - 1) % 5) + 1
	return Titles[tier] .. " " .. TitleNumerals[step]
end

-- Hand-placed unlocks for the early ranks; afterwards a repeating pattern so every rank
-- has something to show on the bar.
local Fixed: { [number]: Unlock } = {
	[2] = { kind = "outfit", id = "slate", name = "Slate Suit outfit" },
	[3] = { kind = "gadget", id = "tripwire", name = "Tripwire gadget" },
	[4] = { kind = "rackslot", id = "rack3", name = "Third decrypt rack slot" },
	[5] = { kind = "gadget", id = "emp", name = "EMP gadget" },
	[6] = { kind = "outfit", id = "citrus", name = "Citrus Jacket outfit" },
	[7] = { kind = "agent", id = "lark", name = "Agent Lark" },
	[8] = { kind = "outfit", id = "teal", name = "Teal Tailcoat outfit" },
	[9] = { kind = "skin", id = "chrome_dart", name = "Chrome Dart skin" },
	[10] = { kind = "outfit", id = "plum", name = "Plum Velvet outfit" },
}
local RankOutfits = { "beret", "mint", "frost", "ember", "orchid", "night", "opera", "aurora", "ivory", "comet" }
local RankSkins = { "jade_dart", "ruby_wire", "ink_emp", "brass_decoy" }

function Progression.unlockAt(rank: number, t: Tuning): Unlock
	if rank > t.MaxRank then
		return { kind = "renown", id = "star", name = "Renown star + 500 Cred" }
	end
	local fixed = Fixed[rank]
	if fixed then
		return fixed
	end
	if rank % 5 == 0 then
		local i = ((rank / 5 - 3) % #RankOutfits) + 1
		return { kind = "outfit", id = RankOutfits[i], name = "Outfit unlock" }
	elseif rank % 5 == 3 then
		local i = (math.floor(rank / 5) % #RankSkins) + 1
		return { kind = "skin", id = RankSkins[i], name = "Gadget skin" }
	end
	return { kind = "title", id = Progression.title(rank), name = "Title: " .. Progression.title(rank) }
end

-- The unlock you are working toward right now.
function Progression.nextUnlock(s: State, t: Tuning): Unlock
	return Progression.unlockAt(s.rank + 1, t)
end

function Progression.gadgetUnlocked(rank: number, gadgetRank: number): boolean
	return rank >= gadgetRank
end

return Progression
