--!strict
-- Curtain call: the show cuts to the main stage, the podium fills from third to first, and the
-- player's placement, pay and next unlock roll up along the lower third.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Burst = require(script.Parent.Live.Burst)
local Cast = require(script.Parent.Cast.Cast)
local Fx = require(script.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Kit.Icons)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Replay = require(script.Parent.Replay)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Show = require(script.Parent.Set.Show)
local Sound = require(script.Parent.Sound)
local Title = require(script.Parent.Title)
local Ui = require(script.Parent.Ui)

local Results = {}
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

local ORD = { "1ST", "2ND", "3RD" }
local function ordinal(n: number): string
	return ORD[n] or `{n}TH`
end

-- three drum-shaped plinths with a number plate, built once
local function plinths(folder: Instance)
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

local cancelled = false
local function run(d: any, profile: any, nextLeft: () -> number)
	running = true
	cancelled = false
	Hud.hide("results", true)
	-- a contestant's own replay may still be rolling
	while Replay.rolling() do
		task.wait(0.1)
	end
	if Replay.ready() then
		task.wait(0.35)
		Replay.play()
	end
	if cancelled then
		Hud.hide("results", false)
		running = false
		return
	end
	local won = d.placement == 1 and d.role ~= "director"
	Fx.wipe(
		if won then "YOU WON THE SHOW" else "THAT'S A WRAP",
		if d.primeTime then "Prime time pays double" else nil,
		if won then "trophy" else "computer-monitor",
		0.75
	)
	Sfx.play(if won then "fanfare" else "onair")
	task.wait(0.55)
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
	local view = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local eye = V3(math.sin(t * 0.22) * 4 - 1, 8.6, -17 - math.min(t, 6) * 0.55)
		cam.CFrame = CFrame.lookAt(eye, V3(0, 7.9, -47))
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

	-- lower third
	local root: Frame =
		new("Frame", gui, { Name = "Results", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local fit: Frame = new("Frame", root, {
		AnchorPoint = V2(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = off(1480, 230),
		BackgroundTransparency = 1,
	})
	local k = Instance.new("UIScale")
	k.Parent = fit
	local v = Screen.viewport()
	k.Scale = math.min(if Screen.compact() then 0.62 else Screen.scale(), v.X / 1520)
	local bar: Frame = new("Frame", fit, {
		Name = "Bar",
		Position = off(0, 300),
		Size = off(1480, 170),
		BackgroundColor3 = P.Cream,
		Corner = 20,
		Stroke = { P.ChocolateDark, 4 },
	})
	Ui.stripes(bar, Ui.Four, { Position = off(0, -30), Size = UDim2.new(1, 0, 0, 24), ZIndex = 0 })
	local place: Frame = new("Frame", bar, {
		Position = off(0, 0),
		Size = off(300, 170),
		BackgroundColor3 = if won then P.Mustard else P.Tomato,
		Corner = 20,
	})
	Ui.wash(place, 1, 0.85)
	local director = d.role == "director"
	local big = Ui.lettering(
		place,
		if director then "DIRECTED" elseif d.placement then ordinal(d.placement) else "WATCHED",
		if director or not d.placement then 52 else 96,
		{ size = UDim2.new(1, 0, 0, 104), pos = off(0, 14), z = 3 },
		{ P.ChocolateDark },
		6
	)
	label(
		place,
		if director
			then `{d.eventsFired or 0} disasters`
			elseif d.placement then `of 10, {d.kills or 0} {if d.kills == 1 then "knockout" else "knockouts"}`
			else "from the seats",
		21,
		if won then P.ChocolateDark else P.Cream,
		{ font = Ui.Strong, pos = off(0, 120), size = UDim2.new(1, 0, 0, 30), z = 4 }
	)
	big.root.Visible = false

	local pay = d.payout or {}
	local cells: { { any } } = {
		{ "circle-dollar-sign", pay.coins or 0, "coins", P.MustardDark },
		{ "star", pay.xp or 0, "fame", P.TealDark },
	}
	if (pay.tokens or 0) > 0 then
		table.insert(cells, { "frame-video-camera", pay.tokens, "director's token", P.TomatoDark })
	end
	local counters: { { l: TextLabel, to: number } } = {}
	for i, c in cells do
		local x = 330 + (i - 1) * 176
		Icons.make(bar, c[1] :: any, 38, c[4] :: any).Position = off(x, 42)
		local l = label(
			bar,
			"0",
			46,
			P.ChocolateDark,
			{ font = Ui.Wide, pos = off(x + 48, 32), size = off(126, 56), align = "left" }
		)
		label(
			bar,
			c[3] :: any,
			20,
			P.Chocolate,
			{ font = Ui.Strong, pos = off(x, 96), size = off(172, 28), align = "left" }
		)
		table.insert(counters, { l = l, to = c[2] :: any })
	end
	local bx = 880
	local nl = label(
		bar,
		if profile and profile.nextUnlockLabel then profile.nextUnlockLabel else "Next prize trunk",
		23,
		P.ChocolateDark,
		{ font = Ui.Strong, pos = off(bx, 26), size = off(350, 32), align = "left" }
	)
	local m = Ui.meter(bar, { Position = off(bx, 66), Size = off(346, 30) }, P.Tomato, P.TomatoDark)
	m.set(math.max(0, ((profile and profile.unlockProgress) or 0) - 0.25), true)
	label(
		bar,
		`Unlocks at level {(profile and profile.nextUnlockLevel) or "?"}`,
		20,
		P.Chocolate,
		{ font = Ui.Strong, pos = off(bx, 104), size = off(350, 28), align = "left" }
	)
	local _ = nl
	local nextBox: TextButton = new("TextButton", bar, {
		Name = "SkipResults",
		Position = off(1262, 16),
		Size = off(202, 138),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.ChocolateDark,
		Corner = 16,
	})
	label(nextBox, "Next show", 21, P.Mustard, { font = Ui.Strong, pos = off(0, 12), size = UDim2.new(1, 0, 0, 28) })
	local nt = label(nextBox, "", 52, P.Cream, { font = Ui.Wide, pos = off(0, 38), size = UDim2.new(1, 0, 0, 60) })
	label(
		nextBox,
		"Press to head back",
		18,
		P.CreamDark,
		{ font = Ui.Body, pos = off(0, 100), size = UDim2.new(1, 0, 0, 26) }
	)
	Motion.button(nextBox)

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
		Fx.wipe("BACK ON THE LOT", nil, "computer-monitor", 0.3)
		task.wait(0.45)
		view:Disconnect()
		root:Destroy()
		folder:Destroy()
		for _, s in stars do
			s.p.model:Destroy()
		end
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
		Show.hostAt(nil)
		Title.settle()
		Hud.hide("results", false)
		running = false
	end
	endNow = finish
	nextBox.Activated:Connect(function()
		if os.clock() - t0 > 2.5 then
			finish()
		end
	end)

	task.wait(0.35)
	Motion.spring(bar, { Position = off(0, 40) }, 2.8, 0.68)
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
			task.wait(0.4)
			if over then
				return
			end
			Burst.dust(at, 1.2, 8, P.Cream)
			Sfx.play("thump", { pitch = 0.8 + i * 0.12 })
			Motion.shake(0.25)
			-- name card on the step's front edge
			local b = Instance.new("BillboardGui")
			b.Name = "PodiumName"
			b.Size = off((#e.name * 15 + 34) * k.Scale, 42 * k.Scale)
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
			label(card, e.name, 22 * k.Scale, P.ChocolateDark, { font = Ui.Strong })
			Motion.enter(card, 0.4, 4, 0.5)
			task.wait(if i == 2 then 0.35 else 0.12)
		end
	end
	Sfx.play("fanfare")
	Sound.applause(4, 1)
	Burst.confetti(STAGE + V3(-9, 9, 2), 34, 1.1)
	Burst.confetti(STAGE + V3(9, 9, 2), 34, 1.1)
	big.root.Visible = true
	Motion.enter(big.root, 0.2, 3.6, 0.4)
	Motion.shake(0.3)
	task.wait(0.3)
	for _, c in counters do
		if over then
			return
		end
		Motion.count(c.l, 0, c.to, 0.7, Ui.commas)
		Sfx.play("coin")
		task.wait(0.35)
	end
	if not over then
		m.set((profile and profile.unlockProgress) or 0)
		Sfx.play("reward")
	end
	con = UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			finish()
		end
	end)
	while not over do
		local left = nextLeft()
		nt.Text = Ui.clock(math.ceil(left))
		if left <= 3.4 and os.clock() - t0 > 4 then
			finish()
			break
		end
		if os.clock() - t0 > 12 then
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
function Results.show(d: any, nextLeft: () -> number)
	if running then
		return
	end
	task.spawn(run, d, latest, nextLeft)
end
function Results.close()
	cancelled = true
	local f = endNow
	if f then
		task.spawn(f)
	end
end
function Results.init()
	gui = Screen.layer("Results", 24, true)
end

return Results
