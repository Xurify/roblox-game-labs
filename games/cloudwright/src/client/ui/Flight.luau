--!strict
-- What a captain sees while flying: compass ribbon, brass dials, the hold filling with crates, the purse,
-- and one satchel that opens the chart table. Nothing else sits on the glass.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Client = script.Parent.Parent
local Art = require(Client.Art)
local Beasts = require(Client.Beasts)
local Shoals = require(Client.Shoals)
local Icons = require(Client.Kit.Icons)
local Motion = require(Client.Kit.Motion)
local Paint = require(Client.Kit.Paint)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)
local ShipCarry = require(Client.ShipCarry)
local Things = require(Client.Things)
local Look = require(script.Parent.Look)

local C = Color3.fromRGB
local pi = math.pi
local smooth = Paint.smooth

local Flight = {
	-- Where the captain asked to go: { id, name, x, z }.
	course = nil :: any,
	onSatchel = function() end,
}

local gui: ScreenGui
local latest: { [string]: any } = {}
local shown = true
local clusters: { { frame: Frame, home: UDim2, away: UDim2 } } = {}

local function cluster(name: string, w: number, h: number, pos: UDim2, anchor: Vector2, away: UDim2, k: number?): Frame
	local f = Look.box(gui, w, h, pos + away, anchor)
	f.Name = name
	Screen.autoScale(f, k or 0.66)
	table.insert(clusters, { frame = f, home = pos, away = pos + away })
	return f
end

------------------------------------------------------------------ compass ribbon

type Mark = { frame: Frame, label: TextLabel?, icon: TextLabel?, bearing: number, at: Vector3? }
local ribbonW = 600
local ribbonSpan = 150 -- degrees across the ribbon
local compassFrame: Frame
local compassClip: Frame
local ticks: { Mark } = {}
local zoneTag: TextLabel
local zonePlate: ImageLabel
type Pin = {
	frame: Frame,
	icon: TextLabel,
	label: TextLabel,
	near: number,
	dist: number,
	text: string,
	visible: boolean,
	crowded: boolean?,
}
local pins: { [string]: Pin } = {}

type CompassTarget = {
	id: string,
	icon: string,
	color: Color3,
	pos: Vector3,
	dist: number,
	stick: boolean,
}
local compassTargets: { [string]: CompassTarget } = {}
local compassScanAt = -math.huge
local compassRow: { Frame } = {}

local NAMES = { [0] = "N", [45] = "NE", [90] = "E", [135] = "SE", [180] = "S", [225] = "SW", [270] = "W", [315] = "NW" }

