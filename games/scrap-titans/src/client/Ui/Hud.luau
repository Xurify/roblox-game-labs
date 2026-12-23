--!strict
-- Battle view. Five printed objects around a clear centre: your paper doll, your weapons on their
-- runner, the score plate, the target card, and one line of coaching when there is something to learn.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Clear = require(script.Parent.Clear)
local CameraDrive = require(script.Parent.Parent.CameraDrive)
local Config = require(ReplicatedStorage.Shared.Config)
local Doll = require(script.Parent.Doll)
local Fx = require(script.Parent.Parent.Fx)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Rig = require(script.Parent.Parent.Mech.Rig)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)
local Audio = require(script.Parent.Parent.Audio)

local Hud = {}
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center

local gui: ScreenGui
local overlay: ScreenGui
local mode = "none"
local FIGHT: { [string]: boolean } = { match = true, raid = true, range = true, climb = true }

local mine: Doll.Live
local target: Doll.Live
local parts: { [string]: any } = {}
local clubSince: number? = nil
local learned = { move = false, shoot = false, shear = false, grab = false, swing = false, throw = false }
local rookie = true
local state: { [string]: any } = {}

local function show(g: GuiObject, on: boolean, from: UDim2, home: UDim2)
	if (g:GetAttribute("On") == true) == on then
		return
	end
	g:SetAttribute("On", on)
	if on then
		g.Visible = true
		g.Position = from
		Motion.spring(g, { Position = home }, 4, 0.72)
	else
		Motion.tween(g, 0.13, { Position = from }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.14, function()
			if g:GetAttribute("On") == false then
				g.Visible = false
			end
		end)
	end
end

local function tintOf(id: string): Color3
	local d = Config.Blocks[id]
	local c = if d then d.color else { 255, 200, 80 }
	return rgb(c[1], c[2], c[3])
end

-- What a player would call the piece under the crosshair.
local function partName(p: BasePart): string
	local id = p:GetAttribute("BlockId")
	local x = (p:GetAttribute("GridX") :: number?) or 0
	local y = (p:GetAttribute("GridY") :: number?) or 0
	local side = if x > 0 then "RIGHT " elseif x < 0 then "LEFT " else ""
	local def = if type(id) == "string" then Config.Blocks[id] else nil
	if id == "cockpit" then
		return "COCKPIT"
	elseif id == "leg" then
		return side .. "LEG"
	elseif def and def.kind == "weapon" then
		return side .. string.upper(string.split(def.name, " ")[2] or def.name)
	elseif
		def
		and def.kind ~= "armor"
		and def.kind ~= "frame"
		and id ~= "plate"
		and id ~= "frame"
		and id ~= "bulwark"
	then
		return side .. string.upper(def.name)
	elseif math.abs(x) >= 2 then
		return side .. "ARM"
	elseif y >= 1 then
		return "HEAD ARMOUR"
	end
	return if y < 0 then "BELLY" else "CHEST"
end

-- ---------------------------------------------------------------- my doll
local function buildMine()
	local c =
		Box.cluster(gui, Vector2.new(0, 1), UDim2.new(0, 22, 1, -20), 300, 330, 0.5, UDim2.fromOffset(22, 62 + 165))
	local root = Box.frame(c, { name = "MyDoll" })
	parts.mineRoot = root
	Box.panel(root, "blueprint", { pos = UDim2.fromOffset(0, 34), size = UDim2.fromOffset(250, 296), rot = -1.5 })
	local sheet = Box.frame(root, { pos = UDim2.fromOffset(0, 34), size = UDim2.fromOffset(250, 296), rot = -1.5 })
	Box.texture(sheet, "grid", 16)
	mine = Doll.live(root, {
		pos = UDim2.fromOffset(-6, 2),
		size = UDim2.fromOffset(262, 262),
		yaw = 24,
		pitch = 10,
		zoom = 1.04,
		ambient = rgb(150, 156, 190),
		z = 3,
	})
	parts.hp = Box.title(root, {
		text = "100",
		px = 62,
		color = Art.White,
		pos = UDim2.fromOffset(20, 256),
		size = UDim2.fromOffset(140, 62),
		z = 5,
	})
	Box.text(root, {
		text = "ARMOUR",
		px = 34,
		font = Art.Display,
		color = Art.White,
		stroke = 3,
		pos = UDim2.fromOffset(18, 222),
		size = UDim2.fromOffset(150, 38),
		z = 5,
	})
	local dash = Box.frame(root, { pos = UDim2.fromOffset(150, 262), size = UDim2.fromOffset(92, 54), z = 5 })
	Box.text(dash, {
		text = "DASH",
		px = 34,
		font = Art.Display,
		color = Art.White,
		stroke = 3,
		pos = UDim2.fromOffset(-6, -14),
		size = UDim2.new(1, 12, 0, 38),
		x = C,
	})
	parts.pips = {}
	for i = 1, 4 do
		local p =
			Box.frame(dash, { pos = UDim2.fromOffset((i - 1) * 23 + 2, 26), size = UDim2.fromOffset(18, 24) }, Art.Cyan)
		Box.outline(p, 3)
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), rgb(140, 170, 200))
		g.Parent = p
		table.insert(parts.pips, p)
	end
	root.Visible = false
end

-- ---------------------------------------------------------------- weapons on a runner
type Slot = { root: Frame, id: string, fill: Frame, count: TextLabel, last: number, view: ViewportFrame, alive: number }
local slots: { Slot } = {}
local slotKey = ""
local gunHost: Frame
local function buildGuns()
	local c = Box.cluster(gui, Vector2.new(1, 1), UDim2.new(1, -22, 1, -22), 420, 190)
	gunHost = Box.frame(c, { name = "Guns" })
	gunHost.Visible = false
