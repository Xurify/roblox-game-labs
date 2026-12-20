--!strict
-- Client-side visual effects: tracers, arcing mortar shells, lightning arcs,
-- block pop/shear callouts, Colossus telegraph rings/beams, hitmarkers & screen hurt flash.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UiKit = require(script.Parent.UiKit)

local Fx = {}

local fxFolder: Folder? = nil
local onShake: ((number) -> ())? = nil
local onHitmarker: ((boolean) -> ())? = nil
local hurtFrame: Frame? = nil

local function getFxFolder(): Folder
	if fxFolder and fxFolder.Parent then
		return fxFolder
	end
	local f = Instance.new("Folder")
	f.Name = "ClientFx"
	f.Parent = workspace
	fxFolder = f
	return f
end

function Fx.init(gui: ScreenGui, shakeCb: (number) -> (), hitmarkerCb: (boolean) -> ())
	onShake = shakeCb
	onHitmarker = hitmarkerCb
	local hf = Instance.new("Frame")
	hf.Name = "HurtVignette"
	hf.Size = UDim2.fromScale(1, 1)
	hf.BackgroundColor3 = Color3.fromRGB(255, 45, 45)
	hf.BackgroundTransparency = 1
	hf.BorderSizePixel = 0
	hf.ZIndex = 1
	hf.Parent = gui
	hurtFrame = hf
end

local function makeFxPart(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = mat or Enum.Material.Neon
	p.Color = color
	p.Size = size
	p.CFrame = cf
	if shape then
		p.Shape = shape
	end
	p.Parent = getFxFolder()
	return p
end

local function tracer(fromPos: Vector3, toPos: Vector3, color: Color3, width: number)
	local diff = toPos - fromPos
	local len = diff.Magnitude
	if len < 0.1 then
		return
	end
	local cf = CFrame.lookAt(fromPos + diff * 0.5, toPos)
	local beam = makeFxPart(Vector3.new(width, width, len), cf, color, Enum.Material.Neon)
	beam.Transparency = 0.05
	TweenService:Create(
		beam,
		TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Transparency = 1, Size = Vector3.new(width * 0.2, width * 0.2, len) }
	):Play()
	Debris:AddItem(beam, 0.18)
end

local function lobShell(fromPos: Vector3, toPos: Vector3, flight: number)
	local shell = makeFxPart(
		Vector3.new(1.4, 1.4, 1.4),
		CFrame.new(fromPos),
		Color3.fromRGB(255, 175, 55),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	local start = os.clock()
	local dur = math.max(0.2, flight)
	local peak = math.clamp((toPos - fromPos).Magnitude * 0.28, 12, 48)
	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - start) / dur, 0, 1)
		local p = fromPos:Lerp(toPos, t) + Vector3.new(0, 4 * peak * t * (1 - t), 0)
		shell.CFrame = CFrame.new(p)
		if t >= 1 then
			if conn then
				conn:Disconnect()
			end
			shell:Destroy()
		end
	end)
end

local function zapArc(fromPos: Vector3, toPos: Vector3)
	local mid = fromPos:Lerp(toPos, 0.5) + Vector3.new(math.random(-2, 2), math.random(-1, 2), math.random(-2, 2))
	tracer(fromPos, mid, Color3.fromRGB(200, 120, 255), 0.45)
	tracer(mid, toPos, Color3.fromRGB(220, 160, 255), 0.45)
end

local function boom(pos: Vector3, radius: number)
	local sphere = makeFxPart(
		Vector3.new(2, 2, 2),
		CFrame.new(pos),
		Color3.fromRGB(255, 140, 45),
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	sphere.Transparency = 0.2
	local endSize = Vector3.new(radius * 2, radius * 2, radius * 2)
	TweenService:Create(
		sphere,
		TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = endSize, Transparency = 1 }
	):Play()
	Debris:AddItem(sphere, 0.36)
	local cam = workspace.CurrentCamera
	if cam and onShake then
		local dist = (cam.CFrame.Position - pos).Magnitude
		if dist < 160 then
			onShake(math.clamp((1 - dist / 160) * (radius * 0.08), 0.2, 2.2))
		end
	end
end

local function popBlock(pos: Vector3, color: Color3, cell: number)
	local ring =
		makeFxPart(Vector3.new(cell, cell, cell), CFrame.new(pos), color, Enum.Material.Neon, Enum.PartType.Ball)
	ring.Transparency = 0.25
	TweenService:Create(
		ring,
		TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(cell * 3, cell * 3, cell * 3), Transparency = 1 }
	):Play()
	Debris:AddItem(ring, 0.25)
end

local function spark(pos: Vector3)
	local p = makeFxPart(Vector3.new(0.6, 0.6, 0.6), CFrame.new(pos), Color3.fromRGB(255, 220, 120), Enum.Material.Neon)
	TweenService:Create(p, TweenInfo.new(0.15), { Transparency = 1, Size = Vector3.new(1.5, 1.5, 1.5) }):Play()
	Debris:AddItem(p, 0.18)
end

