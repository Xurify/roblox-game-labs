--!strict
-- Client-side pings: exposure and carrier silhouettes, tripwire beacons.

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