end
local function refreshGuns(rig: Rig.Rig)
	local count: { [string]: number } = {}
	local order: { string } = {}
	for i, b in rig.blocks do
		local d = Config.Blocks[b.id]
		if d and d.kind == "weapon" then
			if count[b.id] == nil then
				count[b.id] = 0
				table.insert(order, b.id)
			end
			if rig.parts[i].Parent == rig.model then
				count[b.id] += 1
			end
		end
	end
	local key = rig.id .. table.concat(order, ",")
	if key ~= slotKey then
		slotKey = key
		slots = {}
		Box.clear(gunHost)
		local n = math.min(#order, 3)
		local w = n * 180 + 24
		Box.panel(gunHost, "runner", { pos = UDim2.new(1, -w, 0, 10), size = UDim2.fromOffset(w, 160) })
		for i = 1, n do
			local id = order[i]
			local x = -w + 20 + (i - 1) * 180
			-- sprue gates
			for _, gx in { 40, 120 } do
				Box.panel(gunHost, "well", { pos = UDim2.new(1, x + gx, 0, 16), size = UDim2.fromOffset(12, 22) })
			end
			local f = Box.frame(
				gunHost,
				{ pos = UDim2.new(1, x, 0, 24), size = UDim2.fromOffset(172, 132), z = 2, name = id }
			)
			Box.panel(f, "card", { size = UDim2.new(1, 6, 1, 6) })
			local well = Box.frame(
				f,
				{ pos = UDim2.fromOffset(18, 98), size = UDim2.fromOffset(136, 14), z = 3 },
				rgb(40, 40, 52)
			)
			Box.outline(well, 3)
			local fill = Box.frame(well, { size = UDim2.fromScale(1, 1) }, tintOf(id))
			local view = Doll.part(f, id, {
				pos = UDim2.fromOffset(8, 4),
				size = UDim2.fromOffset(160, 92),
				zoom = 1.5,
				yaw = 250,
				pitch = 14,
				z = 3,
			}, rig.scheme)
			local num = Box.title(f, {
				text = "x" .. count[id],
				px = 38,
				color = Art.White,
				pos = UDim2.fromOffset(84, 4),
				size = UDim2.fromOffset(78, 38),
				x = Enum.TextXAlignment.Center,
				z = 5,
			})
			slots[i] = { root = f, id = id, fill = fill, count = num, last = 0, view = view, alive = count[id] }
		end
	end
	for _, s in slots do
		local n = count[s.id] or 0
		if n ~= s.alive then
			s.alive = n
			s.count.Text = if n > 0 then "x" .. n else "OUT"
			s.count.TextColor3 = if n > 0 then Art.White else Art.Red
			Motion.pop(s.count, 0.6)
			s.view.ImageTransparency = if n > 0 then 0 else 0.7
		end
	end
end

-- ---------------------------------------------------------------- score plate
local function buildScore()
	local c = Box.cluster(gui, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 12), 520, 110, 0.6)
	local root = Box.frame(c, { name = "Score" })
	parts.score = root
	local function side(x: number, look: string, anchor: number): (TextLabel, Frame)
		Box.panel(
			root,
			look,
			{ pos = UDim2.new(0.5, x, 0, 6), size = UDim2.fromOffset(178, 66), anchor = Vector2.new(anchor, 0) }
		)
		local t = Box.title(root, {
			text = "0",
			px = 56,
			color = Art.White,
			x = C,
			pos = UDim2.new(0.5, x + (if anchor == 1 then -100 else 100), 0, 8),
			size = UDim2.fromOffset(120, 60),
			anchor = Vector2.new(0.5, 0),
			z = 3,
		})
		local pips = Box.frame(root, {
			pos = UDim2.new(0.5, x + (if anchor == 1 then -14 else 14), 0, 78),
			size = UDim2.fromOffset(160, 12),
			anchor = Vector2.new(anchor, 0),
		})
		local l = Instance.new("UIListLayout")
		l.FillDirection = Enum.FillDirection.Horizontal
		l.HorizontalAlignment = if anchor == 1 then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
		l.Padding = UDim.new(0, 5)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = pips
		return t, pips
	end
	parts.us, parts.usPips = side(-52, "tag-blue", 1)
	parts.them, parts.themPips = side(52, "tag-red", 0)
	Box.panel(
		root,
		"tag-cream",
		{ pos = UDim2.fromScale(0.5, 0), size = UDim2.fromOffset(150, 78), anchor = Vector2.new(0.5, 0), z = 4 }
	)
	parts.time = Box.text(root, {
		text = "1:20",
		px = 36,
		font = Art.Display,
		x = C,
		pos = UDim2.new(0.5, 0, 0, 18),
		size = UDim2.fromOffset(140, 42),
		anchor = Vector2.new(0.5, 0),
		z = 5,
	})
	root.Visible = false

	local b = Box.cluster(gui, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 12), 640, 110, 0.6)
	local boss = Box.frame(b, { name = "Boss" })
	parts.boss = boss
	Box.panel(
		boss,
		"tag-red",
		{ pos = UDim2.fromScale(0.5, 0), size = UDim2.fromOffset(330, 56), anchor = Vector2.new(0.5, 0), z = 3 }
	)
	Box.title(boss, { text = "COLOSSUS", px = 38, color = Art.White, x = C, size = UDim2.new(1, 0, 0, 54), z = 4 })
	parts.bossBar = Box.bar(
		boss,
		{ pos = UDim2.new(0.5, 0, 0, 58), size = UDim2.fromOffset(600, 26), anchor = Vector2.new(0.5, 0) },
		Art.Orange,
		3
	)
	parts.bossTime = Box.text(boss, {
		text = "",
		px = 27,
		font = Art.Display,
		color = Art.White,
		stroke = 3.5,
		x = C,
		pos = UDim2.fromOffset(0, 88),
		size = UDim2.new(1, 0, 0, 32),
	})
	boss.Visible = false
end

local function setPips(host: Frame, n: number, total: number, color: Color3)
	if host:GetAttribute("T") ~= total then
		host:SetAttribute("T", total)
		Box.clear(host)
		for i = 1, total do
			local p = Box.frame(
				host,
				{ size = UDim2.fromOffset(if total > 7 then 11 else 18, 11), name = "p" .. i },
				rgb(40, 40, 52)
			)
			p.LayoutOrder = i
			Box.outline(p, 2)
		end
	end
	for i = 1, total do
		local p = host:FindFirstChild("p" .. i)
		if p and p:IsA("Frame") then
			p.BackgroundColor3 = if i <= n then color else rgb(40, 40, 52)
		end
	end
end

-- ---------------------------------------------------------------- target card
local function buildTarget()
	local c = Box.cluster(gui, Vector2.new(1, 0), UDim2.new(1, -22, 0, 18), 260, 310, 0.5)
	local root = Box.frame(c, { name = "TargetCard" })
	parts.target = root
	Box.panel(root, "redprint", { size = UDim2.fromOffset(250, 270), pos = UDim2.fromOffset(8, 0), rot = 1.5 })
	local sheet = Box.frame(root, { size = UDim2.fromOffset(250, 270), pos = UDim2.fromOffset(8, 0), rot = 1.5 })
	Box.texture(sheet, "grid", 16)
	target = Doll.live(root, {
		pos = UDim2.fromOffset(18, 34),
		size = UDim2.fromOffset(230, 196),
		yaw = 200,
		pitch = 8,
		ambient = rgb(176, 146, 156),
		z = 3,
	})
	parts.tName = Box.text(root, {
		text = "",
		px = 23,
		font = Art.Display,
		color = Art.White,
		stroke = 3,
		pos = UDim2.fromOffset(26, 10),
		size = UDim2.fromOffset(214, 28),
		z = 5,
		x = C,
		fit = true,
	})
	parts.tBar =
		Box.bar(root, { pos = UDim2.fromOffset(28, 234), size = UDim2.fromOffset(208, 14), z = 5 }, Art.Yellow, 4)
	parts.tTag = Box.panel(
		root,
		"tag-yellow",
		{ pos = UDim2.fromOffset(133, 252), size = UDim2.fromOffset(234, 48), anchor = Vector2.new(0.5, 0), z = 6 }
	)
	parts.tPart = Box.text(parts.tTag, {
		text = "",
		px = 24,
		font = Art.Display,
		x = C,
		pos = UDim2.fromOffset(14, 0),
		size = UDim2.new(1, -28, 1, 0),
		fit = true,
	})
	root.Visible = false
end

-- ---------------------------------------------------------------- crosshair, hit ticks, damage arrows
local myRig: () -> Rig.Rig?
local cross: { root: Frame, ticks: { Frame }, hits: { Frame }, dot: Frame }
local hitAt, hitBroke = 0, false
local arrows: { { f: Frame, from: Vector3, left: number } } = {}
local bloom = 0

