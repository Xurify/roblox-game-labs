--!strict
-- What server and client say to each other. Times are seconds of the evening (Round.t) unless noted.
--   Ask (client -> server, sure):  "ready"  "act", verb, arg  "hop"  "bump"  "keep", prep id or ""  "again"  "tester", what, arg
--   Move (client -> server, quick): x, y, z, vx, vz, yaw, flags (1 = in the wagon, 2 = in the air, 4 = climbing)
--   Tell (server -> client, sure): Hello, and { kind = ... } events from Round.out ("left" when somebody has gone),
--     "result", "townnow"
--   State (server -> client, 15 a second, quick): Snap
export type Hello = {
	kind: string, -- "hello"
	seed: number,
	t: number,
	close: number,
	players: {
		{
			id: number,
			name: string,
			born: number,
			late: number,
			first: number?,
			x: number,
			z: number,
			drunk: boolean,
			town: boolean,
			inHand: number?,
		}
	},
	items: { { uid: number, what: string, state: string, x: number, y: number, z: number, size: number, by: number? } },
	tools: { [string]: { x: number, y: number, z: number, by: number?, used: boolean } },
	done: { string },
	kept: { string },
	gone: string?, -- the tool that is not there tonight
	bulbs: { number },
	vacStart: number,
	town: Town, -- your own town
}
export type Town = { things: { [string]: number }, count: number, bulbs: number, rounds: number, kept: string? }
export type Snap = {
	seed: number, -- of the evening it belongs to: these messages may come late or out of order
	t: number,
	cat: { number }, -- x, y, z, yaw, number of the state, notice, seconds left, where it leaps to x, z
	target: number,
	train: { number }, -- s, v, wait, goal or -1
	people: { { number } }, -- id, x, y, z, yaw, h, flags
	flap: boolean,
}
export type Result = {
	kind: string, -- "result"
	got: string?, -- what you brought
	count: number, -- things in the town now
	bulbs: number, -- lit by you this evening
	did: { string }, -- what you prepared and is worth keeping
	kept: string?,
	lost: string?, -- the thing that did not make it
	far: number, -- and how many centimetres it was from the door
	next: string?, -- something new on the shelf next time
	seconds: number,
}

return {
	CatStates = { "sleep", "wake", "walk", "sit", "run", "crouch", "leap", "land", "carry", "nap", "purr" },
	Rate = 15,
}
