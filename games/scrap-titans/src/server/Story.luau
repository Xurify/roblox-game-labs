--!strict
-- Remembers how one player's fight went, so the end of it can show what broke, offer the repair
-- that fits, and send them back in against the pilot who did it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Autopsy = require(ReplicatedStorage.Shared.Sim.Autopsy)
local Blueprint = require(ReplicatedStorage.Shared.Sim.Blueprint)
local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local MechGraph = require(ReplicatedStorage.Shared.Sim.MechGraph)

local Data = require(script.Parent.Data)
local Mechs = require(script.Parent.Mechs)
local Net = require(script.Parent.Net)
local Progression = require(script.Parent.Progression)
local Session = require(script.Parent.Session)

export type Foe = { pilot: string, bp: Blueprint.Blueprint, diff: any }
type Body = {
	blocks: { Autopsy.Block },
	wounds: { Autopsy.Wound },
	total: number,
	pilot: string,
	name: string,
	shot: string?, -- the zone the last hit landed in
}
type Duel = { foe: Foe, you: number, them: number }
export type Book = { life: Body?, wreck: Body?, limb: number, duels: { [string]: Duel }, rival: string? }

local Story = {}
local KEEP = 5

-- What each player may do from the results screen. The client only ever says "yes".
local offers: { [Player]: { op: Autopsy.Op?, rival: Foe? } } = {}

local function kindOf(id: string): string
	local d = Defs.get(id)
	return if d then d.kind else "frame"
end

function Story.new(): Book
	return { life = nil, wreck = nil, limb = 0, duels = {}, rival = nil }
end

local function body(m: Mechs.Mech): Body
	local blocks: { Autopsy.Block } = {}
	for _, b in m.blocks do
		table.insert(blocks, { x = b.x, y = b.y, z = b.z, id = b.id, mut = b.mut, paint = b.paint })
	end
	local wounds: { Autopsy.Wound } = {}
	local total = 0
	local seen: { [number]: boolean } = {}
	local function add(key: number)
		if not seen[key] then
			seen[key] = true
			local x, y, z = MechGraph.unkey(key)
			local dmg = m.hits[key] or 0
			total += dmg
			table.insert(wounds, { x = x, y = y, z = z, dmg = dmg, lost = m.lostAt[key] })
		end
	end
	for key in m.hits do
		add(key)
	end
	for key in m.lostAt do
		add(key)
	end
	local shot: string? = nil
	local last = m.lastKey
	if last then
		local x, y, z = MechGraph.unkey(last)
		for _, b in blocks do
			if b.x == x and b.y == y and b.z == z then
				shot = Autopsy.zone(b, kindOf(b.id))
			end
		end
	end
	return { blocks = blocks, wounds = wounds, total = total, pilot = m.pilot, name = m.name, shot = shot }
end

-- Keeps the life that took the worst beating.
function Story.life(book: Book, m: Mechs.Mech?)
	if m then
		local b = body(m)
		local old = book.life
		if old == nil or b.total > old.total then
			book.life = b
		end
	end
end

local function duel(book: Book, foe: Foe): Duel
	local d = book.duels[foe.pilot]
	if d == nil then
		d = { foe = foe, you = 0, them = 0 }
		book.duels[foe.pilot] = d
	end
	return d
end

function Story.wrecked(book: Book, victim: Mechs.Mech, foe: Foe?)
	book.wreck = body(victim)
	if foe then
		duel(book, foe).you += 1
		-- The pilot who last wrecked you stays the rival; otherwise it is the last one you wrecked.
		if book.rival == nil or book.duels[book.rival].them == 0 then
			book.rival = foe.pilot
		end
	end
end

function Story.wreckedBy(book: Book, foe: Foe?)
	if foe then
		duel(book, foe).them += 1
		book.rival = foe.pilot
	end
end

local function rulesFor(player: Player, now: number, bp: Blueprint.Blueprint): Autopsy.Rules?
	local prof = Data.get(player)
	if prof == nil then
		return nil
	end
	local ctx = Progression.blueprintCtx(prof, now, bp)
	return {
		getDef = Defs.get :: any,
		isUnlocked = ctx.isUnlocked,
		apply = function(b: Autopsy.Blueprint, op: Autopsy.Op): Autopsy.Blueprint?
			return Blueprint.refit(b :: any, ctx, op) :: any
		end,
	}