local function floatingCallout(pos: Vector3, text: string, color: Color3, big: boolean)
	local anchor = makeFxPart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos), color)
	anchor.Transparency = 1
	local bb = Instance.new("BillboardGui")
	bb.Size = if big then UDim2.fromOffset(180, 46) else UDim2.fromOffset(96, 30)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 320
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBlack
	lbl.TextScaled = true
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.2
	lbl.Text = text
	lbl.Parent = bb
	bb.Parent = anchor
	TweenService:Create(
		anchor,
		TweenInfo.new(if big then 1.0 else 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = CFrame.new(pos + Vector3.new(0, if big then 8 else 4, 0)) }
	):Play()
	TweenService
		:Create(lbl, TweenInfo.new(if big then 1.0 else 0.6), { TextTransparency = 1, TextStrokeTransparency = 1 })
		:Play()
	Debris:AddItem(anchor, if big then 1.05 else 0.65)
end

local function telegraph(kind: string, a: Vector3, b: any, windup: number)
	local dur = math.max(0.4, windup)
	if kind == "ring" and type(b) == "number" then
		local r = b :: number
		local disk = makeFxPart(
			Vector3.new(0.4, r * 2, r * 2),
			CFrame.new(a + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromRGB(255, 50, 40),
			Enum.Material.Neon,
			Enum.PartType.Cylinder
		)
		disk.Transparency = 0.65
		TweenService:Create(
			disk,
			TweenInfo.new(dur, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
			{ Transparency = 0.2, Color = Color3.fromRGB(255, 190, 50) }
		):Play()
		Debris:AddItem(disk, dur + 0.05)
	elseif kind == "beam" and typeof(b) == "Vector3" then
		local toPos = b :: Vector3
		local diff = toPos - a
		local len = math.max(1, diff.Magnitude)
		local line = makeFxPart(
			Vector3.new(1.1, 1.1, len),
			CFrame.lookAt(a + diff * 0.5, toPos),
			Color3.fromRGB(255, 40, 40),
			Enum.Material.Neon
		)
		line.Transparency = 0.55
		TweenService:Create(
			line,
			TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Transparency = 0.1, Size = Vector3.new(3.2, 3.2, len) }
		):Play()
		Debris:AddItem(line, dur + 0.05)
	end
end

local function flashHurt()
	local hf = hurtFrame
	if hf == nil then
		return
	end
	hf.BackgroundTransparency = 0.78
	TweenService:Create(hf, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundTransparency = 1,
	}):Play()
	if onShake then
		onShake(0.45)
	end
end

function Fx.handleBatch(batch: any)
	if type(batch) ~= "table" then
		return
	end
	for _, item in batch :: { { any } } do
		if type(item) == "table" then
			local kind = item[1]
			if kind == "tr" and typeof(item[2]) == "Vector3" and typeof(item[3]) == "Vector3" then
				local col = if typeof(item[4]) == "Color3" then item[4] :: Color3 else UiKit.Colors.Amber
				local w = if type(item[5]) == "number" then item[5] :: number else 0.3
				tracer(item[2] :: Vector3, item[3] :: Vector3, col, w)
			elseif kind == "lob" and typeof(item[2]) == "Vector3" and typeof(item[3]) == "Vector3" then
				lobShell(item[2] :: Vector3, item[3] :: Vector3, if type(item[4]) == "number" then item[4] else 0.8)
			elseif kind == "zap" and typeof(item[2]) == "Vector3" and typeof(item[3]) == "Vector3" then
				zapArc(item[2] :: Vector3, item[3] :: Vector3)
			elseif kind == "boom" and typeof(item[2]) == "Vector3" then
				boom(item[2] :: Vector3, if type(item[3]) == "number" then item[3] else 10)
			elseif kind == "pop" and typeof(item[2]) == "Vector3" then
				local col = if typeof(item[3]) == "Color3" then item[3] :: Color3 else UiKit.Colors.Amber
				local cell = if type(item[4]) == "number" then item[4] :: number else 2
				popBlock(item[2] :: Vector3, col, cell)
			elseif kind == "spark" and typeof(item[2]) == "Vector3" then
				spark(item[2] :: Vector3)
			elseif kind == "shed" and typeof(item[2]) == "Vector3" and type(item[3]) == "number" then
				local n = item[3] :: number
				if n >= 2 then
					floatingCallout(item[2] :: Vector3, `SHEARED x{n}!`, UiKit.Colors.Gold, true)
					local shake = onShake
					if shake then
						shake(0.65)
					end
				end
			elseif kind == "hm" and typeof(item[2]) == "Vector3" and type(item[3]) == "number" then
				local broke = item[4] == true
				floatingCallout(
					item[2] :: Vector3,
					tostring(item[3]),
					if broke then UiKit.Colors.Gold else UiKit.Colors.Text,
					broke
				)
				local hm = onHitmarker
				if hm then
					hm(broke)
				end
				local shake = onShake
				if shake then
					shake(if broke then 0.35 else 0.14)
				end
			elseif kind == "hurt" then
				flashHurt()
			elseif kind == "telegraph" and type(item[2]) == "string" and typeof(item[3]) == "Vector3" then
				telegraph(
					item[2] :: string,
					item[3] :: Vector3,
					item[4],
					if type(item[5]) == "number" then item[5] else 1.4
				)
			end
		end
	end
end

return Fx
