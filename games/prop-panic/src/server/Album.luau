--!strict
-- The closest shave. Watches how near the Collector comes to every hidden toy, keeps a
-- snapshot of what he saw, and files the best one per toy shape in the player's album.

local Workspace = game:GetService("Workspace")

local Deps = require(script.Parent.Deps)
local Data = require(script.Parent.Data)
local Actors = require(script.Parent.Actors)
local Combat = require(script.Parent.Combat)
local World = require(script.Parent.World.World)

local Shave = Deps.Shave

type Actor = Actors.Actor
type Watch = {
	actor: Actor,
	name: string,
	track: any,
	old: { { at: number, shot: any } }, -- the last second, for "the moment before"
	lastHit: number,
	hunted: number, -- nearest he ever was, hidden or not
	any: any, -- a snapshot of that
}

local Album = {}
local map: World.MapData? = nil
local shapes: { string } = {}
local watching: { [string]: Watch } = {}
local lastStep = 0
local rng = Random.new()

local HOME = {
	Kitchen = "kitchen",
	Living = "living room",
	Nursery = "nursery",
	Garage = "workshop",
	Study = "study",
	Cellar = "cellar",
	Armoury = "armoury",
	Music = "music room",
	Throne = "throne room",
	Gallery = "gallery",
	Vault = "vault",
	AtticToys = "toy corner",
	AtticSewing = "sewing corner",
	AtticStars = "stargazing corner",
	AtticMusic = "costume corner",
}
local MANY: { [string]: string } = {
	Books = "story books",
	Blocks = "letter blocks",
	PaintCan = "thread spools",
	Tire = "pool rings",
	Bust = "marble cats",
	Toolbox = "sewing boxes",
	Cone = "party hats",
	Ball = "beach balls",
	Tv = "televisions",
	Pot = "cooking pots",
	Bin = "waste bins",
	Teddy = "teddy bears",
	Crate = "toy crates",
}

