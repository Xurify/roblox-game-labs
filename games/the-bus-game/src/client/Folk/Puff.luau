--!strict
-- Puff: soft round clouds, drops and little stars that burst out and shrink away. No smoke pictures, only felt balls.
local RunService = game:GetService("RunService")
local Surface = require(script.Parent.Parent.Kit.Surface)

local Puff = {}
type Bit = {
	part: BasePart,
	p: Vector3,
	v: Vector3,
	t: number,
	life: number,
	size: number,
	fall: number,
	spin: Vector3,
	grow: number,
}
local free: { [string]: { BasePart } } = { ball = {}, star = {} }
local live: { Bit } = {}
local folder: Folder? = nil
local rng = Random.new(5)
local running = false
Puff.held = false -- the demo films in slow motion and moves them itself with Puff.step

local function take(what: string): BasePart
	local p = table.remove(free[what])
	if not p then
		local q = Instance.new(if what == "star" then "WedgePart" else "Part") :: BasePart
		if what == "ball" then
			(q :: Part).Shape = Enum.PartType.Ball
		end
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		Surface.put(q, "plain")
		p = q
	end
	return p :: BasePart
end

local function step(dt: number)
	dt = math.min(dt, 0.1)
	for i = #live, 1, -1 do
		local b = live[i]
		b.t += dt
		local k = b.t / b.life
		if k >= 1 then
			b.part.Parent = nil
			table.insert(free[if b.part:IsA("WedgePart") then "star" else "ball"], b.part)
			table.remove(live, i)
		else
			b.v = b.v * math.exp(-dt * b.grow) - Vector3.new(0, b.fall * dt, 0)
			b.p += b.v * dt
			-- up at once, then slowly down to nothing
			local s = if k < 0.18 then (k / 0.18) ^ 0.5 else 1 - ((k - 0.18) / 0.82) ^ 1.7
			b.part.Size = Vector3.one * math.max(0.05, b.size * s)
			b.part.CFrame = CFrame.new(b.p) * CFrame.Angles(b.spin.X * b.t, b.spin.Y * b.t, b.spin.Z * b.t)
		end
	end
end

Puff.step = step

local function add(colour: Color3, b: Bit)
	if #live > 160 then
		return
	end
	if not running then
		running = true
		RunService.Heartbeat:Connect(function(dt)
			if not Puff.held then
				step(dt)
			end
		end)
	end
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name = "Puffs"
		f.Parent = workspace
		folder = f
	end
	b.part.Color = colour
	b.part.Size = Vector3.one * 0.05
	b.part.CFrame = CFrame.new(b.p)
	b.part.Parent = folder
	table.insert(live, b)
end

local function round(): Vector3
	return rng:NextUnitVector()
end

-- a cloud that bursts to all sides. big = studs across at its largest
function Puff.cloud(at: Vector3, big: number, a: Color3, b: Color3, count: number?)
	local n = count or 13
	for _ = 1, n do
		local d = round()
		d = Vector3.new(d.X, d.Y * 0.7 + 0.15, d.Z)
		add(a:Lerp(b, rng:NextNumber()), {
			part = take("ball"),
			p = at + d * big * 0.14,
			v = d * big * rng:NextNumber(1.5, 2.6),
			t = 0,
			life = rng:NextNumber(0.42, 0.8),
			size = big * rng:NextNumber(0.26, 0.5),
			fall = -0.8,
			spin = Vector3.zero,
			grow = 5,
		})
	end
end

-- paper bits: what is left of a disguise
function Puff.bits(at: Vector3, colours: { Color3 }, count: number, fast: number?)
	for i = 1, count do
		local d = round()
		add(colours[i % #colours + 1], {
			part = take("star"),
			p = at + d * 0.3,
			v = Vector3.new(d.X, math.abs(d.Y) + 0.7, d.Z) * (fast or 7) * rng:NextNumber(0.6, 1.1),
			t = 0,
			life = rng:NextNumber(0.7, 1.15),
			size = rng:NextNumber(0.1, 0.2),
			fall = 22,
			spin = round() * 14,
			grow = 0.8,
		})
	end
end

-- drops that jump off: sweat, slime, rain shaken out of a coat
function Puff.drops(at: Vector3, colour: Color3, count: number, fast: number?, size: number?)
	for _ = 1, count do
		local d = round()
		add(colour, {
			part = take("ball"),
			p = at + d * 0.25,
			v = Vector3.new(d.X, math.abs(d.Y) + 0.5, d.Z) * (fast or 4) * rng:NextNumber(0.6, 1.1),
			t = 0,
			life = rng:NextNumber(0.45, 0.75),
			size = (size or 0.12) * rng:NextNumber(0.7, 1.2),
			fall = 18,
			spin = Vector3.zero,
			grow = 0.5,
		})
	end
end

-- bubbles that rise in a glass bowl, a little faster than one breathes
function Puff.bubbles(at: Vector3, count: number)
	for i = 1, count do
		add(Color3.fromHex("EAFBFF"), {
			part = take("ball"),
			p = at + round() * 0.05,
			v = Vector3.new(rng:NextNumber(-0.25, 0.25), 0.5 + i * 0.12, rng:NextNumber(-0.1, 0.1)),
			t = 0,
			life = rng:NextNumber(0.55, 0.75),
			size = rng:NextNumber(0.07, 0.13),
			fall = -0.6,
			spin = Vector3.zero,
			grow = 0.6,
		})
	end
end

-- a visible breath cloud in the cold
function Puff.breath(at: Vector3, to: Vector3, size: number?)
	for i = 1, 3 do
		add(Color3.fromHex("EDF6FF"), {
			part = take("ball"),
			p = at + round() * 0.06,
			v = to * (0.65 + i * 0.48) + Vector3.new(0, 0.18, 0) + round() * 0.14,
			t = 0,
			life = 0.85 + i * 0.2,
			size = (size or 0.22) * (0.85 + i * 0.28),
			fall = -0.55,
			spin = Vector3.zero,
			grow = 1.35,
		})
	end
end

return Puff
