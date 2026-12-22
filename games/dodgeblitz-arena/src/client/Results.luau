--!strict
-- The last whistle: the camera swings round to your athlete while a poster slams the result up.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent :: Instance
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

local Results = { open = false, meta = nil :: any }

local token = 0
local fly: RBXScriptConnection? = nil
local current: ScreenGui? = nil

local function close()
	token += 1
	Results.open = false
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
		local look = CFrame.lookAt(eye, spot)
		look = look * CFrame.Angles(0, math.rad(-13), 0)
		local k = math.clamp(t / 0.7, 0, 1)
		k = 1 - (1 - k) ^ 3
		workspace.CurrentCamera.CFrame = from:Lerp(look, k)
	end)
end

function Results.show(d: any)
	close()
	token += 1
	local mine = token
	Results.open = true
	camera()
	local won = d.won == true
	Athlete.act(Fx.me, if won then "cheer" else "hurt", 2.4)
	Sound.play("buzzer")
	Sound.play(if won then "roar" else "crowd")
	local layer = Screen.layer("Results", 30)
	current = layer
	local root = Theme.make("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -60, 0.5, 0),
		Size = UDim2.fromOffset(760, 700),
		Parent = layer,
	})
	Screen.autoScale(root, 0.5)
	local tone = if won then Theme.coral else Theme.violet
	local poster =
		Theme.panel(root, Theme.poster(Theme.paper, 7), UDim2.fromOffset(700, 560), UDim2.new(0.5, 900, 0.5, 40))
	poster.AnchorPoint = Vector2.new(0.5, 0.5)
	poster.Rotation = 14
	Motion.spring(poster, { Position = UDim2.new(0.5, 0, 0.5, 40), Rotation = -2 }, 3.2, 0.62)
	local dots = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.45, 0.4),
		Size = UDim2.fromScale(0.5, 0.52),
		ImageColor3 = tone,
		ImageTransparency = 0.72,
		Parent = poster,
	})
	Images.apply(dots, "dots")

	local brush = Theme.panel(root, Theme.brush(tone, 9), UDim2.fromOffset(300, 150), UDim2.fromOffset(380, 92))
	brush.AnchorPoint = Vector2.new(0.5, 0.5)
	brush.Rotation = -5
	Motion.spring(brush, { Size = UDim2.fromOffset(740, 150) }, 4, 0.6)
	local head = Theme.text(root, "big", if won then "WE WIN!" else "SO CLOSE!", 112, Theme.paper, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(380, 88),
		Size = UDim2.fromOffset(760, 130),
		Rotation = -5,
	})
	Theme.stroke(head, Theme.ink, 7, true)
	Motion.enter(head, 2.2, 5, 0.5)

	-- score: two flip plates
	local mineTeam = d.team or "A"
	local a = if d.scores then tonumber(d.scores[mineTeam]) or 0 else 0
	local b = 0
	for team, n in d.scores or {} do
		if team ~= mineTeam then
			b = math.max(b, tonumber(n) or 0)
		end
	end
	for i, s in { { a, Theme.team("A") }, { b, Theme.team("B") } } do
		local p = Theme.panel(
			poster,
			Theme.slant(s[2] :: Color3),
			UDim2.fromOffset(150, 104),
			UDim2.fromOffset(if i == 1 then 176 else 366, 82)
		)
		local n = Theme.text(p, "big", "0", 72, Theme.paper, { Size = UDim2.new(1, 0, 1, -6) })
		Theme.stroke(n, Theme.ink, 4, true)
		task.delay(0.35, function()
			if token == mine then
				Motion.count(n, 0, s[1], 0.7)
			end
		end)
	end
	Theme.text(poster, "marker", "vs", 34, Theme.ink, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(346, 136),
		Size = UDim2.fromOffset(60, 50),
	})

	-- your night in three stickers
	local stats = {
		{ "KNOCKOUTS", "circle-line-target-cursor", d.kos, Theme.coral },
		{ "CATCHES", "hand-grip", d.catches, Theme.teal },
		{ "PERFECT", "star", d.perfects, Theme.gold },
	}
	for i, s in stats do
		task.delay(0.5 + i * 0.16, function()
			if token ~= mine then
				return
			end
			local st = Theme.make("ImageLabel", {
				BackgroundTransparency = 1,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(150 + (i - 1) * 200, 278),
				Size = UDim2.fromOffset(170, 170),
				ImageColor3 = s[4],
				Rotation = (i - 2) * 7,
				Parent = poster,
			})
			Images.apply(st, "star")
			local n = Theme.text(st, "big", "0", 58, Theme.paper, { Size = UDim2.fromScale(1, 0.94) })
			Theme.stroke(n, Theme.ink, 4, true)
			local tag = Theme.text(poster, "big", s[1], 22, Theme.ink, {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromOffset(150 + (i - 1) * 200, 352),
				Size = UDim2.fromOffset(200, 28),
			})
			Motion.enter(st, 2, 5, 0.45)
			Motion.enter(tag, 0.5, 5, 0.6)
			Motion.count(n, 0, tonumber(s[3]) or 0, 0.4)
			Sound.play("stamp", { pitch = 0.9 + i * 0.1 })
			Motion.shake(0.12)
		end)
	end

	-- pay: sparks and the bar towards the next unlock
	task.delay(1.25, function()
		if token ~= mine then
			return
		end
		local pay = Theme.panel(poster, Theme.slant(Theme.gold), UDim2.fromOffset(220, 66), UDim2.fromOffset(64, 398))
		local ic = Icons.make(pay, "star", 34, Theme.paper)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.new(0, 40, 0.5, -2)
		Theme.stroke(ic, Theme.ink, 2, true)
		local n = Theme.text(
			pay,
			"big",
			"+0",
			38,
			Theme.paper,
			{ Position = UDim2.fromOffset(62, 0), Size = UDim2.new(1, -80, 1, -5) }
		)
		Theme.stroke(n, Theme.ink, 3, true)
		Motion.enter(pay, 0.3, 5, 0.5)
		Motion.count(n, 0, tonumber(d.sparks) or 0, 0.6, function(v: number)
			return "+" .. math.floor(v + 0.5)
		end)
		for i = 1, 5 do
			task.delay(i * 0.09, function()
				if token == mine then
					Sound.play("coin", { pitch = 0.9 + i * 0.06 })
				end
			end)
		end
		local meta = Results.meta
		local nxt = meta and meta.nextUnlock
		local caption = if nxt then "NEXT: " .. tostring(nxt.name):upper() else "+" .. tostring(d.xp or 0) .. " XP"
		Theme.text(poster, "big", caption, 22, Theme.ink, {
			Position = UDim2.fromOffset(304, 398),
			Size = UDim2.fromOffset(330, 28),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local k = if nxt then math.clamp(tonumber(nxt.progress) or 0, 0, 1) else 1
		for i = 1, 14 do
			local seg = Theme.make("Frame", {
				Position = UDim2.fromOffset(306 + (i - 1) * 23, 432),
				Size = UDim2.fromOffset(18, 24),
				Rotation = 12,
				BorderSizePixel = 0,
				BackgroundColor3 = Theme.paperDark,
				Parent = poster,
			})
			Theme.make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = seg })
			if i <= math.floor(k * 14 + 0.5) then
				task.delay(i * 0.045, function()
					seg.BackgroundColor3 = Theme.coral
					Motion.pop(seg, 1.5)
					if token == mine and i % 2 == 0 then
						Sound.play("tick", { pitch = 0.8 + i * 0.05, vol = 0.5 })
					end
				end)
			end
		end
	end)
	local extra = {}
	for _, l in d.lines or {} do
		table.insert(extra, tostring(l))
	end
	if d.box then
		table.insert(extra, 1, "New gear box!")
	end
	if #extra > 0 then
		task.delay(1.7, function()
			if token ~= mine then
				return
			end
			local t = Theme.text(poster, "marker", table.concat(extra, "   ", 1, math.min(#extra, 2)), 24, tone, {
				Position = UDim2.fromOffset(60, 474),
				Size = UDim2.fromOffset(580, 34),
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			Motion.enter(t, 0.5, 5, 0.6)
			if d.box then
				Sound.play("special")
			end
		end)
	end
	task.delay(math.max(3, (tonumber(d.next) or 5) - 0.3), function()
		if token == mine then
			close()
		end
	end)
end

return Results
