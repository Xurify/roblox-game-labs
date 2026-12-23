--!strict
-- What server and client say to each other, and what a night is made of. Both sides and all tests build on this file.
-- Studs are measured from the house's own corner. The doorstep is z = 0, the porch is z < 0, the house is z > 0.
-- Time is always workspace:GetServerTimeNow().
export type Block = { x: number, z: number, w: number, d: number, h: number, what: string } -- solid; x, z = middle
export type Spot = { room: number, x: number, z: number }
export type Treasure = { id: number, room: number, x: number, z: number, what: string } -- ring, thimble, locket
export type Night = {
	-- everything the old House type has (rooms, doors, lamps, windows, pictures, start, mood, papers ...), plus:
	night: number,
	name: string, -- "Nell"; "" = the player themself
	colour: string, -- hex of the person's yarn
	person: Spot,
	route: { { x: number, z: number } }, -- the yarn, from the doorstep to the person
	blocks: { Block }, -- tall furniture that makes the narrow pieces
	buttons: { { id: number, x: number, z: number } },
	treasures: { Treasure },
	traps: { { id: number, x: number, z: number } },
	lever: { x: number, z: number, face: number, room: number }?,
	gate: { x: number, z: number, nx: number, nz: number, width: number, room: number }?, -- room = behind it
	dark: boolean,
	most: number, -- dolls alive at once
	goal: string, -- the third star: "clean", "crash1", "gate2", "crash3", "close3"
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
	events: { { t: number, what: string, x: number, z: number } }, -- pickup, close, crash, snap, gate, out
}

--[[ Remotes (folder Remotes in ReplicatedStorage): Ask (client to server), Tell (server to client), Look (unreliable, pitch).

Ask(topic, ...)
  "begin", night      Play. Joins the running night if there is one
  "built"             the client's house stands, let me go
  "use", what         "trap" (set the one you hold) or "lever". The server checks distance
  "touch", owner, k   my client says doll k of that owner has reached me
  "again"             skip the caught view
  "next" / "title" / "restart"
  "settings", table   "pause", on (solo only)   "paint", name   "test", what, value (Studio only)

Tell(topic, data)
  "hello"    { profile, players }
  "night"    { plan: Night, origin: Vector3, how: "start" | "again" | "join", most: number }
  "again"    { }                                  same house, everybody back on the porch, clear lines, reset pickups
  "go"       { owner, began }                     crossed the doorstep: doll k comes in at began + 15 k
  "line"     { owner, list = { { t, x, z, yaw } } } the owner's own walk, sent early enough to be smooth at doll 1
  "leave"    { owner, k }                         doll k is taken out quietly (limit)
  "broken"   { owner, k, x, z, by: "trap" | "crash", other: number?, pay: number }
  "close"    { owner, k, pay, row }
  "pick"     { by, what: "person" | "treasure" | "button" | "trap", id }
  "drop"     { x, z }                             the person was put down here (caught with friends)
  "trap"     { id, x, z, yaw, by, snapped: boolean }
  "lever"    { by: owner, k: number }             k 0 = the player, otherwise the doll
  "gate"     { till: number }                     open until then
  "caught"   { who, owner, k, x, z, back: number } back = server time when you are on the porch again
  "buttons"  { have }
  "out"      Result
  "pause"    { on }
]]
return {}
