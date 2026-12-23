--!strict
-- One Spark, client side: the daily courtyard. Walk in and the camera lifts over the board; pick an urn,
-- throw one flask, watch the chain run by the same rules as every fight, then read an honest slate.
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
local URN_SCALE = 0.76
local RULES = ReactionData.Reactions :: any

local OneSpark = {}
OneSpark.active = false
OneSpark.onActive = function(_on: boolean) end
OneSpark.blocked = function(): boolean
	return false
end

type Pot = { part: MeshPart?, home: CFrame, at: Vector3, element: string, tag: BillboardGui, broken: boolean }
type Reaction = { id: string, name: string, color: { number }, kind: string, tier: number, radius: number }

local request: RemoteEvent? = nil
local info: any = nil -- State.spark
local court: Spark.Court? = nil
local builtDay, wallKey = -1, ""
local pots: { Pot } = {}
local folder: Folder
local threads: Folder
local gui: ScreenGui
local phase = "aim" -- aim | thrown | chain | slate
local selected = 0
local shift, shiftGoal = 0, 0
local entered = 0
local token = 0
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

local function clearPots()
	for _, p in pots do
		if p.part then
			p.part:Destroy()
		end
		local peg = p.tag.Adornee
		if peg then
			peg:Destroy()
		end
	end
	table.clear(pots)
end

local function buildPots(c: Spark.Court)
	clearPots()
	for i, u in c.urns do
		local at = ORIGIN + V3(u.x, FLOOR, u.z)
		local home = CFrame.new(at) * CFrame.Angles(0, i * 1.7, 0)
		local part = Scenery.place(`spark_{u.element}`, home, URN_SCALE)
		if part then
			part.Parent = folder
			home = part.CFrame
		end
		pots[i] = {
			part = part,
			home = home,
			at = at,
			element = u.element,
			tag = discTag(at + V3(0, 5, 0), u.element),
			broken = false,
		}
	end
end

-- Every urn back on its tile, rising one after another.
local function resetPots(quick: boolean?)
	threads:ClearAllChildren()
	for i, p in pots do
		local part = p.part
		if part then
			local was = p.broken
			p.broken = false
			part.Parent = folder
			if was and not quick then
				part.CFrame = p.home * CFrame.new(0, -4.4, 0)
				task.delay(i * 0.03, function()
					Motion.tween(part, 0.45, { CFrame = p.home }, Enum.EasingStyle.Back)
				end)
			else
				part.CFrame = p.home
			end
		end
		p.broken = false
		p.tag.Enabled = OneSpark.active
	end
end

