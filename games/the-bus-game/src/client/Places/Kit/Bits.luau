--!strict
--!native
-- Bits: small things that hang and swing at more than one place. Each is one mesh with its hook at the origin.
local Client = script.Parent.Parent.Parent
local Mesh = require(Client.Kit.Mesh)
local Craft = require(script.Parent.Craft)
local Live = require(script.Parent.Live)

local Bits = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
type B = Mesh.Builder

-- a lantern: iron and light in one mesh of Neon would burn, so the glass is a bright colour under a dark frame
function Bits.lanternOf(size: number, glass: Color3): () -> MeshPart?
	return function()
		return Craft.piece("Lantern", "glow", function(b)
			local iron = c(44, 40, 46)
			local k = size
			b:tube({ v3(0, 0, 0), v3(0, -0.5 * k, 0) }, 0.035 * k, 4, iron)
			b:lathe(
				{ v2(0.62 * k, -0.85 * k), v2(0.52 * k, -0.7 * k), v2(0.2 * k, -0.5 * k), v2(0, -0.46 * k) },
				10,
				nil,
				iron
			)
			b:lathe(
				{ v2(0.3 * k, -1.85 * k), v2(0.46 * k, -1.5 * k), v2(0.44 * k, -0.9 * k) },
				10,
				nil,
				{ Craft.vary(glass, 0.86), glass, Craft.vary(glass, 0.9) }
			)
			for i = 0, 4 do
				local a = i / 5 * 2 * pi
				b:tube({
					v3(cos(a) * 0.32, -1.86, sin(a) * 0.32) * k,
					v3(cos(a) * 0.49, -1.5, sin(a) * 0.49) * k,
					v3(cos(a) * 0.48, -0.86, sin(a) * 0.48) * k,
				}, 0.03 * k, 4, iron)
			end
			b:lathe({ v2(0.2 * k, -2.02 * k), v2(0.4 * k, -1.95 * k), v2(0.38 * k, -1.8 * k) }, 10, nil, iron)
		end)
	end
end
Bits.lantern = Bits.lanternOf(1, c(255, 212, 134))

-- the shield of a home: hangs at the way in and shows its number to both directions of the street. Hook at the origin,
-- the faces look along +X and -X
function Bits.shield(colour: Color3, mark: (b: B, at: CFrame) -> ()): MeshPart?
	return Craft.piece("Shield", "plain", function(b)
		for _, z in { -0.85, 0.85 } do
			b:tube({ v3(0, 0, z), v3(0, -0.6, z * 0.9) }, 0.05, 4, c(52, 60, 70))
		end
		local mid = cf(0, -2, 0)
		b:lathe({ v2(1.72, -0.16), v2(1.9, -0.07), v2(1.9, 0.07), v2(1.72, 0.16) }, 30, mid * ang(0, 0, pi / 2), colour)
		for _, e in { -1, 1 } do
			b:lathe({ v2(1.6, 0.13), v2(1.56, 0.2), v2(0, 0.2) }, 30, mid * ang(0, 0, -e * pi / 2), c(253, 242, 218))
			mark(b, mid * ang(0, e * pi / 2, 0) * cf(0, 0, 0.21))
			for k = 0, 7 do
				local a = k / 8 * 2 * pi
				b:blob(Vector3.one * 0.16, 1, mid * cf(e * 0.17, sin(a) * 1.72, cos(a) * 1.72), c(236, 184, 96))
			end
		end
	end, { low = 0.94, high = 1.03, under = 0.1, grain = 0.02 })
end
-- its post with an arm that reaches to the street, and the shield on it. at = top of the post
function Bits.arm(l: Live.Live, at: CFrame)
	local p = l.pieces.Arm
	if not p then
		local made = Craft.piece("Arm", "wood", function(b)
			local wood, iron = c(255, 244, 220), c(52, 60, 70)
			b:box(v3(0.55, 11.4, 0.55), 0.1, cf(0, -5.6, 0), wood)
			b:lathe({ v2(0.46, 0), v2(0.46, 0.16), v2(0.2, 0.3), v2(0.34, 0.6), v2(0, 0.9) }, 10, cf(0, 0.05, 0), wood)
			b:tube({ v3(0, -0.5, 0), v3(0, -0.5, 3.7) }, 0.11, 6, iron)
			b:tube(Mesh.curve({ v3(0, -2.4, 0.2), v3(0, -1.5, 0.7), v3(0, -0.6, 2) }, 5), 0.08, 6, iron)
			b:blob(Vector3.one * 0.34, 1, cf(0, -0.5, 3.8), iron)
		end)
		if not made then
			return
		end
		l.pieces.Arm = made
	end
	l:set("Arm", at)
	l:hang("Shield", at * cf(0, -0.6, 2.4), { amp = 0.05, axis = v3(0, 0, 1), speed = 1.1 })
end

return Bits
