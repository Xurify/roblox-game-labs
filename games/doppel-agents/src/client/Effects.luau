--!strict
-- Client-side pings: exposure and carrier silhouettes, tripwire beacons.

local TweenService = game:GetService("TweenService")

local Effects = {}

type ActivePing = {
	instance: Instance,
	expiresAt: number,
}

local pings: { ActivePing } = {}

local PingColors: { [string]: Color3 } = {
	exposed = Color3.fromRGB(255, 65, 65),
	carrier = Color3.fromRGB(255, 200, 55),
	tranq = Color3.fromRGB(95, 225, 255),
	tripwire = Color3.fromRGB(255, 130, 60),
}

function Effects.showPing(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local duration = if type(payload.duration) == "number" then payload.duration else 3
	local kind = if type(payload.kind) == "string" then payload.kind else "exposed"
	local color = PingColors[kind] or Color3.fromRGB(255, 80, 80)

	local model = payload.model
	if typeof(model) == "Instance" and model:IsA("Model") and model.Parent then
		local highlight = Instance.new("Highlight")
		highlight.Name = "SpyPing"
		highlight.FillColor = color
		highlight.FillTransparency = 0.55
		highlight.OutlineColor = Color3.new(1, 1, 1)
		highlight.OutlineTransparency = 0.05
		highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		highlight.Adornee = model
		highlight.Parent = model
		table.insert(pings, { instance = highlight, expiresAt = os.clock() + duration })
		return
	end

	if type(payload.pos) == "table" and #payload.pos == 3 then
		local marker = Instance.new("Part")
		marker.Name = "PingBeacon"
		marker.Anchored = true
		marker.CanCollide = false
		marker.Size = Vector3.new(1.4, 10, 1.4)
		marker.Color = color
		marker.Material = Enum.Material.Neon
		marker.Transparency = 0.5
		marker.CFrame = CFrame.new(payload.pos[1], payload.pos[2] + 5, payload.pos[3])
		marker.Parent = workspace
		table.insert(pings, { instance = marker, expiresAt = os.clock() + duration })
	end
end

-- The perfect vanish: for a breath the whole ball turns into the poster. Everyone is a black cut-out,
-- the guard who lost you is red, and only you are lit.
function Effects.tableau(mine: Model?, crowd: { Model }, guard: Model?)
	local Lighting = game:GetService("Lighting")
	local camera = workspace.CurrentCamera
	if not (mine and camera) then
		return
	end
	local near: { { model: Model, far: number } } = {}
	for _, m in crowd do
		if m ~= mine and m.Parent then
			local p = m:GetPivot().Position
			local _, seen = camera:WorldToViewportPoint(p)
			if seen then
				table.insert(near, { model = m, far = (p - camera.CFrame.Position).Magnitude })
			end
		end
	end
	table.sort(near, function(a: { model: Model, far: number }, b: { model: Model, far: number })
		return a.far < b.far
	end)
	local made: { Highlight } = {}
	local function paint(m: Model, color: Color3, top: boolean)
		local h = Instance.new("Highlight")
		h.Name = "Tableau"
		h.FillColor = color
		h.FillTransparency = 0
		h.OutlineTransparency = if top then 0 else 1
		h.OutlineColor = Color3.fromRGB(244, 232, 208)
		h.DepthMode = if top then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
		h.Adornee = m
		h.Parent = m
		table.insert(made, h)
	end
	paint(mine, Color3.fromRGB(240, 170, 40), true)
	for i = 1, math.min(#near, 22) do
		local m = near[i].model
		paint(m, if m == guard then Color3.fromRGB(200, 40, 44) else Color3.fromRGB(16, 12, 20), false)
	end
	local wash = Instance.new("ColorCorrectionEffect")
	wash.Name = "Tableau"
	wash.Saturation = -1
	wash.Contrast = 0.05
	wash.Brightness = 0.14
	wash.TintColor = Color3.fromRGB(196, 48, 66)
	wash.Parent = Lighting
	task.delay(1.15, function()
		local info = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService
			:Create(wash, info, { Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) })
			:Play()
		for _, h in made do
			TweenService:Create(h, info, { FillTransparency = 1, OutlineTransparency = 1 }):Play()
		end
		task.wait(0.4)
		wash:Destroy()
		for _, h in made do
			h:Destroy()
		end
	end)
end

function Effects.stepPings()
	local now = os.clock()
	for i = #pings, 1, -1 do
		if now >= pings[i].expiresAt then
			if pings[i].instance.Parent then
				pings[i].instance:Destroy()
			end
			table.remove(pings, i)
		end
	end
end

return Effects
