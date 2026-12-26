--!strict
--!native
--[[ Lane: the smooth old road, in pieces that carry on each other's picture (Sim/Ground.lane, Weave.lane).
  Lane.pieces(finish, profile, over, options)   puts "street0", "street1" ... into the kit of a landscape
  Lane.name(i)                                        the name of the piece that lies in slot i
profile: { x, y, colour } across the road, as for Carve.ribbon. The picture lies 13 studs to each side; what is further out gets
the tone of its border. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ground = require(ReplicatedStorage.Shared.Sim.Ground)
local Carve = require(script.Parent.Carve)
local Mesh = require(script.Parent.Mesh)
local Weave = require(script.Parent.Weave)

local Lane = {}
local TILE = 16
local COUNT = Ground.LONG // TILE

function Lane.name(i: number): string
	return "street" .. i % COUNT
end

type Finish = (string, Carve.Builder, Mesh.BuildOptions?, number?) -> MeshPart?
function Lane.pieces(finish: Finish, profile: { { any } }, over: number, options: Mesh.BuildOptions)
	local picture = Weave.lane()
	local poses = {}
	for i = 0, 4 do
		poses[i + 1] = CFrame.new(0, 0, (0.5 - i / 4) * (TILE + over))
	end
	for n = 0, COUNT - 1 do
		local b = Mesh.new()
		Carve.ribbon(b, poses, profile, 0)
		for i, p in b.p do
			local x = math.clamp(p.X / Ground.WIDE + 0.5, 0.004, 0.996)
			b.u[i] = Vector2.new(x, (n * TILE - p.Z) / Ground.LONG)
		end
		Carve.dress(finish(Lane.name(n), b, options), picture)
	end
end

return Lane
