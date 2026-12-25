--!strict
--!native
--[[ Ahead: the board over Lou's counter with the next five trips: a small picture for each, the big trip larger. Under each hangs a plate
with its number, no other words. What each trip will be says Sim/Course; the pictures of the twists are those of the workshop door (Board).
  Ahead.sign(id) -> MeshPart?            one picture, 2 x 2 around its origin, looks along +z. Carved once
  Ahead.rack(signs) -> MeshPart?         the plank they hang on, with the plates
  Ahead.places(signs) -> { { at: CFrame, k: number } }   where each picture hangs on it, and how large
  Ahead.AT                               where the plank hangs in the hall ]]
local Board = require(script.Parent.Board)
local Craft = require(script.Parent.Parent.Kit.Craft)
local Digits = require(script.Parent.Parent.Parent.Kit.Digits)
local Gates = require(script.Parent.Gates)

local Ahead = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local P, L = Gates.brush, Board.PEN
local shape, disc, quad, house = P.shape, P.disc, P.quad, P.house
local line, curve, sky, eye = L.line, L.curve, L.sky, L.eye
type Brush = Gates.Brush
export type Sign = { trip: number, big: string?, signs: { string } }

-- over the counter, turned a little to the door of the bus: seen from where everybody begins
Ahead.AT = cf(30.6, -1.5 + 13.6, -31.4) * ang(0, -pi / 2 + 0.42, 0)
Ahead.SMALL, Ahead.BIG = 2.05, 3.15 -- studs
local GAP = 0.32
local E = Board.SIZE / 2 - 0.35 -- the edge of a picture, as on the door
local INK, CREAM, WHITE = c(62, 48, 56), c(250, 236, 208), c(255, 250, 238)
local YELLOW, GOLD, TEAL, SEA, DEEP = c(246, 200, 92), c(236, 172, 62), c(62, 128, 130), c(84, 148, 166), c(44, 82, 116)
local WOOD = c(158, 112, 76)

-- our bus from the side. k = 1: 5.6 long
local function bus(q: Brush, x: number, y: number, k: number, wheels: boolean?, col: Color3?)
	for _, e in if wheels == false then {} else { -1.5, 1.5 } do
		disc(q, x + e * k, y + 0.1 * k, 0.62 * k, c(58, 50, 62))
		disc(q, x + e * k, y + 0.1 * k, 0.26 * k, CREAM)
	end
	quad(q, x, y + 0.3 * k, 5.6 * k, 2.7 * k, col or GOLD, 0, col or YELLOW)
	quad(q, x, y + 0.3 * k, 5.6 * k, 0.7 * k, TEAL)
	quad(q, x, y + 2.9 * k, 5.2 * k, 0.4 * k, CREAM)
	for i = -1, 1 do
		quad(q, x + i * 1.35 * k - 0.4 * k, y + 1.5 * k, 1 * k, 1.05 * k, c(255, 232, 170))
	end
	quad(q, x + 2.25 * k, y + 0.6 * k, 0.7 * k, 1.95 * k, c(120, 168, 186))
end
local function waves(q: Brush, y: number, col: Color3, low: Color3)
	quad(q, 0, -E, E * 2, y + E, low, 0, col)
	for i = -3, 3 do
		disc(q, i * 1.45, y - 0.1, 0.8, col, nil, 0.42)
	end
end
local function cloud(q: Brush, x: number, y: number, k: number, col: Color3)
	for _, o in { { -1.2, 0, 0.9 }, { 0, 0.35, 1.25 }, { 1.2, 0, 0.95 } } do
		disc(q, x + o[1] * k, y + o[2] * k, o[3] * k, col, nil, 0.8)
	end
end
-- the balloon of raincoats and tablecloths over a flying bus (client/Bus/Blimp)
local function balloon(q: Brush, x: number, y: number, r: number)
	for _, e in { -0.45, 0.45 } do
		line(q, x + e * r, y - 0.25 * r, x + e * r * 0.9, y - r, 0.07 * r, INK)
	end
	disc(q, x, y, r, c(232, 166, 48), GOLD, 0.52)
	disc(q, x, y, r * 0.68, c(206, 84, 70), c(224, 108, 88), 0.76)
	disc(q, x, y, r * 0.36, c(236, 214, 178), CREAM, 1.42)
