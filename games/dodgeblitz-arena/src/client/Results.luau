--!strict
-- The last whistle, in three beats: an honest headline and who got you, your number, then one big button.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent :: Instance
local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Feud = require((Shared:WaitForChild("Sim", 10) :: Folder):WaitForChild("Feud", 10) :: ModuleScript) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Action = Remotes:WaitForChild("Action", 10) :: RemoteEvent
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Icons = require(Kit:WaitForChild("Icons", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any
local Cam = require(Client:WaitForChild("Cam", 10) :: ModuleScript) :: any
local Fx = require(Client:WaitForChild("Fx", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local Versus = require(Client:WaitForChild("Versus", 10) :: ModuleScript) :: any

local Results = { open = false, pressed = false, meta = nil :: any, said = {} :: { [string]: string } }

local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local token = 0
local fly: RBXScriptConnection? = nil
local current: ScreenGui? = nil
local press: (() -> ())? = nil

local function close()
	token += 1
	Results.open = false
	press = nil
	if fly then
		fly:Disconnect()
		fly = nil
	end
	local gui = current
	current = nil
	if gui then
		local root = gui:FindFirstChild("Root") :: Frame?
		if root then
			Motion.tween(root, 0.18, { Position = UDim2.fromScale(1.6, 0.5) })
		end
		task.delay(0.22, function()
			gui:Destroy()
		end)
	end
	if Cam.owner == "menu" then
		Cam.owner = "play"
	end
end
Results.close = close

local function camera()
	local c = Players.LocalPlayer.Character
	local root = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local base = root.CFrame
	local began = os.clock()
	Cam.owner = "menu"
	Motion.setFov(46, 0.5)
	local from = workspace.CurrentCamera.CFrame
	fly = RunService.RenderStepped:Connect(function()
		if Cam.owner ~= "menu" then
			return
		end
		local t = os.clock() - began
		local yaw = math.rad(158 + t * 5)
		local spot = base.Position + Vector3.new(0, 0.6, 0)
		local out = (base.Rotation * CFrame.Angles(0, yaw, 0)).LookVector
		local eye = spot - out * -12 + Vector3.new(0, 1.2, 0)
		-- frame the athlete in the left third, the poster owns the right
		local look = CFrame.lookAt(eye, spot) * CFrame.Angles(0, math.rad(-13), 0)
		local k = 1 - (1 - math.clamp(t / 0.7, 0, 1)) ^ 3
		workspace.CurrentCamera.CFrame = from:Lerp(look, k)
	end)
end

local function fit(text: string, width: number, most: number, least: number): number
	return math.clamp(math.floor(width / math.max(#text, 1) / 0.72), least, most)
end

-- Beat one, second half: the person this round was about.
local function truthPlate(poster: Instance, loop: any, won: boolean): ImageLabel
	local t, feud = loop.truth or { kind = "none" }, loop.feud
	local name = tostring(t.name or ""):upper()
	local top: string, big: string, note: string = "", "", ""
	local id = t.id
	if loop.outcome and feud then
		name = tostring(feud.name):upper()
		id = feud.id
		top = if loop.outcome == "me" then "SETTLED WITH " .. name else name .. " TAKES IT"
		big = `{feud.me} - {feud.them}`
		note = if loop.outcome == "me" then "THEIR STICKER IS ON YOUR BALL" else "GOOD FEUD. PICK A NEW NAME"
	elseif t.kind == "got" then
		top, big, note = name .. " GOT YOU", Feud.times(t.n), tostring(t.note)
	elseif t.kind == "gave" then
		top, big, note = "YOU GOT " .. name, Feud.times(t.n), tostring(t.note)
	else
		top, big, note = "NOBODY GOT YOU", if won then "UNTOUCHED" else "STILL STANDING", ""
		id = Fx.me
	end
	Results.said.truth = `{top} {big}. {note}`
	local rival = id and Athlete.byId[id]
	local tone = if rival and rival.model then Theme.team(rival.model:GetAttribute("Team")) else Theme.violet
	local plate = Theme.panel(poster, Theme.poster(tone, 12), UDim2.fromOffset(620, 226), UDim2.new(0.5, 700, 0, 304))
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	plate.Rotation = 9
	Motion.spring(plate, { Position = UDim2.new(0.5, 0, 0, 304), Rotation = 1 }, 4.2, 0.6)
	local rays = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 128, 0.5, 4),
		Size = UDim2.fromOffset(232, 232),
		ImageColor3 = Theme.gold,
		Parent = plate,
	})
	Images.apply(rays, "star")
	local face = Versus.portrait(plate, id, 16)
	if face then
		face.AnchorPoint = Vector2.new(0.5, 1)
		face.Position = UDim2.new(0, 128, 1, -10)
		face.Size = UDim2.fromOffset(264, 264)
	end
	local function line(style: string, text: string, size: number, color: Color3, y: number, edge: number?)
		local l = Theme.text(plate, style, text, size, color, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromOffset(250, y),
			Size = UDim2.fromOffset(346, size + 14),
			TextXAlignment = LEFT,
		})
		if edge then
			Theme.stroke(l, Theme.ink, edge, true)
		end
		return l
	end
	local showFeud = feud ~= nil and not loop.outcome
	line("big", top, fit(top, 346, 36, 20), Theme.paper, if showFeud then 38 else 52, 3)
	local b = line("big", big, fit(big, 346, 74, 34), Theme.paper, if showFeud then 92 else 112, 5)
	Motion.enter(b, 1.9, 5, 0.5)
	local small = tostring(note)
	line("marker", small, fit(small, 372, 27, 18), Theme.paper, if showFeud then 142 else 170, 2)
	if showFeud then
		-- the score, painted straight on the poster
		for i, s in { { "YOU", feud.me }, { tostring(feud.name):upper(), feud.them } } do
			local x = if i == 1 then 250 else 424
			Theme.text(plate, "bold", s[1] :: string, 18, Theme.paper, {
				Position = UDim2.fromOffset(x, 160),
				Size = UDim2.fromOffset(160, 22),
				TextXAlignment = LEFT,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local pips = Versus.pips(plate, s[2] :: number, Theme.gold)
			pips.Position = UDim2.fromOffset(x - 4, 182)
		end
	elseif loop.outcome == "me" then
		task.delay(0.35, function()
			if plate.Parent then
				Motion.pop(rays, 2)
				Sound.play("special")
			end
		end)
	end
	Sound.play("whiff", { pitch = 0.8 })
	task.delay(0.12, function()
		Sound.play("stamp", { pitch = 0.9 })
		Motion.shake(0.16)
	end)
	return plate
end

-- Beat two: one number, always with the next mark.
local function numberOf(d: any): (string, string, string, boolean)
	local run, rally = d.run or {}, d.rally or {}
	if d.first and (tonumber(rally.n) or 0) >= 2 then
		-- a first game has nothing to beat yet, so it sets the mark and says no more
		return tostring(rally.n), "HIT RALLY", `NEXT MARK {rally.n + 1}`, false
	end
	local now, best = tonumber(run.now) or 0, tonumber(run.best) or 0
	if now >= 2 then
		return tostring(now),
			"IN A ROW",
			if run.isBest then `NEXT MARK {run.next}` else `BEST {best}`,
			run.isBest == true
	elseif rally.isBest then
		return tostring(rally.n), "HIT RALLY", `NEXT MARK {rally.n + 1}`, true
	elseif now == 1 then
		return "1", "WIN", if best > 1 then `BEST RUN {best}` else "TWO STARTS A RUN", false
	elseif best > 0 then
		return tostring(best), if best == 1 then "WIN BEST" else "RUN BEST", `NEXT MARK {run.next}`, false
	end
	local kos = tonumber(d.kos) or 0
	return tostring(kos), if kos == 1 then "KNOCKOUT" else "KNOCKOUTS", `NEXT MARK {kos + 1}`, false
end

function Results.show(d: any)
	close()
	token += 1
	local mine = token
	Athlete.rival = ""
	Results.open, Results.pressed = true, false
	table.clear(Results.said)
	camera()
	local won, drawn = d.won == true, d.drawn == true
	local loop = d.loop or { truth = { kind = "none" }, next = { kind = "again" } }
	Athlete.act(Fx.me, if won then "cheer" else "hurt", 2.4)
	Sound.play("buzzer")
	task.delay(0.55, function()
		if won then
			Sound.victory(loop.outcome == "me")
		elseif drawn then
			Sound.play("ooh")
		else
			Sound.defeat()
		end
	end)
	local layer = Screen.layer("Results", 30)
	current = layer
	local root = Theme.make("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -50, 0.5, 0),
		Size = UDim2.fromOffset(760, 800),
		Parent = layer,
	})
	Screen.autoScale(root, 0.56)
	local tone = if won then Theme.coral else Theme.violet
	local poster =
		Theme.panel(root, Theme.poster(Theme.paper, 7), UDim2.fromOffset(710, 590), UDim2.new(0.5, 900, 0, 400))
	poster.AnchorPoint = Vector2.new(0.5, 0.5)
	poster.Rotation = 12
	Motion.spring(poster, { Position = UDim2.new(0.5, 0, 0, 400), Rotation = -1.5 }, 3.4, 0.62)

	-- beat one: say what happened
	local mineTeam = d.team or "A"
	local a = if d.scores then tonumber(d.scores[mineTeam]) or 0 else 0
	local b = 0
	for team, n in d.scores or {} do
		if team ~= mineTeam then
			b = math.max(b, tonumber(n) or 0)
		end
	end
	local words = Feud.headline(a, b, won, drawn)
	Results.said.headline = words
	Results.said.score = `{a}-{b}`
	local brush = Theme.panel(root, Theme.brush(tone, 9), UDim2.fromOffset(300, 140), UDim2.fromOffset(380, 84))
	brush.AnchorPoint = Vector2.new(0.5, 0.5)
	brush.Rotation = -4
	Motion.spring(brush, { Size = UDim2.fromOffset(750, 140) }, 4, 0.6)
	local head = Theme.text(root, "big", words, fit(words, 700, 100, 60), Theme.paper, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(380, 80),
		Size = UDim2.fromOffset(760, 130),
		Rotation = -4,
		ZIndex = 3,
	})
	Theme.stroke(head, Theme.ink, 7, true)
	Motion.enter(head, 2.2, 5, 0.5)
	for i, s in { { a, Theme.team(mineTeam) }, { b, Theme.team(if mineTeam == "B" then "A" else "B") } } do
		local p = Theme.panel(
			poster,
			Theme.slant(s[2] :: Color3),
			UDim2.fromOffset(112, 76),
			UDim2.fromOffset(if i == 1 then 44 else 198, 66)
		)
		local n = Theme.text(p, "big", "0", 52, Theme.paper, { Size = UDim2.new(1, 0, 1, -5) })
		Theme.stroke(n, Theme.ink, 4, true)
		task.delay(0.25, function()
			if token == mine then
				Motion.count(n, 0, s[1] :: number, 0.45)
			end
		end)
	end
	Theme.text(poster, "marker", "to", 26, Theme.ink, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(177, 104),
		Size = UDim2.fromOffset(50, 40),
	})
	task.delay(0.5, function()
		if token == mine then
			truthPlate(poster, loop, won)
		end
	end)

	-- beat two: your number
	task.delay(1.15, function()
		if token ~= mine then
			return
		end
		local digits, what, mark, isBest = numberOf(d)
		Results.said.number = `{digits} {what}. {mark}`
		local big = Theme.text(poster, "big", digits, 84, if isBest then Theme.coral else Theme.ink, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromOffset(470, 112),
			Size = UDim2.fromOffset(130, 90),
			TextXAlignment = RIGHT,
		})
		Motion.enter(big, 2.4, 5, 0.45)
		Theme.text(poster, "big", what, 26, Theme.ink, {
			Position = UDim2.fromOffset(484, 76),
			Size = UDim2.fromOffset(200, 30),
			TextXAlignment = LEFT,
		})
		local m = Theme.text(poster, "marker", mark, 27, Theme.inkSoft, {
			Position = UDim2.fromOffset(484, 110),
			Size = UDim2.fromOffset(200, 28),
			TextXAlignment = LEFT,
		})
		Sound.play("stamp", { pitch = 1.1 })
		if isBest then
			local tag =
				Theme.panel(poster, Theme.slant(Theme.gold), UDim2.fromOffset(170, 44), UDim2.fromOffset(568, 170))
			tag.AnchorPoint = Vector2.new(0.5, 0.5)
			tag.Rotation = 5
			tag.ZIndex = 4
			Theme.text(tag, "big", "NEW BEST", 25, Theme.ink, { Size = UDim2.new(1, 0, 1, -4), ZIndex = 5 })
			Motion.enter(tag, 2.4, 5, 0.45)
			Motion.pop(m, 1.4)
			Sound.sting({ { 0, 0 }, { 0.08, 4 }, { 0.16, 7 }, { 0.26, 12 } }, 0.5, 0.3)
		end
	end)

	-- beat three: the one thing to do next
	local nxt = loop.next or { kind = "again" }
	local rival = tostring(nxt.name or ""):upper()
	local ask = if nxt.kind == "call"
		then "CALL OUT " .. rival
		elseif nxt.kind == "rematch" then "GET " .. rival .. " AGAIN"
		else "RUN IT BACK"
	Results.said.button = ask
	local touch = UserInputService.TouchEnabled
	local pad = UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1
	local button: ImageButton
	press = function()
		if Results.pressed or token ~= mine then
			return
		end
		Results.pressed = true
		Action:FireServer("next")
		Sound.play("stamp", { pitch = 1.2 })
		Sound.play(if nxt.kind == "again" then "crowd" else "stab")
		Motion.shake(0.2)
		if button then
			local l = button:FindFirstChild("Label") :: TextLabel?
			if l then
				l.Text = if #Players:GetPlayers() > 1 then "WAITING FOR THE OTHERS" else "HERE WE GO!"
				l.TextSize = fit(l.Text, 440, 50, 26)
			end
			local cap = button:FindFirstChild("Key") :: Frame?
			if cap then
				cap.Visible = false
			end
			Motion.pop(button, 1.6)
		end
	end
	task.delay(1.45, function()
		if token ~= mine or Results.pressed then
			return
		end
		button = Theme.button(root, {
			name = "Next",
			text = ask,
			color = Theme.coral,
			size = UDim2.fromOffset(620, 112),
			position = UDim2.fromOffset(380, 712),
			anchor = Vector2.new(0.5, 0.5),
			textSize = fit(ask, if touch then 540 else 440, 56, 26),
		}, function()
			if press then
				press()
			end
		end)
		button.ZIndex = 6
		local label = button:FindFirstChild("Label") :: TextLabel?
		if not touch then
			local cap = Theme.keycap(button, if pad then "A" else "SPACE", 44)
			cap.AnchorPoint = Vector2.new(1, 0.5)
			cap.Position = UDim2.new(1, -34, 0.5, -3)
			if label then
				label.Position = UDim2.fromOffset(26, 0)
				label.Size = UDim2.new(1, -176, 1, -6)
			end
		end
		Motion.enter(button, 0.3, 4.4, 0.5)
		Sound.play("special")
		while token == mine and not Results.pressed do
			task.wait(1.1)
			if token == mine and not Results.pressed then
				Motion.pop(button, 0.7)
			end
		end
	end)

	-- the small print: tonight's stats, pay and the next unlock
	task.delay(1.75, function()
		if token ~= mine then
			return
		end
		local stats = {
			{ "circle-line-target-cursor", d.kos, Theme.coral, "OUT" },
			{ "hand-grip", d.catches, Theme.tealDark, "CAUGHT" },
			{ "star", d.perfects, Theme.gold, "PERFECT" },
		}
		for i, s in stats do
			local x = 52 + (i - 1) * 92
			local ic = Icons.make(poster, s[1], 32, s[3])
			ic.Position = UDim2.fromOffset(x, 432)
			local n = Theme.text(poster, "big", tostring(tonumber(s[2]) or 0), 32, Theme.ink, {
				Position = UDim2.fromOffset(x + 38, 428),
				Size = UDim2.fromOffset(46, 40),
				TextXAlignment = LEFT,
			})
			Motion.enter(n, 1.8, 5, 0.5)
			Theme.text(poster, "big", s[4], 18, Theme.inkSoft, {
				Position = UDim2.fromOffset(x, 466),
				Size = UDim2.fromOffset(92, 22),
				TextXAlignment = LEFT,
			})
		end
		local gotBox = string.find(tostring(d.box or ""), "vault full") == nil and tostring(d.box or "") ~= ""
		local pay = Theme.text(poster, "big", "+0 SPARKS", 26, Theme.coralDark, {
			Position = UDim2.fromOffset(52, 492),
			Size = UDim2.fromOffset(280, 32),
			TextXAlignment = LEFT,
		})
		Motion.count(pay, 0, tonumber(d.sparks) or 0, 0.5, function(v: number)
			return "+" .. math.floor(v + 0.5) .. (if gotBox then " SPARKS, 1 BOX" else " SPARKS")
		end)
		Sound.play("coin")
		local meta = Results.meta
		local unlock = meta and meta.nextUnlock
		local caption = if unlock
			then "NEXT: " .. tostring(unlock.name):upper()
			else "+" .. tostring(d.xp or 0) .. " XP"
		Theme.text(poster, "big", caption, 24, Theme.ink, {
			Position = UDim2.fromOffset(336, 440),
			Size = UDim2.fromOffset(340, 32),
			TextXAlignment = LEFT,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local k = if unlock then math.clamp(tonumber(unlock.progress) or 0, 0, 1) else 1
		for i = 1, 14 do
			local seg = Theme.make("Frame", {
				Position = UDim2.fromOffset(338 + (i - 1) * 23, 484),
				Size = UDim2.fromOffset(18, 22),
				Rotation = 12,
				BorderSizePixel = 0,
				BackgroundColor3 = Theme.paperDark,
				Parent = poster,
			})
			Theme.make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = seg })
			if i <= math.floor(k * 14 + 0.5) then
				task.delay(i * 0.035, function()
					seg.BackgroundColor3 = Theme.coral
					if token == mine and i % 3 == 0 then
						Sound.play("tick", { pitch = 0.8 + i * 0.05, vol = 0.4 })
					end
				end)
			end
		end
	end)
	task.delay(math.max(3, (tonumber(d.next) or 5) - 0.3), function()
		if token == mine then
			close()
		end
	end)
end

UserInputService.InputBegan:Connect(function(input)
	if not press then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return or k == Enum.KeyCode.ButtonA then
		press()
	end
end)

return Results
