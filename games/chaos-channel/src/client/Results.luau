--!strict
-- Curtain call in three beats: how you went out, how that ranks, and what is on next.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Booth = require(script.Parent.Booth)
local Burst = require(script.Parent.Live.Burst)
local Cast = require(script.Parent.Cast.Cast)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Kit.Icons)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local NextTime = require(script.Parent.NextTime)
local P = require(script.Parent.Palette)
local Replay = require(script.Parent.Replay)
local Reveal = require(script.Parent.Reveal)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Show = require(script.Parent.Set.Show)
local Sound = require(script.Parent.Sound)
local Stage = require(script.Parent.Kit.Stage)
local Title = require(script.Parent.Title)
local Ui = require(script.Parent.Ui)

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Record = require(Shared.Sim.Record)

local Results = {}
Results.prizes = {} :: { any } -- costumes won this show, waiting to be shown
Results.send = function(_: string, _: any?) end
Results.onClose = nil :: (() -> ())?
local new, label = Ui.new, Ui.label
local off, V2, V3, CF = UDim2.fromOffset, Vector2.new, Vector3.new, CFrame.new
local player = Players.LocalPlayer

local STAGE = V3(0, 3, -47)
local STEPS = {
	{ x = 0, h = 5, color = P.Mustard },
	{ x = -7.4, h = 3.7, color = P.Orange },
	{ x = 7.4, h = 2.8, color = P.Teal },
}
local gui: ScreenGui
local running = false
local steps: { Instance } = {}
local endNow: (() -> ())? = nil

local function ordinal(n: number): string
	return Record.ordinal(n)
end

local plinthTemplates: { [number]: MeshPart } = {}

-- Pre-build the three drum-shaped plinth meshes once (behind the loading screen) so wraps never stall.
function Results.prepare()
	if next(plinthTemplates) ~= nil then
		return
	end
	for i, s in STEPS do
		local b = Mesh.new()
		b:lathe(
			{
				V2(3.5, 0),
				V2(3.5, 0.5),
				V2(3.15, 0.7),
				V2(3.15, s.h - 0.7),
				V2(3.5, s.h - 0.5),
				V2(3.5, s.h - 0.1),
				V2(3.35, s.h),
				V2(0, s.h),
			},
			20,
			nil,
			{
				P.ChocolateDark,
				P.ChocolateDark,
				s.color,
				P.dark(s.color, 0.72),
				P.Cream,
				P.Cream,
				P.Cream,
				P.Cream,
			} :: any
		)
		local part = b:build({ name = "Plinth" .. i, smooth = 0 })
		if part then
			plinthTemplates[i] = part
		end
	end
end

-- three drum-shaped plinths with a number plate, cloned from cached templates
local function plinths(folder: Instance)
	Results.prepare()
	for i, s in STEPS do
		local part = plinthTemplates[i]
		if part then
			table.insert(steps, Mesh.place(part, CF(STAGE + V3(s.x, 0, 0)), folder))
		end
		local plate = Instance.new("Part")
		plate.Anchored, plate.CanCollide, plate.CanQuery, plate.CastShadow = true, false, false, false
		plate.Size = V3(2, 2, 0.1)
		plate.Transparency = 1
		plate.CFrame = CF(STAGE + V3(s.x, s.h * 0.5, 3.32)) * CFrame.Angles(0, math.pi, 0)
		plate.Parent = folder
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 60
		sg.LightInfluence = 0
		sg.Brightness = 1
		sg.Parent = plate
		label(sg, tostring(i), if i == 3 then 96 else 120, P.ChocolateDark, { font = Ui.Display })
	end
end

