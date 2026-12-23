--!strict
-- Lamps: keeps only the lights near the camera burning, and lets only the closest two cast shadows.
local Lamps = {}

type Lamp = {
	light: Light,
	at: Vector3,
	on: () -> boolean,
	shadows: boolean,
	base: number,
	level: number,
	flicker: number,
}
local lamps: { [Lamp]: boolean } = {}
Lamps.maxLit = 12
Lamps.maxShadows = 2

-- Each house (Hub, Willow, Manor, Tiny) is an enclosed building; only parts in the camera's
-- current building need to cast shadows into the sun/lamp shadow maps.
local function zoneOf(p: Vector3): string
	if p.Z < 95 then
		return "Hub"
	elseif p.X > 100 then
		return "Manor"
	elseif p.X < -100 then
		return "Tiny"
	else
		return "Willow"
	end
end
Lamps.zoneOf = zoneOf

local activeZone = "Hub"
local shadowZones: { [string]: { [BasePart]: boolean } } = {
	Hub = {},
	Willow = {},
	Manor = {},
	Tiny = {},
}

function Lamps.shadowPart(part: BasePart, at: Vector3): () -> ()
	local z = zoneOf(at)
	local bucket = shadowZones[z]
	bucket[part] = true
	part.CastShadow = z == activeZone
	return function()
		bucket[part] = nil
	end
end

function Lamps.add(light: Light, at: Vector3, shadows: boolean, flicker: number?, on: (() -> boolean)?): () -> ()
	local lamp: Lamp = {
		light = light,
		at = at,
		shadows = shadows,
		base = light.Brightness,
		level = 0,
		flicker = flicker or 0,
		on = on or function()
			return true
		end,
	}
	light.Enabled = false
	light.Shadows = false
	lamps[lamp] = true
	return function()
		lamps[lamp] = nil
	end
end

task.spawn(function()
	local clock = 0
	local lit: { [Lamp]: boolean } = {}
	while true do
		local dt = task.wait(0.05)
		clock -= dt
		local camera = workspace.CurrentCamera
		if not camera then
			continue
		end
		if clock <= 0 then
			clock = 0.25
			local camPos = camera.CFrame.Position
			local nextZone = zoneOf(camPos)
			if nextZone ~= activeZone then
				local oldBucket = shadowZones[activeZone]
				for part in oldBucket do
					if part.Parent then
						part.CastShadow = false
					else
						oldBucket[part] = nil
					end
				end
				activeZone = nextZone
				local newBucket = shadowZones[activeZone]
				for part in newBucket do
					if part.Parent then
						part.CastShadow = true
					else
						newBucket[part] = nil
					end
				end
			end
			local eye = (camera.CFrame * CFrame.new(0, 0, -8)).Position
			local list: { Lamp } = {}
			local rank: { [Lamp]: number } = {}
			for lamp: Lamp in lamps do
				local far = (lamp.at - eye).Magnitude
				-- a lamp whose light cannot reach the view must not take the place of one seen through a door
				local rel = camera.CFrame:PointToObjectSpace(lamp.at)
				local reach = (lamp.light :: any).Range :: number
				local side = math.sqrt(rel.X * rel.X + rel.Y * rel.Y)
				if far < 150 and rel.Z < reach * 0.7 and side < math.max(0, -rel.Z) * 1.5 + reach then
					rank[lamp] = far - reach
					table.insert(list, lamp)
				end
			end
			table.sort(list, function(a: Lamp, b: Lamp)
				return rank[a] < rank[b]
			end)
			local next: { [Lamp]: boolean } = {}
			local shadows = 0
			for i, lamp in list do
				if i > Lamps.maxLit then
					break
				end
				next[lamp] = true
				local cast = lamp.shadows and shadows < Lamps.maxShadows
				if cast then
					shadows += 1
				end
				if lamp.light.Shadows ~= cast then
					lamp.light.Shadows = cast
				end
			end
			for lamp in lit do
				if not next[lamp] then
					lamp.light.Enabled = false
					lamp.level = 0
				end
			end
			lit = next
		end
		local t = os.clock()
		for lamp in lit do
			local goal = if lamp.on() then 1 else 0
			local prev = lamp.level
			if math.abs(goal - prev) > 0.004 then
				lamp.level = prev + (goal - prev) * math.min(1, dt * 7)
				if math.abs(goal - lamp.level) <= 0.004 then
					lamp.level = goal
				end
			elseif lamp.flicker == 0 then
				continue
			end
			local wave = 1
			if lamp.flicker > 0 then
				wave += (math.noise(t * 3.1, lamp.at.X * 0.37, lamp.at.Z * 0.21) + math.noise(t * 9, lamp.at.Z) * 0.4) * lamp.flicker
			end
			lamp.light.Brightness = lamp.base * lamp.level * wave
			local wantOn = lamp.level > 0.02
			if lamp.light.Enabled ~= wantOn then
				lamp.light.Enabled = wantOn
			end
		end
	end
end)

return Lamps
