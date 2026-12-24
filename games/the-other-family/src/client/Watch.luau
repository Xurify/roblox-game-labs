--!strict
-- What the lab's play-test routes read. Nothing in the game depends on it.
local Watch = {
	state = "loading", -- loading, title, play, out, end
	beats = {} :: { { t: number, what: string, detail: any } },
	cell = "",
	x = 0,
	z = 0,
	yaw = 0,
	pitch = 0,
	focus = nil :: string?,
	carry = nil :: string?,
	quiet = 0,
	family = 1,
	lantern = true,
	lights = {} :: { [number]: Vector3 }, -- burning lanterns of the others, house studs (x, floor height + 3.3, z)
	lightYaw = {} :: { [number]: number },
	now = false, -- one of them looks at the thing I could use
	left = 0,
	slow = 1, -- the lab turns the ways slower, because one picture takes it a second
	world = nil :: any,
	trace = nil :: { any }?, -- set to {} and Moments/Cam writes every camera pose into it
}
function Watch.beat(what: string, detail: any)
	table.insert(Watch.beats, { t = os.clock(), what = what, detail = detail })
end
return Watch
