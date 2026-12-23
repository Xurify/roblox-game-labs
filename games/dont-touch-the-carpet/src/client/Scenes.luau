--!strict
-- The seven moments. Each one builds its set and returns a step(t) that moves it.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10)
local Config = require(Shared.Config)
local Swell = require(Shared.Sim.Swell)
local Lounge = require(script.Parent.Lounge)
local Looks = require(script.Parent.Looks)
local Cast = require(script.Parent.Cast)

local Scenes = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi

export type View = { eye: Vector3, look: Vector3, fov: number }
export type Scene = { step: (t: number) -> number, view: (t: number) -> View, triangles: number }

local B = Config.Beast
local function beast(scale: number?): Swell.Body
	local k = scale or 1
	return { length = B.length * k, width = B.width * k, height = B.height * k, wake = 1, knuckles = 1 }
end

-- round and round between the furniture
local function circle(
	t: number,
	speed: number,
	rx: number,
	rz: number,
	x0: number,
	z0: number
): (number) -> (number, number)
	local r = (rx + rz) / 2
	return function(s)
		local a = (t * speed - s) / r
		local sway = sin(s * 0.36 - t * 4) * math.min(1, s / 20) * 0.8
		return x0 + cos(a) * (rx + sway), z0 + sin(a) * (rz + sway)
	end
end

local function first(parent: Instance, look: Looks.Look): Scene
	Cast.load({ "you", "ada" })
	local room = Lounge.build(parent, look)
	Lounge.furnish(room)
	local you, ada = Cast.new(room.folder, "you"), Cast.new(room.folder, "ada")
	local body = beast()
	return {
		triangles = room.rug.triangles,
		view = function()
			return { eye = v3(-1.5, 9.4, 30.5), look = v3(2, 3.6, -6), fov = 62 }
		end,
		step = function(t)
			local cost = Lounge.swim(room, body, circle(t, 11, 11.5, 9.5, 0.5, -1))
			Lounge.sway(room, t, 0.05, 4)
			local b = sin(t * 2) * 2
			if you then
				you:pose(cf(-8.2, 2.85, 16.9) * ang(0, rad(-14), 0), {
					root = { -8 },
					waist = { -10, -8 },
					neck = { -4, -14 },
					lShoulder = { 12 + b, 0, -46 },
					rShoulder = { 18 - b, 0, 40 },
					lElbow = { 34 },
					rElbow = { 40 },
					lHip = { 28, 6, -8 },
					rHip = { 12, -6, 10 },
					lKnee = { -34 },
					rKnee = { -24 },
					lAnkle = { 12 },
					rAnkle = { 12 },
				})
			end
			if ada then
				ada:pose(cf(18.6, 2.85, 3) * ang(0, rad(70), 0), {
					waist = { -14, 6 },
					neck = { -10, 6 },
					lShoulder = { 60, 0, -8 },
					rShoulder = { 62, 0, 8 },
					lElbow = { 100 },
					rElbow = { 100 },
					lHip = { 34, 0, -4 },
					rHip = { 34, 0, 4 },
					lKnee = { -60 },
					rKnee = { -60 },
					lAnkle = { 26 },
					rAnkle = { 26 },
				})
			end
			return cost
		end,
	}
end

local build: { [string]: (Instance) -> Scene } = {
	first = function(parent)
		return first(parent, Looks.night)
	end,
	firstday = function(parent)
		return first(parent, Looks.day)
	end,
}
Scenes.list = { "first", "firstday" }

function Scenes.build(name: string, parent: Instance): Scene
	return (build[name] or build.first)(parent)
end
Scenes.pi, Scenes.cos = pi, cos

return Scenes
