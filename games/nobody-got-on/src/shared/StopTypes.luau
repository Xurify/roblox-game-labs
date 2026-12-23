--!strict
--[[ What a stop is made of. The words are explained in docs/stop-interface.md, with a small complete example.
A stop named <Id> is three files, found by their name alone, there is no list to add them to:
  src/shared/Sim/Stops/<Id>.luau   the pure rule  -> Rule
  src/server/Stops/<Id>.luau       small, decides -> { new = (Host, plan) -> ServerPart }
  src/client/Stops/<Id>.luau       what you see   -> { new = (Kit, plan) -> ClientPart } ]]

-- what the night asks for. hard: 0 = first time ever .. 1 = as hard as it gets. most: so many passengers may come, 1 to 3
export type Order = { seed: number, players: number, hard: number, most: number }

export type Rule = {
	id: string,
	number: number, -- its place on the line map, docs/stops.md
	leg: "sea" | "paper" | "wires" | "town", -- the road that leads here
	seconds: number, -- the bus leaves after this long. 45 to 90
	ownGround: boolean?, -- true: the client part builds the ground itself. Otherwise there is a flat floor at y = -1.5
	plan: (Order) -> any, -- the same order gives the same plan, on the server, on every computer and in tests
}

export type Guest = { kind: string, seed: number, version: number } -- one passenger, as Folk.new wants it

export type Host = {
	order: Order,
	guests: { Guest }, -- order.most passengers who could come along. You decide how many of them really come, and when
	bring: (i: number, from: Vector3) -> boolean, -- guest i comes along: walks from there to the door and sits down
	brought: () -> number,
	done: () -> (), -- nothing more to fetch here. The bus may leave as soon as everybody is in
	now: () -> number, -- seconds since the door opened. kit.now() is the same clock
	left: () -> number, -- seconds until the bus leaves
	tell: (what: string, data: any, to: Player?) -> (), -- arrives at hear(what, data) of the client part
	people: () -> { Player },
	at: (Player) -> Vector3?, -- where their feet are, as the server knows it
	near: (Player, Vector3, range: number) -> boolean, -- allows for a slow connection
	inBus: (Player) -> boolean,
	move: (Player, CFrame) -> (), -- puts somebody somewhere, feet at the CFrame
}

export type ServerPart = {
	ask: ((Player, what: string, data: any) -> ())?, -- kit.ask(what, data) of a client. Check everything
	step: ((dt: number) -> ())?,
	gone: ((Player) -> ())?, -- somebody left the game
	state: (() -> any)?, -- for somebody who joins in the middle: arrives as hear("state", data)
	over: (() -> ())?, -- the bus leaves now. Last chance to host.bring
}

export type Usable = { on: (boolean) -> (), move: (Vector3) -> (), remove: () -> () }
export type Figure = any -- src/client/Folk

export type Kit = {
	place: Model, -- everything you build goes in here, where it stands when the bus is there. Moved and cleared for you
	order: Order,
	guests: { Guest },
	me: Player,
	now: () -> number,
	left: () -> number,
	ask: (what: string, data: any?) -> (),
	-- figure of guest i, sitting there. After host.bring(i) the game walks this same figure to its seat; do not touch it then
	figure: (i: number, at: CFrame) -> Figure,
	-- how fast guest i walks, studs a second. nil = its own pace, which is slow (4 to 6)
	pace: (i: number, studs: number?) -> (),
	-- something you can do with E, X or a tap when you stand near and look at it. icon: a picture name of Hud.icon
	use: (at: Vector3, range: number, icon: string, act: () -> ()) -> Usable,
	light: (goal: { [string]: any }?, seconds: number) -> (), -- Lighting properties while the stop is here. nil = as before
	sound: (name: string, at: Vector3?, volume: number?) -> (), -- does nothing when there is no such sound yet
	view: (which: "first" | "third") -> (), -- first is normal. Goes back by itself when you are in the bus
	hold: (boolean) -> (), -- true: you stand still, but can look around
}

export type ClientPart = {
	hear: ((what: string, data: any) -> ())?,
	arrived: (() -> ())?, -- the door is open
	leaving: (() -> ())?, -- the door is shut, the place starts to move away
	step: ((dt: number) -> ())?, -- every frame from the start of new() until it is out of sight
	destroy: (() -> ())?, -- only for things outside kit.place (connections, sounds, camera)
}

return {}
