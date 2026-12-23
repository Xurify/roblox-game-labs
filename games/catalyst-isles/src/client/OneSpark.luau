--!strict
-- One Spark, client side: a row of courtyards. Walk in and the camera lifts over the board; pick an urn,
-- throw one flask, watch the chain run by the same rules as every fight. Reach the goal on the wall and
-- the next court rises; miss it and the best throw plays as a ghost.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local ReactionData = require(ReplicatedStorage.Shared.Sim.ReactionData)
local Spark = require(ReplicatedStorage.Shared.Sim.Spark)
local Art = require(script.Parent.Art)
local Audio = require(script.Parent.Audio)
local FX = require(script.Parent.FX)
local Flask = require(script.Parent.Flask)
local Mages = require(script.Parent.Mages)
local Motion = require(script.Parent.Kit.Motion)
local Paint = require(script.Parent.Kit.Paint)
local Scenery = require(script.Parent.Scenery)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Theme = require(script.Parent.Theme)

local LocalPlayer = Players.LocalPlayer
local V3, px = Vector3.new, UDim2.fromOffset
local MID, CENTER = Vector2.new(0.5, 0.5), Enum.TextXAlignment.Center
local ORIGIN = V3(Spark.Origin.x, 0, Spark.Origin.z)
local THREAD = Color3.fromRGB(205, 140, 30)
local FLOOR = 0.42 -- top of the board
local BEAT = 0.42 -- seconds between links of the chain
local GHOST_BEAT = 0.24
local URN_SCALE = 0.76
local RULES = ReactionData.Reactions :: any

local OneSpark = {}
OneSpark.active = false
OneSpark.onActive = function(_on: boolean) end
OneSpark.blocked = function(): boolean
	return false
end

type Pot = {
	part: MeshPart?,
	home: CFrame,
	at: Vector3,
	element: string,
	tag: BillboardGui,
	broken: boolean,
	up: number, -- when it has finished rising
}
type Reaction = { id: string, name: string, color: { number }, kind: string, tier: number, radius: number }
type Info = { seed: number, court: number, over: boolean, runs: number, top: number }
type Throw = { seed: number, court: number, urn: number, element: string }

local request: RemoteEvent? = nil
local info: Info? = nil -- the server's word on this player's run
local board: Spark.Court? = nil -- the court that is drawn, which can be a friend's
local pots: { Pot } = {}
local folder: Folder
local threads: Folder
local gui: ScreenGui
local blink: Highlight
-- aim | thrown | chain | ghost | over | wait (for the server)
local phase = "aim"
local selected = 0
local tapped = 0 -- on touch the first tap picks an urn, the second one throws
local shift, shiftGoal = 0, 0
local entered = 0
local token = 0 -- goes up whenever the court changes hands, so old timers stop
local used = false -- something has been thrown at the drawn court
local watching: Player? = nil
local overAt = 0
local byId: { [string]: Reaction } = {}
for _, r in RULES do
	byId[r.id] = r
end

-- The board in the world ---------------------------------------------------------------------------------

