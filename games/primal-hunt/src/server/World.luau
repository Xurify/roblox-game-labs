--!strict
--!native
-- The land the server owns: sculpted Terrain, hidden colliders for trunks, rocks and the lodge, and the
-- invisible fences. Everything the player admires is drawn on top by the client from the same Layout.

local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sim = ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Sim", 10)
local Ground = require(Sim:WaitForChild("Ground", 10))
local Layout = require(Sim:WaitForChild("Layout", 10))

local World = {}

World.LodgeSpeed = 20

export type Handles = {
	root: Folder,
	dummyPart: BasePart,
	groundY: (x: number, z: number) -> number,
	arenaOrigin: Vector3,
	lodgeSpawn: (dx: number) -> Vector3,
}

local function collider(parent: Instance, name: string, size: Vector3, cf: CFrame, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Transparency = 1
	part.CastShadow = false
	part.CanTouch = false
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cf
	part.Parent = parent
	return part
end

local function writeTerrain(land: any)
	local terrain = Workspace.Terrain
	local M = Enum.Material
	for material, rgb in
		{
			[M.Grass] = Color3.fromRGB(58, 96, 84),
			[M.LeafyGrass] = Color3.fromRGB(48, 86, 82),
			[M.Ground] = Color3.fromRGB(74, 72, 58),
			[M.Mud] = Color3.fromRGB(62, 58, 54),
			[M.Rock] = Color3.fromRGB(66, 88, 90),
			[M.Slate] = Color3.fromRGB(58, 78, 80),
		} :: { [Enum.Material]: Color3 }
	do
		terrain:SetMaterialColor(material, rgb)
	end
	local R = 4
	local minY, maxY = Ground.MinY, Ground.MaxY
	local ny = (maxY - minY) // R
	local step = 64
	for x0 = Ground.MinX, Ground.MaxX - 1, step do
		for z0 = Ground.MinZ, Ground.MaxZ - 1, step do
			local x1, z1 = math.min(x0 + step, Ground.MaxX), math.min(z0 + step, Ground.MaxZ)
			local nx, nz = (x1 - x0) // R, (z1 - z0) // R
			local mats = {} :: { { { Enum.Material } } }
			local occ = {} :: { { { number } } }
			for ix = 1, nx do
				local column: { { Enum.Material } }, filled: { { number } } = {}, {}
				mats[ix], occ[ix] = column, filled
				for iy = 1, ny do
					column[iy], filled[iy] = table.create(nz, M.Air :: Enum.Material), table.create(nz, 0)
				end
			end
			for ix = 1, nx do
				for iz = 1, nz do
					local x, z = x0 + (ix - 0.5) * R, z0 + (iz - 0.5) * R
					local h = land.height(x, z)
					local wall, wet, path = land.wall(x, z), land.wet(x, z), land.path(x, z)
					local patch = math.noise(x / 24, z / 24, 11)
					local slope = math.abs(land.height(x + 3, z) - h) + math.abs(land.height(x, z + 3) - h)
					local mat = M.LeafyGrass
					-- No grass blades through the lodge boards.
					if math.abs(x) < 38 and z > -84 and z < 4 then
						wall, wet = 0, 1
					end
					if wall > 0.12 and slope > 3.4 then
						mat = if patch > 0.1 then M.Slate else M.Rock
					elseif wet > 0.25 then
						mat = M.Mud
					elseif path > 0.35 then
						mat = if patch > 0.25 then M.Mud else M.Ground
					elseif patch > 0.32 then
						mat = M.Ground
					elseif patch < -0.2 then
						mat = M.Grass
					end
					for iy = 1, ny do
						local bottom = minY + (iy - 1) * R
						-- The drawn surface sits half a cell above the filled height.
						local fill = math.clamp((h - R / 2 - bottom) / R, 0, 1)
						if fill > 0 then
							mats[ix][iy][iz] = mat
							occ[ix][iy][iz] = fill
						end
					end
				end
			end
			terrain:WriteVoxels(
				Region3.new(Vector3.new(x0, minY, z0), Vector3.new(x1, maxY, z1)),
				R,
				mats :: any,
				occ :: any
			)
		end
	end
end

function World.build(cfg: any): Handles
	local land = Ground.new(cfg.Arena)
	local origin = Vector3.new(cfg.Arena.Origin.x, 0, cfg.Arena.Origin.z)
	writeTerrain(land)

	local root = Instance.new("Folder")
	root.Name = "PrimalHuntWorld"
	root.Parent = Workspace
	local props = Instance.new("Folder")
	props.Name = "Colliders"
	props.Parent = root

	local upright = CFrame.Angles(0, 0, math.pi / 2)
	for _, p in Layout.build(cfg.Arena, land) do
		local y = land.height(p.x, p.z)
		local at = CFrame.new(p.x, y, p.z)
		if p.kind == "tree" then
			local d = Layout.TrunkRadius * 2 * p.s
			collider(props, "Tree", Vector3.new(70, d, d), at * CFrame.new(0, 30, 0) * upright, Enum.PartType.Cylinder)
		elseif p.kind == "stump" then
			collider(
				props,
				"Stump",
				Vector3.new(24 * p.s, 17 * p.s, 17 * p.s),
				at * CFrame.new(0, 0.6 * p.s, 0) * upright,
				Enum.PartType.Cylinder
			)
		elseif p.kind == "rock" then
			local s = 5.4 * p.s
			collider(props, "Rock", Vector3.new(s, s, s), at * CFrame.new(0, s * 0.18, 0), Enum.PartType.Ball)
		elseif p.kind == "log" then
			collider(
				props,
				"Log",
				Vector3.new(20 * p.s, 4.4 * p.s, 4.4 * p.s),
				at * CFrame.Angles(0, -p.r, 0) * CFrame.new(0, 1.5 * p.s, 0),
				Enum.PartType.Cylinder
			)
		end
	end

	-- Fences nobody sees: the yard, the end of the valley, and the rim of the hunting ground.
	local function fence(x: number, z: number, w: number, d: number)
		collider(props, "Fence", Vector3.new(w, 220, d), CFrame.new(x, 60, z)).CanQuery = false
	end
	fence(0, 158, 80, 4)
	for _, side in { -1, 1 } do
		fence(side * 27, 122, 4, 76)
		fence(side * 62, 84, 70, 4)
		fence(side * 96, -10, 4, 190)
	end
	fence(0, -104, 200, 4)
	local half = cfg.Arena.HalfSize + 6
	fence(0, origin.Z - half, half * 2, 4)
	fence(0, origin.Z + half, half * 2, 4)
	fence(-half, origin.Z, 4, half * 2)
	fence(half, origin.Z, 4, half * 2)

	-- The lodge shell: walls with a wide door facing the gate, porch posts, and the ramp under the steps.
	local lodge = Instance.new("Folder")
	lodge.Name = "Lodge"
	lodge.Parent = root
	local wall = 26
	collider(lodge, "Back", Vector3.new(56, 40, 2), CFrame.new(0, 18, -68))
	for _, side in { -1, 1 } do
		collider(lodge, "Side", Vector3.new(2, 40, 50), CFrame.new(side * wall, 18, -43))
		collider(lodge, "Front", Vector3.new(16.5, 40, 2), CFrame.new(side * 18, 18, -18))
		collider(lodge, "Post", Vector3.new(2.4, 24, 2.4), CFrame.new(side * 17, 12, -3))
		collider(lodge, "Rail", Vector3.new(9, 3.4, 1), CFrame.new(side * 13, 4, -2.6)).CanQuery = false
		collider(lodge, "Rail", Vector3.new(1, 3.4, 14), CFrame.new(side * 17, 4, -10)).CanQuery = false
	end
	collider(lodge, "Hearth", Vector3.new(14, 12, 6), CFrame.new(0, 6, -64))
	collider(lodge, "HuntTable", Vector3.new(9, 3.4, 6), CFrame.new(0, 4, -40))
	collider(lodge, "Steps", Vector3.new(17, 1, 8), CFrame.new(0, 0.95, 1.4) * CFrame.Angles(0.31, 0, 0))

	local dummy = collider(root, "PracticeDummy", Vector3.new(3, 7, 3), CFrame.new(-17, land.height(-17, 26) + 3.5, 26))
	dummy.CanCollide = true

	return {
		root = root,
		dummyPart = dummy,
		groundY = function(x: number, z: number): number
			return land.height(x + origin.X, z + origin.Z)
		end,
		arenaOrigin = origin,
		lodgeSpawn = function(dx: number): Vector3
			return Vector3.new(dx, 6, -9)
		end,
	}
end

return World
