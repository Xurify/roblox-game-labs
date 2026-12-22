--!strict
-- "Next time on...": three real combinations of arena, opening disaster and house rule.
-- The audience picks one and the next show runs exactly that.

type RngLike = { next: (any) -> number }

export type Card = { id: string, arena: string, opener: string, twist: string }
export type Twists = { [string]: { clash: string? } }

local Trailer = {}

function Trailer.card(arena: string, opener: string, twist: string): Card
	return { id = `{arena}|{opener}|{twist}`, arena = arena, opener = opener, twist = twist }
end

local function shuffled(list: { string }, rng: RngLike): { string }
	local bag = table.clone(list)
	for i = #bag, 2, -1 do
		local j = 1 + math.floor(rng:next() * i)
		bag[i], bag[j] = bag[j], bag[i]
	end
	return bag
end

-- No two cards share an opener or a house rule, and none repeats the show just played.
-- With several arenas open, the cards alternate between them, starting somewhere new.
function Trailer.deal(
	arenas: { string },
	openers: { string },
	twists: { string },
	rules: Twists,
	previous: Card?,
	rng: RngLike,
	count: number
): { Card }
	local sets = shuffled(arenas, rng)
	if previous and #sets > 1 and sets[1] == previous.arena then
		table.insert(sets, table.remove(sets, 1) :: string)
	end
	local events = shuffled(openers, rng)
	local bag = shuffled(twists, rng)
	local cards: { Card } = {}
	for i = 1, count do
		local arena = sets[(i - 1) % #sets + 1]
		local dealt = false
		for e, event in events do
			for w, twist in bag do
				local rule = rules[twist]
				local clash = rule ~= nil and rule.clash == event
				local again = previous ~= nil and (previous.opener == event or previous.twist == twist)
				if not clash and not again then
					table.insert(cards, Trailer.card(arena, event, twist))
					table.remove(events, e)
					table.remove(bag, w)
					dealt = true
					break
				end
			end
			if dealt then
				break
			end
		end
	end
	return cards
end

-- Every human still in the room has to press the button before a show may start early.
function Trailer.allRolled(rolled: { [string]: boolean }, room: { string }): (boolean, number)
	local n = 0
	for _, id in room do
		if rolled[id] then
			n += 1
		end
	end
	return #room > 0 and n == #room, n
end

return Trailer
