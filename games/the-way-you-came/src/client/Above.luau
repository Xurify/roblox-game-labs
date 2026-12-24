--!strict
-- The view from above: the open model of the house on a dark table under one lamp, and the walk sewn into its floor.
-- Used by Caught and Result.
--   Above.prepare(plan)                 build the model ahead of time (yields; the same plan is built once)
--   Above.open(plan, x0, x1, y0, y1)    light, table and camera; the house fills that part of the screen (0 to 1)
--   Above.play(o): stop                 o = { path, from, to, seconds, loop?, events?, dolls?, person?, colour?, shirt?,
--                                             each? }; path { { t, x, z } }, t since the doorstep. Returns stop()
--                                       trips? = { { name, colour, x, z, most } }: everybody you went in for, in order.
--                                       Then each walk is sewn in the colour of its person (path, events of one long walk)
--   Above.row(o): stop                  people standing side by side on the table in front of the house. o = { list = { { name,
--                                       colour } }, x0, x1, y, tall (parts of the screen), mark? (a number: the empty place
--                                       of the next one), calm?, each? = fn(i) when number i has landed }
--   Above.spill(o): stop                a jar on the table tips over and n buttons roll out of it. o = { n, x, y, tall, after,
--                                       each? = fn(left) }
--   Above.ring(x, z)                    the red ring where it happened
--   Above.close()                       puts light and camera back
--   Above.clear()                       throws the model away
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Dollhouse = require(script.Parent.Dollhouse)
local Make = require(script.Parent.House.Make)
local Front = require(script.Parent.House.Front)
local Motion = require(script.Parent.Kit.Motion)
local Pegs = require(script.Parent.Pegs)
local Mesh = require(script.Parent.Kit.Mesh)
local Screen = require(script.Parent.Kit.Screen)
local Sewing = require(script.Parent.Kit.Sewing)
local Things = require(script.Parent.House.Things)

local Above = {}
local v3, cf = Vector3.new, CFrame.new
local part = Make.part
local Mat = Enum.Material
local AT = cf(3000, 0, 3000)
local LONG = 16 -- the longer side of the model
local DELAY = 15
local FOV = 34

type Row = { number }
type Event = { t: number, what: string, x: number, z: number }
export type Trip = { name: string, colour: string, x: number, z: number, most: number? }
export type Play = {
	trips: { Trip }?,
	path: { Row },
	from: number,
	to: number,
	seconds: number,
	loop: boolean?,
	events: { Event }?,
	dolls: number?, -- most at once
	person: string?, -- who is carried, "" = the player
	colour: Color3?, -- that person's yarn
	shirt: Color3?,
	each: ((number) -> ())?, -- time of the walk, every frame
}

local scene: { plan: any, folder: Folder, house: Dollhouse.Dollhouse, w: number, d: number, tall: number }? = nil
local building = false

function Above.prepare(plan: any)
	while building do
		task.wait()
	end
	if scene and scene.plan == plan then
		return
	end
	Above.clear()
	building = true
	if not Pegs.loaded then
		Pegs.load()
	end
	local f = Instance.new("Folder")
	f.Name = "Above"
	f.Parent = workspace
	-- the table
	for i = -6, 6 do
		local shade = ((i * 37) % 5) / 5
		part(
			f,
			v3(120, 1, 5.94),
			AT * cf((i * 13) % 9, -0.5, i * 6 + 4),
			Color3.fromRGB(92, 46, 32):Lerp(Color3.fromRGB(66, 32, 26), shade),
			Mat.Wood
		)
	end
	local bulb = part(f, Vector3.one * 0.2, AT * cf(0, 21, -3) * CFrame.Angles(-math.pi / 2, 0, 0), Sewing.gold)
	bulb.Name = "Bulb"
	bulb.Transparency = 1
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Front
	l.Angle = 62
	l.Range = 60
	l.Brightness = 3.4
	l.Color = Color3.fromRGB(255, 222, 176)
	l.Shadows = true
	l.Parent = bulb
	local ok, house = pcall(Dollhouse.new, plan, AT, LONG, f)
	if ok then
		local box = house.model:GetExtentsSize()
		local base = house.model:FindFirstChild("Base") :: BasePart?
		scene = {
			plan = plan,
			folder = f,
			house = house,
			w = if base then base.Size.X else box.X,
			d = if base then base.Size.Z else box.Z,
			tall = house.tall,
		}
	else
		warn("[Above] " .. tostring(house))
		f:Destroy()
	end
	building = false
