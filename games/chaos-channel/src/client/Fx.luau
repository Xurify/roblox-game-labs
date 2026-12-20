--!strict
-- Client-side polish and zero-network-cost FX:
--   • Glowing footprints behind every contestant model (7 s lifetime, outfit colour)
--   • Procedural limb swing on BlockRig bots
--   • Prismatic mutation hue cycling
--   • Hit-stop flash + micro camera kick + floating damage/loot numbers
--   • Toast stack and server-wide announcement banner
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Ui = require(script.Parent.Ui)

local Fx = {}

local toastHost: Frame
local bannerFrame: Frame
local bannerLabel: TextLabel
local hitFlash: Frame
local fxFolder: Folder
local lastStep: { [Model]: Vector3 } = {}
local stepSide: { [Model]: number } = {}
local swingTime = 0
local kickPower = 0
local prismaticHue = 0

local function outfitColor(model: Model): Color3
	local id = model:GetAttribute("Outfit")
	local def = if type(id) == "string" then (Config.Outfits :: any)[id] else nil
	if def then
		return Color3.new(def.color[1], def.color[2], def.color[3])
	end
	return Color3.fromRGB(255, 200, 90)
end

local function stampPrint(model: Model, pos: Vector3, forward: Vector3)
	local side = stepSide[model] or 1
	stepSide[model] = -side
	local right = forward:Cross(Vector3.new(0, 1, 0))
	if right.Magnitude < 0.05 then
		right = Vector3.new(1, 0, 0)
	else
		right = right.Unit
	end
	local p = Instance.new("Part")
	p.Name = "Footprint"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = outfitColor(model)
	p.Transparency = 0.25
	p.Size = Vector3.new(0.75, 0.12, 1.3)
	p.CFrame = CFrame.lookAt(
		pos + right * (side * 0.65) - Vector3.new(0, 2.75, 0),
		pos + right * (side * 0.65) + forward - Vector3.new(0, 2.75, 0)
	)
	p.Parent = fxFolder
	TweenService:Create(p, TweenInfo.new(7, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
	Debris:AddItem(p, 7.1)
end

local function animateBlockRig(model: Model, moving: boolean, t: number)
	local torso = model:FindFirstChild("Torso")
	if not torso then
		return
	end
	local speed = if moving then 10 else 2
	local amp = if moving then 0.55 else 0.06
	local phase = math.sin(t * speed) * amp
	local ls = torso:FindFirstChild("Left Shoulder") :: Motor6D?
	local rs = torso:FindFirstChild("Right Shoulder") :: Motor6D?
	local lh = torso:FindFirstChild("Left Hip") :: Motor6D?
	local rh = torso:FindFirstChild("Right Hip") :: Motor6D?
	if ls then
		ls.Transform = CFrame.Angles(phase, 0, 0)
	end
	if rs then
		rs.Transform = CFrame.Angles(-phase, 0, 0)
	end
	if lh then
		lh.Transform = CFrame.Angles(-phase, 0, 0)
	end
	if rh then
		rh.Transform = CFrame.Angles(phase, 0, 0)
	end
end

function Fx.toast(text: string, colorKind: string?)
	if not toastHost then
		return
	end
	local col = if colorKind == "gold" or colorKind == "mutation"
		then Ui.Palette.gold
		elseif colorKind == "prime" or colorKind == "unlock" or colorKind == "director" then Ui.Palette.pink
		elseif colorKind == "good" then Ui.Palette.mint
		elseif colorKind == "bad" then Ui.Palette.danger
		elseif colorKind == "elim" then Ui.Palette.orange
		else Ui.Palette.cyan
	local card = Ui.frame(toastHost, UDim2.new(1, 0, 0, 38), nil, Ui.Palette.bg, 0.1)
	Ui.corner(card, 10)
	Ui.stroke(card, col, 1.5, 0.15)
	Ui.label(
		card,
		text,
		UDim2.new(1, -18, 1, 0),
		UDim2.fromOffset(9, 0),
		13,
		Ui.Palette.text,
		Enum.Font.GothamBold,
		Enum.TextXAlignment.Center
	)
	task.delay(3.4, function()
		if card.Parent then
			TweenService:Create(card, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			task.delay(0.4, function()
				card:Destroy()
			end)
		end
	end)
end

function Fx.announce(text: string, colorKind: string?)
	if not bannerFrame then
		return
	end
	local col = if colorKind == "mutation" or colorKind == "gold"
		then Ui.Palette.gold
		elseif colorKind == "prime" then Ui.Palette.pink
		elseif colorKind == "elim" then Ui.Palette.orange
		else Ui.Palette.cyan
	bannerLabel.Text = text
	bannerLabel.TextColor3 = col
	bannerFrame.Visible = true
	bannerFrame.Position = UDim2.new(0.5, -240, 0, 138)
	local stamp = os.clock()
	bannerFrame:SetAttribute("Stamp", stamp)
	task.delay(4.2, function()
		if bannerFrame and bannerFrame:GetAttribute("Stamp") == stamp then
			bannerFrame.Visible = false
		end
	end)
end

function Fx.popup(pos: Vector3, text: string, color: Color3)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.CFrame = CFrame.new(pos)
	part.Parent = fxFolder
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(140, 36)
	bb.AlwaysOnTop = true
	bb.Parent = part
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Text = text
	lbl.TextScaled = true
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.25
	lbl.Parent = bb
	TweenService:Create(part, TweenInfo.new(0.95, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0)),
	}):Play()
	Debris:AddItem(part, 1.05)
end

function Fx.hit(payload: { [string]: any })
	local pos = payload.pos
	local amt = payload.amount or 0
	if typeof(pos) == "Vector3" then
		local col = if payload.taken then Ui.Palette.danger else Ui.Palette.gold
		Fx.popup(pos + Vector3.new(0, 3.2, 0), `-{amt}`, col)
	end
	if payload.confirm then
		-- 60 ms hit-stop flash + micro camera kick
		hitFlash.BackgroundColor3 = Color3.fromRGB(255, 240, 180)
		hitFlash.BackgroundTransparency = 0.8
		kickPower = 0.45
		task.delay(0.06, function()
			hitFlash.BackgroundTransparency = 1
		end)
	elseif payload.taken then
		hitFlash.BackgroundColor3 = Color3.fromRGB(255, 60, 75)
		hitFlash.BackgroundTransparency = 0.72
		kickPower = 0.75
		TweenService:Create(hitFlash, TweenInfo.new(0.22), { BackgroundTransparency = 1 }):Play()
	end
end

function Fx.init()
	local root = Ui.gui()
	fxFolder = Workspace:FindFirstChild("ClientFx") :: Folder? or Instance.new("Folder")
	fxFolder.Name = "ClientFx"
	fxFolder.Parent = Workspace

	hitFlash = Ui.frame(root, UDim2.fromScale(1, 1), UDim2.new(), Color3.new(1, 1, 1), 1)
	hitFlash.ZIndex = 10

	bannerFrame = Ui.frame(root, UDim2.fromOffset(480, 44), UDim2.new(0.5, -240, 0, 138), Ui.Palette.bg, 0.08)
	Ui.corner(bannerFrame, 12)
	Ui.stroke(bannerFrame, Ui.Palette.gold, 2, 0.2)
	bannerFrame.Visible = false
	bannerLabel = Ui.label(
		bannerFrame,
		"",
		UDim2.new(1, -20, 1, 0),
		UDim2.fromOffset(10, 0),
		15,
		Ui.Palette.gold,
		Enum.Font.FredokaOne,
		Enum.TextXAlignment.Center
	)

	toastHost = Ui.frame(root, UDim2.fromOffset(300, 220), UDim2.fromOffset(12, 138), Ui.Palette.bg, 1)
	Ui.list(toastHost, Enum.FillDirection.Vertical, 6)

	RunService.RenderStepped:Connect(function(dt)
		swingTime += dt
		prismaticHue = (prismaticHue + dt * 0.35) % 1
		local cam = Workspace.CurrentCamera
		if cam and kickPower > 0.01 then
			cam.CFrame = cam.CFrame
				* CFrame.new((math.random() - 0.5) * kickPower, (math.random() - 0.5) * kickPower, 0)
			kickPower *= math.max(0, 1 - dt * 14)
		end

		local matchFolder = Workspace:FindFirstChild("MatchRuntime")
		local targets: { Model } = {}
		if matchFolder then
			for _, child in matchFolder:GetChildren() do
				if child:IsA("Model") and child:FindFirstChild("HumanoidRootPart") then
					table.insert(targets, child)
				end
			end
		end
		for _, pl in Players:GetPlayers() do
			if pl.Character and pl:GetAttribute("InMatch") and not pl:GetAttribute("IsDirector") then
				table.insert(targets, pl.Character)
			end
		end

		for _, m in targets do
			local rootPart = m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if rootPart then
				local prev = lastStep[m]
				local pos = rootPart.Position
				local moving = false
				if not prev then
					lastStep[m] = pos
				else
					local dist = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(prev.X, 0, prev.Z)).Magnitude
					moving = dist > 0.08
					if dist >= 4.2 then
						lastStep[m] = pos
						stampPrint(m, pos, rootPart.CFrame.LookVector)
					end
				end
				if m:GetAttribute("BlockRig") then
					animateBlockRig(m, moving, swingTime)
				end
			end
			local costume = m:FindFirstChild("Costume")
			if costume and costume:GetAttribute("Prismatic") then
				local hl = costume:FindFirstChildOfClass("Highlight")
				if hl then
					hl.FillColor = Color3.fromHSV(prismaticHue, 0.75, 1)
				end
			end
		end
		-- Prune stale models from footprint tracker
		for m in lastStep do
			if not m.Parent then
				lastStep[m] = nil
				stepSide[m] = nil
			end
		end
	end)
end

return Fx
