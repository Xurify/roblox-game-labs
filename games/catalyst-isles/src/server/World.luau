--!strict
-- Builds every arena from code: tile floors with surface states, destructible pillars, oil
-- barrels, bank shrines, the Haven hub, terrain ocean and lighting. Engine primitives only.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

export type Tile = {
	part: BasePart,
	surface: string,
	base: string,
	revertAt: number,
	source: string?,
	fx: ParticleEmitter?,
	i: number,
	j: number,
}
export type Prop = {
	part: BasePart,
	kind: string, -- "pillar" | "barrel"
	hp: number,
	maxHp: number,
	alive: boolean,
	respawnAt: number,
	cframe: CFrame,
	size: Vector3,
}
export type Arena = {
	kind: string,
	slot: number,
	origin: Vector3,
	n: number,
	tileSize: number,
	half: number,
	tiles: { { Tile } },
	props: { Prop },
	spawns: { Vector3 },
	teamSpawns: { { Vector3 } },
	shrines: { BasePart },
	folder: Folder,
}

local World = {}
World.arenas = {} :: { [string]: Arena }

local SURFACE_LOOK: { [string]: { material: Enum.Material, color: Color3, transparency: number, reflect: number } } = {
	None = { material = Enum.Material.Slate, color = Color3.fromRGB(118, 112, 106), transparency = 0, reflect = 0 },
	Water = { material = Enum.Material.Glass, color = Color3.fromRGB(45, 140, 225), transparency = 0.25, reflect = 0.1 },
	Oil = {
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(28, 22, 34),
		transparency = 0,
		reflect = 0.4,
	},
	Grass = { material = Enum.Material.Grass, color = Color3.fromRGB(86, 165, 72), transparency = 0, reflect = 0 },
	Ice = { material = Enum.Material.Ice, color = Color3.fromRGB(175, 228, 255), transparency = 0, reflect = 0.2 },
	Burning = { material = Enum.Material.Neon, color = Color3.fromRGB(255, 112, 32), transparency = 0, reflect = 0 },
	Mud = { material = Enum.Material.Mud, color = Color3.fromRGB(104, 76, 50), transparency = 0, reflect = 0 },
	Miasma = { material = Enum.Material.Neon, color = Color3.fromRGB(112, 196, 58), transparency = 0.15, reflect = 0 },
}

-- Seconds a reaction-made surface lasts before reverting to the tile's base.
local SURFACE_SECONDS: { [string]: number } = {
	Burning = 6,
	Ice = 12,
	Mud = 10,
	Miasma = 8,
	Water = 16,
	Oil = 16,
	Grass = 20,
	None = 14,
}

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end
World.part = part

function World.paintTile(tile: Tile)
	local look = SURFACE_LOOK[tile.surface] or SURFACE_LOOK.None
	tile.part.Material = look.material
	tile.part.Color = look.color
	tile.part.Transparency = look.transparency
	tile.part.Reflectance = look.reflect
	local wantFx = tile.surface == "Burning" or tile.surface == "Miasma"
	if wantFx and not tile.fx then
		local e = Instance.new("ParticleEmitter")
		e.Rate = 6
		e.Lifetime = NumberRange.new(0.6, 1.1)
		e.Speed = NumberRange.new(4, 8)
		e.SpreadAngle = Vector2.new(15, 15)
		e.EmissionDirection = Enum.NormalId.Top
		e.LightEmission = 0.8
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) })
		e.Parent = tile.part
		tile.fx = e
	end
	if tile.fx then
		tile.fx.Enabled = wantFx
		tile.fx.Color = ColorSequence.new(look.color)
	end
end

function World.setSurface(tile: Tile, surface: string, now: number, source: string?)
	tile.surface = surface
	tile.source = source
	tile.revertAt = if surface == tile.base then math.huge else now + (SURFACE_SECONDS[surface] or 12)
	World.paintTile(tile)
end

function World.tileAt(arena: Arena, pos: Vector3): Tile?
	local i = math.floor((pos.X - arena.origin.X + arena.half) / arena.tileSize) + 1
	local j = math.floor((pos.Z - arena.origin.Z + arena.half) / arena.tileSize) + 1
	local row = arena.tiles[i]
	return if row then row[j] else nil
