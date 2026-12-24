--!strict
--[[ What a prank looks like from inside your own head, until the real paws can do it: foam running down the picture, a slit
between the lid and the box, the brim of a hat. Fills only what is missing in Crew.paws. Drawn just in front of the eyes, only
while it is there.
  Paws.fill(paws)    adds foam(seconds), box(on) and hat(on) where they are missing ]]
local Run = game:GetService("RunService")
local cf, v3 = CFrame.new, Vector3.new
local AWAY = 1.2
local Paws = {}

type Bit = { p: BasePart, at: (number, number, number) -> CFrame } -- half the width, half the height, now
local bits: { [string]: { Bit } } = {}
local loop = false

local function step()
	local cam = workspace.CurrentCamera
	local view = cam.ViewportSize
	local h = AWAY * math.tan(math.rad(cam.FieldOfView / 2))
	local w = h * view.X / math.max(view.Y, 1)
	local now = os.clock()
	for _, list in bits do
		for _, b in list do
			b.p.CFrame = cam.CFrame * b.at(w, h, now)
		end
	end
end
local function clear(what: string)
	for _, b in bits[what] or {} do
		b.p:Destroy()
	end
	bits[what] = nil
	if loop and next(bits) == nil then
		loop = false
		Run:UnbindFromRenderStep("PlainPaws")
	end
end
local function show(what: string, list: { Bit })
	clear(what)
	bits[what] = list
	step()
	if not loop then
		loop = true
		Run:BindToRenderStep("PlainPaws", Enum.RenderPriority.Last.Value, step) -- after whatever moves the camera
	end
end
local function part(shape: Enum.PartType, size: Vector3, color: string, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Shape, p.Size, p.Color, p.Material = shape, size, Color3.fromHex(color), material
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Parent = workspace.CurrentCamera
	return p
end

local plain: { [string]: any } = {}
local hatted = false
-- lumps all round the edge, never in the middle: they slide down and melt
function plain.foam(seconds: number?)
	local rng, list, from, long = Random.new(), {}, os.clock(), seconds or 6
	for i = 1, 26 do
		local side = i % 2 * 2 - 1
		local top = i <= 14
		local x = if top then (i - 7.5) / 6.5 else side * rng:NextNumber(0.86, 1.08)
		local y = if top then rng:NextNumber(0.84, 1.1) else rng:NextNumber(-0.9, 0.8)
		local size = rng:NextNumber(0.3, 0.55)
		local slide, last = rng:NextNumber(0.03, 0.12), rng:NextNumber(0.6, 1)
		local p = part(Enum.PartType.Ball, Vector3.one * size, "E9EDF2", Enum.Material.SmoothPlastic)
		table.insert(
			list,
			{
				p = p,
				at = function(w: number, h: number, now: number)
					local t = now - from
					local k = math.clamp((long * last - t) / 1.6, 0, 1) * math.clamp(t / 0.12, 0, 1)
					p.Size = Vector3.one * math.max(size * k, 0.05)
					p.Transparency = if k <= 0.02 then 1 else 0
					return cf(x * w, (y - slide * t) * h, -AWAY)
				end,
			} :: Bit
		)
	end
	show("foam", list)
	task.delay(long, function()
		if bits.foam == list then
			clear("foam")
		end
	end)
end
-- cute soft mint-green goo drops near the screen edges after a refused fake spits at you; never covers the center
function plain.spit(seconds: number?)
	local rng, list, from, long = Random.new(19), {}, os.clock(), seconds or 4.5
	local drops = {
		{ -0.78, 0.56, 0.24, "9BE888" },
		{ -0.66, 0.34, 0.15, "7FD46E" },
		{ 0.74, 0.52, 0.22, "9BE888" },
		{ 0.62, 0.28, 0.14, "B2F09E" },
		{ -0.82, -0.26, 0.19, "8CE07A" },
		{ 0.79, -0.18, 0.21, "7FD46E" },
		{ 0.18, 0.76, 0.17, "9BE888" },
		{ -0.24, 0.74, 0.16, "B2F09E" },
	}
	for _, d in drops do
		local x, y, size, hex = d[1] :: number, d[2] :: number, d[3] :: number, d[4] :: string
		local slide = rng:NextNumber(0.05, 0.12)
		local last = rng:NextNumber(0.75, 1)
		local p = part(Enum.PartType.Ball, v3(size, size * 1.15, size * 0.45), hex, Enum.Material.SmoothPlastic)
		table.insert(
			list,
			{
				p = p,
				at = function(w: number, h: number, now: number)
					local t = now - from
					local pop = math.clamp(t / 0.08, 0, 1)
					local fade = math.clamp((long * last - t) / 1.1, 0, 1)
					local k = pop * fade
					p.Size = v3(size, size * (1.15 + math.min(t * 0.12, 0.35)), size * 0.45) * math.max(k, 0.04)
					p.Transparency = if k <= 0.02 then 1 else 0.12
					return cf(x * w, (y - slide * t) * h, -AWAY)
				end,
			} :: Bit
		)
	end
	show("spit", list)
	task.delay(long, function()
		if bits.spit == list then
			clear("spit")
		end
	end)
end
-- in the Lost and Found box: the lid above, the edge below, and you peep out between them
function plain.box(on: boolean)
	if not on then
		clear("box")
		return
	end
	local from = os.clock()
	local lid = part(Enum.PartType.Block, v3(6, 1.6, 0.1), "7A4B28", Enum.Material.Wood)
	local edge = part(Enum.PartType.Block, v3(6, 1.6, 0.1), "8A5832", Enum.Material.Wood)
	show("box", {
		{
			p = lid,
			at = function(_, h: number, now: number)
				local k = 1 - math.clamp((now - from) / 0.25, 0, 1)
				return cf(0, h * (0.3 + k) + 0.8 + math.sin(now * 9) * 0.02, -AWAY)
			end,
		},
		{
			p = edge,
			at = function(_, h: number)
				return cf(0, -h * 0.35 - 0.8, -AWAY - 0.05)
			end,
		},
	})
end
-- only the brim, at the very top. After a while you push it back: the mirror matters more
function plain.hat(on: boolean)
	if not on then
		hatted = false
		clear("hat")
		return
	end
	if hatted then
		return
	end
	hatted = true
	local from = os.clock()
	local brim = part(Enum.PartType.Cylinder, v3(0.07, 3.4, 3.4), "A06CCB", Enum.Material.SmoothPlastic)
	show("hat", {
		{
			p = brim,
			at = function(_, h: number, now: number)
				return cf(0, h * (0.93 + math.clamp((now - from - 12) / 1.5, 0, 1) * 0.3), -AWAY + 1.7)
					* CFrame.Angles(-0.05, 0, math.pi / 2 + 0.04)
			end,
		},
	})
	local mine = bits.hat
	task.delay(14, function()
		if bits.hat == mine then
			clear("hat")
		end
	end)
end

function Paws.fill(paws: any)
	for name, f in plain do
		if paws and paws[name] == nil then
			paws[name] = f
		end
	end
end
return Paws
