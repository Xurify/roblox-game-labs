--!strict
--!native
--[[ Fx: what trouble, dangers and the storm share. Small clay things that fly, bounce and shrink (one loop for all of them),
figures that ride along with the road, and the question where a place of the leg is now. ]]
local RunService = game:GetService("RunService")
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Fx = {}
local v3, cf = Vector3.new, CFrame.new
local WHITE = Color3.new(1, 1, 1)
local rng = Random.new()

-- ---------------------------------------------------------------- shapes, white, coloured by Color
local shapes: { [string]: MeshPart } = {}
local loading = false
function Fx.load()
	if loading then
		return
	end
	loading = true
	local function make(name: string, fill: (Mesh.Builder) -> (), o: any?)
		local b = Mesh.new()
		fill(b)
		shapes[name] = b:build(o or { smooth = 60, name = name }) :: any
	end
	make("puff", function(b)
		b:blob(Vector3.one, 2, nil, WHITE, Mesh.rough(0.07, 1.5, 3))
		b:shade({ low = 0.74, high = 1.04, grain = 0 })
	end, { smooth = 180, name = "puff" })
	-- smoke, as it is drawn in picture books: a bunch of soft balls
	make("smoke", function(b)
		b:blob(Vector3.one * 0.7, 2, nil, WHITE)
		for i = 1, 9 do
			local y = 1 - (i - 0.5) / 9 * 2
			local r, a = math.sqrt(1 - y * y), i * 2.4
			local s = 0.4 + (i * 5 % 4) * 0.06
			b:blob(Vector3.one * s, 1, cf(v3(math.cos(a) * r, y, math.sin(a) * r) * 0.3), WHITE)
		end
		b:shade({ low = 0.66, high = 1.06, under = 0.2, grain = 0 })
	end, { smooth = 180, name = "smoke" })
	-- a tongue of flame, bent once. Neon burns far brighter than its colour, so the colours are brown
	make("flame", function(b)
		local rings: { { Vector3 } }, colors: { Color3 } = {}, {}
		for i = 0, 12 do
			-- widest a quarter up, then ever thinner to a tip that leans over
			local k = i / 12
			local w = math.max(0.015, (1 - k) ^ 0.85 * (0.4 + 0.6 * math.sin(math.min(1, k * 4) * math.pi / 2)))
			rings[i + 1] = Mesh.ring(
				cf(math.sin(k * 4.4) * 0.3 * k, k - 0.5, math.sin(k * 3) * 0.08) * CFrame.Angles(math.pi / 2, 0, 0),
				w,
				w * 0.8,
				10,
				2
			)
			colors[i + 1] = if k < 0.3
				then Color3.fromRGB(186, 124, 44):Lerp(Color3.fromRGB(180, 88, 26), k / 0.3)
				else Color3.fromRGB(180, 88, 26):Lerp(Color3.fromRGB(138, 32, 20), (k - 0.3) / 0.7)
		end
		b:loft(rings, colors)
	end, { smooth = 180, name = "flame", material = Enum.Material.Neon })
	make("drop", function(b)
		b:blob(Vector3.one, 1, nil, WHITE)
	end)
	make("chip", function(b)
		b:box(Vector3.one, 0.12, nil, WHITE)
	end, { smooth = 20, name = "chip" })
	make("leaf", function(b)
		-- pointed at both ends, bent, folded along the middle, seen from both sides
		local function spine(q: number): Vector3
			return v3(0, 0.12 * math.sin(q / 5 * math.pi), q / 5 - 0.5)
		end
		for _, h in { -1, 1 } do
			local col = Color3.new(1, 1, 1):Lerp(Color3.new(0.8, 0.8, 0.8), if h > 0 then 0 else 1)
			local last = spine(0)
			for q = 1, 5 do
				local wide = math.sin((q / 5) ^ 0.8 * math.pi) * 0.3
				local edge = spine(q) + v3(h * wide, wide * 0.4, 0)
				for _, t in { { spine(q - 1), last, edge }, { spine(q - 1), edge, spine(q) } } do
					local a, b_, d = b:vert(t[1], col), b:vert(t[2], col), b:vert(t[3], col)
					b:tri(a, b_, d)
					b:tri(a, d, b_)
				end
				last = edge
			end
		end
	end)
	-- a note: somebody hums
	make("note", function(b)
		b:blob(v3(0.3, 0.22, 0.12), 1, cf(-0.12, -0.36, 0) * CFrame.Angles(0, 0, 0.4), WHITE)
		b:tube({ v3(0.12, -0.32, 0), v3(0.12, 0.5, 0) }, 0.045, 5, WHITE)
		b:tube({ v3(0.12, 0.5, 0), v3(0.34, 0.3, 0), v3(0.4, 0.04, 0) }, function(t)
			return 0.075 - t * 0.05
		end, 5, WHITE)
	end)
	make("marsh", function(b)
		b:lathe({
			Vector2.new(0, -0.5),
			Vector2.new(0.4, -0.48),
			Vector2.new(0.5, -0.36),
			Vector2.new(0.5, 0.36),
			Vector2.new(0.4, 0.48),
			Vector2.new(0, 0.5),
		}, 12, nil, WHITE)
		b:shade({ low = 0.8, high = 1.04, grain = 0.05 })
	end)
