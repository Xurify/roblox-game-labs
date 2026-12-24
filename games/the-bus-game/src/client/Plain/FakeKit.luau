--!strict
--[[ FakeKit: what a part gets instead of the game when it is shown alone (docs/contract.md, "Showing one part alone").
A stand-in bus, the sample trip, and a kit that writes down what the part asks the server for. ]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Sample = require(ReplicatedStorage.Shared.Sample)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local PlainFolk = require(script.Parent.Folk) :: any
local Make = require(script.Parent.Make)

local FakeKit = {}

export type Shown = TripTypes.Kit & {
	set: ((TripTypes.State) -> ()) -> (), -- changes the state
	asked: { { any } }, -- everything the part asked for: { topic, a, b }
	bus: any, -- the bus that stands there
	shot: (name: string) -> (), -- a picture, when the lab watches
	look: (at: Vector3, to: Vector3) -> (), -- puts the camera there and keeps it
}

-- the real figure when somebody has made that kind, otherwise the stand-in in the right size
local real: any = nil
local function figure(parent: Instance, kind: string, look: number, o: any?): any
	if real and real.KINDS and real.KINDS[kind] then
		return real.new(parent, kind, look, o)
	end
	local f = PlainFolk.new(parent, kind, look, 1)
	local k = if o and o.grown then 1 else 0.55
	for _, p in f.parts do
		p.part.Size *= k
		p.at = CFrame.new(p.at.Position * k) * p.at.Rotation
	end
	return f
end

function FakeKit.new(): Shown
	-- a plain golden evening. Your own demo may change it
	Lighting.ClockTime, Lighting.GeographicLatitude = 16.6, 30
	Lighting.Brightness, Lighting.ExposureCompensation = 2.4, 0.2
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("6A6478"), Color3.fromHex("8C8296")
	Lighting.ColorShift_Top = Color3.fromHex("FFC98A")
	game:GetService("ReplicatedFirst"):RemoveDefaultLoadingScreen()
	local me = Players.LocalPlayer
	local world = Instance.new("Folder")
	world.Name = "Demo"
	world.Parent = workspace
	local lamp = Make.part(world, Vector3.one * 0.6, CFrame.new(0, 11.8, 4), "FFE2A8")
	Make.light(lamp, "FFD9A0", 40, 1.2, false)
	local state = Sample.state(me.UserId)
	local plan = Sample.plan()
	local asked: { { any } } = {}
	local client = script.Parent.Parent
	local folk = client:FindFirstChild("Folk")
	if folk then
		local ok, m = pcall(require, folk)
		-- the figures of the old night are twice as big and know nothing of homes
		real = if ok and (m :: any).PLAN == BusPlan.PLAN then m else nil
	end
	local waited = false
	local at, to = Vector3.new(0, 6, 18), Vector3.new(0, 4, -20)
	RunService:BindToRenderStep("DemoCamera", Enum.RenderPriority.Camera.Value + 5, function()
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(at, to)
		-- your own Roblox figure is not in the picture
		if me.Character then
			me.Character.Parent = nil
		end
	end)
	local kit = {
		parent = world,
		me = me,
		now = function()
			return workspace:GetServerTimeNow()
		end,
		state = function()
			return state
		end,
		plan = function(): TripTypes.Plan?
			return plan
		end,
		ask = function(topic: string, a: any?, b: any?)
			table.insert(asked, { topic, a, b })
			print("ASK", topic, a, b)
		end,
		use = function(_: string, _: any, _: any?): TripTypes.Usable
			return { on = function() end, move = function() end, remove = function() end }
		end,
		sound = function() end,
		moment = function(name: string, _: any?): number
			print("MOMENT", name)
			return 0
		end,
		say = function(line: string, _: any?, _: any?)
			print("SAY", line)
		end,
		folk = { new = figure, KINDS = if real then real.KINDS else {} },
		things = function(what: string): Model
			local m = Instance.new("Model")
			m.Name = what
			local p = Make.part(m, Vector3.new(0.9, 1.6, 0.9), CFrame.new(0, 0.8, 0), "D65A4A")
			m.PrimaryPart = p
			m.WorldPivot = CFrame.identity
			return m
		end,
		set = function(change: (TripTypes.State) -> ())
			change(state)
		end,
		asked = asked,
		bus = nil :: any,
		shot = function(name: string)
			local since = os.clock()
			while not waited and not me:GetAttribute("Lab") and os.clock() - since < 8 do
				task.wait()
			end
			waited = true
			-- the lab route sees the attribute, takes the picture and clears it
			me:SetAttribute("Shot", name)
			since = os.clock()
			while me:GetAttribute("Shot") and os.clock() - since < (if me:GetAttribute("Lab") then 20 else 0.5) do
				task.wait()
			end
		end,
		look = function(from: Vector3, toward: Vector3)
			at, to = from, toward
		end,
	}
	-- the bus: the drawn one when it fits the plan
	local drawn = client:FindFirstChild("Bus")
	local Bus: any = nil
	if drawn then
		local ok, m = pcall(require, drawn)
		Bus = if ok and (m :: any).PLAN == BusPlan.PLAN then m else nil
	end
	kit.bus = (Bus or require(script.Parent.Bus) :: any).new(world)
	RunService:BindToRenderStep("DemoBus", Enum.RenderPriority.Camera.Value + 6, function(dt: number)
		kit.bus:step(dt)
	end)
	return kit :: any
end

return FakeKit