end

function World.tilesInRadius(arena: Arena, pos: Vector3, radius: number): { Tile }
	local out = {}
	local reach = math.ceil(radius / arena.tileSize) + 1
	local center = World.tileAt(arena, pos)
	local ci = if center then center.i else math.floor((pos.X - arena.origin.X + arena.half) / arena.tileSize) + 1
	local cj = if center then center.j else math.floor((pos.Z - arena.origin.Z + arena.half) / arena.tileSize) + 1
	for i = ci - reach, ci + reach do
		local row = arena.tiles[i]
		if row then
			for j = cj - reach, cj + reach do
				local t = row[j]
				if t then
					local d = Vector3.new(t.part.Position.X - pos.X, 0, t.part.Position.Z - pos.Z).Magnitude
					if d <= radius + arena.tileSize * 0.5 then
						table.insert(out, t)
					end
				end
			end
		end
	end
	return out
end

function World.inBounds(arena: Arena, pos: Vector3, margin: number): Vector3
	local o = arena.origin
	local h = arena.half - margin
	return Vector3.new(math.clamp(pos.X, o.X - h, o.X + h), pos.Y, math.clamp(pos.Z, o.Z - h, o.Z + h))
end

function World.randomPoint(arena: Arena, rng: Random, margin: number): Vector3
	local h = arena.half - margin
	return arena.origin + Vector3.new(rng:NextNumber(-h, h), 3, rng:NextNumber(-h, h))
end

local function baseSurface(kind: string, i: number, j: number, n: number, seed: number): string
	local ci, cj = i - (n + 1) / 2, j - (n + 1) / 2
	if math.abs(ci) <= 1.5 and math.abs(cj) <= 1.5 and kind ~= "raid" then
		return "None"
	end
	local a = math.noise(i * 0.21 + seed, j * 0.21 - seed, 0.37)
	local b = math.noise(i * 0.27 - seed, j * 0.27 + seed, 4.1)
	if a > 0.28 then
		return "Water"
	elseif a < -0.3 then
		return "Grass"
	elseif b > 0.33 then
		return "Oil"
	end
	return "None"
end

local function addProp(arena: Arena, kind: string, pos: Vector3)
	local size = if kind == "pillar" then Vector3.new(5, 16, 5) else Vector3.new(4, 5, 4)
	local cf = CFrame.new(pos + Vector3.new(0, size.Y / 2, 0))
	local hp = if kind == "pillar" then 90 else 30
	local p = part({
		Name = if kind == "pillar" then "Pillar" else "OilBarrel",
		Size = size,
		CFrame = cf,
		Material = if kind == "pillar" then Enum.Material.Basalt else Enum.Material.Metal,
		Color = if kind == "pillar" then Color3.fromRGB(96, 92, 104) else Color3.fromRGB(190, 40, 40),
		Shape = if kind == "barrel" then Enum.PartType.Cylinder else Enum.PartType.Block,
	})
	if kind == "barrel" then
		p.Size = Vector3.new(5, 4, 4)
		p.CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local glow = part({
			Name = "Band",
			Size = Vector3.new(0.6, 4.2, 4.2),
			CFrame = p.CFrame,
			Material = Enum.Material.Neon,
			Color = Color3.fromRGB(255, 200, 40),
			Shape = Enum.PartType.Cylinder,
			CanCollide = false,
		})
		glow.Parent = p
	end
	p:SetAttribute("PropKind", kind)
	p.Parent = arena.folder
	table.insert(arena.props, {
		part = p,
		kind = kind,
		hp = hp,
		maxHp = hp,
		alive = true,
		respawnAt = 0,
		cframe = p.CFrame,
		size = p.Size,
	})
end

function World.restoreProp(arena: Arena, prop: Prop)
	prop.alive = true
	prop.hp = prop.maxHp
	prop.part.Transparency = 0
	prop.part.CanCollide = true
	prop.part.CFrame = prop.cframe
	for _, child in prop.part:GetChildren() do
		if child:IsA("BasePart") then
			child.Transparency = 0
		end
	end
	prop.part.Parent = arena.folder
end

