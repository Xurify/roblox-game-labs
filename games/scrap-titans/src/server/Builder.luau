--!strict
-- Authoritative garage block-grid builder: spawns a live 3D preview on the
-- player's garage bay, validates every place/remove/paint/undo action through
-- the pure Blueprint Sim module, and syncs live stats back to the client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Blueprint = require(ReplicatedStorage.Shared.Sim.Blueprint)
local Drive = require(ReplicatedStorage.Shared.Sim.Drive)
local MechGraph = require(ReplicatedStorage.Shared.Sim.MechGraph)

local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Net = require(script.Parent.Net)
local Progression = require(script.Parent.Progression)
local Session = require(script.Parent.Session)
local World = require(script.Parent.World)

type BuildSession = {
	player: Player,
	bay: number,
	padCf: CFrame,
	model: Model,
	history: { string },
}

local Builder = {}

local sessions: { [Player]: BuildSession } = {}

local function cellToCf(padCf: CFrame, x: number, y: number, z: number): CFrame
	local c = Config.Cell
	return padCf * CFrame.new(x * c, y * c + c / 2 + 0.5, z * c)
end

local function makePreviewPart(b: Blueprint.Block, padCf: CFrame): BasePart
	local def = Defs.get(b.id)
	local color, material = Defs.look(b.id, b.mut, b.paint)
	local kind = if def then def.kind else "frame"
	local c = Config.Cell
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if kind == "wheel" then
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(c * 0.72, c * 1.15, c * 1.15)
	elseif kind == "hover" then
		p.Size = Vector3.new(c * 0.96, c * 0.6, c * 0.96)
	elseif kind == "logic" then
		p.Size = Vector3.new(c * 0.72, c * 0.72, c * 0.72)
	elseif kind == "booster" then
		p.Size = Vector3.new(c * 0.82, c * 0.82, c * 0.96)
	elseif kind == "leg" then
		p.Size = Vector3.new(c * 0.62, c * 0.96, c * 0.62)
	else
		p.Size = Vector3.new(c * 0.96, c * 0.96, c * 0.96)
	end
	p.CFrame = cellToCf(padCf, b.x, b.y, b.z)
	p.Color = color
	p.Material = material
	p.Name = b.id
	p:SetAttribute("GridX", b.x)
	p:SetAttribute("GridY", b.y)
	p:SetAttribute("GridZ", b.z)
	p:SetAttribute("BlockId", b.id)
	if b.mut then
		p:SetAttribute("Mut", b.mut)
		local hl = Instance.new("SelectionBox")
		hl.Adornee = p
		hl.Color3 = color
		hl.LineThickness = 0.04
		hl.Parent = p
	end
	return p
end

local function rebuildPreview(bs: BuildSession, bp: Blueprint.Blueprint)
	bs.model:ClearAllChildren()
	-- Floor grid base plate so clicking on empty floor cells works easily too.
	local floor = Instance.new("Part")
	floor.Name = "BuildFloor"
	floor.Anchored = true
	floor.CanCollide = false
	floor.Transparency = 0.88
	floor.Color = Color3.fromRGB(90, 170, 255)
	floor.Material = Enum.Material.SmoothPlastic
	floor.Size =
		Vector3.new((Config.BuildBounds.x * 2 + 1) * Config.Cell, 0.2, (Config.BuildBounds.z * 2 + 1) * Config.Cell)
	floor.CFrame = bs.padCf * CFrame.new(0, 0.4, 0)
	floor.Parent = bs.model
	-- Mirror plane guide along X = 0.
	local mirror = Instance.new("Part")
	mirror.Name = "MirrorPlane"
	mirror.Anchored = true
	mirror.CanCollide = false
	mirror.CanQuery = false
	mirror.Transparency = 0.82
	mirror.Color = Color3.fromRGB(60, 220, 255)
	mirror.Material = Enum.Material.Neon
	mirror.Size =
		Vector3.new(0.08, (Config.BuildBounds.yMax + 1) * Config.Cell, (Config.BuildBounds.z * 2 + 1) * Config.Cell)
	mirror.CFrame = bs.padCf * CFrame.new(0, ((Config.BuildBounds.yMax + 1) * Config.Cell) / 2 + 0.5, 0)
	mirror.Parent = bs.model

	for _, b in bp.blocks do
		local p = makePreviewPart(b, bs.padCf)
		p.Parent = bs.model
	end
end

