--!strict
--!native
--[[ Block: one body of a building with four walls, windows, a base of stones and a roof. Several of them in different sizes
make a house that has grown over the years.
  Block.new(s, at, { w, h, d, peak, along, skin, wall, trim, roof, front, left, right, back, holes })
at = foot of the middle of the front wall, z out of it. along = the ridge runs from left to right (the eave is in front),
otherwise the gable looks at you. Windows: { x, y, w, h, options of House.window }, x from the middle of that wall. ]]
local Craft = require(script.Parent.Craft)
local House = require(script.Parent.House)

local Block = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, noise = math.pi, math.noise
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set

export type Wall = { { any } }
export type Options = {
	w: number,
	h: number,
	d: number,
	peak: number,
	along: boolean?,
	skin: string?, -- "clap" "plaster" "stone" "brick"
	wall: Color3,
	trim: Color3,
	roof: { Color3 },
	round: boolean?,
	over: number?,
	row: number?,
	base: number?,
	thin: number?, -- how thick the boards along the gable are (default 1)
	front: Wall?,
	left: Wall?,
	right: Wall?,
	holes: { House.Hole }?, -- more openings in the front wall (doors)
	beams: Color3?, -- half timbered: beams in this colour
	bare: { [string]: boolean }?, -- walls nobody sees: "back" is always plain
	stones: Color3?,
}

-- one wall in the frame `at` (z out), w wide, h high, with a gable of `peak` on top
local function wall(
	s: Set,
	at: CFrame,
	w: number,
	h: number,
	peak: number,
	q: Options,
	list: Wall?,
	more: { House.Hole }?
)
	local holes: { House.Hole } = if more then table.clone(more) else {}
	for _, o in list or {} do
		table.insert(holes, { o[1] - o[3] / 2, o[1] + o[3] / 2, o[2] - o[4] / 2, o[2] + o[4] / 2 })
	end
	local function edge(y: number): (number, number)
		local t = if peak > 0 then math.clamp((y - h) / peak, 0, 1) else 0
		return -w / 2 * (1 - t), w / 2 * (1 - t)
	end
	local top = h + math.max(peak - 0.2, 0)
	if q.skin == "clap" or not q.skin then
		s:put("wood", function(b)
			House.clap(b, at, 0.6, top, edge, holes, q.wall, q.row or 1.05)
		end, nil, { low = 0.88, high = 1.03, under = 0.16, grain = 0.05 })
	else
		s:put(if q.skin == "brick" then "brick" elseif q.skin == "stone" then "stone" else "plaster", function(b)
			House.skin(b, at, 0, top, edge, holes, function(x, y)
				local n = noise(x * 0.3 + w, y * 0.3, at.X * 0.1) * 0.16 + noise(x * 1.1, y * 1.1, 4) * 0.07
				-- darker near the ground and under the eave, where rain and dust sit
				local foot = 1 - 0.2 * math.clamp(1 - y / 3.5, 0, 1) - 0.1 * math.clamp(1 - (h - y) / 2, 0, 1)
				return vary(q.wall, (1 + n) * foot)
			end, 1.7)
		end, nil, { low = 1, high = 1, under = 0, grain = 0.02 })
	end
	local beams = q.beams
	if beams then
		s:put("wood", function(b)
			local function beam(x0: number, y0: number, x1: number, y1: number, thick: number?)
				local a, d = v2(x0, y0), v2(x1, y1)
				local l = (d - a).Magnitude
				b:box(
					v3(l, thick or 0.55, 0.34),
					0.08,
					at * cf((x0 + x1) / 2, (y0 + y1) / 2, 0.08) * ang(0, 0, math.atan2(y1 - y0, x1 - x0)),
					vary(beams, 0.86 + hash(x0, y1) * 0.28)
				)
			end
			for _, y in { 0.5, h * 0.5, h } do
				local e0, e1 = edge(y)
				for _, piece in { { e0, e1 } } do
					-- a beam stops at the openings
					local x = piece[1]
					local cuts: { House.Hole } = {}
					for _, o in holes do
						if y > o[3] - 0.2 and y < o[4] + 0.2 then
							table.insert(cuts, o)
						end
					end
					table.sort(cuts, function(i: House.Hole, j: House.Hole)
						return i[1] < j[1]
					end)
					for _, o in cuts do
						if o[1] - x > 0.5 then
							beam(x, y, o[1], y)
						end
						x = o[2]
					end
					if piece[2] - x > 0.5 then
						beam(x, y, piece[2], y)
					end
				end
			end
			local n = math.max(2, math.floor(w / 5 + 0.5))
			for i = 0, n do
				local x = -w / 2 + w * i / n
				local free = true
				for _, o in holes do
					free = free and (x < o[1] - 0.3 or x > o[2] + 0.3)
				end
				if free then
					beam(x, 0.4, x, h)
				end
				if i < n and (i == 0 or i == n - 1) then
					local up = if i == 0 then 1 else -1
					local a, d = x + 0.3, x + w / n - 0.3
					local hit = false
					for _, o in holes do
						hit = hit or (d > o[1] - 0.4 and a < o[2] + 0.4 and o[4] > h * 0.52)
					end
					if not hit then
						beam(if up == 1 then a else d, h * 0.53, if up == 1 then d else a, h * 0.97, 0.42)
					end
				end
			end
			if peak > 4 then
				local y = h + peak * 0.42
				local e0, e1 = edge(y)
				beam(e0, y, e1, y)
				beam(0, y, 0, h + peak)
			end
		end)
	end
	for _, o in list or {} do
		House.window(s, at * cf(o[1], o[2], 0), o[3], o[4], o[5])
	end
