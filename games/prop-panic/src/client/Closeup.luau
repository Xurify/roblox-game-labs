--!strict
-- Closeup: the moment everybody talks about. He leans in and sniffs while the camera drops to the floor
-- beside you: your eyes go wide, squeeze shut, peek once, and he shuffles off again.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Collector = require(script.Parent.House.Collector)
local Critters = require(script.Parent.House.Critters)
local Mood = require(script.Parent.House.Mood)
local Motion = require(script.Parent.Kit.Motion)
local Signs = require(script.Parent.UI.Signs)

local Closeup = {}
Closeup.active = false
-- true while the player is a still, free toy; the client main script keeps it fresh
Closeup.allowed = false

local V3 = Vector3.new
local IN, OUT = 0.55, 0.45
local mode = "off" -- off, on, leaving
local since = 0
local home = CFrame.new()
local seat = CFrame.new()
local shot = CFrame.new()
local push = Vector3.zero
local last = CFrame.new()
local key: PointLight? = nil
local rim: PointLight? = nil
local keyPart: Part? = nil
local rimPart: Part? = nil
local lens: DepthOfFieldEffect? = nil
local usedAt = 0
local relief = 0
local side = 1
local back = -2.6
local sneezed = -10
local tick0 = 0
local cleared: { BasePart } = {}