local function buildCompass()
	compassFrame =
		cluster("Compass", ribbonW, 56, UDim2.new(0.5, 0, 0, 14), Vector2.new(0.5, 0), UDim2.fromOffset(0, -150), 0.52)
	local cloth = Look.panel(compassFrame, "sail", ribbonW, 50)
	cloth.ZIndex = 1
	local clip = Look.box(compassFrame, ribbonW - 44, 50, UDim2.fromOffset(22, 0))
	clip.ClipsDescendants = true
	clip.ZIndex = 2
	compassClip = clip
	for b = 0, 345, 15 do
		local f = Look.box(clip, 2, 50)
		local name = NAMES[b]
		local tick = Instance.new("Frame")
		tick.BorderSizePixel = 0
		tick.BackgroundColor3 = if name then Art.Ink else Art.Copper
		tick.AnchorPoint = Vector2.new(0.5, 1)
		tick.Position = UDim2.fromOffset(0, 46)
		tick.Size = UDim2.fromOffset(2, if name then 7 else 10)
		tick.Parent = f
		local label: TextLabel? = nil
		if name then
			local l = Look.title(f, name, if #name == 1 then 27 else 20, if name == "N" then Art.Red else Art.Ink)
			l.AnchorPoint = Vector2.new(0.5, 0)
			Look.at(l, 0, 5, 50, 32)
			Look.centre(l)
			label = l
		end
		table.insert(ticks, { frame = f, label = label, icon = nil, bearing = b, at = nil })
	end
	for i, x in { 0, ribbonW } do
		local cap = Look.panel(
			compassFrame,
			"brass",
			30,
			60,
			UDim2.fromOffset(x, 25),
			Vector2.new(if i == 1 then 0.35 else 0.65, 0.5)
		)
		cap.ZIndex = 4
	end
	local needle = Icons.make(compassFrame, "triangle", 20, Art.Red)
	needle.Rotation = 180
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Position = UDim2.fromOffset(ribbonW / 2, -4)
	needle.ZIndex = 5
	Look.rim(needle, Art.Cream, 2)
	zonePlate = Look.panel(compassFrame, "teal", 236, 42, UDim2.fromOffset(ribbonW / 2, 58), Vector2.new(0.5, 0))
	zonePlate.ZIndex = 0
	zoneTag = Look.text(zonePlate, "Calm Shallows", 24, Art.Cream, true)
	zoneTag.Size = UDim2.fromScale(1, 0.96)
	Look.centre(zoneTag)
end

local function pin(id: string, icon: string, color: Color3): any
	local p = pins[id]
	if not p then
		local f = Look.box(compassClip, 2, 50)
		f.ZIndex = 3
		local i = Icons.make(f, icon, 25, color)
		i.AnchorPoint = Vector2.new(0.5, 0)
		i.Position = UDim2.fromOffset(0, 3)
		Look.rim(i, Art.Cream, 2.5)
		local l = Look.text(f, "", 20, Art.Ink, true)
		l.AnchorPoint = Vector2.new(0.5, 0)
		Look.at(l, 0, 27, 80, 22)
		Look.centre(l)
		Look.rim(l, Art.Cream, 2.5)
		local made: Pin = {
			frame = f,
			icon = i,
			label = l,
			near = 0,
			dist = 0,
			text = "",
			visible = true,
			crowded = nil,
		}
		p = made
		pins[id] = made
	end
	return p
end

local function placeMark(f: Frame, bearing: number, heading: number, stick: boolean?)
	local d = (bearing - heading + 540) % 360 - 180
	local half = (ribbonW - 44) / 2
	local x = d / ribbonSpan * (ribbonW - 44)
	if stick then
		x = math.clamp(x, -half + 18, half - 18)
	end
	local vis = math.abs(x) < half + 30
	if f.Visible ~= vis then
		f.Visible = vis
	end
	if vis then
		f.Position = UDim2.fromOffset(half + x, 0)
	end
end

local function bearingTo(from: Vector3, to: Vector3): number
	return math.deg(math.atan2(to.X - from.X, -(to.Z - from.Z))) % 360
end

local function scanCompass(at: Vector3)
	table.clear(compassTargets)
	local home, homeD = nil, math.huge
	for _, dock in Config.World.Docks :: { any } do
		local d = (Vector3.new(dock.pos[1], dock.pos[2], dock.pos[3]) - at).Magnitude
		if d < homeD and (dock.zone ~= "abyss" or latest.keelState == "ready") then
			home, homeD = dock, d
		end
	end
	if home then
		local dist = math.floor(homeD / 5) * 5
		compassTargets.dock = {
			id = "dock",
			icon = "bell",
			color = Art.Teal,
			pos = Vector3.new(home.pos[1], 0, home.pos[3]),
			dist = dist,
			stick = true,
		}
	end
	local course = Flight.course
	if course then
		local to = Vector3.new(course.x, at.Y, course.z)
		local away = (to - at).Magnitude
		if away < 110 then
			Flight.course = nil
			Sfx.play("reward", { vol = 0.6 })
		else
			compassTargets.course = {
				id = "course",
				icon = if course.id == "lantern" then "flame" else "flag",
				color = Art.Red,
				pos = to,
				dist = math.floor(away / 5) * 5,
				stick = true,
			}
		end
	end
	local l = latest.lantern
	if l and l.lit and not (course and course.id == "lantern") then
		local to = Vector3.new(l.x, l.y, l.z)
		compassTargets.lantern = {
			id = "lantern",
			icon = "flame",
			color = Art.Copper,
			pos = to,
			dist = math.floor((to - at).Magnitude / 5) * 5,
			stick = false,
		}
	end
	local c = Things.nearest(at, 1400)
	if c then
		compassTargets.crate = {
			id = "crate",
			icon = "gift-box",
			color = Art.Copper,
			pos = c.part.Position,
			dist = math.floor((c.part.Position - at).Magnitude / 5) * 5,
			stick = false,
		}
	end
	local beastAt, kind = Beasts.near(at, 900)
	if beastAt then
		local angry = kind ~= "whale"
		local id = if angry then "levi" else "whale"
		compassTargets[id] = {
			id = id,
			icon = if angry then "eye" else "fish",
			color = if angry then Art.Red else Art.Indigo,
			pos = beastAt,
			dist = math.floor((beastAt - at).Magnitude / 5) * 5,
			stick = angry,
		}
	end
	local hunter = latest.hunter
	if hunter then
		local from = Vector3.new(hunter.x, hunter.y, hunter.z)
		compassTargets.hunter = {
			id = "hunter",
			icon = "flame",
			color = Art.Red,
			pos = from,
			dist = math.floor((from - at).Magnitude / 5) * 5,
			stick = true,
		}
	end
	local shoal = Shoals.near(at, 700)
	if shoal then
		local flat = Vector3.new(shoal.X, at.Y, shoal.Z)
		-- Brighter than the whale's mark, which is the same fish in indigo.
		compassTargets.shoal = {
			id = "shoal",
			icon = "fish",
			color = Color3.fromRGB(44, 128, 204),
			pos = flat,
			dist = math.floor((flat - at).Magnitude / 5) * 5,
			stick = false,
		}
	end
	for id, target in compassTargets do
		local p = pin(id, target.icon, target.color)
		p.dist = target.dist
		local txt = tostring(target.dist)
		if p.text ~= txt then
			p.text = txt
			p.label.Text = txt
		end
	end
end

local function stepCompass(eye: CFrame, at: Vector3)
	local now = os.clock()
	if now - compassScanAt >= 0.1 then
		compassScanAt = now
		scanCompass(at)
	end
	local look = eye.LookVector
	local heading = math.deg(math.atan2(look.X, -look.Z)) % 360
	for _, m in ticks do
		placeMark(m.frame, m.bearing, heading)
	end
	for id, target in compassTargets do
		local p = pins[id]
		if p then
			placeMark(p.frame, bearingTo(at, target.pos), heading, target.stick)
		end
	end
	-- Two marks that touch: the nearer one keeps its number and stands in front, the other dims.
	table.clear(compassRow)
	for id, p in pins do
		if not compassTargets[id] then
			if p.frame.Visible then
				p.frame.Visible = false
			end
			continue
		end
		if not p.frame.Visible then
			continue
		end
		table.insert(compassRow, p.frame)
		local x, away = p.frame.Position.X.Offset, p.dist
		local crowded = false
		for other, q in pins do
			if
				other ~= id
				and compassTargets[other]
				and q.frame.Visible
				and math.abs(q.frame.Position.X.Offset - x) < 44
			then
				local far = q.dist
				crowded = crowded or far < away or (far == away and other < id)
			end
		end
		if p.crowded ~= crowded then
			p.crowded = crowded
			p.label.Visible = not crowded
			p.icon.TextTransparency = if crowded then 0.6 else 0
			p.frame.ZIndex = if crowded then 2 else 3
		end
	end
	-- Pins that would sit on each other slide apart, nearest thing to the needle first.
	if #compassRow > 1 then
		table.sort(compassRow, function(a: Frame, b: Frame)
			return a.Position.X.Offset < b.Position.X.Offset
		end)
		for i = 2, #compassRow do
			local prev, cur = compassRow[i - 1].Position.X.Offset, compassRow[i].Position.X.Offset
			local push = (52 - (cur - prev)) / 2
			if push > 0 then
				compassRow[i - 1].Position = UDim2.fromOffset(prev - push, 0)
				compassRow[i].Position = UDim2.fromOffset(cur + push, 0)
			end
		end
	end
	-- A letter steps aside when a pin sits on it, and never prints through a number.
	for _, m in ticks do
		local word = m.label
		if word and m.frame.Visible then
			local mx = m.frame.Position.X.Offset
			local gap = math.huge
			for _, f in compassRow do
				gap = math.min(gap, math.abs(f.Position.X.Offset - mx))
			end
			local clear = gap > 34
			if word.Visible ~= clear then
				word.Visible = clear
			end
			if clear then
				local alpha = 1 - smooth(20, 40, gap)
				if math.abs(word.TextTransparency - alpha) > 0.01 then
					word.TextTransparency = alpha
				end
			end
		end
	end
end

------------------------------------------------------------------ brass dials

type Dial = {
	frame: Frame,
	needle: ImageLabel,
	value: TextLabel,
	angle: number,
	vel: number,
	goal: number,
	max: number,
	lastNum: number?,
	lastRed: boolean?,
}
local SWEEP = 132
local faces: { [string]: Content } = {}
local needleArt: Content? = nil

local function dialFace(id: string, band: (number) -> Color3?): Content?
	if not faces[id] then
		local size = 168
		local half = size / 2
		local art = Paint.image(size, size, function(x, y)
			local dx, dy = x - half, y - half
			local r = math.sqrt(dx * dx + dy * dy)
			local a = 1 - smooth(half - 5, half - 3.6, r)
			local shade = smooth(half - 5, half, r)
			local lit = 0.5 - (dx * 0.6 + dy) / size
			local col: Color3
			if r > half - 17 then
				-- Rounded bezel: bright on the lit shoulder, dark in the groove.
				local k = (r - (half - 17)) / 12
				local round = math.sin(math.clamp(k, 0, 1) * pi)
				col = C(134, 82, 42):Lerp(C(255, 216, 126), math.clamp(round * (0.45 + lit * 0.9), 0, 1))
				if k > 0.92 or k < 0.08 then
					col = C(92, 54, 36)
				end
			else
				col = C(255, 244, 220):Lerp(C(232, 204, 160), smooth(20, half - 16, r) * 0.9)
				col = col:Lerp(C(196, 150, 110), smooth(half - 26, half - 17, r) * 0.7 * smooth(-0.2, 0.9, lit))
				local ang = math.deg(math.atan2(dx, -dy))
				local t = (ang + SWEEP) / (SWEEP * 2)
				if t >= -0.005 and t <= 1.005 then
					local tint = band(t)
					if tint and r > half - 28 and r < half - 21 then
						col = col:Lerp(tint, 0.9)
					end
					local step = t * 10
					local near = math.abs(step - math.floor(step + 0.5)) / 10 * SWEEP * 2 * math.rad(1) * r
					local major = math.floor(step + 0.5) % 5 == 0
					local inner = if major then half - 38 else half - 31
					if r > inner and r < half - 19 and near < (if major then 1.5 else 0.9) then
						col = Art.Ink
					end
				end
				local g = math.max(0, 1 - math.sqrt((dx + 26) ^ 2 + (dy + 34) ^ 2) / 46)
				col = col:Lerp(Color3.new(1, 1, 1), g * 0.45)
			end
			if shade > 0 then
				return 0.2, 0.1, 0.1, a * (1 - shade)
			end
			return col.R, col.G, col.B, a
		end)
		if art then
			faces[id] = art
		end
	end
	return faces[id]
end

local function needleImage(): Content?
	if not needleArt then
		needleArt = Paint.image(128, 128, function(x, y)
			local dx, dy = x - 64, y - 64
			local r = math.sqrt(dx * dx + dy * dy)
			local w = 3.6 * (1 - math.clamp(-dy / 46, 0, 1) * 0.75)
			local body = (1 - smooth(w - 0.6, w + 0.6, math.abs(dx))) * (if dy < 0 and dy > -45 then 1 else 0)
			local tail = (1 - smooth(1.8, 3, math.abs(dx))) * (if dy >= 0 and dy < 14 then 1 else 0)
			local hub = 1 - smooth(8, 9.2, r)
			if hub > 0.02 then
				local lit = math.clamp(0.6 - (dx + dy) / 18, 0, 1)
				local col = C(134, 82, 42):Lerp(C(255, 226, 146), lit)
				return col.R, col.G, col.B, math.max(hub, body)
			end
			local a = math.max(body, tail)
			local red = if dx < 0 then C(226, 74, 52) else C(168, 40, 38)
			return red.R, red.G, red.B, a
		end)
	end
	return needleArt
end

local dials: { [string]: Dial } = {}
local dialFrame: Frame

local function dial(
	id: string,
	name: string,
	size: number,
	x: number,
	y: number,
	max: number,
	band: (number) -> Color3?
)
	local f = Look.box(dialFrame, size, size, UDim2.fromOffset(x, y))
	f.ZIndex = 3
	local face = Instance.new("ImageLabel")
	face.BackgroundTransparency = 1
	face.Size = UDim2.fromScale(1, 1)
	local art = dialFace(id, band)
	if art then
		face.ImageContent = art
	end
	face.Parent = f
	local title = Look.text(f, name, 20, Art.Ink, true)
	title.Size = UDim2.fromOffset(80, 24)
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.3)
	title.ZIndex = 2
	Look.centre(title)
	local needle = Instance.new("ImageLabel")
	needle.BackgroundTransparency = 1
	needle.AnchorPoint = Vector2.new(0.5, 0.5)
	needle.Position = UDim2.fromScale(0.5, 0.5)
	needle.Size = UDim2.fromScale(0.86, 0.86)
	needle.ZIndex = 3
	local nArt = needleImage()
	if nArt then
		needle.ImageContent = nArt
	end
	needle.Rotation = -SWEEP
	needle.Parent = f
	local value = Look.text(f, "0", math.floor(size * 0.26), Art.Ink, true)
	value.Size = UDim2.fromOffset(90, 40)
	value.AnchorPoint = Vector2.new(0.5, 0.5)
	value.Position = UDim2.fromScale(0.5, 0.74)
	value.ZIndex = 4
	Look.centre(value)
	dials[id] = {
		frame = f,
		needle = needle,
		value = value,
		angle = 0,
		vel = 0,
		goal = 0,
		max = max,
		lastNum = nil,
		lastRed = nil,
	}
