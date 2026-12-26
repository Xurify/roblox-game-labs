--!strict
--!native
--[[ Same: two shapes that are alike to the last corner are baked once. No Roblox globals.
  Same.key(p, c, f, u, smooth, uv, collision) -> string     equal keys = equal shapes
Colour, material and name of the whole part do not count: the copy gets its own. ]]
local Same = {}

function Same.key(
	p: { Vector3 },
	c: { Color3 },
	f: { number },
	u: { [number]: Vector2 },
	smooth: number?,
	uv: number?,
	collision: any?
): string
	-- three sums, each number counted differently by its place, so that a swapped or moved corner changes them
	local at, tint, face, cloth = 0, 0, 0, 0
	for i, v in p do
		local k = i % 8191 + 1
		at += (v.X * 3.1 + v.Y * 7.3 + v.Z * 12.7) * k
		local col = c[i]
		tint += (col.R * 5.3 + col.G * 11.9 + col.B * 2.3) * k
	end
	for _, n in f do
		face = (face * 31 + n) % 2147483647
	end
	for i, v in u do
		cloth += (v.X * 3.7 + v.Y * 9.1) * (i % 8191 + 1)
	end
	return string.format(
		"%d %d %.5f %.5f %d %.5f %s %s %s",
		#p,
		#f,
		at,
		tint,
		face,
		cloth,
		tostring(smooth or 35),
		tostring(uv or 4),
		tostring(collision)
	)
end

return Same