-- The truth: a snapshot of whoever got you, and by how much.
local function snapshot(parent: Frame, d: any)
	local e = d.exit
	if not e then
		return
	end
	local card: Frame = new("Frame", parent, {
		Name = "Exit",
		AnchorPoint = V2(1, 0),
		Position = UDim2.new(1, -8, 0, 0),
		Size = off(316, 372),
		BackgroundColor3 = P.Cream,
		Corner = 10,
		Stroke = { P.ChocolateDark, 4 },
		Rotation = 4,
	})
	local photo: Frame = new("Frame", card, {
		Position = off(12, 12),
		Size = off(292, 216),
		BackgroundColor3 = P.Tomato,
		ClipsDescendants = true,
	})
	for i, col in { P.Orange, P.Mustard, P.Light } do
		local r = 256 - i * 48
		new("Frame", photo, {
			AnchorPoint = V2(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = off(r, r),
			BackgroundColor3 = col,
			Corner = r / 2,
		})
	end
	if e.by then
		local slot: Frame =
			new("Frame", photo, { Size = UDim2.new(1, 0, 1, 10), BackgroundTransparency = 1, ZIndex = 3 })
		Booth.show(
			slot,
			Cast.look(e.outfit, e.mutation, Cast.seedOf(e.by)),
			{ dance = 2, zoom = 1.18, gear = true, yaw = 14 }
		)
	else
		local t: MeshPart? = Cast.templates.Hoop
		if t then
			local slot: Frame = new("Frame", photo, {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 3,
			})
			Stage.show(slot, t, { yaw = 0, pitch = 40, zoom = 1 })
		end
	end
	label(card, if e.by then `{e.by} got you` else "Out on your own", 31, P.ChocolateDark, {
		font = Ui.Display,
		pos = off(14, 236),
		size = off(288, 38),
		align = "left",
	})
	label(card, `with {e.how}`, 24, P.Chocolate, {
		font = Ui.Strong,
		pos = off(14, 272),
		size = off(288, 30),
		align = "left",
	})
	local truth = if e.outside
		then `{e.outside} studs outside the ring`
		elseif e.left then `They had {e.left} health left`
		else `{Ui.clock(e.at or 0)} into the show`
	label(card, truth, 22, P.TomatoDark, {
		font = Ui.Strong,
		pos = off(14, 308),
		size = off(288, 32),
		align = "left",
	})
	Motion.enter(card, 1.5, 3.4, 0.55)
	Sfx.play("knock")
	local r = d.rival
	if r and r.name == e.by then
		task.delay(0.6, function()
			if not card.Parent then
				return
			end
			local stamp: Frame = new("Frame", card, {
				Name = "Score",
				AnchorPoint = V2(0.5, 0.5),
				Position = off(158, 386),
				Size = off(250, 50),
				BackgroundColor3 = P.ChocolateDark,
				Corner = 8,
				Stroke = { P.Mustard, 4 },
				Rotation = -7,
				ZIndex = 8,
			})
			label(stamp, `You {r.you}, {r.name} {r.them}`, 27, P.Cream, { font = Ui.Strong, z = 9 })
			Motion.enter(stamp, 2, 5, 0.55)
			Sfx.play("bonk")
		end)
	end
end

local cancelled = false
local quiet = false -- the trailer takes over, so no wipe back to the lot
-- A prize takes its bow beside the trailers: the costume, the real odds, and one press to wear it.
local function prizeCard(parent: Frame, d: any, done: () -> ())
	local mutation = Ui.mutation(d.mutation)
	local color = if mutation then mutation.color else Ui.rarity(d.rarity)
	local grand = d.rarity == "Legendary" or d.rarity == "Epic" or mutation ~= nil
	local card: Frame = new("Frame", parent, {
		Name = "Prize",
		AnchorPoint = V2(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = off(476, 204),
		BackgroundColor3 = P.Cream,
		Corner = 16,
		Stroke = { P.ChocolateDark, 4 },
		ZIndex = 5,
	})
	local photo: Frame = new("Frame", card, {
		Position = off(12, 12),
		Size = off(160, 180),
		BackgroundColor3 = color:Lerp(P.ChocolateDark, 0.35),
		Corner = 10,
		ClipsDescendants = true,
	})
	new("Frame", photo, {
		AnchorPoint = V2(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = off(140, 140),
		BackgroundColor3 = color,
		Corner = 70,
	})
	local slot: Frame = new("Frame", photo, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
	Booth.show(slot, Cast.look(d.outfit, d.mutation, 4), { dance = 2, zoom = 1, yaw = 14 })
	label(card, string.upper(d.label), math.clamp(math.floor(370 / #d.label), 18, 34), P.ChocolateDark, {
		font = Ui.Display,
		pos = off(190, 14),
		size = off(274, 40),
		align = "left",
		z = 6,
	})
	local odds = if mutation then string.upper(mutation.name) else string.upper(d.rarity)
	label(card, `{odds}, 1 IN {Reveal.oneIn(d)}`, 23, P.TomatoDark, {
		font = Ui.Strong,
		pos = off(190, 54),
		size = off(274, 30),
		align = "left",
		z = 6,
	})
	local worn = false
	local wear: Ui.Button? = nil
	wear = Ui.button(card, {
		name = "WearPrize",
		text = "WEAR IT",
		icon = "tshirt",
		color = P.Teal,
		size = off(270, 96),
		pos = off(192, 94),
		px = 34,
		radius = 18,
		z = 6,
		on = function()
			if worn then
				return
			end
			worn = true
			Results.send("equip", { uid = d.uid })
			Sfx.play("reward")
			if wear then
				wear.set("WEARING")
				wear.enable(false)
			end
			task.delay(1, function()
				if card.Parent then
					Motion.spring(card, { Position = UDim2.new(1, 640, 0, -20) }, 2.4, 0.9)
					task.wait(0.4)
					done()
				end
			end)
		end,
	})
	Motion.enter(card, 0.5, 3.6, 0.5)
	Sfx.play("trunk")
	Sfx.play(if grand then "grand" else "ready")
	Sound.applause(if grand then 2.4 else 1.2, 0.9)
end

local function run(d: any, profile: any, nextLeft: () -> number)
	running = true
	cancelled, quiet = false, false
	Hud.hide("results", true)
	-- a contestant's own replay may still be rolling
	while Replay.rolling() do
		task.wait(0.1)
	end
	if Replay.ready() then
		task.wait(0.35)
		Replay.play()
	end
	local function called(): boolean
		if cancelled then
			Hud.hide("results", false)
			running = false
		end
		return cancelled
	end
	if called() then
		return
	end
	local won = d.placement == 1 and d.role ~= "director"
	Fx.wipe(
		if won then "YOU WON THE SHOW" else "THAT'S A WRAP",
		if d.primeTime then "Prime time pays double" else nil,
		if won then "trophy" else "computer-monitor",
		0.75
	)
	Sfx.play(if won then "fanfare" else "wrap")
	task.wait(0.55)
	if called() then
		return
	end
	Fx.hush(true)
	local compact = Screen.compact()
	local cam = Workspace.CurrentCamera :: Camera
	local folder = Instance.new("Folder")
	folder.Name = "CurtainCall"
	folder.Parent = Workspace
	table.clear(steps)
	plinths(folder)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 52
	Show.hostAt(V3(-16.5, Show.stageY + 6.4, -50))
	local t0 = os.clock()
	type Star = { p: Cast.Puppet, at: CFrame, born: number, k: number }
	local stars: { Star } = {}
	local tilt, tiltTo = 0, 0
	local view = RunService.RenderStepped:Connect(function(dt)
		local t = os.clock() - t0
		tilt += (tiltTo - tilt) * math.min(1, dt * 4)
		local eye = V3(math.sin(t * 0.22) * 4 - 1, 8.6, -17 - math.min(t, 6) * 0.55 + tilt * 7)
		cam.CFrame = CFrame.lookAt(eye, V3(0, 7.9 - tilt * 7.4, -47))
		local now = os.clock()
		for _, s in stars do
			local u = math.clamp((now - s.born) / 0.42, 0, 1)
			local drop = (1 - u) * (1 - u) * 14
			Cast.pose(
				s.p,
				s.at + V3(0, drop, 0),
				if u < 1 then Cast.panic(now, 16) else Cast.dance(now + s.k, if s.k == 1 then 3 else s.k)
			)
		end
	end)

	local root: Frame =
		new("Frame", gui, { Name = "Results", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local scale = math.min(if compact then 0.62 else Screen.scale(), Screen.viewport().X / 1520)
	local function board(anchor: Vector2, size: UDim2, pos: UDim2): Frame
		local f: Frame = new("Frame", root, {
			AnchorPoint = anchor,
			Position = pos,
			Size = size,
			BackgroundTransparency = 1,
		})
		local k = Instance.new("UIScale")
		k.Scale = scale
		k.Parent = f
		return f
	end
	local fit = board(V2(0.5, 1), off(1480, 560), UDim2.fromScale(0.5, 1))
	local corner = board(V2(1, 0), off(330, 390), UDim2.new(1, -44 * scale, 0, 96 * scale))

	-- the number, on a bar along the bottom
	local bar: Frame = new("Frame", fit, {
		Name = "Bar",
		Position = off(0, 640),
		Size = off(1480, 126),
		BackgroundColor3 = P.Cream,
		Corner = 18,
		Stroke = { P.ChocolateDark, 4 },
	})
	Ui.stripes(bar, Ui.Four, { Position = off(0, -28), Size = UDim2.new(1, 0, 0, 22), ZIndex = 0 })
	local place: Frame = new("Frame", bar, {
		Size = off(250, 126),
		BackgroundColor3 = if won then P.Mustard else P.Tomato,
		Corner = 18,
	})
	Ui.wash(place, 1, 0.85)
	local director = d.role == "director"
	local big = Ui.lettering(
		place,
		if director then "DIRECTED" elseif d.placement then string.upper(ordinal(d.placement)) else "WATCHED",
		if director or not d.placement then 44 else 80,
		{ size = UDim2.new(1, 0, 0, 82), pos = off(0, 8), z = 3 },
		{ P.ChocolateDark },
		5
	)
	label(
		place,
		if director
			then (if d.eventsFired == 1 then "1 disaster" else `{d.eventsFired or 0} disasters`)
			elseif d.placement then `{d.kills or 0} {if d.kills == 1 then "knockout" else "knockouts"}`
			else "from the seats",
		22,
		if won then P.ChocolateDark else P.Cream,
		{ font = Ui.Strong, pos = off(0, 88), size = UDim2.new(1, 0, 0, 30), z = 4 }
	)
	big.root.Visible = false

	-- what it means: your best, then the mark in front of you
	local marks = d.marks
	local x = 282
	if marks then
		label(
			bar,
			`Best: {ordinal(marks.bestPlace)}, {marks.bestKills} {if marks.bestKills == 1
				then "knockout"
				else "knockouts"}`,
			25,
			P.Chocolate,
			{ font = Ui.Strong, pos = off(x, 18), size = off(370, 32), align = "left" }
		)
		label(
			bar,
			marks.next,
			38,
			P.TomatoDark,
			{ font = Ui.Display, pos = off(x, 54), size = off(370, 48), align = "left" }
		)
		x = 668
	end
	-- the pay, small and itemised
	local pay = d.payout or {}
	local cells: { { any } } = {
		{ "circle-dollar-sign", pay.coins or 0, P.MustardDark },
		{ "star", pay.xp or 0, P.TealDark },
	}
	if (pay.tokens or 0) > 0 then
		table.insert(cells, { "frame-video-camera", pay.tokens, P.TomatoDark })
	end
	local counters: { { l: TextLabel, to: number } } = {}
	for i, c in cells do
		local cx = x + (i - 1) * 136
		Icons.make(bar, c[1] :: any, 30, c[3] :: any).Position = off(cx, 19)
		local l = label(bar, "0", 32, P.ChocolateDark, {
			font = Ui.Wide,
			pos = off(cx + 38, 12),
			size = off(96, 44),
			align = "left",
		})
		table.insert(counters, { l = l, to = c[2] :: any })
	end
	if #cells > 2 then
		local tokens = pay.tokens or 0
		label(bar, if tokens == 1 then "token" else "tokens", 22, P.Chocolate, {
			font = Ui.Strong,
			pos = off(x + 2 * 136 + 44 + #tostring(tokens) * 22, 16),
			size = off(90, 40),
			align = "left",
		})
	end
	label(bar, table.concat(pay.breakdown or {}, ",  "), 22, P.Chocolate, {
		font = Ui.Body,
		pos = off(x, 58),
		size = off(430, 58),
		align = "left",
		valign = "top",
		wrap = true,
	})
	label(
		bar,
		if profile and profile.nextUnlockLabel then profile.nextUnlockLabel else "Next prize trunk",
		22,
		P.ChocolateDark,
		{ font = Ui.Strong, pos = off(1112, 14), size = off(340, 30), align = "left" }
	)
	local m = Ui.meter(bar, { Position = off(1112, 50), Size = off(340, 26) }, P.Tomato, P.CreamDark)
	m.set(math.max(0, ((profile and profile.unlockProgress) or 0) - 0.25), true)
	label(
		bar,
		`Unlocks at level {(profile and profile.nextUnlockLevel) or "?"}`,
		23,
		P.Chocolate,
		{ font = Ui.Strong, pos = off(1112, 84), size = off(340, 28), align = "left" }
	)

	local over = false
	local con: RBXScriptConnection? = nil
	local function finish()
		if over then
			return
		end
		over = true
		endNow = nil
		if con then
			con:Disconnect()
		end
		if not quiet then
			Fx.wipe("BACK ON THE LOT", nil, "computer-monitor", 0.3)
			task.wait(0.45)
		end
		view:Disconnect()
		root:Destroy()
		folder:Destroy()
		for _, s in stars do
			s.p.model:Destroy()
		end
		Show.hostAt(nil)
		if not quiet then
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = 70
			Title.settle()
		end
		Fx.hush(false)
		Hud.hide("results", false)
		running = false
		local f = Results.onClose
		if f then
			f()
		end
	end
	endNow = finish
	if cancelled then
		finish()
		return
	end

	-- beat one: the podium, and your exit
	Show.talk(4, "happy")
	Sound.drumroll(1.7)
	local podium = d.podium or {}
	for _, i in { 3, 2, 1 } do
		local e = podium[i]
		if over then
			return
		end
		if e then
			local s = STEPS[i]
			local at = STAGE + V3(s.x, s.h, 0)
			local look = Cast.look(e.outfit, e.mutation, Cast.seedOf(e.name))
			local p = Cast.puppet(look, CF(at + V3(0, 20, 0)), Cast.panic(0, 16), folder)
			table.insert(
				stars,
				{ p = p, at = CF(at + V3(0, 3, 0)) * CFrame.Angles(0, math.pi, 0), born = os.clock(), k = i }
			)
			task.wait(0.34)
			if over then
				return
			end
			Burst.dust(at, 1.2, 8, P.Cream)
			Sfx.play("thump", { pitch = 0.8 + i * 0.12 })
			Motion.shake(0.25)
			-- name card on the step's front edge
			local b = Instance.new("BillboardGui")
			b.Name = "PodiumName"
			local short = string.gsub(e.name, "^Co%-Star ", "")
			b.Size = off((#short * 15 + 34) * scale, 42 * scale)
			b.StudsOffsetWorldSpace = V3(0, 2.6, 0)
			b.AlwaysOnTop = false
			b.LightInfluence = 0
			b.Parent = p.limbs.Head
			local mine = e.name == player.DisplayName or e.name == player.Name
			local card: Frame = new("Frame", b, {
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = if mine then P.Mustard else P.Cream,
				Corner = 8,
				Stroke = { P.ChocolateDark, 3 },
			})
			label(card, short, 22 * scale, P.ChocolateDark, { font = Ui.Strong })
			Motion.enter(card, 0.4, 4, 0.5)
			task.wait(0.1)
		end
	end
	Sfx.play("fanfare")
	Sound.applause(4, 1)
	Burst.confetti(STAGE + V3(-9, 9, 2), 34, 1.1)
	Burst.confetti(STAGE + V3(9, 9, 2), 34, 1.1)
	snapshot(corner, d)
	task.wait(if d.exit then 1.5 else 0.3)
	if over then
		return
	end

	-- beat two: the number
	Motion.spring(bar, { Position = off(0, 420) }, 2.8, 0.68)
	Sfx.play("whoosh")
	task.wait(0.3)
	if over then
		return
	end
	big.root.Visible = true
	Motion.enter(big.root, 0.2, 3.6, 0.4)
	Motion.shake(0.3)
	Sfx.play("bonk")
	for _, c in counters do
		Motion.count(c.l, 0, c.to, 0.6, Ui.commas)
	end
	m.set((profile and profile.unlockProgress) or 0)
	if marks and (marks.newPlace or marks.newKills) then
		task.wait(0.45)
		if over then
			return
		end
		local stamp: Frame = new("Frame", bar, {
			Name = "NewBest",
			AnchorPoint = V2(0.5, 0.5),
			Position = off(410, -22),
			Size = off(290, 62),
			BackgroundColor3 = P.Mustard,
			Corner = 10,
			Stroke = { P.ChocolateDark, 5 },
			Rotation = -5,
			ZIndex = 10,
		})
		label(
			stamp,
			if marks.newPlace then "NEW BEST PLACE" else "MOST KNOCKOUTS",
			31,
			P.ChocolateDark,
			{ font = Ui.Display, z = 11 }
		)
		Motion.enter(stamp, 2.2, 5, 0.5)
		Sfx.play("reward")
		Motion.shake(0.35)
		task.delay(2.6, function()
			if stamp.Parent then
				Motion.spring(stamp, { Position = off(410, 200) }, 3, 0.9)
			end
		end)
	end
	task.wait(1.5)
	if over then
		return
	end

	-- beat three: what is on next
	tiltTo = 1
	for _, c in corner:GetChildren() do
		if c:IsA("Frame") then
			Motion.spring(c, { Position = UDim2.new(1, 520, 0, -40) }, 2.4, 0.9)
		end
	end
	if compact then
		Motion.spring(bar, { Position = off(0, 640) }, 2.8, 0.9)
	end
	local low = if compact then 128 else 0
	local head = Ui.lettering(
		fit,
		"NEXT TIME ON...",
		62,
		{ size = off(620, 72), pos = off(4, 40 + low), align = "left", z = 3 },
		{ P.ChocolateDark, P.Tomato },
		5
	)
	Motion.enter(head.root, 0.4, 3.6, 0.5)
	local hold = new("Frame", fit, { Position = off(0, 118 + low), Size = off(1092, 260), BackgroundTransparency = 1 })
	local deck = NextTime.deck(hold, "big")
	local side: Frame = new("Frame", fit, {
		Name = "Roll",
		Position = off(1500, 118 + low),
		Size = off(358, 260),
		BackgroundTransparency = 1,
	})
	Motion.spring(side, { Position = off(1122, 118 + low) }, 2.8, 0.7)
	local rolled = false
	local go: Ui.Button? = nil
	local function roll()
		if not rolled and not over then
			rolled = true
			NextTime.roll()
			if go then
				go.set("ROLLING")
				go.enable(false)
			end
			Sfx.play("clunk")
		end
	end
	go = Ui.button(side, {
		name = "RollIt",
		text = "ROLL IT!",
		color = P.Tomato,
		size = off(358, 132),
		pos = off(0, 0),
		px = 62,
		radius = 24,
		sound = "clunk",
		on = roll,
	})
	local clock: Frame = new("Frame", side, {
		Name = "Clock",
		Position = off(24, 140),
		Size = off(310, 36),
		BackgroundColor3 = P.ChocolateDark,
		Corner = 18,
	})
	local need = label(clock, "", 23, P.Cream, { font = Ui.Strong })
	Ui.button(side, {
		name = "SkipResults",
		text = "Back to the lot",
		color = P.Teal,
		size = off(358, 66),
		pos = off(0, 184),
		px = 27,
		radius = 16,
		sound = "clunk",
		on = finish,
	})
	local r = d.rival
	if r then
		local tag: Frame = new("Frame", fit, {
			Name = "Booked",
			AnchorPoint = V2(1, 0),
			Position = off(1480, 48 + low),
			Size = off(500, 54),
			BackgroundColor3 = P.Mustard,
			Corner = 10,
			Stroke = { P.ChocolateDark, 4 },
			Rotation = 1,
		})
		label(tag, `{r.name} is booked. You {r.you}, {r.name} {r.them}`, 25, P.ChocolateDark, { font = Ui.Strong })
		Motion.enter(tag, 0.5, 4, 0.55)
	end
	local function nextPrize()
		local p = table.remove(Results.prizes, 1)
		if p and not over then
			prizeCard(corner, p, nextPrize)
		end
	end
	task.delay(0.7, nextPrize)
	con = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			roll()
		end
		for i, key in { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three } do
			if input.KeyCode == key then
				deck.pick(i)
			end
		end
	end)
	while not over do
		local n = Hud.match().next
		deck.set(n)
		local left = math.ceil(nextLeft())
		if Hud.match().phase == "results" then
			left += Config.Match.IntermissionSeconds
		end
		if n then
			need.Text = if rolled and n.need <= 1
				then "On air in a moment"
				elseif n.need > 1 then `{n.rolled} of {n.need} ready, or {left} s`
				else `Starts by itself in {left} s`
		end
		if Hud.match().phase == "live" or cancelled then
			finish()
			break
		end
		task.wait(0.1)
	end
end

local latest: any = nil
function Results.updateProfile(p: any)
	latest = p
end
function Results.isOpen(): boolean
	return running
end
function Results.show(d: any, nextLeft: () -> number)
	if running then
		return
	end
	task.spawn(run, d, latest, nextLeft)
end
function Results.close(silent: boolean?)
	cancelled = true
	quiet = silent == true
	local f = endNow
	if f then
		task.spawn(f)
	end
end
function Results.init()
	gui = Screen.layer("Results", 24, true)
end

return Results
