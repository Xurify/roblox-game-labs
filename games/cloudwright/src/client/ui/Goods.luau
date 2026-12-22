--!strict
-- The cargo itself, sculpted small: every price and every pocket in the game shows these.
local Art = require(script.Parent.Parent.Art)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local ShipArt = require(script.Parent.Parent.ShipArt)
local Stage = require(script.Parent.Parent.Kit.Stage)
local Look = require(script.Parent.Look)

local C = Color3.fromRGB
local V = Vector3.new
local V2 = Vector2.new
local pi = math.pi

local Goods = {}

Goods.Order = { "timber", "brass", "silk", "stormglass", "voidsteel", "skyglow" }

local function log(b: any, at: CFrame, long: number, r: number)
	b:lathe({ V2(0, 0), V2(r * 0.82, 0), V2(r, 0.08), V2(r, long - 0.08), V2(r * 0.82, long), V2(0, long) }, 9, at, {
		C(238, 196, 136),
		C(226, 178, 118),
		C(122, 78, 52),
		C(138, 88, 58),
		C(226, 178, 118),
		C(238, 196, 136),
	})
end

local function crystal(b: any, at: CFrame, h: number, r: number, low: Color3, high: Color3)
	b:lathe({ V2(0, 0), V2(r * 0.7, 0.05), V2(r, h * 0.3), V2(r * 0.82, h * 0.7), V2(0, h) }, 5, at, {
		low,
		low,
		low:Lerp(high, 0.4),
		high,
		C(255, 255, 255),
	})
end

