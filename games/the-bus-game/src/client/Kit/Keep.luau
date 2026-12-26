--!strict
--[[ Keep: holds on to skins (SurfaceAppearance) whose pictures are painted while the game runs.
  Keep.skin(skin)     call it once for each skin, right after it is made
The engine lets go of such pictures when no part has worn the skin for about half a minute. Worn again it shows wrong ones:
purple metal, or a coat without its tartan. Seen in Studio on 25 December 2026, docs/look.md. One tiny part far above the world
that always wears the skin is enough, nobody has to look at it. ]]
local AssetService = game:GetService("AssetService")

local Keep = {}
local HIGH = 1200
Keep.sources = {} :: { any } -- the engine needs the triangle as long as a part shows it
local waiting: { SurfaceAppearance } = {}
local base: MeshPart? = nil
local making = false

local function hang(part: MeshPart, skin: SurfaceAppearance)
	local keeper = part:Clone()
	keeper.Name = "Keeps " .. skin.Name
	skin:Clone().Parent = keeper
	keeper.Parent = workspace
end

local function triangle(): MeshPart
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "no memory for a triangle")
	table.insert(Keep.sources, mesh)
	local a = mesh:AddVertex(Vector3.new(0, 0, 0))
	local b = mesh:AddVertex(Vector3.new(1, 0, 0))
	local c = mesh:AddVertex(Vector3.new(0, 1, 1))
	mesh:AddTriangle(a, b, c)
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
		CollisionFidelity = Enum.CollisionFidelity.Box,
	})
	part.Size = Vector3.one * 0.05
	part.CFrame = CFrame.new(0, HIGH, 0)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	return part
end

function Keep.skin(skin: SurfaceAppearance)
	if base then
		hang(base, skin)
		return
	end
	table.insert(waiting, skin)
	if making then
		return
	end
	making = true
	task.spawn(function()
		local ok, made = pcall(triangle)
		making = false
		if not ok then
			warn("[Keep] skins may lose their pictures: " .. tostring(made)) -- the next skin tries again
			return
		end
		base = made
		for _, s in waiting do
			hang(made, s)
		end
		table.clear(waiting)
	end)
end

return Keep