end

function Fx.shape(name: string, size: Vector3, at: CFrame, color: Color3, parent: Instance): BasePart
	local t = shapes[name]
	local p: BasePart
	if t then
		p = t:Clone()
	else
		-- while it is still being carved
		local q = Instance.new("Part")
		q.Shape = if name == "chip" or name == "leaf" then Enum.PartType.Block else Enum.PartType.Ball
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, false, false, false
		Surface.put(q, "plain")
		p = q
	end
	p.Size, p.Color, p.CFrame = size, color, at
	p.CastShadow = false
	p.Parent = parent
	return p
end

function Fx.part(parent: Instance, size: Vector3, at: CFrame, color: Color3, material: (Enum.Material | string)?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	if typeof(material) == "EnumItem" then
		Surface.raw(p, material)
	else
		Surface.put(p, (material :: string?) or "plain")
	end
	p.Size, p.Color, p.CFrame = size, color, at
	p.Parent = parent
	return p
end

-- ---------------------------------------------------------------- things that run by themselves, also when nobody steps them
type Loop = (dt: number, t: number) -> boolean?
local loops: { { f: Loop, t: number } } = {}
local link: RBXScriptConnection? = nil
local fling: (number) -> boolean
function Fx.run(f: Loop)
	table.insert(loops, { f = f, t = 0 })
	if not link then
		link = RunService.PreRender:Connect(function(dt)
			dt = math.min(dt, 0.1)
			for i = #loops, 1, -1 do
				local l = loops[i]
				l.t += dt
				local ok, over = pcall(l.f, dt, l.t)
				if not ok then
					warn("fx: " .. tostring(over))
				end
				if not ok or over then
					table.remove(loops, i)
				end
			end
			local busy = fling(dt)
			if #loops == 0 and not busy and link then
				link:Disconnect()
				link = nil
			end
		end)
	end
end

-- ---------------------------------------------------------------- flying bits
export type Bits = {
	n: number,
	at: Vector3,
	spread: Vector3?, -- box in which they begin
	dir: Vector3?, -- where they go, with speed
	speed: { number }?, -- from, to
	cone: number?, -- 0 straight, 1 everywhere
	size: { number },
	flat: Vector3?, -- times the size
	turn: CFrame?, -- all of them stand like this
	color: { Color3 },
	life: { number },
	fall: number?, -- studs a second squared, may be negative
	drag: number?,
	drift: Vector3?, -- the wind, or the road that runs away
	floor: number?, -- they bounce here
	bounce: number?,
	grow: number?, -- size at the end, times the size at the beginning
	shape: string?,
	spin: number?,
	material: Enum.Material?,
	clear: number?, -- how much one sees through it: steam, dust
}
type Bit = {
	p: BasePart,
	x: Vector3,
	v: Vector3,
	size: Vector3,
	t: number,
	life: number,
	fall: number,
	drag: number,
	drift: Vector3,
	floor: number?,
	bounce: number,
	grow: number,
	turn: CFrame,
	spin: Vector3,
}
local bits: { Bit } = {}
local MOST = 160
function Fx.fling(parent: Instance, o: Bits)
	local speed, life, spread = o.speed or { 0, 0 }, o.life, o.spread or Vector3.zero
	local dir = o.dir or Vector3.yAxis
	for _ = 1, o.n do
		if #bits >= MOST then
			break
		end
		local off = v3(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.5, 0.5)) * spread
		local way = (dir.Unit + rng:NextUnitVector() * (o.cone or 0.3)).Unit
		local s = rng:NextNumber(o.size[1], o.size[2])
		local size = Vector3.one * s * (o.flat or Vector3.one)
		local turn = o.turn or CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6))
		local p =
			Fx.shape(o.shape or "puff", size, cf(o.at + off) * turn, o.color[rng:NextInteger(1, #o.color)], parent)
		if o.material then
			Surface.raw(p, o.material)
		end
		if o.clear then
			p.Transparency = o.clear
		end
		table.insert(bits, {
			p = p,
			x = o.at + off,
			v = way * rng:NextNumber(speed[1], speed[2]),
			size = size,
			t = 0,
			life = rng:NextNumber(life[1], life[2]),
			fall = o.fall or 0,
			drag = o.drag or 0,
			drift = o.drift or Vector3.zero,
			floor = o.floor,
			bounce = o.bounce or 0.4,
			grow = o.grow or 0,
			turn = turn,
			spin = rng:NextUnitVector() * (o.spin or 3),
		})
	end
	if not link then
		Fx.run(function()
			return true
		end)
	end
end
function fling(dt: number): boolean
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		local k = b.t / b.life
		if k >= 1 or not b.p.Parent then
			b.p:Destroy()
			table.remove(bits, i)
			continue
		end
		b.v += v3(0, -b.fall * dt, 0)
		b.v *= math.exp(-b.drag * dt)
		b.x += (b.v + b.drift) * dt
		local floor = b.floor
		if floor and b.x.Y < floor + b.size.Y * 0.4 then
			b.x = v3(b.x.X, floor + b.size.Y * 0.4, b.x.Z)
			b.v = v3(b.v.X * 0.6, math.abs(b.v.Y) * b.bounce, b.v.Z * 0.6)
			b.spin *= 0.6
		end
		b.turn *= CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
		-- quick to come, slow to change, quick to go: nothing ever fades like smoke from a printer
		local s = math.min(1, b.t / 0.08) * (1 + (b.grow - 1) * (if b.grow > 0 then k else k ^ 4))
		s *= math.min(1, (1 - k) * 5)
		b.p.Size = b.size * math.max(s, 0.02)
		table.insert(parts, b.p)
		table.insert(frames, cf(b.x) * b.turn)
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return #bits > 0
end

-- ---------------------------------------------------------------- the road
-- Something that was built around the bus as it stands: where is that now, when it belongs to `dist` of this leg?
function Fx.frame(kit: any, dist: number): CFrame
	local road: any = kit.road
	if not road or not road.at then
		return CFrame.identity
	end
	local at: CFrame = (road :: any):at(dist, 0)
	-- the stand-in road counts from the ground in front of the door
	return if road.scene == nil and road.frame == nil then at * cf(0, -BusPlan.GROUND, -BusPlan.DOOR.Position.Z) else at
end
-- how far the bus is in this leg, as the road shows it
function Fx.dist(kit: any): number
	local road = kit.road
	if road and road.distance and road.scene then
		return road.distance
	end
	local s = kit.state()
	return if s then s.dist or 0 else 0
end
function Fx.speed(kit: any): number
	local road = kit.road
	return if road and road.speed then road.speed else 0
end
-- the road is there and will not be exchanged in the next moment
function Fx.ready(kit: any): boolean
	local road = kit.road
	return road ~= nil and (road.scene ~= nil or road.frame == nil) and not road.waiting
end

-- several parts that move as one: { part, where it belongs }
export type Group = { parts: { BasePart }, homes: { CFrame }, last: CFrame? }
function Fx.group(): Group
	return { parts = {}, homes = {}, last = nil }
end
function Fx.join(g: Group, part: BasePart?, home: CFrame?): BasePart?
	if part then
		table.insert(g.parts, part)
		table.insert(g.homes, home or part.CFrame)
		g.last = nil
	end
	return part
end
function Fx.move(g: Group, to: CFrame)
	if g.last == to then
		return
	end
	g.last = to
	local list = table.create(#g.parts, CFrame.identity)
	for i, home in g.homes do
		list[i] = to * home
	end
	workspace:BulkMoveTo(g.parts, list, Enum.BulkMoveMode.FireCFrameChanged)
end

function Fx.ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
-- goes a little too far and comes back
function Fx.over(t: number, much: number?): number
	t = math.clamp(t, 0, 1)
	local c = much or 1.7
	local u = t - 1
	return 1 + (c + 1) * u * u * u + c * u * u
end

-- the lamps in the bus fail for a moment. Once in 90 s, not more
local blinked = -math.huge
function Fx.blink(kit: any, seconds: number?): boolean
	local inside = kit.bus and kit.bus.inside
	if os.clock() - blinked < 90 or not inside or not inside.switch then
		return false
	end
	blinked = os.clock()
	kit.sound("lamps_fail", v3(0, 9, 0))
	inside:switch(false)
	task.delay(seconds or 0.5, function()
		local s = kit.state()
		inside:switch(s == nil or s.lit ~= false)
		kit.sound("lamps_back", v3(0, 9, 0))
	end)
	return true
end

return Fx