end

local function buildDials()
	-- Thumbs own the bottom corners on a phone, so the dials hang at the top right and the hold sits under the purse.
	if UserInputService.TouchEnabled then
		dialFrame =
			cluster("Dials", 384, 152, UDim2.new(1, -20, 0, 8), Vector2.new(1, 0), UDim2.fromOffset(60, -230), 0.56)
	else
		dialFrame =
			cluster("Dials", 384, 152, UDim2.new(0, 22, 1, -18), Vector2.new(0, 1), UDim2.fromOffset(-60, 230), 0.56)
	end
	local board = Look.panel(dialFrame, "wood", 372, 74, UDim2.fromOffset(6, 146), Vector2.new(0, 1))
	board.ZIndex = 1
	dial("height", "height", 122, 0, 26, 1, function(t)
		return if t < 0.1 then C(170, 146, 210) elseif t > 0.92 then Art.Red else nil
	end)
	dial("speed", "speed", 148, 117, 0, 1, function(t)
		return if t > 0.82 then Art.Red elseif t > 0.66 then Art.Brass else nil
	end)
	dial("hull", "hull", 122, 260, 26, 1, function(t)
		return if t < 0.3 then Art.Red elseif t < 0.55 then Art.Brass else C(96, 158, 128)
	end)
end

