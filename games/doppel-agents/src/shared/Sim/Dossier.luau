--!strict
-- The unmasking: who really stood beside you tonight, how long you fooled them, and the open file on the
-- rival who got the better of you. Pure: the server feeds it once a second and keeps the Book in the profile.

export type Agent = {
	name: string,
	hat: string,
	top: number, -- index into Looks.RoleTops.guest
	haunts: { [string]: string }, -- map id -> the room whose desk they rob first
	nerve: string, -- "decoy" | "dart" | "still": what they do under pressure
	wears: string,
}
export type Near = { id: string, name: string?, look: string, seconds: number }
export type Night = { near: { [string]: Near }, run: number, cover: number, seconds: number }
export type Seen = { id: string, name: string?, look: string, dist: number }
export type File = { you: number, them: number, known: number }
export type Book = { open: string, cover: number, nights: number, files: { [string]: File } }
export type Ending = {
	won: boolean, -- the case left with you (or your crew)
	thief: string?, -- the rival who left with it
	downedBy: string?, -- the last rival who knocked you out
	leader: string?, -- the rival with the most secrets, when nothing else picks one
}
export type Report = {
	cover: number,
	best: number,
	first: boolean,
	newBest: boolean,
	mark: number,
	name: string?,
	you: number,
	them: number,
	known: number,
	how: string, -- "won" | "thief" | "downed" | "nobody"
}

local Dossier = {}
Dossier.Reach = 10
Dossier.Marks = { 10, 20, 30, 45, 60, 80, 100, 120, 150, 180, 220, 260, 300, 360 }

local function agent(
	name: string,
	hat: string,
	top: number,
	glasshouse: string,
	observatory: string,
	nerve: string,
	wears: string
): Agent
	return {
		name = name,
		hat = hat,
		top = top,
		haunts = { glasshouse = glasshouse, observatory = observatory },
		nerve = nerve,
		wears = wears,
	}
end

-- Ten regulars. Same skill, different manners, the same manners every night.
Dossier.Agents = {
	agent("Magpie", "fedora", 6, "ballroom", "lounge", "decoy", "a black coat and a fedora"),
	agent("Vesper", "feather", 4, "bar", "planetarium", "still", "a blue gown and a feather"),
	agent("Kestrel", "beret", 3, "gallery", "gift", "dart", "a gold coat and a beret"),
	agent("Sable", "bob", 6, "cafe", "foyer", "decoy", "a black gown and a short bob"),
	agent("Rook", "mask", 1, "atrium", "rotunda", "dart", "a red coat and a mask"),
	agent("Onyx", "wave", 5, "kitchen", "archive", "still", "a white gown and long waves"),
	agent("Wren", "bun", 2, "staffq", "cafeteria", "decoy", "a teal gown and a bun"),
	agent("Juniper", "side", 2, "secoffice", "lab", "dart", "a teal coat and a side parting"),
	agent("Bramble", "fedora", 1, "vip", "dome", "still", "a red coat and a fedora"),
	agent("Alder", "beret", 5, "server", "control", "decoy", "a white coat and a beret"),
} :: { Agent }

local Nerves: { [string]: string } = {
	decoy = "Drops a decoy when suspected",
	dart = "Fires first when you are exposed",
	still = "Stands dead still when suspected",
}

function Dossier.agent(name: string?): Agent?
	for _, a in Dossier.Agents do
		if a.name == name then
			return a
		end
	end
	return nil
end

-- Three true lines about somebody, in the order you learn them.
function Dossier.habits(name: string, mapId: string, roomName: (string) -> string): { string }
	local a = Dossier.agent(name)
	if not a then
		return {}
	end
	return {
		"Always " .. a.wears,
		"Robs the " .. roomName(a.haunts[mapId] or "") .. " first",
		Nerves[a.nerve],
	}
end