end
local function flash(q: Brush, x: number, y: number, k: number)
	shape(
		q,
		{ v2(x + 0.2 * k, y + 1.8 * k), v2(x + 0.95 * k, y + 1.8 * k), v2(x + 0.35 * k, y), v2(x - 0.45 * k, y) },
		c(255, 206, 84)
	)
	shape(
		q,
		{ v2(x + 0.75 * k, y + 0.3 * k), v2(x - 0.2 * k, y + 0.3 * k), v2(x - 0.35 * k, y - 1.9 * k) },
		c(255, 206, 84)
	)
end
-- shoulders: an arch that stands on the lower edge
local function dome(q: Brush, x: number, wide: number, high: number, col: Color3, up: Color3)
	local pts = {}
	for i = 0, 16 do
		local a = i / 16 * pi
		pts[i + 1] = v2(x + cos(a) * wide, -E + sin(a) * high)
	end
	shape(q, pts, col, up)
end
local function sun(q: Brush, x: number, y: number, r: number)
	for i = 0, 8 do
		local a = i / 9 * 2 * pi + 0.2
		line(
			q,
			x + cos(a) * r * 1.35,
			y + sin(a) * r * 1.35,
			x + cos(a) * r * 1.75,
			y + sin(a) * r * 1.75,
			r * 0.2,
			c(246, 176, 66)
		)
	end
	disc(q, x, y, r, c(246, 176, 66), c(255, 214, 110))
end