local function solid(size: Vector3, cf: CFrame, color: Color3, glow: boolean?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Parent = threads
	return p
end

local function anchor(at: Vector3): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.Position = at
	return p
end

-- Billboards live in PlayerGui (painted images do not draw from the workspace) and go with their peg.
local function pin(g: BillboardGui, peg: Part)
	g.ResetOnSpawn = false
	g.Adornee = peg
	g.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	peg.Destroying:Once(function()
		g:Destroy()
	end)
end

local function discTag(at: Vector3, element: string): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Name = "Tag"
	g.Size = UDim2.fromScale(1.9, 1.9)
	g.AlwaysOnTop = false
	g.LightInfluence = 0
	g.Enabled = false
	local peg = anchor(at)
	peg.Parent = folder
	pin(g, peg)
	local disc = Theme.image(g, "disc", UDim2.fromScale(1, 1))
	local glyph = Theme.glyph(disc, element, 10, UDim2.fromScale(0.5, 0.48), nil, MID)
	glyph.Size = UDim2.fromScale(0.62, 0.62)
	return g
end

-- A full flask over an urn: throw this one here.
local floating: { any } = {}
local function flaskOver(p: Pot, element: string, lift: number): BillboardGui
	local peg = anchor(p.at + V3(0, lift, 0))
	peg.Parent = threads
	local g = Instance.new("BillboardGui")
	g.Name = "FlaskOver"
	g.Size = UDim2.fromScale(4, 5.6)
	g.LightInfluence = 0
	pin(g, peg)
	local holder = Theme.frame(g, px(100, 140), UDim2.fromScale(0.5, 0.5), MID)
	local fit = Instance.new("UIScale")
	fit.Parent = holder
	local function size()
		fit.Scale = math.max(0.2, g.AbsoluteSize.Y / 140)
	end
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(size)
	size()
	local f = Flask.new(holder, table.find(Spark.Openers, element) or 1, 96)
	Flask.setElement(f, element)
	table.insert(floating, f)
	g.Destroying:Once(function()
		local at = table.find(floating, f)
		if at then
			table.remove(floating, at)
		end
	end)
	return g
end

-- Lowers the urns that are left and lets a new court rise out of the floor, one urn after another.
local function setBoard(c: Spark.Court, quick: boolean?)
	threads:ClearAllChildren()
	for _, p in pots do
		local part, peg = p.part, p.tag.Adornee
		if peg then
			peg:Destroy()
		end
		if part and part.Parent and not quick then
			Motion.tween(part, 0.28, { CFrame = p.home * CFrame.new(0, -4.6, 0) }, Enum.EasingStyle.Quad)
			task.delay(0.3, function()
				part:Destroy()
			end)
		elseif part then
			part:Destroy()
		end
	end
	table.clear(pots)
	board = c
	used = false
	selected, tapped = 0, 0
	for i, u in c.urns do
		local at = ORIGIN + V3(u.x, FLOOR, u.z)
		local home = CFrame.new(at) * CFrame.Angles(0, i * 1.7, 0)
		local part = Scenery.place(`spark_{u.element}`, home, URN_SCALE)
		local wait = if quick then 0 else 0.22 + i * 0.03
		local tag = discTag(at + V3(0, 5, 0), u.element)
		if part then
			part.Parent = folder
			home = part.CFrame
			if not quick then
				part.CFrame = home * CFrame.new(0, -4.6, 0)
				task.delay(wait, function()
					Motion.tween(part, 0.42, { CFrame = home }, Enum.EasingStyle.Back)
				end)
			end
		end
		pots[i] = {
			part = part,
			home = home,
			at = at,
			element = u.element,
			tag = tag,
			broken = false,
			up = os.clock() + wait + 0.45,
		}
		task.delay(wait + 0.3, function()
			tag.Enabled = OneSpark.active
		end)
	end
end

-- The wall: what to do, and one little urn for each that has to break.
local wall: { title: TextLabel, left: TextLabel, right: TextLabel, row: Frame, pips: { ImageLabel }, goal: number }
local PIP, PIP_GAP = 62, 8

local function urnImage(label: ImageLabel)
	task.spawn(function()
		local s = 96
		local white = Paint.image(s, s, function(ax, ay)
			local x, y = (ax + 0.5) / s * 2 - 1, (ay + 0.5) / s * 2 - 1
			local belly = math.sqrt((x / 0.62) ^ 2 + ((y - 0.12) / 0.6) ^ 2) - 1
			local neck = math.max(math.abs(x) - 0.24, math.abs(y + 0.52) - 0.24)
			local rim = math.max(math.abs(x) - 0.38, math.abs(y + 0.78) - 0.1)
			local foot = math.max(math.abs(x) - 0.34, math.abs(y - 0.8) - 0.1)
			local handle = math.abs(math.sqrt(((math.abs(x) - 0.42) / 0.34) ^ 2 + ((y + 0.32) / 0.3) ^ 2) - 1) * 0.3
				- 0.07
			local d = math.min(belly * 0.6, neck, rim, foot, handle)
			return 1, 1, 1, math.clamp(0.5 - d * s / 2, 0, 1)
		end)
		if white and label.Parent then
			label.ImageContent = white
			for _, p in wall.pips do
				p.ImageContent = white
			end
		end
	end)
end

local function buildWall()
	local face = Instance.new("Part")
	face.Name = "Wall"
	face.Anchored, face.CanCollide, face.CanQuery, face.CanTouch = true, false, false, false
	face.Transparency = 1
	face.Size = V3(41, 7.4, 0.1)
	face.CFrame = CFrame.new(ORIGIN + V3(0, 5, -20)) * CFrame.Angles(-0.5, 0, 0) * CFrame.new(0, 0, 0.92)
	face.Parent = folder
	local s = Instance.new("SurfaceGui")
	s.Face = Enum.NormalId.Back
	s.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	s.PixelsPerStud = 32
	s.LightInfluence = 0.6
	s.Adornee = face
	s.Parent = face
	-- Text stops at size 100, so the goal is drawn small and scaled up.
	local big = Theme.frame(s, px(41 * 32 / 1.7, 140 / 1.7), px(0, 12))
	local grow = Instance.new("UIScale")
	grow.Scale = 1.7
	grow.Parent = big
	local title = Theme.text(big, {
		size = 100,
		font = Theme.Display,
		color = Theme.Cobalt,
		box = UDim2.fromScale(1, 1),
		align = CENTER,
	})
	local function side(x: number, align: Enum.TextXAlignment): TextLabel
		return Theme.text(s, {
			size = 74,
			font = Theme.Display,
			color = Theme.Soft,
			box = px(300, 80),
			pos = px(x, 24),
			align = align,
		})
	end
	wall = {
		title = title,
		left = side(44, Enum.TextXAlignment.Left),
		right = side(41 * 32 - 344, Enum.TextXAlignment.Right),
		row = Theme.frame(s, px(10, PIP), UDim2.new(0.5, 0, 0, 160), Vector2.new(0.5, 0)),
		pips = {},
		goal = 0,
	}
	wall.right.TextTruncate = Enum.TextTruncate.AtEnd -- a friend's name can be long
	for i = 1, Spark.Urns do
		local p = Instance.new("ImageLabel")
		p.BackgroundTransparency = 1
		p.Size = px(PIP, PIP)
		p.Position = px((i - 1) * (PIP + PIP_GAP) + PIP / 2, PIP / 2)
		p.AnchorPoint = MID
		p.Parent = wall.row
		wall.pips[i] = p
	end
	urnImage(wall.pips[1])
end

-- The first `n` little urns are broken. A chain that goes past the goal adds more of them.
local function fillWall(n: number, color: Color3?)
	local count = math.max(wall.goal, n)
	wall.row.Size = px(count * (PIP + PIP_GAP) - PIP_GAP, PIP)
	for i, p in wall.pips do
		local on = i <= n
		p.Visible = i <= count
		p.ImageColor3 = if on then color or Theme.Gold else Theme.Cobalt
		p.ImageTransparency = if on then 0 else 0.72
		if i == n then
			Motion.pop(p, 0.5)
		end
	end
end

local function setWall(c: Spark.Court, right: string)
	wall.goal = c.goal
	wall.title.Text = `Break {c.goal}`
	wall.title.TextColor3 = Theme.Cobalt
	wall.left.Text = `Court {c.n}`
	wall.right.Text = right
	fillWall(0)
end

local function buildSign()
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local face = anchor(V3(-60, 14.2, -81 + if side == Enum.NormalId.Back then 0.96 else -0.96))
		face.Name = "Sign"
		face.Size = V3(17, 2.8, 0.05)
		face.Parent = folder
		local s = Instance.new("SurfaceGui")
		s.Face = side
		s.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		s.PixelsPerStud = 40
		s.LightInfluence = 0.3
		s.Adornee = face
		s.Parent = face
		Theme.text(s, {
			text = "One Spark",
			size = 76,
			font = Theme.Display,
			color = Theme.Porcelain,
			box = UDim2.new(1, 0, 0, 70),
			align = CENTER,
		})
		Theme.text(s, {
			text = "One throw. Break the urns.",
			size = 34,
			font = Theme.Bold,
			color = Theme.Porcelain,
			box = UDim2.new(1, 0, 0, 40),
			pos = px(0, 68),
			align = CENTER,
		})
	end
end

-- Interface ----------------------------------------------------------------------------------------------

local dock: Frame
local vials: { { flask: any, button: GuiButton } } = {}
local tally: Frame
local tallyNum: TextLabel
local pay: Frame
local payText: TextLabel
local paid = 0 -- counts the shard notes, so an old timer never hides a new one
local card: Frame
local rings: { MeshPart } = {}
local flaskCool = 0
local throw: (number) -> ()

local function buildDock()
	local out = Theme.frame(gui, px(140, 58), px(16, 64))
	out.Name = "Out"
	Screen.autoScale(out, 0.8)
	Theme.button(out, {
		label = "Leave",
		name = "LeaveSpark",
		style = "card",
		size = px(140, 58),
		text = 20,
	}, function()
		OneSpark.leave()
	end)
	dock = Theme.frame(gui, px(560, 150), UDim2.new(0.5, 0, 1, -10), Vector2.new(0.5, 1))
	Screen.autoScale(dock, 0.66)
	for slot, element in Spark.Openers do
		local side = if slot == 1 then -1 else 1
		local b = Theme.press(
			dock,
			"card",
			px(256, 100),
			UDim2.new(0.5, side * 136, 1, 0),
			Vector2.new(0.5, 1),
			function()
				throw(slot)
			end
		)
		b.Name = `Throw{slot}`
		local seat = Theme.frame(b, px(100, 150), px(10, -52))
		local f = Flask.new(seat, slot, 96)
		Flask.setElement(f, element)
		Theme.text(b, {
			text = element,
			size = 36,
			font = Theme.Display,
			color = Theme.elementInk(element),
			box = px(130, 50),
			pos = px(116, 22),
		})
		if UserInputService.MouseEnabled and not UserInputService.TouchEnabled then
			Theme.keycap(b, if slot == 1 then "LMB" else "RMB", UDim2.new(1, -14, 0, -12), Vector2.new(1, 0))
		end
		vials[slot] = { flask = f, button = b }
	end
end

local function buildTally()
	tally = Theme.frame(gui, px(260, 170), UDim2.new(0, 24, 0.34, 0))
	tally.Visible = false
	Screen.autoScale(tally, 0.6)
	tallyNum = Theme.text(tally, {
		size = 168,
		font = Theme.Display,
		color = Theme.Porcelain,
		box = px(260, 170),
		align = CENTER,
	})
	local st = Instance.new("UIStroke")
	st.Thickness, st.Color = 7, Theme.Cobalt
	st.Parent = tallyNum
	-- What the last court paid.
	pay = Theme.frame(gui, px(150, 64), UDim2.new(1, -18, 0, 16), Vector2.new(1, 0))
	pay.Visible = false
	Screen.autoScale(pay, 0.7)
	local plate = Theme.plate(pay, "card", UDim2.fromScale(1, 1))
	Theme.image(plate, "shardIcon", px(38, 38), px(20, 11))
	payText = Theme.text(plate, { size = 30, font = Theme.Bold, box = px(80, 56), pos = px(68, 2) })
end

local function showPay(n: number)
	if n <= 0 then
		return
	end
	payText.Text = `+{n}`
	pay.Visible = true
	Motion.pop(pay, 0.4)
	Sfx.play("coin")
	paid += 1
	local mine = paid
	task.delay(1.6, function()
		if paid == mine then
			pay.Visible = false
		end
	end)
end

local function choose(i: number, quiet: boolean?)
	if i == selected and i ~= 0 then
		return
	end
	selected = i
	local p, c = pots[i], board
	for slot in vials do
		local ring = rings[slot]
		-- How far this flask would reach from here.
		local b = if p and c then Spark.play(RULES, c.urns, i, Spark.Openers[slot]).breaks[1] else nil
		if ring and b and p then
			ring.Size = V3(b.reach * 2.02, ring.Size.Y, b.reach * 2.02)
			ring.CFrame = CFrame.new(p.at + V3(0, 0.12 + slot * 0.03, 0))
		end
		if ring then
			ring.Parent = if b and phase == "aim" then folder else nil
		end
	end
	if p and not quiet then
		Sfx.play("tick", { vol = 0.35 } :: any)
	end
end

-- A first visit: one urn blinks, and it is the one to throw at.
local function lesson(): boolean
	return info ~= nil and info.runs == 0 and info.court == 1 and phase == "aim" and OneSpark.active
end

-- This player's own court, ready to throw at.
local function toAim(quick: boolean?)
	local i = info
	if not i then
		return
	end
	local c = board
	if not c or c.seed ~= i.seed or c.n ~= i.court or used then
		c = Spark.court(RULES, i.seed, i.court)
		setBoard(c :: Spark.Court, quick)
	else
		threads:ClearAllChildren()
	end
	local now = c :: Spark.Court
	watching = nil
	phase = "aim"
	shiftGoal = 0
	card.Visible, tally.Visible, dock.Visible = false, false, true
	setWall(now, if i.runs > 0 and i.top > 0 then `Best {i.top}` else "")
	if not OneSpark.active then
		return
	end
	-- Start on an urn, so there is something to throw at straight away: the one that blinks, or the middle.
	local start, near = now.best.urn, math.huge
	if not lesson() then
		for k, p in pots do
			local d = (p.at - ORIGIN).Magnitude
			if d < near then
				start, near = k, d
			end
		end
	end
	selected = 0
	choose(start, true)
	if lesson() then
		flaskOver(pots[now.best.urn], Spark.Openers[1], 7.8)
	end
end

-- The end of a run ---------------------------------------------------------------------------------------

local function again()
	local remote = request
	if phase ~= "over" or not remote then
		return
	end
	token += 1
	local mine = token
	phase = "wait"
	shiftGoal = 0
	card.Visible = false
	remote:FireServer("spark_enter", {})
	-- No answer: the button comes back.
	task.delay(3, function()
		if token == mine and phase == "wait" then
			phase = "over"
			card.Visible = true
		end
	end)
end

local function showCard(newBest: boolean)
	local i = info
	if not i then
		return
	end
	phase = "over"
	overAt = os.clock()
	shiftGoal = if Screen.compact() then 11 else 9 -- the card must not cover the best throw
	tally.Visible = false
	local old = card:FindFirstChild("panel")
	if old then
		old:Destroy()
	end
	card.Visible = true
	local many = i.runs > 1
	local plate = Theme.plate(card, "panel", UDim2.fromScale(1, 1))
	Theme.text(plate, {
		text = `Court {i.court}`,
		size = 92,
		font = Theme.Display,
		color = Theme.Cobalt,
		box = UDim2.new(1, 0, 0, 100),
		pos = px(0, if many then 34 else 52),
		align = CENTER,
	})
	if many then
		local best = Theme.text(plate, {
			text = if newBest then "New best" else `Best {i.top}`,
			size = 34,
			font = Theme.Bold,
			color = if newBest then Theme.GoldInk else Theme.Soft,
			box = UDim2.new(1, 0, 0, 44),
			pos = px(0, 138),
			align = CENTER,
		})
		if newBest then
			Motion.pop(best, 0.6)
		end
	end
	local b = Theme.button(plate, {
		label = "Again",
		name = "SparkAgain",
		style = "gold",
		size = px(320, 84),
		pos = px(40, 204),
		text = 34,
	}, again)
	if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
		Theme.keycap(b, "Space", UDim2.new(1, -14, 0, -14), Vector2.new(1, 0))
	end
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = b
	end
	card.Position = UDim2.new(1, 460, 0.5, 40)
	Motion.spring(card, { Position = UDim2.new(1, -20, 0.5, if Screen.compact() then 0 else 40) }, 3, 0.8)
	Sfx.play(if newBest and many then "trophy" else "page")
end

-- The throw ----------------------------------------------------------------------------------------------

local function thread(from: Vector3, to: Vector3, time: number, color: Color3?)
	local d = to - from
	local p = solid(V3(0.42, 0.12, 0.1), CFrame.lookAt(from, to), color or THREAD)
	Motion.tween(
		p,
		time,
		{ Size = V3(0.42, 0.12, d.Magnitude), CFrame = CFrame.lookAt(from + d / 2, to) },
		Enum.EasingStyle.Linear
	)
end

local LIFT = V3(0, 0.3, 0)

-- Plays a chain on the drawn court. Returns false when the court changed hands meanwhile.
local function runChain(r: Throw, c: Spark.Court): boolean
	local mine = token
	used = true
	local chain = Spark.play(RULES, c.urns, r.urn, r.element)
	local start = os.clock()
	local count = 0
	tallyNum.TextColor3 = Theme.Porcelain
	for i, b in chain.breaks do
		task.delay(b.depth * BEAT + (i % 3) * 0.05, function()
			local pot = pots[b.urn]
			if token ~= mine or not pot then
				return
			end
			count += 1
			fillWall(count)
			if OneSpark.active then
				tally.Visible = watching == nil
				tallyNum.Text = tostring(count)
				Motion.pop(tally, 0.22 + count * 0.02)
			end
			if count == c.goal then
				-- The goal falls in the middle of the noise: it has to look and sound like one.
				tallyNum.TextColor3 = Theme.Gold
				wall.title.TextColor3 = Theme.GoldInk
				Motion.pop(wall.title, 0.5)
				Motion.pop(tally, 0.8)
				Sfx.play("bell")
			end
			pot.broken = true
			pot.tag.Enabled = false
			if pot.part then
				pot.part.Parent = nil
			end
			Mages.chips(pot.at + V3(0, 2, 0), 9, Art.element(pot.element), 30, 1.3, FLOOR)
			local def = byId[b.reaction]
			-- From outside only the urns are seen to break: the callouts belong to whoever is in the court.
			if OneSpark.active then
				FX.handle({
					t = "react",
					name = b.name,
					pos = pot.at + V3(0, 1, 0),
					color = def.color,
					r = b.reach * 0.85,
					kind = def.kind,
					tier = def.tier,
					urn = true,
					chain = b.depth,
					tune = true, -- each broken urn is the next note
				})
			end
			-- Gold threads run out to whatever this one is about to break.
			for _, n in chain.breaks do
				if n.from == b.urn then
					thread(pot.at + LIFT, pots[n.urn].at + LIFT, BEAT)
				end
			end
		end)
	end
	local tail = chain.breaks[#chain.breaks].depth * BEAT + 0.75
	task.wait(math.max(0, start + tail - os.clock()))
	return token == mine
end

-- A wait that a click or a key cuts short, for those who have seen enough of the ghost.
local skip = false
local function hold(seconds: number)
	local stop = os.clock() + seconds
	while not skip and os.clock() < stop do
		task.wait()
	end
end

-- The truth after a miss: the same court, whole again but pale, and the best throw there was.
local function runGhost(c: Spark.Court): boolean
	local mine = token
	phase = "ghost"
	skip = false
	dock.Visible = false
	-- First the miss itself: the goal that was not reached.
	wall.title.TextColor3 = Theme.Bad
	Motion.pop(wall.title, 0.4)
	hold(0.6)
	if token ~= mine then
		return false
	end
	threads:ClearAllChildren()
	tally.Visible = false
	wall.goal = 0
	wall.title.Text = `Best throw: {c.best.count}`
	wall.title.TextColor3 = Art.Pink
	fillWall(0)
	for _, p in pots do
		local part = p.part
		p.broken = false
		p.tag.Enabled = OneSpark.active
		if part then
			part.Transparency = 0.45
			part.CFrame = p.home
			part.Parent = folder
		end
	end
	-- The flask that starts it stands over its urn.
	local first = pots[c.best.urn]
	first.tag.Enabled = false
	flaskOver(first, c.best.element, 4.6) -- low, so in the back row it stays off the wall
	hold(0.55)
	local chain = Spark.play(RULES, c.urns, c.best.urn, c.best.element)
	local count, depth = 0, -1
	for _, b in chain.breaks do
		if b.depth > depth then
			if depth >= 0 then
				hold(GHOST_BEAT)
			end
			depth = b.depth
			Sfx.note(depth * 2, 0.3)
		end
		if token ~= mine then
			return false
		end
		count += 1
		fillWall(count, Art.Pink)
		local pot = pots[b.urn]
		if pot.part then
			Motion.tween(pot.part, 0.25, { Transparency = 0.8 })
		end
		for _, n in chain.breaks do
			if n.from == b.urn then
				thread(pot.at + LIFT, pots[n.urn].at + LIFT, GHOST_BEAT, Art.Pink)
			end
		end
	end
	hold(0.6)
	return token == mine
end

-- A small glowing ball on an arc from a mage to an urn.
local function fly(from: Vector3, urn: number, element: string)
	local p = pots[urn]
	if not p then
		return
	end
	local ball = solid(V3(1.1, 1.1, 1.1), CFrame.new(from), Art.element(element), true)
	ball.Shape = Enum.PartType.Ball
	local a, b = from + V3(0, 2.4, 0), p.at + V3(0, 2, 0)
	local t0 = os.clock()
	while os.clock() - t0 < 0.42 and ball.Parent do
		local k = (os.clock() - t0) / 0.42
		ball.CFrame = CFrame.new(a:Lerp(b, k) + V3(0, math.sin(k * math.pi) * 6, 0))
		RunService.RenderStepped:Wait()
	end
	ball:Destroy()
end

throw = function(slot: number)
	local remote, p, i = request, pots[selected], info
	local char = LocalPlayer.Character
	local root = if char then char.PrimaryPart else nil
	if not remote or not root or not i or phase ~= "aim" or not Spark.Openers[slot] then
		return
	end
	if not p or os.clock() < p.up then
		Sfx.play("dull")
		return
	end
	phase = "thrown"
	local element = Spark.Openers[slot]
	for _, ring in rings do
		ring.Parent = nil
	end
	flaskCool = os.clock() + 1.5
	local mine = token
	remote:FireServer("spark_throw", { urn = selected, slot = slot, court = i.court })
	-- The whole courtyard holds its breath while one thin tone flies.
	Sfx.duck(0.85, 0.5, 1.4)
	Sfx.play(element, { vol = 0.5, power = 0.4 })
	Sfx.play("spark")
	threads:ClearAllChildren() -- the first visit's flask over the urn
	fly(root.Position, selected, element)
	-- No answer (a rejected throw, a lost packet): hand the flask back.
	task.delay(2.5, function()
		if token == mine and phase == "thrown" then
			phase = "aim"
			local was = selected
			selected = 0
			choose(was, true)
		end
	end)
end

-- The server's answer to a throw.
local function onThrow(r: any)
	info = r.spark
	local c = board
	if not OneSpark.active or phase ~= "thrown" or not c or c.seed ~= r.seed or c.n ~= r.court then
		-- The answer came late or the player has walked out: no chain, only the new state.
		if phase == "aim" and not watching then
			if OneSpark.active and r.spark.over then
				showCard(r.newBest)
			else
				toAim(not OneSpark.active)
			end
		end
		return
	end
	-- Let the flask land first.
	task.wait(math.max(0, flaskCool - 1.5 + 0.42 - os.clock()))
	if not OneSpark.active or phase ~= "thrown" then
		return
	end
	token += 1
	phase = "chain"
	if not runChain(r, c) then
		return
	end
	if r.reached then
		Sfx.play("reward")
		showPay(r.paid)
		toAim()
	else
		Sfx.play("near")
		if runGhost(c) then
			showCard(r.newBest)
		end
	end
end

-- Watching a friend --------------------------------------------------------------------------------------

local tags: { [Player]: BillboardGui } = {}
local wanted, wantedAt, busy = "", 0, false

local function inYard(player: Player): BasePart?
	local char = player.Character
	local root = if char then char.PrimaryPart else nil
	return if root and root.Position.Y > -6 and Spark.inside(root.Position.X, root.Position.Z, 1.5) then root else nil
end

-- A friend's court number over their hat.
local function tagFriends()
	for _, other in Players:GetPlayers() do
		local run = other:GetAttribute("SparkRun")
		local root = if other ~= LocalPlayer and type(run) == "string" and OneSpark.active then inYard(other) else nil
		local g = tags[other]
		if not root then
			if g then
				g:Destroy()
				tags[other] = nil
			end
			continue
		end
		if not g or not g.Parent then
			g = Instance.new("BillboardGui")
			g.Name = "FriendCourt"
			g.Size = px(150, 46)
			g.StudsOffset = V3(0, 6.4, 0)
			g.AlwaysOnTop, g.LightInfluence, g.ResetOnSpawn = true, 0, false
			local plate = Theme.plate(g, "card", UDim2.fromScale(1, 1), nil, nil, 0.8)
			Theme.text(plate, {
				name = "Where",
				size = 22,
				font = Theme.Bold,
				box = UDim2.new(1, 0, 1, -4),
				align = CENTER,
			})
			g.Parent = LocalPlayer:FindFirstChildOfClass("PlayerGui")
			tags[other] = g
		end
		g.Adornee = root
		local label = g:FindFirstChild("Where", true)
		if label and label:IsA("TextLabel") then
			label.Text = `Court {string.match(run :: string, "%d+$") or "1"}`
		end
	end
	for other, g in tags do
		if not other.Parent then
			g:Destroy()
			tags[other] = nil
		end
	end
end

-- With nothing to throw (after a miss, or standing outside) the board shows whoever is still playing.
local function watch()
	local free = not OneSpark.active or (phase == "over" and os.clock() - overAt > 4)
	if not free or busy then
		return
	end
	local friend = watching
	if not friend or not friend.Parent or not friend:GetAttribute("SparkRun") or not inYard(friend) then
		friend = nil
		for _, other in Players:GetPlayers() do
			if other ~= LocalPlayer and other:GetAttribute("SparkRun") and inYard(other) then
				friend = other
				break
			end
		end
	end
	if not friend then
		if watching and not OneSpark.active then
			toAim() -- back to this player's own next court
		end
		watching = nil
		return
	end
	local run = friend:GetAttribute("SparkRun") :: string
	-- The number changes a moment before the throw that earned it is shown.
	if run ~= wanted then
		wanted, wantedAt = run, os.clock()
	end
	if watching == friend and os.clock() - wantedAt < 1 then
		return
	end
	local seed, n = string.match(run, "^(%d+):(%d+)$")
	local c = board
	if seed and n and (watching ~= friend or not c or `{c.seed}:{c.n}` ~= run) then
		local court = Spark.court(RULES, tonumber(seed) :: number, tonumber(n) :: number)
		setBoard(court)
		setWall(court, friend.DisplayName)
	end
	watching = friend
end

local function onWatch(r: any)
	local friend = watching
	if not friend or friend.UserId ~= r.from or busy then
		return
	end
	busy = true
	local c = Spark.court(RULES, r.seed, r.court)
	if not board or board.seed ~= c.seed or board.n ~= c.n then
		setBoard(c, true)
		setWall(c, friend.DisplayName)
	end
	local mine = token
	local root = inYard(friend)
	if root then
		fly(root.Position, r.urn, r.element)
	end
	if token == mine and watching == friend then
		runChain(r, c)
	end
	busy = false
end

function OneSpark.notify(r: any)
	if r.kind == "spark" then
		onThrow(r)
	elseif r.kind == "spark_watch" then
		onWatch(r)
	elseif r.kind == "spark_run" then
		info = r.spark
		if OneSpark.active and (phase == "wait" or phase == "aim" or phase == "over") then
			token += 1
			toAim()
		end
	end
end

-- Entering and leaving -----------------------------------------------------------------------------------

function OneSpark.leave()
	if request then
		request:FireServer("to_battle", {})
	end
end

-- The painted models finish loading behind the title. On a slow machine they can arrive after the court is
-- built, so anything still missing is made the moment it can be.
local function ensureRings()
	for slot, e in Spark.Openers do
		if not rings[slot] then
			local ring = Scenery.place("dashRing", CFrame.new(ORIGIN))
			if ring then
				-- Deep enough to stand out on the pale floor.
				ring.Color = if e == "Frost" then Color3.fromRGB(0, 150, 255) else Color3.fromRGB(255, 110, 20)
				ring.CastShadow = false
				ring.Parent = nil
				rings[slot] = ring
			end
		end
	end
end

local function bare(): boolean
	for _, p in pots do
		if not p.part and Scenery.template(`spark_{p.element}`) then
			return true
		end
	end
	return false
end

local function ensure()
	ensureRings()
	if phase == "aim" and not watching then
		if bare() then
			board = nil
		end
		toAim(true)
	end
end

local function setActive(on: boolean)
	OneSpark.active = on
	token += 1
	gui.Enabled = on
	OneSpark.onActive(on)
	phase = "aim"
	shift, shiftGoal = 0, 0
	pay.Visible = false
	local cam = Workspace.CurrentCamera
	if on then
		entered = os.clock()
		ensureRings()
		if info and info.over then
			-- The last run is done: nothing to throw at until the server has rolled a new one.
			phase = "wait"
			card.Visible, dock.Visible, tally.Visible = false, true, false
		else
			toAim()
		end
		if request then
			request:FireServer("spark_enter", {})
		end
		cam.CameraType = Enum.CameraType.Scriptable
		Motion.setFov(48, 0.6)
		Audio.heat(0.1)
		Audio.place("stone")
	else
		Audio.place("open")
		choose(0, true)
		toAim(true)
		GuiService.SelectedObject = nil
		cam.CameraType = Enum.CameraType.Custom
		Motion.setFov(70, 0.5)
	end
	for _, p in pots do
		p.tag.Enabled = on
	end
end

local function pick(screen: Vector2): number
	local cam = Workspace.CurrentCamera
	local ray = cam:ScreenPointToRay(screen.X, screen.Y)
	if ray.Direction.Y > -0.05 then
		return 0
	end
	local at = ray.Origin + ray.Direction * ((ray.Origin.Y - 2.4) / -ray.Direction.Y)
	local best, near = 0, 3.6
	for i, p in pots do
		local d = ((p.at - at) * V3(1, 0, 1)).Magnitude
		if d < near and not p.broken then
			best, near = i, d
		end
	end
	return best
end

-- Gamepad: step to the nearest urn in the pressed direction.
local function step(dir: Vector3)
	local from = pots[selected]
	if not from then
		return
	end
	local best, score = 0, math.huge
	for i, p in pots do
		local d = p.at - from.at
		local along = d:Dot(dir)
		if i ~= selected and along > 0.5 then
			local s = d.Magnitude + (d - dir * along).Magnitude * 1.5
			if s < score then
				best, score = i, s
			end
		end
	end
	if best > 0 then
		choose(best)
	end
end

local KEYS: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Q] = 1,
	[Enum.KeyCode.ButtonX] = 1,
	[Enum.KeyCode.ButtonR2] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.E] = 2,
	[Enum.KeyCode.ButtonY] = 2,
	[Enum.KeyCode.ButtonL2] = 2,
}
local DIRS: { [Enum.KeyCode]: Vector3 } = {
	[Enum.KeyCode.DPadLeft] = V3(-1, 0, 0),
	[Enum.KeyCode.DPadRight] = V3(1, 0, 0),
	[Enum.KeyCode.DPadUp] = V3(0, 0, -1),
	[Enum.KeyCode.DPadDown] = V3(0, 0, 1),
}