-- Yesterday's court, painted on the back wall with its best opening ringed.
local function buildWall()
	local old = folder:FindFirstChild("Yesterday")
	if not info then
		return
	end
	local y = info.yesterday
	local key = `{info.day}:{if y then y.best else -1}`
	if key == wallKey and old then
		return
	end
	wallKey = key
	if old then
		old:Destroy()
	end
	local c = Spark.court(RULES, info.day - 1)
	local face = Instance.new("Part")
	face.Name = "Yesterday"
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
	local W, H = 41 * 32, 7.4 * 32
	local cell = 30
	local bw, bh = cell * Spark.Cols, cell * Spark.Rows
	local board = Instance.new("ImageLabel")
	board.Name = "Board"
	board.BackgroundTransparency = 0
	board.BackgroundColor3 = Theme.Cobalt
	board.BorderSizePixel = 0
	board.Size = px(bw, bh)
	board.Position = px(40, (H - bh) / 2)
	board.Parent = s
	task.spawn(function()
		local light, dark, cobalt, ink, pink =
			Color3.fromRGB(206, 226, 232), Theme.Porcelain, Theme.Cobalt, Theme.Ink, Art.Pink
		local dots: { { x: number, y: number, r: number, stroke: number, fill: Color3, rim: Color3 } } = {}
		for i, u in c.urns do
			local top = i == c.best.urn
			table.insert(dots, {
				x = (u.x / Spark.Tile + (Spark.Cols - 1) / 2 + 0.5) * cell,
				y = (u.z / Spark.Tile + (Spark.Rows - 1) / 2 + 0.5) * cell,
				r = if top then 20 else 12,
				stroke = if top then 6 else 2,
				fill = Art.element(u.element),
				rim = if top then pink else ink,
			})
		end
		local img = Paint.image(bw, bh, function(pxX, pxY)
			local ci, cj = pxX // cell, pxY // cell
			local lx, ly = pxX - ci * cell, pxY - cj * cell
			local col = if lx < 1
					or ly < 1
					or lx >= cell - 1
					or ly >= cell - 1
				then cobalt
				elseif (ci + cj) % 2 == 0 then light
				else dark
			for _, d in dots do
				local dist = math.sqrt((pxX - d.x) ^ 2 + (pxY - d.y) ^ 2)
				if dist <= d.r + d.stroke then
					col = if dist <= d.r then d.fill else d.rim
				end
			end
			return col.R, col.G, col.B, 1
		end)
		if img and board.Parent then
			board.ImageContent = img
		end
	end)
	local left = cell * Spark.Cols + 90
	Theme.text(s, {
		text = if y then `Yesterday: {y.best} of {Spark.Urns}` else "Yesterday's court",
		size = 78,
		font = Theme.Display,
		color = Theme.Cobalt,
		box = px(W - left - 30, 90),
		pos = px(left, 30),
	})
	local glyph = Theme.glyph(s, c.best.element, 64, px(left, 134))
	glyph.Name = "Opener"
	Theme.text(s, {
		text = if y and y.best >= c.best.count
			then `Nobody could beat it: {c.best.count} was the best`
			else `on the ringed urn broke {c.best.count}, the best there was`,
		size = 40,
		font = Theme.Bold,
		color = Theme.Ink,
		box = px(W - left - 110, 60),
		pos = px(left + 78, 136),
	})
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
			size = 92,
			font = Theme.Display,
			color = Theme.Porcelain,
			box = UDim2.fromScale(1, 1),
			align = CENTER,
		})
	end
end

-- Interface ----------------------------------------------------------------------------------------------

local head: Frame
local pips: { Frame } = {}
local dock: Frame
local vials: { { flask: any, button: GuiButton, name: TextLabel, note: TextLabel, ring: MeshPart? } } = {}
local tally: Frame
local tallyNum: TextLabel
local slate: Frame
local rings: { MeshPart } = {}
local flaskCool = 0
local throw: (number) -> ()

local function buildHead()
	head = Theme.frame(gui, px(468, 146), UDim2.new(1, -18, 0, 16), Vector2.new(1, 0))
	Screen.autoScale(head, 0.6)
	local p = Theme.plate(head, "panel", UDim2.fromScale(1, 1), nil, nil, 0.7)
	Theme.text(p, {
		text = "One Spark",
		size = 42,
		font = Theme.Display,
		color = Theme.Cobalt,
		box = px(260, 48),
		pos = px(40, 22),
	})
	Theme.text(p, {
		text = "One throw. Break as many urns as you can.",
		size = 22,
		box = px(420, 30),
		pos = px(40, 82),
	})
	for i = 1, Spark.Tries do
		local d = Theme.frame(p, px(32, 32), px(290 + i * 34, 30))
		local flame = Theme.glyph(d, "Fire", 32, UDim2.fromScale(0.5, 0.5), nil, MID)
		flame.Name = "Pip"
		pips[i] = d
	end
	local out = Theme.frame(gui, px(176, 58), px(16, 64))
	out.Name = "Out"
	Screen.autoScale(out, 0.8)
	Theme.button(out, {
		label = "To the isles",
		name = "LeaveSpark",
		style = "card",
		size = px(176, 58),
		text = 20,
	}, function()
		OneSpark.leave()
	end)