function World.breakProp(prop: Prop, now: number)
	prop.alive = false
	prop.respawnAt = now + (if prop.kind == "pillar" then 25 else 18)
	local cf = prop.part.CFrame
	prop.part.Transparency = 1
	prop.part.CanCollide = false
	for _, child in prop.part:GetChildren() do
		if child:IsA("BasePart") then
			child.Transparency = 1
		end
	end
	for k = 1, 6 do
		local chunk = part({
			Anchored = false,
			Size = Vector3.new(1.6, 1.6, 1.6),
			CFrame = cf * CFrame.new(math.random(-2, 2), math.random(-3, 3), math.random(-2, 2)),
			Material = prop.part.Material,
			Color = prop.part.Color,
			CanCollide = false,
		})
		chunk.AssemblyLinearVelocity = Vector3.new(math.random(-30, 30), 40 + k * 4, math.random(-30, 30))
		chunk.Parent = Workspace
		task.delay(1.6, function()
			chunk:Destroy()
		end)
	end
end

local ORIGINS: { [string]: (slot: number) -> Vector3 } = {
	battle = function(_slot: number): Vector3
		return Vector3.new(0, 0, 0)
	end,
	ranked = function(slot: number): Vector3
		return Vector3.new(420 + slot * 190, 0, 0)
	end,
	raid = function(slot: number): Vector3
		return Vector3.new(0, 0, 420 + slot * 210)
	end,
}

local SIZES: { [string]: number } = { battle = 16, ranked = 10, raid = 13 }

