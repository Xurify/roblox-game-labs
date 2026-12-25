--!strict
--!native
--[[ Board: today's twist as one picture on a wooden board, nailed to the workshop door you drive out of. From trip 30 there are two
of them, one on each leaf. No words: you see it from the wheel before you leave, and it swings away with the door.
  Board.make(id) -> MeshPart?     the middle of the board is the origin, the picture looks along +z
  Board.DRAW, Board.PEN           the pictures and what they are drawn with, for the board of the next five trips (Ahead)
  Board.places(n) -> { Vector3 }  where n boards hang, each on its own leaf: from the hinge, x towards the free edge ]]
local Craft = require(script.Parent.Parent.Kit.Craft)
local Gates = require(script.Parent.Gates)
local Digits = require(script.Parent.Parent.Parent.Kit.Digits)
local Town = require(game:GetService("ReplicatedStorage").Shared.Town)

local Board = {}
local v3, v2, cf = Vector3.new, Vector2.new, CFrame.new
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local P = Gates.brush
local shape, disc, quad, house = P.shape, P.disc, P.quad, P.house
type Brush = Gates.Brush

Board.SIZE = 9.4
local E = Board.SIZE / 2 - 0.35 -- the edge of the picture
local INK, CREAM, WHITE = c(62, 48, 56), c(250, 236, 208), c(255, 250, 238)

-- a line with round ends
local function line(q: Brush, x0: number, y0: number, x1: number, y1: number, w: number, col: Color3)
	local d = v2(x1 - x0, y1 - y0)
	local n = if d.Magnitude > 0.001 then v2(-d.Y, d.X).Unit * w / 2 else v2(w / 2, 0)
	shape(q, { v2(x0, y0) - n, v2(x1, y1) - n, v2(x1, y1) + n, v2(x0, y0) + n }, col)
	disc(q, x0, y0, w / 2, col)
	disc(q, x1, y1, w / 2, col)
end
local function curve(q: Brush, x: number, y: number, r: number, from: number, to: number, w: number, col: Color3)
	local n = 8
	for i = 0, n - 1 do
		local a, d = math.rad(from + (to - from) * i / n), math.rad(from + (to - from) * (i + 1) / n)
		line(q, x + cos(a) * r, y + sin(a) * r, x + cos(d) * r, y + sin(d) * r, w, col)
	end
end
local function sky(q: Brush, low: Color3, high: Color3)
	quad(q, 0, -E, E * 2, E * 2, low, 0, high)
end
local function eye(q: Brush, x: number, y: number, r: number)
	disc(q, x, y, r, INK)
	disc(q, x + r * 0.3, y + r * 0.35, r * 0.32, WHITE)
end
local function bag(q: Brush, x: number, y: number, home: string)
	local sign = Town.sign(home)
	local col = Color3.fromHex(sign.colour)
	curve(q, x, y + 1.25, 0.5, 0, 180, 0.24, INK)
	quad(q, x, y - 1.3, 3, 2.5, col:Lerp(INK, 0.22), 0, col)
	quad(q, x, y - 0.1, 3.2, 1.4, col:Lerp(WHITE, 0.16))
	disc(q, x, y + 0.1, 0.78, CREAM)
	for _, l in Digits.lines(sign.text, 0.86) do
		for i = 2, #l do
			line(q, x + l[i - 1].X, y + 0.1 + l[i - 1].Y, x + l[i].X, y + 0.1 + l[i].Y, 0.17, INK)
		end
	end
end
local function duck(q: Brush, x: number, y: number)
	disc(q, x, y - 2.1, 1.35, c(70, 108, 140), c(84, 126, 160), 1.1)
	disc(q, x, y, 1.45, c(242, 188, 62), c(252, 214, 96))
	eye(q, x - 0.5, y + 0.2, 0.22)
	eye(q, x + 0.5, y + 0.2, 0.22)
	disc(q, x, y - 0.4, 0.5, c(228, 120, 50), nil, 0.55)
	-- the school cap
	disc(q, x, y + 1.2, 1.1, c(47, 59, 99), nil, 0.62)
	quad(q, x, y + 0.72, 2.2, 0.36, c(62, 143, 176))
