--!strict
-- Climbing in: you run up, jump into the seat, the window swings shut and only then the lights come on.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local CameraDrive = require(script.Parent.Parent.CameraDrive)
local Rig = require(script.Parent.Rig)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Board = {}
Board.Busy = false

local RUN, LEAP, SHUT, HOLD = 0.9, 0.5, 0.32, 0.65

local function ease(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Roblox's own controls, on only while you have a body: with nobody to move they complain in the output.
-- `change` goes up with every change, so an old wait never switches them back on.
local change = 0
Board.OnBody = nil :: (() -> ())? -- your body is here: the server may hand you the controls
local function controls(on: boolean)
	pcall(function()
		local module: any = (Players.LocalPlayer :: any).PlayerScripts:FindFirstChild("PlayerModule")
		if module then
			local c = (require(module) :: any):GetControls()
			if on then
				c:Enable()
			else
				c:Disable()
			end
		end
	end)
end
function Board.freeze()
	change += 1
	controls(false)
end
function Board.thaw()
	change += 1
	local mine = change
	task.spawn(function()
		for _ = 1, 100 do
			local char = Players.LocalPlayer.Character
			if change ~= mine then
				return
			elseif char and char:IsDescendantOf(workspace) and char:FindFirstChildOfClass("Humanoid") then
				controls(true)
				local tell = Board.OnBody
				if tell then
					tell()
				end
				return
			end
			task.wait(0.1)
		end
	end)
end

-- Yields until you sit in it. `rig` is your own Mecha in its bay.
function Board.run(rig: Rig.Rig)
	if Board.Busy then
		return
	end
	Board.Busy = true
	Board.freeze()
	local k = rig.k
	local base = rig.root.CFrame
	local char = Players.LocalPlayer.Character
	local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local root = if hum then hum.RootPart else nil
	local cam = workspace.CurrentCamera
	if char and root and (root.Position - base.Position).Magnitude > 26 then
		-- called from the far end of the lobby: you are at your bay at once
		local spot = (base * CFrame.new(5 * k, 0, -12 * k)).Position
		char:PivotTo(
			CFrame.lookAt(
				Vector3.new(spot.X, root.Position.Y, spot.Z),
				base.Position * Vector3.new(1, 0, 1) + Vector3.yAxis * root.Position.Y
			)
		)
		cam.CFrame = root.CFrame * CFrame.new(0, 1.5, 8)
	end
	local from, fov = cam.CFrame, cam.FieldOfView
	CameraDrive.cine(function(t: number): (CFrame, number?)
		local near = ease((t - RUN * 0.6) / 1.4)
		local eye = (base * CFrame.new((-7 + 3 * near) * k, (-0.6 + 1.2 * near) * k, (-17 + 5 * near) * k)).Position
		local goal = CFrame.lookAt(eye, (base * CFrame.new(0, 1.2 * k, -1.4 * k)).Position)
		-- it stays behind you while you run, then goes round to the front to see you land
		local over = ease((t - 0.3) / 0.9)
		return from:Lerp(goal, over), fov + (52 - fov) * over
	end)
	local seat = base * rig.sit
	if char and hum and root then
		local floor = root.Position.Y
		local mark = (base * CFrame.new(0, 0, -7.5 * k)).Position
		hum.WalkSpeed = 24
		hum:MoveTo(Vector3.new(mark.X, floor, mark.Z))
		local t0 = os.clock()
		while os.clock() - t0 < RUN and (root.Position - mark).Magnitude > 2.5 + math.abs(root.Position.Y - mark.Y) do
			RunService.Heartbeat:Wait()
		end
		Sfx.play("whoosh")
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
		root.Anchored = true
		local a = root.CFrame
		local b = seat * CFrame.new(0, 0.6 * k, 0)
		t0 = os.clock()
		while os.clock() - t0 < LEAP do
			local t = (os.clock() - t0) / LEAP
			local up = math.sin(t * math.pi) * 1.6 * k
			-- it turns round in the air, to sit down facing out
			local turn = CFrame.Angles(0, math.pi * ease(t * 1.2), 0)
			char:PivotTo(CFrame.new(a.Position:Lerp(b.Position, t) + Vector3.new(0, up, 0)) * a.Rotation * turn)
			RunService.Heartbeat:Wait()
		end
		char.Parent = nil
	else
		task.wait(RUN)
	end
	Rig.board(rig)
	Sfx.play("tap")
	task.wait(0.12)
	Sfx.play("servo")
	task.wait(SHUT)
	Sfx.play("clang")
	CameraDrive.shake(0.5)
	Rig.wake(rig, true)
	Sfx.play("lamp")
	task.wait(HOLD)
	Board.Busy = false
end

return Board
