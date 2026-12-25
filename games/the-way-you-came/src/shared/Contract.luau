--!strict
-- What server and client say to each other, and what a night is made of. Both sides and all tests build on this file.
-- Studs are measured from the house's own corner. The doorstep is z = 0, the porch is z < 0, the house is z > 0.
-- Time is always workspace:GetServerTimeNow().
-- CHANGES (rules builder), newest last:
-- 1. Night is one complete type (rooms, doors ... included). A room with narrow = true is filled with `blocks`, only the
--    middle is free, and no lamp stands in it. gate.door = the doorway it hangs in.
-- 2. The front door of every night stands at the same place in the world, `home` in "hello" (z = 0 there). So the porch
--    never moves; origin = home - (start.x, 0, 0) and differs from night to night.
-- 3. New words from the server: "players", "door", "back", "porch". More in "hello", "night", "again", "pause", "out".
-- 4. Times inside "line" and Result.routes are seconds since that line's `began`; everything else is server time.
-- 5. "One more": somebody is out -> "saved", "wait", then "choose". See THE PORCH below. "out" now comes at the end of the
--    night, not with the first person. Result has new fields from `lost` to `mark`.
-- 6. "crack" and "heal": where two dolls are about to break each other.
-- 7. While you turn round on the porch the night runs on by 7.5 s, then it stands still: "pause" has `over` and `porch`.
--    "knock" is new.
local House = require("./Sim/House")
export type Room = House.Room
export type Door = House.Door -- style: "arch" (6 wide) or "open" (9 wide), nothing opens or shuts
export type Block = { x: number, z: number, w: number, d: number, h: number, what: string, room: number } -- solid; x, z = middle; what: bookcase, wardrobe, dresser, crates
export type Spot = { room: number, x: number, z: number }
export type Treasure = { id: number, room: number, x: number, z: number, what: string } -- ring, thimble, locket
export type Night = {
	night: number,
	seed: number,
	name: string, -- "Leah"; "" = the player themself
	colour: string, -- hex of the person's yarn
	mood: string,
	papers: { string },
	rooms: { Room }, -- cells of 10 studs; room 1 is the entrance hall; kind "court" = open air, closed = nobody walks there
	doors: { Door },
	lamps: { House.Lamp },
	windows: { House.Window }, -- court = true: looks into a courtyard
	pictures: { House.Picture },
	start: Spot, -- on the porch, z = -8. The front door is at (start.x, 0), 7 wide
	person: Spot,
	route: { { x: number, z: number } }, -- the yarn, from the doorstep to the person
	length: number, -- studs of yarn
	blocks: { Block }, -- tall furniture that makes the narrow pieces
	buttons: { { id: number, x: number, z: number } },
	treasures: { Treasure },
	traps: { { id: number, x: number, z: number } },
	lever: { x: number, z: number, face: number, room: number }?, -- on a wall; face = where its front looks
	gate: { x: number, z: number, nx: number, nz: number, width: number, room: number, door: number }?, -- room = behind it, n points there
	dark: boolean,
	most: number, -- dolls alive at once
	goal: string, -- the third star: "clean", "break1", "gate2", "break3", "close3"
	block: Crate?, -- night 1 (Sim/Lies.arrange)
	loop: Loop?, -- nights 2 and 3
}
export type Crate = { door: number, x: number, z: number, nx: number, nz: number, little: { x: number, z: number } }
-- A room far from the house, the last of `rooms`. x, z = where you come in; you look at the exits (-z)
-- entry = the passage you come in by. from = the one in the house that looks the same; gate = the doorway it stands in,
-- nil = the front door
export type Loop = {
	kind: string,
	room: number,
	exits: { { x: number, z: number } },
	x: number,
	z: number,
	x0: number, -- the room between its walls
	x1: number,
	z0: number,
	z1: number,
	entry: Passage,
	from: Passage,
	gate: number?,
}
export type Passage = { x: number, z: number, nx: number, nz: number } -- where it begins, and which way it goes

-- Somebody to fetch on this trip (Sim/Trips)
export type Person = {
	name: string,
	colour: string, -- hex of the yarn
	pay: number, -- buttons for getting them out: 0, 10, 20, 40, 40 ...
	room: number,
	x: number,
	z: number,
	route: { { x: number, z: number } }, -- the yarn, from the doorstep to them
	length: number,
}

