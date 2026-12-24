--!strict
--[[ Cloth right in front of the lens: thick knitted edges that come from the corners. They hang on the camera and follow what they
are told softly, so they can turn back at any moment.
  Flaps.build()                              (yields)
  Flaps.tuck(i, k)                           corner 1..4 (low left, low right, high left, high right): 0 away, 1 up to a slit, 1.3 shut
  Flaps.fold(k, dark)                        you lie under a fold: 0 away, 1 a slit between two edges; dark 0..1 her shadow on it
  Flaps.step(dt, cam, fov)  Flaps.shut() -> 0..1  how much is covered      Flaps.now(k)  all four at once, without the way ]]
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Skin = require(script.Parent.Skin)

local Flaps = {}
local clamp, sin = math.clamp, math.sin
local rgb = Color3.fromRGB

type Flap = {
	parts: { MeshPart },
	turn: number,
	deep: number,
	at: number,
	v: number,
	want: number,
	seed: number,
}
local corners: { Flap } = {}
local slit: { Flap } = {}
local lamp = Instance.new("Part")
lamp.Name = "FlapLamp"
lamp.Anchored, lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = true, false, false, false
lamp.Transparency, lamp.Size = 1, Vector3.one * 0.1
local light = Instance.new("PointLight")
light.Color, light.Range, light.Shadows = rgb(255, 206, 150), 7, false
light.Parent = lamp

-- hem along x at y = 0, the cloth hangs below it; +z is towards the eye
-- the skin of wool hides the colours of a mesh, so the cloth and its hem are two pieces, each with a dye of its own
local function sew(seed: number, cloth: Color3, hem: Color3, strands: boolean): { MeshPart }
	local b = Mesh.new()
	local band = Mesh.new()
	local NX, NY, W, H = 64, 16, 14, 5
	local function edge(x: number): number
		return 0.09 * sin(x * 1.3 + seed) + 0.05 * sin(x * 3.1 + seed * 2) - 0.006 * x * x
	end
	local base = #b.p
	for j = 0, NY do
		for i = 0, NX do
			local x = (i / NX - 0.5) * W
			local d = (j / NY) ^ 1.5 * H
			local fold = sin(x * 2.4 + seed + d * 0.5) * 0.1 + sin(x * 5.3 + seed * 3 - d * 0.8) * 0.04
			local z = fold * math.min(1, d * 1.2) - 0.009 * d * d + 0.05
			local shade = 0.72 + 0.28 * clamp(d * 1.6, 0, 1) + fold * 1.6
			b:vert(Vector3.new(x, edge(x) - d, z), Color3.new(shade, shade, shade))
		end
	end
	for j = 0, NY - 1 do
		for i = 0, NX - 1 do
			local n = base + j * (NX + 1) + i + 1
			b:quad(n, n + NX + 1, n + NX + 2, n + 1)
		end
	end
	-- the edge: a thick rolled band, sewn over with yarn
	local path = {}
	for i = 0, NX do
		local x = (i / NX - 0.5) * W
		path[i + 1] = Vector3.new(x, edge(x), 0.05)
	end
	band:tube(path, 0.17, 10)
	for i = 0, 52 do
		local x = (i / 52 - 0.5) * (W - 0.3)
		local loop = {}
		for k = 0, 7 do
			local a = math.rad(-125 + 250 * k / 7)
			loop[k + 1] = Vector3.new(x + 0.035 * k / 7, edge(x) + math.cos(a) * 0.19 - 0.03, 0.05 + sin(a) * -0.19)
		end
		b:tube(loop, 0.03, 5)
	end
	if strands then -- loose wool that stands up into the slit
		for i = 1, 38 do
			local x = (((i * 0.618) % 1) - 0.5) * W
			local h, lean = 0.16 + 0.3 * ((i * 0.37) % 1), sin(i * 2.1) * 0.28
			local hair = {}
			for k = 0, 6 do
				local t = k / 6
				hair[k + 1] = Vector3.new(
					x + lean * t + 0.05 * sin(t * 7 + i),
					edge(x) + 0.1 + h * t,
					0.08 + 0.1 * sin(t * 4 + i)
				)
			end
			band:tube(hair, function(t: number): number
				return 0.011 * (1.1 - t)
			end, 4)
		end
	end
	local out = {}
	for i, m in { b, band } do
		local p = m:build({ smooth = 75, uv = if i == 1 then 1.5 else 1.1, name = "Flap" })
		local skin = Skin.wool()
		if p then
			if skin then
				skin.Color = if i == 1 then cloth else hem
				skin.Parent = p
			end
			p.CastShadow = false
			table.insert(out, p)
		end
	end
	return out
