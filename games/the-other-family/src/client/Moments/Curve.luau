--!strict
--[[ The way of the camera as numbers: goes through every key, never jumps and never changes its speed at once, and never
swings past a key. No Roblox in here; tests/curve.spec.luau checks it.

  local at = Curve.new({ 0, 1, 2.5 }, { {x, y, ...}, {...}, {...} }, speed at the start)     at(t) -> {x, y, ...}, {speeds} ]]
local Curve = {}

function Curve.new(times: { number }, keys: { { number } }, from: { number }?): (number) -> ({ number }, { number })
	local n, channels = #times, #keys[1]
	local slopes: { { number } } = {}
	for i = 1, n do
		local m = {}
		for c = 1, channels do
			if i == 1 then
				m[c] = if from then from[c] else 0
			elseif i == n then
				m[c] = 0
			else
				local h0, h1 = times[i] - times[i - 1], times[i + 1] - times[i]
				local d0, d1 = (keys[i][c] - keys[i - 1][c]) / h0, (keys[i + 1][c] - keys[i][c]) / h1
				if d0 * d1 <= 0 then
					m[c] = 0
				else
					local s = (d0 * h1 + d1 * h0) / (h0 + h1)
					local most = 2.6 * math.min(math.abs(d0), math.abs(d1))
					m[c] = math.clamp(s, -most, most)
				end
			end
		end
		slopes[i] = m
	end
	return function(t: number): ({ number }, { number })
		local i = 1
		while i < n - 1 and t > times[i + 1] do
			i += 1
		end
		local h = times[i + 1] - times[i]
		local u = math.clamp((t - times[i]) / h, 0, 1)
		local u2, u3 = u * u, u * u * u
		local out, speed = {}, {}
		for c = 1, channels do
			local a, b = keys[i][c], keys[i + 1][c]
			local ma, mb = slopes[i][c] * h, slopes[i + 1][c] * h
			out[c] = a * (2 * u3 - 3 * u2 + 1) + ma * (u3 - 2 * u2 + u) + b * (3 * u2 - 2 * u3) + mb * (u3 - u2)
			speed[c] = (a * (6 * u2 - 6 * u) + ma * (3 * u2 - 4 * u + 1) + b * (6 * u - 6 * u2) + mb * (3 * u2 - 2 * u))
				/ h
		end
		return out, speed
	end
end

return Curve