export type Result = {
	night: number,
	name: string,
	stars: { boolean }, -- person, treasure, goal: everything earned on any trip of this night
	goal: string,
	goalHave: number,
	goalNeed: number,
	buttons: number, -- into the jar. 0 when caught on a later trip
	lost: number, -- buttons that are gone because of that. "Caught: lose 18" said so before
	how: string, -- "stop" (you chose it), "caught" (on trip 2 or later), "home" (night 5, it was you)
	out: number, -- THE number of the night: people out
	people: { { name: string, colour: string } }, -- who, in this order
	top: number, -- the most people in one night, this one included ("Best 3")
	showTop: boolean, -- from the second finished night on. false: say nothing about a best
	newTop: boolean, -- this night is the best. Only when showTop
	mark: number, -- the next one to reach: top + 1
	seconds: number, -- night time without the choosing (with the 7.5 s of every turn on the porch)
	best: boolean, -- fastest first person of this night
	gift: string?, -- scarf, hat, lantern, wings, hands: only the first time
	-- for the view from above: every line's own walk, and what happened on it
	routes: { { owner: number, began: number, path: { { number } } } }, -- t (since began), x, z
	events: { { t: number, what: string, x: number, z: number, pay: number? } }, -- pickup, close, crash, snap, gate, out
}

