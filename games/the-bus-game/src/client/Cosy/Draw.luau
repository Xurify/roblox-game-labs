--!strict
--!native
--[[ Draw: the pictures kids leave behind. Every family has its own hand (docs/look.md, "Every drawing shows who drew it"; the
settings are those of docs/pictures/drawings/styles.html), so after some trips one knows whose it is. No Roblox globals: a picture
is only numbers, scripts/draw_sheet.luau makes a sheet of them without Studio.

  Draw.make({ kid, home, kind, look }, w, h, rest?) -> (x, y) -> r, g, b      rest() is called often, so that it can wait
      more in the first table, all may be missing (Sim/Picture says what is on a picture of this trip):
      art = Picture.read(word), colour, number = of the house on it, of = in how many steps it grows, upto = how many are done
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
-- a = the colour of the house (tests/cosy.spec.luau compares it with Town)
local HANDS: { [string]: Hand } = {
	fam_01 = {
		tool = "crayon",
		w = 9,
		wob = 4,
		skill = 1,
		at = { -10, 2, 1.2, -0.05 },
		a = "934A5D",
		b = "F2A93C",
		l = "74313F",
	},
	fam_02 = {
		tool = "pencil",
		w = 1.8,
		wob = 0.7,
		skill = 2,
		at = { 9, 8, 0.82, 0 },
		a = "46B67A",
		b = "C98B4A",
		l = "4A4A48",
		sx = 1.1,
		sy = 0.9,
	},
	fam_03 = {
		tool = "felt",
		w = 5,
		wob = 1.6,
		skill = 1,
		at = { 6, 4, 0.88, 0.02 },
		a = "C994C4",
		b = "8E6BC4",
		l = "C2458C",
		extra = "hearts",
	},
	fam_04 = {
		tool = "pencil",
		w = 1.6,
		wob = 0.8,
		skill = 1,
		at = { 45, 39, 0.48, 0 },
		a = "BFBCFB",
		b = "8FA6B8",
		l = "5A5550",
	},
	fam_05 = {
		tool = "chalk",
		w = 4.5,
		wob = 1.3,
		skill = 2,
		at = { 7, 8, 0.86, 0 },
		a = "336599",
		b = "F4E08A",
		l = "EFE6FA",
		paper = "33294F",
		extra = "night",
	},
	fam_06 = {
		tool = "ink",
		w = 2.2,
		wob = 0,
		skill = 3,
		at = { 8, 8, 0.84, 0 },
		a = "654E14",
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
		a = "9B87F0",
		b = "8CC7D6",
		l = "2F6F8C",
	},
	fam_08 = {
		tool = "dots",
		w = 8,
		wob = 1,
		skill = 1,
		at = { 6, 6, 0.88, 0 },
		a = "3A9568",
		b = "A8C957",
		l = "23604F",
		sx = 0.95,
		sy = 1.08,
	},
	fam_09 = {
		tool = "paint",
		w = 9,
		wob = 4,
		skill = 0,
		at = { 8, 6, 0.86, 0 },
		a = "C75C07",
		b = "F6C945",
		l = "D9661F",
	},
	fam_10 = {
		tool = "paint",
		w = 5,
		wob = 1,
		skill = 1,
		at = { 7, 8, 0.84, 0 },
		a = "EBC12A",
		b = "6FC0CF",
		l = "D98F1E",
		paper = "DFF1F2",
		extra = "waves",
	},
	fam_11 = {
		tool = "felt",
		w = 5,
		wob = 1,
		skill = 1,
		at = { 7, 7, 0.86, 0 },
		a = "7DD9BB",
		b = "F29C8B",
		l = "2A8C84",
		round = true,
	},
	fam_12 = {
		tool = "pen",
		w = 2.4,
		wob = 1.2,
		skill = 1,
		at = { 7, 8, 0.86, 0 },
		a = "7C5CD3",
		b = "7C5CD3",
		l = "6546BE",
		sx = 1.08,
		sy = 0.94,
		extra = "curls",
	},
	fam_13 = {
		tool = "cut",
		w = 3,
		wob = 1.6,
		skill = 1,
		at = { 7, 7, 0.86, 0 },
		a = "89185D",
		b = "F0B24E",
		l = "5E2E57",
		paper = "F6E3D2",
		sx = 0.92,
		sy = 1.1,
	},
	fam_14 = {
		tool = "felt",
		w = 5,
		wob = 0.8,
		skill = 2,
		at = { 12, 4, 0.84, -0.13 },
		a = "374093",
		b = "F4CF3E",
		l = "23262E",
		extra = "speed",
	},
	fam_15 = {
		tool = "crayon",
		w = 5,
		wob = 2.4,
		skill = 1,
		at = { 7, 7, 0.86, 0.03 },
		a = "A977B0",
		b = "7E9B4B",
		l = "6B3F1C",
		sx = 0.86,
		sy = 1.08,
		extra = "oops",
	},
	fam_16 = {
		tool = "chalk",
		w = 4,
		wob = 1,
		skill = 2,
		at = { 6, 8, 0.86, 0.02 },
		a = "C4F4FA",
		b = "F2A488",
		l = "E8F6F6",
		paper = "24475C", -- its colour is too pale for white paper
		extra = "waves",
	},
	fam_17 = {
		tool = "crayon",
		w = 6,
		wob = 2,
		skill = 1,
		at = { 6, 7, 0.88, -0.02 },
		a = "5C1A10",
		b = "F4CF3E",
		l = "3A1A12",
		sx = 1.06,
		extra = "curls",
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
	cow = "F6EFE2",
	shark = "8FA9BA",
}
-- the crew, in the colours of their fur
local CREW: { [string]: string } = {
	bear = "A6683E",
	goose = "FAF6EC",
	toad = "86AC52",
	badger = "6E6A74",
	goat = "ECDCC2",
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
		n = 0, -- lines and surfaces so far ...
		most = math.huge, -- ... and up to where they are on the paper already
		jerks = {} :: { any },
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

-- One more line or surface. false = the kid has not got that far. What it makes of a jerk comes in between, some lines later
function Page.next(self: Page): boolean
	if self.free then
		return true
	end
	self.n += 1
	for _, j in self.jerks do
		if j.tip and not j.done and self.n > j.later and self.n <= self.most then
			self:makes(j)
		end
	end
	return self.n <= self.most
end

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
-- the bus shook: this very line shoots off and comes back
function Page.jolt(self: Page, list: { P }): { P }
	if self.free then
		return list
	end
	for _, j in self.jerks do
		if not j.tip and self.n > j.at and #list > 1 then
			local far = (if j.hard > 1 then 27 else 17) * self.T
			local at = #list // 2 + 1
			local p = list[at]
			local a = (j.way + 0.5) / 8 * 2 * pi
			-- never off the page: then nobody would see it
			local x, y = p[1] + cos(a) * far, p[2] + sin(a) * far
			if x < 4 or x > self.w - 4 then
				x = p[1] - cos(a) * far
			end
			if y < 4 or y > self.h - 4 then
				y = p[2] - sin(a) * far
			end
			j.tip = { x, y }
			local out = table.move(list, 1, at, 1, {})
			local side = far * 0.12
			table.insert(out, { (p[1] + x) / 2 - sin(a) * side, (p[2] + y) / 2 + cos(a) * side })
			table.insert(out, { x, y })
			table.insert(out, { (p[1] + x) / 2 + sin(a) * side, (p[2] + y) / 2 - cos(a) * side })
			return table.move(list, at, #list, #out + 1, out)
		end
	end
	return list
end

function Page.line(self: Page, points: { P }, col: Col?, closed: boolean?, k: number?)
	if not self:next() then
		return
	end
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
	local list = self:jolt(self:shaky(points, closed))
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
	if self.n > self.most then
		return
	end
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
	if not self:next() then
		return
	end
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
	-- one soft fin on top that leans back, and two small ones at the cheeks
	shark = function(p, x, y, r, c, l)
		p:shape({
			{ x - r * 0.5, y - r * 0.7 },
			{ x - r * 0.22, y - r * 1.25 },
			{ x + r * 0.2, y - r * 1.5 },
			{ x + r * 0.42, y - r * 1.42 },
			{ x + r * 0.34, y - r * 1.1 },
			{ x + r * 0.46, y - r * 0.7 },
		}, c, l, 0.7)
		for _, s in { -1, 1 } do
			p:shape(
				{ { x + s * r * 0.8, y }, { x + s * r * 1.45, y + r * 0.5 }, { x + s * r * 0.8, y + r * 0.55 } },
				c,
				l,
				0.7
			)
		end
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
function EARS.cow(p, x, y, r, c, l)
	for _, s in { -1, 1 } do
		p:shape(ell(x + s * r * 1.12, y - r * 0.42, r * 0.36, r * 0.2, 12), c, l, 0.7)
		p:line({
			{ x + s * r * 0.45, y - r * 0.85 },
			{ x + s * r * 0.75, y - r * 1.15 },
			{ x + s * r * 0.66, y - r * 1.45 },
		}, hex("B98A5E"), false, 0.9)
	end
end
function EARS.shark(p, x, y, r, c, l)
	p:shape({ { x - r * 0.35, y - r * 0.8 }, { x + r * 0.5, y - r * 1.55 }, { x + r * 0.42, y - r * 0.8 } }, c, l, 0.7)
end
-- fish: a fin on each side, and the bowl around all of it
function EARS.goldfish(p, x, y, r, c, l)
	for _, s in { -1, 1 } do
		p:shape({
			{ x + s * r * 0.85, y },
			{ x + s * r * 1.4, y - r * 0.4 },
			{ x + s * r * 1.4, y + r * 0.45 },
		}, c, l, 0.7)
	end
end
EARS.pufferfish, EARS.seahorse = EARS.goldfish, EARS.goldfish
Draw.EARS = EARS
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

-- one of the crew: big round head, the ears of its kind, a small mouth
function Page.beast(self: Page, x: number, y: number, r: number, animal: string?)
	local fur = hex(CREW[animal or ""] or CREW.bear)
	local light = hex("FFF6E0")
	if animal == "goat" then
		for _, s in { -1, 1 } do
			self:line({
				{ x + s * r * 0.4, y - r * 0.8 },
				{ x + s * r * 0.6, y - r * 1.4 },
				{ x + s * r * 1.05, y - r * 1.55 },
			}, hex("8A6A4A"), false, 1)
		end
	elseif animal == "toad" then
		for _, s in { -1, 1 } do
			self:shape(ell(x + s * r * 0.55, y - r * 0.85, r * 0.36, r * 0.36, 12), fur, nil, 0.7)
		end
	elseif animal ~= "goose" then
		for _, s in { -1, 1 } do
			self:shape(ell(x + s * r * 0.72, y - r * 0.8, r * 0.34, r * 0.34, 12), fur, nil, 0.7)
		end
	end
	self:shape(ell(x, y, r, r * 0.93, 22), fur, nil, 0.8)
	if animal == "badger" then
		self:fill(ell(x, y - r * 0.25, r * 0.2, r * 0.62, 12), light)
	elseif animal == "goat" then
		self:shape(
			{ { x - r * 0.25, y + r * 0.8 }, { x + r * 0.25, y + r * 0.8 }, { x, y + r * 1.4 } },
			light,
			nil,
			0.6
		)
	end
	for _, s in { -1, 1 } do
		local e = if animal == "toad" then { x + s * r * 0.55, y - r * 0.85 } else { x + s * r * 0.4, y - r * 0.12 }
		local q = self:put(e)
		if animal == "badger" then
			self:spot(q[1], q[2], max(r * self.T * self.hand.at[3] * 0.22, 1.4), light, 1)
		end
		self:spot(q[1], q[2], max(r * self.T * self.hand.at[3] * 0.13, 0.9), DARK, 1)
	end
	if animal == "goose" then
		self:fill({ { x - r * 0.4, y + r * 0.2 }, { x + r * 0.4, y + r * 0.2 }, { x, y + r * 0.72 } }, hex("EE8A2C"))
	else
		self:line(
			{ { x - r * 0.36, y + r * 0.34 }, { x, y + r * 0.52 }, { x + r * 0.36, y + r * 0.34 } },
			DARK,
			false,
			0.6
		)
	end
end
-- what the kid makes of a line that shot off
function Page.makes(self: Page, j: any)
	j.done = true
	if j.made < 1 then
		return
	end
	local h: Hand = self.hand
	-- from the pixels back to the page, where everything else is said
	local s, t = h.at[3], -h.at[4]
	local X, Y = j.tip[1] / self.T - 50 * s - h.at[1], j.tip[2] / self.T - 40 * s - h.at[2]
	local x = (X * cos(t) - Y * sin(t)) / s / (h.sx or 1) + 50
	local y = (X * sin(t) + Y * cos(t)) / s / (h.sy or 1) + 40
	local k = 1 / max(s, 0.6)
	self.free = true
	if j.made == 1 then
		for i = 0, 4 do
			local a = i / 5 * 2 * pi
			self:fill(ell(x + cos(a) * 3.6 * k, y + sin(a) * 3.6 * k, 2.7 * k, 2.7 * k, 10), hex("E77FA6"))
		end
		self:fill(ell(x, y, 2.2 * k, 2.2 * k, 10), hex("F6CF3E"))
	elseif j.made == 2 then
		self:line({
			{ x - 7 * k, y - 4 * k },
			{ x - 3 * k, y - 5 * k },
			{ x, y },
			{ x + 3 * k, y - 5 * k },
			{ x + 7 * k, y - 4 * k },
		}, hex("3E6FA8"), false, 0.8)
	elseif j.made == 3 then
		self:line({ { x - 8 * k, y + 4 * k }, { x + 7 * k, y + 4 * k }, { x + 9 * k, y - k } }, hex("B98A5E"), false, 1)
		self:curl(x, y, 5 * k, hex("A85C3A"))
	else
		local star = {}
		for i = 0, 9 do
			local a, r = i / 10 * 2 * pi, (if i % 2 == 0 then 6 else 2.6) * k
			star[i + 1] = { x + sin(a) * r, y - cos(a) * r }
		end
		self:shape(star, hex("F6CF3E"), nil, 0.5)
	end
	self.free = false
end

local DIGIT: { [string]: { { P } } } = {
	["0"] = { { { 0.5, 0 }, { 0, 0.3 }, { 0, 0.7 }, { 0.5, 1 }, { 1, 0.7 }, { 1, 0.3 }, { 0.5, 0 } } },
	["1"] = { { { 0.2, 0.25 }, { 0.6, 0 }, { 0.6, 1 } } },
	["2"] = { { { 0, 0.2 }, { 0.5, 0 }, { 1, 0.25 }, { 0.1, 1 }, { 1, 1 } } },
	["3"] = { { { 0, 0.05 }, { 0.9, 0.1 }, { 0.4, 0.45 }, { 1, 0.7 }, { 0.6, 1 }, { 0, 0.92 } } },
	["4"] = { { { 0.7, 1 }, { 0.7, 0 }, { 0, 0.65 }, { 1, 0.65 } } },
	["5"] = { { { 0.95, 0 }, { 0.1, 0 }, { 0.05, 0.45 }, { 0.7, 0.4 }, { 1, 0.72 }, { 0.6, 1 }, { 0, 0.92 } } },
	["6"] = { { { 0.85, 0 }, { 0.15, 0.45 }, { 0.05, 0.8 }, { 0.5, 1 }, { 0.95, 0.75 }, { 0.5, 0.5 }, { 0.1, 0.7 } } },
	["7"] = { { { 0, 0 }, { 1, 0 }, { 0.35, 1 } } },
	["8"] = {
		{ { 0.5, 0.48 }, { 0.1, 0.25 }, { 0.5, 0 }, { 0.9, 0.25 }, { 0.5, 0.48 } },
		{ { 0.5, 0.48 }, { 0, 0.75 }, { 0.5, 1 }, { 1, 0.75 }, { 0.5, 0.48 } },
	},
	["9"] = { { { 0.95, 0.25 }, { 0.5, 0 }, { 0.05, 0.25 }, { 0.5, 0.5 }, { 0.95, 0.25 }, { 0.8, 1 } } },
}
-- a number, its middle at x, y. A thick crayon must not close the holes in it, so the line is as thin as the digits need
function Page.number(self: Page, text: string, x: number, y: number, high: number, col: Col)
	local wide = high * 0.55
	local step = wide * 1.5
	local left = x - (#text * step - (step - wide)) / 2
	local hand: Hand = self.hand
	local calm = table.clone(hand)
	calm.w, calm.wob = min(hand.w, 4), min(hand.wob, 1)
	if calm.tool == "dots" then
		calm.tool = "felt"
	end
	self.hand = calm
	for i = 1, #text do
		for _, stroke in DIGIT[string.sub(text, i, i)] or {} do
			local list = {}
			for n, p in stroke do
				list[n] = { left + (i - 1) * step + p[1] * wide, y + (p[2] - 0.5) * high }
			end
			self:line(list, col, false, 1)
		end
	end
	self.hand = hand
end

local TOPIC: { [string]: (Page, any, Col, Col) -> () } = {}
local WATER = "6FA9C9"
-- what was around the bus, in place of the sun
local function weather(p: Page, what: string)
	if what == "rain" or what == "boat" then
		p:shape(ell(17, 9, 13, 6, 16), hex("8E8BA6"), hex("6E6A8C"), 0.6)
		for i = 0, 5 do
			p:line({ { 9 + i * 11, 13 + i % 2 * 4 }, { 6 + i * 11, 20 + i % 2 * 4 } }, hex("5E8FC0"), false, 0.7)
		end
	elseif what == "dive" then
		for _, q in { { 88, 9 }, { 12, 12 } } do
			p:shape(ell(q[1], q[2], 6, 3.6, 14), hex("F2A23A"), nil, 0.5)
			p:shape({ { q[1] - 5, q[2] }, { q[1] - 10, q[2] - 3 }, { q[1] - 10, q[2] + 3 } }, hex("F2A23A"), nil, 0.5)
		end
		for i = 0, 3 do
			p:line(ell(40 + i * 9, 13 - i * 2, 1.8, 1.8, 10), hex("5E8FC0"), true, 0.5)
		end
	elseif what == "air" then
		for _, q in { { 18, 72, 15 }, { 52, 74, 19 }, { 86, 72, 14 } } do
			p:shape(ell(q[1], q[2], q[3], 5.5, 18), hex("DCE6F2"), hex("9DB4CE"), 0.6)
		end
	end
	if what == "boat" or what == "dive" then
		for row = 0, 1 do
			local wave = {}
			for i = 0, 24 do
				wave[i + 1] = { i * 100 / 24, 62 + row * 8 + sin(i * 1.3 + row) * 2 }
			end
			p:line(wave, hex(WATER), false, 1.2)
		end
	end
end
function TOPIC.bus(p, o, a, b)
	local art = o.art
	local sky = if art and art.weather then art.weather else "dry"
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
		if art and art.animals[1] then
			p:beast(74, 14, 9, art.animals[1])
		end
		if sky == "dry" then
			p:sun(if art then 14 else 88, 11, 6, b)
		else
			weather(p, sky)
		end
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
	if art and art.animals[1] then
		-- whoever drives looks out of the roof: in a window nobody would know the animal
		p:beast(76, 13, 8.5, art.animals[1])
	end
	for _, x in { 24, 72 } do
		p:shape(ell(x, 59, 8, 8, 18), hex("4A3F48"))
		p:shape(ell(x, 59, 2.8, 2.8, 10), b, nil, 0.4)
	end
	if p.hand.skill >= 2 then
		p:line({ { 9, 46 }, { 79, 46 } }, b, false, 1.1)
	end
	if sky == "dry" or sky == "rain" then
		p:line({ { 0, 69 }, { 50, 68 }, { 100, 69 } }, b, false, 0.8)
	end
	if sky == "dry" then
		p:sun(if art then 14 else 88, 11, 6, b)
	else
		weather(p, sky)
	end
end
function TOPIC.house(p, o, a, b)
	-- the house has the colour it has, whatever pencils this kid likes. A ballpoint can not fill, so its outline says it
	local wall = if o.colour then hex(o.colour) else a
	p:shape(p:box(28, 36, 40, 32), wall, if o.colour and p.hand.tool == "pen" then wall else nil)
	p:shape(if p.hand.round then ell(48, 28, 28, 13) else { { 22, 37 }, { 48, 12 }, { 74, 37 } }, b)
	p:shape(p:box(43, 50, 11, 18), hex("7A4B32"), nil, 0.7)
	for _, x in { 32, 58 } do
		p:shape(p:box(x, 42, 8, 8), hex("FFE08A"), nil, 0.6)
	end
	if o.number then
		p:shape(p:box(37, 20, 22, 14), hex("FFF6DC"), nil, 0.6)
		p:number(tostring(o.number), 48, 27, 10, DARK)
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
	if o.art and o.art.animals[1] then
		p:beast(46, 24, 14, o.art.animals[1])
	else
		p:shape(ell(46, 25, 14, 13, 22), a)
		p:shape(ell(36, 13, 4.5, 4.5, 12), a, nil, 0.8)
		p:shape(ell(56, 13, 4.5, 4.5, 12), a, nil, 0.8)
		for _, x in { 41, 51 } do
			local s = p:put({ x, 24 })
			p:spot(s[1], s[2], 1.7 * p.T, DARK, 1)
		end
		p:line({ { 40, 30 }, { 46, 33 }, { 52, 30 } }, DARK, false, 0.6)
	end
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

-- the two of them on their bench, paw in paw
function TOPIC.friend(p, o, a, b)
	p:shape(p:box(12, 40, 76, 26), hex("B8743A"), nil, 0.8)
	for i, q in { { 32, o.kind, a }, { 67, if o.art then o.art.kind else "fox", b } } :: { any } do
		local x: number = q[1]
		p:shape({ { x - 8, 42 }, { x + 8, 42 }, { x + 11, 62 }, { x - 11, 62 } }, q[3])
		p:head(x, 31, if i == 1 then 11 else 11.5, q[2])
		p:line({ { x - 5, 62 }, { x - 5, 70 } })
		p:line({ { x + 5, 62 }, { x + 5, 70 } })
	end
	p:line({ { 41, 50 }, { 49, 55 }, { 58, 50 } })
	p:line({ { 0, 72 }, { 100, 72 } }, b, false, 0.8)
end
-- the tree that lay on the road, and who sawed it
function TOPIC.tree(p, o, a, b)
	p:shape(p:box(4, 50, 92, 15), hex("9A6A3E"))
	p:shape(ell(96, 57.5, 4, 7.5, 14), hex("E3BE86"), nil, 0.7)
	for _, q in { { 14, 50, 8, 38 }, { 86, 50, 93, 37 } } do
		p:line({ { q[1], q[2] }, { q[3], q[4] } }, hex("9A6A3E"), false, 1.2)
		p:shape(ell(q[3], q[4] - 4, 7, 5, 14), hex("7E9B4B"), nil, 0.6)
	end
	local who = if o.art then o.art.animals else {}
	for i, x in { 32, 68 } do
		if who[i] or i == 1 then
			p:shape({ { x - 7, 34 }, { x + 7, 34 }, { x + 9, 50 }, { x - 9, 50 } }, hex("F6C22E"))
			p:beast(x, 24, 10, who[i])
		end
	end
	p:line({ { 38, 44 }, { 62, 44 } }, a, false, 1.3)
	for i = 0, 5 do
		p:line({ { 40 + i * 4, 45 }, { 42 + i * 4, 48 } }, a, false, 0.6)
	end
	p:line({ { 0, 70 }, { 100, 70 } }, b, false, 0.8)
end
-- something nobody believed: a small green one looks out of the box
function TOPIC.believed(p, o, a, b)
	local green = hex("7FD07A")
	for _, s in { -1, 1 } do
		p:line({ { 50 + s * 6, 24 }, { 50 + s * 10, 12 } }, hex("4C9A6A"), false, 0.8)
		p:shape(ell(50 + s * 10.5, 10, 2.6, 2.6, 10), hex("E4FFB4"), nil, 0.6)
	end
	p:shape(ell(50, 33, 16, 13, 22), green, hex("4C9A6A"))
	for _, x in { 43, 57 } do
		local s = p:put({ x, 32 })
		p:spot(s[1], s[2], max(2.4 * p.T * p.hand.at[3], 1.2), DARK, 1)
	end
	p:line({ { 45, 38 }, { 50, 41 }, { 55, 38 } }, DARK, false, 0.6)
	p:shape(p:box(24, 43, 52, 25), a)
	p:shape(p:box(20, 40, 60, 6), b)
	p:head(88, 56, 6, o.kind)
	p:line({ { 88, 62 }, { 88, 70 } })
	p:line({ { 0, 71 }, { 100, 71 } }, hex("7E9B4B"), false, 0.8)
end

-- Two pictures of the story (client/Stories). Lana's: everybody at one table, paw in paw, with a wide smile, and a chair nobody
-- sits on yet. She is the one with the ears
function TOPIC.table(p, _, a, b)
	local list: { any } = {
		{ 11, 30, 10, "shark" },
		{ 30, 27, 10.5, "shark" },
		{ 48, 35, 7.5, "shark" },
		{ 63, 35, 7.5, "hare" },
		{ 78, 36, 7.5, "shark" },
		{ 92, 41, 6, "shark" },
	}
	for i, q in list do
		local x: number, y: number, r: number = q[1], q[2], q[3]
		p:shape(
			{ { x - r * 0.5, y + r }, { x + r * 0.5, y + r }, { x + r * 0.8, 58 }, { x - r * 0.8, 58 } },
			if i % 2 == 1 then a else b
		)
		local next_: any = list[i + 1]
		if next_ then
			p:line({ { x + r * 0.7, 51 }, { (x + next_[1]) / 2, 54 }, { next_[1] - next_[3] * 0.7, 51 } })
		end
	end
	for _, q in list do
		p:head(q[1], q[2], q[3], q[4])
		p:line({
			{ q[1] - q[3] * 0.5, q[2] + q[3] * 0.36 },
			{ q[1], q[2] + q[3] * 0.62 },
			{ q[1] + q[3] * 0.5, q[2] + q[3] * 0.36 },
		}, DARK, false, 0.4)
	end
	p:shape(p:box(2, 56, 96, 6), hex("B8743A"))
	for i = 0, 6 do
		p:shape(ell(10 + i * 13.4, 56, 4.4, 1.9, 12), hex("FFF6DC"), nil, 0.5)
	end
	for _, x in { 8, 90 } do
		p:line({ { x, 62 }, { x, 77 } }, hex("B8743A"), false, 1.2)
	end
	local chair = hex("E9B44C")
	p:line({ { 56, 64 }, { 56, 78 } }, chair)
	p:line({ { 56, 70 }, { 45, 70 }, { 45, 78 } }, chair)
	p:sun(90, 11, 5, hex("F2C14A"))
end
-- Greta's: the ship over the road, herself with her glasses, and one of the crew who saw it too
function TOPIC.ship(p, o, a, b)
	p:shape(ell(56, 17, 9, 9, 18), hex("CFE8EC"))
	p:shape(ell(56, 15, 4, 4, 14), hex("BAA0DE"), nil, 0.6)
	p:shape(ell(56, 23, 26, 7, 24), hex("7EB0BC"))
	for i = -2, 2 do
		p:shape(ell(56 + i * 9, 24, 2, 2, 10), hex("F6CF3E"), nil, 0.5)
	end
	for _, x in { 46, 66 } do
		p:line({ { x, 32 }, { x + (x - 56) * 0.5, 41 } }, hex("F6CF3E"), false, 0.6)
	end
	for _, q in { { 8, 10 }, { 22, 22 }, { 92, 8 }, { 90, 34 } } do
		p:line({ { q[1] - 2, q[2] }, { q[1] + 2, q[2] } }, b, false, 0.6)
		p:line({ { q[1], q[2] - 2 }, { q[1], q[2] + 2 } }, b, false, 0.6)
	end
	p:shape({ { 18, 58 }, { 30, 58 }, { 34, 72 }, { 14, 72 } }, a)
	p:head(24, 49, 9, o.kind)
	for _, s in { -1, 1 } do
		p:line(ell(24 + s * 3.6, 48.5, 2.9, 2.9, 12), DARK, true, 0.4)
	end
	p:line({ { 31, 60 }, { 40, 50 } })
	p:shape({ { 72, 56 }, { 88, 56 }, { 92, 73 }, { 68, 73 } }, hex("F6C22E"))
	p:beast(80, 46, 10, if o.art then o.art.animals[1] else nil)
	p:line({ { 71, 60 }, { 62, 50 } })
	p:line({ { 0, 74 }, { 100, 74 } }, hex("7A7684"), false, 0.8)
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
	local art = o.art
	if art and art.neat then
		-- somebody who never had to learn it: every line is where it belongs
		hand = table.clone(hand)
		hand.wob, hand.w, hand.skill = 0, min(hand.w, 4), max(hand.skill, 2)
		hand.at = { 7, 7, 0.86, 0 }
	end
	local wait_ = rest or function() end
	local p: Page = Page.new(hand, w, h, o.look * 17 + (tonumber(string.sub(o.kid, 5)) or 0) * 5, wait_)
	local a, b = hex(hand.a), hex(hand.b)
	if art and art.lacks then
		a = b
	end
	local topic = if art and TOPIC[art.topic] then art.topic else Draw.TOPICS[(o.look - 1) % #Draw.TOPICS + 1]
	local seed = p.seed
	if art or o.upto then
		-- once through without touching the paper: how many lines will it be?
		p.most = -1
		Draw.lines(p, o, topic, a, b)
		local all, of = p.n, o.of or 6
		p.n, p.seed = 0, seed
		p.most = if o.upto and o.upto < of then floor(all * o.upto / of) else math.huge
		for _, j in if art then art.jerks else {} do
			table.insert(p.jerks, {
				at = floor(all * j.step / of),
				later = floor(all * min(j.step + 1, of) / of),
				way = j.way,
				hard = j.hard,
				made = j.made,
			})
		end
	end
	Draw.lines(p, o, topic, a, b)
	if p.most == math.huge then
		for _, j in p.jerks do
			if j.tip and not j.done then
				p:makes(j)
			end
		end
	end
	local r, g, bl = p.r, p.g, p.b
	return function(x: number, y: number): (number, number, number)
		local i = min(h - 1, max(0, floor(y))) * w + min(w - 1, max(0, floor(x))) + 1
		return r[i], g[i], bl[i]
	end
end
-- everything that is on it, in the order in which a kid draws it
function Draw.lines(p: Page, o: any, topic: string, a: Col, b: Col)
	TOPIC[topic](p, o, a, b)
	local extra = p.hand.extra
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
