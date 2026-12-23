--!strict
-- How big you are at every second, and what that means for walking, jumping and the camera.
-- 32 studs are one metre. A person is 50 studs, a thumb is 2.
local Size = {}

Size.Big = 50
Size.Small = 2
-- The way down: { second, height }. Slow while you prepare, fast in the middle, slow again when the floor is a world.
local KEYS: { { number } } = {
	{ 0, 50 },
	{ 28, 45 },
	{ 48, 34 },
	{ 62, 20 },
	{ 72, 9 },
	{ 82, 4.4 },
	{ 98, 2.7 },
	{ 120, 2 },
}

-- smooth and never upwards: monotone cubic through log(height)
local T: { number }, L: { number }, M: { number } = {}, {}, {}
for i, k in KEYS do
	T[i], L[i] = k[1], math.log(k[2])
end
do
	local n = #KEYS
	local d: { number } = {}
	for i = 1, n - 1 do
		d[i] = (L[i + 1] - L[i]) / (T[i + 1] - T[i])
	end
	M[1], M[n] = d[1], 0
	for i = 2, n - 1 do
		M[i] = if d[i - 1] * d[i] <= 0 then 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i])
	end
end

-- t = seconds since the evening began. late = seconds this player stays big longer than the others.
function Size.at(t: number, late: number?): number
	local n = #T
	local l = late or 0
	if l > 0 then
		-- the late one shrinks along the same curve, only the first part is stretched
		t = if t < 28 + l then t * 28 / (28 + l) else t - l
	end
	if t <= 0 then
		return Size.Big
	elseif t >= T[n] then
		return Size.Small
	end
	local i = 1
	while t > T[i + 1] do
		i += 1
	end
	local w = T[i + 1] - T[i]
	local u = (t - T[i]) / w
	local u2, u3 = u * u, u * u * u
	return math.exp(
		(2 * u3 - 3 * u2 + 1) * L[i]
			+ (u3 - 2 * u2 + u) * w * M[i]
			+ (-2 * u3 + 3 * u2) * L[i + 1]
			+ (u3 - u2) * w * M[i + 1]
	)
end

-- 0 = as big as a person, 1 = as small as a thumb
function Size.down(h: number): number
	return math.clamp(math.log(Size.Big / h) / math.log(Size.Big / Size.Small), 0, 1)
end

local function mix(h: number, big: number, small: number): number
	return big + (small - big) * Size.down(h)
end

-- studs per second. In body heights the small one is much quicker, as every small animal is.
function Size.speed(h: number): number
	return 62 * (h / Size.Big) ^ 0.462
end
function Size.jump(h: number): number
	return h * mix(h, 0.3, 1.25)
end
function Size.air(h: number): number
	return mix(h, 0.62, 0.66)
end
-- what you walk up without jumping
function Size.step(h: number): number
	return h * mix(h, 0.13, 0.32)
end
function Size.radius(h: number): number
	return h * mix(h, 0.15, 0.21)
end
-- how far a hand reaches, from the middle of the body
function Size.reach(h: number): number
	return h * mix(h, 0.62, 1.1) + 3
end
-- the camera: how far behind, how high above the feet, how far to the side
function Size.camera(h: number): (number, number, number)
	return h * mix(h, 0.85, 4.6), h * mix(h, 0.98, 1.25), h * mix(h, 0.24, 0)
end

return Size