end

local DRAW: { [string]: (Brush) -> () } = {
	hedgehogs = function(q)
		sky(q, c(142, 178, 112), c(196, 214, 158))
		for i = -1, 14 do
			local a = i / 13 * pi
			local r = 3.7
			shape(q, {
				v2(0.2 + cos(a - 0.14) * 2.5, -1.7 + sin(a - 0.14) * 2.5),
				v2(0.2 + cos(a + 0.14) * 2.5, -1.7 + sin(a + 0.14) * 2.5),
				v2(0.2 + cos(a) * r, -1.7 + sin(a) * r * 1.15),
			}, c(104, 74, 62))
		end
		disc(q, 0.2, -1.4, 2.95, c(104, 74, 62), c(136, 98, 76))
		disc(q, 0.2, -1.9, 2.1, c(238, 208, 170), c(248, 224, 190))
		disc(q, -1.5, -0.35, 0.5, c(214, 172, 136))
		disc(q, 1.9, -0.35, 0.5, c(214, 172, 136))
		eye(q, -0.6, -1.5, 0.3)
		eye(q, 1, -1.5, 0.3)
		disc(q, 0.2, -2.15, 0.34, INK)
		curve(q, 0.2, -2.35, 0.55, 210, 330, 0.14, INK)
	end,
	cake = function(q)
		sky(q, c(120, 168, 186), c(168, 206, 212))
		disc(q, 0, -3.4, 3.6, c(255, 250, 238), nil, 0.16)
		quad(q, 0, -3.4, 5.6, 1.9, c(226, 134, 136))
		quad(q, 0, -1.9, 5.8, 0.5, CREAM)
		quad(q, 0.2, -1.4, 4, 1.6, c(248, 218, 160))
		quad(q, 0.2, -0.2, 4.2, 0.5, c(226, 134, 136))
		quad(q, 0.6, 0.3, 2.5, 1.4, c(116, 178, 168))
		quad(q, 0.6, 1.3, 2.7, 0.5, CREAM)
		for i = -2, 2 do
			disc(q, i * 1.2, -1.95, 0.4, CREAM, nil, 1.4)
		end
		for i = -1, 1 do
			disc(q, 0.2 + i * 1.3, -0.25, 0.36, c(226, 134, 136), nil, 1.4)
		end
		quad(q, 0.6, 1.8, 0.34, 1.1, WHITE)
		disc(q, 0.6, 3.3, 0.36, c(246, 164, 58), c(255, 214, 110), 1.5)
	end,
	dark = function(q)
		sky(q, c(48, 54, 92), c(30, 34, 66))
		disc(q, 3, 3.1, 0.7, c(236, 226, 190))
		disc(q, 3.35, 3.3, 0.6, c(32, 36, 68))
		quad(q, 0, -E, E * 2, 1.3, c(34, 38, 62))
		for _, x in { -2.9, 2.5 } do
			house(q, x, -3.2, 2.6, 2.4, c(82, 84, 124), c(60, 58, 96), 0)
			quad(q, x - 0.05, -2.2, 0.9, 1, c(26, 28, 50))
			quad(q, x - 0.05, -1.75, 0.9, 0.12, c(82, 84, 124))
		end
		-- the pole with its torn line, and the one light that is left: yours
		line(q, -0.2, -3.4, -0.2, 3.6, 0.42, c(132, 96, 78))
		line(q, -1.4, 3, 1, 3, 0.32, c(132, 96, 78))
		curve(q, -3.4, 4.6, 2.6, 270, 322, 0.14, INK)
		curve(q, 2.6, 2.9, 1.7, 180, 262, 0.14, INK)
		shape(q, { v2(2.5, 1.7), v2(3.3, 1.5), v2(2.7, 0.7) }, c(255, 206, 84))
		shape(q, { v2(3.1, 1.1), v2(2.3, 0.95), v2(2.9, 0) }, c(255, 206, 84))
	end,
	asleep = function(q)
		sky(q, c(122, 108, 156), c(92, 84, 136))
		for _, s in { -1, 1 } do
			disc(q, s * 1.05 - 0.4, 1.1, 0.72, c(196, 168, 148), nil, 2.7)
			disc(q, s * 1.05 - 0.4, 1, 0.36, c(238, 184, 176), nil, 3.6)
		end
		disc(q, -0.4, -1.6, 2.5, c(196, 168, 148), c(222, 198, 176), 0.95)
		disc(q, -0.4, -2.4, 1.2, c(248, 234, 214), nil, 0.85)
		for _, s in { -1, 1 } do
			curve(q, -0.4 + s * 1.15, -1.1, 0.55, 200, 340, 0.2, INK)
		end
		disc(q, -0.4, -1.95, 0.28, c(214, 110, 110), nil, 0.75)
		for _, z in { { 2.4, 0.3, 0.9 }, { 3.2, 1.9, 1.25 } } do
			local x, y, k = z[1], z[2], z[3] / 2
			line(q, x - k, y + k, x + k, y + k, 0.26, CREAM)
			line(q, x + k, y + k, x - k, y - k, 0.26, CREAM)
			line(q, x - k, y - k, x + k, y - k, 0.26, CREAM)
		end
	end,
	class = function(q)
		sky(q, c(206, 142, 112), c(238, 190, 146))
		duck(q, -1.95, 0.2)
		duck(q, 1.95, 0.2)
	end,
	bags = function(q)
		sky(q, c(224, 190, 128), c(246, 222, 168))
		bag(q, -2.1, -0.2, "fam_09")
		bag(q, 2.1, -0.2, "fam_14")
		-- the two have changed places
		for _, s in { -1, 1 } do
			curve(q, 0, s * 0.4 - 0.1, 2.75, if s > 0 then 48 else 228, if s > 0 then 128 else 308, 0.34, INK)
			local x, y = s * 1.95, s * 2.42 - 0.1
			shape(
				q,
				{ v2(x - s * 0.62, y + s * 0.35), v2(x + s * 0.12, y - s * 0.95), v2(x + s * 0.72, y + s * 0.3) },
				INK
			)
		end
	end,
	fakes = function(q)
		sky(q, c(152, 84, 92), c(196, 118, 110))
		for i, x in { -2.45, 2.45, 0 } do
			local y = if i == 3 then -0.7 else 0.7
			quad(q, x, y - 2.3, 3.2, 4.4, c(110, 62, 74))
			quad(q, x - 0.12, y - 2.15, 3.2, 4.4, CREAM)
			quad(q, x - 0.12, y - 0.6, 2.6, 2.5, c(120, 168, 186))
			disc(q, x - 0.12, y + 0.45, 0.95, c(106, 172, 92), c(142, 204, 116))
			for _, s in { -1, 1 } do
				eye(q, x - 0.12 + s * 0.38, y + 0.5, 0.27)
			end
			line(q, x - 1.1, y - 1.1, x + 0.86, y - 1.1, 0.24, c(180, 160, 142))
			line(q, x - 1.1, y - 1.6, x + 0.2, y - 1.6, 0.24, c(180, 160, 142))
		end
	end,
	fog = function(q)
		sky(q, c(178, 188, 192), c(206, 212, 212))
		quad(q, 0, -1.9, 8, 4.2, c(172, 88, 54))
		quad(q, 0, -1.5, 7.2, 3.4, c(226, 232, 232))
		-- one stroke of a paw, and there they sit
		shape(q, { v2(-2.9, -1.1), v2(1.2, -1.3), v2(2.9, 1.1), v2(-1.4, 1.5) }, c(74, 92, 122))
		for _, e in { -1, 1 } do
			disc(q, -0.9 + e * 0.5, 0.35, 0.28, c(214, 140, 84))
			disc(q, 0.9 + e * 0.32, 0.6, 0.22, c(214, 190, 168), nil, 2)
		end
		disc(q, -0.9, -0.3, 0.75, c(214, 140, 84))
		disc(q, 0.9, -0.2, 0.75, c(214, 190, 168))
		for _, x in { -0.9, 0.9 } do
			eye(q, x - 0.26, -0.15, 0.13)
			eye(q, x + 0.26, -0.15, 0.13)
		end
		line(q, -3, 2.6, 0.6, 2.6, 0.4, WHITE)
		line(q, 1.8, 3.3, 3.4, 3.3, 0.4, WHITE)
		line(q, -1.2, -2.9, 3, -2.9, 0.4, WHITE)
		line(q, -3.5, -3.5, -2.2, -3.5, 0.4, WHITE)
	end,
	wind = function(q)
		sky(q, c(120, 160, 172), c(178, 206, 204))
		quad(q, 0, -E, E * 2, 1.4, c(120, 140, 92))
		-- the bus leans over
		local x, y = 1.1, -2.9
		for _, e in { -1.3, 1.3 } do
			disc(q, x + e, y + 0.15, 0.6, c(58, 50, 62))
		end
		quad(q, x, y + 0.4, 4.2, 4, c(236, 172, 62), 1.1, c(246, 200, 92))
		quad(q, x + 0.02, y + 0.4, 4.2, 1.2, c(62, 128, 130), 0.33)
		quad(q, x + 0.55, y + 2.1, 3, 1.6, c(255, 232, 170), 0.44)
		quad(q, x + 1.12, y + 4.3, 3.8, 0.5, CREAM, 0.12)
		for _, s in { { -3.7, 2.6, 2.7 }, { -3.9, 0.9, 2.4 }, { -3.6, -0.8, 1.6 } } do
			line(q, s[1], s[2], s[1] + s[3], s[2], 0.34, WHITE)
			curve(q, s[1] + s[3], s[2] + 0.5, 0.5, -90, 130, 0.34, WHITE)
		end
		disc(q, -2.6, -2.1, 0.4, c(206, 118, 58), nil, 0.6)
		disc(q, -0.2, 3.4, 0.4, c(206, 118, 58), nil, 0.6)
	end,
}

