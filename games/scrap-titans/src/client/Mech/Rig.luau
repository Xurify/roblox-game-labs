--!strict
-- Live mechs. The server moves plain colliders; this dresses them in sculpted parts and gives them
-- weight: planted two-bone legs, body bob and lean, arms that follow the aim, recoil and scorching.
-- Broken parts keep their dress and ride the server's debris.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(script.Parent.Parent.Art)
local Graft = require(ReplicatedStorage.Shared.Sim.Graft)
local Rules = require(ReplicatedStorage.Shared.Sim.Climb)
local Muzzle = require(ReplicatedStorage.Shared.Sim.Muzzle)
local Look = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local Pilot = require(script.Parent.Pilot)

export type Shell = {
	mesh: MeshPart,
	part: BasePart,
	piece: Look.Piece,
	rest: CFrame, -- from the core while attached, from the part once free
	offset: CFrame,
	size1: Vector3, -- the same three at size 1, so a growing robot can be redrawn at any size
	rest1: CFrame,
	offset1: CFrame,
	fp: CFrame?, -- place in the view from the cockpit
	hollow: boolean?, -- outline of an arm that is not there yet
	free: boolean,
	held: number?, -- 0 to 1 while the magnet pulls it into a fist
	heldFrom: CFrame?,
	claimed: boolean?, -- drawn at club size from the first time a hand took it
	kick: number,
	bare: boolean,
	pop: number,
	leg: Leg?,
}
export type Leg = {
	side: number,
	hip: Vector3,
	foot: Vector3,
	from: Vector3,
	t: number?,
	dur: number,
	part: BasePart,
	thigh: CFrame,
	shin: CFrame,
	sole: CFrame,
	floorY: number,
	rayAt: number,
	rayX: number,
	rayZ: number,
}
export type Rig = {
	id: number,
	model: Model,
	root: BasePart,
	folder: Model,
	shells: { Shell },
	byPart: { [BasePart]: { Shell } },
	legs: { Leg },
	scheme: Look.Scheme,
	side: string,
	pos: Vector3,
	vel: Vector3,
	yawRate: number,
	look: Vector3,
	bob: number,
	bobVel: number,
	pitch: number,
	pitchVel: number,
	roll: number,
	aim: number,
	aimGoal: number,
	aimHold: number,
	phase: number,
	spin: number,
	flinch: number,
	swing: number?, -- club swing clock
	hand: CFrame, -- right fist, where a stolen limb is carried
	blocks: { Look.Block }, -- as built, with the collider for each, so a paper doll can show what is gone
	parts: { BasePart },
	boss: boolean,
	still: boolean,
	posedStill: boolean,
	farAt: number,
	ghost: boolean, -- thinned out because it stands in front of the player or the crosshair
	ghostAt: number, -- os.clock of the next look
	name: string,
	k: number, -- how large it is drawn: 1 is a cell of 2 studs
	goal: number, -- how large the server's machine is
	growFrom: number,
	growAt: number?,
	rev: number,
	stale: boolean, -- new parts are on their way; keep the old shell until they are here
	dropAt: number?, -- falling out of the sky since
	sparkAt: number,
	socket: string, -- where the last limb went on
	inside: boolean, -- the pilot looks out of its head: only the limbs are drawn, hung on the view
	wasInside: boolean,
	near: boolean, -- the view is on its way in or out, close behind the pilot's head
	seat: Pilot.Seat?, -- the player who drives it
	vacant: boolean, -- nobody in it: the window stands open and its eyes are off
	asleep: boolean, -- dark and slumped until somebody has sat down
	power: number, -- 0 asleep, 1 standing up straight
	hatch: number, -- the window: 0 shut, 1 open
	sit: CFrame, -- where the pilot's hips are, from the torso, at the size of `goal`
}

local GHOST = 0.82 -- how see-through a machine gets that stands in your view, with whoever sits in it
local HOLLOW = Color3.fromRGB(196, 240, 255) -- the light an arm is made of that is not there yet
local Rig = {}
Rig.All = {} :: { [number]: Rig }
Rig.Sight = 0 -- how far from the camera the foe under the crosshair is; 0 without one
Rig.OnStomp = nil :: ((rig: Rig, pos: Vector3, force: number) -> ())?
Rig.OnSwing = nil :: ((rig: Rig) -> ())?
Rig.OnLift = nil :: ((rig: Rig) -> ())?
Rig.OnLand = nil :: ((rig: Rig) -> ())?
Rig.OnGrow = nil :: ((rig: Rig, grew: boolean) -> ())?
Rig.OnSpark = nil :: ((pos: Vector3) -> ())?
Rig.OnFired = nil :: ((rig: Rig, key: number) -> ())?
-- What your own hands do, from the keys and the mouse: walking, turning the view, and where it points.
Rig.Drive = { walk = Vector2.zero, turn = Vector2.zero, fire = false, aim = nil :: Vector3? }
Rig.OnBare = nil :: ((pos: Vector3, tint: Color3, size: Vector3) -> ())?

local me = Players.LocalPlayer
local bin = Instance.new("Folder")
bin.Name = "MechShells"

local down = RaycastParams.new()
down.FilterType = Enum.RaycastFilterType.Include
down.FilterDescendantsInstances = {}