end

local function setPips()
	local used = if info then info.tries else 0
	for i, d in pips do
		local g = d:FindFirstChild("Pip") :: ImageLabel
		local spent = i <= used
		g.ImageTransparency = if spent then 0.75 else 0
	end
end

local function buildDock()
	dock = Theme.frame(gui, px(760, 176), UDim2.new(0.5, 0, 1, -10), Vector2.new(0.5, 1))
	Screen.autoScale(dock, 0.66)
	for slot, element in Spark.Openers do
		local side = if slot == 1 then -1 else 1
		local b = Theme.press(
			dock,
			"card",
			px(340, 128),
			UDim2.new(0.5, side * 176, 1, 0),
			Vector2.new(0.5, 1),
			function()
				throw(slot)
			end
		)
		b.Name = `Throw{slot}`
		local seat = Theme.frame(b, px(100, 150), px(10, -34))
		local f = Flask.new(seat, slot, 96)
		Flask.setElement(f, element)
		local name = Theme.text(b, {
			text = element,
			size = 30,
			font = Theme.Display,
			color = Theme.elementInk(element),
			box = px(212, 36),
			pos = px(118, 20),
		})
		local note = Theme.text(b, { size = 20, font = Theme.Bold, box = px(212, 26), pos = px(118, 60) })
		if UserInputService.MouseEnabled then
			Theme.keycap(b, if slot == 1 then "LMB" else "RMB", UDim2.new(1, -14, 0, -12), Vector2.new(1, 0))
		end
		vials[slot] = { flask = f, button = b, name = name, note = note }
	end
end

local function buildTally()
	tally = Theme.frame(gui, px(260, 230), UDim2.new(0, 24, 0.34, 0))
	tally.Visible = false
	Screen.autoScale(tally, 0.6)
	tallyNum = Theme.text(tally, {
		size = 168,
		font = Theme.Display,
		color = Theme.Porcelain,
		box = px(260, 170),
		align = CENTER,
	})
	local note = Theme.text(tally, {
		text = "urns",
		size = 36,
		font = Theme.Display,
		color = Theme.Porcelain,
		box = px(260, 44),
		pos = px(0, 164),
		align = CENTER,
	})
	for _, l in { tallyNum, note } do
		local st = Instance.new("UIStroke")
		st.Thickness = if l == note then 4 else 7
		st.Color = Theme.Cobalt
		st.Parent = l
	end
end

local function firstBreak(slot: number): Spark.Break?
	local c = court
	if not c or selected == 0 then
		return nil
	end
	return Spark.play(RULES, c.urns, selected, Spark.Openers[slot]).breaks[1]
end

local function tiles(reach: number): string
	local n = math.floor(reach / Spark.Tile * 2 + 0.5) / 2
	return if n == 1 then "1 tile" elseif n % 1 == 0 then `{n} tiles` else string.format("%.1f tiles", n)
end

local function choose(i: number, quiet: boolean?)
	if i == selected and i ~= 0 then
		return
	end
	selected = i
	local p = pots[i]
	for slot, v in vials do
		local ring = rings[slot]
		local b = if p then firstBreak(slot) else nil
		if b and p then
			v.name.Text = b.name
			v.name.TextSize = if #b.name > 12 then 24 else 30
			v.note.Text = `Reaches {tiles(b.reach)}`
			if ring then
				ring.Size = V3(b.reach * 2.02, ring.Size.Y, b.reach * 2.02)
				ring.CFrame = CFrame.new(p.at + V3(0, 0.12 + slot * 0.03, 0))
			end
		else
			v.name.Text = Spark.Openers[slot]
			v.note.Text = "Pick an urn"
		end
		if ring then
			ring.Parent = if b and phase == "aim" then folder else nil
		end
	end
	if p and not quiet then
		Sfx.play("tick", { vol = 0.35 } :: any)
	end
end

-- The slate ----------------------------------------------------------------------------------------------

