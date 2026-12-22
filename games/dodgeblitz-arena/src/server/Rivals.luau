--!strict
-- Call them out: keeps the score of who got whom, runs each player's feud and hands the results
-- screen one true thing about the round. The rules are in Sim/Feud.
local Players = game:GetService("Players")

local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)
local Meta = require(script.Parent.Meta)

type Fighter = Ctx.Fighter
type Offer = { key: string, name: string, point: string? }

local Feud = Ctx.Sim.Feud

local Rivals = {}

local tallies: { [Player]: any } = {}
local offers: { [Player]: Offer } = {}

-- Bots are the same character every night, so their name is the key. People are keyed by account.
function Rivals.keyOf(f: Fighter): string
	return if f.player then "u" .. f.player.UserId else "b" .. f.name
end

local function fighterOf(key: string): Fighter?
	for _, f in Ctx.fighters do
		if Rivals.keyOf(f) == key then
			return f
		end
	end
	return nil
end
Rivals.fighterOf = fighterOf

-- The feud a player is in, unless the rival is a real player who is not here.
function Rivals.active(player: Player): any
	local fd = Meta.get(player).feud
	if not fd then
		return nil
	end
	if string.sub(fd.key, 1, 1) == "u" then
		local other = Players:GetPlayerByUserId(tonumber(string.sub(fd.key, 2)) or 0)
		if not other or other == player then
			return nil
		end
	end
	return fd
end

function Rivals.reset()
	table.clear(tallies)
	table.clear(offers)
end

function Rivals.forget(player: Player)
	tallies[player] = nil
	offers[player] = nil
end

local function tallyOf(player: Player): any
	local t = tallies[player]
	if not t then
		t = {}
		tallies[player] = t
	end
	return t
end

function Rivals.onKo(victim: Fighter, by: Fighter?, empty: boolean)
	if not by or by == victim then
		return
	end
	if victim.player then
		local look = victim.root.CFrame.LookVector
		local to = by.root.Position - victim.root.Position
		local side = Feud.side(look.X, look.Z, to.X, to.Z)
		Feud.gotMe(tallyOf(victim.player), Rivals.keyOf(by), by.name, side, empty)
	end
	if by.player then
		Feud.gotThem(tallyOf(by.player), Rivals.keyOf(victim), victim.name)
	end
end

-- Settles the round's point and says what the poster should show. `apart` is false when the rival
-- was on your side or sat the round out: then the score waits.
function Rivals.settle(player: Player, me: Fighter, won: boolean): any
	local p = Meta.get(player)
	local tally = tallyOf(player)
	local fd = Rivals.active(player)
	local out: any = {}
	local rival = if fd then fighterOf(fd.key) else nil
	if fd and rival and rival.inMatch and rival.team ~= me.team then
		local e = tally[fd.key]
		local point = Feud.point(e, won)
		out.point = point
		out.level = (if e then e.got else 0) == (if e then e.gave else 0)
		out.outcome = Feud.score(fd, point)
		out.feud = { name = fd.name, key = fd.key, me = fd.me, them = fd.them, id = rival.id }
		if e then
			out.truth = Feud.truth({ [fd.key] = e })
		end
		if out.outcome then
			if out.outcome == "me" then
				p.stickers[fd.name] = (p.stickers[fd.name] or 0) + 1
				p.settled = fd.key
				p.sticker = fd.name
				Net.announce(`{player.DisplayName} settled it with {fd.name}, {fd.me} to {fd.them}`)
			end
			p.feud = nil
			fd = nil
		end
	elseif fd then
		out.feud = { name = fd.name, key = fd.key, me = fd.me, them = fd.them, id = rival and rival.id }
	end
	if not out.truth then
		out.truth = Feud.truth(tally)
	end
	if fd then
		offers[player] = { key = fd.key :: string, name = fd.name :: string }
		out.next = { kind = "rematch", name = fd.name }
	else
		-- who to call out next: not the one you have just beaten
		local t = Feud.truth(tally, p.settled)
		if t.kind == "none" then
			offers[player] = nil
			out.next = { kind = "again" }
		else
			local point = if out.outcome then nil else Feud.point(tally[t.key], won)
			offers[player] = { key = t.key :: string, name = t.name :: string, point = point }
			local f = fighterOf(t.key)
			out.next = { kind = "call", name = t.name, id = f and f.id, got = t.kind == "got" }
		end
	end
	local tf = fighterOf(out.truth.key)
	out.truth.id = tf and tf.id
	return out
end

-- The big button. Starts the feud on the poster; the round that caused it is its first point.
function Rivals.callOut(player: Player)
	local o = offers[player]
	local p = Meta.get(player)
	if not o or (p.feud and p.feud.key == o.key) then
		return
	end
	local fd = Feud.new(o.key, o.name)
	if o.point then
		Feud.score(fd, o.point)
	end
	p.feud = fd
	Meta.save(player)
	Meta.sync(player)
	local other = fighterOf(o.key)
	if other and other.player and other.player ~= player then
		Net.toast(other.player, `{player.DisplayName} called you out`, "info")
	end
end

return Rivals