local function pieceMesh(piece: Look.Piece, parent: Instance): (MeshPart?, CFrame)
	local t = Parts.get(piece.name)
	if t == nil then
		return nil, CFrame.identity
	end
	local m = t:Clone()
	m.Size = t.Size * piece.scale
	m.Color = piece.tint
	m.Anchored = true
	m.CanCollide = false
	m.CanQuery = false
	m.CanTouch = false
	m.CastShadow = not piece.glow
	if string.sub(piece.name, -5) == "glass" then
		m.Transparency = Look.Glass
		m.CastShadow = false
	end
	if piece.glow then
		m.Material = Enum.Material.Neon
	end
	m.Parent = parent
	return m, piece.cf * CFrame.new(((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * piece.scale)
end

local function readBlocks(model: Instance): ({ Look.Block }, { BasePart })
	local blocks: { Look.Block } = {}
	local parts: { BasePart } = {}
	for _, p in model:GetChildren() do
		local id = p:GetAttribute("BlockId")
		if p:IsA("BasePart") and type(id) == "string" then
			table.insert(blocks, {
				x = p:GetAttribute("GridX") :: number,
				y = p:GetAttribute("GridY") :: number,
				z = p:GetAttribute("GridZ") :: number,
				id = id,
				mut = p:GetAttribute("Mut") :: string?,
				paint = p:GetAttribute("Paint") :: string?,
				big = p:GetAttribute("Big") :: number?,
				seat = p:GetAttribute("Seat") :: Vector3?,
			})
			table.insert(parts, p)
		end
	end
	return blocks, parts
end

local function sideOf(model: Model): string
	if model:GetAttribute("Owner") == me.UserId then
		return "own"
	end
	local team = model:GetAttribute("Team")
	if model:GetAttribute("Boss") then
		return "foe"
	end
	local mine = 0
	for _, r in Rig.All do
		if r.model:GetAttribute("Owner") == me.UserId then
			mine = r.model:GetAttribute("Team") :: number
		end
	end
	if mine == 0 then
		mine = (me:GetAttribute("Team") :: number?) or 0
	end
	if type(team) == "number" and team > 0 then
		return if team == mine or mine == 0 and team == 1 then "ally" else "foe"
	end
	return "none"
end

local function tintAt(tint: Color3, hp: number): Color3
	if hp >= 0.95 then
		return tint
	end
	return tint:Lerp(Color3.fromRGB(46, 34, 34), (1 - hp) * 0.75)
end

local function refresh(rig: Rig, part: BasePart)
	local hp = (part:GetAttribute("Hp") :: number?) or 1
	for _, s in rig.byPart[part] or {} do
		if not s.piece.glow then
			if hp < 0.45 and s.piece.shell and not s.bare and s.piece.group ~= "thigh" and s.piece.group ~= "shin" then
				s.bare = true
				local bare = Parts.get("frame")
				if bare then
					local cb = Rig.OnBare
					if cb then
						cb(s.mesh.Position, s.piece.tint, s.mesh.Size)
					end
					local m = bare:Clone()
					s.size1 = bare.Size * (rig.boss and 2 or 1.02)
					m.Size = s.size1 * rig.k
					m.Anchored = true
					m.CanCollide = false
					m.CanQuery = false
					m.CanTouch = false
					m.CFrame = s.mesh.CFrame
					m.Parent = rig.folder
					s.mesh:Destroy()
					s.mesh = m
					s.offset1 = CFrame.new((bare:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
					s.offset = CFrame.new(s.offset1.Position * rig.k)
				end
			end
			s.mesh.Color = tintAt(if s.bare then Color3.fromRGB(120, 104, 96) else s.piece.tint, hp)
		end
	end
end

local function release(rig: Rig, part: BasePart)
	for _, s in rig.byPart[part] or {} do
		if s.hollow then
			s.mesh.Transparency = 1
		elseif not s.free then
			s.free = true
			s.rest = part.CFrame:ToObjectSpace(s.mesh.CFrame)
			s.kick = 0
			if s.piece.glow then
				s.mesh.Material = Enum.Material.SmoothPlastic
				s.mesh.Color = Color3.fromRGB(40, 36, 40)
			end
		end
	end
end

local function drop(rig: Rig, part: BasePart)
	for _, s in rig.byPart[part] or {} do
		s.mesh:Destroy()
		local i = table.find(rig.shells, s)
		if i then
			table.remove(rig.shells, i)
		end
	end
	rig.byPart[part] = nil
end

local FLOOR = 10.5 -- studs from the core down to the sole at size 1
local function sized(cf: CFrame, k: number): CFrame
	return if k == 1 then cf else CFrame.new(cf.Position * k) * cf.Rotation
end

-- Draws everything that still hangs on the robot at another size.
local function rescale(rig: Rig, k: number)
	rig.k = k
	for _, s in rig.shells do
		if not s.free then
			s.mesh.Size = s.size1 * k
			s.rest = sized(s.rest1, k)
			s.offset = sized(s.offset1, k)
		end
	end
end

-- Lamps off at once, or on one after the other, and the light in the cabin with them.
function Rig.wake(rig: Rig, on: boolean)
	rig.asleep = not on
	local seat = rig.seat
	if seat then
		Pilot.light(seat, on)
	end
	local n = 0
	for _, s in rig.shells do
		if s.piece.glow and not s.hollow then
			local mesh = s.mesh
			local function set()
				mesh.Color = if on then s.piece.tint else Color3.fromRGB(44, 48, 60)
				mesh.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
			end
			if on and s.piece.name ~= "cabinglow" then
				n += 1
				task.delay(n * 0.12, function()
					if not rig.asleep and not s.free then
						set()
					end
				end)
			else
				set()
			end
		end
	end
end

-- Something the person in the seat does: lever | duck | fist | cheer.
function Rig.act(rig: Rig, what: string)
	if rig.seat then
		Pilot.act(rig.seat, what)
	end
end

-- The name of whoever drives it, painted under the window at the back and the front.
local function sign(mesh: MeshPart, owner: number)
	local player = Players:GetPlayerByUserId(owner)
	if player == nil then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Name"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(600, 144)
	gui.LightInfluence = 0.8
	gui.ZOffset = 0.02
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(0.9, 0.92)
	text.Position = UDim2.fromScale(0.05, 0.04)
	text.Font = Enum.Font.LuckiestGuy
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(38, 46, 62)
	text.Text = player.DisplayName
	text.Parent = gui
	gui.Parent = mesh
end

-- Hangs the sculpted parts on the server's blocks. Runs again whenever the set of blocks changes.
local function dress(rig: Rig)
	local model, root, folder = rig.model, rig.root, rig.folder
	local blocks, parts = readBlocks(model)
	rig.blocks, rig.parts = blocks, parts
	local cell = model:GetAttribute("Cell")
	rig.goal = if type(cell) == "number" and not rig.boss then cell / 2 else 1
	local still, k = rig.still, rig.goal
	rig.k = k
	-- A player's machine has an open cockpit where the others have a head.
	local owner = model:GetAttribute("Owner")
	local crewed = (type(owner) == "number" and owner ~= 0 or rig.vacant) and not rig.boss and not still
	if crewed then
		Look.crew(rig.scheme, k)
	else
		rig.scheme.pod = nil
	end
	table.clear(rig.legs)
	local rootCf = root.CFrame
	local legByPart: { [BasePart]: Leg } = {}
	for i, b in blocks do
		if b.id == "leg" then
			local hip = rootCf:PointToObjectSpace(parts[i].Position)
			local s = if hip.X < 0 then -1 else 1
			local foot = parts[i].Position + rootCf.RightVector * 0.5 * s * k - Vector3.new(0, 5.4 * k, 0)
			local leg: Leg = {
				side = s,
				hip = hip,
				foot = foot,
				from = foot,
				t = nil,
				dur = 0.25,
				part = parts[i],
				thigh = CFrame.identity,
				shin = CFrame.identity,
				sole = CFrame.identity,
				floorY = foot.Y,
				rayAt = 0,
				rayX = math.huge,
				rayZ = math.huge,
			}
			table.insert(rig.legs, leg)
			legByPart[parts[i]] = leg
		end
	end
	local podded = false
	for _, piece in Look.pieces(blocks, rig.scheme) do
		podded = podded or piece.name == "hull"
		local part = parts[piece.key]
		local mesh, offset = pieceMesh(piece, folder)
		if mesh then
			local rest1 = sized(rootCf:ToObjectSpace(part.CFrame), 1 / k)
			local s: Shell = {
				mesh = mesh,
				part = part,
				piece = piece,
				rest = rest1,
				offset = offset,
				size1 = mesh.Size,
				rest1 = rest1,
				offset1 = offset,
				free = false,
				kick = 0,
				bare = false,
				pop = 1,
				leg = legByPart[part],
			}
			if piece.name == "nameplate" and type(owner) == "number" then
				sign(mesh, owner)
			end
			table.insert(rig.shells, s)
			local list = rig.byPart[part]
			if list then
				table.insert(list, s)
			else
				rig.byPart[part] = { s }
			end
		end
	end
	for _, part in parts do
		if not still then
			part:GetAttributeChangedSignal("Hp"):Connect(function()
				refresh(rig, part)
			end)
			part.AncestryChanged:Connect(function(_, parent)
				if parent == nil or not part:IsDescendantOf(workspace) then
					-- A robot that is being refitted loses its colliders first; its shell waits for the new ones.
					local list = rig.byPart[part]
					if not (rig.stale and list and list[1] and not list[1].free) then
						drop(rig, part)
					end
				elseif not part:IsDescendantOf(model) or model.Parent == nil or model.Parent.Name == "Debris" then
					release(rig, part)
				end
			end)
			if ((part:GetAttribute("Hp") :: number?) or 1) < 1 then
				refresh(rig, part)
			end
		end
	end
	if podded and type(owner) == "number" and owner ~= 0 then
		local seat = rig.seat or Pilot.seat(owner, folder)
		rig.seat = seat
		local pod = rig.scheme.pod :: Look.Pod
		rig.sit = CFrame.new(pod.seat * k)
		Pilot.resize(seat, pod.scale * k)
		if seat.lit == rig.asleep then
			Pilot.light(seat, not rig.asleep)
		end
	elseif rig.seat then
		Pilot.drop(rig.seat)
		rig.seat = nil
	end
	-- The arm that is not there: a see-through one in the empty socket, asking to be filled.
	if model:GetAttribute("Climb") and rig.side == "own" then
		local has: { [string]: boolean } = {}
		for _, p in parts do
			local at = p:GetAttribute("Socket")
			if type(at) == "string" then
				has[at] = true
			end
		end
		local empty = if not has.armL then "armL" elseif not has.armR then "armR" else nil
		if empty then
			local first = Graft.part(empty, Rules.StartArm)[2] -- after the joint: the upper arm
			local side = if empty == "armL" then -1 else 1
			local x, y, z = Graft.at(first)
			local at = CFrame.new((x - 0.35 * side) * 2, (y - 2) * 2, z * 2)
			-- a faint body and a bright rim
			for i = 1, 2 do
				local piece: Look.Piece = {
					key = 0,
					name = "hollowarm",
					cf = CFrame.identity,
					tint = HOLLOW,
					scale = (first.big or 1) * (if i == 1 then 1 else 1.01),
					group = empty,
					side = side,
					glow = false,
					shell = false,
				}
				local mesh, offset = pieceMesh(piece, folder)
				if mesh then
					mesh.Material = if i == 1 then Enum.Material.Neon else Enum.Material.ForceField
					mesh.Transparency = if i == 1 then 0.84 else 0
					mesh.CastShadow = false
					local s: Shell = {
						mesh = mesh,
						part = root,
						piece = piece,
						rest = at,
						offset = offset,
						size1 = mesh.Size,
						rest1 = at,
						offset1 = offset,
						hollow = true,
						free = false,
						kick = 0,
						bare = false,
						pop = 1,
						leg = nil,
					}
					table.insert(rig.shells, s)
				end
			end
		end
	end
	rescale(rig, k)
	if rig.asleep then
		Rig.wake(rig, false)
	end
end

-- New parts on a machine that stays where it is.
local function redress(rig: Rig)
	local from = rig.k
	for i = #rig.shells, 1, -1 do
		local s = rig.shells[i]
		if not s.free then
			s.mesh:Destroy()
			rig.byPart[s.part] = nil
			table.remove(rig.shells, i)
		end
	end
	-- The limb that flew over is now drawn on the robot itself.
	for _, other in Rig.All do
		for _, s in other.shells do
			local chunk = s.part.Parent
			if s.free and chunk and chunk:GetAttribute("BoltTo") == rig.id then
				s.mesh.Transparency = 1
				rig.socket = tostring(chunk:GetAttribute("BoltSocket"))
			end
		end
	end
	rig.stale = false
	rig.wasInside = false
	dress(rig)
	rig.growFrom, rig.growAt = from, os.clock()
	rescale(rig, from)
	Rig.act(rig, "lever")
	local cb = Rig.OnGrow
	if cb then
		cb(rig, rig.goal >= from)
	end
end

local nextStill = -1
local function build(model: Model, root: BasePart, id: number)
	local still = model:GetAttribute("Still") == true
	local name = (model:GetAttribute("Kit") :: string?) or model.Name
	local side = if still then "own" else sideOf(model)
	local scheme = Look.scheme(name, side)
	local folder = Instance.new("Model")
	folder.Name = model.Name
	local rig: Rig = {
		id = id,
		model = model,
		root = root,
		folder = folder,
		shells = {},
		byPart = {},
		legs = {},
		scheme = scheme,
		side = side,
		pos = root.Position,
		vel = Vector3.zero,
		yawRate = 0,
		look = root.CFrame.LookVector,
		bob = 0,
		bobVel = 0,
		pitch = 0,
		pitchVel = 0,
		roll = 0,
		aim = 0,
		aimGoal = 0,
		aimHold = 0,
		phase = id * 1.7,
		spin = 0,
		flinch = 0,
		swing = nil,
		hand = root.CFrame,
		blocks = {},
		parts = {},
		boss = model:GetAttribute("Boss") == true,
		still = still,
		posedStill = false,
		farAt = 0,
		ghost = false,
		ghostAt = 0,
		name = name,
		k = 1,
		goal = 1,
		growFrom = 1,
		growAt = nil,
		rev = (model:GetAttribute("Rev") :: number?) or 0,
		stale = false,
		dropAt = if model:GetAttribute("Drop") then os.clock() else nil,
		sparkAt = 0,
		socket = "armL",
		inside = false,
		wasInside = false,
		near = false,
		seat = nil,
		vacant = model:GetAttribute("Empty") == true,
		asleep = model:GetAttribute("Empty") == true,
		power = if model:GetAttribute("Empty") then 0 else 1,
		hatch = if model:GetAttribute("Empty") then 1 else 0,
		sit = CFrame.identity,
	}
	dress(rig)
	if side == "foe" or side == "ally" or side == "own" then
		local hl = Instance.new("Highlight")
		hl.Name = "Line"
		hl.FillTransparency = 1
		-- Foes glow orange, friends blue. Your own line is cream, the colour of nobody else.
		hl.OutlineColor = if side == "foe"
			then Color3.fromRGB(255, 92, 40)
			elseif side == "own" then Color3.fromRGB(255, 248, 224)
			else Color3.fromRGB(80, 200, 255)
		hl.OutlineTransparency = if side == "foe" then 0.25 elseif side == "own" then 0.1 else 0.6
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Adornee = folder
		hl.Parent = folder
	end
	model:GetAttributeChangedSignal("Rev"):Connect(function()
		local rev = (model:GetAttribute("Rev") :: number?) or 0
		rig.rev, rig.stale = rev, true
		-- All the new colliders have to be here, or the shell would come out with holes in it.
		local want, t0 = (model:GetAttribute("Blocks") :: number?) or 1, os.clock()
		while rig.rev == rev and model.Parent and os.clock() - t0 < 2 do
			local n = 0
			for _, c in model:GetChildren() do
				if c:GetAttribute("Rev") == rev then
					n += 1
				end
			end
			if n >= want then
				break
			end
			RunService.Heartbeat:Wait()
		end
		if rig.rev == rev and Rig.All[id] == rig and model.Parent and model.Parent.Name ~= "Debris" then
			redress(rig)
		end
	end)
	model:GetAttributeChangedSignal("Swing"):Connect(function()
		if model:GetAttribute("Swing") then
			rig.swing = 0
			local cb = Rig.OnSwing
			if cb then
				cb(rig)
			end
		end
	end)
	folder.Parent = bin
	Rig.All[id] = rig
end

function Rig.get(id: number?): Rig?
	return if id then Rig.All[id] else nil
end

-- A weapon fired: arm comes up on target, barrel kicks back, the torso takes the recoil.
function Rig.fired(id: number, key: number, target: Vector3?, force: number)
	local rig = Rig.All[id]
	if rig == nil then
		return
	end
	for _, s in rig.shells do
		if not s.free and s.part:GetAttribute("Key") == key then
			s.kick = math.min(1.6, s.kick + force)
		end
	end
	local fired = Rig.OnFired
	if fired then
		fired(rig, key)
	end
	rig.pitchVel += force * 1.1
	if target then
		local d = target - rig.pos
		rig.aimGoal = math.atan2(d.Y, Vector3.new(d.X, 0, d.Z).Magnitude)
		rig.aimHold = 1.6
	end
end

-- Which gun is drawn there: "twin", "railKing" and so on.
function Rig.gun(id: number, key: number): string?
	local rig = Rig.All[id]
	for _, s in if rig then rig.shells else {} do
		if not s.free and not s.piece.glow and s.part:GetAttribute("Key") == key then
			return (string.gsub(s.piece.name, "L$", ""))
		end
	end
	return nil
end

-- The hole a shot leaves from, as drawn right now. Guns with two barrels take turns.
local turnOf: { [number]: number } = {}
function Rig.muzzle(id: number, key: number, reach: number): Vector3?
	local rig = Rig.All[id]
	if rig then
		for _, s in rig.shells do
			if s.free or s.piece.glow or s.part:GetAttribute("Key") ~= key then
				continue
			end
			local holes = Muzzle.Holes[(string.gsub(s.piece.name, "L$", ""))]
			local mid = s.mesh:GetAttribute("Offset")
			if holes and typeof(mid) == "Vector3" then
				turnOf[key] = (turnOf[key] or 0) % #holes + 1
				local h = holes[turnOf[key]]
				local scale = s.piece.scale * s.mesh.Size.X / math.max(0.01, s.size1.X)
				return (s.mesh.CFrame * CFrame.new((Vector3.new(h.x, h.y, h.z) - mid) * scale)).Position
			end
			return (s.mesh.CFrame * CFrame.new(0, 0, -s.mesh.Size.Z * reach)).Position
		end
	end
	return nil
end

function Rig.hurt(id: number, force: number)
	local rig = Rig.All[id]
	if rig then
		rig.flinch = math.min(1, rig.flinch + force)
		rig.pitchVel -= force * 2
		Rig.act(rig, "duck")
	end
end

function Rig.swing(id: number)
	local rig = Rig.All[id]
	if rig then
		rig.swing = 0
	end
end

-- A claimed limb becomes a proper weapon: a third bigger, back in full colour, gripped by one end, outlined.
local HELD = 1.3
type Club = { model: Model, fit: CFrame, line: Highlight, trail: Trail? }
local clubs: { [Instance]: Club } = {}
local function claim(chunk: Model, s: Shell)
	local club = clubs[chunk]
	if club == nil then
		local pivot = chunk:GetPivot()
		local lo: any, hi: any = Vector3.one * 1e4, Vector3.one * -1e4
		for _, p in chunk:GetChildren() do
			if p:IsA("BasePart") then
				local at = pivot:PointToObjectSpace(p.Position)
				lo, hi = lo:Min(at - p.Size / 2), hi:Max(at + p.Size / 2)
			end
		end
		local size: Vector3, mid: Vector3 = (hi - lo) * HELD, (hi + lo) / 2 * HELD
		local turn = CFrame.identity
		local long = size.Y
		if size.X > size.Y and size.X >= size.Z then
			turn, long = CFrame.Angles(0, 0, math.pi / 2), size.X
		elseif size.Z > size.Y then
			turn, long = CFrame.Angles(math.pi / 2, 0, 0), size.Z
		end
		local model = Instance.new("Model")
		model.Name = "HeldLimb"
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 1
		hl.OutlineColor = Art.Yellow
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = model
		model.Parent = workspace
		club = { model = model, fit = CFrame.new(0, -long * 0.4, 0) * turn * CFrame.new(-mid), line = hl, trail = nil }
		clubs[chunk] = club :: Club
		chunk.Destroying:Once(function()
			clubs[chunk] = nil
			model:Destroy()
		end)
	end
	if s.claimed then
		return
	end
	s.claimed = true
	s.mesh.Size *= HELD
	if not s.piece.glow then
		s.mesh.Color = s.piece.tint
	end
	s.mesh.Parent = (club :: Club).model
	if (club :: Club).trail == nil then
		-- Only a limb in flight draws this.
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = Vector3.new(0, 2.6, 0), Vector3.new(0, -2.6, 0)
		a0.Parent, a1.Parent = s.mesh, s.mesh
		local trail = Instance.new("Trail")
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 0.34
		trail.LightEmission = 0.7
		trail.FaceCamera = true
		trail.Color = ColorSequence.new(Art.Yellow, Art.Red)
		trail.Transparency = NumberSequence.new(0.15, 1)
		trail.Enabled = false
		trail.Parent = s.mesh;
		(club :: Club).trail = trail
	end
end

-- Where a socket is on a robot, as drawn: x and y in cells from the core.
local SOCKET: { [string]: Vector3 } = {
	armR = Vector3.new(3.4, 0, 0),
	armL = Vector3.new(-3.4, 0, 0),
	shoulderR = Vector3.new(1.6, 2, 0),
	shoulderL = Vector3.new(-1.6, 2, 0),
	back = Vector3.new(0, 2.4, 1),
}
function Rig.socket(rig: Rig, name: string): Vector3
	return (rig.root.CFrame * CFrame.new((SOCKET[name] or Vector3.zero) * 2 * rig.k)).Position
end

-- A torn limb on its way to a shoulder: pulled out slowly, slammed home, and taking its new owner's size.
local function boltCf(s: Shell, chunk: Model, to: number, flat: CFrame, dt: number): CFrame
	local holder = Rig.All[to]
	if holder == nil then
		return flat
	end
	local t = s.held
	if t == nil then
		t = 0
		s.heldFrom = s.mesh.CFrame
		s.size1 = s.mesh.Size
	end
	t = math.min(1, (t :: number) + dt / Rules.Fly)
	s.held = t
	local was = (chunk:GetAttribute("Cell") :: number?) or 2
	local fit = holder.k * 2 / was
	local e = (t :: number) ^ 2.4
	s.mesh.Size = s.size1 * (1 + (fit - 1) * e)
	local rel = chunk:GetPivot():ToObjectSpace(flat)
	local at = Rig.socket(holder, tostring(chunk:GetAttribute("BoltSocket")))
	local goal = CFrame.new(at) * holder.root.CFrame.Rotation * CFrame.new(rel.Position * fit) * rel.Rotation
	local from = s.heldFrom or flat
	return from:Lerp(goal, e) + Vector3.new(0, math.sin((t :: number) * math.pi) * 5 * holder.k, 0)
end

-- Broken pieces ride the server's debris, unless a magnet hand has claimed the limb they belong to.
local function freeCf(s: Shell, dt: number): CFrame
	local flat = s.part.CFrame * s.rest
	local chunk = s.part.Parent
	local to = if chunk then chunk:GetAttribute("BoltTo") else nil
	if type(to) == "number" and chunk and chunk:IsA("Model") then
		return boltCf(s, chunk, to, flat, dt)
	end
	local by = if chunk then chunk:GetAttribute("HeldBy") else nil
	if type(by) ~= "number" or chunk == nil or not chunk:IsA("Model") then
		local loose = if chunk then clubs[chunk] else nil
		if s.claimed and loose and chunk and chunk:IsA("Model") then
			-- Thrown or dropped: it keeps the size it had in the fist.
			s.held = nil
			if loose.trail then
				loose.trail.Enabled = chunk:GetAttribute("Flying") ~= nil
			end
			local at = chunk:GetAttribute("At")
			local prey = if type(at) == "number" then Rig.All[at] else nil
			loose.line.OutlineColor = if prey and prey.side == "own" then Art.Red else Art.Yellow
			local off = chunk:GetPivot():ToObjectSpace(flat)
			return chunk:GetPivot() * CFrame.new(off.Position * HELD) * off.Rotation
		end
		return flat
	end
	local holder = Rig.All[by]
	if holder == nil then
		return flat
	end
	local t = s.held
	if t == nil then
		t = 0
		s.heldFrom = s.mesh.CFrame
		claim(chunk, s)
	end
	t = math.min(1, (t :: number) + dt / 0.34)
	s.held = t
	local club = clubs[chunk]
	if club then
		club.line.OutlineColor = if holder.side == "foe" then Art.Red else Art.Yellow
	end
	local rel = chunk:GetPivot():ToObjectSpace(flat)
	-- Raised up and outward, so the chase camera sees it past the shoulder.
	local grip = holder.hand * CFrame.Angles(2.45, 0, 0.42) * (if club then club.fit else CFrame.identity)
	local goal = grip * CFrame.new(rel.Position * HELD) * rel.Rotation
	if (t :: number) >= 1 then
		return goal
	end
	local e = (t :: number) ^ 3
	return (s.heldFrom or flat):Lerp(goal, e)
end

local function stepLegs(rig: Rig, hips: CFrame, dt: number, now: number, dist: number, lite: boolean)
	local speed = rig.vel.Magnitude
	local look = rig.look
	local right = Vector3.new(-look.Z, 0, look.X)
	local k = rig.k
	local rayPeriod = if speed < 0.25 and not rig.legs[1].t
		then 0.25
		elseif dist < 120 or rig.side == "own" then 0.05
		else 0.1
	for i, leg in rig.legs do
		local attached = leg.part.Parent == rig.model
		if attached then
			local hip = hips * leg.hip
			local movedXZ = math.abs(hip.X - leg.rayX) + math.abs(hip.Z - leg.rayZ)
			if now >= leg.rayAt or movedXZ > 2.5 * k then
				leg.rayAt = now + rayPeriod
				leg.rayX = hip.X
				leg.rayZ = hip.Z
				local hit = workspace:Raycast(hip, Vector3.new(0, -12 * k, 0), down)
				leg.floorY = if hit then hit.Position.Y else rig.pos.Y - 100
			end
			local floorY = leg.floorY
			local lead = rig.vel * 0.16
			if lead.Magnitude > 3.7 * k then
				lead = lead.Unit * 3.7 * k
			end
			local air = floorY < hip.Y - 8.4 * k
			local home = Vector3.new(hip.X, floorY, hip.Z) + right * 0.55 * k * leg.side
			if air then
				leg.t = nil
				local hang = hip + (Vector3.new(0, -5.6 + (i % 2) * 0.8, 0) - look * 0.8 + right * leg.side * 0.3) * k
				leg.foot = leg.foot:Lerp(hang, math.min(1, dt * 14))
				leg.from = leg.foot
			else
				local want = home + lead
				local t = leg.t
				if t == nil then
					local gap = Vector3.new(leg.foot.X - want.X, 0, leg.foot.Z - want.Z).Magnitude
					local need = math.clamp(speed * 0.24, 0.7 * k, 6 * k)
					local busy = false
					for _, o in rig.legs do
						local ot = o.t
						if o ~= leg and ot and ot < 0.55 and (#rig.legs <= 2 or o.side == leg.side) then
							busy = true
						end
					end
					if (gap > need and not busy) or gap > 9 * k or math.abs(leg.foot.Y - floorY) > 1.6 * k then
						leg.t = 0
						leg.from = leg.foot
						local lift = Rig.OnLift
						if lift and not lite then
							lift(rig)
						end
						leg.dur = math.clamp(0.36 - speed * 0.005 / k, 0.19, 0.36) * math.max(1, k ^ 0.5)
					end
				else
					t += dt / leg.dur
					if t >= 1 then
						leg.t = nil
						leg.foot = want
						local force = math.clamp(0.35 + speed / 40, 0, 1.2)
						rig.bobVel -= 3.4 * force * k
						local cb = Rig.OnStomp
						if cb and not lite then
							cb(rig, want, force)
						end
					else
						leg.t = t
						local e = t * t * (3 - 2 * t)
						local p = leg.from:Lerp(want + rig.vel * (1 - t) * leg.dur, e)
						leg.foot = p + Vector3.new(0, math.sin(t * math.pi) * (0.9 + math.min(speed, 30) * 0.05) * k, 0)
					end
				end
			end
			local ankle = leg.foot + Vector3.new(0, Look.Ankle * k, 0)
			local to = ankle - hip
			local reach = Look.Reach * k
			if to.Magnitude > reach then
				ankle = hip + to.Unit * reach
			end
			leg.thigh, leg.shin = Look.leg(hip, ankle, (look + right * leg.side * 0.12).Unit, k, rig.scheme.knee)
			local t2 = leg.t
			local toe = if t2 then math.sin(t2 * math.pi * 2) * -0.55 elseif to.Magnitude > reach then -0.5 else 0
			leg.sole = CFrame.lookAt(ankle, ankle + look) * CFrame.Angles(toe, -0.12 * leg.side, 0)
		end
	end
end

local moveParts: { BasePart } = {}
local moveTo: { CFrame } = {}
local seatedAt = -1
local function limbOf(s: Shell): boolean
	-- The mounts would point at the crosshair, so they stay out of the pilot's view. A part on the back is behind him.
	local socket = s.part:GetAttribute("Socket")
	return s.piece.name ~= "joint" and s.piece.name ~= "collar" and socket ~= "back" and socket ~= nil
end
local mine: Vector3? = nil -- where my own machine stood last frame

local function pose(rig: Rig, dt: number, now: number, eye: Vector3)
	local root = rig.root
	local alive = root.Parent == rig.model and rig.model.Parent ~= nil and rig.model.Parent.Name ~= "Debris"
	local rc = root.CFrame
	local grow = rig.growAt
	if grow then
		-- Overshoots and settles, like something slammed on.
		local t = (now - grow) / 0.45
		if t >= 1 then
			rig.growAt = nil
			rescale(rig, rig.goal)
		else
			local e = 1 - (1 - t) ^ 3 + math.sin(t * math.pi) * 0.22
			rescale(rig, rig.growFrom + (rig.goal - rig.growFrom) * e)
		end
	end
	local k = rig.k
	if k ~= rig.goal then
		rc += Vector3.new(0, -FLOOR * (rig.goal - k), 0)
	end
	local fall = rig.dropAt
	if fall then
		local t = (now - fall) / Rules.Drop
		if t >= 1 then
			rig.dropAt = nil
			rig.bobVel = -26 * k
			local cb = Rig.OnLand
			if cb then
				cb(rig)
			end
		else
			rc += Vector3.new(0, 170 * (1 - t * t), 0)
		end
	end
	if alive then
		local v = (rc.Position - rig.pos) / math.max(dt, 1 / 240)
		if v.Magnitude > 160 or fall or grow then
			v = Vector3.zero
			for _, leg in rig.legs do
				leg.foot += rc.Position - rig.pos
				leg.t = nil
			end
		end
		rig.pos = rc.Position
		if fall then
			for _, leg in rig.legs do
				leg.foot = rc.Position - Vector3.new(0, FLOOR * k, 0)
			end
		end
		if rig.side == "own" and not rig.still then
			mine = rig.pos
		end
		if rig.side ~= "own" and not rig.still and now >= rig.ghostAt then
			rig.ghostAt = now + 0.1
			-- An empty one you walk up to stays solid until the camera is inside it.
			local close = if rig.vacant then 10 else 18
			local ghost = (rig.pos - eye).Magnitude < (if rig.ghost then close + 2 else close)
				and not (rig.side == "foe" and seatedAt > now - 0.2)
			-- so does a squadmate standing in the line from the camera to you
			if not ghost and rig.side ~= "foe" and mine and not rig.vacant then
				local line = mine - eye
				local t = (rig.pos - eye):Dot(line) / math.max(1, line:Dot(line))
				ghost = t > 0 and t < 0.95 and (rig.pos - eye - line * t).Magnitude < (if rig.ghost then 9 else 7.5)
				-- and one that covers the crosshair, just ahead of you or anywhere before your target
				local cam = workspace.CurrentCamera
				if not ghost and cam then
					local ray = cam.CFrame.LookVector
					local ahead = (rig.pos - eye):Dot(ray)
					ghost = ahead > 0
						and ahead < math.max(line.Magnitude + 30, Rig.Sight - 6)
						and (rig.pos - eye - ray * ahead).Magnitude < (if rig.ghost then 8.5 else 7)
				end
			end
			if ghost ~= rig.ghost then
				rig.ghost = ghost
				for _, s in rig.shells do
					s.mesh.LocalTransparencyModifier = if ghost then GHOST else 0
				end
			end
		end
		local flat = Vector3.new(v.X, 0, v.Z)
		local before = rig.vel
		rig.vel = rig.vel:Lerp(flat, math.min(1, dt * 9))
		local acc = (rig.vel - before) / math.max(dt, 1 / 240)
		local l = Vector3.new(rc.LookVector.X, 0, rc.LookVector.Z)
		if l.Magnitude > 0.05 then
			l = l.Unit
			local turn = rig.look:Cross(l).Y
			rig.yawRate += (turn / math.max(dt, 1 / 240) - rig.yawRate) * math.min(1, dt * 8)
			rig.look = l
		end
		local right = Vector3.new(-rig.look.Z, 0, rig.look.X)
		local dist = (rig.pos - eye).Magnitude
		local far = dist > 260
		local speed = rig.vel.Magnitude
		rig.phase += dt * (1.6 + speed * 0.2)
		-- Springs: ride height, pitch (recoil and lean) and roll.
		rig.bobVel += (-rig.bob * 190 - rig.bobVel * 17) * dt
		rig.bob += rig.bobVel * dt
		local walk = #rig.legs > 0
		local lean = math.clamp(-(rig.vel:Dot(rig.look) * 0.0075 + acc:Dot(rig.look) * 0.0018), -0.26, 0.26)
		rig.pitchVel += ((lean - rig.pitch) * 90 - rig.pitchVel * 13) * dt
		rig.pitch += rig.pitchVel * dt
		local tilt = math.clamp(-rig.vel:Dot(right) * 0.006 + rig.yawRate * 0.035, -0.2, 0.2)
		rig.roll += (tilt - rig.roll) * math.min(1, dt * 7)
		rig.flinch = math.max(0, rig.flinch - dt * 3)
		local shiver = math.sin(now * 61) * rig.flinch * 0.06
		local tell = rig.model:GetAttribute("Lean")
		if type(tell) == "number" then
			-- back on his heels, then head first; a lean forward is negative here
			rig.pitch += (-tell - rig.pitch) * math.min(1, dt * 9)
		elseif rig.model:GetAttribute("Dizzy") then
			-- ran past you: he sways round on his feet
			rig.pitch += (0.2 * math.sin(now * 5) - rig.pitch) * math.min(1, dt * 8)
			rig.roll += (0.26 * math.cos(now * 5) - rig.roll) * math.min(1, dt * 14)
		end
		-- Nobody in it: it stands still with its shoulders down, and straightens up when it wakes.
		rig.power += math.clamp((if rig.asleep then 0 else 1) - rig.power, -dt * 2, dt * 2.4)
		local up = rig.power * rig.power * (3 - 2 * rig.power)
		local breathe = math.sin(rig.phase) * (if speed < 2 then 0.05 else 0.02) * up
		rig.aimHold -= dt
		if rig.side == "own" and Rig.Drive.fire and Rig.Drive.aim then
			-- your arms come up as you pull the trigger, before the first shot is back from the server
			local d = Rig.Drive.aim - rig.pos
			rig.aimGoal = math.atan2(d.Y, Vector3.new(d.X, 0, d.Z).Magnitude)
			rig.aimHold = 1.6
		end
		local goal = if rig.aimHold > 0 then rig.aimGoal else 0
		rig.aim += (math.clamp(goal, -0.7, 0.9) - rig.aim) * math.min(1, dt * 12)
		rig.spin -= rig.vel:Dot(rig.look) * dt / 1.66

		local crouch = if walk then -0.35 - math.min(speed, 30) * 0.012 else 0
		local slump = if walk then 1 - up else 0
		local base = rc * CFrame.new(0, rig.bob * 0.35 + (breathe + crouch - 0.55 * slump) * k, 0)
		local hipPivot = base * CFrame.new(0, -4 * k, 0)
		local hips = hipPivot * CFrame.Angles(rig.pitch * 0.35, 0, rig.roll * 0.4) * CFrame.new(0, 4 * k, 0)
		local torso = hipPivot
			* CFrame.Angles(rig.pitch + shiver - 0.08 * slump, 0, rig.roll + shiver)
			* CFrame.new(0, 4 * k, 0)
		if walk then
			stepLegs(rig, hips, dt, now, dist, far)
		end
		local swing = if rig.aimHold > 0 then 0 else math.sin(rig.phase * 1.1) * math.min(speed / 30, 1) * 0.4
		local clubPitch, clubYaw = 0, 0
		local sw = rig.swing
		if sw then
			sw += dt
			rig.swing = if sw > 0.62 then nil else sw
			if sw < 0.2 then
				clubPitch = 1.9 * math.sin(sw / 0.2 * math.pi / 2)
				clubYaw = -0.5 * (sw / 0.2)
			elseif sw < 0.34 then
				local e = (sw - 0.2) / 0.14
				clubPitch = 1.9 - 2.7 * e
				clubYaw = -0.5 + 1.1 * e
			else
				local e = (sw - 0.34) / 0.28
				clubPitch = -0.8 * (1 - e)
				clubYaw = 0.6 * (1 - e)
			end
		end
		torso *= CFrame.Angles(0, clubYaw, 0)
		local armR = torso
			* CFrame.new(4 * k, 0, 0)
			* CFrame.Angles(rig.aim + swing + clubPitch - rig.pitch * 0.6, 0, 0.04)
			* CFrame.new(-4 * k, 0, 0)
		local armL = torso
			* CFrame.new(-4 * k, 0, 0)
			* CFrame.Angles(rig.aim - swing - rig.pitch * 0.6, 0, -0.04)
			* CFrame.new(4 * k, 0, 0)
		local head = torso
			* CFrame.Angles(rig.aim * 0.35, math.sin(rig.phase * 0.31) * 0.22 * (if rig.aimHold > 0 then 0 else 1), 0)
		if (rig.model:GetAttribute("Club") :: number?) ~= nil and rig.model.Parent then
			armR *= CFrame.new(4, 0, 0) * CFrame.Angles(0.35, 0, 0) * CFrame.new(-4, 0, 0)
		end
		local wide = if rig.vacant then 1 else 0
		rig.hatch += math.clamp(wide - rig.hatch, -dt * 3.6, dt * 1.6)
		local hinge = CFrame.new(Look.Hinge * k)
		local hatch = torso * hinge * CFrame.Angles(rig.hatch * rig.hatch * 1.5, 0, 0) * hinge:Inverse()
		rig.hand = armR * CFrame.new(6, -3, -2.6)
		local hung = rig.inside
		if hung ~= rig.wasInside then
			rig.wasInside = hung
			local line = rig.folder:FindFirstChild("Line")
			if line and rig.side == "own" then
				(line :: Highlight).Enabled = not hung
			end
			for _, s in rig.shells do
				if not s.free then
					s.mesh.LocalTransparencyModifier = if hung and s.fp == nil and not limbOf(s) then 1 else 0
				end
			end
		end
		for _, s in rig.shells do
			if s.free then
				table.insert(moveParts, s.mesh)
				table.insert(moveTo, freeCf(s, dt))
			elseif hung and limbOf(s) then
				local g = s.piece.group
				local spot = if s.kick > 0.01
					then s.rest * CFrame.new(0, 0, s.kick * k) * s.offset
					else s.rest * s.offset
				s.kick *= math.exp(-dt * 13)
				-- The aim is the view's already, so the arms only keep their recoil and a little of the swing.
				local own = if g == "armR" or g == "armL"
					then CFrame.new(4 * k * s.piece.side, 0, 0)
						* CFrame.Angles(swing * 0.25 * s.piece.side, 0, 0)
						* CFrame.new(-4 * k * s.piece.side, 0, 0)
					else CFrame.identity
				s.fp = own * spot
			else
				local g = s.piece.group
				local cf: CFrame
				if g == "thigh" or g == "shin" or g == "foot" then
					local leg = s.leg
					if leg then
						cf = (if g == "thigh" then leg.thigh elseif g == "shin" then leg.shin else leg.sole) * s.offset
					else
						cf = rc * s.offset
					end
				else
					local b = if g == "torso"
						then torso
						elseif g == "armR" then armR
						elseif g == "armL" then armL
						elseif g == "head" then head
						elseif g == "hatch" then hatch
						else hips
					if g == "spin" then
						cf = b * s.rest * s.piece.cf * CFrame.Angles(rig.spin, 0, 0) * s.piece.cf:Inverse() * s.offset
					elseif s.kick > 0.01 then
						cf = b * s.rest * CFrame.new(0, 0, s.kick * k) * s.offset
						s.kick *= math.exp(-dt * 13)
					else
						cf = b * s.rest * s.offset
					end
				end
				table.insert(moveParts, s.mesh)
				table.insert(moveTo, cf)
			end
		end
		local seat = rig.seat
		if seat then
			Pilot.fade(seat, if hung or rig.near or rig.vacant then 1 elseif rig.ghost then GHOST else 0)
			local own = rig.side == "own"
			local cam = workspace.CurrentCamera
			local view = if own and cam
				then torso:VectorToObjectSpace(cam.CFrame.LookVector)
				else Vector3.new(0, math.sin(rig.aim), -math.cos(rig.aim))
			local top = 30 * k ^ 0.5
			local walkTo = if own then Rig.Drive.walk else Vector2.new(rig.vel:Dot(right), rig.vel:Dot(rig.look)) / top
			local turnTo = if own then Rig.Drive.turn else Vector2.new(-rig.yawRate * 0.4, 0)
			local sit = CFrame.new(rig.sit.Position * (k / rig.goal))
			Pilot.step(seat, torso * sit, {
				push = Vector3.new(
					math.clamp(acc:Dot(right) * 0.004 + rig.vel:Dot(right) / top * 0.12, -0.3, 0.3),
					0,
					math.clamp(acc:Dot(rig.look) * 0.004, -0.3, 0.3)
				),
				look = Vector2.new(math.asin(math.clamp(view.Y, -1, 1)), math.atan2(-view.X, -view.Z)),
				left = walkTo,
				right = turnTo,
				jolt = rig.flinch * dt * -6,
			}, dt, moveParts, moveTo)
		end
		-- The empty socket spits sparks now and then.
		if rig.side == "own" and not hung and now > rig.sparkAt then
			rig.sparkAt = now + 0.35 + math.random() * 0.7
			local cb = Rig.OnSpark
			for _, s in rig.shells do
				if s.hollow then
					s.mesh.Transparency = 0.62
					TweenService:Create(s.mesh, TweenInfo.new(0.5), { Transparency = 0.84 }):Play()
					if cb then
						cb((torso * CFrame.new(4 * k * s.piece.side, 0, 0)).Position)
					end
					break
				end
			end
		end
	else
		for _, s in rig.shells do
			table.insert(moveParts, s.mesh)
			table.insert(moveTo, if s.free then freeCf(s, dt) else s.part.CFrame * s.offset)
		end
	end
end

local function poseBoss(rig: Rig)
	rig.pos = rig.root.Position
	for _, s in rig.shells do
		table.insert(moveParts, s.mesh)
		table.insert(moveTo, s.part.CFrame * (if s.free then s.rest else s.offset))
	end
end

local function remove(rig: Rig)
	rig.folder:Destroy()
	Rig.All[rig.id] = nil
end

local function watch(model: Instance)
	if not model:IsA("Model") then
		return
	end
	local id = model:GetAttribute("Id")
	if type(id) ~= "number" then
		return
	end
	task.spawn(function()
		local want = (model:GetAttribute("Blocks") :: number?) or 1
		local t0 = os.clock()
		while os.clock() - t0 < 3 do
			local n = 0
			for _, c in model:GetChildren() do
				if c:GetAttribute("BlockId") then
					n += 1
				end
			end
			if n >= want and Parts.Ready then
				break
			end
			task.wait()
		end
		while not Parts.Ready do
			task.wait(0.1)
		end
		local root = model.PrimaryPart or model:FindFirstChild("Core") :: BasePart?
		if model.Parent and root and root:IsA("BasePart") and Rig.All[id] == nil then
			build(model, root, id)
		end
	end)
end

-- The garage bench: rebuilds its dress whenever the block set changes.
local bench: { [Model]: { sig: string, id: number } } = {}
local worldFxFolder: Instance? = nil
local benchCheckAt = 0
local function stepBench(now: number)
	if now < benchCheckAt or not Parts.Ready then
		return
	end
	benchCheckAt = now + 0.12
	if not worldFxFolder or not worldFxFolder.Parent then
		worldFxFolder = workspace:FindFirstChild("WorldFx")
	end
	local fx = worldFxFolder
	if fx == nil then
		return
	end
	for model, b in bench do
		if model.Parent == nil then
			local rig = Rig.All[b.id]
			if rig then
				remove(rig)
			end
			bench[model] = nil
		end
	end
	for _, model in fx:GetChildren() do
		if model:IsA("Model") and model:GetAttribute("Still") then
			local sig = tostring(model:GetAttribute("Rev"))
			local b = bench[model]
			if b == nil or b.sig ~= sig then
				local root: BasePart? = nil
				for _, p in model:GetChildren() do
					if p:IsA("BasePart") and p:GetAttribute("BlockId") == "cockpit" then
						root = p
					end
				end
				if root then
					local seen: { [string]: boolean } = {}
					if b then
						local rig = Rig.All[b.id]
						if rig then
							for part in rig.byPart do
								seen[part.Name .. tostring(part:GetAttribute("GridX")) .. "," .. tostring(
									part:GetAttribute("GridY")
								) .. "," .. tostring(part:GetAttribute("GridZ"))] =
									true
							end
							remove(rig)
						end
					end
					nextStill -= 1
					bench[model] = { sig = sig, id = nextStill }
					build(model, root, nextStill)
				end
			end
		end
	end
end

-- Hangs your own arms and guns on the camera, at the left and right edge, after the camera has moved.
local fpParts: { BasePart } = {}
local fpTo: { CFrame } = {}
function Rig.seated(view: CFrame)
	seatedAt = os.clock()
	table.clear(fpParts)
	table.clear(fpTo)
	for _, rig in Rig.All do
		if rig.side == "own" and rig.inside and not rig.still then
			local k = rig.k
			-- Beside the window, pointing in. Far enough out that a big arm leaves the middle free.
			local arms = view * CFrame.new(0, 0.9 * k, -12.5 * k)
			for _, s in rig.shells do
				local at = s.fp
				if at and not s.free and limbOf(s) then
					local base = arms * CFrame.new(9 * k * s.piece.side, 0, 0)
					local socket = s.part:GetAttribute("Socket")
					if socket == "shoulderR" or socket == "shoulderL" then
						-- Shoulder guns lie in the upper corners, clear of the crosshair.
						base = view
							* CFrame.new((if socket == "shoulderR" then 12.4 else -12.4) * k, 3.4 * k, -12.5 * k)
					end
					table.insert(fpParts, s.mesh)
					table.insert(fpTo, base * at)
				end
			end
		end
	end
	if #fpParts > 0 then
		workspace:BulkMoveTo(fpParts, fpTo, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- The pilot is in: the window closes.
function Rig.board(rig: Rig)
	rig.vacant = false
end

-- Hit-stop: every machine freezes in its pose for a moment.
local heldUntil = 0
function Rig.hold(time: number)
	heldUntil = math.max(heldUntil, os.clock() + time)
end
function Rig.release()
	heldUntil = 0
end

function Rig.start()
	bin.Parent = workspace
	Pilot.start()
	task.spawn(Parts.build)
	local mechs = workspace:WaitForChild("Mechs", 20)
	local map = workspace:WaitForChild("Map", 20)
	if mechs == nil or map == nil then
		return
	end
	down.FilterDescendantsInstances = { map }
	mechs.ChildAdded:Connect(watch)
	for _, m in mechs:GetChildren() do
		watch(m)
	end
	RunService:BindToRenderStep("MechRigs", Enum.RenderPriority.Camera.Value - 5, function(dt: number)
		local now = os.clock()
		local cam = workspace.CurrentCamera
		local eye = if cam then cam.CFrame.Position else Vector3.zero
		dt = math.min(dt, 0.05)
		if now < heldUntil then
			return
		end
		table.clear(moveParts)
		table.clear(moveTo)
		stepBench(now)
		for _, rig in Rig.All do
			if rig.model.Parent == nil and not rig.still or #rig.shells == 0 then
				local gone = true
				for _, s in rig.shells do
					if s.part:IsDescendantOf(workspace) then
						gone = false
						break
					end
				end
				if gone then
					remove(rig)
					continue
				end
			end
			if rig.still then
				if not rig.posedStill then
					rig.posedStill = true
					pose(rig, dt, now, eye)
				end
				continue
			end
			local rootPos = rig.root.Position
			if rig.side ~= "own" and (rootPos - eye).Magnitude > 480 then
				-- Mechs in other arenas (1600+ studs away) do not need per-frame posing.
				if now >= rig.farAt then
					rig.farAt = now + 0.5
					rig.pos = rootPos
				end
				continue
			end
			if rig.boss then
				poseBoss(rig)
			else
				pose(rig, dt, now, eye)
			end
		end
		if #moveParts > 0 then
			workspace:BulkMoveTo(moveParts, moveTo, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end)
end

Rig.Ink = Art.Black

return Rig
