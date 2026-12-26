--!strict
-- Types: what a landscape has to bring. See Sea.luau for a whole one.
local Heaven = require(script.Parent.Heaven)
local Look = require(script.Parent.Look)
local Path = require(script.Parent.Path)

-- from: comes on when so much of the light is gone (0 to 1). near: only when the bus is so close (studs), one after the other
-- by: says itself how much of it is on
export type Glow = { from: number, near: number?, by: ((ahead: number, time: number) -> number)? }

export type Item = {
	bank: number?, -- see Options
	part: BasePart,
	template: MeshPart,
	base: CFrame, -- on the map, without the centre of the mesh
	map: CFrame,
	offset: CFrame,
	s: number,
	slot: number, -- s of its slot, and its place seen from there
	at: CFrame,
	ground: boolean,
	far: boolean,
	layer: number, -- which layer of the landscape put it there
	behind: number, -- studs behind the bus where it is taken away
	move: ((ahead: number, time: number) -> CFrame)?, -- things that turn or stand up
	lamp: Vector3?, -- a light hangs here
	lampColor: Color3?,
	axis: boolean,
	slope: boolean?,
	fixed: boolean, -- does not go along when the road bends anew
	glow: Glow?,
	shown: number, -- 0 to 1, how much of a glow is on
}
export type Options = {
	ground: boolean?, -- lies along the road, also uphill, and stays even where the stop stands. Everything else stands upright
	bank: number?, -- half its length: ground beside the road that a place with a lake takes away
	axis: boolean?, -- belongs to the valley and the far hills: placed beside the straight line the road winds about, at height 0
	glow: Glow?,
	slope: boolean?, -- a wall or a fence: it goes uphill with the road, but a stop pushes it aside like everything else
	map: CFrame?, -- lies there on the map, wherever the road goes: fields
	along: number?, -- so many studs further along the road than its slot
	wide: number?, -- radius, to keep it off the stop
	move: ((ahead: number, time: number) -> CFrame)?,
	lamp: Vector3?,
	lampColor: Color3?,
}
export type Context = {
	s: number, -- place of this slot along the road
	i: number,
	near: number, -- studs past the place of the big quiet thing (below 0: before it); far away if this leg has none
	rng: Random,
	put: (template: MeshPart?, at: CFrame, scale: (number | Vector3)?, tint: Color3?, o: Options?) -> Item?,
	pose: (s: number) -> CFrame,
	calm: boolean, -- the road is straight here
	seed: number,
	path: Path.Path,
}
-- far: so far out that it also stands behind a fork, where the road itself is not known yet
export type Layer = { every: number, ahead: number, behind: number, far: boolean?, slot: (ctx: Context) -> () }
export type Weather = { kind: ("none" | "rain" | "mist" | "dust" | "milk")?, color: Color3?, rate: number? }
export type Moment = {
	at: number, -- where in the leg, 0 to 1
	axis: boolean?, -- stands beside the straight line, not beside the winding road
	before: number, -- studs before and after that place in which it is there
	after: number,
	build: () -> any, -- { model, ... }
	-- p 0..1, at = the place on the road beside which it happens, past = studs since we passed it
	step: (big: any, p: number, at: CFrame, time: number, dt: number, past: number) -> (),
}
export type Land = {
	name: string,
	sky: Heaven.Look,
	dark: Heaven.Look?, -- its sky when the storm is here
	light: Look.Light,
	late: { after: { [string]: boolean }, sky: Heaven.Look, light: Look.Light }?, -- how it is when you come from one of these
	day: { sky: Heaven.Look, light: Look.Light }?, -- how it is on the quiet trip, when the sun is out
	style: ((before: string) -> Path.Style)?, -- how its road bends and climbs
	lampLight: number?, -- strength of the three real lights that hop along the lamps
	rain: Color3?, -- it rains when the storm has come
	moon: { dir: Vector3, size: number, water: boolean? },
	layers: { Layer },
	load: () -> (),
	loadMore: (() -> ())?, -- optional background detail pass run after the title is visible
	statics: ((
		parent: Instance
	) -> { folder: Folder, step: (frame: CFrame, d: number, dt: number, time: number, axis: CFrame) -> () })?,
	weather: Weather?,
	each: ((road: any, scene: any, d: number, dt: number) -> ())?, -- once a frame, after everything has moved
	moment: Moment?,
	road: { { any } }, -- cross-section of the road, for the fork
	dress: (() -> Content?)?, -- a repeating picture for it
	post: Color3, -- colour of the wood of the signs
	bump: ((n: number) -> Model)?, -- a bump for Road.setBumps, both wheel tracks, its middle at the pivot
	deep: number?, -- the fork mesh reaches down to here
}

local Types = {
	-- Neon in our light burns far brighter than its colour: this brown is a warm yellow lamp, 255,190,104 would be lemon white.
	AMBER = Color3.fromRGB(150, 111, 72),
	-- SKY: where whole streets hang in the air, by the seed of the leg. Road.plan fills it in from the shared rules
	streets = {} :: { [number]: { any } },
	stops = {} :: { [number]: string }, -- and what kind of stop is at the end of that leg
}

-- Runs all jobs side by side and waits for the last one.
function Types.all(jobs: { () -> () })
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Road] " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
end

return Types