local function line(parent: Instance, text: string, size: number, y: number, font: Font?, color: Color3?): TextLabel
	return Theme.text(parent, {
		text = text,
		size = size,
		font = font,
		color = color,
		box = UDim2.new(1, -88, 0, size + 10),
		pos = px(44, y),
		wrap = true,
	})
end

local function again()
	if phase ~= "slate" then
		return
	end
	token += 1
	phase = "aim"
	shiftGoal = 0
	slate:ClearAllChildren()
	slate.Visible = false
	tally.Visible = false
	dock.Visible = true
	resetPots()
	setPips()
	local was = selected
	selected = 0
	choose(was, true)
end

local function showSlate(r: any, run: Spark.Run)
	local c = court :: Spark.Court
	phase = "slate"
	shiftGoal = 9
	dock.Visible = false
	slate:ClearAllChildren()
	slate.Visible = true
	local compact = Screen.compact()
	Screen.autoScale(slate, 0.62)
	local p = Theme.plate(slate, "panel", UDim2.fromScale(1, 1))
	slate.Position = UDim2.new(1, 520, 0.5, if compact then 0 else 70)
	Motion.spring(slate, { Position = UDim2.new(1, -18, 0.5, if compact then 0 else 70) }, 3, 0.8)
	Sfx.play("page")

	local beaten = Spark.beaten(c, r.count)
	line(
		p,
		if not r.counted
			then "Free play"
			elseif r.solved then "The best spark there is"
			elseif r.newBest then "Your best today"
			else `Try {r.tries} of {Spark.Tries}`,
		24,
		34,
		Theme.Bold,
		if r.solved or r.newBest then Theme.GoldInk else Theme.Soft
	).Position =
		px(82, 34)
	local num = line(p, "0", 118, 54, Theme.Display, Theme.Cobalt)
	local w = Theme.measure(tostring(r.count), 118, Theme.Display).X
	Motion.count(num, 0, r.count, 0.5)
	line(p, `of {Spark.Urns} urns`, 32, 120, Theme.Display).Position = px(60 + w, 120)

	-- Every opening there is, weakest first, as a little row of tiles: beaten, yours, better.
	local row = Theme.frame(p, px(380, 92), px(44, 190))
	local tw = 380 / #c.openings
	for i, o in c.openings do
		local mine = o.urn == r.urn and o.element == r.element
		local h = 10 + o.count / Spark.Urns * 78
		local t = Theme.frame(row, px(tw - 3, 0), UDim2.new(0, (i - 1) * tw, 1, 0), Vector2.new(0, 1))
		t.BackgroundTransparency = 0
		t.BackgroundColor3 = if mine
			then Theme.Gold
			elseif o.count < r.count then Theme.Cobalt
			else Color3.fromRGB(196, 206, 220)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 4)
		corner.Parent = t
		if mine then
			local st = Instance.new("UIStroke")
			st.Color, st.Thickness = Theme.GoldInk, 2
			st.Parent = t
			t.ZIndex = 2
		end
		task.delay(0.25 + i * 0.018, function()
			Motion.spring(t, { Size = px(tw - 3, h) }, 5, 0.6)
		end)
	end
	line(p, `Beat {beaten} of {#c.openings} openings`, 26, 286, Theme.Bold)
	line(
		p,
		if r.solved then `{c.best.count} is as far as this court goes.` else `Best possible today: {c.best.count}`,
		24,
		318
	)
	local go = { size = px(384, 72), pos = px(42, 408), text = 26 }
	if r.triesLeft > 0 then
		if r.best > r.count then
			line(p, `Your best so far: {r.best}`, 22, 348)
		end
		local b = Theme.button(p, {
			label = `Throw again ({r.triesLeft} left)`,
			name = "SparkAgain",
			style = "gold",
			size = go.size,
			pos = go.pos,
			text = go.text,
		}, again)
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = b
		end
	else
		local id = Spark.workhorse(run)
		local best = if id then byId[id] else nil
		line(p, if best then `{best.name} did the work. Take it to the isles.` else "Take it to the isles.", 22, 348)
		local b = Theme.button(p, {
			label = "To the isles",
			name = "SparkIsles",
			style = "gold",
			size = px(222, 72),
			pos = go.pos,
			text = go.text,
		}, function()
			OneSpark.leave()
		end)
		Theme.button(p, {
			label = "Practise",
			name = "SparkAgain",
			style = "card",
			size = px(150, 72),
			pos = px(276, 408),
			text = 22,
		}, again)
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = b
		end
	end
