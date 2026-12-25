--!strict
--!native
--[[ Draw: the pictures kids leave behind. Every family has its own hand (docs/look.md, "Every drawing shows who drew it"; the
settings are those of docs/pictures/drawings/styles.html), so after some trips one knows whose it is. No Roblox globals: a picture
is only numbers, scripts/draw_sheet.luau makes a sheet of them without Studio.

  Draw.make({ kid, home, kind, look }, w, h, rest?) -> (x, y) -> r, g, b      rest() is called often, so that it can wait
  Draw.badge(kind, colour, w, rest?) -> (x, y) -> r, g, b, a                  the round sticker: a head on the colour of the house ]]
local Draw = {}

type P = { number } -- x, y on a page 100 wide and 80 high
type Col = { number }
type Hand = {
	tool: string,
	w: number, -- line
	wob: number, -- how far it trembles
	skill: number, -- 0 a potato with legs, 1 a bus, 2 with details
	at: { number }, -- moved, moved, size, turned
	a: string,
	b: string,
	l: string,
	paper: string?,
	sx: number?,
	sy: number?,
	round: boolean?,
	extra: string?,
}
local HANDS: { [string]: Hand } = {
	fam_01 = {
		tool = "crayon",
		w = 8,
		wob = 3,
		skill = 1,
		at = { -10, 2, 1.2, -0.05 },
		a = "D65A4A",
		b = "F2A93C",
		l = "B8402F",
	},
	fam_02 = {
		tool = "pencil",
		w = 1.8,
		wob = 0.7,
		skill = 2,
		at = { 9, 8, 0.82, 0 },
		a = "6FA05A",
		b = "C98B4A",
		l = "4A4A48",
		sx = 1.1,
		sy = 0.9,
	},
	fam_03 = {
		tool = "felt",
		w = 4,
		wob = 1.6,
		skill = 1,
		at = { 6, 4, 0.88, 0.02 },
		a = "E07FB4",
		b = "8E6BC4",
		l = "C2458C",
		extra = "hearts",
	},
	fam_04 = {
		tool = "pencil",
		w = 1.8,
		wob = 0.8,
		skill = 1,
		at = { 58, 46, 0.36, 0 },
		a = "D9B44A",
		b = "8FA6B8",
		l = "5A5550",
	},
	fam_05 = {
		tool = "chalk",
		w = 3.4,
		wob = 1.3,
		skill = 2,
		at = { 7, 8, 0.86, 0 },
		a = "9C7AD0",
		b = "F4E08A",
		l = "EFE6FA",
		paper = "33294F",
		extra = "night",
	},
	fam_06 = {
		tool = "ink",
		w = 1.9,
		wob = 0,
		skill = 2,
		at = { 8, 8, 0.84, 0 },
		a = "C08A5A",
		b = "8C6A4F",
		l = "3B2F28",
		paper = "F3EFE2",
		extra = "ruler",
	},
	fam_07 = {
		tool = "water",
		w = 4,
		wob = 2,
		skill = 1,
		at = { 6, 6, 0.88, 0 },
		a = "3E8FB0",
		b = "8CC7D6",
		l = "2F6F8C",
	},
	fam_08 = {
		tool = "dots",
		w = 5,
		wob = 1,
		skill = 1,
		at = { 6, 6, 0.88, 0 },
		a = "2F7F6B",
		b = "A8C957",
		l = "23604F",
		sx = 0.95,
		sy = 1.08,
	},
	fam_09 = {
		tool = "paint",
		w = 6.5,
		wob = 3,
		skill = 0,
		at = { 8, 6, 0.86, 0 },
		a = "F08A3C",
		b = "F6C945",
		l = "D9661F",
	},
	fam_10 = {
		tool = "paint",
		w = 4,
		wob = 1,
		skill = 1,
		at = { 7, 8, 0.84, 0 },
		a = "F2B632",
		b = "6FC0CF",
		l = "D98F1E",
		paper = "DFF1F2",
		extra = "waves",
	},
	fam_11 = {
		tool = "felt",
		w = 4,
		wob = 1,
		skill = 1,
		at = { 7, 7, 0.86, 0 },
		a = "4FC0B5",
		b = "F29C8B",
		l = "2A8C84",
		round = true,
	},
	fam_12 = {
		tool = "pen",
		w = 2,
		wob = 1.2,
		skill = 1,
		at = { 7, 8, 0.86, 0 },
		a = "5470C6",
		b = "5470C6",
		l = "3E59B5",
		sx = 1.08,
		sy = 0.94,
		extra = "curls",
	},
	fam_13 = {
		tool = "cut",
		w = 2,
		wob = 1.6,
		skill = 1,
		at = { 7, 7, 0.86, 0 },
		a = "9A4F8E",
		b = "F0B24E",
		l = "5E2E57",
		paper = "F6E3D2",
		sx = 0.92,
		sy = 1.1,
	},
	fam_14 = {
		tool = "felt",
		w = 3.4,
		wob = 0.8,
		skill = 2,
		at = { 12, 4, 0.84, -0.13 },
		a = "4F9FD8",
		b = "F4CF3E",
		l = "23262E",
		extra = "speed",
	},
	fam_15 = {
		tool = "crayon",
		w = 4.6,
		wob = 2.4,
		skill = 1,
		at = { 7, 7, 0.86, 0.03 },
		a = "B8743A",
		b = "7E9B4B",
		l = "6B3F1C",
		sx = 0.86,
		sy = 1.08,
		extra = "oops",
	},
}
-- Lantern House: many kids, each with a hand of its own. The colour of the house comes back in all of them
local TOOLS = { "crayon", "felt", "water", "pencil", "paint", "chalk" }
local INKS = { "3E6FA8", "A8485A", "4F8A5B", "7A5BA8", "B0622E", "2F7F86" }
local FUR: { [string]: string } = {
	hare = "C9A07A",
	fox = "F3EEE8",
	hedgehog = "B98A5E",
	duckling = "F4C542",
	mouse = "B9B2B0",
	owl = "A98458",
	cat = "E3A15C",
	frog = "7DB061",
	goldfish = "F2A23A",
	pufferfish = "EBC45A",
	seahorse = "E58FA0",
}
Draw.HANDS, Draw.FUR = HANDS, FUR
Draw.TOPICS = { "bus", "house", "family", "storm", "you", "whale" }

