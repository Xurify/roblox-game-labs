--!strict
--!native
--[[ Ahead: the board over Lou's counter with the next five trips: a small picture for each, the big trip larger. Under each hangs a plate
with its number, no other words. What each trip will be says Sim/Course; the pictures themselves are in Painting.
  Ahead.sign() -> MeshPart?              the board of one picture, 2 x 2 around its origin, looks along +z. Carved once
  Ahead.rack(signs) -> MeshPart?         the plank they hang on, with the plates
  Ahead.places(signs) -> { { at: CFrame, k: number } }   where each picture hangs on it, and how large
  Ahead.AT                               where the plank hangs in the hall ]]
local Craft = require(script.Parent.Parent.Kit.Craft)
local Digits = require(script.Parent.Parent.Parent.Kit.Digits)
local Painting = require(script.Parent.Painting)

local Ahead = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local c = Color3.fromRGB
export type Sign = { trip: number, big: string?, signs: { string } }

-- over the counter, turned a little to the door of the bus: seen from where everybody begins
Ahead.AT = cf(30.6, -1.5 + 13.6, -31.4) * ang(0, -pi / 2 + 0.42, 0)
Ahead.SMALL, Ahead.BIG = 2.05, 3.15 -- studs
local GAP = 0.32
local INK, CREAM, WOOD = c(62, 48, 56), c(250, 236, 208), c(158, 112, 76)

local wood: MeshPart? = nil
function Ahead.sign(): MeshPart?
	wood = wood or Painting.wood(2)
	return wood
end

local function size(sign: Sign): number
	return if sign.big then Ahead.BIG else Ahead.SMALL
end
local function long(signs: { Sign }): number
	local n = GAP
	for _, sign in signs do
		n += size(sign) + GAP
	end
	return n
end
Ahead.long = long
function Ahead.places(signs: { Sign }): { { at: CFrame, k: number, id: string } }
	local list = {}
	local x = -long(signs) / 2 + GAP
	for _, sign in signs do
		local w = size(sign)
		local n = #sign.signs
		for i, id in sign.signs do
			-- two on one trip: one behind the other, both to be seen
			local k = if n == 1 then w / 2 else w / 2 * 0.74
			local off = if n == 1 then 0 else (i - 1.5) * w * 0.27
			table.insert(list, { id = id, k = k, at = cf(x + w / 2 + off, 0.36 - off * 0.9, 0.3 + i * 0.12) })
		end
		x += w + GAP
	end
	return list
end
function Ahead.rack(signs: { Sign }): MeshPart?
	return Craft.piece("AheadRack", "plain", function(b)
		local w = long(signs)
		for i, h in { 1.25, -0.15, -1.55 } do
			b:box(v3(w + (if i == 2 then 0.5 else 0.2), 1.32, 0.3), 0.08, cf(0, h, 0), WOOD:Lerp(INK, i % 2 * 0.1))
		end
		for _, s in { -1, 1 } do
			b:box(v3(0.4, 4.4, 0.24), 0.08, cf(s * (w / 2 - 0.7), -0.15, -0.22), WOOD:Lerp(INK, 0.25))
			-- two chains to the beam over it
			for k = 0, 6 do
				b:blob(
					v3(0.17, 0.34, 0.12),
					1,
					cf(s * (w / 2 - 0.7), 2.15 + k * 0.3, -0.05) * ang(0, k % 2 * pi / 2, 0),
					c(120, 112, 116)
				)
			end
		end
		local x = -w / 2 + GAP
		for _, sign in signs do
			local long_ = size(sign)
			local text = tostring(sign.trip)
			local high = if sign.big then 0.86 else 0.62
			local y = 0.36 - long_ / 2 - high / 2 - 0.2
			b:box(
				v3(math.max(Digits.wide(text, high) + 0.4, high * 1.7), high + 0.34, 0.2),
				0.08,
				cf(x + long_ / 2, y, 0.24),
				CREAM
			)
			Digits.draw(b, text, cf(x + long_ / 2, y, 0.34), high, if sign.big then c(190, 62, 50) else INK, 0.2)
			x += long_ + GAP
		end
	end, { low = 0.94, high = 1.03, under = 0.12, grain = 0.05 }, true)
end

return Ahead