local function lampPart(color: Color3, range: number): (Part, PointLight)
	local p = Instance.new("Part")
	p.Size = V3(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = 0
	l.Shadows = false
	l.Parent = p
	p.Parent = workspace
	return p, l
end

local function smooth(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

-- closest distance from a point to a turned box
local function gapTo(p: BasePart, at: Vector3): number
	local l = p.CFrame:PointToObjectSpace(at)
	local h = p.Size / 2
	local x = math.max(math.abs(l.X) - h.X, 0)
	local y = math.max(math.abs(l.Y) - h.Y, 0)
	local z = math.max(math.abs(l.Z) - h.Z, 0)
	return math.sqrt(x * x + y * y + z * z)
end

-- Strikes the set: small things standing between the lens and the actors step aside for a moment.
local function strike(from: Vector3, prop: Vector3, him: Vector3, c: Critters.Critter)
	local actors = Collector.folder
	local me: { [Instance]: boolean } = { [c.body] = true }
	for _, set in { c.eyes, c.lids, c.feet } do
		for _, p in set do
			me[p] = true
		end
	end
	for _, d in workspace:GetDescendants() do
		if
			d:IsA("BasePart")
			and d.Transparency < 1
			and math.max(d.Size.X, d.Size.Y, d.Size.Z) < 15
			and (d.Position - from).Magnitude < 22
			and not d:IsDescendantOf(actors)
			and not me[d]
			and not d:IsDescendantOf(c.body)
		then
			for _, goal in { prop, him + V3(0, 3, 0) } do
				local hit = false
				for i = 0, 4 do
					local k = i / 4 * 0.7
					if gapTo(d, from:Lerp(goal, k)) < 1.5 - k then
						hit = true
						break
					end
				end
				if hit then
					table.insert(cleared, d)
					break
				end
			end
		end
	end
end

local function veil(k: number)
	for _, p in cleared do
		p.LocalTransparencyModifier = k
	end
end

-- the longest clear view from the side, low to the floor; `keep` holds the side already chosen
local function frame(prop: Vector3, him: Vector3, tall: number, keep: boolean?): (CFrame, Vector3, number)
	local chosen = back
	local d = V3(him.X - prop.X, 0, him.Z - prop.Z)
	d = if d.Magnitude > 0.2 then d.Unit else V3(0, 0, 1)
	local across = V3(-d.Z, 0, d.X)
	local look = prop + d * 1.7 + V3(0, 1.9 + tall * 0.45, 0)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip: { Instance } = {}
	for model in Critters.all do
		table.insert(skip, model)
	end
	local me = game:GetService("Players").LocalPlayer
	if me and me.Character then
		table.insert(skip, me.Character)
	end
	params.FilterDescendantsInstances = skip
	local bestAt, best, open = look + across * 6 + V3(0, 2, 0), -math.huge, 0
	-- the side the camera already looks from wins a tie, so the move stays short
	local lean = if (home.Position - prop):Dot(across) >= 0 then 1 else -1
	for _, s in if keep then { side } else { lean, -lean } do
		for _, b in if keep then { back } else { -7, -4.6, -2.6, 0.6 } do
			local want = (across * s * 11.5 + d * b).Unit * 11.8 + V3(0, 0.9, 0)
			local hit = workspace:Raycast(look, want, params)
			-- panelling and curtains stand up to two studs off the wall
			local room = if hit then hit.Distance - 2.3 else want.Magnitude
			local at = look + want.Unit * math.max(room, 2.5)
			local right = want:Cross(V3(0, 1, 0)).Unit
			local tight = 0
			for _, r in { right, -right } do
				local near = workspace:Raycast(at, r * 4, params)
				if near then
					tight += 4 - near.Distance
				end
			end
			-- his right side is the good one: the lantern hangs on the left
			local score = room
				- tight * 1.4
				+ (if s == lean then 0.4 else 0)
				+ (if s < 0 then 2.4 else 0)
				+ (if b < 0 then 0.8 else 0)
			if score > best then
				best, open = score, room - tight * 0.8
				side = s
				chosen = b
				bestAt = at
			end
		end
	end
	if not keep then
		back = chosen
	end
	local cf = CFrame.lookAt(bestAt, look)
	return cf, (look - bestAt).Unit, open
end

local function leave()
	if mode == "on" then
		mode = "leaving"
		since = os.clock()
		seat = last
		Closeup.active = false
		Mood.close = false
		Motion.setFov(70, OUT)
	end
end

local function clean()
	mode = "off"
	Critters.drama = nil
	for _, p in { keyPart, rimPart } do
		if p then
			p:Destroy()
		end
	end
	keyPart, rimPart, key, rim = nil, nil, nil, nil
	veil(0)
	table.clear(cleared)
	if lens then
		lens:Destroy()
		lens = nil
	end
end

local function step()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local now = os.clock()
	if mode == "off" then
		if not Closeup.allowed or now - usedAt < 6 then
			return
		end
		local c = Critters.mine()
		if not c then
			return
		end
		local dist, rig = Collector.nearest(c.at.Position)
		if not rig or rig.sniff < 1 or rig.speed > 2.5 or dist > 9 or (rig.target - c.at.Position).Magnitude > 3.5 then
			return
		end
		home = camera.CFrame
		seat = home
		local open
		shot, push, open = frame(c.at.Position, rig.at.Position, c.face.h * c.scale)
		if open < 6 then
			-- wedged in a corner: the normal camera sees more than a lens pressed to the wallpaper
			usedAt = now - 4.5
			return
		end
		mode = "on"
		since = now
		tick0 = now
		relief = 0
		strike(shot.Position, c.at.Position + V3(0, c.face.h * c.scale * 0.5, 0), rig.at.Position, c)
		Closeup.active = true
		Mood.close = true
		camera.CameraType = Enum.CameraType.Scriptable
		Motion.setFov(50, 0.8)
		keyPart, key = lampPart(Color3.fromRGB(255, 214, 160), 20)
		rimPart, rim = lampPart(Color3.fromRGB(150, 130, 255), 22)
		local blur = Instance.new("DepthOfFieldEffect")
		blur.FocusDistance = (shot.Position - c.at.Position).Magnitude
		blur.InFocusRadius = 9
		blur.FarIntensity = 0
		blur.NearIntensity = 0
		blur.Parent = Lighting
		lens = blur
	end
	if mode == "on" then
		local c = Critters.mine()
		local k = smooth((now - since) / IN)
		last = seat:Lerp(shot + push * math.min(1.6, (now - since) * 0.34), k)
		camera.CFrame = last
		if not c or not Closeup.allowed then
			leave()
			return
		end
		local dist, rig = Collector.nearest(c.at.Position)
		local prop = c.at.Position
		veil(k)
		if rig and rig.sniff == 1 then
			-- he shuffles; the lens slides along so he never stands in front of you
			local fresh, along = frame(prop, rig.at.Position, c.face.h * c.scale, true)
			local ease = 1 - math.exp(-3 * (now - tick0))
			shot = shot:Lerp(fresh, ease)
			push = push:Lerp(along, ease)
		end
		local frameTime = math.min(now - tick0, 0.1)
		tick0 = now
		if rig then
			local him = rig.at.Position
			if keyPart and key then
				keyPart.CFrame = CFrame.new(shot.Position:Lerp((prop + him) / 2, 0.15) + V3(0, 4, 0))
				key.Brightness = 0.55 * k
			end
			if rimPart and rim then
				local behind = (him - shot.Position) * V3(1, 0, 1)
				rimPart.CFrame = CFrame.new(him + behind.Unit * 5 + V3(0, 8, 0))
				rim.Brightness = 1.7 * k
			end
		end
		if lens then
			lens.FarIntensity = 0.45 * k
		end
		-- the performance
		local u = now - since
		if rig and rig.sniff == 1 and dist < 11 then
			local open = if u < 0.95 then 1.55 elseif u > 2.05 and u < 2.4 then 0.5 else 0.07
			Critters.drama = { open = open, size = if u < 0.95 then 1.24 else 1.06, shake = 0.05 }
		else
			if relief == 0 then
				relief = now
				-- he straightens up: widen and tilt with him, so his head stays in the picture
				Motion.setFov(62, 0.55)
				Critters.bump(c.model, 5)
				if now - sneezed > 1.5 then
					Signs.float(prop + V3(0, 3.4, 0), "Phew", Color3.fromRGB(255, 244, 224), nil, 34)
				end
			end
			shot = shot:Lerp(shot * CFrame.Angles(math.rad(3), 0, 0), 1 - math.exp(-3 * frameTime))
			Critters.drama = { open = 1.3, size = 1.15, shake = 0 }
			if now - relief > 0.75 then
				leave()
			end
		end
	elseif mode == "leaving" then
		local k = smooth((now - since) / OUT)
		camera.CFrame = seat:Lerp(home, k)
		veil(1 - k)
		if key and rim then
			key.Brightness = 0.55 * (1 - k)
			rim.Brightness = 1.7 * (1 - k)
		end
		if lens then
			lens.FarIntensity = 0.45 * (1 - k)
		end
		if k >= 1 then
			camera.CFrame = home
			camera.CameraType = Enum.CameraType.Custom
			usedAt = now
			clean()
		end
	end
end

-- your nose gave you away: no sigh of relief this time
function Closeup.sneeze()
	sneezed = os.clock()
end

function Closeup.start()
	RunService:BindToRenderStep("Closeup", Enum.RenderPriority.Camera.Value + 3, step)
end

return Closeup
