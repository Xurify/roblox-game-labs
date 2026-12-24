--!strict
-- When your Mecha falls apart you climb out of it, never hurt: up out of the cabin, a jump to the grass, a wipe over
-- the sleeves and a look back at the wreck. Every climb starts and ends with the person.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CameraDrive = require(script.Parent.Parent.CameraDrive)
local Pilot = require(script.Parent.Pilot)
local Rig = require(script.Parent.Rig)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Bail = {}
local FALL, RISE, LEAP, LAND = 0.75, 0.4, 0.55, 0.2 -- the wreck comes down, you stand up in it, jump, and land
local LAST = 6 -- the end screen covers it long before this

local function ease(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end

local function floorAt(at: Vector3): number
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	local map = workspace:FindFirstChild("Map")
	rp.FilterDescendantsInstances = if map then { map } else {}
	local hit = workspace:Raycast(at + Vector3.new(0, 12, 0), Vector3.new(0, -120, 0), rp)
	return if hit then hit.Position.Y else at.Y
end

function Bail.run()
	local rig: Rig.Rig? = nil
	for _, r in Rig.All do
		if r.side == "own" and not r.still and r.seat then
			rig = r
		end
	end
	if rig == nil then
		return
	end
	local own: Rig.Rig = rig
	Rig.wake(own, false)
	own.vacant = true -- whoever sat there is on the way out
	if own.seat then
		Pilot.drop(own.seat)
		own.seat = nil
	end
	local k = own.k
	local scale = if own.scheme.pod then own.scheme.pod.scale * k else 1
	local body = Pilot.person(Players.LocalPlayer.UserId, scale)
	local cam = workspace.CurrentCamera
	if body == nil or cam == nil then
		return
	end
	local from, fov = cam.CFrame, cam.FieldOfView
	-- out on the side of the camera, so that your face is in the picture
	local away = (from.Position - own.pos) * Vector3.new(1, 0, 1)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis
	local side = Vector3.new(away.Z, 0, -away.X)

	local wreck = own.pos
	local top, spot = wreck, wreck
	local function settle()
		wreck = if own.root.Parent then own.root.Position else wreck
		local g = floorAt(wreck)
		top = Vector3.new(wreck.X, math.max(g, wreck.Y) + 1.2 * k, wreck.Z)
		local down = wreck + away * (7 * k + 3 * scale)
		spot = Vector3.new(down.X, floorAt(down), down.Z)
	end
	settle()
	local tall = (body.legs.Left.upper + body.legs.Left.lower + body.legs.Left.hand) * body.scale
	CameraDrive.cine(function(t: number): (CFrame, number?)
		local e = ease(t / 1.1)
		local eye = spot + away * 9 * scale + side * 3.4 * scale + Vector3.new(0, 4.6 * scale, 0)
		local goal = CFrame.lookAt(eye, spot:Lerp(top, 0.3) + Vector3.new(0, 2.6 * scale, 0))
		return from:Lerp(goal, e), fov + (50 - fov) * e
	end)
	local started, landed, jumped = os.clock(), false, false
	local link: RBXScriptConnection
	link = RunService.RenderStepped:Connect(function()
		local t = os.clock() - started
		if t > LAST then
			link:Disconnect()
			body.model:Destroy()
			return
		end
		if t < FALL then
			settle()
			return
		end
		if body.model.Parent == nil then
			body.model.Parent = workspace
		end
		t -= FALL
		local hips: Vector3
		local bend, lean, tuck = 0, Vector3.zero, 0
		local head = Vector2.zero
		if t < RISE then
			hips = top + Vector3.new(0, (ease(t / RISE) - 1) * 2.4 * scale + tall, 0)
		elseif t < RISE + LEAP then
			if not jumped then
				jumped = true
				Sfx.play("whoosh")
			end
			local x = (t - RISE) / LEAP
			tuck = math.sin(x * math.pi)
			hips = (top + Vector3.new(0, tall, 0)):Lerp(spot + Vector3.new(0, tall, 0), x)
				+ Vector3.new(0, tuck * 2.2 * scale, 0)
		else
			if not landed then
				landed = true
				Sfx.play("seat")
			end
			local x = t - RISE - LEAP
			bend = math.max(0, 1 - x / (LAND * 2)) * 0.45
			hips = spot + Vector3.new(0, tall * (1 - bend), 0)
			lean = Vector3.new(-bend * 0.8, 0, 0)
		end
		local at = CFrame.lookAlong(hips, away)
		local after = t - RISE - LEAP - LAND
		local function near(x: number, y: number, z: number): Vector3
			return (at * CFrame.new(Vector3.new(x, y, z) * scale)).Position
		end
		local hands = { Left = near(-1.5, 0.2, -0.3), Right = near(1.5, 0.2, -0.3) }
		if tuck > 0 then
			hands = { Left = near(-2.2, 2.4 + tuck * 0.5, -0.2), Right = near(2.2, 2.4 + tuck * 0.5, -0.2) }
		elseif t < RISE then
			hands = { Left = near(-1.8, 0.7, -0.6), Right = near(1.8, 0.7, -0.6) } -- pushing up from the rim
		elseif after > 0 and after < 0.8 then
			-- the right hand wipes the left sleeve, twice
			local rub = math.sin(after * 16) * 0.35
			hands.Left = near(-1.1, 1.0, -1.1)
			hands.Right = near(-0.5 + rub * 0.5, 1.25 + rub, -1.25)
			head = Vector2.new(-0.35, 0.35)
		elseif after >= 0.8 then
			-- hands on the hips, a look over the shoulder at what is left, and a shake of the head
			local e = ease((after - 0.8) / 0.3)
			hands.Left = hands.Left:Lerp(near(-1.15, 0.35, -0.1), e)
			hands.Right = hands.Right:Lerp(near(1.15, 0.35, -0.1), e)
			head = Vector2.new(0.05, e * 0.9 + math.sin((after - 0.8) * 9) * 0.15 * e)
		end
		local feet: Pilot.Hands
		if tuck > 0 then
			feet = {
				Left = near(-0.5, -1.9 + tuck * 0.9, -0.5 * tuck),
				Right = near(0.5, -1.9 + tuck * 0.4, 0.6 * tuck),
			}
		else
			local ground = hips.Y - tall * (1 - bend)
			feet = {
				Left = Vector3.new(near(-0.6, 0, -0.1).X, ground, near(-0.6, 0, -0.1).Z),
				Right = Vector3.new(near(0.6, 0, 0.1).X, ground, near(0.6, 0, 0.1).Z),
			}
		end
		Pilot.place(body, at, lean, head, hands, feet)
	end)
end

return Bail
