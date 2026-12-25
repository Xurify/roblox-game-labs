--!strict
--[[ Digits: a house number as carved strokes, for doors, mailboxes, signs and school bags. In the XY plane, looks along +Z.
  Digits.lines(text, high) -> { { Vector2 } }        the strokes, their middle at 0, 0
  Digits.wide(text, high) -> number                  how wide that is
  Digits.draw(b, text, at, high, colour, thick?)     round strokes, half of them sunk into what is behind ]]
local Mesh = require(script.Parent.Mesh)

local Digits = {}
local v2, v3 = Vector2.new, Vector3.new
local pi, sin, cos = math.pi, math.sin, math.cos

-- part of an oval, degrees from +X against the clock
local function arc(x: number, y: number, rx: number, ry: number, from: number, to: number): { Vector2 }
	local n = math.max(3, math.ceil(math.abs(to - from) / 26))
	local out = {}
	for i = 0, n do
		local a = (from + (to - from) * i / n) / 180 * pi
		out[i + 1] = v2(x + cos(a) * rx, y + sin(a) * ry)
	end
	return out
end
local function join(...: { Vector2 }): { Vector2 }
	local out = {}
	for _, l in { ... } do
		table.move(l, 1, #l, #out + 1, out)
	end
	return out
end
-- one unit high with the thickness of the stroke, each half a unit wide and a little more
local SHAPE: { [string]: { { Vector2 } } } = {
	["0"] = { arc(0, 0, 0.24, 0.42, 90, 450) },
	["1"] = { { v2(-0.16, 0.25), v2(0.05, 0.42), v2(0.05, -0.42) } },
	["2"] = { join(arc(0, 0.18, 0.24, 0.24, 165, -30), { v2(-0.25, -0.42), v2(0.26, -0.42) }) },
	["3"] = { arc(-0.02, 0.21, 0.22, 0.21, 150, -90), arc(-0.02, -0.21, 0.26, 0.21, 90, -150) },
	["4"] = { { v2(0.08, 0.42), v2(-0.27, -0.16), v2(0.28, -0.16) }, { v2(0.12, 0.1), v2(0.12, -0.42) } },
	["5"] = { join({ v2(0.22, 0.42), v2(-0.18, 0.42), v2(-0.21, 0.06) }, arc(-0.02, -0.15, 0.26, 0.27, 125, -145)) },
	["6"] = { join({ v2(0.14, 0.42), v2(-0.1, 0.2) }, arc(0, -0.17, 0.25, 0.25, 150, 510)) },
	["7"] = { { v2(-0.25, 0.42), v2(0.26, 0.42), v2(-0.06, -0.42) } },
	["8"] = { arc(0, 0.21, 0.21, 0.21, -90, 270), arc(0, -0.21, 0.26, 0.21, 90, 450) },
	["9"] = { join({ v2(-0.14, -0.42), v2(0.1, -0.2) }, arc(0, 0.17, 0.25, 0.25, -30, 330)) },
}
local STEP = 0.74 -- from the middle of one digit to the next

function Digits.wide(text: string, high: number): number
	return (#text - 1) * STEP * high + 0.64 * high
end
function Digits.lines(text: string, high: number): { { Vector2 } }
	local out = {}
	for i = 1, #text do
		local x = (i - (#text + 1) / 2) * STEP
		for _, stroke in SHAPE[string.sub(text, i, i)] or {} do
			local l = {}
			for k, p in stroke do
				l[k] = v2(p.X + x, p.Y) * high
			end
			table.insert(out, l)
		end
	end
	return out
end
function Digits.draw(b: Mesh.Builder, text: string, at: CFrame, high: number, colour: Color3, thick: number?)
	local r = (thick or 0.17) * high / 2
	local sides = 6
	for _, l in Digits.lines(text, high) do
		-- One flat band with a rounded back. At a corner the two directions share a ring, so nothing opens
		local rings = {}
		for i, p in l do
			local a, d = l[math.max(i - 1, 1)], l[math.min(i + 1, #l)]
			local into, out = (p - a), (d - p)
			local dir = if into.Magnitude < 1e-4
				then out.Unit
				elseif out.Magnitude < 1e-4 then into.Unit
				else (into.Unit + out.Unit).Unit
			local side = v2(-dir.Y, dir.X)
			-- a corner is wider than the stroke
			local wide = if into.Magnitude < 1e-4 or out.Magnitude < 1e-4
				then 1
				else 1 / math.max(0.6, into.Unit:Dot(dir))
			local function ring(mid: Vector2, k: number): { Vector3 }
				local row = {}
				for s = 0, sides - 1 do
					local u = s / sides * 2 * pi
					local q = mid + side * (cos(u) * r * k * wide)
					row[s + 1] = at * v3(q.X, q.Y, sin(u) * r * 0.8 * k)
				end
				return row
			end
			if i == 1 then
				table.insert(rings, ring(p - dir * r, 0.35))
				table.insert(rings, ring(p - dir * r * 0.7, 0.8))
			end
			table.insert(rings, ring(p, 1))
			if i == #l then
				table.insert(rings, ring(p + dir * r * 0.7, 0.8))
				table.insert(rings, ring(p + dir * r, 0.35))
			end
		end
		b:loft(rings, colour)
	end
end

return Digits
