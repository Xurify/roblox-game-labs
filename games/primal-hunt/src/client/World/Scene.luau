--!strict
-- Builds the place in the order the eye meets it: light, the gate, the hall, then the forest.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Look = require(script.Parent.Look)
local Flora = require(script.Parent.Flora)
local Gate = require(script.Parent.Gate)
local Lodge = require(script.Parent.Lodge)
local Air = require(script.Parent.Air)
local Shared = ReplicatedStorage:WaitForChild("Shared", 20) :: any
local Config = require(Shared.Config) :: any
local Ground = require(Shared.Sim.Ground) :: any
local Layout = require(Shared.Sim.Layout) :: any

local Scene = {}

Scene.land = Ground.new(Config.Arena)
Scene.origin = Vector3.new(Config.Arena.Origin.x, 0, Config.Arena.Origin.z)
Scene.ready = false
Scene.movers = {} :: { { pos: Vector3, r: number, heavy: boolean } }
Scene.dummy = nil :: MeshPart?
Scene.dummyBase = CFrame.identity
Scene.layout = {} :: { any }

function Scene.ground(x: number, z: number): number
	return Scene.land.height(x, z)
end

-- Arena-local coordinates (what the server talks in) to a point on the forest floor.
function Scene.at(x: number, z: number, up: number?): Vector3
	local wx, wz = x + Scene.origin.X, z + Scene.origin.Z
	return Vector3.new(wx, Scene.land.height(wx, wz) + (up or 0), wz)
end

function Scene.build()
	local root = Instance.new("Folder")
	root.Name = "PrimalHuntScenery"
	root.Parent = workspace
	Look.build()
	Gate.place(Gate.sculpt(), CFrame.new(0, -0.6, Ground.GATE_Z) * CFrame.Angles(-0.045, 0, 0), root)
	local lodge = Lodge.sculpt()
	Lodge.place(lodge, Scene.land, root)
	if lodge.dummy then
		Scene.dummyBase = CFrame.new(-17, Scene.ground(-17, 26) + 3.6, 26) * CFrame.Angles(0, math.pi - 0.4, 0)
		Scene.dummy = Mesh.place(lodge.dummy, Scene.dummyBase, root)
	end
	Air.build(Scene.land, root)
	Flora.sculpt()
	Scene.layout = Layout.build(Config.Arena, Scene.land)
	-- Nearest first, so the yard is whole before the title lifts.
	table.sort(Scene.layout, function(a: any, b: any): boolean
		return a.z < b.z
	end)
	Flora.plant(Scene.layout, Scene.land, root)
	Scene.ready = true
end

function Scene.start()
	task.spawn(Scene.build)
	RunService.Heartbeat:Connect(function(dt: number)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local eye = cam.CFrame.Position
		Lodge.step(eye, dt)
		Air.step(eye)
		if Scene.ready then
			Flora.step(dt, eye, Scene.movers)
		end
	end)
end

-- Avatars are never seen: every hunter wears the lodge's own gear.
function Scene.hideAvatars()
	local function strip(character: Model)
		local function hide(d: Instance)
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 1
				d.CastShadow = false
				d:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
					if d.LocalTransparencyModifier ~= 1 then
						d.LocalTransparencyModifier = 1
					end
				end)
			elseif d:IsA("Decal") then
				d.LocalTransparencyModifier = 1
			end
		end
		for _, d in character:GetDescendants() do
			hide(d)
		end
		character.DescendantAdded:Connect(hide)
	end
	local function watch(p: Player)
		if p.Character then
			strip(p.Character)
		end
		p.CharacterAdded:Connect(strip)
	end
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
end

return Scene
