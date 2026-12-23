--!strict
-- Shared with the play-test route: which scene is on, and a clock that can be stopped and stepped.
local Stage = {
	ready = false,
	scene = "",
	frozen = nil :: number?, -- seconds; nil = the clock runs
	view = nil :: { eye: Vector3, look: Vector3, fov: number, first: boolean? }?, -- another camera, for trying things out
	ask = nil :: string?, -- the scene somebody wants to see
	cost = 0, -- seconds per frame spent on the carpet
	triangles = 0,
}
return Stage
