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
local House = require("./Sim/House")
export type Room = House.Room
export type Door = House.Door -- style: "arch" (6 wide) or "open" (9 wide), nothing opens or shuts
export type Block = { x: number, z: number, w: number, d: number, h: number, what: string, room: number } -- solid; x, z = middle; what: bookcase, wardrobe, dresser, crates
export type Spot = { room: number, x: number, z: number }
export type Treasure = { id: number, room: number, x: number, z: number, what: string } -- ring, thimble, locket
export type Night = {
	night: number,
	seed: number,
	name: string, -- "Nell"; "" = the player themself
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
}

export type Result = {
	night: number,
	name: string,
	stars: { boolean }, -- person, treasure, goal
	goal: string,
	goalHave: number,
	goalNeed: number,
	buttons: number,
	seconds: number,
	best: boolean,
	gift: string?, -- scarf, hat, lantern, wings, hands: only the first time
	-- for the view from above: every line's own walk, and what happened on it
	routes: { { owner: number, began: number, path: { { number } } } }, -- t (since began), x, z
	events: { { t: number, what: string, x: number, z: number, pay: number? } }, -- pickup, close, crash, snap, gate, out
}

--[[ Remotes (folder Remotes in ReplicatedStorage): Ask (client to server), Tell (server to client).

Ask(topic, ...)
  "begin", night      Play. Joins the running night if there is one. nil = the next night
  "built"             the client's house stands, let me go (until then the character is anchored on the porch)
  "use", what         "trap" (set the one you hold) or "lever". The server checks distance
  "touch", owner, k   my client says doll k of that owner has reached me. Rule: Sim/Run.reached(dx, dz, yaw)
  "again"             skip the caught view
  "next" / "title" / "restart"    restart = the same night from the porch, also after "out"
  "settings", table   any of { sound = boolean, scary = 1..3, look = 0..10 (1 = normal), captions = boolean }
  "pause", on (solo only)   "paint", name (wood, china, gold, moss, lacquer)
  "test", what, value (Studio only): night n, nights n (won so far), person, treasure, trap, gate, doll (the next one comes
                      now), caught, win, jar n, gifts, forget, rejoin

Tell(topic, data)
  "hello"    { profile = Sim/Profile.Data, players, home: Vector3, night: number? (friends are in it), tester: boolean }
  "players"  { { id, name, gifts, paint, playing } }     whenever it changes: what everybody's dolls wear
  "night"    { plan: Night, origin: Vector3, how: "start" | "again" | "join", most: number, players }
  "again"    { most }                             same house, everybody back on the porch, clear lines, reset pickups
  "go"       { owner, began }                     crossed the doorstep: doll k comes in at began + 15 k. The same owner again
                                                  = that line has moved in time (tester)
  "line"     { owner, list = { { t, x, z, yaw } } } the owner's own walk as it happens, t since began (a little below 0: porch)
  "leave"    { owner, k }                         doll k is taken out quietly (limit, or its owner was caught)
  "broken"   { owner, k, x, z, by: "trap" | "crash", other: number?, pay: number, who }   other = the second doll of a crash,
                                                  who = whose trap or whose dolls: they get the pay
  "close"    { owner, k, pay, row }               only to the player who did it
  "pick"     { by, what: "person" | "treasure" | "button" | "trap", id }
  "back"     { what: "treasure" | "trap", id }    lies in its old place again (its owner was caught, friends play on)
  "drop"     { x, z }                             the person was put down here (caught with friends)
  "trap"     { id, x, z, yaw, by, snapped: boolean }
  "lever"    { by: owner, k: number }             k 0 = the player, otherwise the doll
  "gate"     { till: number }                     open until then
  "door"     { till: number }                     front door: open until then for friends who still come in. Besides that it is
                                                  open while nobody is inside, and from 1 s before to 4 s after every doll:
                                                  Sim/Run.rhythm(began, t) for any line
  "caught"   { who, owner, k, x, z, back: number } back = server time when you are on the porch again
  "porch"    { who }                              a caught friend stands on the porch again
  "buttons"  { have }                             yours
  "out"      Result, plus paint: string? (a new one), jar: number, profile (after this night)
  "pause"    { on, shift: number? }               on = false: add shift to every server time you keep (began, till, back)
]]
return {}
