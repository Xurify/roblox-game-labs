--!strict
--!native
--[[ Own: the things that belong to the kids (Shared/Sim/Own): a kite, a swim ring, a stuffed backpack, a teddy, and their school
bag. Two meshes for each kind, whoever it belongs to: the cloth, which gets the colour of the house, and everything else. The
house number is a small round patch, one mesh for each house. Foot at the pivot, the front looks along -Z.
  Own.MAKE                    what Goods has to be able to build
  Own.pieces(name) -> { { piece, place, colour? } }?      name = "kite_fam_01". nil: not one of these ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kinds = require(ReplicatedStorage.Shared.Sim.Own)
local Town = require(ReplicatedStorage.Shared.Town)
local Digits = require(script.Parent.Parent.Kit.Digits)
local Mesh = require(script.Parent.Kit.Mesh)
local Shape = require(script.Parent.Shape)

local Own = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local hex = Shape.hex
local WHITE = Color3.new(1, 1, 1)
local CREAM, WOOD, CORD = hex("FFF3DC"), hex("C08A54"), hex("F1E6CF")

export type Piece = { name: string, at: CFrame, home: boolean?, size: number? }

-- all the way round and a little further, so that the two ends lie in each other
local function circle(r: number, y: number): { Vector3 }
	local out = {}
	for i = 0, 34 do
		local a = i / 32 * 2 * pi
		out[i + 1] = v3(cos(a) * r, y + sin(a) * r, 0)
	end
	return out
end
local function cloth(b: Mesh.Builder, name: string): BasePart?
	b:shade({ low = 0.84, high = 1.05, under = 0.2, grain = 0.06 })
	return Shape.bake(b, { smooth = 60, material = Enum.Material.Fabric, name = name, uv = 1.4 }, Shape.cloth("fur"))
end
local function rest(b: Mesh.Builder, name: string): BasePart?
	b:shade({ low = 0.86, high = 1.04, under = 0.2, grain = 0.05 })
	return Shape.bake(b, { smooth = 60, material = Enum.Material.Fabric, name = name })
end

-- against the clock, or its cloth is inside out
local KITE = { v2(0, 2.2), v2(-0.86, 1.34), v2(0, 0.06), v2(0.86, 1.34) }
local LIGHT = Color3.new(0.86, 0.86, 0.86)
Own.MAKE = {
	-- it stands on its tip and leans back a little
	own_kite = function()
		local b = Mesh.new()
		b:extrude(KITE, 0.09, 0.03, nil, WHITE)
		-- two of the four fields are a shade deeper
		b:paint(function(p, col)
			return if (p.X > 0) == (p.Y > 1.34) then col else LIGHT
		end)
		return cloth(b, "Kite")
	end,
	own_kite_rest = function()
		local b = Mesh.new()
		local edge = {}
		for i = 0, 4 do
			local p = KITE[i % 4 + 1]
			edge[i + 1] = v3(p.X, p.Y, 0)
		end
		for i = 1, 4 do
			b:tube({ edge[i], edge[i + 1] }, 0.055, 7, CREAM)
			b:blob(Vector3.one * 0.15, 1, cf(edge[i]), CREAM)
		end
		b:tube({ v3(0, 0.1, 0.075), v3(0, 2.16, 0.075) }, 0.045, 7, WOOD)
		b:tube(Mesh.curve({ v3(-0.82, 1.34, 0.08), v3(0, 1.36, 0.13), v3(0.82, 1.34, 0.08) }, 5), 0.045, 7, WOOD)
		-- the tail lies beside it, with three bows
		local tail = Mesh.curve({
			v3(0, 0.1, 0),
			v3(0.32, 0.06, -0.16),
			v3(0.72, 0.06, 0.02),
			v3(1.1, 0.06, -0.14),
			v3(1.5, 0.06, 0),
		}, 5)
		b:tube(tail, 0.03, 6, CORD)
		for _, i in { 8, 13, 18 } do
			local p = tail[math.min(i, #tail)]
			for s = -1, 1, 2 do
				b:blob(v3(0.1, 0.1, 0.24), 2, cf(p + v3(0, 0.02, s * 0.1)) * ang(0, s * 0.3, 0), CREAM)
			end
		end
		return rest(b, "KiteRest")
	end,
	-- it stands, like on the wall of a swimming pool
	own_ring = function()
		local b = Mesh.new()
		b:tube(circle(0.74, 1.06), 0.31, 14, WHITE)
		return cloth(b, "Ring")
	end,
	own_ring_rest = function()
		local b = Mesh.new()
		-- four light bands around it
		for i = 0, 3 do
			local band = {}
			for k = -3, 3 do
				local a = pi / 4 + i * pi / 2 + k * 0.075
				band[k + 4] = v3(cos(a) * 0.74, 1.06 + sin(a) * 0.74, 0)
			end
			b:tube(band, 0.325, 14, CREAM)
		end
		b:lathe(
			{ v2(0.07, 0), v2(0.07, 0.1), v2(0.05, 0.14), v2(0, 0.14) },
			10,
			cf(0.74, 1.06, -0.29) * ang(-pi / 2, 0, 0),
			CORD
		)
		return rest(b, "RingRest")
	end,
	-- far too much in it
	own_pack = function()
		local b = Mesh.new()
		b:blob(v3(1.66, 1.86, 0.96), 3, cf(0, 0.92, 0), WHITE, function(d)
			-- a stuffed box more than a ball
			local m = math.max(math.abs(d.X), math.abs(d.Y), math.abs(d.Z))
			return 1 + (1 - m) * 0.46
		end)
		b:blob(v3(1.12, 0.8, 0.36), 3, cf(0, 0.56, -0.44), LIGHT, function(d)
			local m = math.max(math.abs(d.X), math.abs(d.Y), math.abs(d.Z))
			return 1 + (1 - m) * 0.4
		end)
		return cloth(b, "Pack")
	end,
	own_pack_rest = function()
		local b = Mesh.new()
		-- a rolled mat on top, held by two straps
		local roll = cf(0, 1.98, 0) * ang(0, 0, pi / 2)
		b:lathe(
			{ v2(0, -0.82), v2(0.2, -0.82), v2(0.24, -0.76), v2(0.24, 0.76), v2(0.2, 0.82), v2(0, 0.82) },
			16,
			roll,
			CREAM
		)
		for s = -1, 1, 2 do
			b:lathe({ v2(0.25, -0.06), v2(0.27, 0), v2(0.25, 0.06) }, 16, roll * cf(0, s * 0.46, 0), WOOD)
			b:tube(
				Mesh.curve({
					v3(s * 0.46, 1.74, 0.32),
					v3(s * 0.52, 1.5, 0.53),
					v3(s * 0.5, 0.9, 0.55),
					v3(s * 0.46, 0.34, 0.4),
				}, 5),
				0.075,
				7,
				WOOD
			)
		end
		return rest(b, "PackRest")
	end,
	-- its shirt has the colour of the house
	own_teddy = function()
		local b = Mesh.new()
		b:blob(v3(0.7, 0.62, 0.58), 3, cf(0, 0.4, 0), WHITE)
		for s = -1, 1, 2 do
			b:blob(v3(0.24, 0.32, 0.26), 2, cf(s * 0.33, 0.5, -0.08) * ang(-0.5, 0, s * 0.6), WHITE)
		end
		return cloth(b, "Teddy")
	end,
	own_teddy_rest = function()
		local b = Mesh.new()
		local fur, dark = hex("C48C58"), Shape.INK
		b:blob(v3(0.66, 0.6, 0.58), 3, cf(0, 0.92, -0.02), fur)
		b:blob(v3(0.32, 0.24, 0.2), 2, cf(0, 0.84, -0.27), CREAM)
		b:blob(v3(0.1, 0.075, 0.07), 1, cf(0, 0.9, -0.37), dark)
		for s = -1, 1, 2 do
			b:blob(v3(0.24, 0.24, 0.13), 2, cf(s * 0.25, 1.19, 0), fur)
			b:blob(Vector3.one * 0.08, 2, cf(s * 0.14, 0.98, -0.28), dark)
			b:blob(v3(0.18, 0.2, 0.18), 2, cf(s * 0.42, 0.36, -0.2), fur)
			b:blob(v3(0.26, 0.25, 0.46), 2, cf(s * 0.21, 0.14, -0.3) * ang(0, -s * 0.3, 0), fur)
		end
		return rest(b, "TeddyRest")
	end,
} :: { [string]: () -> BasePart? }
for home in Town.HOMES do
	Own.MAKE["tag_" .. home] = function()
		local b = Mesh.new()
		b:lathe({ v2(0.3, -0.02), v2(0.3, 0.02), v2(0.27, 0.035), v2(0, 0.035) }, 24, ang(-pi / 2, 0, 0), CREAM)
		Digits.draw(b, Town.sign(home).text, cf(0, 0, -0.037) * ang(0, pi, 0), 0.35, Shape.INK, 0.2)
		return Shape.bake(b, { smooth = 60, material = Enum.Material.Fabric, name = "Tag" })
	end
end

-- where the number is, on both sides: one who carries it sees the back
local TAGS: { [string]: { CFrame } } = {
	kite = { cf(0, 1.34, -0.045), cf(0, 1.34, 0.14) * ang(0, pi, 0) },
	ring = { cf(0, 1.8, -0.315), cf(0, 1.8, 0.315) * ang(0, pi, 0) },
	pack = { cf(0, 1.3, -0.468) * ang(0.18, 0, 0), cf(0, 1.1, 0.49) * ang(0, pi, 0) },
	teddy = { cf(0, 0.42, -0.272), cf(0, 0.42, 0.272) * ang(0, pi, 0) },
}
function Own.pieces(name: string): { Piece }?
	local what, home = string.match(name, "^(%a+)_([%w_]+)$")
	if not what or not home or not Kinds.IS[what] or not Town.HOMES[home] then
		return nil
	end
	if what == "satchel" then
		return { { name = "bag_" .. home, at = CFrame.identity } }
	end
	local list: { Piece } = {
		{ name = "own_" .. what, at = CFrame.identity, home = true },
		{ name = "own_" .. what .. "_rest", at = CFrame.identity },
	}
	for _, at in TAGS[what] do
		table.insert(list, { name = "tag_" .. home, at = at, size = if what == "teddy" then 0.72 else 1 })
	end
	return list
end
function Own.colour(name: string): Color3
	return hex(Town.sign(string.match(name, "^%a+_([%w_]+)$")).colour)
end

return Own
