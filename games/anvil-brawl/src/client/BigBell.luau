--!strict
-- The Big Bell on screen: the swinging hammer lamp, the puck, chalk on the slate, the camera that
-- frames the tower, and the plaque that says why. The server decides the height; we only show it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout) :: any
local BellSim = require(ReplicatedStorage.Shared.Sim.Bell)
local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Crater = require(script.Parent.Art.Crater)
local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Result = require(script.Parent.Result)
local UI = require(script.Parent.UI)

local P = UI.P
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local lp = Players.LocalPlayer
local FOOT, PER = Layout.BellRail.foot, Layout.BellRail.perMetre
local TOWER = CF(Layout.Bell) * ANG(0, math.pi / 2, 0) -- local +Z looks at the pad
local PIVOT = TOWER * CF(0, 15.2, 4.4)
local BELL = TOWER * CF(0, 39.6, 0)
local TOP_PX, PPS = 33.6, 40

local BigBell = {}
BigBell.openForge = function(_slot: number, _focus: any) end :: (number, any) -> ()
BigBell.blocked = function(): boolean
	return false
end

local onPad = false
local camOn = false
local camOwed = false
local camBlend = 0
local camFrom = CFrame.new()
local puck: BasePart? = nil
local bell: BasePart? = nil
local lampArm: BasePart? = nil
local lampGlow: BasePart? = nil
local lampLight: PointLight? = nil
local lampArmOff = CFrame.identity
local lampGlowOff = CFrame.identity
local bellOff = CFrame.identity
local lastSweet: boolean? = nil
local lastPuckY = -1
local troughShown = false
local hintShown = true
local nearAcc = 0
local lastChar: Model? = nil
local cachedRoot: BasePart? = nil
local cachedHum: Humanoid? = nil
local puckY = 0
local puckToken = 0
local bellSwing = 0
local lastSwing = -10
local hint: TextLabel? = nil
local pressedAt: number? = nil
local lastResult: any = nil
local slate: Frame? = nil
local trough: Frame? = nil
local dot: Frame? = nil

local function now(): number
	return Workspace:GetServerTimeNow()
end

function BigBell.onPad(): boolean
	return onPad
end

---------------------------------------------------------------------------------------------------- chalk

local CHALK = Font.new("rbxasset://fonts/families/PatrickHand.json", Enum.FontWeight.Bold)

local function chalk(parent: Instance, text: string, h: number, side: number, color: Color3, big: boolean)
	local y = (TOP_PX - (FOOT + h * PER)) * PPS
	local line = Instance.new("Frame")
	line.BorderSizePixel = 0
	line.BackgroundColor3 = color
	line.BackgroundTransparency = if big then 0.05 else 0.35
	line.Size = UDim2.fromOffset(if big then 150 else 18, if big then 8 else 6)
	line.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, 0.5)
	line.Position = UDim2.new(0.5, side * (if big then 90 else 62), 0, y)
	line.Rotation = if side < 0 then 1 else -1
	line.Parent = parent
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = CHALK
	t.TextSize = if big then 72 else 62
	t.TextColor3 = color
	t.Text = text
	t.TextXAlignment = if side < 0 then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	t.Size = UDim2.fromOffset(190, 64)
	t.AnchorPoint = Vector2.new(if side < 0 then 1 else 0, if big then 1 else 0.5)
	t.Position = UDim2.new(0.5, side * (if big then 104 else 86), 0, if big then y - 2 else y)
	t.Rotation = if side < 0 then 1 else -1
	t.Parent = parent
end

