--!strict
-- The gate, the moon, the name. Any key walks you onto the porch.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Art = require(script.Parent.Art)
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Input = require(Client.Input)
local Mesh = require(Client.Kit.Mesh)
local Motion = require(Client.Kit.Motion)
local Paint = require(Client.Kit.Paint)
local Scene = require(Client.World.Scene)
local Sfx = require(Client.Kit.Sfx)
local Sky = require(Client.Kit.Sky)
local State = require(Client.State)
local View = require(Client.View.Camera)

local Title = { showing = true }
local v3 = Vector3.new
local HOLD = 5.5

local function path(k: number): CFrame
	local e = k * k * (3 - 2 * k)
	local eye = v3(20, 8, 40):Lerp(v3(12, 9.5, 58), e)
	return CFrame.lookAt(eye, v3(-8, 33, 118):Lerp(v3(-7, 32, 118), e))
end

function Title.start(done: () -> ())
	local cover = (Players.LocalPlayer :: any):WaitForChild("PlayerGui", 10):WaitForChild("Cover", 3)
	local cam = workspace.CurrentCamera :: Camera
	local t0 = os.clock()
	while (not Scene.ready or not State.profile) and os.clock() - t0 < 25 do
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = path(0)
		cam.FieldOfView = 66
		RunService.RenderStepped:Wait()
	end
	-- Cover is about to lift: drop build budgets so background baking never stalls a frame.
	Mesh.pace = 0.002
	Paint.pace = 0.002
	Sky.pace = 0.002
	Art.workers = 1
	Art.want({ "stroke", "slash" })
	task.spawn(Cast.warm)
	View.face(math.pi, -0.02)
	View.ready = true

	local left = false
	local function leave()
		if left then
			return
		end
		left = true
		Title.showing = false
		if cover then
			local sheet = cover:FindFirstChild("Sheet")
			if sheet then
				for _, d in sheet:GetDescendants() do
					if d:IsA("TextLabel") then
						Motion.tween(
							d,
							0.35,
							{ TextTransparency = 1, Position = d.Position + UDim2.fromOffset(-60, 0) }
						)
					elseif d:IsA("ImageLabel") then
						Motion.tween(d, 0.3, { ImageTransparency = 1 })
					end
				end
			end
			task.delay(0.6, function()
				cover:Destroy()
			end)
		end
		done()
	end

	View.subject = nil
	View.film(HOLD, path, 66, 1.7, leave)
	if not cover then
		return
	end
	cover:SetAttribute("Taken", true)
	local wood = cover:FindFirstChild("Wood") :: CanvasGroup
	Motion.tween(wood, 0.9, { GroupTransparency = 1 })
	local sheet = cover:FindFirstChild("Sheet") :: Frame
	local stroke = Brush.art(
		sheet,
		"stroke",
		{ size = UDim2.fromOffset(0, 150), pos = UDim2.new(0, 60, 1, -262), z = 21 },
		Brush.Blood
	)
	stroke.Rotation = -2.5
	Motion.spring(stroke, { Size = UDim2.fromOffset(640, 150) }, 3.2, 0.9)
	Sfx.play("bigDrum")
	local note = sheet:FindFirstChild("Note") :: TextLabel
	note.Text = if Input.device == "touch" then "Tap to step outside" else "Press any key"
	note.TextTransparency = 0
	State.on("any", function()
		if Title.showing then
			Title.showing = false
			View.cut()
		end
	end)
end

return Title
