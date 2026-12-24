--!strict
--[[ What server and client say to each other. Positions are house studs (see Sim/House); World turns them into the world.

THE SECRET: before the round is over a client never gets where the other family is. It gets only what they move:
their burning lanterns, the things they carry or throw, doors, footprints, creaking boards. Server/Game.luau is the only
place that sends anything, Sim/Post decides what, and tests/secret.spec.luau reads every message of a whole round.

Remotes (folder Remotes in ReplicatedStorage): Ask (client to server), Tell (server to client), Pose and Flow (unreliable).

Ask(topic, ...)
  "play"            start, or join the round that runs (you take the place of a bot)
  "use", thing      E at a thing. Carrying something: throws it
  "bump", door      walked into a shut door
  "lantern", on
  "test", what, value (Studio only)
Pose(cell, x, z, yaw, pitch)                 20 times a second, cell = index in House.list

Tell(topic, data)
  "hello"   { profile, tester }
  "round"   { you: id, family: 1 | 2, people: { Relative } (own family only), things: { [id]: boolean }, extras: { string },
              ends: server time, best, rounds, level, a, b, start = { cell, x, z, yaw } }
  "thing"   { thing, on, pulse, family, by: id? (only for your own family) }
  "lift" "throw" { thing, family, by? }   "land" { thing }   "rest" { thing, x, y, z, yaw }
  "fright"  to the victim: { you = true, thing, strength, strong, nerve, fell }
            to whoever did it: { gave = true, thing, strength, strong, why, fell }
            to everybody, only for strong ones: "score" { a, b, family }  (a = frights given by family 1)
  "missed"  { thing }                       nobody of them saw what you did
  "fell"    { light = n } or { by = id }   a lantern falls and goes out
  "creak" { board, family } "print" { x, z, yaw, left, family } "breath" { window, family }
  "ring"    { family }                      somebody of that family walked through the door with the bell
  "relative" { id, nerve?, out?: boolean, lantern?: boolean }
  "gone"    { light = n, back: boolean }    one of the others ran out of the house or came back
  "place"   { cell, x, z, yaw }             you are put somewhere (outside, back in the hall)
  "over"    { winner, why, a, b, people: { Shown } (all, with places), clip?, best, record: boolean, mark, unlocked?, profile }
Flow(data)  12 times a second: { t, own = { ... relatives }, lights = { ... of the others }, things = { ... } } see Server/Game
]]
export type Relative = { id: number, name: string, bot: boolean, family: number, nerve: number }
export type Shown = {
	id: number,
	name: string,
	bot: boolean,
	family: number,
	x: number,
	y: number,
	z: number,
	yaw: number,
	cell: string,
	given: number,
	best: number,
	out: boolean,
}
return {}