end

-- The throw ----------------------------------------------------------------------------------------------

local function thread(from: Vector3, to: Vector3, time: number)
	local d = to - from
	local p = solid(V3(0.42, 0.12, 0.1), CFrame.lookAt(from, to), THREAD)
	Motion.tween(
		p,
		time,
		{ Size = V3(0.42, 0.12, d.Magnitude), CFrame = CFrame.lookAt(from + d / 2, to) },
		Enum.EasingStyle.Linear
	)
end

-- The urn that stood just out of reach: a mended crack, a dashed line and the true distance.
local function markNear(run: Spark.Run): boolean
	local near = run.near
	local text = if near then Spark.shortText(near.short) else nil
	if not near or not text then
		return false
	end
	local a, b = pots[near.from], pots[near.urn]
	if not a or not b then
		return false
	end
	local from, to = a.at + V3(0, 0.3, 0), b.at + V3(0, 0.3, 0)
	local d = (to - from).Unit
	local reach = (to - from).Magnitude - near.short
	thread(from, from + d * reach, 0.25)
	local n = math.max(1, math.floor(near.short / 0.9))
	for k = 0, n - 1 do
		local at = from + d * (reach + (k + 0.6) / n * near.short)
		solid(V3(0.24, 0.12, 0.42), CFrame.lookAt(at, at + d), Art.Pink, true)
	end
	-- Kintsugi: a jagged gold seam down the side that faces the camera.
	local p = b.at + V3(-0.35, 3.1, 1.12)
	for _, step in { V3(0.5, -0.5, 0.18), V3(-0.4, -0.55, 0.06), V3(0.55, -0.6, -0.04), V3(-0.3, -0.5, -0.12) } do
		local q = p + step
		solid(V3(0.13, 0.13, step.Magnitude + 0.08), CFrame.lookAt((p + q) / 2, q), Theme.Gold, true)
		p = q
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Near"
	g.Size = px(280, 64)
	g.AlwaysOnTop, g.LightInfluence = false, 0
	local peg = anchor(b.at + V3(0, 5.4, 0))
	peg.Parent = threads
	pin(g, peg)
	local k = Theme.frame(g, UDim2.fromScale(1, 1))
	local plate = Theme.plate(k, "gold", UDim2.fromScale(1, 1), nil, nil, 0.7)
	Theme.text(plate, {
		text = text,
		size = if Screen.compact() then 18 else 26,
		font = Theme.Bold,
		box = UDim2.new(1, 0, 1, -4),
		align = CENTER,
	})
	Motion.enter(k)
	Sfx.play("near")
	return true
end