local floor, max, min, sin, cos, sqrt, pi, noise =
	math.floor, math.max, math.min, math.sin, math.cos, math.sqrt, math.pi, math.noise

local function hex(s: string): Col
	return {
		(tonumber(string.sub(s, 1, 2), 16) :: number) / 255,
		(tonumber(string.sub(s, 3, 4), 16) :: number) / 255,
		(tonumber(string.sub(s, 5, 6), 16) :: number) / 255,
	}
end
Draw.hex = hex
-- the same number for the same place: 0 to 1
local function grain(x: number, y: number, seed: number): number
	return (sin(x * 12.9898 + y * 78.233 + seed * 37.719) * 43758.5453) % 1
end

local function ell(x: number, y: number, a: number, b: number, n: number?): { P }
	local list = {}
	local k = n or 22
	for i = 0, k - 1 do
		list[i + 1] = { x + cos(i / k * 2 * pi) * a, y + sin(i / k * 2 * pi) * b }
	end
	return list
end

local Page = {}
Page.__index = Page
function Page.new(hand: Hand, w: number, h: number, seed: number, rest: () -> ())
	local paper = hex(hand.paper or "FBF3E0")
	local n = w * h
	local self = setmetatable({
		hand = hand,
		w = w,
		h = h,
		T = w / 100,
		seed = seed,
		rest = rest,
		r = table.create(n, paper[1]),
		g = table.create(n, paper[2]),
		b = table.create(n, paper[3]),
	}, Page)
	for i = 0, n - 1 do
		local k = 0.985 + 0.03 * grain(i % w, i // w, 1)
		self.r[i + 1] *= k
		self.g[i + 1] *= k
		self.b[i + 1] *= k
	end
	return self
end
type Page = any

-- from the page to the pixels, the way this kid holds it
function Page.put(self: Page, p: P): P
	local h: Hand = self.hand
	local x, y = (p[1] - 50) * (h.sx or 1), (p[2] - 40) * (h.sy or 1)
	local s, t = h.at[3], h.at[4]
	local X = (x * cos(t) - y * sin(t)) * s + 50 * s + h.at[1]
	local Y = (x * sin(t) + y * cos(t)) * s + 40 * s + h.at[2]
	return { X * self.T, Y * self.T }
end
function Page.dab(self: Page, x: number, y: number, col: Col, k: number)
	if x < 0 or y < 0 or x >= self.w or y >= self.h then
		return
	end
	local i = y * self.w + x + 1
	self.r[i] += (col[1] - self.r[i]) * k
	self.g[i] += (col[2] - self.g[i]) * k
	self.b[i] += (col[3] - self.b[i]) * k
end
-- more points than it was given, and they tremble
function Page.shaky(self: Page, points: { P }, closed: boolean?): { P }
	local h: Hand = self.hand
	local src: { P } = {}
	for i, p in points do
		src[i] = self:put(p)
	end
	if closed then
		table.insert(src, src[1])
	end
	self.seed += 1
	local out: { P } = {}
	local wob = h.wob * self.T * 0.55
	local d = 0
	for i = 2, #src do
		local a, b = src[i - 1], src[i]
		local long = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
		local n = max(1, floor(long / 4))
		for k = 0, n - 1 do
			local t = k / n
			d += long / n
			table.insert(out, {
				a[1] + (b[1] - a[1]) * t + noise(d * 0.05, self.seed * 0.7, 1.3) * wob * 2,
				a[2] + (b[2] - a[2]) * t + noise(d * 0.05, self.seed * 0.7, 7.9) * wob * 2,
			})
		end
	end
	table.insert(out, if closed and out[1] then out[1] else src[#src])
	return out
end

function Page.line(self: Page, points: { P }, col: Col?, closed: boolean?, k: number?)
	self.rest()
	local h: Hand = self.hand
	local tool, T = h.tool, self.T
	local c = col or hex(h.l)
	local w = max(h.w * (k or 1) * T * 0.3 * (if h.at[3] < 0.5 then 0.9 else 1), 0.75)
	if tool == "water" then
		w *= 1.35
	elseif tool == "cut" then
		w *= 0.6
	end
	local list = self:shaky(points, closed)
	if tool == "dots" then
		local d, last = 99, list[1]
		for _, p in list do
			d += sqrt((p[1] - last[1]) ^ 2 + (p[2] - last[2]) ^ 2)
			last = p
			if d > w * 1.9 then
				d = 0
				self:spot(p[1], p[2], w * 1.05, c, 0.85)
			end
		end
		return
	end
	-- every pixel only once for the whole line, or its joints would be darker
	local seen: { [number]: number } = {}
	for i = 2, #list do
		local a, b = list[i - 1], list[i]
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local ll = max(dx * dx + dy * dy, 1e-6)
		for y = floor(min(a[2], b[2]) - w), floor(max(a[2], b[2]) + w) do
			for x = floor(min(a[1], b[1]) - w), floor(max(a[1], b[1]) + w) do
				local px, py = x + 0.5 - a[1], y + 0.5 - a[2]
				local t = min(1, max(0, (px * dx + py * dy) / ll))
				local dist = sqrt((px - dx * t) ^ 2 + (py - dy * t) ^ 2)
				local on = min(1, max(0, w / 2 + 0.5 - dist))
				local key = y * 4096 + x
				if on > (seen[key] or 0) then
					seen[key] = on
				end
			end
		end
	end
	for key, on in seen do
		local x, y = key % 4096, key // 4096
		local alpha = on
			* (
				if tool == "crayon" or tool == "chalk"
					then (if grain(x, y, 3) < 0.24 then 0.25 else 0.9)
					elseif tool == "pencil" then 0.78
					elseif tool == "water" then 0.45
					else 0.95
			)
		self:dab(x, y, c, alpha)
	end
end
function Page.spot(self: Page, cx: number, cy: number, r: number, col: Col, k: number)
	for y = floor(cy - r), floor(cy + r) do
		for x = floor(cx - r), floor(cx + r) do
			local d = sqrt((x + 0.5 - cx) ^ 2 + (y + 0.5 - cy) ^ 2)
			self:dab(x, y, col, k * min(1, max(0, r + 0.5 - d)))
		end
	end
end

local function inside(list: { P }, x: number, y: number): boolean
	local k = false
	local j = #list
	for i = 1, #list do
		local a, c = list[i], list[j]
		if (a[2] > y) ~= (c[2] > y) and x < (c[1] - a[1]) * (y - a[2]) / (c[2] - a[2]) + a[1] then
			k = not k
		end
		j = i
	end
	return k
end
function Page.fill(self: Page, points: { P }, col: Col)
	self.rest()
	local h: Hand = self.hand
	local tool = h.tool
	if tool == "pen" then
		return
	end
	local list = self:shaky(points, true)
	local x0: number, x1: number, y0: number, y1: number = math.huge, -math.huge, math.huge, -math.huge
	for _, p in list do
		x0, x1, y0, y1 = min(x0, p[1]), max(x1, p[1]), min(y0, p[2]), max(y1, p[2])
	end
	local T = self.T
	local soft: Col = { col[1] * 1.08, col[2] * 1.08, col[3] * 1.08 }
	if tool == "dots" then
		local s = h.w * T * 0.42
		for y = y0, y1 :: number, s do
			for x = x0, x1, s do
				if inside(list, x, y) then
					self:spot(x + (grain(x, y, 5) - 0.5) * 2, y + (grain(y, x, 6) - 0.5) * 2, s * 0.52, col, 0.8)
				end
			end
		end
		return
	end
	local gap: number = if tool == "pencil" then 2.6 else 4.2
	for y = floor(y0), floor(y1 :: number) do
		if y % 24 == 0 then
			self.rest()
		end
		for x = floor(x0), floor(x1) do
			if x < 0 or y < 0 or x >= self.w or y >= self.h or not inside(list, x + 0.5, y + 0.5) then
				continue
			end
			local slant = (x + y * 0.8 + noise(x * 0.06, y * 0.06, 2) * 3) / (gap * T * 0.72) % 1
			local k = 0.95
			local c = col
			if tool == "crayon" or tool == "chalk" then
				k = if grain(x, y, 8) < 0.3 then 0.12 else 0.62 + 0.2 * sin(slant * 2 * pi)
			elseif tool == "pencil" then
				k = if slant < 0.42 then 0.7 else 0.14
			elseif tool == "felt" then
				k = if slant < 0.7 then 0.82 else 0.5
			elseif tool == "ink" then
				k = 0.55
			elseif tool == "water" then
				k = 0.42 + 0.22 * noise(x * 0.04, y * 0.04, 5)
			elseif tool == "paint" then
				c = if noise(x * 0.02, y * 0.22, 4) > 0.05 then soft else col
			end
			self:dab(x, y, c, k)
		end
	end
end
function Page.shape(self: Page, points: { P }, col: Col?, line: Col?, k: number?)
	if col then
		self:fill(points, col)
	end
	if self.hand.tool ~= "cut" or not col then
		self:line(points, line, true, k)
	end
end
function Page.box(self: Page, x: number, y: number, w: number, h: number): { P }
	if self.hand.round then
		return ell(x + w / 2, y + h / 2, w * 0.56, h * 0.58, 26)
	end
	return { { x, y }, { x + w, y }, { x + w, y + h }, { x, y + h } }
end

-- a head with the ears of its kind. Two dots and a small mouth are enough
local EARS: { [string]: (Page, number, number, number, Col, Col?) -> () } = {
	hare = function(p, x, y, r, c, l)
		p:shape(ell(x - r * 0.42, y - r * 1.55, r * 0.24, r * 0.85, 14), c, l, 0.7)
		p:shape(ell(x + r * 0.42, y - r * 1.55, r * 0.24, r * 0.85, 14), c, l, 0.7)
	end,
	fox = function(p, x, y, r, c, l)
		for _, s in { -1, 1 } do
			p:shape({
				{ x + s * r * 0.9, y - r * 0.4 },
				{ x + s * r * 0.85, y - r * 1.5 },
				{ x + s * r * 0.15, y - r * 0.9 },
			}, c, l, 0.7)
		end
	end,
	hedgehog = function(p, x, y, r, _, l)
		for i = -4, 4 do
			local a = i * 0.36
			p:line(
				{ { x + sin(a) * r, y - cos(a) * r }, { x + sin(a) * r * 1.5, y - cos(a) * r * 1.5 } },
				l,
				false,
				0.8
			)
		end
	end,
	duckling = function(p, x, y, r, _, l)
		p:line({ { x, y - r }, { x - r * 0.2, y - r * 1.5 } }, l, false, 0.7)
		p:line({ { x, y - r }, { x + r * 0.3, y - r * 1.4 } }, l, false, 0.7)
	end,
	mouse = function(p, x, y, r, c, l)
		p:shape(ell(x - r * 0.85, y - r * 0.8, r * 0.5, r * 0.5, 14), c, l, 0.7)
		p:shape(ell(x + r * 0.85, y - r * 0.8, r * 0.5, r * 0.5, 14), c, l, 0.7)
	end,
	frog = function(p, x, y, r, c, l)
		p:shape(ell(x - r * 0.5, y - r * 0.95, r * 0.34, r * 0.34, 12), c, l, 0.7)
		p:shape(ell(x + r * 0.5, y - r * 0.95, r * 0.34, r * 0.34, 12), c, l, 0.7)
	end,
}
EARS.cat = EARS.fox
EARS.owl = EARS.fox
local DARK: Col = { 0.17, 0.13, 0.13 }
function Page.head(self: Page, x: number, y: number, r: number, kind: string, line: Col?)
	local c = hex(FUR[kind] or "D8B48C")
	local e = EARS[kind]
	if e then
		e(self, x, y, r, c, line)
	end
	self:shape(ell(x, y, r, r * 0.94, 20), c, line, 0.7)
	local a, b, m =
		self:put({ x - r * 0.36, y - r * 0.05 }),
		self:put({ x + r * 0.36, y - r * 0.05 }),
		max(r * self.T * self.hand.at[3] * 0.15, 0.8)
	self:spot(a[1], a[2], m, DARK, 1)
	self:spot(b[1], b[2], m, DARK, 1)
	if kind == "duckling" then
		self:fill(ell(x, y + r * 0.36, r * 0.42, r * 0.2, 12), hex("E8762E"))
	else
		local mouth = {}
		for i = 0, 6 do
			local t = i / 6 * 2 - 1
			mouth[i + 1] = { x + t * r * 0.36, y + r * (0.55 - t * t * 0.18) }
		end
		self:line(mouth, DARK, false, 0.45)
	end
end
function Page.sun(self: Page, x: number, y: number, r: number, col: Col)
	self:shape(ell(x, y, r, r, 16), col, col, 0.6)
	for i = 0, 7 do
		local a = i / 8 * 2 * pi
		self:line(
			{ { x + cos(a) * r * 1.5, y + sin(a) * r * 1.5 }, { x + cos(a) * r * 2.1, y + sin(a) * r * 2.1 } },
			col,
			false,
			0.6
		)
	end
end
function Page.curl(self: Page, x: number, y: number, r: number, col: Col?)
	local list = {}
	for i = 0, 26 do
		local k = i / 26
		list[i + 1] = { x + cos(k * 13) * r * (1 - k * 0.88), y + sin(k * 13) * r * (1 - k * 0.88) }
	end
	self:line(list, col, false, 0.8)
end

local TOPIC: { [string]: (Page, any, Col, Col) -> () } = {}
function TOPIC.bus(p, o, a, b)
	if p.hand.skill == 0 then
		-- the bus has a face and legs
		p:shape(ell(50, 38, 36, 21, 24), a)
		for _, x in { 26, 42, 58, 74 } do
			p:line({ { x, 56 }, { x + 1, 72 }, { x + 6, 73 } })
		end
		for _, x in { 38, 62 } do
			local q = p:put({ x, 32 })
			p:spot(q[1], q[2], 2.6 * p.T, DARK, 1)
		end
		p:line({ { 40, 43 }, { 46, 48 }, { 55, 48 }, { 60, 43 } }, DARK, false, 0.6)
		p:sun(88, 11, 6, b)
		return
	end
	p:shape(p:box(8, 20, 72, 38), a)
	if not p.hand.round then
		p:shape({ { 80, 36 }, { 92, 39 }, { 93, 58 }, { 80, 58 } }, a)
	end
	local n = if p.hand.skill >= 2 then 4 else 3
	local wide = 62 / n
	local kinds = { o.kind, "fox", "hare", "duckling", "hedgehog" }
	for i = 1, n do
		local x = 12 + (i - 1) * wide
		p:shape(p:box(x, 25, wide - 4, 14), hex("FFF6DC"), nil, 0.7)
		if i < n or n == 4 then
			p:head(x + wide / 2 - 2, 33.5, 4.6, kinds[(i + o.look - 2) % #kinds + 1])
		end
	end
	for _, x in { 24, 72 } do
		p:shape(ell(x, 59, 8, 8, 18), hex("4A3F48"))
		p:shape(ell(x, 59, 2.8, 2.8, 10), b, nil, 0.4)
	end
	if p.hand.skill >= 2 then
		p:line({ { 9, 46 }, { 79, 46 } }, b, false, 1.1)
	end
	p:line({ { 0, 69 }, { 50, 68 }, { 100, 69 } }, b, false, 0.8)
	p:sun(88, 11, 6, b)
end
function TOPIC.house(p, o, a, b)
	p:shape(p:box(28, 36, 40, 32), a)
	p:shape(if p.hand.round then ell(48, 28, 28, 13) else { { 22, 37 }, { 48, 12 }, { 74, 37 } }, b)
	p:shape(p:box(43, 50, 11, 18), hex("7A4B32"), nil, 0.7)
	for _, x in { 32, 58 } do
		p:shape(p:box(x, 42, 8, 8), hex("FFE08A"), nil, 0.6)
	end
	p:line({ { 62, 22 }, { 62, 10 }, { 67, 10 }, { 67, 26 } })
	p:curl(74, 6, 4)
	p:head(83, 56, 6.5, o.kind)
	p:line({ { 83, 62 }, { 83, 70 } })
	p:line({ { 0, 70 }, { 40, 69 }, { 100, 71 } }, hex("7E9B4B"))
end
function TOPIC.family(p, o, a, b)
	local list = { { 22, 34, 10.5 }, { 48, 32, 11.5 }, { 72, 44, 7.5 }, { 88, 48, 6 } }
	for i, q in if p.hand.skill == 0 then { list[2], list[3] } else list do
		local x, y, r = q[1], q[2], q[3]
		if p.hand.skill == 0 then
			p:line({ { x - 3, y + r }, { x - 4, y + r * 2.6 } })
			p:line({ { x + 3, y + r }, { x + 4, y + r * 2.6 } })
		else
			p:shape(
				{ { x - r * 0.6, y + r }, { x + r * 0.6, y + r }, { x + r, 70 }, { x - r, 70 } },
				if i % 2 == 1 then a else b
			)
		end
		p:head(x, y, r, o.kind)
	end
	p:line({ { 0, 72 }, { 100, 72 } }, hex("7E9B4B"), false, 0.8)
end
function TOPIC.storm(p, o, a, b)
	local cloud = hex("6E6A8C")
	for _, q in { { 30, 22, 17, 11 }, { 52, 17, 20, 13 }, { 74, 23, 16, 10 } } do
		p:shape(ell(q[1], q[2], q[3], q[4], 20), cloud, hex("4B4766"))
	end
	for _, q in { { 44, 14 }, { 60, 14 } } do
		local s = p:put({ q[1], q[2] })
		p:spot(s[1], s[2], 1.8 * p.T, DARK, 1)
	end
	p:line({ { 46, 23 }, { 52, 19 }, { 58, 23 } }, DARK, false, 0.6)
	p:shape(
		{ { 56, 32 }, { 46, 46 }, { 53, 46 }, { 48, 60 }, { 63, 42 }, { 56, 42 }, { 62, 32 } },
		hex("F6CF3E"),
		nil,
		0.6
	)
	for i = 0, 5 do
		p:line({ { 14 + i * 14, 38 + i % 2 * 5 }, { 11 + i * 14, 45 + i % 2 * 5 } }, hex("5E8FC0"), false, 0.7)
	end
	p:shape(p:box(12, 56, 26, 12), a)
	p:shape(ell(18, 69, 3, 3, 12), hex("4A3F48"), nil, 0.6)
	p:shape(ell(32, 69, 3, 3, 12), hex("4A3F48"), nil, 0.6)
	p:head(82, 60, 6, o.kind)
	p:line({ { 0, 73 }, { 100, 73 } }, b, false, 0.8)
end
-- whoever drives the bus: big, in a yellow coat, holding a small paw
function TOPIC.you(p, o, a, b)
	p:shape({ { 34, 36 }, { 58, 36 }, { 64, 68 }, { 28, 68 } }, hex("F6C22E"))
	p:shape(ell(46, 25, 14, 13, 22), a)
	p:shape(ell(36, 13, 4.5, 4.5, 12), a, nil, 0.8)
	p:shape(ell(56, 13, 4.5, 4.5, 12), a, nil, 0.8)
	for _, x in { 41, 51 } do
		local s = p:put({ x, 24 })
		p:spot(s[1], s[2], 1.7 * p.T, DARK, 1)
	end
	p:line({ { 40, 30 }, { 46, 33 }, { 52, 30 } }, DARK, false, 0.6)
	p:line({ { 60, 44 }, { 70, 54 } })
	p:line({ { 71, 54 }, { 78, 58 } })
	p:shape({ { 79, 57 }, { 87, 57 }, { 89, 69 }, { 77, 69 } }, b)
	p:head(83, 49, 7.5, o.kind)
	p:line({ { 0, 71 }, { 100, 71 } }, hex("7E9B4B"), false, 0.8)
end
function TOPIC.whale(p, o, a, b)
	local body = {}
	for i = 0, 20 do
		local t = i / 20 * pi
		body[i + 1] = { 44 - cos(t) * 32, 50 - sin(t) * 27 }
	end
	for _, q in { { 80, 46 }, { 92, 30 }, { 95, 44 }, { 88, 54 }, { 70, 62 }, { 30, 63 }, { 13, 57 } } do
		table.insert(body, q)
	end
	p:shape(body, a)
	local s = p:put({ 26, 44 })
	p:spot(s[1], s[2], 2 * p.T, DARK, 1)
	p:line({ { 17, 52 }, { 24, 55 }, { 32, 53 } }, DARK, false, 0.6)
	p:line({ { 44, 22 }, { 44, 12 }, { 38, 7 } }, hex("5E8FC0"))
	p:line({ { 44, 12 }, { 50, 7 } }, hex("5E8FC0"))
	p:head(62, 18, 5.5, o.kind)
	local wave = {}
	for i = 0, 24 do
		wave[i + 1] = { i * 100 / 24, 69 + sin(i * 1.3) * 2 }
	end
	p:line(wave, b)
end

function Draw.hand(o: any): Hand
	local own = HANDS[o.home]
	local n = tonumber(string.sub(o.kid, 5)) or 1
	if own then
		-- brothers and sisters: the same colours, every other one is younger and its hand shakes more
		if n % 3 == 0 and own.wob > 0 then
			local young = table.clone(own)
			young.wob, young.w = own.wob * 1.6 + 0.6, own.w * 1.15
			young.skill = max(own.skill - 1, if own.skill == 0 then 0 else 1)
			return young
		end
		return own
	end
	local tool = TOOLS[n % #TOOLS + 1]
	return {
		tool = tool,
		w = if tool == "pencil" then 2 else 4.2,
		wob = 1 + n % 3,
		skill = 1 + n % 2,
		at = { 6 + n % 4, 7, 0.86, (n % 5 - 2) * 0.03 },
		a = INKS[n % #INKS + 1],
		b = "E9B44C",
		l = if tool == "chalk" then "F3ECDC" else INKS[(n + 3) % #INKS + 1],
		paper = if tool == "chalk" then "34405C" else nil,
	}
end

function Draw.make(o: any, w: number, h: number, rest: (() -> ())?): (number, number) -> (number, number, number)
	local hand = Draw.hand(o)
	local wait_ = rest or function() end
	local p: Page = Page.new(hand, w, h, o.look * 17 + (tonumber(string.sub(o.kid, 5)) or 0) * 5, wait_)
	local a, b = hex(hand.a), hex(hand.b)
	local topic = Draw.TOPICS[(o.look - 1) % #Draw.TOPICS + 1]
	TOPIC[topic](p, o, a, b)
	local extra = hand.extra
	if extra == "hearts" or extra == "curls" then
		for i = 0, 2 do
			if extra == "curls" then
				p:curl(12 + i * 13, 8 + i % 2 * 3, 4)
			else
				local x, y, list = 10 + i * 12, 9 + i % 2 * 3, {}
				for k = 0, 15 do
					local t = k / 16 * 2 * pi
					list[k + 1] = {
						x + 4 * sin(t) ^ 3,
						y - 4 * (0.81 * cos(t) - 0.31 * cos(2 * t) - 0.125 * cos(3 * t)),
					}
				end
				p:shape(list, hex("E0568C"), nil, 0.5)
			end
		end
	elseif extra == "night" then
		for i = 0, 4 do
			local x, y = 8 + i * 13, 7 + (i * 7) % 11
			p:line({ { x - 2, y }, { x + 2, y } }, b, false, 0.6)
			p:line({ { x, y - 2 }, { x, y + 2 } }, b, false, 0.6)
		end
	elseif extra == "ruler" then
		p:line({ { 8, 76 }, { 80, 76 } }, nil, false, 0.6)
		for i = 0, 6 do
			p:line({ { 8 + i * 12, 74 }, { 8 + i * 12, 78 } }, nil, false, 0.6)
		end
	elseif extra == "waves" then
		for i = 0, 1 do
			local list = {}
			for k = 0, 20 do
				list[k + 1] = { k * 5, 6 + i * 6 + sin(k * 1.1 + i) * 1.6 }
			end
			p:line(list, b, false, 0.6)
		end
	elseif extra == "speed" then
		for i = 0, 3 do
			p:line({ { -8, 26 + i * 9 }, { 2 - i % 2 * 3, 26 + i * 9 } }, nil, false, 0.9)
		end
	elseif extra == "oops" then
		p:shape(ell(12, 11, 6, 5, 12), b, nil, 0.7)
		for i = 0, 3 do
			p:line({ { 4, 5 + i * 4 }, { 20, 8 + i * 3 } }, nil, false, 0.8)
		end
	end
	local r, g, bl = p.r, p.g, p.b
	return function(x: number, y: number): (number, number, number)
		local i = min(h - 1, max(0, floor(y))) * w + min(w - 1, max(0, floor(x))) + 1
		return r[i], g[i], bl[i]
	end
end

-- a round sticker: the head of its kind on the colour of its house, a white edge
function Draw.badge(
	kind: string,
	colour: string,
	w: number,
	rest: (() -> ())?
): (number, number) -> (number, number, number, number)
	local hand: Hand = {
		tool = "ink",
		w = 2,
		wob = 0,
		skill = 1,
		at = { 0, 0, 1, 0 },
		a = colour,
		b = colour,
		l = "3A2A26",
		paper = colour,
	}
	local p: Page = Page.new(hand, w, w, 3, rest or function() end)
	p.hand = table.clone(hand)
	p.hand.tool = "paint"
	-- the page is 100 wide: the middle is 50, 50
	p:head(50, 56, if kind == "hare" then 22 else 27, kind, hex("3A2A26"))
	return function(x: number, y: number): (number, number, number, number)
		local d = sqrt((x - w / 2) ^ 2 + (y - w / 2) ^ 2) / (w / 2)
		if d > 0.84 then
			return 0.99, 0.97, 0.92, 1
		end
		local i = min(w - 1, max(0, floor(y))) * w + min(w - 1, max(0, floor(x))) + 1
		return p.r[i], p.g[i], p.b[i], 1
	end
end

return Draw