end

local function pack(b: Body): { [string]: any }
	return {
		blocks = b.blocks,
		wounds = b.wounds,
		report = Autopsy.report(b.blocks, b.wounds, kindOf),
		pilot = b.pilot,
		name = b.name,
		shot = b.shot,
	}
end

-- Adds the whole story to a results payload and remembers what may be done about it.
function Story.finish(player: Player, book: Book, res: { [string]: any }, rental: boolean, before: number, now: number)
	local prof = Data.get(player)
	if prof == nil then
		return
	end
	local offer: { op: Autopsy.Op?, rival: Foe? } = {}
	offers[player] = offer
	local life = book.life
	if life then
		local own = pack(life)
		res.own = own
		local r = own.report :: Autopsy.Report
		local last = prof.lastCut
		if last.zone ~= "" and r.total > 0 then
			local p = Autopsy.part(r, last.zone)
			if p then
				res.versus = { zone = last.zone, label = p.label, was = last.share, now = p.share, fixed = last.fixed }
			end
		end
		local w = Autopsy.part(r, r.worst)
		if w then
			prof.lastCut = { zone = w.zone, share = w.share, fixed = false }
		end
	end
	if res.won and book.wreck then
		res.foe = pack(book.wreck)
	end
	-- The repair, only for a machine that is really yours.
	if not rental then
		local bp = Session.activeBlueprint(player)
		local rules = rulesFor(player, now, bp)
		if rules then
			local fix: Autopsy.Refit? = nil
			local r = if life then Autopsy.report(life.blocks, life.wounds, kindOf) else nil
			local drop = res.drop
			if drop and drop.kind == "mutation" and drop.block and drop.mut then
				fix = Autopsy.fit(bp, drop.block, drop.mut, if r then r.worst else nil, rules)
			end
			if fix == nil and life and r then
				fix = Autopsy.suggest(bp, r, life.wounds, rules)
			end
			if fix then
				offer.op = fix.op
				local d = Defs.get(fix.op.id)
				res.refit = {
					kind = fix.kind,
					zone = fix.zone,
					label = Autopsy.label(fix.zone),
					op = fix.op,
					part = if d then d.name else fix.op.id,
					before = fix.before,
					after = fix.after,
				}
			end
		end
	end
	if res.kind == "match" then
		local mark, best = Autopsy.mark(prof.best, before, tonumber(res.kills) or 0, book.limb)
		prof.best = best
		res.mark = mark
		local name = book.rival
		local d = if name then book.duels[name] else nil
		if d then
			local list, rival = Autopsy.score(prof.rivals, {
				pilot = d.foe.pilot,
				name = d.foe.bp.name,
				code = Blueprint.encode(d.foe.bp),
				diff = d.foe.diff,
				you = 0,
				them = 0,
			}, d.you, d.them, KEEP)
			prof.rivals = list
			offer.rival = d.foe
			res.rival = { pilot = rival.pilot, name = rival.name, you = rival.you, them = rival.them }
		end
	end
	Data.markDirty(player)
end

-- One tap on the results screen: the part goes in through the same rules as the garage.
function Story.refit(player: Player, now: number)
	local offer = offers[player]
	local op = offer and offer.op
	local prof = Data.get(player)
	if op == nil or prof == nil then
		return
	end
	offer.op = nil
	local bp = Session.activeBlueprint(player)
	local rules = rulesFor(player, now, bp)
	local out = if rules then rules.apply(bp :: any, op) else nil
	if out then
		Session.saveActive(player, out :: any)
		prof.lastCut.fixed = true
		Data.markDirty(player)
		Progression.sync(player, now)
		Net.sync(player, "refit", { ok = true, blocks = out.blocks })
	else
		Net.sync(player, "refit", { ok = false })
	end
end

function Story.rival(player: Player): Foe?
	local offer = offers[player]
	return if offer then offer.rival else nil
end

function Story.forget(player: Player)
	offers[player] = nil
end

local _ = Config
return Story
