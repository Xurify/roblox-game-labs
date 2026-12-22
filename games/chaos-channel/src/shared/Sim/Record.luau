--!strict
-- What a contestant takes home from a show: best marks, a running score with a rival, and
-- the three captions of "Previously on...". Everything here is counted, nothing is made up.

export type Grudge = { you: number, them: number, outfit: string }
export type LastShow = {
	at: number?,
	place: number?,
	kills: number?,
	by: string?,
	how: string?,
	moment: string?,
	arena: string?,
}
export type Book = {
	bestPlace: number, -- 0 = no show finished yet
	bestKills: number,
	grudges: { [string]: Grudge },
	rival: string,
	lastShow: LastShow,
}
export type Marks = {
	first: boolean,
	newPlace: boolean,
	newKills: boolean,
	bestPlace: number,
	bestKills: number,
	next: string,
}

local Record = {}

local ENDING = { "st", "nd", "rd" }
function Record.ordinal(n: number): string
	local tens = n % 100
	local e = if tens >= 11 and tens <= 13 then nil else ENDING[n % 10]
	return `{n}{e or "th"}`
end

-- The next mark to beat, always one that is actually ahead of you.
function Record.nextMark(bestPlace: number, bestKills: number): string
	if bestPlace == 0 or bestPlace > 5 then
		return "Top five next"
	elseif bestPlace > 3 then
		return "Podium next"
	elseif bestPlace > 1 then
		return "The win is next"
	end
	return if bestKills == 0 then "A knockout next" else `{bestKills + 1} knockouts next`
end

function Record.finish(b: Book, place: number, kills: number): Marks
	local first = b.bestPlace == 0
	local newPlace = first or place < b.bestPlace
	local newKills = kills > b.bestKills
	if newPlace then
		b.bestPlace = place
	end
	if newKills then
		b.bestKills = kills
	end
	return {
		first = first,
		newPlace = newPlace and not first,
		newKills = newKills and not first,
		bestPlace = b.bestPlace,
		bestKills = b.bestKills,
		next = Record.nextMark(b.bestPlace, b.bestKills),
	}
end

-- A cast member knocked you out: they are your rival now, and booked on your next show.
function Record.lostTo(b: Book, name: string, outfit: string): Grudge
	local g = b.grudges[name] or { you = 0, them = 0, outfit = outfit }
	g.them += 1
	g.outfit = outfit
	b.grudges[name] = g
	b.rival = name
	return g
end

-- You knocked out someone you have a score with. Getting your rival back releases the booking.
function Record.beat(b: Book, name: string): Grudge?
	local g = b.grudges[name]
	if not g then
		return nil
	end
	g.you += 1
	if b.rival == name then
		b.rival = ""
	end
	return g
end

-- One true sentence about the show, best thing first.
function Record.moment(place: number, kills: number, prize: boolean, trunks: number): string
	if place == 1 then
		return "You won the whole show"
	elseif prize then
		return "You caught the parachute prize"
	elseif kills > 0 then
		return if kills == 1 then "You bonked 1 contestant" else `You bonked {kills} contestants`
	elseif trunks > 0 then
		return if trunks == 1 then "You raided 1 trunk" else `You raided {trunks} trunks`
	end
	return ""
end

-- Captions for the cold open. Nothing on a first visit, and nothing if you never really left.
function Record.previously(show: LastShow, now: number, away: number): { string }?
	local at, place = show.at, show.place
	if not at or not place or now - at < away then
		return nil
	end
	local lines = { if place == 1 then "You won the show" else `You came {Record.ordinal(place)}` }
	if show.by and show.by ~= "" then
		table.insert(lines, `{show.by} got you with {show.how or "a bonk"}`)
	end
	if show.moment and show.moment ~= "" and place ~= 1 then
		table.insert(lines, show.moment)
	end
	return lines
end

return Record
