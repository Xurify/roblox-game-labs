--!strict
--[[ Glass: what you see while everything is being built. A drawn evening: hills, a village with its lights on, the storm at the
left edge, and the bus on its way across the page. Where the bus is, is how much is built. When all of it is there the bus
drives off the page and takes the page along. (It was a wet windscreen before, hence the name. The owner did not like that one.)
Everything is made of frames, so it stands there with the first picture and is sharp on every screen.
  Glass.show()                         at once, before anything else is loaded
  Glass.reach(k)                       how much is built, 0 to 1
  Glass.wipe(done?)                    away with the page, about 0.9 s
  Glass.dark(during, done?)            a short dark moment; during() happens while nobody can see it
  Glass.on()                           true while it covers the picture ]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Glass = {}
local hex, exp, sin, clamp = Color3.fromHex, math.exp, math.sin, math.clamp
local W, H = 1600, 900
local ROAD = 716

local gui: ScreenGui? = nil
local stage: Frame? = nil
local leaving = -1
local onDone: (() -> ())? = nil
local goal, shown, clock = 0.04, 0, 0
local moving: { { f: GuiObject, x: number, y: number, by: number, up: number, seed: number } } = {}
local bus: Frame? = nil
local wheels: { Frame } = {}
local heads: { { f: Frame, y: number } } = {}

local function box(
	p: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	colour: Color3,
	round: number?,
	z: number?
): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = colour
	f.BorderSizePixel = 0
	f.ZIndex = z or 1
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, round)
		c.Parent = f
	end
	f.Parent = p
	return f
end
local function ball(p: Instance, x: number, y: number, r: number, colour: Color3, z: number?): Frame
	return box(p, x, y, r * 2, r * 2, colour, r, z)
end
local function fade(f: Frame, list: { { any } }, turn: number?, clear: NumberSequence?)
	local g = Instance.new("UIGradient")
	local keys = {}
	for i, k in list do
		keys[i] = ColorSequenceKeypoint.new(k[1], hex(k[2]))
	end
	g.Color = ColorSequence.new(keys)
	g.Rotation = turn or 90
	if clear then
		g.Transparency = clear
	end
	g.Parent = f
end
local function layer(p: Instance, z: number): Frame
	local f = box(p, W / 2, H / 2, W, H, hex("000000"), nil, z)
	f.BackgroundTransparency = 1
	return f
end
-- drifts: this many units to the side and up, there and back
local function drift(f: GuiObject, by: number, up: number, seed: number)
	table.insert(moving, { f = f, x = f.Position.X.Offset, y = f.Position.Y.Offset, by = by, up = up, seed = seed })
end

local function cloud(p: Instance, x: number, y: number, k: number, colour: Color3, seed: number)
	local c = box(p, x, y, 10, 10, colour)
	c.BackgroundTransparency = 1
	for _, q in
		{ { 0, 0, 220, 38 }, { -34, -20, 110, 40 }, { 40, -26, 120, 52 }, { -78, 12, 130, 26 }, { 84, 13, 150, 24 } }
	do
		box(c, 5 + q[1] * k, 5 + q[2] * k, q[3] * k, q[4] * k, colour, q[4] * k / 2)
	end
	drift(c, 26, 0, seed)