end

function Above.clear()
	if scene then
		scene.folder:Destroy()
		scene = nil
	end
end

-- ---------------------------------------------------------------- the camera
local right, facing = Vector3.xAxis, CFrame.identity -- of the picture, so that pegs can look at you
local function frame(x0: number, x1: number, y0: number, y1: number): CFrame
	local s = scene :: any
	local v = workspace.CurrentCamera.ViewportSize
	local aspect = v.X / math.max(1, v.Y)
	local tan = math.tan(math.rad(FOV / 2))
	-- a long house lies on its side, the front door on the left
	local yaw = if s.d > s.w * 1.1 then math.rad(74) else math.rad(-14)
	local flat = v3(math.sin(yaw), 0, math.cos(yaw))
	local look = (flat * math.cos(math.rad(56)) - v3(0, math.sin(math.rad(56)), 0)).Unit
	local corners = {}
	for _, x in { -0.5, 0.5 } do
		for _, z in { -0.5, 0.5 } do
			for _, y in { 0, 1 } do
				table.insert(corners, (AT * cf(x * s.w, y * (s.tall + 0.5), z * s.d)).Position)
			end
		end
	end
	local target, far = AT.Position, 30
	local cam = CFrame.identity
	for _ = 1, 14 do
		cam = CFrame.lookAt(target - look * far, target)
		local a0: number = math.huge
		local a1: number = -math.huge
		local b0: number = math.huge
		local b1: number = -math.huge
		for _, c in corners do
			local p = cam:PointToObjectSpace(c)
			local x, y = p.X / (-p.Z * tan * aspect) * 0.5 + 0.5, 0.5 - p.Y / (-p.Z * tan) * 0.5
			a0 = math.min(a0, x)
			a1 = math.max(a1, x)
			b0 = math.min(b0, y)
			b1 = math.max(b1, y)
		end
		far *= 1 + (math.max((a1 - a0) / (x1 - x0), (b1 - b0) / (y1 - y0)) - 1) * 0.8
		local dx, dy = (a0 + a1 - x0 - x1) / 2, (b0 + b1 - y0 - y1) / 2
		target += cam.RightVector * dx * 2 * far * tan * aspect - cam.UpVector * dy * 2 * far * tan
	end
	right = cam.RightVector
	facing = CFrame.lookAt(Vector3.zero, -flat) * CFrame.Angles(0.38, 0, 0) -- leaning back a little, to show a face
	-- the lamp hangs on our side, so that everybody's front is lit
	local bulb = s.folder:FindFirstChild("Bulb") :: BasePart?
	if bulb then
		bulb.CFrame = CFrame.lookAt(AT.Position - flat * 13 + v3(0, 19, 0), AT.Position)
	end
	return cam
end

local KEEP = { "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "ColorShift_Top" }
local before: { [string]: any }? = nil
local cameraWas: Enum.CameraType? = nil
local fovWas = 66
local hold: RBXScriptConnection? = nil
local area = { 0, 1, 0, 1 }
function Above.open(plan: any, x0: number, x1: number, y0: number, y1: number)
	Above.prepare(plan)
	if not scene then
		return
	end
	area = { x0, x1, y0, y1 }
	local L = Lighting :: any
	if not before then
		local b: { [string]: any } = {}
		for _, k in KEEP do
			b[k] = L[k]
		end
		before = b
	end
	L.Brightness = 0.35
	L.Ambient = Color3.fromRGB(64, 66, 96)
	L.OutdoorAmbient = Color3.fromRGB(64, 66, 96)
	L.ExposureCompensation = 0.35
	local cam = workspace.CurrentCamera
	if not cameraWas then
		cameraWas, fovWas = cam.CameraType, cam.FieldOfView
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = FOV
	local at = frame(x0, x1, y0, y1)
	local size = cam.ViewportSize
	if hold then
		hold:Disconnect()
	end
	hold = RunService.RenderStepped:Connect(function()
		if cam.ViewportSize ~= size and scene then
			size = cam.ViewportSize
			at = frame(area[1], area[2], area[3], area[4])
		end
		cam.CFrame = at
		cam.FieldOfView = FOV
	end)
	cam.CFrame = at
end

local stops: { () -> () } = {}
function Above.close()
	for _, f in stops do
		f()
	end
	table.clear(stops)
	if hold then
		hold:Disconnect()
		hold = nil
	end
	local L = Lighting :: any
	for k, v in before or {} do
		L[k] = v
	end
	before = nil
	if cameraWas then
		local cam = workspace.CurrentCamera
		cam.CameraType = cameraWas
		cam.FieldOfView = fovWas
		cameraWas = nil
	end
end

-- ---------------------------------------------------------------- the walk
local function where(path: { Row }, t: number): (number, number)
	local n = #path
	if t <= path[1][1] then
		return path[1][2], path[1][3]
	end
	local lo, hi = 1, n
	while hi - lo > 1 do
		local mid = (lo + hi) // 2
		if path[mid][1] <= t then
			lo = mid
		else
			hi = mid
		end
	end
	local a, b = path[lo], path[hi]
	local k = if b[1] > a[1] then math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1) else 0
	return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