local function stepDials(dt: number)
	local cf, stats, motion = ShipCarry.read()
	if cf and motion then
		local maxSpeed = (stats and stats.maxSpeed) or 46
		local speed = math.abs(motion.speed)
		dials.speed.goal = speed / (maxSpeed * 1.55)
		local speedInt = math.floor(speed + 0.5)
		if dials.speed.lastNum ~= speedInt then
			dials.speed.lastNum = speedInt
			dials.speed.value.Text = tostring(speedInt)
		end
		local maxAlt = (stats and stats.maxAlt) or 300
		dials.height.goal = (cf.Position.Y - 40) / math.max(60, maxAlt - 40)
		local heightInt = math.floor(cf.Position.Y + 0.5)
		if dials.height.lastNum ~= heightInt then
			dials.height.lastNum = heightInt
			dials.height.value.Text = tostring(heightInt)
		end
	end
	local hp, maxHp = tonumber(latest.hp) or 100, tonumber(latest.maxHp) or 100
	dials.hull.goal = hp / math.max(1, maxHp)
	if dials.hull.lastNum ~= hp then
		dials.hull.lastNum = hp
		dials.hull.value.Text = tostring(hp)
	end
	local lowHull = dials.hull.goal < 0.35
	if dials.hull.lastRed ~= lowHull then
		dials.hull.lastRed = lowHull
		dials.hull.value.TextColor3 = if lowHull then Art.Red else Art.Ink
	end
	local wob = os.clock()
	for id, d in dials do
		-- Heavy brass needles: they overshoot and settle, and tremble with speed.
		local goal = math.clamp(d.goal, 0, 1.03)
		d.vel += ((goal - d.angle) * 60 - d.vel * 9) * dt
		d.angle += d.vel * dt
		local shiver = if id == "speed" then math.sin(wob * 31) * 1.2 * d.angle else 0
		d.needle.Rotation = -SWEEP + d.angle * SWEEP * 2 + shiver
	end