-- A yellow kit arrow that rides the edge of the screen when every foe is out of view.
local onShow: TextLabel? = nil
local finder: { root: Frame, spin: Frame, dist: TextLabel }
local function buildFinder()
	local root = Box.frame(
		overlay,
		{ anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(132, 132), name = "Finder", z = 3 }
	)
	local spin = Box.frame(
		root,
		{ anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), size = UDim2.fromScale(1, 1) }
	)
	for i = -1, 1, 2 do
		local arm = Box.frame(spin, {
			anchor = Vector2.new(0.5, 0.5),
			pos = UDim2.new(0.5, i * 15, 0, 14),
			size = UDim2.fromOffset(46, 15),
			rot = i * 42,
			z = 3,
		}, Art.Yellow)
		Box.outline(arm, 4)
	end
	local dist = Box.title(root, {
		text = "0 m",
		px = 28,
		color = Art.Yellow,
		x = Enum.TextXAlignment.Center,
		pos = UDim2.new(0.5, -46, 0.5, -19),
		size = UDim2.fromOffset(92, 38),
		z = 4,
	})
	root.Visible = false
	finder = { root = root, spin = spin, dist = dist }
end

local function stepFinder(on: boolean, now: number)
	local cam = workspace.CurrentCamera
	local me = myRig()
	local best: Rig.Rig? = nil
	local far = math.huge
	if on and mode == "climb" then
		for _, r in Rig.All do
			on = on and r.dropAt == nil -- he is still in the sky
		end
	end
	if on and cam and me then
		for _, r in Rig.All do
			if r.side == "foe" and r.model.Parent then
				local _, seen = cam:WorldToViewportPoint(r.pos)
				if seen then
					finder.root.Visible = false
					return
				end
				local d = (r.pos - me.pos).Magnitude
				if d < far then
					best, far = r, d
				end
			end
		end
	end
	finder.root.Visible = best ~= nil
	if best and cam then
		local rel = cam.CFrame:PointToObjectSpace(best.pos)
		local dir = Vector2.new(rel.X, rel.Z)
		dir = if dir.Magnitude > 0.1 then dir.Unit else Vector2.new(0, 1)
		local view = cam.ViewportSize
		local reach = Vector2.new(view.X * 0.36, view.Y * 0.3)
		local bob = 1 + math.sin(now * 7) * 0.02
		finder.root.Position = UDim2.fromOffset(view.X / 2 + dir.X * reach.X * bob, view.Y / 2 + dir.Y * reach.Y * bob)
		Motion.scaleOf(finder.root).Scale = math.clamp(view.Y / 900, 0.5, 1.5)
		finder.spin.Rotation = math.deg(math.atan2(dir.X, -dir.Y))
		-- The banner sits at the top of the view: the arrow waits until it is gone.
		if onShow and dir.Y < -0.6 then
			finder.root.Visible = false
		end
		finder.dist.Text = if mode == "climb" then "" else `{math.floor(far * 0.28 + 0.5)} m`
		finder.dist.Visible = mode ~= "climb"
	end
end

local function buildCross()
	local root = Box.frame(overlay, { anchor = Vector2.new(0.5, 0.5), size = UDim2.fromOffset(80, 80), name = "Cross" })
	local function tick(rot: number, len: number, thick: number, color: Color3, z: number): Frame
		local arm = Box.frame(root, {
			anchor = Vector2.new(0.5, 0.5),
			pos = UDim2.fromScale(0.5, 0.5),
			size = UDim2.fromScale(1, 1),
			rot = rot,
			z = z,
		})
		local f = Box.frame(
			arm,
			{ anchor = Vector2.new(0.5, 1), pos = UDim2.fromScale(0.5, 0.26), size = UDim2.fromOffset(thick, len) },
			color
		)
		Box.outline(f, 2)
		return f
	end
	local ticks, hits = {}, {}
	for i = 0, 3 do
		table.insert(ticks, tick(i * 90, 11, 4, Art.White, 1))
		local h = tick(45 + i * 90, 14, 5, Art.Yellow, 2)
		h.Visible = false
		table.insert(hits, h)
	end
	local dot = Box.frame(
		root,
		{ anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(5, 5) },
		Art.White
	)
	Box.corner(dot, 9)
	Box.outline(dot, 2)
	cross = { root = root, ticks = ticks, hits = hits, dot = dot }
	root.Visible = false
	for _ = 1, 4 do
		local a = Box.frame(
			overlay,
			{ anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(420, 420) }
		)
		for i = -2, 2 do
			local seg = Box.frame(a, {
				anchor = Vector2.new(0.5, 0),
				pos = UDim2.new(0.5, i * 24, 0, math.abs(i) ^ 2 * 3),
				size = UDim2.fromOffset(18, 16 - math.abs(i) * 4),
				rot = i * 7,
			}, Art.Red)
			Box.outline(seg, 2)
		end
		a.Visible = false
		table.insert(arrows, { f = a, from = Vector3.zero, left = 0 })
	end
end

-- ---------------------------------------------------------------- stamps
local stampHost: Frame
local lastStamp = 0
local hushed = false -- nothing is said while you climb out of your wreck
-- mute: the event has a sound of its own, so the word lands silently.
-- In the climb the words look for a free place themselves: beside your feet first, a high corner next.
local function sizeOf(o: GuiObject?, scaled: GuiObject?): Vector2?
	if o == nil or scaled == nil or o.Parent == nil then
		return nil
	end
	local ui = scaled:FindFirstChild("AutoScale") :: UIScale?
	return Vector2.new(o.Size.X.Offset, o.Size.Y.Offset) * (if ui then ui.Scale else 1)
end
local function above(o: Frame): Frame
	return o.Parent :: Frame
