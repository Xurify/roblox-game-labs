--!strict
--[[ Dash: what sits where on the control panel, and from where one looks at it. Pure numbers in the plane of the board: x to the
right, y up, from its middle (BusPlan.PANEL), in studs. The drawing, the finger and the tests read the same table.

  Dash.SWITCHES -> { { id, job, x, y } }   job = what the server is asked, nil = a cover for something that comes later
  Dash.view(wide, high, side?) -> View     where the leaning camera stands, for a screen of so many pixels. It looks straight at
                                           the board, so every switch has the same size. side = pixels the board is moved to the
                                           right, away from the thumbs of a driver
  Dash.rect(view, switch) -> x0, y0, x1, y1    pixels, y down
  Dash.top(view) -> pixels                     upper edge of the board: above it is the road
  Dash.hit(x, y) -> switch?                    which one lies under this point of the board
  Dash.beside(id, dx, dy) -> id                the next one for a stick or the arrow keys ]]
local Dash = {}

export type Switch = { id: string, job: string?, x: number, y: number }
export type View = { wide: number, high: number, scale: number, away: number, up: number, right: number, fov: number }

Dash.CELL = 0.42 -- from one switch to the next. The whole cell counts as the switch: no dead gaps for a finger
Dash.CAP = 0.387 -- as big as it is drawn: 56 pixels on the smallest phone, too
Dash.WIDE, Dash.HIGH = 1.82, 1.68 -- the board
Dash.LAMP_Y = 0.67
Dash.LAMP_X = { -0.42, 0, 0.42, 0.69 } -- the fourth one only with the part "fuse4"
Dash.FOV = 55
Dash.FINGER = 56 -- pixels: no target for a thumb is smaller

local ORDER: { { any } } = {
	{ "A", "row:1" },
	{ "B", "row:2" },
	{ "C", "row:3" },
	{ "D", "row:4" },
	{ "E", "row:5" },
	{ "windows", "shut" },
	{ "lock", "lock" },
	{ "red", "red" },
	-- room for headlights, wipers, door lock and radio
	{ "later1" },
	{ "later2" },
	{ "later3" },
	{ "later4" },
}
Dash.SWITCHES = {} :: { Switch }
Dash.BY = {} :: { [string]: Switch }
for i, o in ORDER do
	local col, line = (i - 1) % 4, (i - 1) // 4
	local s: Switch = { id = o[1], job = o[2], x = (col - 1.5) * Dash.CELL, y = 0.27 - line * Dash.CELL }
	Dash.SWITCHES[i] = s
	Dash.BY[s.id] = s
end

function Dash.view(wide: number, high: number, side: number?): View
	-- a small screen gives the board two thirds of its height, a big one less and more of the road
	local share = math.clamp(244 / high, 0.56, 0.68)
	local seen = math.max(Dash.HIGH / share, Dash.WIDE / 0.92 * high / wide) -- studs from the lower to the upper edge
	local scale = high / seen
	return {
		wide = wide,
		high = high,
		scale = scale,
		away = seen / 2 / math.tan(math.rad(Dash.FOV) / 2),
		up = seen / 2 - Dash.HIGH / 2 - 0.02 * seen,
		right = -(side or 0) / scale,
		fov = Dash.FOV,
	}
end
function Dash.rect(v: View, s: Switch, size: number?): (number, number, number, number)
	local half = (size or Dash.CELL) / 2
	local x, y = v.wide / 2 + (s.x - v.right) * v.scale, v.high / 2 - (s.y - v.up) * v.scale
	return x - half * v.scale, y - half * v.scale, x + half * v.scale, y + half * v.scale
end
function Dash.top(v: View): number
	return v.high / 2 - (Dash.HIGH / 2 - v.up) * v.scale
end

function Dash.hit(x: number, y: number): Switch?
	for _, s in Dash.SWITCHES do
		if math.abs(x - s.x) <= Dash.CELL / 2 and math.abs(y - s.y) <= Dash.CELL / 2 then
			return s
		end
	end
	return nil
end
function Dash.beside(id: string, dx: number, dy: number): string
	local from = Dash.BY[id] or Dash.SWITCHES[1]
	local to = Dash.hit(from.x + dx * Dash.CELL, from.y + dy * Dash.CELL)
	return if to and to.job then to.id else from.id
end

return Dash
