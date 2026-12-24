--!strict
--!native
-- Frost: what the cold leaves on a kid. A crust with icicles on the cap, a blue nose with a frozen drop; or a red one, for a cold.
local Mesh = require(script.Parent.Kit.Mesh)
local Shape = require(script.Parent.Shape)

local Frost = {}
local v3, cf = Vector3.new, CFrame.new
local sin, cos, pi, clamp, max = math.sin, math.cos, math.pi, math.clamp, math.max
local hex = Shape.hex

local kept: { [string]: BasePart } = {}
local function once(key: string, make: () -> BasePart?): BasePart
	local part = kept[key]
	if not part then
		part = make() :: BasePart
		kept[key] = part
	end
	return part:Clone()
end

-- tip = { at, size, drip } in the rig of a kid
function Frost.nose(rig: any, red: boolean): BasePart
	local tip = rig.tip
	local size: Vector3 = tip.size
	return once(string.format("nose%.3f%.3f%s", size.X, size.Y, tostring(red)), function()
		local b = Mesh.new()
		local at: CFrame = tip.at
		b:blob(size * 1.04, 3, at, if red then hex("E2473F") else hex("5F9FE0"))
		Shape.gloss(b, 0, at.Position, size, 0.5)
		if not red then
			local p = at.Position - v3(0, size.Y * 0.32, 0.01)
			b:tube({ p, p - v3(0, 0.07, 0), p - v3(0, 0.1 + tip.drip * 1.6, 0) }, function(t)
				return 0.026 * (1 - t) + 0.004
			end, 6, hex("DDF1FF"))
		end
		return Shape.shine(b, "Nose", 0.1)
	end)
end

-- on the cap (Dress.cap): snow on the crown, thicker on one side, a rim of icicles in front
function Frost.cap(m: number): BasePart
	return once("cap" .. m, function()
		local b = Mesh.new()
		b:blob(v3(1.3, 0.34, 1.26), 4, cf(0, 0.35, 0), hex("F4FBFF"), function(d)
			local a = math.atan2(d.Z, d.X)
			local edge = 1 + 0.05 * sin(a * 5 + 1) + 0.035 * sin(a * 9)
			return if d.Y < -0.2 then edge * 0.98 else edge * (1 + 0.05 * math.noise(d.X * 4, d.Y * 4, d.Z * 4))
		end)
		for i, p in b.p do
			-- blue in the shade, glittering white on top
			b.c[i] = hex("BFE0F5"):Lerp(hex("FFFFFF"), clamp((p.Y - 0.26) * 6, 0, 1))
		end
		for i = 0, 10 do
			local a = pi * (1.06 + 0.88 * i / 10)
			local r = 0.63
			local p = v3(cos(a) * r, 0.27, sin(a) * r * 0.9)
			local long = 0.1 + 0.13 * max(0, sin(i * 2.3 + 0.6))
			b:tube({ p + v3(0, 0.05, 0), p - v3(0, long * 0.5, 0), p - v3(0, long, 0) }, function(t)
				return 0.036 * (1 - t) + 0.004
			end, 6, hex("D6EEFC"))
		end
		for i in b.p do
			b.p[i] *= m
		end
		return Shape.shine(b, "Frost", 0.12)
	end)
end

return Frost