local function round1(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

local function shapesOf(m: World.MapData?): { string }
	local list, seen = {}, {}
	if m then
		for _, counts in m.kindsByRoom do
			for kind in counts do
				if not seen[kind] then
					seen[kind] = true
					table.insert(list, kind)
				end
			end
		end
	end
	table.sort(list)
	return list
end

function Album.hasShape(kind: string): boolean
	for _, m in World.maps do
		if table.find(shapesOf(m), kind) then
			return true
		end
	end
	return false
end

-- What he sees, small enough to save: his eyes, your spot, your shape.
local function snapshot(prop: Actor, at: Vector3, eyes: Vector3): any
	local look = Actors.facing(prop)
	local p = if prop.player then Data.get(prop.player) else nil
	return {
		m = if map then map.id else "Willow",
		k = prop.kind or "Teapot",
		s = if p then p.skin else "Classic",
		e = { round1(eyes.X), round1(eyes.Y), round1(eyes.Z) },
		p = { round1(at.X), round1(at.Y), round1(at.Z) },
		y = math.floor(math.atan2(-look.X, -look.Z) * 100) / 100,
	}
end

-- The one picture worth more than a close shave: him, in the air, because of you.
function Album.booed(a: Actor, pos: Vector3, him: Vector3)
	local w = watching[a.id]
	if not w then
		return
	end
	local shot = snapshot(a, Vector3.new(pos.X, 0, pos.Z), him + Vector3.new(0, 6, 0))
	shot.p[2] = round1(pos.Y)
	shot.b = 1
	(w :: any).boo = shot
end

function Album.begin(m: World.MapData)
	map = m
	shapes = shapesOf(m)
	watching = {}
	for _, a in Actors.list do
		if a.role == "prop" then
			watching[a.id] = {
				actor = a,
				name = (string.gsub(a.name, " %(bot%)$", "")),
				track = Shave.new(),
				old = {},
				lastHit = -99,
				hunted = math.huge,
				any = nil,
			}
		end
	end
end

function Album.step(now: number)
	if now - lastStep < 0.1 then
		return
	end
	lastStep = now
	local hunters = Actors.inRole("hunter")
	for _, w in watching do
		local a = w.actor
		if a.state ~= "free" or a.role ~= "prop" then
			continue
		end
		local at = Actors.position(a)
		if not at then
			continue
		end
		local near, eyes = math.huge, Vector3.zero
		for _, h in hunters do
			local hp = Actors.position(h)
			if hp and (hp - at).Magnitude < near then
				near = (hp - at).Magnitude
				eyes = hp + Vector3.new(0, 6, 0)
			end
		end
		if near == math.huge then
			continue
		end
		local hidden = a.kind ~= nil and not Actors.isMoving(a) and a.channel == nil and now > a.exposedUntil
		Shave.step(w.track, a.kind, near, hidden, function(): boolean
			return Combat.canSee(eyes, at + Vector3.new(0, 1.5, 0))
		end, function(): any
			return snapshot(a, at, eyes)
		end)
		if near < 60 and (#w.old == 0 or now - w.old[#w.old].at > 0.25) then
			table.insert(w.old, { at = now, shot = snapshot(a, at, eyes) })
			while #w.old > 4 do
				table.remove(w.old, 1)
			end
		end
		if near < w.hunted then
			w.hunted = near
			w.any = snapshot(a, at, eyes)
		end
	end
end

-- A photo when there is no story: the toy from a few steps away, where he would have stood.
local function posed(a: Actor, studs: number): any
	local at = Actors.position(a) or Vector3.zero
	local m = map or World.maps.Willow
	local room = World.roomOf(m, at)
	local middle = if room then m.rooms[room].center else at + Vector3.new(0, 0, 8)
	local dir = Vector3.new(middle.X - at.X, 0, middle.Z - at.Z)
	dir = if dir.Magnitude > 0.5 then dir.Unit else Vector3.new(0, 0, 1)
	local shot = snapshot(a, at, at + dir * studs + Vector3.new(0, 6, 0))
	shot.y = math.floor(math.atan2(-dir.X, -dir.Z) * 100) / 100
	return shot
end

local function clue(hunter: Actor, prop: Actor, now: number): string
	local pos = Actors.position(prop) or Vector3.zero
	local kind = prop.kind or "Teapot"
	local home: string? = nil
	local m = map
	if m then
		local here = World.roomOf(m, pos)
		if here and (m.kindsByRoom[here] or {})[kind] == nil then
			local most = 0
			for i, counts in m.kindsByRoom do
				if (counts[kind] or 0) > most then
					most = counts[kind]
					home = (HOME :: any)[m.rooms[i].theme]
				end
			end
		end
	end
	return Shave.why({
		sneezed = now - prop.lastSneeze < 5,
		key = prop.channel ~= nil,
		giggled = now - prop.lastRattle < 6,
		moved = now - prop.lastMoveAt < 2.5,
		heartbeat = Workspace:GetAttribute("Radar") == true,
		home = home,
		toys = MANY[kind] or (string.lower(kind) .. "s"),
		human = if hunter.player then hunter.name else nil,
	})
end

-- Called just before a heart is lost. Only the first hit of a chase tells how he noticed you.
function Album.hit(hunter: Actor, prop: Actor)
	local w = watching[prop.id]
	if not w then
		return
	end
	local now = Actors.rt()
	if now - w.lastHit > 14 or w.track.caught == nil then
		local before = w.old[1]
		local at = Actors.position(prop) or Vector3.zero
		local eyes = (Actors.position(hunter) or at) + Vector3.new(0, 6, 0)
		local shot = if before then before.shot else snapshot(prop, at, eyes)
		Shave.hit(w.track, prop.kind or "Teapot", clue(hunter, prop, now), shot)
	end
	w.lastHit = now
end

function Album.close()
	for _, w in watching do
		(w :: any).best = Shave.close(w.track)
	end
end

-- Everything the last page of the round needs: the photo, the number, the next thing to try.
function Album.story(a: Actor, nextMap: World.MapData?): { [string]: any }
	local p = if a.player then Data.get(a.player) else nil
	local photos = if p then p.photos else {}
	local out: { [string]: any } = { hunter = a.role == "hunter" }
	if a.role == "hunter" then
		local list, who = {}, {}
		local toys, found = 0, 0
		for _, w in watching do
			toys += 1
			if w.actor.state == "boxed" then
				found += 1
			end
			local best = (w :: any).best
			if best and w.track.caught == nil then
				table.insert(list, { name = w.name, kind = best.kind, passes = w.track.passes, d = best.d })
				table.insert(who, best)
			end
		end
		local i = Shave.mostPassed(list)
		if i then
			local e = list[i]
			out.shot = who[i].shot
			out.name, out.kind, out.passes = e.name, e.kind, e.passes
			out.times = Shave.times(e.passes)
		else
			-- nobody was walked past: show a toy he found, or one still sitting there
			for _, w in watching do
				out.shot = if w.track.caught then w.track.caught.shot else posed(w.actor, 9)
				if out.shot then
					break
				end
			end
		end
		out.found, out.toys = found, toys
		if p then
			local old = p.stats.mostFound or 0
			if found > old then
				p.stats.mostFound = found
				out.stamp = if old > 0 then "best" else nil
			end
			out.best = math.max(old, found)
		end
	else
		local w = watching[a.id]
		if w then
			local best = (w :: any).best
			local filed: { [string]: boolean } = {}
			local boo = (w :: any).boo
			if boo then
				for kind, c in w.track.by do
					if kind == boo.k then
						c.shot = boo
					end
				end
				if best and best.kind == boo.k then
					best.shot = boo
				end
			end
			-- every shape worn this round gets its own page
			for kind, c in w.track.by do
				local stamp, old = Shave.record(photos, kind, Shave.metres(c.d), {
					shot = c.shot,
					n = w.track.passes,
					day = if p then p.streak else 1,
				})
				filed[kind] = stamp ~= nil
				if c == best then
					out.stamp, out.old = stamp, old
				end
			end
			if best then
				local metres = Shave.metres(best.d)
				out.metres = metres
				out.kind = best.kind
				out.shot = best.shot
				out.mark = Shave.nextMark(math.min(metres, out.old or metres))
				if p then
					p.lastPhoto = best.kind
				end
			end
			out.passes = w.track.passes
			out.caption = Shave.caption(w.track.passes, out.metres, a.boos)
			local caught = w.track.caught
			if caught and a.state == "boxed" then
				out.caught = caught.why
				out.shot = caught.shot
				out.kind = caught.kind
			elseif not best then
				out.shot = if w.any and w.hunted < 14 then w.any else posed(a, 9)
				out.kind = a.kind or "Teapot"
			end
		end
	end
	local kinds = if nextMap then shapesOf(nextMap) else shapes
	local pick, beat = Shave.suggest(kinds, photos, if a.role == "prop" then a.kind else nil, rng:NextNumber())
	out.nextKind, out.nextBeat = pick, beat
	return out
end

-- Studio Tester: a photo right now, from wherever you stand.
function Album.demo(a: Actor, metres: number, caught: boolean?): { [string]: any }
	local m = map or World.maps.Willow
	map = m
	local kind = a.kind
	local shot
	if a.role == "prop" and kind then
		shot = posed(a, metres / Shave.METRE)
	else
		-- not a toy right now: borrow one that stands in the house
		local model = m.objects[rng:NextInteger(1, #m.objects)]
		kind = tostring(model:GetAttribute("Kind") or "Teapot")
		local at = model:GetPivot().Position
		local room = World.roomOf(m, at)
		at = Vector3.new(at.X, 0, at.Z)
		local middle = if room then m.rooms[room].center else at + Vector3.new(0, 0, 8)
		local dir = Vector3.new(middle.X - at.X, 0, middle.Z - at.Z)
		dir = if dir.Magnitude > 0.5 then dir.Unit else Vector3.new(0, 0, 1)
		at += dir * 3.5
		shot = snapshot(a, at, at + dir * (metres / Shave.METRE) + Vector3.new(0, 6, 0))
		shot.k = kind
		shot.y = math.floor(math.atan2(-dir.X, -dir.Z) * 100) / 100
	end
	local p = if a.player then Data.get(a.player) else nil
	local photos = if p then p.photos else {}
	local passes = rng:NextInteger(1, 4)
	local stamp, old = Shave.record(photos, kind :: string, metres, { shot = shot, n = passes, day = 1 })
	if p then
		p.lastPhoto = kind :: string
	end
	local pick, beat = Shave.suggest(shapesOf(m), photos, kind, rng:NextNumber())
	return {
		hunter = false,
		shot = shot,
		kind = kind,
		metres = metres,
		stamp = stamp,
		old = old,
		mark = Shave.nextMark(math.min(metres, old or metres)),
		passes = passes,
		caption = Shave.caption(passes, metres),
		caught = if caught then "You moved." else nil,
		nextKind = pick,
		nextBeat = beat,
	}
end

return Album
