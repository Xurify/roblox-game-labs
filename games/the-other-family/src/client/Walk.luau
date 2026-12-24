--!strict
--[[ Your own body: walks through Sim/House by itself (no Roblox character, nobody else gets told) and knows where your
eyes are (Walk.cf, Walk.fov). Moments/Cam moves the camera there.

  Walk.put(cell, x, z, yaw)   Walk.step(dt, frozen, blind)   Walk.kick(strength, toward: Vector3?)
  Walk.bump = function(door)   Walk.foot = function(cell) every step ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local House = require(ReplicatedStorage.Shared.Sim.House)
local Input = require(script.Parent.Input)
local World = require(script.Parent.Look.World)

local Walk = {
	cell = "hall",
	x = 43,
	z = 10,
	yaw = 0,
	pitch = 0,
	speed = 0,
	eye = Vector3.zero,
	cf = CFrame.identity,
	bump = nil :: ((string) -> ())?,
	foot = nil :: ((string) -> ())?,
	shut = function(_: string): boolean
		return false
	end,
	slow = 0,
	fov = 74,
	low = 0, -- how far below a standing person the eyes are: you sit in the leaves
	shake = 1, -- setting
}

local FOV = 74
local vx, vz = 0, 0
local height = 0
local stride = 0
local bob = 0
local bumped = 0
local shock, shockT, roll = 0, 9, 1
local swing = 0

function Walk.put(cell: string, x: number, z: number, yaw: number)
	Walk.cell, Walk.x, Walk.z, Walk.yaw = cell, x, z, yaw
	Walk.pitch = -0.04
	vx, vz = 0, 0
	height = House.floor(cell, x)
end

function Walk.correct(cell: string, x: number, z: number)
	Walk.cell, Walk.x, Walk.z = cell, x, z
	vx, vz = 0, 0
end

-- frightened: the view jumps, narrows and shivers
function Walk.kick(strength: number, toward: Vector3?)
	shock = strength / 100
	shockT = 0
	roll = if math.random() < 0.5 then -1 else 1
	swing = 0
	if toward then
		local d = toward - Walk.eye
		local want = math.atan2(-d.X, -d.Z)
		swing = math.clamp((want - Walk.yaw + math.pi) % (2 * math.pi) - math.pi, -0.5, 0.5) * 0.5
	end
	Walk.slow = 0.9 * shock
end

function Walk.step(dt: number, frozen: boolean, blind: boolean?)
	local look = Input.look(dt)
	if blind then
		look = Vector2.zero
	end
	Walk.yaw = (Walk.yaw - look.X) % (2 * math.pi)
	Walk.pitch = math.clamp(Walk.pitch - look.Y, -1.25, 1.2)
	local m = if frozen then Vector2.zero else Input.move()
	Walk.slow = math.max(0, Walk.slow - dt)
	local top = Config.Walk * (if Walk.slow > 0 then 0.35 else 1)
	local s, c = math.sin(Walk.yaw), math.cos(Walk.yaw)
	local wx = (m.X * c - m.Y * s) * top
	local wz = (-m.X * s - m.Y * c) * top
	local k = 1 - math.exp(-14 * dt)
	vx += (wx - vx) * k
	vz += (wz - vz) * k
	local ox, oz = Walk.x, Walk.z
	-- small steps, so a slow frame never jumps through a doorway
	local n = math.max(1, math.ceil(math.max(math.abs(vx), math.abs(vz)) * dt / 0.4))
	for _ = 1, n do
		local hit
		Walk.cell, Walk.x, Walk.z, hit =
			House.move(Walk.cell, Walk.x, Walk.z, vx * dt / n, vz * dt / n, Config.Body, Walk.shut)
		if hit and os.clock() - bumped > 0.5 and Walk.bump then
			bumped = os.clock()
			Walk.bump(hit)
		end
	end
	local moved = math.sqrt((Walk.x - ox) ^ 2 + (Walk.z - oz) ^ 2)
	Walk.speed = if dt > 0 then moved / dt else 0
	stride += moved
	if stride > 3.3 then
		stride = 0
		if Walk.foot then
			Walk.foot(Walk.cell)
		end
	end
	local floor = House.floor(Walk.cell, Walk.x)
	height += (floor - height) * (1 - math.exp(-16 * dt))
	bob += moved * 0.95
	local lift = math.sin(bob * 2) * 0.05 * math.clamp(Walk.speed / 8, 0, 1)

	shockT += dt
	-- it takes a twentieth of a second to come, so the view never jumps
	local a = shock * math.exp(-shockT * 2.4) * (1 - math.exp(-shockT * 26)) * Walk.shake
	local shiver = Vector3.new(math.noise(shockT * 17, 1), math.noise(shockT * 17, 7), 0) * a * 0.09
	if swing ~= 0 then
		local d = swing * math.min(1, dt * 9)
		Walk.yaw += d
		swing -= d
		if math.abs(swing) < 0.005 then
			swing = 0
		end
	end
	local down = if frozen and Walk.cell == "porch" then 2.1 else 0
	Walk.low += (down - Walk.low) * (1 - math.exp(-5 * dt))
	Walk.eye = World.Origin + Vector3.new(Walk.x, height + Config.Eye + lift - Walk.low, Walk.z)
	local back = a * 0.5
	Walk.cf = CFrame.new(Walk.eye)
		* CFrame.Angles(0, Walk.yaw + shiver.X, 0)
		* CFrame.Angles(Walk.pitch + shiver.Y + a * 0.1, 0, a * 0.05 * roll)
		* CFrame.new(0, 0, back)
	-- the room breathes in: narrower, then slowly wide again
	Walk.fov = FOV - 17 * a
end

return Walk
