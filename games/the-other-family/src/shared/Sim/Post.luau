--!strict
--[[ Turns what happened in a round into messages: who may know what. No Roblox globals, so the tests can read every message
of a whole round (tests/secret.spec.luau) and prove that nobody learns where the other family is.

  Post.start(r, me) -> data of "round"
  Post.events(r, events, seats, send)       send(seat, topic, data); seats = the real players
  Post.flow(r, seat) -> data of Flow
  Post.over(r, me) -> data of "over" ]]
local Config = require("../Config")
local Contract = require("../Contract")
local House = require("./House")
local Round = require("./Round")

type Round = Round.Round
type Person = Round.Person
export type Seat = { id: number, family: number } -- person id
export type Send = (Seat, string, any) -> ()

local Post = {}

local index: { [string]: number } = {}
for i, c in House.list do
	index[c.id] = i
end
Post.index = index

local function round(v: number, n: number): number
	return math.floor(v * n + 0.5) / n
end

function Post.start(r: Round, me: number): any
	local p = r.people[me]
	local own: { Contract.Relative } = {}
	for _, q in r.people do
		if q.family == p.family then
			table.insert(own, { id = q.id, name = q.name, bot = q.bot, family = q.family, nerve = q.nerve })
		end
	end
	local things, moved = {}, {}
	for _, id in r.order do
		local s, t = r.things[id], House.thing[id]
		things[id] = s.on
		if t.kind == "carry" and not s.held then
			moved[id] = { s.x, House.floor(s.cell, s.x) + s.h, s.z, s.yaw }
		end
	end
	return {
		you = me,
		family = p.family,
		people = own,
		things = things,
		moved = moved,
		left = r.seconds - r.t,
		a = r.score[1],
		b = r.score[2],
		start = { cell = p.cell, x = p.x, z = p.z, yaw = p.yaw },
	}
end

-- could somebody in this cell notice something small in that one? Two openings away is the farthest anybody can look.
local function near(me: Person, cell: string, most: number): boolean
	return (House.steps[me.cell][cell] or 9) <= most
end

function Post.flow(r: Round, seat: Seat): any
	local own, lights, things = {}, {}, {}
	local me = r.people[seat.id]
	for _, q in r.people do
		if q.out then
			if q.family == seat.family and q.id ~= seat.id then
				table.insert(own, { q.id, round(q.x, 20), 0, round(q.z, 20), round(q.yaw, 50), 0, 0, 0 })
			end
		elseif q.family == seat.family then
			if q.id ~= seat.id then
				table.insert(own, {
					q.id,
					round(q.x, 20),
					round(House.floor(q.cell, q.x), 20),
					round(q.z, 20),
					round(q.yaw, 50),
					round(q.speed, 5),
					if q.lantern then 1 else 0,
					round(q.pitch, 50),
				})
			end
		elseif q.lantern and near(me, q.cell, 2) then
			-- only the lantern itself, where the hand holds it, and only if it can be in sight
			local fx, fz = -math.sin(q.yaw), -math.cos(q.yaw)
			table.insert(lights, {
				q.id,
				round(q.x + fx * 1.2 - fz * 0.7, 20),
				round(House.floor(q.cell, q.x) + 3.3, 20),
				round(q.z + fz * 1.2 + fx * 0.7, 20),
				round(q.yaw, 50),
				round(q.pitch, 50),
			})
		end
	end
	for _, id in r.order do
		local s = r.things[id]
		if s.held or s.moving then
			table.insert(things, {
				id,
				round(s.x, 20),
				round(House.floor(s.cell, s.x) + s.h, 20),
				round(s.z, 20),
				round(s.yaw, 50),
				if s.held == seat.id then 1 else 0,
			})
		end
	end
	return { t = r.t, own = own, lights = lights, things = things }
end

function Post.events(r: Round, events: { Round.Event }, seats: { Seat }, send: Send)
	for _, e in events do
		local k = e.k
		for _, seat in seats do
			local ours = e.family == seat.family
			if k == "thing" then
				send(seat, "thing", {
					thing = e.thing,
					on = e.on,
					pulse = e.pulse,
					family = e.family,
					by = if ours then e.by else nil,
				})
			elseif k == "lift" or k == "throw" then
				send(seat, k, { thing = e.thing, family = e.family, by = if ours then e.by else nil })
			elseif k == "land" then
				send(seat, "land", { thing = e.thing })
			elseif k == "rest" then
				send(seat, "rest", {
					thing = e.thing,
					x = e.x,
					y = House.floor(e.cell, e.x) + e.h,
					z = e.z,
					yaw = e.yaw,
				})
			elseif k == "fright" then
				if e.victim == seat.id then
					send(seat, "fright", {
						you = true,
						thing = e.thing,
						strength = e.strength,
						strong = e.strong,
						nerve = e.nerve,
						fell = e.fell,
					})
				elseif e.by == seat.id then
					send(seat, "fright", {
						gave = true,
						thing = e.thing,
						strength = e.strength,
						strong = e.strong,
						why = e.why,
						fell = e.fell,
					})
				end
				local v = r.people[e.victim]
				if v.family == seat.family and v.id ~= seat.id and e.strong then
					send(seat, "relative", { id = v.id, nerve = e.nerve, lantern = false, jump = true })
				end
				if e.fell then
					if v.family == seat.family then
						send(seat, "fell", { by = v.id })
					else
						send(seat, "fell", { light = v.id })
					end
				end
				if e.strong then
					send(seat, "score", { a = r.score[1], b = r.score[2], family = e.family })
				end
			elseif k == "missed" then
				if e.by == seat.id then
					send(seat, "missed", { thing = e.thing })
				end
			elseif k == "creak" then
				if ours or near(r.people[seat.id], House.boards[e.board].cell, 1) then
					send(seat, "creak", { board = e.board, family = e.family })
				end
			elseif k == "ring" then
				if ours or near(r.people[seat.id], House.thing.bell.cell, 2) then
					send(seat, "ring", { family = e.family })
				end
			elseif k == "print" then
				send(seat, "print", { x = e.x, z = e.z, yaw = e.yaw, left = e.left, family = e.family })
			elseif k == "breath" then
				send(seat, "breath", { window = e.window, family = e.family })
			elseif k == "out" or k == "back" then
				if ours then
					local p = r.people[e.id]
					send(seat, "relative", { id = e.id, nerve = Config.Nerve, out = k == "out" })
					if e.id == seat.id then
						send(seat, "place", {
							cell = p.cell,
							x = p.x,
							z = p.z,
							yaw = p.yaw,
							out = k == "out",
							seconds = if k == "out" then Config.Out else 0,
						})
					end
				else
					send(seat, "gone", { light = e.id, back = k == "back" })
				end
			end
		end
	end
end

-- me = the person this goes to: your own best fright is shown if you gave a strong one, or else the best of the round
function Post.over(r: Round, me: number): any
	local people: { Contract.Shown } = {}
	for i, p in r.people do
		people[i] = {
			id = p.id,
			name = p.name,
			bot = p.bot,
			family = p.family,
			x = p.x,
			y = House.floor(p.cell, p.x),
			z = p.z,
			yaw = p.yaw,
			cell = p.cell,
			given = p.given,
			best = p.best,
			out = p.out ~= nil,
		}
	end
	return {
		winner = r.winner,
		why = r.why,
		a = r.score[1],
		b = r.score[2],
		people = people,
		clip = r.clips[me] or r.clips[0],
	}
end

return Post