end

------------------------------------------------------------------ the hold

local holdFrame: Frame
local holdArt: ImageLabel
local holdCells: Frame
local holdValue: TextLabel
local holdCount: TextLabel
local holdTag: ImageLabel
local crates: { ImageLabel } = {}
local cargo: { Color3 } = {}
local cargoMax = 8
local shownValue = 0
local HOLD_W, HOLD_H = 320, 128

local function hullHalf(y: number): number
	-- Half-width of the hull below the deck line, 0 at the keel.
	local t = math.clamp((y - 20) / (HOLD_H - 34), 0, 1)
	return 146 * (1 - t ^ 3.2) ^ 0.5 - t * 14
end

local function hullArt(): Content?
	return Paint.image(HOLD_W, HOLD_H, function(x, y)
		local cx = HOLD_W / 2
		local rise = math.max(0, math.abs(x - cx) - 96) / 50
		local top = 20 - rise * rise * 14
		local hw = hullHalf(math.max(y, 20)) + (if y < 20 then 2 else 0)
		local d = math.abs(x - cx) - hw
		local slope = math.clamp((y - 20) / (HOLD_H - 34), 0, 1)
		local depth = math.min(-d * (1 - slope * 0.62), HOLD_H - 14 - y, y - top)
		local a = smooth(-0.8, 0.8, depth)
		if a <= 0 then
			-- Soft shadow under the keel.
			local s = math.max(0, 1 - math.max(0, d) / 9) * math.max(0, 1 - math.abs(y - (HOLD_H - 14)) / 14)
			return 0.2, 0.1, 0.12, s * 0.25
		end
		local grain = Paint.fbm(x * 0.02, y * 0.35, 3, 3)
		if math.min(-d * (1 - slope * 0.55), HOLD_H - 14 - y) < 11 then
			local col = C(168, 104, 62):Lerp(C(112, 66, 44), slope + grain * 0.35)
			if depth < 2.4 then
				col = C(70, 40, 32)
			elseif math.min(-d * (1 - slope * 0.55), HOLD_H - 14 - y) > 9.2 then
				col = C(58, 34, 30)
			end
			return col.R, col.G, col.B, a
		end
		local rib = math.abs((x - cx) % 46 - 23) < 2.4
		local col = C(74, 46, 44):Lerp(C(44, 28, 34), smooth(20, HOLD_H, y) + grain * 0.25)
		if rib then
			col = col:Lerp(C(116, 74, 54), 0.55)
		end
		return col.R, col.G, col.B, a * 0.97
	end)