local function onInput(input: InputObject, processed: boolean)
	if not OneSpark.active then
		return
	end
	local kind = input.UserInputType
	local mouse = kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2
	if phase == "over" and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return) then
		again()
		return
	end
	if phase == "ghost" and (mouse or kind == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space) then
		skip = true
		return
	end
	if processed or phase ~= "aim" or os.clock() - entered < 0.5 then
		return
	end
	if mouse then
		local i = pick(Vector2.new(input.Position.X, input.Position.Y))
		if i > 0 then
			choose(i, true)
			throw(if kind == Enum.UserInputType.MouseButton1 then 1 else 2)
		end
	elseif kind == Enum.UserInputType.Touch then
		local i = pick(Vector2.new(input.Position.X, input.Position.Y))
		if i > 0 and (i == tapped or (lesson() and i == selected)) then
			throw(1)
		elseif i > 0 then
			tapped = i
			choose(i)
		end
	elseif KEYS[input.KeyCode] then
		throw(KEYS[input.KeyCode])
	elseif DIRS[input.KeyCode] then
		step(DIRS[input.KeyCode])
	end
end

local nextZoneCheck, nextWatch, nextNudge = 0, 0, 0
local function frame(dt: number)
	local t = os.clock()
	if t > nextWatch then
		nextWatch = t + 0.4
		tagFriends()
		watch()
	end
	if not OneSpark.active then
		if t < nextZoneCheck then
			return
		end
		nextZoneCheck = t + 0.1
	end
	local char = LocalPlayer.Character
	local root = if char then char.PrimaryPart else nil
	local at = if root then root.Position else nil
	local here = at ~= nil and at.Y > -6 and Spark.inside(at.X, at.Z, if OneSpark.active then 1.5 else -0.5)
	here = here and not OneSpark.blocked()
	if here ~= OneSpark.active and info then
		setActive(here)
	end
	if not OneSpark.active then
		blink.Enabled = false
		return
	end
	local cam = Workspace.CurrentCamera
	shift += (shiftGoal - shift) * math.min(1, dt * 5)
	local look = ORIGIN + V3(shift, 0, -1.4)
	local goal = CFrame.lookAt(look + V3(math.sin(t * 0.2) * 0.5, 35, 34), look)
	cam.CFrame = cam.CFrame:Lerp(goal, 1 - math.exp(-dt * (if t - entered < 1.2 then 5 else 14)))
	if phase == "aim" and UserInputService.MouseEnabled and t - entered > 0.6 then
		local i = pick(UserInputService:GetMouseLocation() - Vector2.new(0, GuiService:GetGuiInset().Y))
		if i > 0 and i ~= selected then
			choose(i)
		end
	end
	local p = pots[selected]
	for i, q in pots do
		local part = q.part
		if part and not q.broken and t > q.up and phase ~= "over" then
			local lift = if q == p and phase == "aim" then 0.35 + math.sin(t * 5) * 0.12 else 0
			local rise = part.CFrame.Y - q.home.Y
			part.CFrame = q.home + V3(0, rise + (lift - rise) * math.min(1, dt * 12), 0)
		end
		local size = if i == selected and phase == "aim" then 2.7 else 1.9
		local s = q.tag.Size.X.Scale + (size - q.tag.Size.X.Scale) * math.min(1, dt * 12)
		q.tag.Size = UDim2.fromScale(s, s)
	end
	local first = if lesson() and board then pots[board.best.urn] else nil
	blink.Enabled = first ~= nil and t > first.up
	if first then
		blink.Adornee = first.part
		local k = math.sin(t * 5) * 0.5 + 0.5
		blink.FillTransparency, blink.OutlineTransparency = 1 - k * 0.7, 1 - k
		-- The flasks ask to be used in the same rhythm.
		if t > nextNudge then
			nextNudge = t + math.pi * 2 / 5 * 2
			for _, v in vials do
				Motion.pop(v.button, 0.25)
			end
		end
	end
	-- Below 40 frames a second the spring in the cork would throw it off the flask for good.
	local calm = math.min(dt, 1 / 40)
	for _, f in floating do
		Flask.step(f, calm, 0, math.sin(t * 2.6) * 2)
	end
	for slot, v in vials do
		Flask.step(v.flask, calm, math.clamp((flaskCool - t) / 1.5, 0, 1), math.sin(t * 1.3 + slot) * 1.5)
	end
