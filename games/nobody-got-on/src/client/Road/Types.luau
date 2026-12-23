--!strict
-- Types: what a landscape has to bring. See Sea.luau for a whole one.
local Heaven = require(script.Parent.Heaven)
local Look = require(script.Parent.Look)

export type Item = {
	part: BasePart,
	template: MeshPart,
	base: CFrame, -- on the map, without the centre of the mesh
	map: CFrame,
	offset: CFrame,
	s: number,
	slot: number, -- s of its slot, and its place seen from there
	at: CFrame,
	move: ((ahead: number, time: number) -> CFrame)?, -- things that turn or stand up
	lamp: Vector3?, -- a light hangs here
	lampColor: Color3?,
}
export type Options = {
	ground: boolean?, -- stays even where the stop stands
	wide: number?, -- radius, to keep it off the stop
	move: ((ahead: number, time: number) -> CFrame)?,
	lamp: Vector3?,
	lampColor: Color3?,
}
export type Context = {
	s: number, -- place of this slot along the road
	i: number,
	rng: Random,
	put: (template: MeshPart?, at: CFrame, scale: number?, tint: Color3?, o: Options?) -> Item?,
	pose: (s: number) -> CFrame,
}
export type Layer = { every: number, ahead: number, behind: number, slot: (ctx: Context) -> () }
export type Weather = { kind: ("none" | "rain" | "mist" | "dust")?, color: Color3?, rate: number? }
export type Moment = {
	at: number, -- where in the leg, 0 to 1
	before: number, -- studs before and after that place in which it is there
	after: number,
	build: () -> any, -- { model, ... }
	-- p 0..1, at = the place on the road beside which it happens, past = studs since we passed it
	step: (big: any, p: number, at: CFrame, time: number, dt: number, past: number) -> (),
}
export type Land = {
	name: string,
	sky: Heaven.Look,
	light: Look.Light,
	moon: { dir: Vector3, size: number, water: boolean? },
	layers: { Layer },
	load: () -> (),
	statics: ((
		parent: Instance
	) -> { folder: Folder, step: (frame: CFrame, d: number, dt: number, time: number) -> () })?,
	weather: Weather?,
	moment: Moment?,
	road: { { any } }, -- cross-section of the road, for the fork
	post: Color3, -- colour of the wood of the signs
	deep: number?, -- the fork mesh reaches down to here
}

local Types = {}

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