local DRAW: { [string]: (Brush) -> () } = {
	-- trips 1 to 20, when nothing else is on
	wheels = function(q)
		sky(q, c(238, 204, 150), c(186, 212, 208))
		quad(q, 0, -E, E * 2, 2.4, c(132, 156, 92), 0, c(150, 174, 104))
		quad(q, 0, -2.9, E * 2, 0.9, c(148, 128, 120))
		house(q, -2.9, -1.95, 1.7, 1.6, c(226, 134, 116), c(120, 74, 66), 0)
		bus(q, 0.6, -2.3, 1.05)
	end,
	boat = function(q)
		sky(q, c(206, 214, 202), c(150, 186, 196))
		house(q, -2.9, -2.4, 1.9, 2.4, c(232, 190, 128), c(150, 84, 70), 0)
		bus(q, 0.5, -1.7, 1.05, false)
		quad(q, 0.5, -2, 6.4, 0.8, c(206, 92, 74))
		quad(q, 0.5, -1.7, 6.4, 0.24, WHITE)
		waves(q, -1.9, SEA, c(58, 116, 140))
	end,
	dive = function(q)
		sky(q, DEEP, c(88, 152, 176))
		quad(q, 0, -E, E * 2, 1.1, c(150, 140, 108))
		curve(q, -3.4, -2.9, 0.7, 60, 160, 0.3, c(96, 148, 110))
		curve(q, 3.3, -2.8, 0.9, 20, 120, 0.3, c(96, 148, 110))
		bus(q, 0, -1.9, 1.1, false)
		line(q, -1.5, 1.7, -1.5, 3, 0.36, CREAM)
		line(q, -1.5, 3, -0.7, 3, 0.36, CREAM)
		for i, o in { { 3.2, 0.8, 0.3 }, { 3.6, 1.9, 0.42 }, { 2.9, 2.9, 0.24 } } do
			disc(q, o[1], o[2], o[3], if i == 2 then WHITE else c(196, 228, 232))
		end
	end,
	sky = function(q)
		sky(q, c(248, 206, 160), c(154, 168, 206))
		cloud(q, -2.4, -3, 1.2, WHITE)
		cloud(q, 2.6, -3.3, 1.1, c(250, 232, 220))
		balloon(q, 0.1, 2.5, 2.7)
		bus(q, 0.1, -2.3, 0.9)
		cloud(q, 3.4, 0.4, 0.5, WHITE)
	end,
	all = function(q)
		sky(q, c(238, 204, 150), c(186, 212, 208))
		bus(q, 0, -1.4, 1.1)
		quad(q, 0, -E, E * 2, 1.9, c(132, 156, 92), 0, c(150, 174, 104))
	end,
	quiet = function(q)
		sky(q, c(250, 226, 172), c(164, 208, 220))
		sun(q, 1.7, 1.9, 1.15)
		quad(q, 0, -E, E * 2, 2.3, c(140, 172, 98), 0, c(166, 194, 116))
		-- washing on the line
		line(q, -3.9, -0.4, -3.9, -3, 0.24, WOOD)
		line(q, 1.2, -0.2, 1.2, -3, 0.24, WOOD)
		curve(q, -1.35, 4.3, 5.3, 241.5, 298.5, 0.12, INK)
		quad(q, -2.7, -2.1, 1, 1.25, c(226, 110, 92))
		quad(q, -1.3, -2.35, 1, 1.35, WHITE)
		quad(q, 0.1, -2.1, 0.9, 1.25, TEAL)
	end,
	-- the big ones
	storm = function(q)
		sky(q, c(116, 132, 122), c(66, 74, 104))
		cloud(q, -1.6, 2.7, 1.5, c(92, 98, 128))
		cloud(q, 2, 2.9, 1.3, c(76, 82, 114))
		flash(q, 2.4, 0.4, 0.95)
		quad(q, 0, -E, E * 2, 1.4, c(86, 104, 84))
		bus(q, -0.7, -3.1, 0.95)
		for i = 0, 4 do
			line(q, -3.8 + i * 1.5, 1.2 - i % 2 * 0.5, -4.1 + i * 1.5, 0.3 - i % 2 * 0.5, 0.12, c(180, 200, 212))
		end
	end,
	wreck = function(q)
		sky(q, c(250, 214, 160), c(140, 160, 200))
		quad(q, 0, -E, E * 2, 1.8, c(146, 168, 102))
		bus(q, 0, -2.7, 1.15, true, c(206, 186, 150))
		disc(q, -1.2, 1.1, 1, c(122, 142, 84), nil, 0.45)
		disc(q, 1.4, 1.05, 0.8, c(122, 142, 84), nil, 0.5)
		line(q, 0.4, 0.2, 1.2, -0.6, 0.2, INK)
	end,
	-- every vehicle: the same town, sky, street and water above each other
	ways = function(q)
		quad(q, 0, 1.7, E * 2, 2.65, c(248, 206, 160), 0, c(154, 168, 206))
		quad(q, 0, -1.3, E * 2, 3, c(238, 220, 170))
		quad(q, 0, -1.3, E * 2, 0.6, c(148, 170, 104))
		quad(q, 0, -E, E * 2, 3.05, DEEP, 0, SEA)
		cloud(q, -1.4, 1.8, 0.8, WHITE)
		cloud(q, 0.4, 1.7, 0.7, WHITE)
		balloon(q, -0.6, 3.55, 1.1)
		bus(q, -0.6, 1.75, 0.4, false)
		bus(q, 1.3, -0.75, 0.55)
		bus(q, -0.8, -3.6, 0.55, false)
		line(q, -1.6, -1.95, -1.6, -1.2, 0.22, CREAM)
		disc(q, 1.6, -2.4, 0.2, WHITE)
		disc(q, 2.2, -1.9, 0.26, WHITE)
		-- the way from one to the next
		curve(q, 2.6, 1.9, 1, -80, 60, 0.26, INK)
		curve(q, -2.8, -1.4, 1, 100, 240, 0.26, INK)
	end,
	-- Marge: long ears, glasses, headset
	marge = function(q)
		sky(q, c(214, 160, 96), c(240, 204, 140))
		dome(q, 0, 2.7, 2.7, c(206, 158, 62), c(226, 180, 84))
		for _, s in { -1, 1 } do
			disc(q, s * 2.1, -0.4, 0.95, c(122, 74, 56), c(144, 90, 66), 2)
		end
		disc(q, 0, 0.5, 2.2, c(176, 118, 82), c(196, 138, 98), 1.05)
		disc(q, 0, -0.8, 1.35, c(236, 206, 170), nil, 0.78)
		for _, s in { -1, 1 } do
			disc(q, s * 0.95, 0.95, 0.78, c(196, 74, 74), nil, 0.82)
			disc(q, s * 0.95, 0.95, 0.58, WHITE, nil, 0.8)
			eye(q, s * 0.9, 0.9, 0.34)
		end
		line(q, -0.2, 1, 0.2, 1, 0.16, c(196, 74, 74))
		disc(q, 0, -0.3, 0.5, INK, nil, 0.72)
		curve(q, 0, -0.75, 0.6, 210, 330, 0.16, INK)
		curve(q, 0, 0.9, 2.45, 12, 168, 0.36, TEAL)
		disc(q, 2.3, 0.7, 0.55, TEAL, nil, 1.3)
	end,
	-- bus nine stands with its hood up, and three walk over
	nine = function(q)
		sky(q, c(232, 198, 160), c(170, 190, 196))
		quad(q, 0, -E, E * 2, 2.2, c(132, 156, 92))
		bus(q, 1, -1.9, 1.05, true, c(214, 192, 156))
		line(q, 4, 0.4, 3.2, 1.9, 0.3, TEAL)
		cloud(q, 3, 2.9, 0.55, WHITE)
		disc(q, 0.55, -0.45, 0.95, CREAM)
		for _, l in Digits.lines("9", 1.15) do
			for i = 2, #l do
				line(q, 0.55 + l[i - 1].X, -0.45 + l[i - 1].Y, 0.55 + l[i].X, -0.45 + l[i].Y, 0.24, INK)
			end
		end
		for i, col in { c(226, 110, 92), c(246, 200, 92), c(96, 150, 176) } do
			local x = -3.5 + (i - 1) * 1.15
			disc(q, x, -3.1, 0.5, col, nil, 1.1)
			disc(q, x, -2.35, 0.45, c(236, 206, 170))
			disc(q, x, -2.08, 0.42, col, nil, 0.5)
		end
	end,
	-- the boss: a long neck, a clipboard with three ticks
	boss = function(q)
		sky(q, c(150, 166, 170), c(202, 212, 208))
		dome(q, -1.9, 2.1, 2.1, c(96, 102, 116), c(120, 126, 140))
		line(q, -1.9, -2.7, -1.9, 1.4, 0.95, c(196, 204, 214))
		disc(q, -1.8, 2, 1.1, c(214, 220, 228), nil, 0.9)
		shape(q, { v2(-0.95, 2.35), v2(1.3, 1.75), v2(-0.95, 1.55) }, c(232, 170, 72))
		eye(q, -1.55, 2.25, 0.27)
		line(q, -2.8, 2.7, -4, 2.2, 0.26, INK)
		quad(q, 1.7, -3.4, 3.7, 4.5, c(150, 100, 70))
		quad(q, 1.7, -3.1, 3.1, 3.7, WHITE)
		quad(q, 1.7, 0.7, 1.3, 0.6, INK)
		for i = 0, 2 do
			local y = -0.2 - i * 1.15
			line(q, 0.6, y, 0.95, y - 0.35, 0.24, c(70, 142, 96))
			line(q, 0.95, y - 0.35, 1.55, y + 0.35, 0.24, c(70, 142, 96))
			line(q, 2, y, 2.95, y, 0.22, c(180, 160, 142))
		end
	end,
}

