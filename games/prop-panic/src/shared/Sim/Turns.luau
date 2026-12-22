--!strict
-- Whose turn is it to carry the lantern? Pure rules for picking the human Collector.
-- Nobody hunts two rounds close together, the longest wait goes first, and nobody is
-- sent to the stairs without having said yes.

local Turns = {}

-- A turn on the stairs, then at least this many rounds as a toy.
Turns.REST = 3

export type Seat = {
	id: string,
	rounds: number, -- rounds finished in total
	waited: number, -- rounds as a toy since the last turn (or since the last "not now")
	pref: string, -- "Either" | "Hunter" | "Prop"
	yes: boolean?, -- said yes to "Your turn on the stairs?"
	forced: string?, -- Studio Tester only
}

-- Rested enough to be asked.
function Turns.rested(s: Seat): boolean
	-- Someone who chose the lantern in the menu and has never held it doesn't have to wait.
	return s.waited >= Turns.REST or (s.pref == "Hunter" and s.waited >= s.rounds)
end

local function longest(a: Seat, b: Seat): boolean
	if a.waited ~= b.waited then
		return a.waited > b.waited
	end
	return a.id < b.id
end

-- Who gets the question on the last page of a round. At most one person per slot.
function Turns.ask(seats: { Seat }, slots: number): { string }
	local due: { Seat } = {}
	for _, s in seats do
		if s.pref ~= "Prop" and s.rounds >= 2 and s.waited >= Turns.REST then
			table.insert(due, s)
		end
	end
	table.sort(due, longest)
	local out = {}
	for i = 1, math.min(slots, #due) do
		out[i] = due[i].id
	end
	return out
end

-- Who really goes. Choosing "Hunter" in the menu counts as having said yes.
function Turns.pick(seats: { Seat }, slots: number): { string }
	local out = {}
	local due: { Seat } = {}
	for _, s in seats do
		if s.forced == "hunter" then
			if #out < slots then
				table.insert(out, s.id)
			end
		elseif s.forced ~= "prop" and s.pref ~= "Prop" and Turns.rested(s) and (s.yes or s.pref == "Hunter") then
			table.insert(due, s)
		end
	end
	table.sort(due, longest)
	for _, s in due do
		if #out < slots then
			table.insert(out, s.id)
		end
	end
	return out
end

-- The wait after a round starts. Asked and didn't say yes: back of the queue, no nagging.
function Turns.after(waited: number, hunted: boolean, declined: boolean): number
	if hunted or declined then
		return 0
	end
	return waited + 1
end

return Turns