function World.arena(kind: string, slot: number): Arena
	local key = `{kind}{slot}`
	local existing = World.arenas[key]
	if existing then
		return existing
	end
	local n = SIZES[kind] or 12
	local tileSize = 10
	local origin = ORIGINS[kind](slot)
	local folder = Instance.new("Folder")
	folder.Name = `Arena_{key}`
	folder.Parent = Workspace
	local arena: Arena = {
		kind = kind,
		slot = slot,
		origin = origin,
		n = n,
		tileSize = tileSize,
		half = n * tileSize / 2,
		tiles = {},
		props = {},
		spawns = {},
		teamSpawns = { {}, {} },
		shrines = {},
		folder = folder,
	}
	local seed = (#kind * 13 + slot * 7) % 50 + 0.5
	for i = 1, n do
		arena.tiles[i] = {}
		for j = 1, n do
			local surface = baseSurface(kind, i, j, n, seed)
			local p = part({
				Name = "Tile",
				Size = Vector3.new(tileSize, 4, tileSize),
				Position = origin
					+ Vector3.new((i - 0.5) * tileSize - arena.half, -2, (j - 0.5) * tileSize - arena.half),
			})
			p.Parent = folder
			local tile: Tile = {
				part = p,
				surface = surface,
				base = surface,
				revertAt = math.huge,
				source = nil,
				fx = nil,
				i = i,
				j = j,
			}
			World.paintTile(tile)
			arena.tiles[i][j] = tile
		end
	end
	-- Rim walls so nobody walks off by accident (low, so knockback can still launch you).
	for side = 1, 4 do
		local horizontal = side <= 2
		local sign = if side % 2 == 0 then 1 else -1
		local wall = part({
			Name = "Rim",
			Size = if horizontal then Vector3.new(arena.half * 2 + 4, 3, 2) else Vector3.new(2, 3, arena.half * 2 + 4),
			Position = origin + (if horizontal
				then Vector3.new(0, 1.5, sign * (arena.half + 1))
				else Vector3.new(sign * (arena.half + 1), 1.5, 0)),
			Material = Enum.Material.Neon,
			Color = if kind == "raid"
				then Color3.fromRGB(120, 200, 255)
				elseif kind == "ranked" then Color3.fromRGB(255, 196, 70)
				else Color3.fromRGB(255, 120, 60),
			Transparency = 0.35,
		})
		wall.Parent = folder
	end
	-- Spawns: a ring near the rim, and two team sides.
	for k = 1, 10 do
		local a = (k / 10) * math.pi * 2
		local r = arena.half - 12
		table.insert(arena.spawns, origin + Vector3.new(math.cos(a) * r, 4, math.sin(a) * r))
	end
	for k = 1, 4 do
		local x = (k - 2.5) * 10
		table.insert(arena.teamSpawns[1], origin + Vector3.new(x, 4, -arena.half + 10))
		table.insert(arena.teamSpawns[2], origin + Vector3.new(x, 4, arena.half - 10))
	end
	-- Props.
	local rng = Random.new(slot * 31 + #kind)
	local propCount = if kind == "battle" then 8 else 4
	for k = 1, propCount do
		local a = (k / propCount) * math.pi * 2 + 0.3
		local r = arena.half * (if k % 2 == 0 then 0.35 else 0.62)
		addProp(arena, "pillar", origin + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r))
	end
	local barrelCount = if kind == "raid" then 4 else 6
	for _ = 1, barrelCount do
		local p = World.randomPoint(arena, rng, 14)
		addProp(arena, "barrel", Vector3.new(p.X, origin.Y, p.Z))
	end
	if kind == "battle" then
		for k = 1, 2 do
			local x = if k == 1 then -arena.half * 0.55 else arena.half * 0.55
			local shrine = part({
				Name = "BankShrine",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(1, 10, 10),
				CFrame = CFrame.new(origin + Vector3.new(x, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				Material = Enum.Material.Neon,
				Color = Color3.fromRGB(80, 230, 255),
				CanCollide = false,
			})
			local beamTop = part({
				Name = "ShrineGlow",
				Size = Vector3.new(1.2, 18, 1.2),
				Position = origin + Vector3.new(x, 9, 0),
				Material = Enum.Material.Neon,
				Color = Color3.fromRGB(80, 230, 255),
				Transparency = 0.5,
				CanCollide = false,
			})
			beamTop.Parent = shrine
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(200, 50)
			bb.StudsOffsetWorldSpace = Vector3.new(0, 12, 0)
			bb.AlwaysOnTop = true
			bb.MaxDistance = 140
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = "BANK SHRINE"
			label.TextColor3 = Color3.fromRGB(180, 250, 255)
			label.TextStrokeTransparency = 0.2
			label.Font = Enum.Font.GothamBlack
			label.TextScaled = true
			label.Parent = bb
			bb.Parent = beamTop
			shrine.Parent = folder
			table.insert(arena.shrines, shrine)
		end
	end
	-- Terrain island under the arena.
	local terrain = Workspace.Terrain
	terrain:FillBlock(
		CFrame.new(origin + Vector3.new(0, -9, 0)),
		Vector3.new(arena.half * 2 + 24, 10, arena.half * 2 + 24),
		Enum.Material.Sand
	)
	terrain:FillBall(origin + Vector3.new(0, -26, 0), arena.half * 1.05, Enum.Material.Rock)
	World.arenas[key] = arena
	return arena
end

local function prompt(parent: BasePart, name: string, action: string)
	local pp = Instance.new("ProximityPrompt")
	pp.Name = name
	pp.ActionText = action
	pp.ObjectText = name
	pp.HoldDuration = 0
	pp.MaxActivationDistance = 14
	pp.RequiresLineOfSight = false
	pp.Parent = parent
end

local function label(parent: BasePart, text: string, color: Color3)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(220, 46)
	bb.StudsOffsetWorldSpace = Vector3.new(0, parent.Size.Y / 2 + 3, 0)
	bb.MaxDistance = 120
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.2
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Parent = bb
	bb.Parent = parent
end

-- The Haven: hub plaza south of the Battlegrounds with merchant, forge, exchange and map.
function World.buildHaven()
	local folder = Instance.new("Folder")
	folder.Name = "Haven"
	folder.Parent = Workspace
	local center = Vector3.new(0, 0, -128)
	local plaza = part({
		Name = "Plaza",
		Size = Vector3.new(90, 4, 46),
		Position = center + Vector3.new(0, -2, 0),
		Material = Enum.Material.Cobblestone,
		Color = Color3.fromRGB(196, 176, 140),
	})
	plaza.Parent = folder
	local bridge = part({
		Name = "Bridge",
		Size = Vector3.new(16, 2, 30),
		Position = Vector3.new(0, -1, -95),
		Material = Enum.Material.WoodPlanks,
		Color = Color3.fromRGB(150, 104, 64),
	})
	bridge.Parent = folder
	local stations = {
		{ name = "Merchant", action = "Browse", x = -32, color = Color3.fromRGB(255, 200, 80) },
		{ name = "Relic Forge", action = "Infuse", x = -12, color = Color3.fromRGB(255, 120, 60) },
		{ name = "Relic Exchange", action = "Trade", x = 12, color = Color3.fromRGB(120, 220, 255) },
		{ name = "Archipelago", action = "Open map", x = 32, color = Color3.fromRGB(140, 255, 160) },
	}
	for _, s in stations do
		local stall = part({
			Name = s.name,
			Size = Vector3.new(10, 8, 8),
			Position = center + Vector3.new(s.x, 4, -12),
			Material = Enum.Material.WoodPlanks,
			Color = Color3.fromRGB(122, 86, 58),
		})
		local roof = part({
			Name = "Roof",
			Size = Vector3.new(12, 1, 10),
			Position = center + Vector3.new(s.x, 8.6, -12),
			Material = Enum.Material.Neon,
			Color = s.color,
		})
		roof.Parent = stall
		label(stall, s.name, s.color)
		prompt(stall, s.name, s.action)
		stall.Parent = folder
	end
	Workspace.Terrain:FillBlock(CFrame.new(center + Vector3.new(0, -8, 0)), Vector3.new(100, 8, 56), Enum.Material.Sand)
end

function World.buildEnvironment()
	local terrain = Workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(30, 120, 170)
	terrain.WaterWaveSize = 0.2
	terrain.WaterTransparency = 0.5
	terrain:FillBlock(CFrame.new(150, -10, 150), Vector3.new(1400, 8, 1400), Enum.Material.Water)
	terrain:FillBlock(CFrame.new(150, -18, 150), Vector3.new(1400, 8, 1400), Enum.Material.Sand)
	-- Decorative distant isles: the archipelago on the horizon.
	local rng = Random.new(7)
	for k = 1, 9 do
		local a = k / 9 * math.pi * 2
		local p = Vector3.new(math.cos(a) * 330, -10, math.sin(a) * 330 + 150)
		terrain:FillBall(p, rng:NextNumber(18, 34), Enum.Material.Rock)
		terrain:FillBall(p + Vector3.new(0, 10, 0), rng:NextNumber(10, 18), Enum.Material.Grass)
	end
	Lighting.ClockTime = 15.5
	Lighting.Ambient = Color3.fromRGB(70, 70, 90)
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 160)
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(200, 215, 235)
	atmosphere.Decay = Color3.fromRGB(110, 130, 170)
	atmosphere.Glare = 0.3
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.4
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Grade"
	cc.Saturation = 0.15
	cc.Contrast = 0.08
	cc.Parent = Lighting
	local sun = Instance.new("SunRaysEffect")
	sun.Intensity = 0.06
	sun.Parent = Lighting
	local sky = Instance.new("Sky")
	sky.SunAngularSize = 14
	sky.Parent = Lighting
end

-- Weather visuals for the hourly world boss.
function World.setWeather(weather: string?)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	local cc = Lighting:FindFirstChild("Grade")
	local looks: { [string]: { Color3 } } = {
		Rain = { Color3.fromRGB(120, 140, 170), Color3.fromRGB(200, 215, 255) },
		Heatwave = { Color3.fromRGB(255, 170, 110), Color3.fromRGB(255, 220, 190) },
		Snow = { Color3.fromRGB(220, 235, 255), Color3.fromRGB(230, 245, 255) },
		Smog = { Color3.fromRGB(150, 190, 100), Color3.fromRGB(220, 255, 200) },
	}
	local look = if weather then looks[weather] else nil
	if atmosphere then
		atmosphere.Color = if look then look[1] else Color3.fromRGB(200, 215, 235)
		atmosphere.Density = if look then 0.45 else 0.3
	end
	if cc and cc:IsA("ColorCorrectionEffect") then
		cc.TintColor = if look then look[2] else Color3.new(1, 1, 1)
	end
	Lighting.ClockTime = if weather == "Rain" or weather == "Smog" then 17.6 else 15.5
end

return World