Ahead.pictures = {} :: { [string]: MeshPart }
function Ahead.sign(id: string): MeshPart?
	local have = Ahead.pictures[id]
	local draw = DRAW[id] or Board.DRAW[id]
	if have or not draw then
		return have
	end
	local made = Craft.piece("Ahead_" .. id, "plain", function(b)
		local q: Brush = { b = b, x0 = -E, x1 = E, layer = 0 }
		draw(q)
		-- what is drawn over the edge ends under the frame
		local z = 0.3 + q.layer * 0.005
		b:box(v3(2 * E + 0.9, 2 * E + 0.9, 0.2), 0.06, cf(0, 0, 0.1), WOOD)
		for _, s in { -1, 1 } do
			b:box(v3(2 * E + 1, 0.62, z), 0.1, cf(0, s * (E + 0.2), z / 2), CREAM)
			b:box(v3(0.62, 2 * E - 0.2, z), 0.1, cf(s * (E + 0.2), 0, z / 2), CREAM)
		end
		-- drawn as large as on the door; here it is 2 wide
		local k = 1 / (E + 0.5)
		for i, p in b.p do
			b.p[i] = p * k
		end
	end, { low = 1, high = 1, under = 0.04, grain = 0.02 }, true)
	if made then
		Ahead.pictures[id] = made
	end
	return made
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