end
local function house(p: Instance, x: number, y: number, w: number, h: number, wall: Color3, roof: Color3, z: number)
	-- the roof is a turned square behind the wall
	local r = box(p, x, y - h + 3, w * 0.86, w * 0.86, roof, 3, z)
	r.Rotation = 45
	box(p, x + w * 0.27, y - h - w * 0.42, w * 0.13, w * 0.4, roof:Lerp(hex("2B2440"), 0.25), nil, z - 1)
	box(p, x, y - h / 2 + 2, w, h, wall, 2, z + 1)
	for i, s in { -0.24, 0.24 } do
		local lit = box(p, x + w * s, y - h * 0.62, w * 0.24, w * 0.27, hex("FFE08A"), 2, z + 2)
		if (x // 1 + i) % 3 == 0 then
			lit.BackgroundColor3 = wall:Lerp(hex("2B2440"), 0.55)
		end
	end
	box(p, x, y - h * 0.16, w * 0.22, h * 0.36, roof:Lerp(hex("2B2440"), 0.35), 2, z + 2)
end
local function tree(p: Instance, x: number, y: number, k: number, colour: Color3, z: number)
	box(p, x, y - 18 * k, 7 * k, 40 * k, hex("5A4048"), 2, z)
	for _, q in { { 0, -62, 30 }, { -18, -46, 22 }, { 19, -45, 23 }, { 4, -82, 20 } } do
		ball(p, x + q[1] * k, y + q[2] * k, q[3] * k, colour:Lerp(hex("FFD98C"), if q[2] < -60 then 0.13 else 0), z + 1)
	end
end

local function drawBus(p: Instance): Frame
	local b = box(p, 0, ROAD, 10, 10, hex("000000"), nil, 20)
	b.BackgroundTransparency = 1
	local BODY, CREAM, TEAL, WOOD = hex("F2AE2E"), hex("FFF1D2"), hex("1F7F83"), hex("7A3F2A")
	-- the light it throws ahead
	local beam = box(b, 232, -36, 220, 62, hex("FFF0B0"), nil, 1)
	fade(
		beam,
		{ { 0, "FFF4C4" }, { 1, "FFF4C4" } },
		0,
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	)
	box(b, 0, 14, 268, 12, hex("3B2F4A"), 6, 1).BackgroundTransparency = 0.45
	-- luggage
	box(b, -44, -164, 46, 26, hex("B8503C"), 5, 2)
	box(b, 2, -160, 34, 20, hex("4B7A56"), 5, 2)
	box(b, -8, -147, 150, 5, WOOD, 2, 3)
	-- body: cream above, yellow below, one stripe
	box(b, 0, -76, 252, 142, CREAM, 34, 3)
	box(b, 0, -34, 252, 56, BODY, 20, 4)
	box(b, 0, -52, 252, 20, BODY, nil, 4)
	box(b, 0, -62, 252, 7, TEAL, nil, 5)
	-- windows, each with somebody behind it
	local FUR = { hex("C9713A"), hex("F4EEE2"), hex("8B6A52"), hex("6FA05A") }
	for i = 1, 4 do
		local x = -90 + (i - 1) * 46
		box(b, x, -100, 42, 50, TEAL, 11, 4)
		local pane = box(b, x, -100, 34, 42, hex("FFE3A0"), 8, 5)
		pane.ClipsDescendants = true
		local head = box(pane, 17, 30, 10, 10, FUR[i], nil, 6)
		head.BackgroundTransparency = 1
		for _, s in { -1, 1 } do
			if i == 2 then
				box(head, 5 + s * 5, -10, 5, 20, FUR[i], 3, 6)
			else
				ball(head, 5 + s * 8, -5, 4.5, FUR[i], 6)
			end
			ball(head, 5 + s * 4, 5, 1.6, hex("2B2440"), 8)
		end
		ball(head, 5, 7, 11, FUR[i], 7)
		table.insert(heads, { f = head, y = 30 })
	end
	-- the door and the windscreen
	box(b, 88, -78, 28, 92, TEAL, 8, 5)
	box(b, 88, -88, 19, 60, hex("FFE9B4"), 5, 6)
	box(b, 115, -100, 18, 50, hex("CFE6E2"), 8, 5)
	ball(b, 122, -36, 9, hex("FFF6CF"), 6)
	box(b, 126, -12, 18, 9, hex("C9473A"), 4, 6)
	for _, x in { -76, 60 } do
		ball(b, x, -6, 27, hex("B98020"), 5)
		local w = ball(b, x, -2, 22, hex("2F2A3C"), 6)
		ball(w, 22, 22, 11, CREAM, 7)
		for i = 0, 1 do
			local s = box(w, 22, 22, 20, 3, hex("B98020"), nil, 8)
			s.Rotation = i * 90
		end
		table.insert(wheels, w)
	end
	return b
end

local function draw(s: Frame)
	local sky = box(s, W / 2, H / 2, W, H, hex("FFFFFF"), nil, 1)
	fade(sky, { { 0, "6E6AA0" }, { 0.32, "C98AA0" }, { 0.58, "F6B98A" }, { 0.75, "FBD79A" }, { 1, "FBD79A" } })
	for i, q in { { 236, 0.86 }, { 176, 0.76 }, { 122, 0.5 }, { 84, 0 } } do
		ball(s, 1130, 400, q[1], hex("FFF1C4"), 1 + i).BackgroundTransparency = q[2]
	end
	local high = layer(s, 6)
	cloud(high, 620, 190, 1.1, hex("F3C6B4"), 1)
	cloud(high, 1330, 150, 1.35, hex("E9B4B0"), 2.4)
	cloud(high, 960, 292, 0.8, hex("FAD9B4"), 4)
	-- the storm follows the bus
	local storm = layer(s, 7)
	for i, q in
		{
			{ -20, 60, 260, "3E365C" },
			{ 160, 20, 190, "463D66" },
			{ 60, 250, 200, "4B416B" },
			{ 250, 130, 130, "564B78" },
			{ -30, 420, 180, "564B78" },
			{ 130, 330, 110, "62568A" },
			{ 330, 40, 96, "6A5D90" },
		} :: { { any } }
	do
		drift(ball(storm, q[1], q[2], q[3], hex(q[4]), i), 16, 7, i * 1.7)
	end
	-- hills: large circles, the far ones pale
	local far = layer(s, 8)
	for _, q in { { 240, 1330, 800 }, { 860, 1490, 920 }, { 1480, 1360, 850 } } do
		ball(far, q[1], q[2], q[3], hex("C797A6"))
	end
	local mid = layer(s, 9)
	for i, q in { { 520, 1570, 960 }, { 1240, 1650, 1010 }, { -60, 1500, 900 } } do
		ball(mid, q[1], q[2], q[3], hex(if i == 2 then "8FA072" else "9CA67A"), 1)
	end
	for i, q in
		{
			{ 392, 634, 54, 46 },
			{ 470, 622, 66, 56 },
			{ 560, 628, 52, 44 },
			{ 640, 640, 60, 50 },
			{ 1086, 656, 60, 50 },
			{ 1168, 650, 72, 62 },
			{ 1262, 654, 54, 46 },
			{ 1352, 662, 62, 52 },
		}
	do
		house(
			mid,
			q[1],
			q[2],
			q[3],
			q[4],
			hex(({ "FBE7C6", "E8C39A", "D9D6CB" })[i % 3 + 1]),
			hex(({ "B8503C", "5E5A86", "C46A3E" })[i % 3 + 1]),
			4
		)
	end
	-- the church tower in the middle of the village
	box(mid, 712, 590, 40, 120, hex("E8D3B4"), 2, 4)
	local top = box(mid, 712, 530, 32, 32, hex("5E5A86"), 2, 3)
	top.Rotation = 45
	ball(mid, 712, 562, 10, hex("FFE9B0"), 6)
	for i, x in { 330, 806, 868, 1016, 1424, 1500 } do
		tree(mid, x, 664 + (i % 2) * 8, 0.62, hex(if i % 2 == 0 then "7C8F4E" else "C4763A"), 7)
	end
	local near = layer(s, 10)
	for _, q in { { 180, 1690, 1040 }, { 1010, 1890, 1220 }, { 1650, 1680, 1020 } } do
		ball(near, q[1], q[2], q[3], hex("6F8850"))
	end
	-- the road, its kerb, and what grows in front of it
	local ground = layer(s, 11)
	box(ground, W / 2, ROAD + 26, W + 40, 84, hex("8D7480"), nil, 1)
	box(ground, W / 2, ROAD - 16, W + 40, 9, hex("DCC7B4"), nil, 2)
	for i = 0, 26 do
		box(ground, i * 62 + (i % 2) * 14, ROAD + 12 + (i % 3) * 19, 30, 7, hex("9F8690"), 3, 2)
	end
	bus = drawBus(layer(s, 12))
	local front = layer(s, 13)
	box(front, W / 2, ROAD + 74, W + 40, 13, hex("E7D3BC"), nil, 1)
	box(front, W / 2, ROAD + 180, W + 40, 200, hex("4E6A45"), nil, 1)
	for i = 0, 32 do
		ball(
			front,
			i * 51,
			ROAD + 88 + (i % 3) * 5,
			26 + (i % 4) * 5,
			hex(if i % 3 == 0 then "5B7A4C" else "4E6A45"),
			2
		)
	end
	for i, x in { 70, 1540 } do
		tree(front, x, ROAD + 130, 2.5, hex(if i == 1 then "A85C34" else "3F5B40"), 3)
	end
	for i = 0, 15 do
		ball(
			front,
			170 + i * 84 + (i % 3) * 17,
			ROAD + 96 + (i % 4) * 22,
			5,
			hex(({ "F7E7C4", "E98A5A", "F2C14E" })[i % 3 + 1]),
			4
		)
	end
end

local step: RBXScriptConnection? = nil
local function frame(dt: number)
	dt = math.min(dt, 0.1)
	clock += dt
	local g, s, b = gui, stage, bus
	if not g or not s or not b then
		return
	end
	local v = g.AbsoluteSize
	local size = s:FindFirstChildOfClass("UIScale")
	if size then
		size.Scale = math.max(v.X / W, v.Y / H)
	end
	for _, m in moving do
		m.f.Position =
			UDim2.fromOffset(m.x + sin(clock * 0.16 + m.seed) * m.by, m.y + sin(clock * 0.31 + m.seed * 2) * m.up)
	end
	-- always a little on the way, so that nobody takes it for a frozen picture
	goal = math.min(goal + dt * 0.006, 0.97)
	local was = shown
	shown += (goal - shown) * (1 - exp(-dt * 1.1))
	-- what is seen of the stage: on a narrow screen its edges are cut off
	local half = v.X / math.max(v.X / W, v.Y / H) / 2
	local off = 0
	if leaving >= 0 then
		leaving += dt
		off = clamp(leaving / 0.55, 0, 1) ^ 2
	end
	local x = W / 2 - half * 0.72 + half * 1.44 * shown + off * half * 0.9
	local hop = math.abs(sin(clock * 5.2)) * 2.4
	b.Position = UDim2.fromOffset(x, ROAD - hop)
	b.Rotation = sin(clock * 5.2) * 0.5
	for _, w in wheels do
		w.Rotation += ((shown - was) * half * 1.44 + off * 30) / 22 * 57.3 + dt * 70
	end
	for i, h in heads do
		h.f.Position = UDim2.fromOffset(17, h.y + math.abs(sin(clock * 5.2 + i * 0.9)) * 2.2)
	end
	if leaving > 0.4 then
		local k = clamp((leaving - 0.4) / 0.6, 0, 1)
		k = k * k * (3 - 2 * k)
		s.Position = UDim2.fromScale(0.5 + k * 1.05, 0.5)
		if k >= 1 then
			if step then
				step:Disconnect()
				step = nil
			end
			g:Destroy()
			gui, stage, bus = nil, nil, nil
			moving, wheels, heads = {}, {}, {}
			local f = onDone
			onDone = nil
			if f then
				task.spawn(f)
			end
		end
	end
end

local function screen(name: string, order: number): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ScreenInsets = Enum.ScreenInsets.None -- to the very edge, also beside the notch of a telephone
	g.DisplayOrder = order
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	return g
end
function Glass.show()
	if gui then
		return
	end
	local g = screen("Glass", 60)
	local s = box(g, 0, 0, W, H, hex("F6B98A"))
	s.Position = UDim2.fromScale(0.5, 0.5)
	s.ClipsDescendants = true
	local size = Instance.new("UIScale")
	size.Parent = s
	stage, gui, leaving = s, g, -1
	draw(s)
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	frame(0)
	step = RunService.RenderStepped:Connect(frame)
end
function Glass.reach(k: number)
	goal = math.max(goal, k)
end
function Glass.wipe(done: (() -> ())?)
	if not gui then
		if done then
			done()
		end
		return
	end
	onDone, leaving, goal = done, 0, 0.97
end
function Glass.dark(during: () -> (), done: (() -> ())?)
	local g = screen("Dark", 61)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = hex("1B1830")
	f.BackgroundTransparency = 1
	f.Parent = g
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	task.spawn(function()
		local function to(from: number, want: number, seconds: number)
			local t = 0
			while t < seconds do
				t += task.wait()
				f.BackgroundTransparency = from + (want - from) * clamp(t / seconds, 0, 1)
			end
		end
		to(1, 0, 0.28)
		local ok, why = pcall(during)
		if not ok then
			warn("[Glass] " .. tostring(why))
		end
		task.wait(0.12)
		to(0, 1, 0.5)
		g:Destroy()
		if done then
			done()
		end
	end)
end
function Glass.on(): boolean
	return gui ~= nil and leaving < 0
end

return Glass