--[[ Remotes (folder Remotes in ReplicatedStorage): Ask (client to server), Tell (server to client).

Ask(topic, ...)
  "begin", night      Play. Joins the running night if there is one. nil = the next night
  "built"             the client's house stands, let me go (until then the character is anchored on the porch)
  "use", what         "trap" (set the one you hold), "lever" (the server checks distance), "lift" (night 1, at the little
                      house) or "dance"
  "touch", owner, k   my client says doll k of that owner has reached me. Rule: Sim/Run.reached(dx, dz, yaw)
  "again"             skip the caught view (on trip 2 or later: "out" comes at once)
  "choose", "more" | "stop"       the two patches on the porch. Only between "choose" and "trip" / "out", once per question
  "next" / "title" / "restart"    restart = the same night from the porch, also after "out"
  "settings", table   any of { volume = 0..10, music = 0..10, scary = 1..3, look = 0..10 (1 = normal), captions = boolean }
  "pause", on (solo only)   "paint", name (wood, china, gold, moss, lacquer)
  "test", what, value (Studio only): night n, nights n (won so far), person, treasure, trap, gate, doll (the next one comes
                      now), caught, win (= out, choose), trip n (on the porch before trip n), crash (two dolls break near
                      you in 7 s), jar n, gifts, forget, rejoin

Tell(topic, data)
  "hello"    { profile = Sim/Profile.Data, players, home: Vector3, night: number? (friends are in it), tester: boolean }
  "players"  { { id, name, gifts, paint, playing } }     whenever it changes: what everybody's dolls wear
  "night"    { plan: Night, origin: Vector3, how: "start" | "again" | "join", most: number, players,
               block: boolean }   block = the crate of night 1 still stands
  "again"    { most }                             same house, everybody back on the porch, clear lines, reset pickups
  "go"       { owner, began }                     crossed the doorstep: doll k comes in at began + 15 k. The same owner again
                                                  = that line has moved in time (tester)
  "line"     { owner, list = { { t, x, z, yaw } } } the owner's own walk as it happens, t since began (a little below 0: porch)
  "leave"    { owner, k }                         doll k is taken out quietly (limit, or its owner was caught)
  "broken"   { owner, k, x, z, by: "trap" | "crash", other: number?, pay: number, who, hole: Hole? }   other = the second doll of a crash,
                                                  who = whose trap or whose dolls: they get the pay
  "close"    { owner, k, pay, row }               only to the player who did it
  "pick"     { by, what: "person" | "treasure" | "button" | "trap", id }
  "back"     { what: "treasure" | "trap", id }    lies in its old place again (its owner was caught, friends play on).
                                                  A trap also: x, z. It jumps aside when the floor breaks under it
                                                  A trap comes with x, z and by: whose hand it was in
  "drop"     { x, z }                             the person was put down here (caught with friends)
  "trap"     { id, x, z, yaw, by, snapped: boolean }
  "lever"    { by: owner, k: number }             k 0 = the player, otherwise the doll
  "dance"    { owner, t }                         the owner danced, t since began: they do it for Config.Dance seconds, and doll k
                                                  does it again k x 15 s later
  "lift"     { by }                               night 1: they lifted the little crate in the little house, and the big one goes
                                                  up. Before that nobody has a line: "go" follows at once, a few seconds back,
                                                  with walk = the way from the doorstep to where they stand
  "loop"     { who, on, x, z, yaw, right?, old?, wrong?, walk? }   nights 2 and 3. on = true: they stand in plan.loop now, at x, z, and
                                                  only the exit `right` is right for them. old = a wrong one with older prints
                                                  before it. wrong = how many wrong ones they took. on = false: they are back in
                                                  the house at x, z (or "saved" follows: they are out). Their line jumps too. walk = they walked
                                                  through a passage: their client has moved them already
  "trick"    nights 4 and later: how the room stands (Sim/Tricks), whenever it changes. Everybody who is in there gets
                                                  the same. Who is in there and through which door: "loop"
  "gate"     { till: number }                     open until then
  "door"     { till: number }                     front door: open until then for friends who still come in. Besides that it is
                                                  open while nobody is inside, and from 1 s before to 4 s after every doll:
                                                  Sim/Run.rhythm(began, t) for any line
  "caught"   { who, owner, k, x, z, back: number, last: boolean }   back = server time when you are on the porch again.
                                                  last = everybody is caught on trip 2 or later: at `back` (or after "again")
                                                  comes "out" instead of "again"
  "porch"    { who }                              a caught friend stands on the porch again
  "buttons"  { have }                             yours, with everything that is already out of the house tonight
  "out"      Result, plus paint: string? (a new one), jar: number, profile (after this night)
  "knock"    { owner, k, at }                     a doll that waited outside steps in again at `at`, 2.5 s from now: the same
                                                  knock and red lantern as for a doll that comes in for the first time (those
                                                  you work out yourself from `began`)
  "pause"    { on, at: number?, shift: number?, over: number?, porch: boolean? }
                                                  on = true: every clock stands at server time `at`. on = false: add shift to
                                                  every server time you keep (began, till, back, a crack's at); it can be below
                                                  0. over: `at` lies ahead, run the clocks there within so many seconds (or
                                                  jump). porch = true: not the pause sheet, you stand on the porch: leave the
                                                  sound on
  "crack"    { owner, k, other, x, z, at, dx, dz }   dolls k and other of this owner break each other at x, z at server time `at`,
                                                  usually 6 s from now. Then "broken" with the same k and other comes. The same
                                                  crack again = it moved a little
  "hole"     { x, z, hand, yaw, long }            (Sim/Hole) for somebody who comes in late: two dolls broke here tonight. It comes before
                                                  the lines. Everybody else gets it with "broken"
  "heal"     { owner, k, other }                  that crash will not happen: shut the crack. "again" and "out" end them all

THE PORCH, in the order it comes. Nobody can move by themselves from "wait" to "trip": the server holds the characters.
  "saved"    { by, night, name, colour, out, pay, have, stars, seconds, gift: string?, profile }
                                                  the first moment outside. The person is safe for good, the night is won and
                                                  written down. pay = buttons for this person (0 for the first), have = all
                                                  buttons that hang on tonight, gift = something new to wear. "Leah is out!"
  "wait"     { ask }                              everybody stands on the porch now, looking in, and the front door stays open.
                                                  "choose" comes at server time `ask`, 1.2 s from now. Also comes alone, without
                                                  "saved": you stepped out without the person on trip 2 or later
  "pause"    on = true, at, over = 1.2, porch = true
                                                  in these 1.2 s the night runs on by 7.5 s: dolls scurry about in there. Then
                                                  everything stands still. Always the same 7.5 s, however fast you answer. Your
                                                  dolls do it after you: each comes out, stands beside the door for 7.5 s and
                                                  goes in again. Out here they catch nobody
  "choose"   { out, have, lose, next = { name, colour, pay }, same: boolean, till: number? }
                                                  comes again when a friend joins or leaves meanwhile: only `till` is new
                                                  show "One more" (+next.pay, "Caught: lose <lose>") and "Stop". lose is 0 when
                                                  nothing is at risk. same = it is about the person you left in there. till =
                                                  with friends: until then all must have said "One more", otherwise it is a stop
  "vote"     { who, more }                        somebody has pressed. When one presses "stop", "out" follows at once
  "trip"     { trip, out, have, person: Person, traps: { { id, x, z } }, most }
                                                  "One more" it is. Lay the new yarn (person.route, person.colour), put the
                                                  person on the chair at person.x, person.z, lay the new mousetraps, let go of
                                                  the hands. The clock still stands and the front door stays open
  "pause"    on = false, shift                    the first step over the doorstep. No new "go": the same lines go on, their
                                                  next "line" holds the wait beside the door. Whoever had no walk that goes on
                                                  (a friend who was still inside) gets a "go" as always
  "door"     { till }                             and the door works by the rhythm again. It also opens for a doll of yours
                                                  that goes out and comes in again, told by "door" each time
]]
return {}