end

local function cellAt(i: number): (UDim2, number)
	-- Fewer, bigger crates on the first skiff; smaller ones as holds grow. Bottom rows are narrower.
	local rows = if cargoMax <= 8 then 2 elseif cargoMax <= 16 then 3 else 4
	local size = math.floor((HOLD_H - 42) / rows)
	local left, placed = i, 0
	for r = 1, rows do
		local y = HOLD_H - 27 - (r - 1) * size
		local room = math.max(1, math.floor((hullHalf(y) - 13) * 2 / size))
		local rest = cargoMax - placed
		local share = if r == rows then math.max(1, rest) else math.min(room, math.ceil(cargoMax / rows), rest)
		if left <= share then
			-- Loaded from the middle outwards, so the ship always looks balanced.
			local step = math.floor(left / 2) * (if left % 2 == 0 then 1 else -1)
			local x = HOLD_W / 2 + (step + (if share % 2 == 0 then -0.5 else 0)) * size
			return UDim2.fromOffset(x, y - size / 2), size
		end
		left -= share
		placed += share
	end
	return UDim2.fromOffset(HOLD_W / 2, 26), size
end

local function buildHold()
	if UserInputService.TouchEnabled then
		holdFrame =
			cluster("Hold", HOLD_W, 186, UDim2.fromOffset(30, 136), Vector2.zero, UDim2.fromOffset(-320, 0), 0.54)
	else
		holdFrame =
			cluster("Hold", HOLD_W, 186, UDim2.new(1, -22, 1, -14), Vector2.new(1, 1), UDim2.fromOffset(60, 240), 0.56)
	end
	holdTag = Look.panel(holdFrame, "sail", 236, 52, UDim2.fromOffset(HOLD_W / 2, 0), Vector2.new(0.5, 0))
	holdTag.ZIndex = 3
	local coin = Look.coin(holdTag, 30, UDim2.new(0, 20, 0.5, 0), Vector2.new(0, 0.5))
	coin.ZIndex = 2
	holdValue = Look.text(holdTag, "0", 40, Art.Ink, true)
	Look.at(holdValue, 60, 10, 110, 42)
	holdCount = Look.text(holdTag, "0/8", 24, Art.InkSoft, true)
	holdCount.AnchorPoint = Vector2.new(1, 0)
	holdCount.Position = UDim2.new(1, -20, 0, 8)
	holdCount.Size = UDim2.fromOffset(70, 42)
	Look.right(holdCount)
	holdArt = Instance.new("ImageLabel")
	holdArt.BackgroundTransparency = 1
	holdArt.Size = UDim2.fromOffset(HOLD_W, HOLD_H)
	holdArt.Position = UDim2.fromOffset(0, 56)
	local art = hullArt()
	if art then
		holdArt.ImageContent = art
	end
	holdArt.ZIndex = 1
	holdArt.Parent = holdFrame
	holdCells = Look.box(holdFrame, HOLD_W, HOLD_H, UDim2.fromOffset(0, 56))
	holdCells.ZIndex = 2
	-- Paint the crate now: the first one yields, and a yield halfway through drawCrates leaves a stray.
	Look.crate(nil, 10, Art.Cream):Destroy()
end

local function drawCrates(fresh: boolean?)
	while #crates > #cargo do
		local last = table.remove(crates)
		if last then
			last:Destroy()
		end
	end
	for i, color in cargo do
		local at, size = cellAt(i)
		local c = crates[i]
		if not c then
			c = Look.crate(holdCells, size - 1, color)
			c.AnchorPoint = Vector2.new(0.5, 0.5)
			crates[i] = c
			if fresh then
				c.Position = at - UDim2.fromOffset(0, 60)
				Motion.spring(c, { Position = at }, 5, 0.42)
			else
				c.Position = at
			end
		else
			c.Position = at
		end
		c.Size = UDim2.fromOffset(size - 1, size - 1)
		c.ImageColor3 = color
	end
end

-- Where the next crate lands, in gui pixels.
function Flight.holdPoint(): Vector2
	return holdFrame.AbsolutePosition + holdFrame.AbsoluteSize * Vector2.new(0.5, 0.6) - gui.AbsolutePosition