end

function Block.new(s: Set, at: CFrame, q: Options)
	Craft.rest()
	local w, h, d, peak = q.w, q.h, q.d, q.peak
	local along = q.along == true
	local over = q.over or 1.3
	wall(s, at, w, h, if along then 0 else peak, q, q.front, q.holes)
	local plain = table.clone(q)
	plain.beams = nil
	plain.row = 2.4
	wall(s, at * cf(0, 0, -d) * ang(0, pi, 0), w, h, if along then 0 else peak, plain, nil)
	for _, e in { -1, 1 } do
		wall(
			s,
			at * cf(e * w / 2, 0, -d / 2) * ang(0, e * pi / 2, 0),
			d,
			h,
			if along then peak else 0,
			if q.bare and q.bare[if e < 0 then "left" else "right"] then plain else q,
			if e < 0 then q.left else q.right
		)
	end
	-- corner boards on wood, a base of stones on all
	if q.skin == "clap" or not q.skin then
		s:put("wood", function(b)
			for _, e in { -1, 1 } do
				b:box(v3(0.7, h, 0.7), 0.1, at * cf(e * w / 2, h / 2, 0.06), q.trim)
				b:box(v3(0.7, h, 0.7), 0.1, at * cf(e * w / 2, h / 2, -d), q.trim)
			end
		end)
	end
	local base = q.base or 1.1
	if base > 0 then
		s:put("stone", function(b)
			for side = -1, 1 do
				local long = if side == 0 then w else d
				local f = if side == 0
					then at * cf(-w / 2, 0, 0.1)
					else at * cf(side * (w / 2 + 0.05), 0, 0) * ang(0, pi / 2, 0)
				local x, k = 0, 0
				while x < long do
					k += 1
					local l = math.min(1.4 + hash(k + w, side) * 1.7, long - x)
					local mid = x + l / 2
					local open = false
					if side == 0 then
						for _, o in q.holes or {} do
							open = open or (mid - w / 2 > o[1] - 0.4 and mid - w / 2 < o[2] + 0.4 and o[3] < 0.5)
						end
					end
					if not open and l > 0.25 then
						b:box(
							v3(l - 0.08, base + hash(k, 3) * 0.3, 0.7),
							0.16,
							f * cf(mid, base / 2 - 0.05, 0),
							vary(q.stones or Color3.fromRGB(176, 156, 150), 0.78 + hash(k, 4 + side) * 0.34)
						)
					end
					x += l
				end
			end
		end)
	end
	-- the roof
	s:put("wood", function(b)
		local span = if along then d else w
		local long = (if along then w else d) / 2 + over
		local mid = at * cf(0, 0, -d / 2) * (if along then ang(0, pi / 2, 0) else CFrame.identity)
		for _, e in { -1, 1 } do
			House.shingles(
				b,
				mid * ang(0, e * pi / 2, 0),
				{
					v2(h - over * 0.55, span / 2 + over * 1.15),
					v2(h + peak * 0.12, span / 2 * 0.93),
					v2(h + peak * 0.55, span / 4 + 0.2),
					v2(h + peak + 0.35, 0),
				},
				-long,
				long,
				q.roof,
				{ round = q.round, row = q.row and (q.row :: number) * 1.7 or 1.9, wide = 1.8, thick = 0.32 }
			)
			for _, z in { long - 0.15, -long + 0.15 } do
				local a, r = v3(e * (span / 2 + over * 0.9), h - over * 0.35, z), v3(0, h + peak + 0.05, z)
				b:box(v3(0.42, 0.95, (a - r).Magnitude + 0.3), 0.1, mid * CFrame.lookAt((a + r) / 2, r), q.trim)
			end
		end
		local n = math.ceil(long * 2 / 2.1)
		for i = 0, n - 1 do
			b:box(
				v3(1, 0.5, long * 2 / n + 0.1),
				0.2,
				mid * cf(0, h + peak + 0.55, long - (i + 0.5) * long * 2 / n),
				vary(q.roof[1], 0.76 + hash(i, 1) * 0.2)
			)
		end
	end, nil, { low = 0.82, high = 1.08, under = 0.3, grain = 0.06 })
end

-- a chimney that is not quite straight. at = where it comes out of the roof
function Block.chimney(s: Set, at: CFrame, tall: number, size: number, lean: number?, cols: { Color3 }?)
	s:put("plain", function(b)
		local path = {}
		local n = math.ceil(tall / 0.8)
		for i = 0, n do
			local t = i / n
			path[i + 1] = at * cf((lean or 0.4) * t * t, tall * t, 0) * ang(0, 0, -(lean or 0.4) * t * 0.12)
		end
		House.stack(
			b,
			path,
			function(t)
				return v2(size * (1 - t * 0.1), size * (1 - t * 0.1))
			end,
			cols or { Color3.fromRGB(176, 98, 78), Color3.fromRGB(150, 84, 72), Color3.fromRGB(196, 122, 90) },
			Color3.fromRGB(196, 176, 160)
		)
	end)
end

return Block
