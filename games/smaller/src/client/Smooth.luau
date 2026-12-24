--!strict
-- Shows what the server sends 15 times a second as one even movement, a tenth of a second late.
local Smooth = {}
Smooth.__index = Smooth
type Shot = { t: number, v: { number } }
export type Smooth = typeof(setmetatable({} :: { shots: { Shot }, turns: { [number]: boolean } }, Smooth))

-- turns = which of the numbers are angles
function Smooth.new(turns: { number }): Smooth
	local set = {}
	for _, i in turns do
		set[i] = true
	end
	return setmetatable({ shots = {}, turns = set }, Smooth)
end
function Smooth.push(self: Smooth, t: number, v: { number })
	local n = #self.shots
	if n > 0 and t <= self.shots[n].t then
		if t < self.shots[n].t - 1 then
			table.clear(self.shots) -- a new evening
		else
			return -- came too late
		end
	end
	table.insert(self.shots, { t = t, v = v })
	if #self.shots > 8 then
		table.remove(self.shots, 1)
	end
end
function Smooth.at(self: Smooth, t: number): { number }?
	local s = self.shots
	local n = #s
	if n == 0 then
		return nil
	end
	if n == 1 or t <= s[1].t then
		return s[1].v
	end
	local i = n - 1
	while i > 1 and s[i].t > t do
		i -= 1
	end
	local a, b = s[i], s[i + 1]
	local u = math.clamp((t - a.t) / (b.t - a.t), 0, 1.6)
	-- somebody was put somewhere else: no gliding through the room
	local far = math.abs(b.v[1] - a.v[1]) + math.abs(b.v[3] - a.v[3]) > 40
	local out: { number } = {}
	for k, y in b.v do
		local x = a.v[k]
		if far or u >= 1.6 then
			out[k] = y
		elseif self.turns[k] then
			out[k] = x + ((y - x + math.pi) % (2 * math.pi) - math.pi) * u
		else
			out[k] = x + (y - x) * u
		end
	end
	return out
end
return Smooth
