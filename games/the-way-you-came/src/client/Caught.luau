--!strict
-- Caught: its face for half a second, then your last six seconds from above, then the same house again.
--   Caught.play(o)      yields until it is over or skipped. o = {
--       plan,           the Night
--       path,           your own walk { { t, x, z } }, t since the doorstep
--       at,             when it happened, in the same time
--       k,              which doll it was (1 = the first)
--       x, z,           where, in the house
--       face?,          a Vector3 or a part: the doll's head. The camera turns to it
--       seconds?,       2.4; with friends the time until you may come in again
--       canSkip?,       default true
--       skip?,          called once if somebody pressed something
--       above?,         called when the view from above starts
--       last?,          the night ends with it: the patch says "Next"
--   }
--   Caught.stop()       takes it away at once
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

local Above = require(script.Parent.Above)
local Hud = require(script.Parent.Hud)
local Motion = require(script.Parent.Kit.Motion)
local Result = require(script.Parent.Result)
local Sewing = require(script.Parent.Kit.Sewing)

local Caught = {}
local px = Sewing.px
local running = 0
local LAST = 6

export type Options = {
	plan: any,
	path: { { number } },
	at: number,
	k: number,
	x: number,
	z: number,
	face: (Vector3 | BasePart)?,
	seconds: number?,
	canSkip: boolean?,
	skip: (() -> ())?,
	above: (() -> ())?,
	eyes: (() -> ())?, -- the moment its eyes open
	last: boolean?,
}

function Caught.stop()
	running += 1
end

function Caught.play(o: Options)
	running += 1
	local mine = running
	local total = o.seconds or 2.4
	local canSkip = o.canSkip ~= false
	Hud.show(false)
	local f = Sewing.frame(Hud.menu, "Caught", UDim2.fromScale(1, 1))
	local back = Sewing.frame(Hud.back, "CaughtBack", UDim2.fromScale(1, 1))
	local skipped = false
	local t0 = os.clock()
	local function skip()
		if canSkip and os.clock() - t0 > 0.35 and not skipped then
			skipped = true
		end
	end
	local tape =
		Sewing.tape(f, { text = "Caught!", h = px(56, 112), size = px(34, 66), red = true, width = px(220, 430) })
	tape.root.AnchorPoint = Vector2.new(0.5, 0)
	tape.root.Rotation = -1.6
	local at = UDim2.new(0.5, 0, 0, px(12, 40))
	tape.root.Position = at
	if not GuiService.ReducedMotionEnabled then
		tape.root.Position = at - UDim2.fromOffset(0, px(90, 190))
		Motion.tween(tape.root, 0.28, { Position = at }, Enum.EasingStyle.Back)
	end
	-- with friends you wait for the door, so it is a clock and not a button
	local patch = Sewing.patch(
		f,
		if o.last then "Next" elseif canSkip then "Again" else tostring(math.ceil(total)),
		px(190, 375),
		px(64, 126)
	)
	patch.Name = "Again"
	patch.Active = canSkip
	local number = if canSkip or o.last then nil else patch:FindFirstChildWhichIsA("TextLabel", true)
	patch.AnchorPoint = Vector2.new(0.5, 1)
	patch.Position = UDim2.new(0.5, 0, 1, -px(16, 50))
	patch.Selectable = false
	patch.Activated:Connect(skip)
	local fill = Sewing.timer(patch)
	local keys = UserInputService.InputBegan:Connect(function(i)
		local kind = i.UserInputType
		if
			kind == Enum.UserInputType.Keyboard
			or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Touch
			or kind == Enum.UserInputType.Gamepad1
		then
			-- the thumb that still pushes the stick does not count, a new press does
			skip()
		end
	end)
	Sewing.sound("caught")
	-- its face
	local cam = workspace.CurrentCamera
	local was = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	local from, fov = cam.CFrame, cam.FieldOfView
	local above, stared = false, false
	local c = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		fill(t / total)
		if number then
			number.Text = tostring(math.max(1, math.ceil(total - t)))
		end
		if above or not o.face then
			return
		end
		if t > 0.2 and not stared then
			stared = true -- you are in front of it, and only now it looks at you
			if o.eyes then
				o.eyes()
			end
		end
		local spot = if typeof(o.face) == "Instance" then (o.face :: BasePart).Position else o.face :: Vector3
		local k = 1 - (1 - math.clamp(t / 0.25, 0, 1)) ^ 3
		local gap = from.Position - spot
		local flat = gap * Vector3.new(1, 0, 1)
		local dir = if flat.Magnitude > 0.1 then flat.Unit else -from.LookVector
		-- as close as somebody who has a hand on your shoulder
		local eye = from.Position:Lerp(spot + dir * 2.6 + Vector3.new(0, 0.05, 0), k)
		cam.CFrame = from:Lerp(CFrame.lookAt(eye, spot), k)
		cam.FieldOfView = fov + (58 - fov) * k
	end)
	local function over(): boolean
		return running ~= mine or skipped
	end
	while not over() and os.clock() - t0 < 0.5 do
		task.wait()
	end
	if not over() then
		above = true
		local ok = pcall(function()
			cam.CameraType = was
			if o.above then
				o.above()
			end
			Above.open(o.plan, 0.08, 0.92, 0.14, 0.86)
			Result.shade(back, 0, 0)
			Above.play({
				path = o.path,
				from = math.max(o.path[1][1], o.at - LAST),
				to = o.at,
				seconds = 1.15,
				loop = total > 5,
				events = {},
				dolls = 8,
				shirt = Sewing.shirt(Players.LocalPlayer.UserId),
			})
			task.delay(1.1, function()
				if running == mine and f.Parent then
					Above.ring(o.x, o.z)
					Sewing.sound("cross")
				end
			end)
		end)
		if not ok then
			above = false
		end
	end
	while not over() and os.clock() - t0 < total do
		task.wait()
	end
	c:Disconnect()
	keys:Disconnect()
	Hud.fade(1, 0.1, true)
	Above.close()
	if cam.CameraType == Enum.CameraType.Scriptable then
		cam.CameraType = was
		cam.FieldOfView = fov
	end
	f:Destroy()
	back:Destroy()
	if skipped and o.skip then
		o.skip()
	end
end

return Caught