Board.DRAW = DRAW
Board.PEN = { line = line, curve = curve, sky = sky, eye = eye }

function Board.make(id: string): MeshPart?
	local draw = DRAW[id]
	if not draw then
		return nil
	end
	local half = Board.SIZE / 2
	return Craft.piece("Board", "plain", function(b)
		local wood = c(158, 112, 76)
		for i = 0, 3 do
			local h = Board.SIZE / 4
			b:box(v3(Board.SIZE, h - 0.05, 0.3), 0.06, cf(0, -half + (i + 0.5) * h, 0.05), wood:Lerp(INK, i % 2 * 0.1))
		end
		local q: Brush = { b = b, x0 = -E, x1 = E, layer = 0 }
		draw(q)
		-- a narrow frame, and the four nails it hangs on
		local z = 0.3 + q.layer * 0.005
		for _, s in { -1, 1 } do
			b:box(v3(Board.SIZE, 0.5, z), 0.08, cf(0, s * (half - 0.25), z / 2), wood)
			b:box(v3(0.5, Board.SIZE - 0.9, z), 0.08, cf(s * (half - 0.25), 0, z / 2), wood)
			for _, t in { -1, 1 } do
				b:blob(v3(0.24, 0.24, 0.12), 1, cf(s * (half - 0.25), t * (half - 0.25), z + 0.03), INK)
			end
		end
	end, { low = 1, high = 1, under = 0.05, grain = 0.02 }, true)
end

function Board.places(n: number): { Vector3 }
	-- low enough to be seen under the mirror
	return table.create(n, v3(7.2, 8, 0.95))
end

return Board
