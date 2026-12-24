--!strict
-- The robot vacuum: always the same round through the hall. It is only a function of time, so nobody has to send it.
local Vacuum = {}

local LINE =
	{ { 288, 104 }, { 330, 102 }, { 408, 104 }, { 412, 140 }, { 392, 150 }, { 356, 142 }, { 300, 144 }, { 284, 136 } }
Vacuum.Speed = 13

local at = { 0 }
for i = 1, #LINE do
	local a, b = LINE[i], LINE[i % #LINE + 1]
	at[i + 1] = at[i] + math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2)
end
Vacuum.Round = at[#at] / Vacuum.Speed

-- start = where on its round it is at second 0, 0..1
function Vacuum.pose(t: number, start: number): { x: number, z: number, dx: number, dz: number, v: number }
	local s = ((t / Vacuum.Round + start) % 1) * at[#at]
	local i = 1
	while at[i + 1] < s do
		i += 1
	end
	local a, b = LINE[i], LINE[i % #LINE + 1]
	local d = at[i + 1] - at[i]
	local u = (s - at[i]) / d
	return {
		x = a[1] + (b[1] - a[1]) * u,
		z = a[2] + (b[2] - a[2]) * u,
		dx = (b[1] - a[1]) / d,
		dz = (b[2] - a[2]) / d,
		v = Vacuum.Speed,
	}
end

return Vacuum