local function syncBuilder(player: Player, now: number)
	local prof = Data.get(player)
	local bs = sessions[player]
	if prof == nil or bs == nil then
		return
	end
	local bp = Session.activeBlueprint(player)
	local ctx = Progression.blueprintCtx(prof, now, bp)
	local report = Blueprint.validate(bp, ctx)
	local graph = MechGraph.build(bp.blocks, Defs.node)
	local s = graph.stats
	local speed, ride, n = 0, 0, 0
	for _, node in graph.nodes do
		if node.kind == s.driveKind then
			local d = Defs.get(node.id)
			if d then
				speed += d.speed or 30
				ride += d.rideHeight or 1
				n += 1
			end
		end
	end
	local driveParams = Drive.params(Config.Drive, {
		thrust = s.thrust,
		mass = s.mass,
		propulsion = s.propulsion,
		propulsionAtStart = math.max(1, s.propulsion),
		driveKind = s.driveKind,
		boosters = s.boosters,
		kindSpeed = if n > 0 then speed / n else 0,
		kindRide = if n > 0 then ride / n else 0,
	})
	-- Compute unplaced mutated counts.
	local mutStock: { [string]: number } = {}
	for k, total in prof.inv do
		if total > 0 then
			local id, mut = Defs.splitMutKey(k)
			local avail = ctx.mutAvailable(id, mut)
			if avail > 0 then
				mutStock[k] = avail
			end
		end
	end

	Net.sync(player, "builder", {
		bay = bs.bay,
		padPos = bs.padCf.Position,
		name = bp.name,
		cpu = report.cpu,
		cpuCap = ctx.cpuCap,
		ok = report.ok,
		reason = report.reason,
		blocks = s.count,
		mass = math.floor(s.mass * 10 + 0.5) / 10,
		speed = math.floor(driveParams.maxSpeed + 0.5),
		weapons = #s.weapons,
		drive = s.driveKind,
		symmetry = math.floor(Blueprint.symmetry(bp) * 100 + 0.5),
		canUndo = #bs.history > 0,
		mutStock = mutStock,
		modelName = bs.model.Name,
	})
end

function Builder.enter(player: Player, now: number?)
	local t = now or Clock.now()
	local st = Session.get(player)
	if st == nil then
		return
	end
	Builder.leave(player)
	Session.toGarage(st)
	local padCf = World.GaragePads[st.bay] or World.GaragePads[1]
	local model = Instance.new("Model")
	model.Name = "GaragePreview_" .. tostring(player.UserId)
	model.Parent = World.FxFolder
	local bs: BuildSession = {
		player = player,
		bay = st.bay,
		padCf = padCf,
		model = model,
		history = {},
	}
	sessions[player] = bs
	local bp = Session.activeBlueprint(player)
	rebuildPreview(bs, bp)
	syncBuilder(player, t)
end

function Builder.leave(player: Player)
	local bs = sessions[player]
	if bs then
		bs.model:Destroy()
		sessions[player] = nil
	end
end

function Builder.refresh(player: Player, now: number?)
	local bs = sessions[player]
	if bs == nil then
		return
	end
	local bp = Session.activeBlueprint(player)
	rebuildPreview(bs, bp)
	syncBuilder(player, now or Clock.now())
end

local function pushUndo(bs: BuildSession, bp: Blueprint.Blueprint)
	table.insert(bs.history, Blueprint.encode(bp))
	if #bs.history > 25 then
		table.remove(bs.history, 1)
	end
end

function Builder.place(
	player: Player,
	x: number,
	y: number,
	z: number,
	blockId: string,
	mut: string?,
	paint: string?,
	mirror: boolean,
	now: number
)
	local bs = sessions[player]
	local prof = Data.get(player)
	if bs == nil or prof == nil then
		return
	end
	local gx, gy, gz = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(z + 0.5)
	local bp = Session.activeBlueprint(player)
	local ctx = Progression.blueprintCtx(prof, now, bp)
	local safePaint = if paint and prof.paints[paint] then paint else nil
	pushUndo(bs, bp)
	local placed, why = Blueprint.place(bp, ctx, gx, gy, gz, blockId, mut, safePaint, mirror)
	if placed == 0 then
		table.remove(bs.history)
		Net.notify(player, "warn", why)
		return
	end
	Session.saveActive(player, bp)
	rebuildPreview(bs, bp)
	syncBuilder(player, now)
	Progression.sync(player, now)
end

function Builder.remove(player: Player, x: number, y: number, z: number, mirror: boolean, now: number)
	local bs = sessions[player]
	if bs == nil then
		return
	end
	local gx, gy, gz = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(z + 0.5)
	local bp = Session.activeBlueprint(player)
	pushUndo(bs, bp)
	local removed, why = Blueprint.remove(bp, gx, gy, gz, mirror)
	if #removed == 0 then
		table.remove(bs.history)
		Net.notify(player, "warn", why)
		return
	end
	Session.saveActive(player, bp)
	rebuildPreview(bs, bp)
	syncBuilder(player, now)
	Progression.sync(player, now)
end

function Builder.paint(player: Player, x: number, y: number, z: number, paintId: string, mirror: boolean, now: number)
	local bs = sessions[player]
	local prof = Data.get(player)
	if bs == nil or prof == nil then
		return
	end
	local rank = Progression.rank(prof)
	if rank < 2 then
		Net.notify(player, "warn", "Paint tool unlocks at Rank 2!")
		return
	end
	if not prof.paints[paintId] then
		Net.notify(player, "warn", "Paint not owned yet")
		return
	end
	local gx, gy, gz = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(z + 0.5)
	local bp = Session.activeBlueprint(player)
	pushUndo(bs, bp)
	local n = Blueprint.paint(bp, gx, gy, gz, paintId, mirror)
	if n == 0 then
		table.remove(bs.history)
		return
	end
	Session.saveActive(player, bp)
	rebuildPreview(bs, bp)
	syncBuilder(player, now)
end

function Builder.undo(player: Player, now: number)
	local bs = sessions[player]
	if bs == nil or #bs.history == 0 then
		return
	end
	local prevCode = table.remove(bs.history)
	if prevCode then
		local cur = Session.activeBlueprint(player)
		local restored = Blueprint.decode(cur.name, prevCode)
		Session.saveActive(player, restored)
		rebuildPreview(bs, restored)
		syncBuilder(player, now)
		Progression.sync(player, now)
	end
end

return Builder