local function runChain(r: any)
	local c = court
	if not c then
		return
	end
	token += 1
	local mine = token
	phase = "chain"
	local run = Spark.play(RULES, c.urns, r.urn, r.element)
	local start = os.clock()
	local count = 0
	for i, b in run.breaks do
		local at = (b.depth - (run.breaks[1] :: Spark.Break).depth) * BEAT + (i % 3) * 0.05
		task.delay(at, function()
			local pot = pots[b.urn]
			if token ~= mine or not pot then
				return
			end
			count += 1
			tally.Visible = true
			tallyNum.Text = tostring(count)
			Motion.pop(tally, 0.22 + count * 0.02)
			pot.broken = true
			pot.tag.Enabled = false
			if pot.part then
				pot.part.Parent = nil
			end
			Mages.chips(pot.at + V3(0, 2, 0), 9, Art.element(pot.element), 30, 1.3, FLOOR)
			local def = byId[b.reaction]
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
			-- Gold threads run out to whatever this one is about to break.
			for _, n in run.breaks do
				if n.from == b.urn then
					thread(pot.at + V3(0, 0.3, 0), pots[n.urn].at + V3(0, 0.3, 0), BEAT)
				end
			end
		end)
	end
	local last = run.breaks[#run.breaks]
	local tail = if last then (last.depth - run.breaks[1].depth) * BEAT + 0.75 else 0.2
	task.wait(math.max(0, start + tail - os.clock()))
	if token ~= mine or not OneSpark.active then
		return
	end
	if r.solved then
		Sfx.play("victory")
	end
	local close = markNear(run)
	task.wait(if close then 1.3 else 0.4)
	if token == mine and OneSpark.active then
		showSlate(r, run)
	end
end

throw = function(slot: number)
	local remote, p = request, pots[selected]
	local char = LocalPlayer.Character
	local root = if char then char.PrimaryPart else nil
	if not remote or not root or phase ~= "aim" or not Spark.Openers[slot] then
		return
	end
	if not p then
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
	remote:FireServer("spark_throw", { urn = selected, slot = slot })
	-- The whole courtyard holds its breath while one thin tone flies.
	Sfx.duck(0.85, 0.5, 1.4)
	Sfx.play(element, { vol = 0.5, power = 0.4 })
	Sfx.play("spark")
	-- The flask itself flies: a small glowing ball on an arc.
	local ball = solid(V3(1.1, 1.1, 1.1), root.CFrame, Art.element(element), true)
	ball.Shape = Enum.PartType.Ball
	local a, b = root.Position + V3(0, 2.4, 0), p.at + V3(0, 2, 0)
	local t0 = os.clock()
	while os.clock() - t0 < 0.42 and ball.Parent do
		local k = (os.clock() - t0) / 0.42
		ball.CFrame = CFrame.new(a:Lerp(b, k) + V3(0, math.sin(k * math.pi) * 6, 0))
		RunService.RenderStepped:Wait()
	end
	ball:Destroy()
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

function OneSpark.notify(r: any)
	if info then
		info.tries, info.best = r.tries, r.best
	end
	if not OneSpark.active then
		return
	end
	-- Let the flask land first.
	task.delay(math.max(0, flaskCool - 1.5 + 0.42 - os.clock()), function()
		if OneSpark.active and phase == "thrown" then
			setPips()
			runChain(r)
		end
	end)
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
				ring.Color = Art.element(e)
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
	if not info then
		return
	end
	ensureRings()
	if info.day ~= builtDay or (phase ~= "thrown" and bare()) then
		builtDay = info.day
		court = Spark.court(RULES, info.day)
		buildPots(court :: Spark.Court)
		selected = 0
	end
	buildWall()
end

local function setActive(on: boolean)
	OneSpark.active = on
	token += 1
	gui.Enabled = on
	OneSpark.onActive(on)
	phase = "aim"
	shift, shiftGoal = 0, 0
	slate.Visible = false
	tally.Visible = false
	dock.Visible = true
	for _, p in pots do
		p.tag.Enabled = on
	end
	local cam = Workspace.CurrentCamera
	if on then
		entered = os.clock()
		ensure()
		resetPots(true)
		setPips()
		selected = 0
		-- Start on the urn nearest the middle, so there is something to throw at straight away.
		local best, near = 1, math.huge
		for i, p in pots do
			local d = (p.at - ORIGIN).Magnitude
			if d < near then
				best, near = i, d
			end
		end
		choose(best, true)
		cam.CameraType = Enum.CameraType.Scriptable
		Motion.setFov(48, 0.6)
		Audio.heat(0.1)
		Audio.place("stone")
	else
		Audio.place("open")
		choose(0, true)
		resetPots(true)
		GuiService.SelectedObject = nil
		cam.CameraType = Enum.CameraType.Custom
		Motion.setFov(70, 0.5)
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
	if phase == "slate" and (input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.Return) then
		again()
		return
	end
	if processed or phase ~= "aim" or os.clock() - entered < 0.5 then
		return
	end
	local kind = input.UserInputType
	if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2 then
		local i = pick(Vector2.new(input.Position.X, input.Position.Y))
		if i > 0 then
			choose(i, true)
			throw(if kind == Enum.UserInputType.MouseButton1 then 1 else 2)
		end
	elseif kind == Enum.UserInputType.Touch then
		local i = pick(Vector2.new(input.Position.X, input.Position.Y))
		if i > 0 then
			choose(i)
		end
	elseif KEYS[input.KeyCode] then
		throw(KEYS[input.KeyCode])
	elseif DIRS[input.KeyCode] then
		step(DIRS[input.KeyCode])
	end
end

local nextZoneCheck = 0
local function frame(dt: number)
	if not OneSpark.active then
		local now = os.clock()
		if now < nextZoneCheck then
			return
		end
		nextZoneCheck = now + 0.1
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
		return
	end
	local cam = Workspace.CurrentCamera
	shift += (shiftGoal - shift) * math.min(1, dt * 5)
	local t = os.clock()
	local look = ORIGIN + V3(shift, 0, -1.4)
	local goal = CFrame.lookAt(look + V3(math.sin(t * 0.2) * 0.5, 35, 34), look)
	cam.CFrame = cam.CFrame:Lerp(goal, 1 - math.exp(-dt * (if t - entered < 1.2 then 5 else 14)))
	if phase == "aim" and UserInputService.MouseEnabled and t - entered > 0.6 then
		local m = UserInputService:GetMouseLocation()
		local i = pick(m - GuiService.TopbarInset.Min * 0 - Vector2.new(0, GuiService:GetGuiInset().Y))
		if i > 0 and i ~= selected then
			choose(i)
		end
	end
	local p = pots[selected]
	for i, q in pots do
		local part = q.part
		if part and not q.broken and phase ~= "slate" then
			local lift = if q == p and phase == "aim" then 0.35 + math.sin(t * 5) * 0.12 else 0
			local rise = part.CFrame.Y - q.home.Y
			if math.abs(rise) < 1 then
				part.CFrame = q.home + V3(0, rise + (lift - rise) * math.min(1, dt * 12), 0)
			end
		end
		local size = if i == selected and phase == "aim" then 2.7 else 1.9
		local s = q.tag.Size.X.Scale + (size - q.tag.Size.X.Scale) * math.min(1, dt * 12)
		q.tag.Size = UDim2.fromScale(s, s)
	end
	for slot, v in vials do
		Flask.step(v.flask, dt, math.clamp((flaskCool - t) / 1.5, 0, 1), math.sin(t * 1.3 + slot) * 1.5)
	end
end

function OneSpark.setState(s: any)
	if type(s.spark) == "table" then
		local newDay = info ~= nil and info.day ~= s.spark.day
		info = s.spark
		if folder and (phase == "aim" or newDay) then
			ensure()
			setPips()
			if newDay and OneSpark.active then
				setActive(true)
			end
		end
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
	gui = Screen.layer("OneSpark", 12)
	gui.Enabled = false
	buildSign()
	buildHead()
	buildDock()
	buildTally()
	slate = Theme.frame(gui, px(468, 516), UDim2.new(1, 520, 0.5, 30), Vector2.new(1, 0.5))
	slate.Name = "Slate"
	slate.Visible = false
	ensureRings()
	task.spawn(function()
		for _ = 1, 40 do
			task.wait(1)
			if bare() or not rings[1] then
				ensure()
				if OneSpark.active and pots[1] then
					choose(math.max(1, selected), true)
				end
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