local MAKE: { [string]: () -> MeshPart? } = {
	timber = function()
		local b = Mesh.new()
		local lie = CFrame.Angles(pi / 2, 0, 0)
		log(b, CFrame.new(-0.52, 0.5, -1.5) * lie, 3, 0.5)
		log(b, CFrame.new(0.52, 0.5, -1.4) * lie, 2.9, 0.48)
		log(b, CFrame.new(0, 1.36, -1.45) * lie, 2.9, 0.48)
		for _, z in { -0.7, 0.8 } do
			b:tube(
				Mesh.curve({
					V(-1.06, 0.2, z),
					V(-1.02, 0.8, z),
					V(-0.42, 1.8, z),
					V(0.42, 1.8, z),
					V(1.02, 0.8, z),
					V(1.06, 0.2, z),
				}, 3),
				0.1,
				5,
				C(236, 204, 148)
			)
		end
		return b:build({ smooth = 40, name = "Timber" })
	end,
	brass = function()
		local b = Mesh.new()
		local function ingot(x: number, y: number, z: number, turn: number)
			local at = CFrame.new(x, y, z) * CFrame.Angles(0, turn, 0)
			b:loft({
				Mesh.ring(at * CFrame.Angles(-pi / 2, 0, 0), 1.1, 2.4, 4, 8),
				Mesh.ring(at * CFrame.new(0, 0.62, 0) * CFrame.Angles(-pi / 2, 0, 0), 0.8, 2, 4, 8),
			}, { C(206, 132, 54), C(255, 214, 118) }, true, true)
		end
		ingot(-0.65, 0, 0, 0)
		ingot(0.65, 0, 0.1, 0.06)
		ingot(0, 0.66, 0, 1.35)
		return b:build({ smooth = 10, name = "Brass" })
	end,
	silk = function()
		local b = Mesh.new()
		local lie = CFrame.new(0, 0.9, -1.5) * CFrame.Angles(pi / 2, 0, 0)
		b:lathe(
			{
				V2(0, 0),
				V2(0.34, 0),
				V2(0.36, 0.22),
				V2(0.86, 0.26),
				V2(0.92, 1.5),
				V2(0.86, 2.74),
				V2(0.36, 2.78),
				V2(0.34, 3),
				V2(0, 3),
			},
			14,
			lie,
			{
				C(168, 108, 66),
				C(168, 108, 66),
				C(168, 108, 66),
				C(116, 196, 200),
				C(176, 236, 226),
				C(116, 196, 200),
				C(168, 108, 66),
				C(168, 108, 66),
				C(168, 108, 66),
			}
		)
		local flap = {}
		for i = 0, 6 do
			local t = i / 6
			table.insert(flap, V(0.86 + t * 1.3, 0.9 - math.sin(t * pi * 0.55) * 0.95 + t * 0.12, 0))
		end
		for i = 1, #flap - 1 do
			local a, c = flap[i], flap[i + 1]
			local k = C(150, 220, 214):Lerp(C(212, 246, 232), i / 6)
			local z = V(0, 0, 1.2)
			b:quad(b:vert(a - z, k), b:vert(a + z, k), b:vert(c + z, k), b:vert(c - z, k))
			b:quad(b:vert(a + z, k), b:vert(a - z, k), b:vert(c - z, k), b:vert(c + z, k))
		end
		return b:build({ smooth = 50, name = "Silk" })
	end,
	stormglass = function()
		local b = Mesh.new()
		local lo, hi = C(38, 96, 172), C(150, 226, 255)
		crystal(b, CFrame.new(0, 0, 0), 3, 0.62, lo, hi)
		crystal(b, CFrame.new(0.5, 0, 0.2) * CFrame.Angles(0.2, 1, -0.5), 2.1, 0.46, lo, hi)
		crystal(b, CFrame.new(-0.5, 0, 0.1) * CFrame.Angles(0.1, 2, 0.52), 1.9, 0.44, lo, hi)
		crystal(b, CFrame.new(0, 0, 0.5) * CFrame.Angles(0.6, 0.4, 0), 1.4, 0.36, lo, hi)
		return b:build({ smooth = 5, name = "Stormglass" })
	end,
	voidsteel = function()
		local b = Mesh.new()
		b:blob(V(2.2, 2, 2), 1, CFrame.new(0, 1, 0), C(70, 52, 104), Mesh.rough(0.3, 1.4, 5))
		b:paint(function(p, _)
			local k = math.noise(p.X * 1.7, p.Y * 1.7, p.Z * 1.7)
			return if k > 0.12
				then C(196, 138, 255)
				else C(66, 50, 100):Lerp(C(116, 92, 156), math.clamp(p.Y / 2, 0, 1))
		end)
		return b:build({ smooth = 5, name = "Voidsteel" })
	end,
	skyglow = function()
		local b = Mesh.new()
		b:lathe(
			{ V2(0, 0), V2(0.8, 0), V2(0.9, 0.22), V2(0.6, 0.36) },
			10,
			CFrame.identity,
			{ C(172, 110, 56), C(172, 110, 56), C(255, 208, 118), C(206, 140, 66) }
		)
		b:lathe(
			{ V2(0.5, 0.36), V2(0.84, 0.8), V2(0.9, 1.4), V2(0.6, 2), V2(0.3, 2.2) },
			12,
			CFrame.identity,
			{ C(255, 214, 140), C(255, 244, 186), C(255, 252, 214), C(255, 232, 160), C(255, 214, 140) }
		)
		b:lathe(
			{ V2(0.62, 2.1), V2(0.66, 2.3), V2(0.2, 2.7), V2(0, 2.8) },
			10,
			CFrame.identity,
			{ C(206, 140, 66), C(255, 208, 118), C(206, 140, 66), C(255, 208, 118) }
		)
		for i = 0, 3 do
			local a = i / 4 * 2 * pi + 0.4
			local d = V(math.cos(a), 0, math.sin(a))
			b:tube(
				Mesh.curve({ d * 0.72 + V(0, 0.3, 0), d * 1.02 + V(0, 1.2, 0), d * 0.6 + V(0, 2.2, 0) }, 4),
				0.06,
				4,
				C(196, 128, 60)
			)
		end
		return b:build({ smooth = 45, name = "Skyglow" })
	end,
}

-- A small live picture of one kind of cargo (or a coin for gleam).
function Goods.icon(parent: Instance?, item: string, size: number, pos: UDim2?, anchor: Vector2?): Frame
	local f = Look.box(parent, size, size, pos, anchor)
	f.Name = "Goods_" .. item
	if item == "gleam" then
		Look.coin(f, math.floor(size * 0.84), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	elseif MAKE[item] then
		task.spawn(function()
			local t = ShipArt.template("goods_" .. item, MAKE[item])
			if t and f.Parent then
				Stage.show(f, t, {
					yaw = 38,
					pitch = 20,
					zoom = 1.18,
					ambient = C(176, 164, 178),
					light = C(255, 238, 214),
				})
			end
		end)
	end
	return f
end

function Goods.name(item: string, names: any): string
	return if item == "gleam" then "Gleam" else tostring(names[item] or item)
end

-- Price tag: icon and number in a row. Returns its width.
function Goods.price(
	parent: Instance,
	item: string,
	need: number,
	have: number?,
	x: number,
	y: number,
	size: number?
): (number, TextLabel)
	local s = size or 34
	Goods.icon(parent, item, s, UDim2.fromOffset(x, y))
	local short = have ~= nil and have < need
	local l = Look.text(parent, Art.short(need), math.floor(s * 0.66), if short then Art.Red else Art.Ink, true)
	local w = #l.Text * s * 0.4 + 8
	Look.at(l, x + s + 5, y, w, s)
	return s + 5 + w, l
end

return Goods