end

local function flap(
	list: { Flap },
	seed: number,
	cloth: Color3,
	hem: Color3,
	turn: number,
	deep: number,
	strands: boolean
)
	table.insert(list, {
		parts = sew(seed, cloth, hem, strands),
		turn = turn,
		deep = deep,
		at = 0,
		v = 0,
		want = 0,
		seed = seed,
	})
end

local built = false
function Flaps.build()
	if built then
		return
	end
	built = true
	local blue, cream = rgb(84, 104, 176), rgb(250, 230, 192)
	flap(corners, 1, blue, cream, math.rad(-24), 1.8, false)
	flap(corners, 2.7, blue, cream, math.rad(24), 2.05, false)
	flap(corners, 4.1, blue, cream, math.rad(180 + 24), 2.3, false)
	flap(corners, 5.9, blue, cream, math.rad(180 - 24), 2.55, false)
	local deep, warm = rgb(66, 82, 152), rgb(240, 204, 160)
	flap(slit, 7.3, deep, warm, 0, 1.9, true)
	flap(slit, 9.2, deep, warm, math.pi, 2, true)
end

function Flaps.tuck(i: number, k: number)
	local f = corners[i]
	if f then
		f.want = k
	end
end
function Flaps.want(i: number): number
	return if corners[i] then corners[i].want else 1
end
function Flaps.now(k: number)
	for _, f in corners do
		f.at, f.want, f.v = k, k, 0
	end
end
local shade = 0
function Flaps.fold(k: number, dark: number)
	for _, f in slit do
		f.want = k
	end
	shade = dark
end
-- 1 = in the bedroom: its warm lamp would turn blue wool black
local home = 0
function Flaps.room(k: number)
	home = k
end
function Flaps.shut(): number
	local k = 1
	for _, f in corners do
		k = math.min(k, clamp((f.at - 1) / 0.22, 0, 1))
	end
	return k
end

local function draw(f: Flap, dt: number, cam: CFrame, half: number, fast: number, gap: number): boolean
	if f.want <= 0 and f.at < 0.002 and math.abs(f.v) < 0.01 then
		f.at, f.v = 0, 0
		for _, p in f.parts do
			if p.Parent then
				p.Parent = nil
			end
		end
		return false
	end
	-- a soft spring without overshoot; long frames in small steps
	local rest = math.min(dt, 0.1)
	while rest > 0 do
		local h = math.min(rest, 1 / 120)
		f.v += (fast * fast * (f.want - f.at) - 2 * fast * f.v) * h
		f.at += f.v * h
		rest -= h
	end
	local t = os.clock()
	-- how far the edge is from the middle of the view
	local away = f.deep * half * 1.95 * (1 - f.at) + f.deep * gap * math.min(f.at, 1) - math.max(0, f.at - 1) * 2.4
	away += sin(t * 1.4 + f.seed) * 0.012 * f.deep
	local cf = cam
		* CFrame.new(0, 0, -f.deep)
		* CFrame.Angles(0, 0, f.turn)
		* CFrame.new(sin(f.seed * 3) * 0.2, -away, 0)
		* CFrame.Angles(-0.5 * (1 - math.min(f.at, 1)), 0, sin(t * 0.9 + f.seed) * 0.006)
	for _, p in f.parts do
		p.CFrame = cf * CFrame.new(p:GetAttribute("Offset") :: Vector3)
		if not p.Parent then
			p.Parent = workspace
		end
	end
	return true
end

function Flaps.step(dt: number, cam: CFrame, fov: number)
	local half = math.tan(math.rad(fov / 2))
	local any = false
	for _, f in corners do
		any = draw(f, dt, cam, half, 6.5, 0.07) or any
	end
	for _, f in slit do
		any = draw(f, dt, cam, half, 8, 0.3) or any
	end
	lamp.Parent = if any then workspace else nil
	if any then
		lamp.CFrame = cam * CFrame.new(0.3, 0.7, 0.5)
		light.Color = rgb(255, 206, 150):Lerp(rgb(150, 178, 255), home)
		light.Brightness += ((0.8 + 2.4 * home) * (1 - 0.75 * shade) - light.Brightness) * math.min(1, dt * 12)
	end
end

return Flaps
