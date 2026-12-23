--!strict
-- The end of night 5, about six seconds, no words. You are outside, on the title's set. The one you carried out walks
-- to the fire and sits down. In the doorway stands a wooden you, and the door shuts.
--   Ending.play()        yields. Starts and ends in the dark; call Night.title() first for the light, and open the title
--                        or the result afterwards
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Figure = require(script.Parent.Figure)
local Hud = require(script.Parent.Hud)
local Sewing = require(script.Parent.Kit.Sewing)
local Title = require(script.Parent.Title)

local Ending = {}

local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

function Ending.play()
	local s = Title.stage()
	local into = s.world
	if not into then
		return
	end
	Hud.show(false)
	local id = Players.LocalPlayer.UserId
	local person = Figure.new(into, id, false)
	local doll = Figure.new(into, id, true)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local door, fire = s.door, s.fire
	local seat = Title.seat(1)
	local at = s.at
	local step = at * CFrame.new(0, 0.1, -20)
	if doll then
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 150, 96)
		l.Range = 8
		l.Brightness = 0.9
		l.Parent = doll.root
		doll:walk(CFrame.lookAt(door.Position + door.LookVector * -0.2, (door * CFrame.new(0, 0, -10)).Position), 0, 0)
	end
	if person then
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 220, 180)
		l.Range = 9
		l.Brightness = 1
		l.Parent = person.root
	end
	local hinge = s.hinge
	local swing = 1.45
	local function camAt(eye: Vector3, look: Vector3): CFrame
		return CFrame.lookAt(at * eye, at * look)
	end
	-- beside the path, low, the fire on the left and the door on the right; then only the door
	local both = camAt(Vector3.new(1, 5.4, -38), Vector3.new(6, 4.6, -14))
	local near = camAt(Vector3.new(-1.5, 5.6, -27), Vector3.new(0, 5.2, -10))
	local t0 = os.clock()
	local lit = false
	local c = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = ease((t - 3.1) / 1.2)
		cam.CFrame = both:Lerp(near, k)
		cam.FieldOfView = 46 - 6 * ease((t - 3.2) / 2.6)
		if person then
			local w = math.clamp(t / 2.7, 0, 1)
			if w < 1 then
				-- down the steps, then across the grass
				local a = if w < 0.3
					then (at * CFrame.new(0, 1.8, -12.4)).Position:Lerp(step.Position, w / 0.3)
					else step.Position:Lerp(seat.Position, (w - 0.3) / 0.7)
				local to = if w < 0.3 then step.Position else seat.Position
				local flat = (to - a) * Vector3.new(1, 0, 1)
				if flat.Magnitude > 0.05 then
					person:walk(CFrame.lookAt(a, a + flat), t * 7.5, 1)
				end
			else
				person:sit(seat)
			end
		end
		if hinge then
			local shut = math.clamp((t - 4.5) / 0.7, 0, 1)
			hinge:PivotTo(s.hingeAt * CFrame.Angles(0, swing * (1 - shut * shut), 0))
			if shut >= 1 and not lit then
				lit = true
				Sewing.sound("close")
			end
		end
	end)
	Hud.fade(0, 0.5)
	task.wait(5.6)
	Hud.fade(1, 0.6, true)
	c:Disconnect()
	if person then
		person:destroy()
	end
	if doll then
		doll:destroy()
	end
	if hinge then
		hinge:PivotTo(s.hingeAt)
	end
	local _ = fire
end

return Ending