end
local spoken: Clear.Words
local hinted: Clear.Words
local coach: Frame
local raised = false -- in the cockpit
local function places()
	local high = { Vector2.new(0.76, 0.22), Vector2.new(0.24, 0.22), Vector2.new(0.5, 0.24) }
	local function list(first: Vector2, ...: Vector2): { Vector2 }
		local out = { first, ... }
		return table.move(high, 1, #high, #out + 1, out)
	end
	spoken = {
		host = above(stampHost),
		size = function(): Vector2?
			local t = onShow
			local box = sizeOf(t, above(stampHost))
			if t == nil or box == nil then
				return nil
			end
			-- the strip is as long as its words, and it hangs at an angle
			local w = t.TextBounds.X + box.Y * 1.1
			return Vector2.new(w, box.Y + w * 0.07)
		end,
		spots = function(): { Vector2 }
			return if Screen.compact()
				then { Vector2.new(0.7, 0.3), Vector2.new(0.34, 0.3), Vector2.new(0.52, 0.82) }
				else list(Vector2.new(0.75, 0.79))
		end,
	}
	hinted = {
		host = above(above(coach)),
		size = function(): Vector2?
			local f = coach:FindFirstChildWhichIsA("Frame")
			return sizeOf(f, above(above(coach)))
		end,
		spots = function(): { Vector2 }
			if raised then
				return list(Vector2.new(0.5, 0.63))
			elseif Screen.compact() then
				return { Vector2.new(0.55, 0.93), Vector2.new(0.7, 0.24), Vector2.new(0.34, 0.24) }
			end
			return list(Vector2.new(0.75, 0.92))
		end,
	}
end

function Hud.stamp(text: string, color: Color3, big: boolean?, mute: boolean?, hold: number?)
	if hushed then
		return
	end
	local wait = math.max(0, lastStamp + 0.5 - os.clock())
	lastStamp = os.clock() + wait
	task.delay(wait, function()
		-- One word at a time: the next stamp knocks the last one off the glass.
		if hushed then
			return
		end
		if onShow then
			onShow:Destroy()
		end
		local px = if big then 72 else 46
		local t = Box.title(stampHost, {
			text = text,
			px = px,
			color = color,
			x = C,
			anchor = Vector2.new(0.5, 0.5),
			pos = UDim2.fromScale(0.5, 0.5),
			size = UDim2.fromOffset(1000, px * 1.3),
			hug = true,
			rot = -4,
		})
		onShow = t
		if mode == "climb" then
			spoken.now = nil
			Clear.step(spoken, hinted)
		end
		local s = Motion.scaleOf(t)
		s.Scale = 2.1
		t.TextTransparency = 0
		Motion.spring(s, { Scale = 1 }, 7, 0.55)
		if not mute then
			Sfx.play("stamp")
		end
		task.delay(hold or (if big then 1.5 else 0.95), function()
			if onShow ~= t then
				return
			end
			Motion.tween(s, 0.16, { Scale = 0.2 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
			task.wait(0.17)
			t:Destroy()
			if onShow == t then
				onShow = nil
			end
		end)
	end)
end

-- ---------------------------------------------------------------- coach: one short line with real keys
local coachText = ""
local coached: { [string]: boolean } = {} -- a hint makes a sound the first time only
local function setCoach(keys: { string }, words: string)
	local id = table.concat(keys, "+") .. words
	if id == coachText then
		return
	end
	coachText = id
	hinted.now = nil
	Box.clear(coach)
	if words == "" then
		return
	end
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local w = #words * 15.4 + 56
	if not touch then
		for _, k in keys do
			w += math.max(40, #k * 17 + 20) + 8
		end
	end
	local f = Box.frame(
		coach,
		{ anchor = Vector2.new(0.5, 1), pos = UDim2.fromScale(0.5, 1), size = UDim2.fromOffset(w, 66) }
	)
	Box.panel(f, "tag-yellow", {})
	local x = 26
	if not touch then
		for _, k in keys do
			local kw = math.max(40, #k * 17 + 20)
			Box.key(
				f,
				k,
				{ pos = UDim2.new(0, x, 0.5, 0), anchor = Vector2.new(0, 0.5), size = UDim2.fromOffset(kw, 40) },
				40
			)
			x += kw + 8
		end
	end
	Box.text(f, {
		text = words,
		px = 26,
		font = Art.Display,
		pos = UDim2.fromOffset(x + 4, 0),
		size = UDim2.new(1, -x - 24, 1, 0),
	})
	if mode == "climb" then
		Clear.step(hinted, spoken)
	else
		hinted.host.Position = UDim2.new(0.5, 0, 1, -34)
	end
	Motion.enter(f, 0.7, 5, 0.55)
	if not coached[id] then
		coached[id] = true
		Sfx.play("open")
	end
end

Hud.coach = setCoach

-- ---------------------------------------------------------------- plates over other mechs
type Plate = {
	gui: BillboardGui,
	bar: Frame?,
	host: Part,
	label: TextLabel,
	well: Frame?,
	diamond: Frame?,
	rivalBg: Frame,
	reach: number,
	lastHp: number,
	pos: Vector3,
}
local plates: { [number]: Plate } = {}
local platePool: { Plate } = {}
local anchorFolder: Folder
local PLATE_HIDE = CFrame.new(0, -900, 0)

local function recyclePlate(p: Plate)
	p.gui.Enabled = false
	p.host.CFrame = PLATE_HIDE
	if #platePool < 16 then
		table.insert(platePool, p)
	else
		p.host:Destroy()
	end
end

local function createPlate(): Plate
	local host = Instance.new("Part")
	host.Name = "Plate"
	host.Anchored = true
	host.CanCollide = false
	host.CanQuery = false
	host.CanTouch = false
	host.Transparency = 1
	host.Size = Vector3.one * 0.2
	host.CFrame = PLATE_HIDE
	host.Parent = anchorFolder
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(190, 52)
	b.AlwaysOnTop = false
	b.Enabled = false
	b.LightInfluence = 0
	b.Parent = host
	local rivalBg = Box.frame(b, {
		pos = UDim2.fromScale(0.5, 0),
		size = UDim2.fromOffset(120, 27),
		anchor = Vector2.new(0.5, 0),
	})
	Box.panel(rivalBg, "tag-red", {})
	rivalBg.Visible = false
	local label = Box.text(b, {
		text = "",
		z = 3,
		px = 18,
		font = Art.Display,
		color = Art.White,
		stroke = 2.5,
		x = C,
		size = UDim2.new(1, 0, 0, 24),
	})
	local well = Box.frame(
		b,
		{ pos = UDim2.new(0.5, 0, 0, 27), size = UDim2.fromOffset(116, 11), anchor = Vector2.new(0.5, 0) },
		rgb(40, 24, 30)
	)
	Box.outline(well, 2.5)
	local fill = Box.frame(well, {}, Art.Red)
	local diamond = Box.frame(b, {
		pos = UDim2.new(0.5, 0, 0, 34),
		size = UDim2.fromOffset(13, 13),
		anchor = Vector2.new(0.5, 0.5),
		rot = 45,
	}, rgb(70, 140, 255))
	Box.outline(diamond, 2.5)
	return {
		gui = b,
		bar = fill,
		host = host,
		label = label,
		well = well,
		diamond = diamond,
		rivalBg = rivalBg,
		reach = 130,
		lastHp = -1,
		pos = Vector3.zero,
	}
end

local function plateFor(rig: Rig.Rig): Plate
	local foe = rig.side == "foe"
	-- The pilot you came back for wears a red tag that reads across the whole arena.
	local rival = foe and rig.model:GetAttribute("Rival") == true
	local p = table.remove(platePool) or createPlate()
	local name = (rig.model:GetAttribute("Pilot") :: string?) or rig.name
	p.gui.Size = UDim2.fromOffset(if rival then 260 elseif foe then 190 else 170, 52)
	p.gui.AlwaysOnTop = rival or not foe
	p.gui.Enabled = false
	p.rivalBg.Visible = rival
	if rival then
		p.rivalBg.Size = UDim2.fromOffset(#name * 13 + 44, 27)
	end
	p.label.Text = if rival then string.upper(name) else name
	p.label.TextSize = if rival then 19 else 18
	p.label.TextColor3 = if rival then Art.White elseif foe then rgb(255, 186, 170) else rgb(190, 218, 255)
	if p.well then
		p.well.Visible = foe
	end
	if p.diamond then
		p.diamond.Visible = not foe
	end
	p.reach = if rival then 600 elseif foe then 130 else 90
	p.lastHp = -1
	p.pos = rig.pos + Vector3.new(0, if rig.boss then 26 else 8.6, 0)
	p.host.CFrame = CFrame.new(p.pos)
	plates[rig.id] = p
	return p
end

type Spot = { p: Plate, x: number, y: number, rank: number }
-- One name per spot: where two tags would touch, the nearer machine keeps its own, and none sits on a stamp.
-- (BillboardGui.MaxDistance hid every plate in the arena: there is no character to measure from.)
local function thinPlates(cam: Camera)
	local list: { Spot } = {}
	for id, p in plates do
		local r = Rig.All[id]
		local at = if r then r.pos + Vector3.new(0, if r.boss then 26 else 8.6, 0) else p.pos
		p.pos = at
		local d = (at - cam.CFrame.Position).Magnitude
		local v, seen = cam:WorldToScreenPoint(at)
		if d < p.reach and seen then
			-- a rival's red tag comes first; a tag already up is not swapped for one a step closer
			local rank = (if p.reach > 300 then 0 else d) * (if p.gui.Enabled then 0.8 else 1)
			table.insert(list, { p = p, x = v.X, y = v.Y, rank = rank })
		else
			p.gui.Enabled = false
		end
	end
	table.sort(list, function(a: Spot, b: Spot): boolean
		return a.rank < b.rank
	end)
	local word = onShow
	for i, a in list do
		local clear = true
		for k = 1, i - 1 do
			local b = list[k]
			if b.p.gui.Enabled and math.abs(a.x - b.x) < 150 and math.abs(a.y - b.y) < 46 then
				clear = false
				break
			end
		end
		if clear and word and word.Parent then
			local mid = word.AbsolutePosition + word.AbsoluteSize / 2
			clear = math.abs(a.x - mid.X) > word.AbsoluteSize.X / 2 + 90
				or math.abs(a.y - mid.Y) > word.AbsoluteSize.Y / 2 + 30
		end
		if a.p.gui.Enabled ~= clear then
			a.p.gui.Enabled = clear
			if clear then
				a.p.host.CFrame = CFrame.new(a.p.pos)
			end
		end
	end
end

local grabTag: BillboardGui
local grabPart: Part
local grabWord: TextLabel
local inbound: BasePart? = nil
local function buildGrab()
	local p = Instance.new("Part")
	p.Name = "GrabTag"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.Parent = anchorFolder
	grabPart = p
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(230, 66)
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.Enabled = false
	b.Parent = p
	local f = Box.frame(b, {})
	Box.panel(f, "tag-yellow", {})
	Box.key(f, "E", { pos = UDim2.new(0, 28, 0.5, 0), anchor = Vector2.new(0, 0.5) }, 38)
	local word = Box.text(
		f,
		{ text = "TAKE IT", px = 26, font = Art.Display, pos = UDim2.fromOffset(78, 0), size = UDim2.new(1, -90, 1, 0) }
	)
	grabWord = word
	grabTag = b
end

-- ---------------------------------------------------------------- respawn
local function buildRespawn()
	local f = Box.frame(overlay, {
		anchor = Vector2.new(0.5, 0.5),
		pos = UDim2.fromScale(0.5, 0.42),
		size = UDim2.fromOffset(520, 220),
		name = "Respawn",
	})
	Screen.autoScale(f, 0.6)
	Box.title(f, { text = "REBUILDING", px = 54, color = Art.Yellow, x = C, size = UDim2.new(1, 0, 0, 70), rot = -3 })
	parts.respawnNum = Box.title(f, {
		text = "3",
		bare = true,
		px = 120,
		color = Art.White,
		x = C,
		pos = UDim2.fromOffset(0, 66),
		size = UDim2.new(1, 0, 0, 140),
	})
	f.Visible = false
	parts.respawn = f
end

-- ---------------------------------------------------------------- touch controls (phones and tablets only)
local touchHost: Frame? = nil
local function buildTouch()
	if touchHost then
		return
	end
	local createdTouch = Box.frame(overlay, { name = "Touch" })
	touchHost = createdTouch
	createdTouch.Visible = false
	local base = Box.panel(
		createdTouch,
		"runner",
		{ anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0, 220, 1, -100), size = UDim2.fromOffset(124, 124) }
	)
	local nub = Box.panel(
		base,
		"b-cream",
		{ anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), size = UDim2.fromOffset(58, 58) }
	)
	base.Active = true
	local finger: InputObject? = nil
	local function drag(io: InputObject)
		local c = base.AbsolutePosition + base.AbsoluteSize / 2
		local v = Vector2.new(io.Position.X, io.Position.Y) - c
		local r = 56
		if v.Magnitude > r then
			v = v.Unit * r
		end
		nub.Position = UDim2.new(0.5, v.X, 0.5, v.Y)
		CameraDrive.touchStick(v / r)
	end
	base.InputBegan:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.Touch then
			finger = io
			drag(io)
		end
	end)
	UserInputService.InputChanged:Connect(function(io: InputObject)
		if io == finger then
			drag(io)
		end
	end)
	UserInputService.InputEnded:Connect(function(io: InputObject)
		if io == finger then
			finger = nil
			CameraDrive.touchStick(Vector2.zero)
			Motion.spring(nub, { Position = UDim2.fromScale(0.5, 0.5) }, 8, 0.6)
		end
	end)
	local fire = Box.button(createdTouch, {
		text = "FIRE",
		px = 26,
		color = "red",
		anchor = Vector2.new(1, 1),
		pos = UDim2.new(1, -26, 1, -132),
		size = UDim2.fromOffset(104, 92),
		name = "TouchFire",
	})
	fire.root.InputBegan:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.Touch then
			CameraDrive.touchFire(true)
		end
	end)
	fire.root.InputEnded:Connect(function(io: InputObject)
		if io.UserInputType == Enum.UserInputType.Touch then
			CameraDrive.touchFire(false)
		end
	end)
	local dash = Box.button(createdTouch, {
		text = "DASH",
		px = 20,
		color = "blue",
		anchor = Vector2.new(1, 1),
		pos = UDim2.new(1, -142, 1, -132),
		size = UDim2.fromOffset(86, 66),
		name = "TouchDash",
		click = CameraDrive.dash,
	})
	parts.touchGrab = Box.button(createdTouch, {
		text = "GRAB",
		px = 20,
		color = "yellow",
		anchor = Vector2.new(1, 1),
		pos = UDim2.new(1, -26, 1, -236),
		size = UDim2.fromOffset(104, 66),
		name = "TouchGrab",
		click = function()
			CameraDrive.grab()
		end,
	})
	parts.touchView = Box.button(createdTouch, {
		text = "VIEW",
		px = 16,
		color = "cream",
		anchor = Vector2.new(1, 0),
		pos = UDim2.new(1, -26, 0, 62),
		size = UDim2.fromOffset(72, 56),
		name = "TouchView",
		click = CameraDrive.switchView,
	})
	for _, o in { base, fire.root, dash.root, parts.touchGrab.root, parts.touchView.root } do
		table.insert(Clear.Fixed, o)
	end
	-- On a phone the doll hangs top left and the stick has the corner; elsewhere the stick sits beside the doll, above the gun card, whatever size those are drawn at.
	Screen.onLayout(function()
		local k = Screen.scale() * (if Screen.compact() then 0.62 else 1)
		local card = Screen.scale() * (if Screen.compact() then 0.5 else 1)
		local floor = -(32 + 190 * k)
		local notch = if Screen.compact() then 36 else 0 -- cards keep clear of the phone's notch, this layer does not
		base.Position = if Screen.compact()
			then UDim2.new(0, 92 + notch, 1, -92)
			else UDim2.new(0, 96 + 255 * k, 1, -100)
		fire.root.Position = UDim2.new(1, -26, 1, floor)
		dash.root.Position = UDim2.new(1, -142, 1, floor)
		parts.touchGrab.root.Position = UDim2.new(1, -(30 + 260 * card + notch), 1, floor - 74)
	end)
end

-- ---------------------------------------------------------------- live update
function myRig(): Rig.Rig?
	-- After a loss the old wreck is still lying there: the one being driven comes first.
	local driven = CameraDrive.myMech()
	local any: Rig.Rig? = nil
	for _, r in Rig.All do
		if r.side == "own" and not r.still then
			if r.model == driven then
				return r
			end
			any = r
		end
	end
	return any
end

local trackedLimbs: { [Model]: BasePart } = {}
local debrisHooked = false

local function watchLimb(inst: Instance)
	if inst:IsA("Model") and inst:GetAttribute("Limb") then
		local p = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
		if p then
			trackedLimbs[inst] = p
		end
	end
end

local function ensureDebrisWatch()
	if debrisHooked then
		return
	end
	local debris = workspace:FindFirstChild("Debris")
	if not debris then
		return
	end
	debrisHooked = true
	debris.ChildAdded:Connect(watchLimb)
	debris.ChildRemoved:Connect(function(inst: Instance)
		if inst:IsA("Model") then
			trackedLimbs[inst] = nil
		end
	end)
	for _, child in debris:GetChildren() do
		watchLimb(child)
	end
end

local function nearestLimb(pos: Vector3): BasePart?
	ensureDebrisWatch()
	local best, reach = nil :: BasePart?, Config.Club.Reach - 4
	for m, p in trackedLimbs do
		if not m.Parent or not p.Parent then
			trackedLimbs[m] = nil
		elseif not m:GetAttribute("HeldBy") and not m:GetAttribute("Flying") then
			local d = (p.Position - pos).Magnitude
			if d < reach then
				reach, best = d, p
			end
		end
	end
	return best
end

-- An arm in the air with your name on it.
local function inboundLimb(id: number): BasePart?
	ensureDebrisWatch()
	for m, p in trackedLimbs do
		if not m.Parent or not p.Parent then
			trackedLimbs[m] = nil
		elseif m:GetAttribute("At") == id and m:GetAttribute("Flying") then
			return p
		end
	end
	return nil
end

local slow = 0
local thinAt = 0
local lastTarget, targetSeen = nil :: Model?, 0
local fightStart = 0
local shotTotal = 0
local lastCrossOn: boolean? = nil
local lastHitsVis = false
local function step(dt: number)
	local fight = FIGHT[mode] == true and CameraDrive.mode() == mode
	if not fight then
		if cross.root.Visible then
			cross.root.Visible = false
		end
		if next(plates) ~= nil then
			for id, p in plates do
				recyclePlate(p)
				plates[id] = nil
			end
		end
		if grabTag.Enabled then
			grabTag.Enabled = false
		end
		setCoach({}, "")
		return
	end
	local now = os.clock()
	-- crosshair
	local showCross = (state.respawn or 0) == 0
	if cross.root.Visible ~= showCross then
		cross.root.Visible = showCross
	end
	if showCross then
		local s = CameraDrive.aimScreen()
		cross.root.Position = UDim2.fromOffset(s.X, s.Y)
		local on = CameraDrive.Target ~= nil
		bloom = math.max(0, bloom - dt * 7)
		local gap = 0.27 - bloom * 0.05 + (if on then 0.05 else 0)
		local colorChanged = on ~= lastCrossOn
		if colorChanged then
			lastCrossOn = on
			cross.dot.BackgroundColor3 = if on then Art.Red else Art.White
		end
		local tickColor = if on then Art.Red else Art.White
		for _, t in cross.ticks do
			t.Position = UDim2.fromScale(0.5, gap)
			if colorChanged then
				t.BackgroundColor3 = tickColor
			end
		end
		local h = (now - hitAt) / 0.2
		local showHits = h < 1
		if showHits or lastHitsVis then
			lastHitsVis = showHits
			local hitColor = if hitBroke then Art.Yellow else Art.White
			local hitPos = UDim2.fromScale(0.5, 0.36 - (1 - h) * 0.12)
			for _, t in cross.hits do
				t.Visible = showHits
				if showHits then
					t.BackgroundColor3 = hitColor
					t.Position = hitPos
				end
			end
		end
	end
	local cam = workspace.CurrentCamera
	for _, a in arrows do
		if a.left > 0 and cam then
			a.left -= dt
			a.f.Visible = a.left > 0
			local rel = cam.CFrame:VectorToObjectSpace(a.from - cam.CFrame.Position)
			a.f.Rotation = math.deg(math.atan2(rel.X, -rel.Z))
			Motion.scaleOf(a.f).Scale = 1 + a.left * 0.25
		end
	end
	stepFinder(showCross, now)
	if mode == "climb" then
		-- ClimbHud draws the rest.
		return
	end
	-- plates follow heads (skip hidden plates!)
	for id, p in plates do
		local r = Rig.All[id]
		if r == nil or not r.model.Parent then
			recyclePlate(p)
			plates[id] = nil
		elseif p.gui.Enabled then
			local at = r.pos + Vector3.new(0, if r.boss then 26 else 8.6, 0)
			p.pos = at
			p.host.CFrame = CFrame.new(at)
			if p.bar and p.well and p.well.Visible then
				local hp = math.clamp((r.model:GetAttribute("Health") :: number?) or 1, 0, 1)
				if math.abs(hp - p.lastHp) > 0.002 then
					p.lastHp = hp
					p.bar.Size = UDim2.fromScale(hp, 1)
				end
			end
		end
	end
	for _, s in slots do
		local cd = (Config.Blocks[s.id] and Config.Blocks[s.id].cooldown) or 1
		local frac = math.clamp((now - s.last) / cd, 0, 1)
		if frac < 1 or s.fill.Size.X.Scale < 1 then
			s.fill.Size = UDim2.fromScale(frac, 1)
		end
	end
	if inbound and inbound.Parent then
		grabPart.CFrame = CFrame.new(inbound.Position + Vector3.new(0, 3.4, 0))
	end
	slow += dt
	if slow < 0.1 then
		return
	end
	slow = 0
	local rig = myRig()
	mine.watch(if rig then rig.id else nil)
	mine.step(nil)
	for _, r in Rig.All do
		if
			r.side ~= "own"
			and not r.still
			and not plates[r.id]
			and not r.boss
			and not r.model:GetAttribute("Dummy")
			-- Squad bots are blue already. Only a teammate who is a person gets a name.
			and (r.side == "foe" or (r.model:GetAttribute("Owner") or 0) ~= 0)
		then
			plateFor(r)
		end
	end
	if cam and now >= thinAt then
		thinAt = now + 0.15
		thinPlates(cam)
	end
	local t = CameraDrive.Target
	Rig.Sight = if t then t.dist else 0
	if t then
		lastTarget = t.model
		targetSeen = now
		parts.tPart.Text = partName(t.part)
	end
	local tm = lastTarget
	local tid = if tm and tm.Parent and now - targetSeen < 2.2 then tm:GetAttribute("Id") else nil
	if type(tid) == "number" and tm then
		target.watch(tid)
		target.step(if t then t.part else nil)
		parts.tName.Text =
			string.upper((tm:GetAttribute("Pilot") :: string?) or (tm:GetAttribute("Kit") :: string?) or "TARGET")
		parts.tBar.set((tm:GetAttribute("Health") :: number?) or 1)
		parts.tTag.Visible = t ~= nil
		show(parts.target, true, UDim2.fromOffset(320, -20), UDim2.new())
	else
		show(parts.target, false, UDim2.fromOffset(320, -20), UDim2.new())
	end
	if rig == nil then
		grabTag.Enabled = false
		return
	end
	refreshGuns(rig)
	-- what to do next, in at most four words
	local club = rig.model:GetAttribute("Club") ~= nil
	inbound = if club then nil else inboundLimb(rig.id)
	local limb = if club then nil else inbound or nearestLimb(rig.pos)
	grabTag.Enabled = limb ~= nil
	grabWord.Text = if inbound then "CATCH" else "TAKE IT"
	if touchHost and touchHost.Visible and parts.touchGrab then
		parts.touchGrab.root.Visible = limb ~= nil or club
		parts.touchGrab.text(if club then "THROW" elseif inbound then "CATCH" else "GRAB")
		parts.touchGrab.color(if club then "red" elseif inbound then "blue" else "yellow")
	end
	if limb then
		grabPart.CFrame = CFrame.new(limb.Position + Vector3.new(0, 3.4, 0))
	end
	if rig.vel.Magnitude > 6 then
		learned.move = true
	end
	if not club then
		clubSince = nil
	end
	if club then
		learned.grab = true
		clubSince = clubSince or os.clock()
		local range = if t then (t.part.Position - rig.pos).Magnitude else 0
		if rig.model:GetAttribute("Hot") then
			setCoach({ "E" }, "THROW IT BACK")
		elseif t and not learned.throw and (learned.swing or range > 34) then
			setCoach({ "E" }, "THROW IT")
		elseif learned.swing then
			setCoach({}, "")
		elseif t or os.clock() - (clubSince or 0) < 4 then
			setCoach({ "CLICK" }, "SWING IT")
		else
			setCoach({}, if finder.root.Visible then "FOLLOW THE ARROW" else "GET CLOSE")
		end
	elseif inbound then
		setCoach({ "E" }, "CATCH IT")
	elseif rig.model:GetAttribute("Melt") then
		if limb then
			setCoach({ "E" }, "GRAB AN ARM, QUICK")
		else
			setCoach({}, "NO GUNS LEFT. CORE IS GOING")
		end
	elseif rookie and not learned.move then
		setCoach({ "W", "A", "S", "D" }, "WALK")
	elseif rookie and not learned.shoot then
		setCoach({ "CLICK" }, "HOLD TO SHOOT")
	elseif rookie and not learned.shear then
		setCoach(
			{},
			if t and math.abs((t.part:GetAttribute("GridX") :: number?) or 0) >= 2
				then "KEEP GOING, IT'S COMING OFF"
				elseif t then "SHOOT THE ARM, NOT THE BODY"
				elseif finder.root.Visible then "FOLLOW THE ARROW"
				else ""
		)
	elseif rookie and limb and not learned.grab then
		setCoach({ "E" }, "PICK UP THE ARM")
	elseif rookie and limb == nil and not learned.grab and now - fightStart > 8 and (now - fightStart) % 20 < 12 then
		setCoach({}, "SHOOT OFF ANOTHER ARM")
	else
		setCoach({}, "")
	end
end

-- ---------------------------------------------------------------- server news
local function common(p: { [string]: any })
	local hp = tonumber(p.hp) or 0
	if hp ~= state.hp then
		local was = tonumber(state.hp) or 100
		Motion.count(parts.hp, was, hp, 0.25)
		parts.hp.TextColor3 = if hp > 60 then Art.White elseif hp > 35 then Art.Yellow else rgb(255, 96, 76)
		if hp < was then
			Motion.pop(parts.hp, 0.4)
			if hp <= 35 and was > 35 then
				Sfx.play("alarm")
			end
		end
	end
	for i, pip in parts.pips do
		pip.BackgroundColor3 = if i <= (tonumber(p.boosts) or 0) then Art.Cyan else rgb(26, 46, 98)
	end
	local r = tonumber(p.respawn) or 0
	parts.respawn.Visible = r > 0
	if r > 0 and r ~= state.respawn then
		parts.respawnNum.Text = tostring(r)
		Motion.pop(parts.respawnNum, 0.8)
		Sfx.play("count")
	end
	if r == 0 and (state.respawn or 0) > 0 then
		Hud.stamp("BACK IN!", Art.Yellow)
		Sfx.play("go")
	end
	state.hp = hp
	state.respawn = r
end

function Hud.updateMatch(p: { [string]: any })
	common(p)
	local team = tonumber(p.team) or 1
	local us = (if team == 1 then p.blue else p.red) :: number
	local them = (if team == 1 then p.red else p.blue) :: number
	if us ~= state.us then
		parts.us.Text = tostring(us)
		if (state.us or 0) < us then
			Motion.pop(parts.us, 0.9)
		end
	end
	if them ~= state.them then
		parts.them.Text = tostring(them)
		if (state.them or 0) < them then
			Motion.pop(parts.them, 0.7)
		end
	end
	setPips(parts.usPips, us, p.target, rgb(110, 170, 255))
	setPips(parts.themPips, them, p.target, rgb(255, 110, 92))
	local left = math.max(0, math.ceil(tonumber(p.left) or 0))
	if left ~= state.left then
		parts.time.Text = Box.clock(left)
		parts.time.TextColor3 = if left <= 10 then Art.Red else Art.Black
		if left <= 10 and left > 0 then
			Motion.pop(parts.time, 0.5)
			Sfx.play("count")
		end
	end
	if (tonumber(p.kills) or 0) > (state.kills or 0) then
		Hud.stamp("FOE WRECKED!", Art.Yellow, true)
		Sfx.play("kill", { step = math.min(7, (tonumber(p.kills) or 1) - 1) })
	end
	if them > (state.them or 0) then
		Sfx.play("lost")
	end
	if p.overdrive and not state.overdrive then
		Sfx.play("go")
		Hud.stamp("OVERDRIVE", Art.Cyan)
	end
	state.us, state.them, state.left, state.kills, state.overdrive = us, them, left, p.kills, p.overdrive
end

function Hud.updateRaid(p: { [string]: any })
	common(p)
	parts.bossBar.set((tonumber(p.bossHp) or 0) / 100)
	parts.bossTime.Text = Box.clock(tonumber(p.left) or 0) .. "   YOUR DAMAGE " .. tostring(p.damagePct or 0) .. "%"
	if p.phase ~= state.phase and state.phase ~= nil then
		Hud.stamp("PHASE " .. tostring(p.phase), Art.Orange, true)
	end
	state.phase = p.phase
end

function Hud.updateTelemetry(p: { [string]: any })
	if mode == "range" then
		common(p)
	end
end

local booted = false
function Hud.setMode(m: string, answer: string?)
	local was = mode
	mode = m
	local fight = FIGHT[m] == true
	if m ~= was then
		state = {}
		fightStart = os.clock()
		for id, p in plates do
			recyclePlate(p)
			plates[id] = nil
		end
	end
	gui.Enabled = fight
	overlay.Enabled = fight
	hushed = false
	local team = fight and m ~= "climb"
	if stampHost.Parent then
		-- Below the foe's name and the pips.
		(stampHost.Parent :: Frame).Position = UDim2.fromScale(0.5, if m == "climb" then 0.24 else 0.17)
	end
	if m == "climb" then
		grabTag.Enabled = false
	end
	show(parts.mineRoot, team, UDim2.fromOffset(-340, 60), UDim2.new())
	show(gunHost, team, UDim2.fromOffset(440, 60), UDim2.new())
	show(parts.score, m == "match", UDim2.fromOffset(0, -150), UDim2.new())
	show(parts.boss, m == "raid", UDim2.fromOffset(0, -150), UDim2.new())
	if not fight then
		show(parts.target, false, UDim2.fromOffset(320, -20), UDim2.new())
		parts.respawn.Visible = false
	end
	local wantTouch = fight and UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	if wantTouch then
		buildTouch()
	end
	if touchHost then
		touchHost.Visible = wantTouch
		parts.touchView.root.Visible = m == "climb"
	end
	if fight and m ~= was then
		if m == "match" then
			-- Cold start: relays, turbine, a held breath, then your horn and (in a rematch) theirs.
			local climb = if booted then 0.8 else 1.5
			booted = true
			Audio.boot(climb)
			task.delay(climb + 0.2, function()
				if mode == "match" then
					Hud.stamp("TEAR THEM APART", Art.Yellow, true)
					Sfx.play("horn")
				end
			end)
			if answer then
				task.delay(climb + 1.7, function()
					if mode == "match" then
						Hud.stamp(string.upper(answer) .. " IS BACK", Art.Red)
					end
					Sfx.play("rivalhorn")
				end)
			end
		elseif m == "raid" then
			Audio.boot(1.5)
			Hud.stamp("BRING IT DOWN", Art.Orange, true)
			Sfx.play("horn")
		end
	end
end

-- The climb's one key on a touch screen: there only while a part lies in reach.
function Hud.bolt(on: boolean)
	local b = parts.touchGrab :: Box.Button?
	if touchHost and b then
		b.root.Visible = on
		b.text("BOLT ON")
		b.color("yellow")
	end
end

-- In the cockpit the hint stands on top of the dashboard instead of in front of it.
function Hud.raise(on: boolean)
	raised = on
	hinted.now = nil
end

-- You lost and climb out: no words, no buttons, nothing over the person.
function Hud.hush(on: boolean)
	hushed = on
	if on then
		setCoach({}, "")
		if onShow then
			onShow:Destroy()
			onShow = nil
		end
	end
	if touchHost and on then
		touchHost.Visible = false
	end
end

function Hud.setRookie(on: boolean)
	rookie = on
end

function Hud.show(on: boolean)
	gui.Enabled = on
	overlay.Enabled = on
end

function Hud.init()
	gui = Screen.layer("Battle", 10)
	gui.Enabled = false
	overlay = Screen.layer("BattleTop", 12, true)
	overlay.Enabled = false
	anchorFolder = Instance.new("Folder")
	anchorFolder.Name = "HudAnchors"
	anchorFolder.Parent = workspace
	buildMine()
	buildGuns()
	buildScore()
	buildTarget()
	buildCross()
	buildFinder()
	buildGrab()
	buildRespawn()
	local sh = Box.frame(
		overlay,
		{ anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.17), size = UDim2.fromOffset(1000, 150) }
	)
	Screen.autoScale(sh, 0.55)
	stampHost = Box.frame(sh, {})
	coach = Box.frame(Box.cluster(gui, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -34), 900, 70, 0.6), {})
	places()
	local since = 0
	RunService.RenderStepped:Connect(function(dt: number)
		since += dt
		if mode == "climb" and since > 0.12 then
			since = 0
			Clear.step(hinted, spoken)
			Clear.step(spoken, hinted)
		end
	end)

	Fx.OnHit = function(_: number, broke: boolean)
		hitAt = os.clock()
		hitBroke = broke
	end
	Fx.OnHurt = function(from: Vector3?)
		if from then
			local best = arrows[1]
			for _, a in arrows do
				if a.left < best.left then
					best = a
				end
			end
			best.from = from
			best.left = 0.7
		end
	end
	local clubbed = -9
	Fx.OnShear = function()
		if mode == "climb" then
			return
		end
		learned.shear = true
		-- A club hit that takes a limb is one event, and the club gets the credit.
		if os.clock() - clubbed > 1.2 then
			Hud.stamp("LIMB OFF!", Art.Yellow)
		end
	end
	Fx.OnClub = function(event: string, _, who: Rig.Rig?)
		local name = if who then string.upper((who.model:GetAttribute("Pilot") :: string?) or who.name) else ""
		if event == "grab" then
			local first = not learned.grab
			learned.grab = true
			if first then
				Hud.stamp("NOW HIT THEM WITH IT", Art.Cyan)
			end
		elseif event == "back" then
			learned.grab = true
			Hud.stamp("GOT YOUR ARM BACK", Art.Cyan)
		elseif event == "robbed" then
			Hud.stamp(name .. " HAS YOUR ARM!", Art.Red, false, true)
			Sfx.play("rivalhorn")
		elseif event == "selfhit" then
			Hud.stamp("HIT WITH YOUR OWN ARM", Art.Red)
		elseif event == "incoming" then
			Hud.stamp("INCOMING!", Art.Red)
		elseif event == "hurled" then
			Hud.stamp("CATCH THE NEXT ONE", Art.Red)
		elseif event == "catch" then
			learned.grab = true
			Hud.stamp("CAUGHT IT!", Art.Cyan, true)
		elseif event == "return" then
			learned.throw = true
			clubbed = os.clock()
			Hud.stamp("RETURN TO SENDER!", Art.Yellow, true, true)
			Sfx.play("heavyHit")
		elseif event == "throw" then
			learned.throw = true
		elseif event == "bullseye" then
			learned.throw = true
			clubbed = os.clock()
			Hud.stamp("BULLSEYE!", Art.Yellow, true, true)
			Sfx.play("heavyHit")
		elseif event == "hit" then
			learned.swing = true
			clubbed = os.clock()
			Hud.stamp("CLUBBED!", Art.Red, false, true)
			Sfx.play("heavyHit")
		end
	end
	Fx.OnShot = function(id: number, weapon: string)
		local r = Rig.get(id)
		if r and r.side == "own" then
			shotTotal += 1
			if shotTotal > 6 then
				learned.shoot = true
			end
			bloom = 1
			for _, s in slots do
				if s.id == weapon then
					s.last = os.clock()
					Motion.impulse(s.root, "Rotation", if weapon == "blaster" then 25 else 70, 10, 0.4)
				end
			end
		end
	end
	RunService.RenderStepped:Connect(step)
end

return Hud