end

function Flight.pursePoint(): Vector2
	local p = gui:FindFirstChild("Purse") :: Frame
	return p.AbsolutePosition + Vector2.new(34, 32) * (p.AbsoluteSize.X / 270) - gui.AbsolutePosition
end

function Flight.gui(): ScreenGui
	return gui
end

function Flight.stow(color: Color3)
	table.insert(cargo, color)
	drawCrates(true)
	Motion.pop(holdTag, 1)
	Sfx.play("tally", { step = #cargo - 1 })
end

local heldUntil = 0
local purseShown = 0
local purseLabel: TextLabel
local purseCoin: ImageLabel

local function setPurse(n: number, time: number?)
	if n == purseShown then
		return
	end
	local from = purseShown
	purseShown = n
	Motion.count(purseLabel, from, n, time or 0.6, Art.short)
	Motion.pop(purseCoin, if n > from then 1.4 else 0.6)
end

-- Empties the hold one crate at a time; `each` gets the screen point of every crate as it leaves.
function Flight.unload(each: (Vector2, number) -> (), total: number)
	heldUntil = os.clock() + 1.5
	local n = #crates
	for i = n, 1, -1 do
		local c = crates[i]
		task.delay((n - i) * 0.07, function()
			if c.Parent then
				each(c.AbsolutePosition + c.AbsoluteSize / 2 - gui.AbsolutePosition, n - i + 1)
				c:Destroy()
			end
		end)
	end
	table.clear(crates)
	table.clear(cargo)
	task.delay(0.55, function()
		setPurse(purseShown + total, 0.9)
	end)
	shownValue = 0
	Motion.count(holdValue, tonumber(latest.holdValue) or 0, 0, 0.7, Art.short)
	holdCount.Text = "0/" .. cargoMax
end

------------------------------------------------------------------ purse and next goal

local goalLabel: TextLabel
local goalFill: (number) -> ()
local rankLabel: TextLabel
local rankSeal: ImageLabel

local function buildPurse()
	local top = Screen.topbar()
	local f = cluster(
		"Purse",
		270,
		106,
		UDim2.fromOffset(20, math.max(66, top.h + 10)),
		Vector2.zero,
		UDim2.fromOffset(-360, 0),
		0.62
	)
	local cloth = Look.panel(f, "sail", 270, 100)
	cloth.ZIndex = 1
	purseCoin = Look.coin(f, 40, UDim2.fromOffset(36, 32), Vector2.new(0.5, 0.5))
	purseCoin.ZIndex = 3
	purseLabel = Look.text(f, "0", 36, Art.Ink, true)
	Look.at(purseLabel, 64, 12, 130, 40)
	purseLabel.ZIndex = 3
	rankSeal = Look.panel(f, "red", 46, 46, UDim2.fromOffset(236, 32), Vector2.new(0.5, 0.5))
	rankSeal.ZIndex = 3
	rankLabel = Look.text(rankSeal, "1", 27, Art.Cream, true)
	rankLabel.Size = UDim2.fromScale(1, 0.97)
	Look.centre(rankLabel)
	goalLabel = Look.text(f, "", 23, Art.Ink, true)
	Look.at(goalLabel, 16, 48, 240, 26)
	goalLabel.TextTruncate = Enum.TextTruncate.AtEnd
	goalLabel.ZIndex = 3
	local bar, set = Look.bar(f, 240, 17, Art.Brass, UDim2.fromOffset(15, 75))
	bar.ZIndex = 3
	goalFill = set
end

------------------------------------------------------------------ satchel

local satchelDot: ImageLabel
local satchelKey: ImageLabel
local satchelHint: ImageLabel
local satchelLabel: TextLabel

local function buildSatchel()
	local f = cluster("Satchel", 92, 112, UDim2.new(1, -22, 0, 140), Vector2.new(1, 0), UDim2.fromOffset(180, 0), 0.72)
	local b = Instance.new("ImageButton")
	b.Name = "SatchelButton"
	b.AutoButtonColor = false
	Paint.apply(b, Look.plate("leather"), 0.62)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(46, 46)
	b.Size = UDim2.fromOffset(96, 96)
	b.Parent = f
	local icon = Icons.make(b, "compass", 46, Art.Cream)
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.49)
	Motion.button(b, {
		hover = 1.07,
		down = 0.9,
		onHover = function()
			Sfx.play("hover")
			Motion.spring(icon, { Rotation = 24 }, 3, 0.35)
		end,
	})
	b.MouseLeave:Connect(function()
		Motion.spring(icon, { Rotation = 0 }, 3, 0.35)
	end)
	b.Activated:Connect(function()
		Flight.onSatchel()
	end)
	satchelKey = Look.key(f, "H", 32, UDim2.fromOffset(46, 92), Vector2.new(0.5, 0))
	satchelKey.ZIndex = 3
	satchelDot = Look.panel(b, "red", 22, 22, UDim2.fromScale(0.86, 0.14), Vector2.new(0.5, 0.5))
	satchelDot.Visible = false
	satchelHint = Look.panel(f, "red", 176, 38, UDim2.fromOffset(-12, 46), Vector2.new(1, 0.5))
	satchelHint.Visible = false
	satchelLabel = Look.text(satchelHint, "New parts to fit", 20, Art.Cream, true)
	satchelLabel.Size = UDim2.fromScale(1, 0.96)
	Look.centre(satchelLabel)
end

-- What could the captain buy right now?
local function affordable(state: any): string?
	local best: string? = nil
	for _, kind in Config.ModuleKinds :: { string } do
		local owned = (state.owned and tonumber(state.owned[kind])) or 1
		local nextUp = (Config.Ship :: any)[kind][owned + 1]
		if nextUp and nextUp.rank <= (tonumber(state.rank) or 1) then
			local ok = true
			for item, cost in nextUp.cost do
				if ((state.wallet and tonumber(state.wallet[item])) or 0) < cost then
					ok = false
				end
			end
			if ok then
				best = nextUp.name
			end
		end
	end
	return best
end

------------------------------------------------------------------ public

function Flight.show(on: boolean)
	if shown == on then
		return
	end
	shown = on
	for i, c in clusters do
		task.delay(if on then (i - 1) * 0.05 else 0, function()
			if shown == on then
				if on then
					Motion.spring(c.frame, { Position = c.home }, 3.4, 0.72)
				else
					Motion.tween(c.frame, 0.2, { Position = c.away }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				end
			end
		end)
	end
end

local lastZone = ""
local wasFull = false

function Flight.update(state: { [string]: any })
	latest = state
	cargoMax = tonumber(state.cargoMax) or 8
	local count = tonumber(state.holdCount) or 0
	if os.clock() > heldUntil then
		-- The server's count wins; crates we already saw land keep their colours.
		if #cargo ~= count then
			while #cargo > count do
				table.remove(cargo)
			end
			while #cargo < count do
				table.insert(cargo, C(214, 156, 98))
			end
		end
		drawCrates()
		local value = tonumber(state.holdValue) or 0
		if value ~= shownValue then
			Motion.count(holdValue, shownValue, value, 0.5, Art.short)
			shownValue = value
		end
		holdCount.Text = string.format("%d/%d", count, cargoMax)
		local gleam = tonumber(state.wallet and state.wallet.gleam) or 0
		setPurse(gleam)
	end
	local full = count >= cargoMax
	if full ~= wasFull then
		wasFull = full
		Look.dress(holdTag, if full then "red" else "sail")
		holdValue.TextColor3 = if full then Art.Cream else Art.Ink
		holdCount.TextColor3 = if full then Art.Cream else Art.InkSoft
		if full then
			Motion.pop(holdTag, 2)
		end
	end
	local goal = state.goal
	if type(goal) == "table" then
		local first = tostring(goal.label):gsub("^Rank %d+: ", ""):match("^[^,]+") or ""
		goalLabel.Text = "Next: " .. first
		goalFill(tonumber(goal.progress) or 0)
		local r = tostring(state.rank or 1)
		if rankLabel.Text ~= r then
			rankLabel.Text = r
			Motion.pop(rankSeal, 2)
		end
	end
	local zone = tostring(state.zoneName or "")
	if zone ~= lastZone then
		lastZone = zone
		zoneTag.Text = zone
		Look.dress(zonePlate, if state.zonePvp or state.zoneId == "abyss" then "red" else "teal")
		Motion.pop(zonePlate, 1.2)
	end
	local ready = affordable(state)
	satchelDot.Visible = ready ~= nil
	satchelHint.Visible = ready ~= nil and shown
	if ready then
		satchelLabel.Text = ready .. " ready"
		local w = #satchelLabel.Text * 9 + 34
		satchelHint.Size = UDim2.fromOffset(w, satchelHint.Size.Y.Offset)
	end
	satchelKey.Visible = UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled
end

function Flight.start()
	gui = Screen.layer("CloudwrightHud", 10)
	shown = false
	buildCompass()
	buildPurse()
	buildDials()
	buildHold()
	buildSatchel()
	RunService.PreRender:Connect(function(dt)
		if not shown then
			return
		end
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end
		local cf = ShipCarry.read()
		stepCompass(cam.CFrame, if cf then cf.Position else cam.CFrame.Position)
		stepDials(math.min(dt, 0.05))
	end)
end

return Flight