-- Who is on tonight's guest list: every open file first, then the rest in a shuffled order.
function Dossier.guestList(wanted: { string }, rand: () -> number): { string }
	local list, used = {} :: { string }, {} :: { [string]: boolean }
	for _, name in wanted do
		if Dossier.agent(name) and not used[name] then
			used[name] = true
			table.insert(list, name)
		end
	end
	local rest: { string } = {}
	for _, a in Dossier.Agents do
		if not used[a.name] then
			table.insert(rest, a.name)
		end
	end
	while #rest > 0 do
		table.insert(list, table.remove(rest, math.floor(rand() * #rest) + 1) :: string)
	end
	return list
end

function Dossier.night(): Night
	return { near = {}, run = 0, cover = 0, seconds = 0 }
end

-- Once a second. `hidden` is false while guards know you, you are out cold or somebody is after you:
-- being noticed ends the run, a rival wandering off only pauses it.
function Dossier.tick(n: Night, seen: { Seen }, hidden: boolean, dt: number)
	n.seconds += dt
	if not hidden then
		n.run = 0
		return
	end
	local guest: Seen? = nil
	local rival = false
	local function note(s: Seen)
		local e = n.near[s.id]
		if not e then
			e = { id = s.id, name = s.name, look = s.look, seconds = 0 }
			n.near[s.id] = e
		end
		e.look = s.look
		e.seconds += dt
	end
	for _, s in seen do
		if s.dist <= Dossier.Reach then
			if s.name then
				rival = true
				note(s)
			elseif not guest or s.dist < guest.dist then
				guest = s
			end
		end
	end
	if guest then
		note(guest)
	end
	if rival then
		n.run += dt
		n.cover = math.max(n.cover, n.run)
	end
end

-- Up to `limit` people to unmask, shortest acquaintance first and always the closest rival last.
-- One seat is kept for an innocent guest, because most of them are.
function Dossier.unmask(n: Night, limit: number): { Near }
	local rivals, guests = {} :: { Near }, {} :: { Near }
	for _, e in n.near do
		if e.seconds >= 2 then
			table.insert(if e.name then rivals else guests, e)
		end
	end
	local function longest(a: Near, b: Near): boolean
		return if a.seconds == b.seconds then a.id < b.id else a.seconds > b.seconds
	end
	table.sort(rivals, longest)
	table.sort(guests, longest)
	local seats = if #guests > 0 then limit - 1 else limit
	local out: { Near } = {}
	for i = 1, math.min(#rivals, seats) do
		table.insert(out, 1, rivals[i])
	end
	local free = limit - #out
	for i = 1, math.min(#guests, free) do
		table.insert(out, 1, guests[i])
	end
	return out
end

function Dossier.mark(best: number): number
	for _, m in Dossier.Marks do
		if m > best then
			return m
		end
	end
	return (math.floor(best / 60) + 1) * 60
end

function Dossier.book(raw: any): Book
	local b: Book = { open = "", cover = 0, nights = 0, files = {} }
	if type(raw) ~= "table" then
		return b
	end
	local function count(v: any, top: number): number
		return if type(v) == "number" and v == v then math.clamp(math.floor(v), 0, top) else 0
	end
	b.cover = count(raw.cover, 86400)
	b.nights = count(raw.nights, 1e9)
	if type(raw.files) == "table" then
		for name, f in raw.files do
			if type(f) == "table" and Dossier.agent(name) then
				b.files[name] =
					{ you = count(f.you, 1e6), them = count(f.them, 1e6), known = math.max(1, count(f.known, 3)) }
			end
		end
	end
	if type(raw.open) == "string" and b.files[raw.open] then
		b.open = raw.open
	end
	return b
end

-- The night is over: settle the score, open or thicken one file, keep the best cover.
function Dossier.close(b: Book, n: Night, e: Ending): Report
	local how, name = "nobody", nil :: string?
	local closest, longest = nil :: string?, 0
	for _, near in n.near do
		if near.name and near.seconds > longest then
			closest, longest = near.name, near.seconds
		end
	end
	local open = if b.open ~= "" then b.open else nil
	if e.won then
		how, name = "won", open or closest or e.leader
	elseif e.thief then
		how, name = "thief", e.thief
	elseif e.downedBy then
		how, name = "downed", e.downedBy
	else
		name = open or closest or e.leader
	end
	if not Dossier.agent(name) then
		name = nil
	end
	local file: File? = nil
	if name then
		local f = b.files[name]
		if f then
			f.known = math.min(3, f.known + 1)
		else
			f = { you = 0, them = 0, known = 1 }
			b.files[name] = f
		end
		if how == "won" then
			f.you += 1
		elseif how ~= "nobody" then
			f.them += 1
		end
		b.open = name
		file = f
	end
	local cover = math.floor(n.cover)
	local first = b.nights == 0
	local newBest = cover > b.cover
	b.cover = math.max(b.cover, cover)
	b.nights += 1
	return {
		cover = cover,
		best = b.cover,
		first = first,
		newBest = newBest,
		mark = Dossier.mark(b.cover),
		name = name,
		you = if file then file.you else 0,
		them = if file then file.them else 0,
		known = if file then file.known else 0,
		how = how,
	}
end

-- One line under the title for somebody who has been away; nothing when there is nothing to say.
function Dossier.telegram(b: Book, away: number, atLeast: number): { name: string, you: number, them: number }?
	local f = b.files[b.open]
	if b.nights == 0 or away < atLeast or not f then
		return nil
	end
	return { name = b.open, you = f.you, them = f.them }
end

return Dossier