end

function OneSpark.setState(s: any)
	if type(s.spark) ~= "table" then
		return
	end
	-- During a throw the answer to that throw leads; the state only says the same thing sooner.
	if folder and phase == "wait" and not s.spark.over then
		info = s.spark
		toAim()
	elseif folder and phase == "aim" then
		local was = info
		info = s.spark
		local now = info :: Info
		if not was or was.seed ~= now.seed or was.court ~= now.court or was.runs ~= now.runs or was.top ~= now.top then
			ensure()
		end
	elseif not folder then
		info = s.spark
	end
end

function OneSpark.start(remote: RemoteEvent)
	request = remote
	folder = Instance.new("Folder")
	folder.Name = "OneSpark"
	folder.Parent = Workspace
	threads = Instance.new("Folder")
	threads.Name = "Threads"
	threads.Parent = folder
	blink = Instance.new("Highlight")
	blink.Name = "Blink"
	blink.FillColor, blink.OutlineColor = Color3.new(1, 1, 1), Theme.Gold
	blink.DepthMode = Enum.HighlightDepthMode.Occluded
	blink.Enabled = false
	blink.Parent = folder
	gui = Screen.layer("OneSpark", 12)
	gui.Enabled = false
	buildSign()
	buildWall()
	buildDock()
	buildTally()
	card = Theme.frame(gui, px(400, 324), UDim2.new(1, 460, 0.5, 40), Vector2.new(1, 0.5))
	card.Name = "Card"
	card.Visible = false
	Screen.autoScale(card, 0.6)
	ensureRings()
	task.spawn(function()
		for _ = 1, 40 do
			task.wait(1)
			if phase == "aim" and (bare() or not rings[1]) then
				ensure()
			end
		end
	end)
	UserInputService.InputBegan:Connect(onInput)
	RunService:BindToRenderStep("OneSpark", Enum.RenderPriority.Camera.Value + 1, frame)
	if info then
		ensure()
	end
end

return OneSpark
