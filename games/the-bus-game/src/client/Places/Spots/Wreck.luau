--!strict
--!native
--[[ The eye of the storm (kind "wreck", trip 20): a round meadow where no wind blows, and on it the school bus of the fakes. It
is ours again, half as big and drawn from memory: it has a face and a door, but nobody had told them what wheels are for. Three
things are broken: a lamp that hangs out, a wing that has come off, a hole in the side. Each is seen from the street, and each
is fixed for everybody to see. Then the fakes get on, it flies up, winks twice with both lamps and goes home.
What is fixed and when it flies: kit.state().wreck (Sim/Air). BusPlan.MEND has the three places. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Places = script.Parent.Parent
local Client = Places.Parent
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Live = require(Places.Kit.Live)
local Yard = require(Places.Kit.Yard)

local Spot = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, clamp = math.pi, math.sin, math.cos, math.clamp
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set

local YELLOW, GREEN, MINT, CREAM, DARK =
	c(255, 226, 112), c(132, 206, 116), c(176, 226, 164), c(252, 240, 214), c(70, 62, 78)
local LONG, WIDE, TALL = 25, 10.5, 8.6
-- where it lies, in the world while our bus stands: beside the street, its nose where ours is
local LIES = cf(32.4, -1.5, -19.6) * ang(0.035, 0.05, -0.13)
local STANDS = cf(32.4, 1.3, -19.6)

local function soft(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

function Spot.carve(s: Set, _: Color3, _: string)
	-- the meadow itself is the ground of the sky. Here only what tells how it came down, and that no wind blows
	local flat = function(_: number, _: number): number
		return 0
	end
	s:put("turf", function(b)
		-- it slid a little: two rows of pushed-up earth lead to where it lies
		for _, e in { -4.6, 4.4 } do
			for i = 0, 9 do
				local x = 13 + i * 2.1
				b:blob(
					v3(3, 1.1 + hash(i, 1) * 0.5, 1.9),
					1,
					cf(x, -0.05, -4.6 + e * (1 - i * 0.03)) * ang(0, hash(i, 2), 0),
					vary(c(152, 112, 86), 0.86 + hash(i, 3) * 0.24),
					Mesh.rough(0.16, 1.6, i)
				)
			end
		end
	end)
	Yard.grass(s, flat, {
		{ -20, 5, 4 },
		{ -14, -6, 4 },
		{ 24, 4, 3 },
		{ 18, -15, 4 },
		{ 4, -16, 4 },
		{ -8, -17, 4 },
		{ 30, -8, 4 },
	}, 7, { c(250, 244, 220), c(250, 214, 150), c(172, 144, 204) })
	s:put("stone", function(b)
		-- a ring of round stones: whoever looks from above sees a landing place
		for i = 0, 13 do
			local a = pi + 0.35 + i / 13 * (pi - 0.7)
			b:blob(
				v3(2.4, 1.5, 2) * (0.8 + hash(i, 4) * 0.5),
				2,
				cf(-3.6 + cos(a) * 25, 0.3, -2 + sin(a) * 19),
				vary(c(206, 198, 206), 0.86 + hash(i, 5) * 0.22),
				Mesh.rough(0.14, 1.6, i + 3)
			)
		end
	end)
	s:put("wood", function(b)
		-- somebody has sat here for a while: a box with tools, a bench of a plank
		local at = cf(8.6, 0, 6.4) * ang(0, 0.4, 0)
		b:box(v3(2.6, 1, 1.4), 0.1, at * cf(0, 0.5, 0), c(196, 130, 82))
		b:tube(
			{ at * v3(-1.1, 1, 0), at * v3(-1, 1.9, 0), at * v3(1, 1.9, 0), at * v3(1.1, 1, 0) },
			0.1,
			6,
			c(150, 100, 70)
		)
	end)
end

-- half of the outline of the body at z, from the belly over the side to the roof
local function hull(b: Carve.Builder)
	local rings, cols = {}, {}
	local n = 16
	for i = 0, n do
		local t = i / n * 2 - 1
		local k = (1 - math.abs(t) ^ 5) ^ 0.5
		k = math.max(k, 0.05)
		rings[i + 1] = Mesh.ring(
			cf(0, TALL / 2 + 0.2 - (1 - k) * 0.5, -t * LONG / 2),
			WIDE * (0.72 + 0.28 * k) * k ^ 0.3,
			TALL * (0.78 + 0.22 * k) * k ^ 0.3,
			28,
			4.2
		)
		cols[i + 1] = YELLOW
	end
	b:loft(rings, cols)
	b:paint(function(p: Vector3): Color3
		if p.Y > TALL * 0.84 then
			return CREAM
		elseif p.Y < 1.9 + sin(p.Z * 0.9) * 0.34 then
			return GREEN
		end
		return YELLOW
	end)
end

-- a window as they remember it: nearly round, no two alike
local function window(b: Carve.Builder, g: Carve.Builder, at: CFrame, w: number, h: number, seed: number)
	local function outline(k: number): { Vector2 }
		local out = {}
		for i = 0, 17 do
			local a = i / 18 * pi * 2
			local r = 1 + sin(a * 2 + seed) * 0.05
			out[i + 1] = v2(cos(a) * (w / 2 + k) * r, sin(a) * (h / 2 + k) * r)
		end
		return out
	end
	b:extrude(outline(0.34), 0.5, 0.16, at, GREEN)
	g:extrude(outline(0), 0.3, 0.04, at * cf(0, 0, -0.16), c(170, 160, 92))
end

local function wing(b: Carve.Builder)
	-- a leaf with ribs, made for much smaller people. Its root is at 0
	local out = {}
	for i = 0, 12 do
		local a = i / 12 * pi
		out[i + 1] = v2(9.6 * sin(a) ^ 0.8 * (if i < 6 then 1 else 0.96), cos(a) * -3.4 - 1.6 * sin(a))
	end
	b:extrude(out, 0.5, 0.2, ang(-pi / 2, 0, 0), MINT)
	for i = -2, 2 do
		b:tube(
			{ v3(0.4, 0.3, i * 0.7), v3(5, 0.42, i * 1.05 + 0.6), v3(8.6 - math.abs(i), 0.3, i * 0.9 + 1.2) },
			0.14,
			6,
			GREEN
		)
	end
	b:blob(v3(1.4, 1.2, 4.4), 2, cf(0.1, 0, 0), GREEN)
end

function Spot.pieces(_: Color3, _: string): { [string]: () -> MeshPart? }
	local side = -WIDE / 2 + 0.05 -- the side that looks to the street
	local panes = {
		{ 5.8, 3, 2.7 },
		{ 1.8, 2.7, 3 },
		{ -2.4, 3.1, 2.6 },
	}
	return {
		Body = function()
			return Craft.piece("Body", "soft", function(b)
				hull(b)
				local none = Mesh.new()
				for i, w in panes do
					for _, e in { -1, 1 } do
						window(
							b,
							none,
							cf(e * -side, 5.5, w[1]) * ang(0, if e < 0 then pi / 2 else -pi / 2, 0),
							w[2],
							w[3],
							i + e
						)
					end
				end
				-- the big one in front, and the smile below
				window(b, none, cf(0, 5.6, -LONG / 2 + 0.35) * ang(0.06, 0, 0), 6.8, 3, 2)
				local mouth = {}
				for i = 0, 10 do
					local t = i / 5 - 1
					mouth[i + 1] = v3(t * 2.7, 2.5 + t * t * 0.9, -LONG / 2 + 0.1 + math.abs(t) * 0.55)
				end
				b:tube(mouth, 0.2, 7, DARK)
				-- door on this side, near the front: too narrow and too high
				b:box(v3(0.3, 5.4, 3), 0.16, cf(side - 0.02, 3.6, -7.6), GREEN)
				b:box(v3(0.3, 4.6, 2.3), 0.14, cf(side - 0.14, 3.7, -7.6), CREAM)
				b:blob(Vector3.one * 0.5, 2, cf(side - 0.36, 3.4, -6.8), YELLOW)
				-- the hole: the skin is torn, wires look out
				b:lathe(
					{ v2(0, 0), v2(1.75, 0.02), v2(2.05, 0.22), v2(2.15, 0) },
					11,
					cf(side + 0.04, 3.4, 9) * ang(0, 0, pi / 2),
					DARK
				)
				for i = 0, 4 do
					local a = i * 1.3
					local at = v3(side, 3.4 + cos(a) * 0.8, 9 + sin(a) * 0.8)
					b:tube(
						Mesh.curve(
							{ at, at + v3(-0.8, 0.2, sin(a) * 0.3), at + v3(-1.1, -0.8 - i * 0.12, sin(a) * 0.7) },
							3
						),
						0.09,
						5,
						if i % 2 == 0 then c(210, 84, 66) else c(70, 140, 170)
					)
				end
				-- two feelers with round ends instead of an aerial
				for _, e in { -1, 1 } do
					b:tube(
						Mesh.curve(
							{ v3(e * 1.5, TALL, -9), v3(e * 1.9, TALL + 1.5, -9.4), v3(e * 2.6, TALL + 2.3, -10.2) },
							4
						),
						0.13,
						6,
						GREEN
					)
					b:blob(Vector3.one * 0.9, 2, cf(e * 2.7, TALL + 2.5, -10.3), MINT)
				end
				-- where the lamps sit
				for _, e in { -1, 1 } do
					b:lathe(
						{ v2(1.5, 0), v2(1.5, 0.5), v2(1.2, 0.6), v2(0, 0.55) },
						18,
						cf(e * 3.1, 3.7, -LONG / 2 + 0.95) * ang(-pi / 2, 0, 0) * ang(0, 0, 0),
						GREEN
					)
				end
			end, { low = 0.8, high = 1.05, under = 0.25, grain = 0.03 })
		end,
		Panes = function()
			return Craft.piece("Panes", "glow", function(b)
				local none = Mesh.new()
				for i, w in panes do
					for _, e in { -1, 1 } do
						window(
							none,
							b,
							cf(e * -side, 5.5, w[1]) * ang(0, if e < 0 then pi / 2 else -pi / 2, 0),
							w[2] * 0.96,
							w[3] * 0.96,
							i + e
						)
					end
				end
				window(none, b, cf(0, 5.6, -LONG / 2 + 0.35) * ang(0.06, 0, 0), 6.6, 2.9, 2)
			end)
		end,
		Lamp = function()
			return Craft.piece("Lamp", "soft", function(b)
				b:lathe(
					{ v2(0.4, 0), v2(1.25, 0.5), v2(1.45, 1), v2(1.45, 1.25), v2(1.2, 1.3) },
					18,
					ang(-pi / 2, 0, 0),
					CREAM
				)
			end)
		end,
		Bulb = function()
			return Craft.piece("Bulb", "glow", function(b)
				b:blob(v3(2.3, 2.3, 0.9), 2, cf(0, 0, -1.15), c(196, 178, 104))
			end)
		end,
		WingL = function()
			return Craft.piece("WingL", "soft", function(b)
				wing(b)
				b:mirrorX()
				-- only the half that looks to -x
				local p, col, f = b.p, b.c, b.f
				local n, m = #p // 2, #f // 2
				b.p, b.c, b.f = table.move(p, n + 1, #p, 1, {}), table.move(col, n + 1, #col, 1, {}), {}
				for i = 1, m do
					b.f[i] = f[m + i] - n
				end
			end)
		end,
		WingR = function()
			return Craft.piece("WingR", "soft", wing)
		end,
		Patch = function()
			return Craft.piece("Patch", "soft", function(b)
				-- one of our cushion covers, with a cross of tape
				b:box(v3(0.36, 4.7, 4.9), 0.16, CFrame.identity, c(214, 92, 72))
				for _, e in { -1, 1 } do
					b:box(v3(0.2, 0.7, 5.6), 0.06, cf(-0.24, 0, 0) * ang(e * 0.76, 0, 0), CREAM)
				end
			end)
		end,
	}
end

function Spot.live(l: Live.Live)
	local kit: any = l.kit
	local parts: { [string]: BasePart } = {}
	for _, name in { "Body", "Panes", "WingL", "WingR", "Patch" } do
		parts[name] = l:set(name, CFrame.identity) :: any
	end
	for i = 1, 2 do
		parts["Lamp" .. i] = l:set("Lamp", CFrame.identity) :: any
		parts["Bulb" .. i] = l:set("Bulb", CFrame.identity) :: any
	end
	local bulb = parts.Bulb1
	local shine: PointLight? = nil
	if bulb then
		local p = Instance.new("PointLight")
		p.Color, p.Range, p.Brightness = c(214, 240, 170), 26, 0
		p.Parent = bulb
		shine = p
	end
	-- the sun stands behind it, so the side everybody looks at would be brown: its own warm light on it
	local side = Instance.new("Part")
	side.Anchored, side.CanCollide, side.CanQuery, side.CanTouch, side.CastShadow = true, false, false, false, false
	side.Transparency, side.Size = 1, Vector3.one * 0.2
	side.Parent = l.model
	local warm: { PointLight } = {}
	for _, z in { -7, 6 } do
		local a = Instance.new("Attachment")
		a.Position = v3(0, 0, z)
		a.Parent = side
		local p = Instance.new("PointLight")
		p.Color, p.Range, p.Brightness, p.Shadows = c(255, 236, 190), 24, 0, false
		p.Parent = a
		table.insert(warm, p)
	end
	-- the fakes: they wait beside what is broken, and one of them reads the plan upside down
	local crew: { any } = {}
	for i = 1, 3 do
		local f = l:figure("alien", i * 3 + 1)
		if f then
			crew[i] = {
				f = f,
				home = BusPlan.MEND[i] + v3(3 + (i % 2) * 0.6, 0, if i == 1 then 2.4 else -3),
				at = 0,
				going = false,
				gone = false,
			}
		end
	end
	local function world(at: CFrame): CFrame
		return l.model:GetPivot() * at
	end
	for _, m in crew do
		m.f:place(world(CFrame.lookAt(m.home, v3(14, m.home.Y, -14))))
	end
	local done = { 0, 0, 0 }
	local up, fly, since = 0, 0, 0
	local step = "broken"
	table.insert(l.steps, function(self: any, dt: number)
		local t = self.t
		local w = kit.state().wreck
		local now = if w and l.here then w.step else step
		if now ~= step then
			step, since = now, 0
			if now == "boards" then
				for i, m in crew do
					m.at = 0.5 + i * 0.9
					m.going = true
				end
			elseif now == "stays" then
				-- into our bus, with cards of their own. The little one is left standing
				for i, m in crew do
					m.f:walk({ BusPlan.STEP_OUT.Position + v3(1, 0, i - 2), BusPlan.IN }, function()
						m.gone = true
						m.f:place(cf(0, -400, 0))
					end, 9)
				end
			elseif now == "flies" then
				kit.sound("wreck_flies", STANDS.Position)
			end
		end
		since += dt
		for n = 1, 3 do
			local want = if step ~= "broken" then 1 elseif w and l.here then w.done[n] or 0 else 0
			done[n] += (want - done[n]) * (1 - math.exp(-dt * 5))
		end
		local whole = (done[1] + done[2] + done[3]) / 3
		if step ~= "broken" then
			up = math.min(1, up + dt / 2.6)
		end
		if step == "flies" or step == "gone" and not (w and w.how == "stay") then
			fly += dt
		end
		-- lies on its side, stands up, hovers, goes home
		local k = soft(up)
		local base = LIES:Lerp(STANDS, k) * cf(0, sin(t * 1.5) * 0.24 * k, 0)
		local away = math.max(0, fly - 1.6)
		if away > 0 then
			-- first straight up, then over our heads and away in a wide bow
			local a = away * 0.34
			base = cf(-away * away * 0.9, away * away * 1.5 + away * 2, -away * away * 2.7)
				* base
				* ang(math.min(away * 0.12, 0.42), 0, 0)
				* ang(0, 0, sin(a) * 0.3)
				* ang(0, math.min(away * 0.09, 0.4), 0)
		end
		local at = world(base)
		local function put(name: string, where: CFrame)
			local p = parts[name]
			if p then
				p.CFrame = at * where * cf(p:GetAttribute("Offset") :: Vector3)
			end
		end
		put("Body", CFrame.identity)
		side.CFrame = at * cf(-WIDE / 2 - 8, 6.5, 0)
		for _, p in warm do
			p.Brightness = 0.95 + 0.5 * whole
		end
		put("Panes", CFrame.identity)
		-- the lamp on the street side hangs on its wire
		local d = soft(done[1])
		local swing = sin(t * 2.1) * 0.16 * (1 - d)
		put("Lamp1", cf(-3.1, 3.7 - 2 * (1 - d), -LONG / 2 + 0.5 - 0.5 * (1 - d)) * ang(-1.2 * (1 - d), swing, swing))
		put("Bulb1", cf(-3.1, 3.7 - 2 * (1 - d), -LONG / 2 + 0.5 - 0.5 * (1 - d)) * ang(-1.2 * (1 - d), swing, swing))
		put("Lamp2", cf(3.1, 3.7, -LONG / 2 + 0.5))
		put("Bulb2", cf(3.1, 3.7, -LONG / 2 + 0.5))
		-- the wing leans on the body until somebody holds it in its place. In the air both beat like those of a bee
		d = soft(done[2])
		local beat = sin(t * (if step == "flies" then 26 else 7)) * (if step == "flies" then 0.34 else 0.12) * k
		put(
			"WingL",
			cf(-WIDE / 2 - 0.2, 6.9 - 3.8 * (1 - d), 0.5) * ang(0, 0.12 * (1 - d), 1.12 * (1 - d) - 0.3 * d - beat)
		)
		put("WingR", cf(WIDE / 2 + 0.2, 6.9, 0.5) * ang(0, 0, 0.3 + beat))
		d = soft(done[3])
		put(
			"Patch",
			cf(-WIDE / 2 - 0.18 - 1.6 * (1 - d), 3.4 - 2.9 * (1 - d), 9 + 2.6 * (1 - d))
				* ang(0.1 * (1 - d), 0, (1 - d) * 1.45)
		)
		-- light comes on with every repair; when it flies it winks twice with both lamps
		local on = 0.25 + 0.75 * whole
		if step == "broken" then
			on *= if math.noise(t * 7, 3) > 0.12 + whole * 0.4 then 0.5 else 1
		end
		if fly > 0.3 and fly < 1.7 then
			on = if (fly - 0.3) % 0.7 < 0.3 then 0.05 else 1.3
		end
		for i = 1, 2 do
			local p = parts["Bulb" .. i]
			if p then
				p.Color = c(84, 78, 62):Lerp(c(255, 255, 255), clamp(on, 0, 1))
			end
		end
		if parts.Panes then
			parts.Panes.Color = c(110, 104, 84):Lerp(c(255, 255, 255), clamp(0.3 + 0.7 * whole, 0, 1))
		end
		if shine then
			shine.Brightness = on * 1.5
		end
		for i, m in crew do
			if m.going and not m.gone and since > m.at then
				if not m.leaps then
					m.leaps = true
					m.f:hop(world(cf(32.4 - WIDE / 2 - 0.4, -0.4, -27.2)).Position, 0.8)
				elseif since > m.at + 0.85 then
					m.gone = true
					m.f:place(cf(0, -400, 0))
				end
			elseif step == "broken" and (t + i * 1.3) % 4 < dt then
				m.f:hop(
					world(cf(m.home + v3(hash(i, math.floor(t)) - 0.5, 0, hash(math.floor(t), i) - 0.5))).Position,
					0.45
				)
			end
		end
	end)
	l.inside = STANDS.Position
end

return Spot