end

-- Words and rings lie on the glass: the camera does not move while they are there.
local glass = Screen.layer("AboveSigns", 18) -- the camera measures from the safe area too
local function onGlass(at: Vector3, g: GuiObject)
	local p = workspace.CurrentCamera:WorldToViewportPoint(at)
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Position = UDim2.fromOffset(p.X, p.Y)
end
local function sign(at: Vector3, text: string): TextLabel
	local l = Sewing.text(glass, text, Sewing.px(20, 40), Color3.fromHex("FFD65C"), true)
	l.Size = UDim2.fromOffset(Sewing.px(50, 100), Sewing.px(26, 50))
	onGlass(at + v3(0, 0.9, 0), l)
	return l
end

function Above.play(o: Play): () -> ()
	local s = scene
	local path = o.path
	if not s or #path < 2 then
		return function() end
	end
	local house = s.house
	local f = Instance.new("Folder")
	f.Name = "Walk"
	f.Parent = s.folder
	local events: { Event } = table.clone(o.events or {})
	table.sort(events, function(a: Event, b: Event)
		return a.t < b.t
	end)
	-- every trip: when somebody was picked up, and when they were out
	local trips: { Trip } = o.trips
		or {
			{
				name = o.person or "",
				colour = "#" .. (o.colour or Sewing.gold):ToHex(),
				x = (s.plan :: any).person.x,
				z = (s.plan :: any).person.z,
			},
		}
	local many = o.trips ~= nil
	local picks: { number }, outs: { number } = {}, {}
	for i = 1, #trips do
		picks[i], outs[i] = math.huge, math.huge
	end
	do
		local at = 1
		for _, e in events do
			if e.what == "pickup" and at <= #trips then
				picks[at] = math.min(picks[at], e.t)
			elseif e.what == "out" then
				if at <= #trips then
					outs[at] = e.t
				end
				at += 1
			end
		end
	end
	local function tripAt(t: number): number
		for i = 1, #trips do
			if t <= outs[i] then
				return i
			end
		end
		return #trips
	end
	-- running stitches at even distances
	-- small houses get big stitches
	local fine = math.clamp(house.scale / 0.12, 0.5, 1)
	local STEP, SIZE = 0.56 * fine, 0.34 * fine
	type Stitch = { t: number, at: CFrame, gold: boolean, trip: number, part: BasePart? }
	local sewn: { Stitch } = {}
	local lastAt: Vector3? = nil
	local gone = 0
	for _, row in path do
		if row[1] >= o.from - 0.01 and row[1] <= o.to + 0.01 then
			local p = house.place(row[2], row[3])
			local was = lastAt
			if not was then
				lastAt = p
			else
				local move = p - was
				local long = move.Magnitude
				if long > 1e-3 then
					local dir = move / long
					local need = STEP - gone
					local done = 0
					while long - done >= need do
						done += need
						need = STEP
						gone = 0
						local trip = tripAt(row[1])
						local gold = row[1] >= picks[trip]
						-- the way out lies beside the way in, and every trip beside the one before
						local lane = if gold then 0.09 else -0.03
						if many then
							lane = ({ -0.06, 0.13, 0.32, -0.25, 0.5, -0.44 })[((trip - 1) * 2 + (if gold then 1 else 0)) % 6 + 1]
						end
						local side = dir:Cross(Vector3.yAxis) * lane * fine
						local at = was
							+ dir * (done - SIZE / 2)
							+ side
							+ v3(0, (if gold then 0.05 else 0.03) + trip * 0.012, 0)
						table.insert(
							sewn,
							{ t = row[1], at = CFrame.lookAt(at, at + dir), gold = gold, trip = trip, part = nil }
						)
					end
					gone += long - done
					lastAt = p
				end
			end
		end
	end
	for _, st in sewn do
		local p =
			part(f, v3(0.1 * fine, 0.05, SIZE), cf(0, -300, 0), if st.gold then Sewing.gold else Sewing.cream, Mat.Neon)
		p.CastShadow = false
		p.Color = if st.gold then Color3.fromRGB(226, 124, 10) else Color3.fromRGB(190, 176, 146)
		if many then
			-- the colour of whoever it was for: dark on the way to them, bright on the way out
			local _, c = pcall(Color3.fromHex, trips[st.trip].colour)
			local h, sat = c:ToHSV()
			p.Color =
				Color3.fromHSV(h, math.min(1, sat * (if st.gold then 1.35 else 0.75)), if st.gold then 0.95 else 0.62)
			p.Size = v3((if st.gold then 0.19 else 0.12) * fine, 0.05, SIZE * (if st.gold then 1.1 else 0.8))
		end
		st.part = p
	end
	local tall = math.clamp(house.scale * 17, 0.95, 1.5)
	local shirt = o.shirt or Sewing.shirt(0)
	local you = Pegs.new(f, "you", shirt, tall)
	local dolls = {}
	for k = 1, math.min(if many then 8 else o.dolls or 8, 8) do
		dolls[k] = Pegs.new(f, "doll", shirt, tall)
	end
	local last = math.floor((o.to - path[1][1]) / DELAY) + 1 -- the highest doll there has ever been
	local persons: { BasePart? } = {}
	if o.person or many then
		for i, p in trips do
			if many or picks[i] < math.huge then
				local ok, c = pcall(Color3.fromHex, p.colour)
				persons[i] =
					Pegs.new(f, if p.name == "" then "you" else p.name, if ok then c else Sewing.gold, tall * 0.94)
			end
		end
	end
	-- which dolls broke when: the nearest ones to the spot
	local dead: { [number]: number } = {}
	type Chip = { part: BasePart, v: Vector3, spin: Vector3 }
	type Mark = { t: number, parts: { BasePart }, gui: GuiObject?, at: Vector3?, chips: { Chip }?, on: number? }
	local marks: { Mark } = {}
	for _, e in events do
		if e.what == "crash" or e.what == "snap" then
			local near = {}
			for k = 1, if many then last else #dolls do
				if e.t - DELAY * k > 0 and not dead[k] then
					local x, z = where(path, e.t - DELAY * k)
					table.insert(near, { k = k, d = (x - e.x) ^ 2 + (z - e.z) ^ 2 })
				end
			end
			table.sort(near, function(a: any, b: any)
				return a.d < b.d
			end)
			for i = 1, if e.what == "crash" then 2 else 1 do
				if near[i] and near[i].d < 200 then
					dead[near[i].k] = e.t
				end
			end
			local at = house.place(e.x, e.z) + v3(0, 0.12, 0)
			local cross: { BasePart } = {}
			for i = -1, 1, 2 do
				local c = part(
					f,
					v3(0.19, 0.06, 1.05),
					cf(at) * CFrame.Angles(0, i * math.pi / 4, 0),
					Color3.fromRGB(226, 34, 18),
					Mat.Neon
				)
				c.CastShadow = false
				table.insert(cross, c)
			end
			-- the same burst as in the house: splinters, a flash, and the picture holds for a moment
			local chips: { Chip } = {}
			local rng = Random.new(math.floor(e.t * 100))
			for i = 1, if e.what == "crash" then 22 else 13 do
				local chip = part(
					f,
					v3(rng:NextNumber(0.12, 0.2), 0.08, rng:NextNumber(0.4, 1)),
					cf(0, -300, 0),
					if i % 2 == 0 then Color3.fromRGB(255, 62, 30) else Color3.fromRGB(236, 178, 108),
					Mat.Neon
				)
				chip.CastShadow = false
				local a = rng:NextNumber(0, math.pi * 2)
				local out = rng:NextNumber(2, 6.5)
				table.insert(chips, {
					part = chip,
					v = v3(math.cos(a) * out, rng:NextNumber(4, 10), math.sin(a) * out),
					spin = rng:NextUnitVector() * rng:NextNumber(6, 16),
				})
			end
			table.insert(marks, { t = e.t, parts = cross, gui = nil, at = at, chips = chips } :: Mark)
		elseif e.what == "close" then
			local pay = (e :: any).pay or 3
			local g = sign(house.place(e.x, e.z), "+" .. pay)
			table.insert(marks, { t = e.t, parts = {}, gui = g } :: Mark)
		end
	end
	local HIDE = cf(0, -300, 0)
	-- every crash holds the walk for a moment
	local HOLD = 0.4
	local rate = (o.to - o.from) / o.seconds
	local holds: { number } = {}
	for _, m in marks do
		if m.chips and m.t > o.from and m.t < o.to then
			table.insert(holds, (m.t - o.from) / rate + #holds * HOLD)
		end
	end
	local total = o.seconds + #holds * HOLD
	local shown = 0
	local t0 = os.clock()
	local c: RBXScriptConnection
	local function show(k: number)
		local t = o.from + (o.to - o.from) * k
		while shown < #sewn and sewn[shown + 1].t <= t do
			shown += 1
			local st = sewn[shown]
			if st.part then
				st.part.CFrame = st.at
			end
		end
		for _, m in marks do
			local on = m.t <= t
			local pop = 1 + math.clamp(1 - (t - m.t) / math.max(0.1, (o.to - o.from) * 0.03), 0, 1) * 0.6
			for _, p in m.parts do
				p.Transparency = if on then 0 else 1
				p.Size = v3(0.19, 0.06, 1.05 * pop)
			end
			if m.gui then
				m.gui.Visible = on
			end
			local at = m.at
			if m.chips and at then
				if not on then
					m.on = nil
				elseif not m.on then
					m.on = os.clock()
				end
				local first = m.on
				local age = if first then os.clock() - first else 9
				for _, chip in m.chips do
					chip.part.CFrame = if age < 1
						then cf(at + chip.v * age + v3(0, 0.2 - 9 * age * age, 0)) * CFrame.Angles(
							chip.spin.X * age,
							chip.spin.Y * age,
							chip.spin.Z * age
						)
						else HIDE
					chip.part.Transparency = math.clamp((age - 0.6) / 0.4, 0, 1)
				end
			end
		end
		local bob = tall * 0.05
		local function put(p: BasePart, time: number, side: number, still: boolean)
			local x, z = where(path, time)
			local at = house.place(x, z) + right * side
			local hop = if still then 0 else math.abs(math.sin((os.clock() - t0) * 9 + time)) * bob
			Pegs.put(p, cf(at + v3(0, hop, 0)) * facing)
		end
		local stop = k >= 1
		put(you, t, 0, stop)
		for i, p in persons do
			if not p then
				continue
			end
			local safe = t > outs[i] and (outs[i] < o.to - 0.5 or t > outs[i] + 0.5) -- they stand in front of the house
			if safe or (i > 1 and t <= outs[i - 1]) then
				p.CFrame = HIDE
			elseif t >= picks[i] then
				put(p, t, tall * 0.42, stop)
			else
				Pegs.put(p, cf(house.place(trips[i].x, trips[i].z)) * facing)
			end
		end
		if many then
			-- the newest ones that are still whole, as many as there were at once
			local most = trips[tripAt(t)].most or 8
			local n = 0
			for i = last, 1, -1 do
				local mine = t - DELAY * i
				if mine > 0 and (not dead[i] or t < dead[i]) and n < math.min(most, #dolls) then
					n += 1
					put(dolls[n], mine, 0, stop)
				end
			end
			for i = n + 1, #dolls do
				dolls[i].CFrame = HIDE
			end
		else
			for i, d in dolls do
				local mine = t - DELAY * i
				if mine > 0 and (not dead[i] or t < dead[i]) then
					put(d, mine, 0, stop)
				else
					d.CFrame = HIDE
				end
			end
		end
		if o.each then
			o.each(t)
		end
	end
	c = RunService.RenderStepped:Connect(function()
		local real = os.clock() - t0
		local k = real / o.seconds
		if real > total + o.seconds * 0.22 and o.loop then
			t0 = os.clock()
			k = 0
			shown = 0
			for _, st in sewn do
				if st.part then
					st.part.CFrame = HIDE
				end
			end
		end
		if k > 0 then
			for _, at in holds do
				if real > at then
					k -= math.min(HOLD, real - at) / o.seconds
				end
			end
		end
		show(math.min(1, k))
	end)
	show(0)
	local function stop()
		c:Disconnect()
		for _, m in marks do
			if m.gui then
				m.gui:Destroy()
			end
		end
		f:Destroy()
	end
	table.insert(stops, stop)
	return stop
end

-- ---------------------------------------------------------------- on the table, in front of the house
-- The place on the table under a point of the screen, and how many studs the whole height of the screen is there.
-- And the way something has to lean back there to look at you.
local function under(x: number, y: number): (Vector3, number, CFrame)
	local cam = workspace.CurrentCamera
	local v = cam.ViewportSize
	local ray = cam:ViewportPointToRay(x * v.X, y * v.Y)
	local k = if ray.Direction.Y < -0.01 then (AT.Position.Y - ray.Origin.Y) / ray.Direction.Y else 30
	local at = ray.Origin + ray.Direction * k
	local flat = (-ray.Direction * v3(1, 0, 1)).Unit
	local down = math.asin(math.clamp(-ray.Direction.Y, 0, 1))
	return at,
		2 * k * math.tan(math.rad(cam.FieldOfView / 2)),
		CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(math.max(0, down - 0.42), 0, 0)
end
-- The lamp hangs over the house. What stands in front of it gets a small one of its own, from where you sit
local function shine(into: Instance, x: number, y: number)
	local at = under(x, y)
	local eye = workspace.CurrentCamera.CFrame.Position
	local from = part(into, Vector3.one * 0.1, CFrame.lookAt(at + (eye - at) * 0.5 + v3(0, 1, 0), at), Sewing.gold)
	from.Transparency = 1
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Front
	l.Angle, l.Range, l.Brightness = 52, 40, 2.1
	l.Color = Color3.fromRGB(255, 226, 184)
	l.Shadows = true
	l.Parent = from
end

export type People = {
	list: { { name: string, colour: string } },
	x0: number,
	x1: number,
	y: number,
	tall: number,
	mark: number?,
	calm: boolean?,
	each: ((number) -> ())?,
}
function Above.row(o: People): () -> ()
	local s = scene
	if not s then
		return function() end
	end
	local f = Instance.new("Folder")
	f.Name = "Row"
	f.Parent = s.folder
	local n = #o.list
	local slots = n + (if o.mark then 1 else 0)
	local v = workspace.CurrentCamera.ViewportSize
	local step = math.min((o.x1 - o.x0) / math.max(1, slots), o.tall * 0.62 * v.Y / v.X)
	local left = (o.x0 + o.x1) / 2 - step * (slots - 1) / 2
	local pegs, landed = {}, {}
	local _, high = under(left, o.y)
	local size = high * o.tall
	for i, p in o.list do
		local ok, c = pcall(Color3.fromHex, p.colour)
		-- their own lamp is strong: white wool has to stay wool under it
		local tone = if ok then c else Sewing.gold
		local much = math.max(0, tone.R * 0.3 + tone.G * 0.6 + tone.B * 0.1 - 0.55)
		pegs[i] = Pegs.new(f, if p.name == "" then "you" else p.name, tone:Lerp(Color3.new(), much * 0.7), size)
		pegs[i].CFrame = cf(0, -300, 0)
	end
	shine(f, (o.x0 + o.x1) / 2, o.y - 0.03)
	local gap = math.min(0.3, 1.6 / math.max(1, n))
	local t0 = os.clock()
	local sign_: Frame? = nil
	local mark = o.mark
	local function place()
		local t = if o.calm then 99 else os.clock() - t0
		for i, p in pegs do
			local at, _, stands = under(left + (i - 1) * step, o.y)
			local k = (t - 0.35 - (i - 1) * gap) / 0.34
			if k <= 0 then
				p.CFrame = cf(0, -300, 0)
			else
				local y, lean = 0, 0
				if k < 1 then
					-- hops out of the house and lands beside the others
					y = (1 - k) * size * 1.1 + math.sin(k * math.pi) * size * 0.5
					lean = (1 - k) * 0.5
				else
					if not landed[i] then
						landed[i] = true
						if o.each then
							o.each(i)
						end
					end
					local since = t - 0.35 - (i - 1) * gap - 0.34
					y = math.abs(math.sin(since * 9)) * size * 0.16 * math.exp(-since * 4)
						+ math.max(0, math.sin(since * 2.1 - i * 0.8) - 0.82) * size * 0.5
					lean = math.sin(since * 1.4 + i) * 0.03
				end
				Pegs.put(p, cf(at) * stands * cf(0, y, 0) * CFrame.Angles(0, 0, lean))
			end
		end
		if mark and not sign_ and t > 0.35 + n * gap + 0.55 then
			-- the empty place beside them: this is what you go for next time
			local d = o.tall * v.Y * 0.78
			local g = Sewing.frame(glass, "Mark", UDim2.fromOffset(d, d))
			g.AnchorPoint = Vector2.new(0.5, 0.5)
			Sewing.dashes(g, d)
			local l = Sewing.text(g, tostring(mark), math.round(d * 0.56), Sewing.gold, true)
			l.Size = UDim2.fromScale(1, 1)
			sign_ = g
			if not o.calm then
				Motion.pop(g, 1.35)
			end
		end
		if sign_ then
			local cam = workspace.CurrentCamera.ViewportSize
			sign_.Position = UDim2.fromOffset((left + n * step) * cam.X, (o.y - o.tall * 0.4) * cam.Y)
		end
	end
	place()
	local c = RunService.RenderStepped:Connect(place)
	local done = false
	local function stop()
		if not done then
			done = true
			c:Disconnect()
			f:Destroy()
			if sign_ then
				sign_:Destroy()
			end
		end
	end
	table.insert(stops, stop)
	return stop
end

export type Spill = {
	n: number,
	x: number,
	y: number,
	tall: number,
	after: number,
	each: ((number) -> ())?,
	calm: boolean?,
}
function Above.spill(o: Spill): () -> ()
	local s = scene
	local glassJar = Front.jar()
	if not s or not glassJar then
		if o.each then
			o.each(0)
		end
		return function() end
	end
	local f = Instance.new("Folder")
	f.Name = "Spill"
	f.Parent = s.folder
	local at, high = under(o.x, o.y)
	local k = high * o.tall / 2.3
	local cam = workspace.CurrentCamera.CFrame
	shine(f, o.x - 0.05, o.y - 0.03)
	local side = -(cam.RightVector * v3(1, 0, 1)).Unit
	local near = (-cam.LookVector * v3(1, 0, 1)).Unit
	local jar = Mesh.place(glassJar, cf(at), f, k)
	jar.Transparency = 0.55
	jar.Color = Color3.fromRGB(196, 218, 255)
	jar.CastShadow = false
	local offset = (glassJar:GetAttribute("Offset") :: Vector3?) or Vector3.zero
	local cork = part(f, v3(0.4, 1.2, 1.2) * k, cf(at), Color3.fromRGB(196, 150, 100), Mat.Wood)
	cork.Shape = Enum.PartType.Cylinder
	type Loose = {
		p: BasePart,
		home: CFrame,
		at: Vector3,
		v: Vector3,
		turn: CFrame,
		spin: Vector3,
		go: number,
		out: boolean,
	}
	local list: { Loose } = {}
	local n = math.clamp(o.n, 1, 34)
	local size = (if n < 14 then 0.78 else 0.62) * k -- a few have to be seen as well as many
	local rng = Random.new(o.n)
	for i = 1, n do
		local a = i * 2.4
		local r = if i % 6 == 0 then 0.08 else 0.44
		local home = cf(math.cos(a) * r, 0.18 + ((i - 1) // 6) * 0.17, math.sin(a) * r)
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), a, rng:NextNumber(-0.3, 0.3))
		local p = Things.put("button", f, cf(at) * home, size, Sewing.gold:Lerp(Color3.new(), (i % 3) * 0.05))
		p.CastShadow = false
		list[i] = {
			p = p,
			home = home,
			at = Vector3.zero,
			v = Vector3.zero,
			turn = CFrame.identity,
			spin = rng:NextUnitVector() * rng:NextNumber(3, 9),
			-- the ones on top leave first
			go = o.after + 0.34 + (n - i) / n * 0.95 + rng:NextNumber(0, 0.08),
			out = false,
		}
	end
	local left = o.n
	local t0, was = os.clock(), os.clock()
	local tip = cf(at + side * 0.8 * k) -- the edge it falls over
	local axis = -near -- it falls towards the middle of the picture
	local floor = AT.Position.Y + 0.14 * k
	local c = RunService.RenderStepped:Connect(function()
		local clock = os.clock()
		local t = if o.calm then clock - t0 + o.after + 2 else clock - t0
		local dt = math.min(0.05, clock - was)
		was = clock
		-- a shiver, then over it goes, and it rocks once on its side
		local shiver = if t > o.after - 0.45 and t < o.after then math.sin(t * 60) * 0.035 else 0
		local over = math.clamp((t - o.after) / 0.36, 0, 1)
		local angle = over * over * 1.62
		if over >= 1 then
			angle -= math.abs(math.sin((t - o.after - 0.36) * 11)) * 0.16 * math.exp(-(t - o.after - 0.36) * 5)
		end
		local base = tip * CFrame.fromAxisAngle(-axis, angle + shiver) * cf(-side * 0.8 * k)
		jar.CFrame = base * cf(offset * k)
		local free = math.clamp((t - o.after - 0.12) / 0.55, 0, 1)
		cork.CFrame = if free <= 0
			then base * cf(0, 2.2 * k, 0) * CFrame.Angles(0, 0, math.pi / 2)
			else cf(
				at
					+ side * (2.2 + free * 2.6) * k
					+ near * free * 1.2 * k
					+ v3(0, 0.6 * k + math.sin(free * math.pi) * 1.4 * k, 0)
			) * CFrame.Angles(free * 5, 1, math.pi / 2 + free * 4)
		for _, b in list do
			if t < b.go then
				Things.moveTo(b.p, base * cf(b.home.Position * k) * b.home.Rotation, size)
			else
				if not b.out then
					b.out = true
					left = math.max(0, left - math.ceil(o.n / n))
					b.at = (base * cf(0, 2 * k, 0)).Position
					-- along the table and a little up it: they must not roll out of the picture
					b.v = side * rng:NextNumber(3, 10) * k
						+ near * rng:NextNumber(-4.5, 1.5) * k
						+ v3(0, rng:NextNumber(0, 3) * k, 0)
					if o.each then
						o.each(left)
					end
				end
				b.v -= v3(0, 26 * k * dt, 0)
				b.at += b.v * dt
				if b.at.Y < floor then
					b.at = v3(b.at.X, floor, b.at.Z)
					b.v = v3(b.v.X * 0.86, math.abs(b.v.Y) * 0.36, b.v.Z * 0.86)
					if b.v.Magnitude < 1.2 * k then
						b.v = Vector3.zero
						b.spin *= 0.8
					end
				end
				b.v *= 1 - math.min(1, dt * 0.7)
				local fast = math.min(1, b.v.Magnitude / k)
				b.turn *= CFrame.Angles(b.spin.X * dt * fast, b.spin.Y * dt * fast, b.spin.Z * dt * fast)
				if b.at.Y < floor + 0.02 * k then
					-- it wobbles down onto its flat side
					b.turn = b.turn:Lerp(CFrame.Angles(0, b.spin.Y, 0), math.min(1, dt * 7))
				end
				Things.moveTo(b.p, cf(b.at) * b.turn, size)
			end
		end
	end)
	local done = false
	local function stop()
		if not done then
			done = true
			c:Disconnect()
			f:Destroy()
		end
	end
	table.insert(stops, stop)
	return stop
end

function Above.ring(x: number, z: number)
	local s = scene
	if not s then
		return
	end
	local full = Sewing.px(70, 170)
	local i = Sewing.hoop(glass, Sewing.red)
	onGlass(s.house.place(x, z) + v3(0, 0.5, 0), i)
	local t0 = os.clock()
	local function size()
		local k = math.min(1, (os.clock() - t0) / 0.28)
		local w = full * (1.6 - 0.6 * (1 - (1 - k) ^ 3))
		i.Size = UDim2.fromOffset(w, w)
	end
	size()
	local c = RunService.RenderStepped:Connect(size)
	table.insert(stops, function()
		c:Disconnect()
		i:Destroy()
	end)
end

return Above