local drawn = ""
local function redraw()
	local s = Net.state
	local view = s and s.bell
	local f = slate
	if not f or not view then
		return
	end
	local key = string.format("%s|%s|%d|%s", view.best, view.last, #view.marks, view.next.name)
	if key == drawn then
		return
	end
	drawn = key
	UI.clear(f)
	for _, m in Config.Bell.Marks do
		local hot = m.name == view.next.name
		chalk(f, m.name, m.h, -1, if hot then P.Molten else Color3.fromRGB(214, 206, 196), false)
	end
	local used: { number } = {}
	local function free(h: number): boolean
		for _, u in used do
			if math.abs(u - h) < 1.5 then
				return false
			end
		end
		table.insert(used, h)
		return true
	end
	if view.best > 0 and free(view.best) then
		chalk(f, "You", math.min(view.best, 32), 1, P.Molten, true)
	end
	if view.last > 0 and free(view.last) then
		chalk(f, "last", view.last, 1, P.Bone, false)
	end
	for _, m in view.marks do
		if m.h < 32 and free(m.h) then
			chalk(f, m.name, m.h, 1, if m.kind == "player" then Color3.fromRGB(110, 222, 210) else P.Coral, false)
		end
	end
end

---------------------------------------------------------------------------------------------------- puck and bell

local function ring()
	bellSwing = 1
	-- on the pad it fills the head; anywhere else in the bowl it arrives late and dull
	Sfx.play("bigBell", if onPad or not bell then nil else { at = bell, range = 900 })
	Motion.shake(0.7)
	Crater.cheer(1)
end

local function climb(h: number)
	puckToken += 1
	local my = puckToken
	task.wait(Config.Swing.WindUp)
	Sfx.play("strikeBig", { power = 0.35 + 0.65 * math.min(1, h / Config.Bell.Top) })
	Motion.shake(0.3)
	local len = 0.45 + math.min(h, 32) * 0.04
	local t0, step = os.clock(), 0
	local goal = math.min(h, Config.Bell.Top + 0.6)
	while puckToken == my do
		local k = math.min(1, (os.clock() - t0) / len)
		puckY = goal * (1 - (1 - k) ^ 2.4)
		local five = math.floor(puckY / 2.5)
		if five > step then
			step = five
			Sfx.play("clangUi", { step = five - 1, vol = 0.55 })
		end
		if k >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	if puckToken ~= my then
		return
	end
	if h >= Config.Bell.Top then
		ring()
	else
		Sfx.play("stamp", { power = 0.3 }) -- the puck stops short: a dull knock, no ring
	end
	task.wait(1.1)
	t0 = os.clock()
	while puckToken == my and puckY > 0 do
		local dt = os.clock() - t0
		puckY = math.max(0, goal - 34 * dt * dt)
		RunService.RenderStepped:Wait()
	end
	if puckToken == my then
		Sfx.play("strike", { pitch = 0.6, vol = 0.6 })
		if onPad then
			Motion.shake(0.08)
		end
	end
end

---------------------------------------------------------------------------------------------------- plaque

local function partName(id: string): string
	return Config.Parts[id].name
end

function BigBell.change()
	local r = lastResult
	if r then
		local weak = r.truth.weak
		BigBell.openForge(r.slot, if weak then { x = weak.x, y = weak.y, better = weak.better } else nil)
	else
		local s = Net.state
		BigBell.openForge(if s then s.equipped else 1, nil)
	end
end

local function plaque(r: any)
	local t = r.truth
	local rows: { Result.Row } = {}
	if t.best and t.best.gain > 0 and not (t.weak and t.weak.p == t.best.p) then
		table.insert(rows, {
			icon = "check-large",
			tone = "good",
			text = partName(t.best.p),
			sub = "Your strongest part",
			value = string.format("+%.1f m", t.best.gain),
		})
	end
	if t.timingCost >= 0.3 and (not t.weak or t.timingCost >= t.weak.cost) then
		table.insert(rows, {
			icon = "clock",
			tone = "bad",
			text = "Off the beat",
			sub = "Hit when the lamp is in the middle",
			value = string.format("-%.1f m", t.timingCost),
		})
	elseif t.weak then
		table.insert(rows, {
			icon = "circle-x",
			tone = "bad",
			text = partName(t.weak.p) .. " held you back",
			sub = "A " .. partName(t.weak.better) .. " there wins it back",
			value = string.format("-%.1f m", t.weak.cost),
		})
	else
		table.insert(rows, {
			icon = "star",
			tone = "gold",
			text = "No single swap you own beats this",
		})
	end
	local verdict
	if t.h >= Config.Bell.Top and r.before < Config.Bell.Top then
		verdict = "You rang the Big Bell!"
	elseif r.first then
		verdict = "Your first mark is on the slate"
	elseif r.isBest then
		verdict = string.format("New best, %.1f m higher", r.diff)
	elseif r.diff == 0 then
		verdict = "Level with your best"
	else
		verdict = string.format("%.1f m short of your best, %.1f m", -r.diff, r.before)
	end
	Result.show({
		side = "left",
		caption = r.weapon,
		rows = rows,
		number = t.h,
		decimals = 1,
		unit = " m",
		verdict = verdict,
		good = r.first or r.isBest,
		nextName = "Next up: " .. r.next.name,
		nextValue = string.format("%.1f m", r.next.h),
		primary = {
			text = if t.weak or not t.best then "Change one part" else "Try another build",
			key = "B",
			code = Enum.KeyCode.B,
			pad = Enum.KeyCode.DPadUp,
			fn = BigBell.change,
		},
	})
end

---------------------------------------------------------------------------------------------------- input

-- Called instead of a normal swing while the player stands on the pad.
function BigBell.swing(): boolean
	if not onPad then
		return false
	end
	if os.clock() - lastSwing < Config.Bell.Rest then
		return true
	end
	lastSwing = os.clock()
	pressedAt = now()
	Result.close()
	Net.send("bell", { t = pressedAt })
	return true
end

---------------------------------------------------------------------------------------------------- frame

local function near(): boolean
	local char = lp.Character
	if char ~= lastChar then
		lastChar = char
		local r = char and char:FindFirstChild("HumanoidRootPart")
		cachedRoot = if r and r:IsA("BasePart") then r else nil
		cachedHum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	elseif char then
		if not (cachedRoot and cachedRoot.Parent == char) then
			local r = char:FindFirstChild("HumanoidRootPart")
			cachedRoot = if r and r:IsA("BasePart") then r else nil
		end
		if not (cachedHum and cachedHum.Parent == char) then
			cachedHum = char:FindFirstChildOfClass("Humanoid")
		end
	end
	local root, hum = cachedRoot, cachedHum
	local s = Net.state
	if not (root and hum and hum.Health > 0 and s and s.arena and s.arena.ctx == "hub") then
		return false
	end
	local gap = ((root.Position - Layout.BellPad) * V3(1, 0, 1)).Magnitude
	return gap < (if onPad then 5.4 else 4)
end

local function setPad(on: boolean)
	onPad = on
	Hud.quiet(on)
	if on then
		Sfx.play("tapUi")
	else
		lastResult = nil
		if Result.isOpen() then
			Result.close()
		end
	end
end

local wasSweet = false
local function step(dt: number)
	local s = Net.state
	local inHub = s ~= nil and s.arena ~= nil and s.arena.ctx == "hub"
	local cam = Workspace.CurrentCamera
	local nearTower = inHub or (cam ~= nil and (cam.CFrame.Position - Layout.Bell).Magnitude < 180)
	local t = now()
	local k = BellSim.lamp(t, Config)
	local sweet = math.abs(k) <= Config.Bell.Sweet
	-- After a swing the lamp hangs where you hit it for a moment, so a miss can be seen.
	local held = pressedAt ~= nil and os.clock() - lastSwing < 1.5
	if held and pressedAt then
		k = BellSim.lamp(pressedAt, Config)
		sweet = math.abs(k) <= Config.Bell.Sweet
	end
	if nearTower then
		local cf = PIVOT * ANG(0, 0, k * 0.85)
		if lampArm and lampGlow then
			lampArm.CFrame = cf * lampArmOff
			lampGlow.CFrame = cf * lampGlowOff
			if sweet ~= lastSweet then
				lampGlow.Color = if sweet then Color3.fromRGB(150, 255, 236) else P.EmberDeep
			end
		end
		if lampLight and lampLight.Parent then
			(lampLight.Parent :: BasePart).CFrame = cf * CF(0, -7.5, 1)
			if sweet ~= lastSweet then
				lampLight.Color = if sweet then Color3.fromRGB(120, 255, 230) else P.Ember
				lampLight.Brightness = if sweet then 3 else 1.2
			end
		end
		lastSweet = sweet
	end
	if puck and puckY ~= lastPuckY then
		lastPuckY = puckY
		puck.CFrame = TOWER * CF(0, FOOT + puckY * PER, 1.25)
	end
	if bell and bellSwing > 0.001 then
		bellSwing = math.max(0, bellSwing - dt * 0.28)
		bell.CFrame = BELL * ANG(0, 0, math.sin(os.clock() * 6.5) * bellSwing * 0.5) * bellOff
	end
	nearAcc += dt
	if onPad or nearAcc >= 0.1 then
		nearAcc = 0
		local at = near()
		if at ~= onPad then
			setPad(at)
		end
	end
	local busy = BigBell.blocked()
	if onPad and sweet and not wasSweet and not busy and not Result.isOpen() then
		Sfx.play("tapUi", { vol = 0.35, pitch = 1.5 })
	end
	wasSweet = sweet
	if trough and dot then
		local showTrough = onPad and not busy
		if showTrough ~= troughShown then
			troughShown = showTrough
			trough.Visible = showTrough
		end
		if showTrough then
			dot.Position = UDim2.fromScale(0.5 + k * 0.46, 0.5)
			local showHint = not held
			if hint and showHint ~= hintShown then
				hintShown = showHint
				hint.Visible = showHint
			end
		end
	end
	-- the camera steps back to frame the tower and leans up after the puck
	if not cam then
		return
	end
	local want = onPad and not busy
	if want and not camOn then
		camOn = true
		camFrom = cam.CFrame
		camBlend = 0
		cam.CameraType = Enum.CameraType.Scriptable
		camOwed = false
	elseif not want and (camOn or camOwed) then
		camOn = false
		-- A menu or the forge may cover the bell: hand the camera back once it closes.
		camOwed = busy
		if not busy then
			cam.CameraType = Enum.CameraType.Custom
		end
	end
	if camOn then
		camBlend = math.min(1, camBlend + dt / 0.55)
		local e = 1 - (1 - camBlend) ^ 3
		local lift = puckY * 0.12
		local goal = CFrame.lookAt(V3(8, 12.5 + lift, 27), V3(-32, 18.5 + lift, 21))
		cam.CFrame = camFrom:Lerp(goal, e)
		cam.Focus = CF(Layout.BellPad)
	end
end

---------------------------------------------------------------------------------------------------- start

local function build()
	puck = Crater.put("bellPuck", TOWER * CF(0, FOOT, 1.25))
	bell = Crater.put("bigBell", BELL)
	lampArm = Crater.put("bellLampArm", PIVOT)
	lampGlow = Crater.put("bellLampGlow", PIVOT)
	if bell then
		bellOff = CF((bell:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	end
	if lampArm then
		lampArmOff = CF((lampArm:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	end
	if lampGlow then
		lampGlowOff = CF((lampGlow:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	end
	local folder = if puck then puck.Parent else Workspace
	local board = Instance.new("Part")
	board.Name = "BellSlate"
	board.Anchored = true
	board.CanCollide = false
	board.CanQuery = false
	board.CanTouch = false
	board.Material = Enum.Material.Slate
	board.Color = Color3.fromRGB(38, 36, 48)
	board.Size = V3(12.4, 30.4, 0.5)
	board.CFrame = TOWER * CF(0, TOP_PX - 15.2, 0.1)
	board.Parent = folder
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- local +Z
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PPS
	gui.LightInfluence = 0.25
	gui.Adornee = board
	gui.ResetOnSpawn = false
	gui.Name = "BellSlate"
	gui.Parent = UI.playerGui()
	slate = UI.group(gui, UDim2.fromScale(1, 1))
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.one
	holder.Parent = folder
	local l = Instance.new("PointLight")
	l.Range = 16
	l.Shadows = false
	l.Parent = holder
	lampLight = l
	if puck then
		local glow = Instance.new("PointLight")
		glow.Color = P.Molten
		glow.Range = 12
		glow.Brightness = 2.4
		glow.Parent = puck
	end
	redraw()
end

local function buildTrough()
	local layer = UI.screen("BellBeat", 12)
	local f = UI.group(layer, UDim2.fromOffset(460, 104), UDim2.new(0.5, 40, 1, -26), Vector2.new(0.5, 1))
	Screen.autoScale(f, 0.6)
	trough = f
	hint = UI.label(f, "Swing when the lamp is in the middle", 23, P.Bone, {
		face = "text",
		size = UDim2.new(1, 0, 0, 32),
		outline = 3,
	})
	local tray = UI.plate(f, "tray", UDim2.new(1, 0, 0, 58), UDim2.fromOffset(0, 40))
	local lane = UI.group(tray, UDim2.new(1, -56, 1, -20), UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5))
	local mark = UI.frame(lane, UDim2.fromScale(Config.Bell.Sweet * 0.92 + 0.06, 1), UDim2.fromScale(0.5, 0.5), P.Teal)
	mark.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.corner(mark, 8)
	local d = UI.frame(lane, UDim2.fromOffset(26, 26), UDim2.fromScale(0.5, 0.5), P.Molten)
	d.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.corner(d, 13)
	UI.stroke(d, P.EmberDeep, 4)
	dot = d
	f.Visible = false
end

function BigBell.start()
	buildTrough()
	task.spawn(function()
		while not Crater.ready do
			task.wait(0.2)
		end
		build()
	end)
	Net.on("state", redraw)
	Net.on("bellPuck", function(d)
		if d.m ~= lp.Character then
			climb(d.h)
		end
	end)
	Net.on("bell", function(r)
		lastResult = r
		task.spawn(climb, r.truth.h)
		task.wait(Config.Swing.WindUp + 0.5 + math.min(r.truth.h, 32) * 0.04)
		if onPad and lastResult == r and not BigBell.blocked() then
			plaque(r)
		end
	end)
	RunService:BindToRenderStep("BigBell", Enum.RenderPriority.Camera.Value, step)
end

return BigBell
