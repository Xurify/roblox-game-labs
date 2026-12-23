--!strict
-- Camera 2: while the show goes on without you, the studio follows whoever sent you out.
local Hud = require(script.Parent.Hud)
local Lens = require(script.Parent.Lens)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Ui = require(script.Parent.Ui)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Camera2 = {}
local new, label = Ui.new, Ui.label
local off, V3 = UDim2.fromOffset, Vector3.new
local player = Players.LocalPlayer
local on = false

local function rootOf(model: Model?): BasePart?
	local root = model and model.Parent and model:FindFirstChild("HumanoidRootPart")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	return if root and root:IsA("BasePart") and not (hum and hum.Health <= 0) then root else nil
end

local function cast(): { Model }
	local list: { Model } = {}
	local folder = Workspace:FindFirstChild("MatchRuntime")
	for _, m in if folder then folder:GetChildren() else {} do
		if m:IsA("Model") and m:GetAttribute("ContestantId") and m.Name ~= "Stagehand" and rootOf(m) then
			table.insert(list, m)
		end
	end
	for _, pl in Players:GetPlayers() do
		if pl ~= player and pl:GetAttribute("InMatch") == true and pl.Character and rootOf(pl.Character) then
			table.insert(list, pl.Character)
		end
	end
	return list
end

local function nearest(at: Vector3, but: Model?): (Model?, number)
	local best: Model?, bd = nil, math.huge
	for _, m in cast() do
		local r = rootOf(m)
		local d = if r then (r.Position - at).Magnitude else math.huge
		if m ~= but and d < bd then
			best, bd = m, d
		end
	end
	return best, bd
end

-- Runs until the show ends, the viewer walks off, or `busy` says another screen needs the lens.
-- `settle` hands the lens back to the viewer.
function Camera2.start(first: Model?, busy: () -> boolean, settle: () -> ())
	if on then
		return
	end
	on = true
	local cam = Workspace.CurrentCamera :: Camera
	local star = if rootOf(first) then first else (nearest(cam.Focus.Position))
	if not star then
		on = false
		return
	end
	local gui = Screen.layer("Camera2", 21, true)
	local compact = Screen.compact()
	local plate: Frame = new("Frame", gui, {
		Name = "Plate",
		-- on a phone the announcements use the row above
		Position = off(16, if compact then 98 else 64),
		Size = off(260, 122),
		BackgroundTransparency = 1,
	})
	local k = Instance.new("UIScale")
	k.Scale = if compact then 0.94 else math.max(0.9, Screen.scale())
	k.Parent = plate
	local card: Frame = new("Frame", plate, {
		Size = off(260, 46),
		BackgroundColor3 = P.ChocolateDark,
		Corner = 12,
		Stroke = { P.Cream, 3 },
		ClipsDescendants = true,
	})
	new("Frame", card, { Position = off(14, 16), Size = off(14, 14), BackgroundColor3 = P.Tomato, Corner = 7 })
	local title = label(
		card,
		"",
		21,
		P.Cream,
		{ font = Ui.Display, pos = off(38, 2), size = UDim2.new(1, -46, 1, -2), align = "left" }
	)
	local leave = false
	Ui.button(plate, {
		name = "LeaveCamera2",
		text = "Back to the lot",
		color = P.Teal,
		size = off(260, 60),
		pos = off(0, 58),
		px = 24,
		radius = 14,
		on = function()
			leave = true
		end,
	})
	Motion.enter(plate, 0.6, 4, 0.55)

	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 62
	local root = rootOf(star) :: BasePart
	local focus = root.Position
	local dir = -root.CFrame.LookVector * V3(1, 0, 1)
	local seenAt, clearAt, rivalAt, handsOff = os.clock(), 0, 0, false
	local cachedFoe: Model? = nil
	local function name(m: Model)
		title.Text = "CAMERA 2  " .. string.upper((m.Name:gsub("^Co%-Star ", "")))
		-- the longest names still fit the card
		title.TextSize = math.clamp(math.floor(335 / #title.Text), 16, 21)
	end
	name(star)
	while not leave and not busy() and Hud.match().phase == "live" and player:GetAttribute("Eliminated") == true do
		local dt = RunService.RenderStepped:Wait()
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local walking = hum ~= nil and hum.MoveDirection.Magnitude > 0.4
		-- keys still held from the fight do not count as walking off
		if not walking then
			handsOff = true
		elseif handsOff then
			break
		end
		local now = os.clock()
		local r = rootOf(star)
		if r then
			seenAt = now
			if now >= rivalAt then
				rivalAt = now + 0.15
				cachedFoe = nearest(r.Position, star)
			end
			local fr = rootOf(cachedFoe)
			local far = if fr then (fr.Position - r.Position).Magnitude else math.huge
			local aim = r.Position
			if fr and far < 26 then
				aim = r.Position:Lerp(fr.Position, 0.4)
				-- side-on, so both fighters are in the picture
				local side = ((fr.Position - r.Position) * V3(1, 0, 1)):Cross(V3(0, 1, 0))
				if side.Magnitude > 0.5 then
					side = side.Unit
					dir = dir:Lerp(if side:Dot(dir) < 0 then -side else side, math.min(1, dt * 1.6))
				end
			else
				dir = dir:Lerp(-r.CFrame.LookVector * V3(1, 0, 1), math.min(1, dt * 0.8))
			end
			focus = focus:Lerp(aim, math.min(1, dt * 5))
		elseif now - seenAt > 1.1 then
			-- they went out too: cut to whoever is closest to where it happened
			local nextStar = nearest(focus)
			local nr = rootOf(nextStar)
			if not nextStar or not nr then
				break
			end
			star, focus, cachedFoe, rivalAt = nextStar, nr.Position, nil, 0
			name(nextStar)
		end
		local back = if dir.Magnitude > 0.05 then dir.Unit else V3(0, 0, 1)
		cam.CFrame = CFrame.lookAt(focus + back * 17 + V3(0, 8, 0), focus + V3(0, 1, 0))
		if now > clearAt then
			clearAt = now + 0.12
			Lens.through(focus + V3(0, 1, 0), { star :: Instance })
		end
	end
	gui:Destroy()
	-- when the show has ended the results take the lens from here
	if Hud.match().phase == "live" then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
		settle()
	end
	on = false
end

function Camera2.rolling(): boolean
	return on
end

return Camera2
