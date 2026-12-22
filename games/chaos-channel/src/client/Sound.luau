--!strict
-- Everything you hear: a TV studio with an audience. The material is brass and applause.
local Sfx = require(script.Parent.Kit.Sfx)

local Sound = {}
local define = Sfx.define

-- A horn section playing one chord. `to` bends it: under 1 droops, over 1 lifts.
local MAJOR, SEVEN, DARK, HOLLOW = { 0, 4, 7 }, { 0, 4, 7, 10 }, { 0, 3, 6 }, { 0, 7 }
local function horns(into: { any }, root: number, chord: { number }, at: number, hold: number, vol: number, extra: any?)
	for i, up in chord do
		local l: any = {
			s = "tone",
			semi = root + up,
			at = at + (i - 1) * 0.008,
			hold = hold,
			a = 0.02,
			r = math.max(0.05, hold * 0.45),
			vol = vol / math.sqrt(#chord),
			drive = 0.5,
			chorus = 0.6,
			high = -4,
		}
		for k, v in extra or {} do
			l[k] = v
		end
		table.insert(into, l)
	end
end
-- The audience singing out as one: a gasp, a cheer or an "aww".
local function people(into: { any }, chord: { number }, at: number, hold: number, vol: number, to: number?)
	for i, semi in chord do
		table.insert(into, {
			s = "choir",
			semi = semi,
			at = at + (i - 1) * 0.025,
			hold = hold,
			a = 0.05,
			r = hold * 0.6,
			to = to,
			vol = vol / math.sqrt(#chord),
			chorus = 1,
			wide = 24,
			high = -4,
			wet = true,
		})
	end
end
local function recipe(name: string, layers: { any }, o: any?)
	local r: any = o or {}
	r.layers = layers
	define(name, r)
end
local function drum(semi: number, at: number, vol: number): any
	return { s = "tone", semi = semi, to = 0.55, hold = 0.3, r = 0.24, at = at, vol = vol }
end
local function cymbal(at: number, vol: number, len: number?): any
	return { s = "splash", pitch = 2.4, at = at, len = len or 1, low = -40, high = 3, vol = vol, wet = true }
end

-- ------------------------------------------------------------ studio controls: rubber keys and a tube television
recipe("press", {
	{ s = "step", pitch = 1.3, vol = 0.5 },
	{ s = "thud", pitch = 2.2, vol = 0.24, at = 0.01 },
	{ s = "tone", semi = 5, hold = 0.06, a = 0.005, r = 0.04, vol = 0.12, drive = 0.4 },
}, { jitter = 0.04 })
recipe("hover", {
	{ s = "step", pitch = 2.6, vol = 0.24 },
	{ s = "note", semi = 24, vol = 0.05, len = 0.04 },
}, { gap = 0.05, jitter = 0.08 })
-- a preset button on the set, and the shelf of props
recipe("tap", {
	{ s = "step2", pitch = 1.9, vol = 0.42 },
	{ s = "tone", semi = 12, hold = 0.03, a = 0.004, r = 0.03, vol = 0.14, drive = 0.3 },
}, { gap = 0.05, jitter = 0.05 })
-- the tube warms up, and the dot shrinks away
recipe("open", {
	{ s = "step2", pitch = 0.9, vol = 0.5 },
	{ s = "tone", semi = -12, to = 1.5, hold = 0.2, a = 0.04, r = 0.12, at = 0.05, vol = 0.18, chorus = 0.5 },
	{ s = "note", semi = 5, vol = 0.2, at = 0.16 },
	{ s = "note", semi = 12, vol = 0.24, at = 0.24, wet = true },
}, { gap = 0.2 })
recipe("back", {
	{ s = "step2", pitch = 0.8, vol = 0.45 },
	{ s = "note", semi = 12, vol = 0.16, at = 0.03 },
	{ s = "note", semi = 5, vol = 0.18, at = 0.11 },
}, { gap = 0.2 })
-- prize money: a toy till, not a slot machine
recipe("coin", {
	{ s = "step2", pitch = 2.2, vol = 0.3 },
	{ s = "note", semi = 21, vol = 0.26 },
	{ s = "note", semi = 26, vol = 0.32, at = 0.07, wet = true },
	{ s = "note", semi = 33, vol = 0.1, at = 0.09 },
}, { gap = 0.12, jitter = 0.03 })
recipe("deny", {
	{ s = "thud", pitch = 1.8, vol = 0.3 },
	{ s = "tone", semi = -9, hold = 0.12, a = 0.01, r = 0.05, vol = 0.24, drive = 0.55, high = -10 },
	{
		s = "tone",
		semi = -11,
		to = 0.9,
		hold = 0.24,
		a = 0.01,
		r = 0.14,
		at = 0.14,
		vol = 0.26,
		drive = 0.55,
		high = -10,
	},
}, { gap = 0.25 })
recipe("clunk", {
	{ s = "step2", pitch = 1.5, vol = 0.4 },
	{ s = "thud", pitch = 1.7, vol = 0.55, at = 0.02 },
	{ s = "step", pitch = 0.75, vol = 0.45, at = 0.07 },
}, { gap = 0.08, jitter = 0.04 })
recipe("static", {
	{ s = "thud", pitch = 2.2, vol = 0.45 },
	{ s = "splash", pitch = 2.6, vol = 0.24, len = 0.4, low = -30, high = 4 },
	{ s = "tone", semi = 26, to = 0.12, hold = 0.22, r = 0.1, vol = 0.1 },
	{ s = "tone", semi = -24, hold = 0.35, a = 0.05, r = 0.2, vol = 0.16, trem = 30 },
}, { gap = 0.1 })
do
	local go: { any } = {
		{ s = "step2", pitch = 1.1, vol = 0.6 },
		{ s = "thud", pitch = 1, vol = 0.8, at = 0.02 },
		drum(-19, 0.02, 0.7),
		cymbal(0.04, 0.16),
	}
	horns(go, 0, HOLLOW, 0.05, 0.12, 0.5)
	horns(go, 5, SEVEN, 0.2, 0.55, 0.75)
	recipe("go", go, { gap = 0.4 })
end
recipe("ding", {
	{ s = "note", semi = 17, vol = 0.28, wet = true },
	{ s = "note", semi = 29, vol = 0.1, at = 0.01 },
}, { gap = 0.08 })
recipe("ready", {
	{ s = "note", semi = 9, vol = 0.2 },
	{ s = "note", semi = 14, vol = 0.24, at = 0.07 },
	{ s = "tone", semi = 2, hold = 0.18, a = 0.02, r = 0.12, at = 0.07, vol = 0.12, drive = 0.4, chorus = 0.5 },
}, { gap = 0.3 })
do
	local vote: { any } = { { s = "swish", pitch = 1.8, vol = 0.3 }, { s = "thud", pitch = 1.3, vol = 0.7, at = 0.05 } }
	horns(vote, 5, MAJOR, 0.06, 0.16, 0.42)
	recipe("vote", vote)
end
recipe("count", {
	{ s = "step", pitch = 1.7, vol = 0.4 },
	drum(-12, 0, 0.5),
	{ s = "note", semi = 7, vol = 0.26, len = 0.12 },
}, { gap = 0.3 })
recipe("ticket", {
	{ s = "step2", pitch = 2, vol = 0.24 },
	{ s = "rise", pitch = 2.4, vol = 0.12 },
	{ s = "note", semi = 12, vol = 0.1, at = 0.05 },
}, { gap = 0.12, jitter = 0.04 })
recipe("slab", {
	{ s = "swish", pitch = 1.5, vol = 0.3 },
	{ s = "thud", pitch = 1.4, vol = 0.45, at = 0.1 },
	drum(-14, 0.1, 0.3),
}, { gap = 0.2, jitter = 0.05 })
recipe("whoosh", {
	{ s = "swish", pitch = 1.1, vol = 0.42, low = -8 },
	{ s = "air", pitch = 1, to = 2.2, hold = 0.35, a = 0.12, r = 0.2, vol = 0.3 },
}, { gap = 0.1, jitter = 0.06 })
recipe("reward", {
	{ s = "step2", pitch = 1.8, vol = 0.24 },
	{ s = "note", semi = 7, vol = 0.26 },
	{ s = "note", semi = 19, vol = 0.12, at = 0.03 },
	{ s = "tone", semi = 7, hold = 0.1, a = 0.01, r = 0.07, vol = 0.16, drive = 0.5, chorus = 0.5 },
}, { gap = 0.03 })

-- ------------------------------------------------------------ foam and rubber
recipe("swing", {
	{ s = "swish", pitch = 1.3, vol = 0.42, low = -6 },
	{ s = "air", pitch = 1.4, to = 0.7, hold = 0.18, a = 0.04, r = 0.1, vol = 0.24 },
}, { jitter = 0.12, gap = 0.08 })
recipe("bonk", {
	{ s = "step2", pitch = 0.9, vol = 0.5 },
	{ s = "thud", pitch = 1, vol = 0.95 },
	{ s = "jump", pitch = 1.6, vol = 0.28, len = 0.16, at = 0.02 },
	{ s = "tone", semi = -12, to = 0.5, hold = 0.18, a = 0.004, r = 0.12, vol = 0.5 },
	{ s = "boom", pitch = 1.8, vol = 0.3, len = 0.4, min = 0.6 },
	{
		s = "tone",
		semi = 0,
		to = 0.7,
		hold = 0.14,
		a = 0.01,
		r = 0.1,
		vol = 0.24,
		drive = 0.55,
		chorus = 0.6,
		min = 0.6,
	},
}, { jitter = 0.1 })
recipe("ouch", {
	{ s = "step", pitch = 0.6, vol = 0.6 },
	{ s = "thud", pitch = 0.75, vol = 0.9 },
	{ s = "voice", pitch = 1.35, vol = 0.18, len = 0.2 },
	{ s = "tone", semi = -20, to = 0.6, hold = 0.24, r = 0.18, vol = 0.6 },
	{ s = "boom", pitch = 1.4, vol = 0.35, len = 0.5, min = 0.6 },
}, { jitter = 0.1, gap = 0.15 })
do
	-- the big one: slap, floor, a horn section falling off its chairs
	local ko: { any } = {
		{ s = "step2", pitch = 0.8, vol = 0.8 },
		{ s = "thud", pitch = 0.6, vol = 1 },
		{ s = "boom", pitch = 0.9, vol = 0.5 },
		drum(-19, 0, 1),
		cymbal(0.02, 0.22, 1.2),
	}
	horns(ko, 5, SEVEN, 0.1, 0.16, 0.7)
	horns(ko, 0, SEVEN, 0.28, 0.75, 0.9, { to = 0.7 })
	people(ko, { 0, 4, 7 }, 0.16, 0.5, 0.36, 1.15)
	recipe("ko", ko, { gap = 0.3, group = "big", duck = 0.7, duckTime = 0.7 })

	-- somebody else's exit, heard across the set
	local exit: { any } = { { s = "thud", pitch = 0.7, vol = 0.8 }, { s = "jump", pitch = 1.2, to = 0.5, vol = 0.3 } }
	horns(exit, -2, MAJOR, 0.08, 0.4, 0.5, { to = 0.7 })
	recipe("exit", exit, { gap = 0.2, jitter = 0.08, far = true })

	-- your own exit: four sorry trombones and a sorry audience
	local wah: { any } = {}
	for i, semi in { 2, 1, 0 } do
		horns(wah, semi - 7, HOLLOW, (i - 1) * 0.27, 0.22, 0.6, { to = 0.95, high = -8 })
	end
	horns(wah, -8, HOLLOW, 0.81, 1, 0.7, { to = 0.84, high = -8, trem = 5 })
	people(wah, { 7, 3, 0 }, 0.85, 1, 0.42, 0.82)
	recipe("wah", wah, { gap = 1, group = "big", duck = 0.8, duckTime = 1.6 })
end
recipe("knock", {
	{ s = "step2", pitch = 0.7, vol = 0.5 },
	{ s = "thud", pitch = 0.75, vol = 0.8 },
	{ s = "tone", semi = -17, to = 0.6, hold = 0.2, r = 0.16, vol = 0.45 },
}, { jitter = 0.08, gap = 0.1 })
recipe("poof", {
	{ s = "splash", pitch = 1.7, vol = 0.22, len = 0.5, low = -20 },
	{ s = "rise", pitch = 1.9, vol = 0.2 },
	{ s = "air", pitch = 1.6, to = 0.5, hold = 0.4, a = 0.02, r = 0.3, vol = 0.3 },
}, { jitter = 0.1 })
recipe("launch", {
	{ s = "step", pitch = 0.7, vol = 0.5 },
	{ s = "jump", pitch = 1.2, to = 1.8, vol = 0.55, len = 0.2 },
	{ s = "tone", semi = -5, to = 2, hold = 0.2, a = 0.01, r = 0.1, vol = 0.18 },
	{ s = "swish", pitch = 1.7, vol = 0.34 },
}, { jitter = 0.08 })
recipe("plop", {
	{ s = "jump", pitch = 0.8, vol = 0.5, len = 0.14 },
	{ s = "step", pitch = 0.8, vol = 0.5 },
	{ s = "tone", semi = -10, to = 1.6, hold = 0.08, a = 0.005, r = 0.05, vol = 0.24 },
}, { jitter = 0.12 })
do
	-- a prize: latch, lid, horns up
	local trunk: { any } = {
		{ s = "step2", pitch = 1.2, vol = 0.6 },
		{ s = "thud", pitch = 1.4, vol = 0.6, at = 0.03 },
		{ s = "note", semi = 12, vol = 0.18, at = 0.08 },
		{ s = "note", semi = 16, vol = 0.18, at = 0.14 },
		{ s = "note", semi = 19, vol = 0.24, at = 0.2, wet = true },
	}
	horns(trunk, 0, MAJOR, 0.07, 0.3, 0.42)
	recipe("trunk", trunk, { gap = 0.1 })
end

-- ------------------------------------------------------------ disasters
recipe("whistle", {
	{ s = "tone", semi = 24, to = 0.3, hold = 0.9, a = 0.1, r = 0.06, vol = 0.16 },
	{ s = "fall", pitch = 1.7, to = 0.6, hold = 0.9, a = 0.15, r = 0.05, vol = 0.55 },
}, { jitter = 0.1, gap = 0.12, far = true })
recipe("impact", {
	{ s = "step2", pitch = 0.6, vol = 0.7 },
	{ s = "boom", pitch = 1, vol = 0.85 },
	{ s = "thud", pitch = 0.5, vol = 0.9 },
	{ s = "tone", semi = -19, to = 0.35, hold = 0.6, r = 0.5, vol = 0.8 },
	{ s = "splash", pitch = 1.2, at = 0.14, len = 0.6, low = -24, vol = 0.12 },
}, { jitter = 0.12, gap = 0.08, far = true })
recipe("flutter", {
	{ s = "swish", pitch = 0.6, vol = 0.5 },
	{ s = "rise", pitch = 0.8, vol = 0.25 },
	{ s = "air", pitch = 0.8, hold = 1.6, a = 0.3, r = 0.8, vol = 0.3, trem = 6 },
})
recipe("thump", {
	{ s = "thud", pitch = 0.6, vol = 1 },
	{ s = "boom", pitch = 1.6, vol = 0.3, len = 0.6 },
	{ s = "tone", semi = -22, to = 0.5, hold = 0.34, r = 0.28, vol = 0.7 },
}, { gap = 0.06, jitter = 0.05, far = true })
do
	-- the audience voted for this: two sour horn calls over a rumble
	local alarm: { any } = {
		{ s = "rumble", pitch = 0.7, hold = 1.8, a = 0.1, r = 1, vol = 0.5 },
		drum(-19, 0, 0.9),
		drum(-19, 0.44, 0.9),
		cymbal(0.88, 0.2, 1.2),
	}
	horns(alarm, 3, DARK, 0, 0.2, 0.7)
	horns(alarm, 2, DARK, 0.22, 0.14, 0.6)
	horns(alarm, 3, DARK, 0.44, 0.2, 0.7)
	horns(alarm, -3, DARK, 0.88, 0.8, 0.95, { to = 0.94 })
	people(alarm, { -5, 1 }, 0.88, 0.7, 0.32, 1.12)
	recipe("alarm", alarm, { gap = 0.6, group = "big", duck = 0.7, duckTime = 1.3 })
end

-- ------------------------------------------------------------ stings
do
	-- up: the red light goes on
	local onair: { any } = {
		{ s = "step2", pitch = 0.9, vol = 0.6 },
		drum(-19, 0, 0.9),
		drum(-14, 0.36, 0.9),
		cymbal(0.36, 0.3, 1.6),
		{ s = "boom", pitch = 0.9, at = 0.36, vol = 0.35 },
	}
	horns(onair, 0, HOLLOW, 0, 0.12, 0.6)
	horns(onair, 2, HOLLOW, 0.18, 0.12, 0.65)
	horns(onair, 5, SEVEN, 0.36, 0.95, 1)
	people(onair, { 5, 9, 12 }, 0.42, 0.9, 0.36, 1.05)
	recipe("onair", onair, { gap = 0.6, group = "big", duck = 0.75, duckTime = 1 })

	-- long: somebody won the whole thing
	local fan: { any } = { drum(-19, 0, 0.8), drum(-19, 0.26, 0.8), drum(-14, 0.52, 1), cymbal(0.52, 0.32, 2) }
	horns(fan, 0, MAJOR, 0, 0.1, 0.6)
	horns(fan, 0, MAJOR, 0.14, 0.1, 0.6)
	horns(fan, 5, MAJOR, 0.26, 0.2, 0.75)
	horns(fan, 5, { -12, 0, 4, 7, 12 }, 0.52, 1.9, 1.15)
	people(fan, { 5, 9, 12, 17 }, 0.56, 2, 0.6)
	table.insert(fan, { s = "boom", pitch = 0.75, at = 0.52, vol = 0.5 })
	recipe("fanfare", fan, { gap = 0.6, group = "big", duck = 0.85, duckTime = 2.2 })

	-- that's a wrap: down and home
	local wrap: { any } = { drum(-14, 0, 0.7), drum(-19, 0.5, 0.9), cymbal(0.5, 0.2, 1.4) }
	horns(wrap, 9, HOLLOW, 0, 0.14, 0.6)
	horns(wrap, 7, HOLLOW, 0.18, 0.1, 0.55)
	horns(wrap, 5, HOLLOW, 0.32, 0.14, 0.6)
	horns(wrap, 0, SEVEN, 0.5, 0.9, 0.9)
	recipe("wrap", wrap, { gap = 0.6, group = "big", duck = 0.6, duckTime = 1 })

	-- warm: previously, on this channel
	local warm: { any } = { drum(-19, 0, 0.6), cymbal(0, 0.14, 1.6) }
	horns(warm, -7, { 0, 7, 12, 16 }, 0, 1.7, 0.85, { a = 0.18 })
	people(warm, { 5, 9, 12 }, 0.2, 1.6, 0.36)
	recipe("brass", warm, { gap = 0.6, group = "big", duck = 0.6, duckTime = 1.4 })

	-- the title of the next show slams in
	local slam: { any } = {
		{ s = "step2", pitch = 0.7, vol = 0.7 },
		{ s = "thud", pitch = 0.6, vol = 1 },
		{ s = "boom", pitch = 0.8, vol = 0.6 },
		drum(-22, 0, 1),
		cymbal(0.02, 0.24, 1.4),
	}
	horns(slam, -7, SEVEN, 0.02, 0.7, 1)
	recipe("slam", slam, { gap = 0.2, group = "big", duck = 0.7, duckTime = 0.8 })

	-- the voice of doom under a trailer
	local doom: { any } = {
		{ s = "rumble", pitch = 0.6, hold = 3.4, a = 0.4, r = 1.4, vol = 0.4 },
		{ s = "tone", semi = -31, hold = 3.4, a = 0.3, r = 1.4, vol = 0.5, drive = 0.3 },
	}
	people(doom, { -19, -12, -9 }, 0, 3.4, 0.8)
	recipe("doom", doom, { gap = 1, group = "big", duck = 0.8, duckTime = 3 })

	-- your rival's two bars
	local rival: { any } = { { s = "thud", pitch = 0.6, vol = 0.9 }, drum(-19, 0, 0.8), drum(-19, 0.3, 0.8) }
	horns(rival, -7, HOLLOW, 0, 0.14, 0.7)
	horns(rival, -4, HOLLOW, 0.16, 0.1, 0.6)
	horns(rival, -8, DARK, 0.3, 0.6, 0.9, { to = 0.96 })
	recipe("rival", rival, { gap = 0.6, group = "big", duck = 0.5, duckTime = 0.8 })

	-- something nobody has seen before
	local grand: { any } = {
		{ s = "boom", pitch = 0.6, vol = 0.9 },
		{ s = "thud", pitch = 0.5, vol = 1 },
		{ s = "tone", semi = -19, to = 0.35, hold = 0.9, r = 0.7, vol = 1 },
		cymbal(0, 0.34, 2.2),
	}
	horns(grand, 0, { -12, 0, 4, 7, 12 }, 0.03, 2.4, 1.1)
	people(grand, { -12, 0, 4, 7, 12 }, 0.05, 3, 0.9)
	for i, semi in { 12, 16, 19, 24, 28 } do
		table.insert(grand, { s = "note", semi = semi, at = 0.3 + i * 0.09, vol = 0.2, wet = true })
	end
	recipe("grand", grand, { gap = 1, group = "big", duck = 0.95, duckTime = 3 })
end

-- ------------------------------------------------------------ the audience
do
	local gasp: { any } = { { s = "air", pitch = 1.4, to = 1.8, hold = 0.35, a = 0.2, r = 0.08, vol = 0.4 } }
	people(gasp, { 0, 3, 8 }, 0, 0.36, 0.5, 1.2)
	recipe("gasp", gasp, { gap = 2.5, jitter = 0.05 })
	local cheer: { any } = { { s = "air", pitch = 1.3, hold = 1.3, a = 0.15, r = 0.9, vol = 0.4 } }
	people(cheer, { 0, 4, 7, 12 }, 0, 1.1, 0.5, 1.12)
	recipe("cheer", cheer, { gap = 1, jitter = 0.06 })
	-- five short "ha"s, each a little lower and softer
	local laugh: { any } = { { s = "air", pitch = 1.2, hold = 0.8, a = 0.05, r = 0.6, vol = 0.25 } }
	for i = 0, 4 do
		people(laugh, { 7 - i, 11 - i, 14 - i }, i * 0.16, 0.08, 0.5 - i * 0.06, 0.94)
	end
	recipe("laugh", laugh, { gap = 1, jitter = 0.06 })
end
recipe(
	"clap",
	{ { s = "step2", pitch = 2.1, vol = 0.32, low = -18, high = 3 } },
	{ jitter = 0.24, gap = 0.015, group = "world" }
)
recipe(
	"clapLow",
	{ { s = "step", pitch = 1.5, vol = 0.36, low = -10 } },
	{ jitter = 0.24, gap = 0.015, group = "world" }
)

-- One pair of hands keeps clapping for as long as the show gives it a reason to.
local started, length, peak = 0, 1, 0
local clapping = false
local bed: Sfx.Loop? = nil
local function warmth(now: number): number
	return peak * math.clamp(1 - (now - started) / length, 0, 1)
end
function Sound.applause(seconds: number, vol: number)
	local now = os.clock()
	if warmth(now) > vol then
		return
	end
	started, length, peak = now, seconds, vol
	if bed then
		bed.set(0.16 + vol * 0.3, 1.1, 0.25)
		task.delay(seconds * 0.6, function()
			if bed and started == now then
				bed.set(0.16, 0.9, 1.6)
			end
		end)
	end
	if clapping then
		return
	end
	clapping = true
	task.spawn(function()
		while true do
			local k = warmth(os.clock())
			if k < 0.03 then
				break
			end
			for _ = 1, if k > 0.5 then 2 else 1 do
				Sfx.play(
					if math.random() < 0.7 then "clap" else "clapLow",
					{ vol = 0.3 + 0.6 * k, pitch = 0.8 + math.random() * 0.6 }
				)
			end
			task.wait(0.028 + math.random() * 0.03 + (1 - k) * 0.06)
		end
		clapping = false
	end)
end

-- A snare roll that speeds up, then a breath of nothing. Land the sting at `seconds`.
function Sound.drumroll(seconds: number)
	task.spawn(function()
		local t0, last = os.clock(), math.max(0.2, seconds - 0.2)
		while os.clock() - t0 < last do
			local k = (os.clock() - t0) / last
			Sfx.play("roll", { vol = 0.35 + 0.65 * k, pitch = 0.95 + k * 0.15 })
			task.wait(0.1 - 0.065 * k)
		end
		Sfx.duck(0.95, 0.24, 0.3)
	end)
end
recipe("roll", {
	{ s = "step", pitch = 0.9, vol = 0.45, low = 4 },
	{ s = "splash", pitch = 3, len = 0.08, low = -40, vol = 0.09 },
}, { jitter = 0.08, gap = 0.02 })

-- ------------------------------------------------------------ places: each set has its own air
type Scene = { place: any, bed: any, extra: any?, now: { string }, every: number }
recipe(
	"cough",
	{ { s = "voice", pitch = 0.8, len = 0.1, vol = 0.05, high = -12 }, { s = "step", pitch = 0.7, vol = 0.1 } },
	{ jitter = 0.2, group = "amb" }
)
recipe(
	"seat",
	{ { s = "step2", pitch = 0.5, vol = 0.16, high = -8 }, { s = "rise", pitch = 0.8, vol = 0.08 } },
	{ jitter = 0.2, group = "amb" }
)
recipe(
	"gust",
	{ { s = "air", pitch = 0.7, to = 1.3, hold = 3, a = 1.2, r = 1.6, vol = 0.5 } },
	{ jitter = 0.15, group = "amb" }
)
recipe(
	"creak",
	{ { s = "tone", semi = -9, to = 1.12, hold = 0.5, a = 0.1, r = 0.3, vol = 0.08, trem = 22, drive = 0.4 } },
	{ jitter = 0.2, group = "amb" }
)
recipe("bubble", {
	{ s = "jump", pitch = 0.5, to = 1.5, vol = 0.2, len = 0.12, high = -10 },
	{ s = "jump", pitch = 0.7, to = 1.5, vol = 0.14, len = 0.1, at = 0.13, high = -10 },
}, { jitter = 0.25, group = "amb" })
recipe("glow", {
	{ s = "choir", semi = 12, hold = 1.6, a = 0.6, r = 0.9, vol = 0.1, wet = true },
	{ s = "note", semi = 24, vol = 0.05, at = 0.3, wet = true },
}, { jitter = 0.12, group = "amb" })
local SCENES: { [string]: Scene } = {
	Hub = {
		place = "hall",
		bed = { s = "air", pitch = 0.9, vol = 0.16, low = 2, high = -12, chorus = 0.6, rec = "amb" },
		now = { "cough", "seat", "seat" },
		every = 5,
	},
	Backlot = {
		place = "canyon",
		bed = { s = "air", pitch = 1.1, vol = 0.24, low = -6, high = -4, rec = "amb2" },
		now = { "gust", "creak", "gust" },
		every = 6,
	},
	Marsh = {
		place = "stone",
		bed = { s = "rumble", pitch = 0.5, vol = 0.14, high = -20, chorus = 0.5 },
		now = { "bubble", "bubble", "glow" },
		every = 2.4,
	},
}
local here = ""
function Sound.scene(name: string)
	if name == here then
		return
	end
	here = name
	local s = SCENES[name] or SCENES.Hub
	Sfx.place(s.place, 0.6)
	if bed then
		bed.stop(0.8)
	end
	bed = Sfx.loop(s.bed, nil, "amb")
	task.spawn(function()
		while here == name do
			task.wait(s.every * (0.6 + math.random() * 0.8))
			if here == name then
				Sfx.play(s.now[math.random(#s.now)])
			end
		end
	end)
end

-- ------------------------------------------------------------ the house band: 104 bpm funk in D dorian.
-- Players walk on as the show heats up: rhythm section, then snare, then horns, then everyone.
local band: Sfx.Player? = nil
function Sound.band()
	if band then
		return
	end
	band = Sfx.music({
		bpm = 104,
		scale = Sfx.Scales.dorian,
		root = -5,
		swing = 0.25,
		track = "main",
		voices = {
			{
				s = "tone",
				steps = "0..0..4.0.6.4.3.",
				octave = -2,
				vol = 0.6,
				hold = 1,
				a = 0.008,
				r = 0.05,
				drive = 0.2,
				high = -12,
			},
			{ s = "note", steps = "0..0..4.0.6.4.3.", octave = -1, vol = 0.16, len = 0.08 },
			{
				s = "tone",
				steps = "0...............3...............",
				octave = 0,
				chord = { 2, 4, 6 },
				vol = 0.2,
				hold = 13,
				a = 0.4,
				r = 0.9,
				chorus = 0.8,
				high = -14,
			},
			{ s = "step2", steps = "..0...0...0...0.", octave = 1, vol = 0.12, low = -20, high = 2 },
			{ s = "note", steps = "....4..4......4.....5..5......4.", octave = 0, vol = 0.15, len = 0.09, mid = 4 },
			{ s = "thud", steps = "0.....0...0.....", octave = 0, vol = 0.5, min = 0.3 },
			{ s = "splash", steps = "....0.......0...", octave = 2, vol = 0.12, len = 0.16, low = -20, min = 0.3 },
			{
				s = "tone",
				steps = "......4.4...........5.5...6...4.",
				octave = 0,
				chord = { 2, 4 },
				vol = 0.42,
				hold = 1,
				a = 0.012,
				r = 0.05,
				drive = 0.5,
				chorus = 0.6,
				min = 0.6,
			},
			{
				s = "tone",
				steps = "9...7.8.7...4.......7.8.b.9.....",
				octave = 0,
				vol = 0.2,
				hold = 1.6,
				a = 0.02,
				r = 0.08,
				drive = 0.45,
				chorus = 0.4,
				echo = 0.3,
				min = 0.6,
				chance = 0.92,
			},
			{ s = "step", steps = "0.000.0.0.000.00", octave = 1, vol = 0.14, low = -16, min = 0.9 },
			{
				s = "choir",
				steps = "4...............3...............",
				octave = 0,
				chord = { 2 },
				vol = 0.22,
				hold = 14,
				a = 0.6,
				r = 1.2,
				chorus = 1,
				min = 0.9,
			},
		},
	} :: any)
end
-- 0 the lot, 1 on air, 2 half the cast gone, 3 the last few
function Sound.heat(n: number)
	if band then
		band.intensity(n / 3)
	end
end
-- the band answers a good moment, in key and on the beat
function Sound.answer(degrees: { number })
	if band then
		band.sting(
			degrees,
			{ s = "tone", hold = 0.22, a = 0.01, r = 0.1, vol = 0.32, drive = 0.5, chorus = 0.6, octave = 0 }
		)
	end
end

return Sound
