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

-- The mech hangs in a build jig so every drive, legs included, clears the turntable.
local JIG = 5

local function cellToCf(padCf: CFrame, x: number, y: number, z: number): CFrame
	local c = Config.Cell
	return padCf * CFrame.new(x * c, y * c + c / 2 + 0.5 + JIG, z * c)
end

-- Plain click targets; the owner's client dresses them.
local function makePreviewPart(b: Blueprint.Block, padCf: CFrame): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.CastShadow = false
	p.Size = Vector3.one * Config.Cell
	p.CFrame = cellToCf(padCf, b.x, b.y, b.z)
	p.Name = b.id
	p:SetAttribute("GridX", b.x)
	p:SetAttribute("GridY", b.y)
	p:SetAttribute("GridZ", b.z)
	p:SetAttribute("BlockId", b.id)
	p:SetAttribute("Mut", b.mut)
	p:SetAttribute("Paint", b.paint)
	return p
end

local rev = 0
local function rebuildPreview(bs: BuildSession, bp: Blueprint.Blueprint)
	bs.model:ClearAllChildren()
	rev += 1
	bs.model:SetAttribute("Still", true)
	bs.model:SetAttribute("Kit", bp.name)
	bs.model:SetAttribute("Owner", bs.player.UserId)
	bs.model:SetAttribute("Blocks", #bp.blocks)
	for _, b in bp.blocks do
		local p = makePreviewPart(b, bs.padCf)
		p.Parent = bs.model
	end
	bs.model:SetAttribute("Rev", rev)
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
		pad = bs.padCf,
		jig = JIG,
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
