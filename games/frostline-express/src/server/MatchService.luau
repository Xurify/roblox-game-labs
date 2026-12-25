--!strict
-- MatchService: runs the pure voyage simulation in real time on the server.
-- Server-authoritative: validates distances, cooldowns, phase, role, ownership and witnesses.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local _shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Net = require(ReplicatedStorage.Shared.Net)
local Match = require(ReplicatedStorage.Shared.Sim.Match)
local BotBrain = require(ReplicatedStorage.Shared.Sim.BotBrain)
local Meta = require(ReplicatedStorage.Shared.Sim.Meta)
local CaseFile = require(ReplicatedStorage.Shared.Sim.CaseFile)
local RngMod = require(ReplicatedStorage.Shared.Sim.Rng)

local Arrival = require(script.Parent.Arrival)
local Profiles = require(script.Parent.Profiles)
local MetaService = require(script.Parent.MetaService)
local World = require(script.Parent.World)
local Rigs = require(script.Parent.Rigs)

local Action = Remotes:WaitForChild("Action", 10) :: RemoteEvent
local Snapshot = Remotes:WaitForChild("Snapshot", 10) :: RemoteEvent
local Notice = Remotes:WaitForChild("Notice", 10) :: RemoteEvent

type State = Match.State
type Member = Match.Member
type Clue = Match.Clue

local MatchService = {}
MatchService.state = nil :: State?
MatchService.rng = RngMod.new(math.floor(os.clock() * 1000) % 2147483647)
MatchService.routeOverride = nil :: string?
MatchService.intermissionEnds = 0
MatchService.results = {} :: { [number]: any }
MatchService.lastWinner = nil :: string?
MatchService.lastReason = nil :: string?

local botModels: { [string]: Model } = {}
local botTargets: { [string]: Vector3 } = {}
local botLastCar: { [string]: number } = {}
local botLastMoveAt: { [string]: number } = {}
local extraBots: { Model } = {}
local clueParts: { [number]: BasePart } = {}
local lastEventIndex = 0
local lastPhase = ""
local lastLeg = 1
local lastActionAt: { [Player]: number } = {}
local lastStrikeAt: { [Player]: number } = {}
local lastPingAt: { [Player]: number } = {}
local humanXpJobs: { [string]: number } = {}
local humanSabotages: { [string]: number } = {}
local bunkerPart: BasePart? = nil
local bunkerBaseSize = Vector3.new(16, 3, 5)
local bunkerBaseY = 5.5
local depotShovels = 0
local lastPlatformKey = ""
local hornSentFor = 0
local again: { [string]: boolean } = {} -- who has asked for the same crew
local telling: { [string]: { ends: number, seen: { [string]: boolean } } } = {} -- habits on show right now
local TELL_SECONDS = 4

local function humanId(player: Player): string
	return "p_" .. player.UserId
end

local function playerForId(id: string): Player?
	if string.sub(id, 1, 2) ~= "p_" then
		return nil
	end
	local uid = tonumber(string.sub(id, 3))
	return if uid then Players:GetPlayerByUserId(uid) else nil
end

local function bodyPosition(member: Member): Vector3?
	if member.isBot then
		local model = botModels[member.id]
		local primary = model and model.PrimaryPart
		return if primary then primary.Position else nil
	end
	local player = playerForId(member.id)
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function carSpot(carIndex: number, slot: number): Vector3
	if carIndex == 6 then
		local x = -46 + ((slot - 1) % 8) * 11
		return Vector3.new(x, World.FloorY + 3, World.PlatformZ - 4 + (slot % 3) * 2)
	end
	local car = World.cars[math.clamp(carIndex, 1, 5)]
	if not car then
		return Vector3.new(0, World.FloorY + 3, 0)
	end
	local spots = car.spots
	return spots[((slot - 1) % #spots) + 1]
end

local function teleportPlayer(player: Player, pos: Vector3, lookTarget: Vector3?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		if lookTarget then
			root.CFrame = CFrame.lookAt(pos, Vector3.new(lookTarget.X, pos.Y, lookTarget.Z))
		else
			root.CFrame = CFrame.new(pos)
		end
	end
end

local sameTrain = false -- this voyage carries the last one's crew
-- Voyages begin on the platform beside the engine; late joiners start in the cab.
local function placePlayer(player: Player, state: State?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.CFrame = if state and state.phase ~= "Depot"
			then Layout.Aboard
			elseif state and sameTrain then Layout.Alongside
			else Layout.Spawn
	end
end

local function clearVisuals()
	for _, model in botModels do
		model:Destroy()
	end
	table.clear(botModels)
	table.clear(botTargets)
	table.clear(botLastCar)
	table.clear(botLastMoveAt)
	for _, model in extraBots do
		model:Destroy()
	end
	table.clear(extraBots)
	for _, part in clueParts do
		part:Destroy()
	end
	table.clear(clueParts)
end

local function findBunker()
	local car2 = World.cars[2]
	if not car2 then
		return
	end
	for _, child in car2.model:GetDescendants() do
		if child:IsA("BasePart") and child:GetAttribute("CoalVisual") then
			bunkerPart = child
			bunkerBaseSize = child.Size
			bunkerBaseY = child.Position.Y
			break
		end
	end
end

local function dressCabinShelf()
	local shelf = World.cabinShelf
	if not shelf then
		return
	end
	shelf:ClearAllChildren()
	local x4 = World.carX(4)
	local players = Players:GetPlayers()
	for index, player in players do
		local _, _, cabin = MetaService.equippedDefs(player)
		if cabin and cabin.def then
			local ornament = Instance.new("Part")
			ornament.Name = "Cabin_" .. player.UserId
			ornament.Anchored = true
			ornament.CanCollide = false
			ornament.CanQuery = false
			ornament.Shape = Enum.PartType.Ball
			ornament.Size = Vector3.new(0.9, 0.9, 0.9)
			local offset = (index - 1) * 1.6 - 9.5
			ornament.Position = Vector3.new(x4 + offset, World.FloorY + 5.6, World.HalfWidth - 0.7)
			ornament.Color = Rigs.rgb(cabin.def.rgb)
			ornament.Material = if cabin.mut then Enum.Material.Neon else Enum.Material.Glass
			ornament.Parent = shelf
		end
	end
end

local function setupBotRig(member: Member, slot: number)
	local botFolder = World.botFolder
	if not botFolder then
		return
	end
	local spawnPos = carSpot(member.car, slot)
	local model = Rigs.makeBot(member.name, member.coat, CFrame.new(spawnPos))
	Rigs.tag(model, member.id, member.name, member.coat, member.role)
	model.Parent = botFolder
	botModels[member.id] = model
	botTargets[member.id] = spawnPos
	botLastCar[member.id] = member.car
	botLastMoveAt[member.id] = 0
end

-- Which way to go next: along the aisle, through the gangways, and in or out of the nearest open door.
local function nextStep(from: Vector3, to: Vector3): Vector3
	local onPlatform = from.Z > World.HalfWidth + 0.5
	local wantPlatform = to.Z > World.HalfWidth + 0.5
	local y = from.Y
	if onPlatform and wantPlatform then
		return to
	end
	if onPlatform or wantPlatform then
		-- the platform door closest to whichever end of the walk is outside
		local outside = if onPlatform then from else to
		local doorX = 0
		local best = math.huge
		for i = 1, 5 do
			local x = World.carX(i) + Layout.DoorX
			local d = math.abs(outside.X - x)
			if d < best then
				best, doorX = d, x
			end
		end
		if onPlatform then
			if math.abs(from.X - doorX) > 1.4 then
				return Vector3.new(doorX, y, World.HalfWidth + 3)
			end
			return Vector3.new(doorX, y, 0)
		end
		if math.abs(from.X - doorX) < 1.4 then
			return Vector3.new(doorX, y, World.HalfWidth + 4)
		end
		if math.abs(from.Z) > 1.2 then
			return Vector3.new(from.X, y, 0)
		end
		return Vector3.new(doorX, y, 0)
	end
	if World.carAt(from) == World.carAt(to) then
		return to
	end
	if math.abs(from.Z) > 1.2 then
		return Vector3.new(from.X, y, 0)
	end
	return Vector3.new(to.X, y, 0)
end

-- Where a bot wants to stand: at the job it is working, otherwise loitering in its carriage.
local function botGoal(state: State, member: Member, index: number): (Vector3, string?)
	if state.phase == "Hearing" then
		local a = index / 8 * 2 * math.pi
		return Vector3.new(World.carX(3) + math.cos(a) * 7, World.FloorY + 3, math.sin(a) * 2.6), nil
	end
	local kind = member.task
	if kind and state.t >= member.arriveAt - 3 then
		if kind == "Patrol" and member.car >= 1 and member.car <= 5 then
			-- one bot winds the clock; any other on watch here takes a seat of its own
			for i = 1, index - 1 do
				local other = state.members[i]
				if other and other.isBot and other.task == kind and other.car == member.car then
					return carSpot(member.car, index), nil
				end
			end
			local clock = Layout.watchClock(member.car)
			return Vector3.new(clock.X, World.FloorY + 3, clock.Z - 2.6), kind
		end
		local alias: { [string]: string } = { SabEngine = "Repair", SabBrakes = "FixBrakes", Poison = "Cook" }
		local spot = Layout.Jobs[alias[kind] or kind]
		if spot then
			local rank = 0
			for i = 1, index - 1 do
				local other = state.members[i]
				if other and other.isBot and other.task == kind and other.car == member.car then
					rank += 1
				end
			end
			local along = if spot.car == 6 then 2.8 else 0
			return spot.stand + Vector3.new(rank * along, 0, if along == 0 then rank * 2.6 else 0), alias[kind] or kind
		end
	end
	return carSpot(member.car, index), nil
end

-- Elbow room: nobody loiters or works on top of a player, or on a spot another bot is heading for.
local ELBOW = 5
local botGoals: { [string]: Vector3 } = {}
local function crowded(state: State, member: Member, spot: Vector3): boolean
	for _, human in state.members do
		local at = if human.isBot then nil else bodyPosition(human)
		if at and Vector3.new(at.X - spot.X, 0, at.Z - spot.Z).Magnitude < ELBOW then
			return true
		end
	end
	for _, other in state.members do
		local taken = botGoals[other.id]
		if other.isBot and other ~= member and other.status == "Active" and taken and (taken - spot).Magnitude < 2 then
			return true
		end
	end
	return false
end

local function roomFor(state: State, member: Member, index: number, goal: Vector3, work: string?): (Vector3, string?)
	if state.phase ~= "Travel" and state.phase ~= "Depot" and state.phase ~= "Stop" then
		botGoals[member.id] = goal
		return goal, work
	end
	-- a spot once taken is kept until somebody crowds it
	local kept = botGoals[member.id]
	if crowded(state, member, goal) then
		if not work and kept and World.carAt(kept) == World.carAt(goal) and not crowded(state, member, kept) then
			return kept, nil
		end
		for i = 1, 8 do
			local spot = carSpot(member.car, index + i)
			if not crowded(state, member, spot) then
				botGoals[member.id] = spot
				return spot, nil
			end
		end
	end
	botGoals[member.id] = goal
	return goal, work
end

local function walkBot(state: State, member: Member, index: number, hrp: BasePart, humanoid: Humanoid, now: number)
	local goal, work = botGoal(state, member, index)
	goal, work = roomFor(state, member, index, goal, work)
	local model = botModels[member.id]
	local flat = Vector3.new(goal.X - hrp.Position.X, 0, goal.Z - hrp.Position.Z)
	local platformOpen = state.phase == "Depot" or state.phase == "Stop" or state.phase == "Hearing"
	if hrp.Position.Y < World.FloorY - 1 or not World.insideBounds(hrp.Position, platformOpen) then
		hrp.CFrame = CFrame.new(World.aboard(hrp.Position))
		return
	end
	if flat.Magnitude < 1.8 then
		if model then
			Rigs.setWork(model, work)
		end
		local face = work and (Layout.Jobs[work] :: any)
		local look: Vector3? = if face
			then face.at
			elseif work == "Patrol" then hrp.Position + Vector3.zAxis
			elseif state.phase == "Hearing" then Vector3.new(World.carX(3), 0, 0)
			else nil
		if look then
			local dir = Vector3.new(look.X - hrp.Position.X, 0, look.Z - hrp.Position.Z)
			if dir.Magnitude > 0.2 and hrp.CFrame.LookVector:Dot(dir.Unit) < 0.96 then
				hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + dir)
			end
		end
		botLastMoveAt[member.id] = now
		botTargets[member.id] = hrp.Position
		return
	end
	if model then
		Rigs.setWork(model, nil)
	end
	humanoid:MoveTo(nextStep(hrp.Position, goal))
	-- a bot wedged behind the furniture for a few seconds is set down at its goal
	local last = botTargets[member.id]
	if not last or (last - hrp.Position).Magnitude > 1.5 then
		botTargets[member.id] = hrp.Position
		botLastMoveAt[member.id] = now
	elseif now - (botLastMoveAt[member.id] or now) > 3 then
		hrp.CFrame = CFrame.new(goal)
		botLastMoveAt[member.id] = now
	end
end

local function updateBotRigs(state: State)
	local now = os.clock()
	for index, member in state.members do
		if member.isBot then
			local model = botModels[member.id]
			if not model then
				setupBotRig(member, index)
				model = botModels[member.id]
			end
			if model and model.PrimaryPart then
				local hrp = model.PrimaryPart
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				if member.status == "Brig" then
					local brigPos = World.brigCenter + Vector3.new((index % 3 - 1) * 2.4, 0, (index % 2 - 0.5) * 5)
					if (hrp.Position - brigPos).Magnitude > 6 then
						hrp.CFrame = CFrame.new(brigPos)
					end
					Rigs.setStatusText(model, "BRIG")
				elseif member.status == "Spirit" then
					local spiritPos = Vector3.new(World.carX(4) + (index % 3 - 1) * 3, World.FloorY + 3, 0)
					if (hrp.Position - spiritPos).Magnitude > 14 then
						hrp.CFrame = CFrame.new(spiritPos)
					end
					Rigs.setStatusText(model, "SPIRIT")
				else
					if state.t < member.koUntil then
						Rigs.setStatusText(model, "KNOCKED OUT")
					elseif member.mutineer then
						Rigs.setStatusText(model, `MUTINEER ({Config.Match.MutineerBounty})`)
					else
						Rigs.setStatusText(model, nil)
					end

					if state.t >= member.koUntil and humanoid then
						walkBot(state, member, index, hrp, humanoid, now)
					end
				end
			end
		end
	end
end

local function spawnCluePart(state: State, clue: Clue)
	local folder = World.clueFolder
	if not folder or clueParts[clue.id] then
		return
	end
	local car = World.cars[math.clamp(clue.car, 1, 5)]
	if not car then
		return
	end
	local offsetX = ((clue.id * 7) % 14) - 7
	local offsetZ = ((clue.id * 5) % 5) - 2
	local part = Instance.new("Part")
	part.Name = "Clue_" .. clue.id
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.new(2, 1, 2)
	part.Position = Vector3.new(car.x + offsetX, World.FloorY + 0.5, offsetZ)
	part:SetAttribute("ClueKind", clue.kind)
	part:SetAttribute("ClueValue", clue.value)
	part:SetAttribute("Bonus", clue.bonus or state.aurora)
	CollectionService:AddTag(part, "Clue")
	local pp = Instance.new("ProximityPrompt")
	pp.Style = Enum.ProximityPromptStyle.Custom
	pp.ActionText = "Examine"
	pp.ObjectText = if clue.kind == "Tread"
		then "Boot prints"
		elseif clue.kind == "Fibre" then "Coat fibre"
		else "Residue"
	pp.HoldDuration = 0.8
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp:SetAttribute("Kind", "Investigate")
	pp:SetAttribute("ClueId", clue.id)
	pp.Parent = part
	part.Parent = folder
	clueParts[clue.id] = part
end

local function syncClues(state: State)
	local alive: { [number]: boolean } = {}
	for _, clue in state.clues do
		if not clue.discovered and state.t < clue.expiresAt and clue.car >= 1 and clue.car <= 5 then
			alive[clue.id] = true
			if not clueParts[clue.id] then
				spawnCluePart(state, clue)
			end
		end
	end
	for id, part in clueParts do
		if not alive[id] then
			part:Destroy()
			clueParts[id] = nil
		end
	end
end

local function updateWorldVisuals(state: State)
	local platformOpen = state.phase == "Depot" or state.phase == "Stop" or state.phase == "Hearing"
	local depot = state.phase == "Depot" or state.phase == "Ended"
	local junction = state.route == "Junction" and state.phase == "Stop" and state.leg == Config.Match.JunctionLeg - 1
	local stationName = if state.phase == "Depot"
		then "Frostline Depot"
		elseif state.phase == "Ended" then Config.TerminusName
		else Config.StopNames[state.leg] or "Frostline Siding"
	local key = `{platformOpen}:{stationName}:{depot}:{junction}`
	if key ~= lastPlatformKey then
		lastPlatformKey = key
		World.setPlatform(platformOpen, stationName, depot, junction)
	end

	-- coal bunker shrinks with coalStock
	local bunker = bunkerPart
	if bunker then
		local ratio = math.clamp(state.coalStock / 100, 0.12, 1)
		local height = bunkerBaseSize.Y * ratio
		bunker.Size = Vector3.new(bunkerBaseSize.X, height, bunkerBaseSize.Z)
		bunker.Position =
			Vector3.new(bunker.Position.X, bunkerBaseY - (bunkerBaseSize.Y - height) * 0.5, bunker.Position.Z)
	end

	-- boiler glow tracks the firebox; the client reads these to dress the cab
	local running = Match.engineRunning(state)
	local stop = state.phase == "Stop"
	World.offer({
		Patrol = state.phase ~= "Depot", -- at the depot the fire is the one job
		Shovel = not state.engineBroken,
		Repair = state.engineBroken,
		FixBrakes = state.brakesCut,
		GatherCoal = stop,
		GatherMeat = stop,
		Search = stop,
	})
	-- Keep two-person heavy job durations live on each tick so crewmates standing nearby speed them up.
	for _, coopKind in { "Repair", "FixBrakes" } do
		local pp = World.prompts[coopKind]
		local host = pp and pp.Parent
		if pp and pp.Enabled and host and host:IsA("BasePart") then
			local helpers = 0
			for id, model in botModels do
				local botMember = state.byId[id]
				local hrp = model:FindFirstChild("HumanoidRootPart")
				if
					botMember
					and botMember.status == "Active"
					and hrp
					and hrp:IsA("BasePart")
					and (hrp.Position - host.Position).Magnitude <= 14
				then
					helpers += 1
				end
			end
			local humanCount = 0
			for _, p in Players:GetPlayers() do
				local char = p.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if hrp and hrp:IsA("BasePart") and (hrp.Position - host.Position).Magnitude <= 14 then
					humanCount += 1
				end
			end
			helpers += math.max(0, humanCount - 1)
			local spec = Match.jobSpec(coopKind)
			local wantHold = Match.coopHold(spec.hold, helpers)
			if math.abs(pp.HoldDuration - wantHold) > 0.05 then
				pp.HoldDuration = wantHold
			end
		end
	end
	local fireGlow = World.fireGlow
	if fireGlow then
		fireGlow.Brightness = if running then 0.8 + (state.firebox / 100) * 1.3 else 0.15
	end
	workspace:SetAttribute("Firebox", if running then state.firebox else 0)
	workspace:SetAttribute("Warmth", state.warmth)
	workspace:SetAttribute("EngineBroken", state.engineBroken)
	workspace:SetAttribute("BrakesCut", state.brakesCut)
end

local function processEvents(state: State)
	for i = lastEventIndex + 1, #state.events do
		local event = state.events[i]
		if event.kind == "Ejected" then
			local gone = state.byId[event.a or ""]
			Notice:FireAllClients("Alarm", event.text, {
				kind = "Ejected",
				name = gone and gone.name,
				coat = gone and gone.coat,
				role = gone and gone.role,
				traitor = gone and gone.traitor,
			})
		elseif event.kind == "Tell" and event.a then
			-- the habit plays on the figure for everyone; whoever is watching says so and has it checked (sawHabit)
			local who = event.a
			local model = botModels[who]
			local regular = Config.CastById[event.text]
			if model and regular then
				telling[who] = { ends = os.clock() + TELL_SECONDS + 1, seen = {} }
				model:SetAttribute("Tell", regular.tell)
				task.delay(TELL_SECONDS, function()
					if model.Parent then
						model:SetAttribute("Tell", nil)
					end
				end)
			end
		elseif event.kind == "Tunnel" then
			Notice:FireAllClients("Tunnel", event.text)
		elseif event.kind == "Dark" then
			-- only the hat is told, never the name: the glimpse narrows the list, it does not end the hunt
			local striker = state.byId[event.a or ""]
			if striker and striker.isBot then
				local model = botModels[striker.id]
				local hrp = model and model.PrimaryPart
				if hrp then
					hrp.CFrame = CFrame.new(carSpot(striker.car, 3))
				end
			end
			for _, player in Players:GetPlayers() do
				local member = state.byId[humanId(player)]
				Notice:FireClient(player, "Dark", event.text, {
					hat = event.b,
					car = event.n,
					traitor = member ~= nil and member.traitor,
					dark = math.max(0, state.darkUntil - state.t),
					chase = state.chase ~= nil
						and event.n ~= nil
						and member ~= nil
						and not member.traitor
						and Match.isActive(state, member),
				})
			end
		elseif event.kind == "Alarm" or event.kind == "End" or event.kind == "Switch" or event.kind == "Frozen" then
			Notice:FireAllClients("Alarm", event.text, { kind = event.kind })
		elseif event.kind == "Mutineer" or event.kind == "Caught" or event.kind == "Bounty" then
			Notice:FireAllClients("Announce", event.text, { kind = event.kind })
			if event.kind == "Bounty" and event.a then
				local winner = playerForId(event.a)
				if winner then
					local profile = Profiles.get(winner)
					if profile then
						profile.embers += Config.Match.MutineerBounty
					end
					MetaService.grantXp(winner, Config.Meta.XpBounty, "bounty")
				end
			end
		elseif event.kind == "ClueFound" then
			Notice:FireAllClients("Clue", event.text, { clueId = event.n })
		elseif event.kind == "Ping" then
			Notice:FireAllClients("Ping", event.text, { from = event.a, target = event.b })
		elseif event.kind == "Repaired" or event.kind == "Purged" or event.kind == "Ability" then
			Notice:FireAllClients("Toast", event.text)
		elseif event.kind == "Phase" then
			Notice:FireAllClients("Phase", event.text, { phase = state.phase, leg = state.leg })
		end
	end
	lastEventIndex = #state.events
end

local function applyPlayerCharacter(player: Player, member: Member?)
	local character = player.Character
	if not character then
		return
	end
	if member then
		Rigs.tag(character, member.id, member.name, member.coat, member.role)
	end
	MetaService.dress(player)
end

-- Someone saw a habit. The client only names who; the server checks it was on show, near, and in the same car.
local function sawHabit(state: State, player: Player, who: string)
	local member, target = state.byId[humanId(player)], state.byId[who]
	local show = telling[who]
	local profile = Profiles.get(player)
	if not member or not target or not target.cast or not show or not profile then
		return
	end
	if os.clock() > show.ends or show.seen[member.id] then
		return
	end
	local from, to = bodyPosition(member), bodyPosition(target)
	if not from or not to or (from - to).Magnitude > Config.CaseFile.TellRange then
		return
	end
	show.seen[member.id] = true
	local regular = Config.CastById[target.cast]
	local before = CaseFile.known(Config, CaseFile.page(profile, regular.id))
	Match.witness(state, member.id, who)
	CaseFile.sighting(profile, regular.id)
	local page = CaseFile.page(profile, regular.id)
	Notice:FireClient(player, "Habit", `{target.name} {regular.does}`, {
		id = who,
		cast = regular.id,
		times = (state.caught[member.id] or {})[who] or 1,
		learned = CaseFile.known(Config, page) and not before,
	})
	MetaService.sync(player)
end

-- Someone who has been away gets one line, about regulars who really are aboard.
local function greet(state: State, player: Player)
	local away, profile = Profiles.away[player.UserId], Profiles.get(player)
	if not away or not profile then
		return
	end
	Profiles.away[player.UserId] = nil
	local aboard = {}
	for _, m in state.members do
		if m.cast then
			table.insert(aboard, m.cast)
		end
	end
	local line = CaseFile.back(Config, profile, away, aboard)
	if line then
		local last = MetaService.greetings[player.UserId]
		MetaService.greetings[player.UserId] = { n = if last then last.n + 1 else 1, line = line }
	end
end

local function finishVoyage(state: State)
	MatchService.intermissionEnds = os.clock() + Config.Pacing.IntermissionSeconds
	MatchService.lastWinner = state.winner
	MatchService.lastReason = state.endReason
	table.clear(MatchService.results)
	table.clear(again)
	local humans = Players:GetPlayers()
	local humanCount = math.max(1, #humans)
	for _, player in humans do
		local member = state.byId[humanId(player)]
		if member then
			local won = (state.winner == "Crew" and not member.traitor)
				or (state.winner == "Traitors" and member.traitor)
			local perf: Meta.Perf = {
				won = won,
				jobs = member.jobs,
				clues = member.cluesFound,
				correctVotes = member.correctVotes,
				bounties = member.bounties,
				sabotages = humanSabotages[member.id] or 0,
				legs = state.leg,
				lamp = Match.lampTrue(state, member.id),
			}
			local file = CaseFile.build(Config, state, member.id)
			local mark = nil
			local profile = Profiles.get(player)
			if profile then
				mark = CaseFile.record(Config, profile, state, file, profile.voyages == 0)
			end
			local result = MetaService.settle(player, perf, humanCount, state.aurora)
			if result then
				result.file = file
				result.mark = mark
				result.won = won
				local lamp = state.lamps[member.id]
				local lit = if lamp and not member.traitor then state.byId[lamp.target] else nil
				if lit then
					result.lamp = { name = lit.name, right = lit.traitor }
				end
			end
			MatchService.results[player.UserId] = result
		end
	end
	dressCabinShelf()
end

-- `sameCrew`: the regulars from the last train ride again and the platform wait is cut short.
function MatchService.startVoyage(forceRoute: string?, sameCrew: boolean?)
	local cast: { string }? = nil
	local old = MatchService.state
	if old and (sameCrew or next(again) ~= nil) then
		local list = {}
		for _, m in old.members do
			if m.cast then
				table.insert(list, m.cast)
			end
		end
		cast = list
	end
	table.clear(again)
	table.clear(telling)
	clearVisuals()
	table.clear(humanXpJobs)
	table.clear(humanSabotages)
	table.clear(MatchService.results)
	lastPhase = ""
	lastLeg = 1
	lastPlatformKey = ""
	hornSentFor = 0
	depotShovels = 0

	local players = Arrival.list()
	local humans: { Match.HumanSpec } = {}
	local anyRookie = false
	local allJunction = #players > 0
	local now = Profiles.now()

	for _, player in players do
		local profile = Profiles.get(player) or Profiles.load(player)
		local rookie = Meta.isRookie(Config, profile)
		if rookie then
			anyRookie = true
		end
		if not Meta.junctionUnlocked(Config, profile, now) then
			allJunction = false
		end
		local canBeTraitor = (not rookie) or profile.forceTraitor == true
		table.insert(humans, {
			id = humanId(player),
			name = player.DisplayName,
			canBeTraitor = canBeTraitor,
			rookie = rookie,
		})
	end

	local route = forceRoute or MatchService.routeOverride
	if not route then
		route = if allJunction then "Junction" else "Classic"
	end

	local forceTraitors: { string }? = nil
	for _, player in players do
		local profile = Profiles.get(player)
		if profile and profile.forceTraitor then
			forceTraitors = forceTraitors or {}
			table.insert(forceTraitors :: { string }, humanId(player))
			profile.forceTraitor = false
		end
	end

	local state = Match.new(Config, MatchService.rng, {
		humans = humans,
		rookie = anyRookie,
		aurora = MetaService.aurora(),
		route = route,
		forceTraitors = forceTraitors,
		cast = cast,
	})
	if sameCrew then
		state.phaseEnds = state.t + Config.CaseFile.SameCrewDepot
	end
	state.watchHook = function(_s: State, car: number, culpritId: string): boolean
		local culprit = state.byId[culpritId]
		if not culprit then
			return false
		end
		local culpritPos = bodyPosition(culprit)
		for _, other in state.members do
			if other.id ~= culpritId and not other.traitor and Match.isActive(state, other) then
				local otherPos = bodyPosition(other)
				if culpritPos and otherPos then
					if (otherPos - culpritPos).Magnitude <= Config.Match.WitnessRadius then
						return true
					end
				elseif other.car == car then
					return true
				end
			end
		end
		return false
	end

	sameTrain = sameCrew == true
	MatchService.state = state
	lastEventIndex = 0 -- only now: loading a profile can yield, and the old voyage's news would run again
	MatchService.intermissionEnds = 0
	lastPhase = state.phase
	lastLeg = state.leg

	for index, member in state.members do
		if member.isBot then
			setupBotRig(member, index)
		else
			local player = playerForId(member.id)
			if player then
				placePlayer(player, state)
				applyPlayerCharacter(player, member)
			end
		end
	end

	updateWorldVisuals(state)
	dressCabinShelf()
	for _, player in players do
		greet(state, player)
	end
	MetaService.syncAll()
	MatchService.broadcastSnapshot()
end

function MatchService.spawnExtraBot()
	local state = MatchService.state
	local folder = World.botFolder
	if not state or not folder then
		return
	end
	local name = "TesterBot_" .. (#extraBots + 1)
	local model = Rigs.makeBot(name, MatchService.rng.int(1, 4), CFrame.new(World.carX(1) + 4, World.FloorY + 3, 2))
	Rigs.tag(model, "extra_" .. name, name, MatchService.rng.int(1, 4), "Passenger")
	model.Parent = folder
	table.insert(extraBots, model)
	Notice:FireAllClients("Toast", `Spawned helper bot {name}.`)
end

function MatchService.removeExtraBot()
	local model = table.remove(extraBots)
	if model then
		model:Destroy()
		Notice:FireAllClients("Toast", "Removed a helper bot.")
	end
end

function MatchService.skipToPhase(target: string)
	local state = MatchService.state
	if not state or state.phase == "Ended" then
		return
	end
	if target == "Stop" then
		state.phase = "Stop"
		state.phaseEnds = state.t + Config.Match.StopSeconds
		state.blizzard = false
		Match.emit(state, "Phase", `Arrived at {Config.StopNames[state.leg] or "siding"}.`)
	elseif target == "Hearing" then
		state.phase = "Stop"
		state.phaseEnds = state.t
	elseif target == "Travel" then
		Match.enterTravel(state)
	elseif target == "Tunnel" then
		-- straight to the lamps going out, on whichever leg the train is on
		if state.phase ~= "Travel" then
			Match.enterTravel(state)
		end
		state.tunnelAt = nil
		state.darkAt = state.t
	elseif target == "LeftBehind" then
		for _, player in Players:GetPlayers() do
			local m = state.byId[humanId(player)]
			if m and m.status == "Active" then
				Match.remove(state, m, "Brig")
				Match.emit(
					state,
					"Ejected",
					`The crew left {m.name} at the station. {m.name} was innocent.`,
					m.id,
					nil,
					4
				)
				teleportPlayer(player, World.brigCenter)
				break
			end
		end
		Match.enterTravel(state)
	elseif target == "EndCrew" then
		Match.finish(state, "Crew", "The brass key turned in the last lock.")
		lastPhase = "Ended"
		finishVoyage(state)
	elseif target == "EndTraitors" then
		Match.finish(state, "Traitors", "The fire went out on the last climb.")
		lastPhase = "Ended"
		finishVoyage(state)
	elseif target == "NextVoyage" then
		MatchService.startVoyage()
	end
end

-- Tester: ride the rest of the voyage at once, with a stand-in at the player's shovel, so the case file is a true one.
function MatchService.rideToEnd(player: Player)
	local running = MatchService.state
	if not running or running.phase == "Ended" then
		MatchService.startVoyage()
	end
	local state = MatchService.state :: State
	local hook = state.watchHook
	state.watchHook = nil
	local member = state.byId[humanId(player)]
	local rng = MatchService.rng
	local steps = 0
	while (state.phase :: string) ~= "Ended" and steps < 4000 do
		steps += 1
		if member and Match.isActive(state, member) then
			if state.phase == "Travel" and steps % 24 == 0 then
				member.car = steps // 72 % 5 + 1
				Match.doTask(state, member.id, if member.car == 1 then "Shovel" else "Patrol", nil, rng, BotBrain)
			elseif state.phase == "Hearing" and state.votes[member.id] == nil then
				Match.castVote(state, member.id, BotBrain.vote(state, member, rng, Match))
			end
		end
		Match.tick(state, 0.5, rng, BotBrain)
	end
	state.watchHook = hook
	lastEventIndex = #state.events
	lastPhase = "Ended"
	finishVoyage(state)
	Notice:FireAllClients("Phase", "The voyage is over.", { phase = "Ended", leg = state.leg })
end

-- Tester: come back after three days to a train with two people you know.
function MatchService.comeBack(player: Player)
	local state, profile = MatchService.state, Profiles.get(player)
	if not state or not profile then
		return
	end
	profile.voyages = math.max(1, profile.voyages)
	local n = 0
	for _, m in state.members do
		if m.cast and n < 2 then
			n += 1
			local page = CaseFile.page(profile, m.cast)
			page.trains = math.max(page.trains, 5 - n)
		end
	end
	Profiles.away[player.UserId] = 3 * 86400
	greet(state, player)
end

-- Nobody human is left aboard: the last page of the story may be read at once.
local function allLeftBehind(state: State): boolean
	if state.phase == "Depot" or state.phase == "Ended" then
		return false
	end
	for _, player in Players:GetPlayers() do
		local m = state.byId[humanId(player)]
		if m and m.status == "Active" then
			return false
		end
	end
	return true
end

local function snapshotFor(player: Player, state: State): any
	local meId = humanId(player)
	local me = state.byId[meId]
	local crew = {}
	local caught = state.caught[meId] or {}
	local waiting = 0
	for _, other in Arrival.list() do
		waiting += if again[humanId(other)] then 0 else 1
	end
	for _, member in state.members do
		local revealedTraitor = (me and me.traitor and member.traitor) or state.phase == "Ended"
		table.insert(crew, {
			id = member.id,
			name = member.name,
			cast = member.cast,
			habits = caught[member.id] or 0,
			isBot = member.isBot,
			role = member.role,
			tread = Config.Treads[member.tread] or "?",
			treadId = member.tread,
			coat = Config.Coats[member.coat] or "?",
			coatId = member.coat,
			status = member.status,
			mutineer = member.mutineer,
			ko = state.t < member.koUntil,
			car = member.car,
			traitor = if revealedTraitor then member.traitor else false,
			votes = 0,
		})
	end
	local tally: { [string]: number } = {}
	for voter, target in state.votes do
		local v = state.byId[voter]
		if v and v.status == "Active" then
			local weight = if v.role == "Conductor" then Config.Match.ConductorVoteWeight else 1
			tally[target] = (tally[target] or 0) + weight
		end
	end
	for _, entry in crew do
		entry.votes = tally[entry.id] or 0
	end

	local lamps = {}
	for from, lamp in state.lamps do
		lamps[from] = { leg = lamp.leg, target = lamp.target }
	end

	local clues = {}
	for _, clue in state.clues do
		if clue.discovered then
			table.insert(clues, {
				id = clue.id,
				kind = clue.kind,
				text = Match.describeClue(state, clue),
				car = Net.CarNames[clue.car] or "Train",
				bonus = clue.bonus,
			})
		end
	end

	local phaseLeft = if state.phase == "Ended"
		then math.max(0, MatchService.intermissionEnds - os.clock())
		elseif state.phaseEnds == math.huge then 0
		else math.max(0, state.phaseEnds - state.t)

	local stationName = if state.phase == "Depot"
		then "Frostline Depot"
		elseif state.phase == "Ended" then Config.TerminusName
		else Config.StopNames[state.leg] or "Frostline Siding"

	local humans = math.max(1, #Players:GetPlayers())
	local bondPct = math.floor(math.min((humans - 1) * Config.Meta.CrewBondPerHuman, Config.Meta.CrewBondCap) * 100)

	return {
		t = state.t,
		phase = state.phase,
		phaseLeft = phaseLeft,
		leg = state.leg,
		legs = Config.Match.Legs,
		legProgress = state.legProgress,
		station = stationName,
		route = state.route,
		branch = state.branch,
		blizzard = state.blizzard,
		aurora = state.aurora,
		rookie = state.rookie,
		firebox = state.firebox,
		coalStock = state.coalStock,
		food = state.food,
		meat = state.meat,
		warmth = state.warmth,
		freeze = state.freeze,
		freezeLimit = Config.Match.FreezeLimit,
		engineBroken = state.engineBroken,
		brakesCut = state.brakesCut,
		poisoned = state.poisonAt ~= nil,
		speed = Match.speed(state),
		bondPct = bondPct,
		crew = crew,
		clues = clues,
		skipVotes = tally.skip or 0,
		myVote = if me then state.votes[me.id] else nil,
		winner = state.winner,
		endReason = state.endReason,
		result = MatchService.results[player.UserId],
		again = { mine = again[meId] == true, waiting = waiting },
		lamps = lamps,
		canSkip = allLeftBehind(state),
		me = if me
			then {
				id = me.id,
				role = me.role,
				roleAbility = Config.Roles[me.role].ability,
				roleBlurb = Config.Roles[me.role].blurb,
				abilityLeft = math.max(0, me.abilityReadyAt - state.t),
				traitor = me.traitor,
				status = me.status,
				mutineer = me.mutineer,
				disarmedLeft = math.max(0, me.disarmedUntil - state.t),
				sabotageLeft = math.max(0, me.sabotageReadyAt - state.t),
				snapLeft = math.max(0, me.snapReadyAt - state.t),
				jobs = me.jobs,
				cluesFound = me.cluesFound,
			}
			else nil,
	}
end

function MatchService.broadcastSnapshot()
	local state = MatchService.state
	if not state then
		return
	end
	for _, player in Players:GetPlayers() do
		Snapshot:FireClient(player, snapshotFor(player, state))
	end
end

-- ---------------------------------------------------------------- client intents

local burstProgress: { [Player]: { kind: string, count: number, at: number } } = {}
local tapCooldown: { [Player]: number } = {}

local function nearbyCrewHelpers(state: State, player: Player, stationPos: Vector3): number
	local helpers = 0
	for _, other in Players:GetPlayers() do
		if other ~= player then
			local char = other.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp and hrp:IsA("BasePart") and (hrp.Position - stationPos).Magnitude <= 14 then
				helpers += 1
			end
		end
	end
	for id, model in botModels do
		local botMember = state.byId[id]
		local hrp = model:FindFirstChild("HumanoidRootPart")
		if
			botMember
			and botMember.status == "Active"
			and hrp
			and hrp:IsA("BasePart")
			and (hrp.Position - stationPos).Magnitude <= 14
		then
			helpers += 1
		end
	end
	return helpers
end

local function handlePromptTriggered(pp: ProximityPrompt, player: Player)
	local state = MatchService.state
	if not state then
		return
	end
	local kind = pp:GetAttribute("Kind")
	if type(kind) ~= "string" then
		return
	end
	if string.sub(kind, 1, 5) == "Menu:" then
		Notice:FireClient(player, "OpenMenu", string.sub(kind, 6))
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local parent = pp.Parent
	if not root or not root:IsA("BasePart") or not parent or not parent:IsA("BasePart") then
		return
	end
	if (root.Position - parent.Position).Magnitude > pp.MaxActivationDistance + 8 then
		return
	end
	-- never through a carriage wall
	local wall = Layout.HalfWidth
	if math.abs(root.Position.Z) > wall + 1.5 and math.abs(parent.Position.Z) < wall then
		return
	end
	local member = state.byId[humanId(player)]
	if not member then
		return
	end

	if kind == "Investigate" then
		local clueId = tonumber(pp:GetAttribute("ClueId"))
		if clueId and Match.discover(state, clueId, member.id, MatchService.rng, BotBrain) then
			MetaService.grantXp(player, Config.Meta.XpClue, "clue")
			Notice:FireClient(player, "Job", "Clue pinned in your casebook", { kind = "Investigate" })
		end
		return
	end

	local spec = Match.jobSpec(kind)
	if spec.mode == "tap" then
		local nowClock = os.clock()
		if nowClock < (tapCooldown[player] or 0) then
			return
		end
		tapCooldown[player] = nowClock + 1.2
	elseif spec.mode == "burst" and spec.taps > 1 then
		local nowClock = os.clock()
		local kindName: string = kind
		local prog = burstProgress[player]
		if not prog or prog.kind ~= kindName or nowClock - prog.at > 4 then
			local fresh = { kind = kindName, count = 0, at = nowClock }
			burstProgress[player] = fresh
			prog = fresh
		end
		local active = prog :: { kind: string, count: number, at: number }
		active.count += 1
		active.at = nowClock
		if active.count < spec.taps then
			Notice:FireClient(
				player,
				"Job",
				string.format("%s (%d/%d)", Net.JobLabels[kindName] or kindName, active.count, spec.taps),
				{ kind = kindName }
			)
			return
		end
		burstProgress[player] = nil
	end

	local helpers = if spec.mode == "coop" then nearbyCrewHelpers(state, player, parent.Position) else 0

	local ok, msg = Match.doTask(state, member.id, kind, nil, MatchService.rng, BotBrain)
	if not ok then
		Notice:FireClient(player, "Toast", msg)
		return
	end
	if kind == "Shovel" then
		MetaService.firstShovel(player)
		if state.phase == "Depot" then
			-- the crew gets the train moving by hand: a full fire means departure
			depotShovels += 1
			local need = Config.Pacing.DepartureShovels
			Notice:FireAllClients("Steam", member.name, { have = math.min(depotShovels, need), need = need })
			if depotShovels == need then
				state.phaseEnds = math.min(state.phaseEnds, state.t + 2.4)
				Notice:FireAllClients("Horn", "Full steam. All aboard!", { depart = true })
			end
		end
	end
	local count = (humanXpJobs[member.id] or 0) + 1
	humanXpJobs[member.id] = count
	if count <= Config.Meta.XpJobCap then
		local xpGain = if spec.mode == "coop" then Match.coopBonusXp(Config.Meta.XpJob, helpers) else Config.Meta.XpJob
		MetaService.grantXp(player, xpGain, Net.JobLabels[kind] or kind)
	end
	local label = Net.JobLabels[kind] or kind
	if spec.mode == "coop" and helpers >= 1 then
		label = label .. " (Two-person assist!)"
	end
	Notice:FireClient(player, "Job", label, { kind = kind })
end

local function handleAction(player: Player, kind: any, argA: any, argB: any)
	local state = MatchService.state
	if not state or type(kind) ~= "string" then
		return
	end
	if kind == "Saw" then
		if type(argA) == "string" then
			sawHabit(state, player, argA)
		end
		return
	end
	local now = os.clock()
	if now - (lastActionAt[player] or 0) < 0.15 then
		return
	end
	lastActionAt[player] = now
	local member = state.byId[humanId(player)]
	if not member then
		return
	end

	if kind == "SameCrew" then
		if state.phase ~= "Ended" then
			return
		end
		again[member.id] = true
		for _, other in Arrival.list() do
			if not again[humanId(other)] then
				MatchService.broadcastSnapshot()
				return
			end
		end
		MatchService.startVoyage(nil, true)
		return
	end
	if kind == "NextTrain" then
		if member.status ~= "Active" and allLeftBehind(state) then
			MatchService.rideToEnd(player)
			MatchService.broadcastSnapshot()
		end
		return
	end
	-- from the brig, "I suspect" is the red lamp
	if type(argB) == "string" and kind == "Ping" and argA == "Suspect" and member.status ~= "Active" then
		kind, argA = "Lamp", argB
	end
	if kind == "Lamp" and type(argA) == "string" then
		local ok, msg = Match.hangLamp(state, member.id, argA)
		if ok then
			MatchService.broadcastSnapshot()
		else
			Notice:FireClient(player, "Toast", msg)
		end
	elseif kind == "Ping" and type(argA) == "string" then
		if now - (lastPingAt[player] or 0) < 1.2 then
			return
		end
		lastPingAt[player] = now
		local targetId = if type(argB) == "string" then argB else nil
		Match.ping(state, member.id, argA, targetId)
	elseif kind == "Vote" and type(argA) == "string" then
		if Match.castVote(state, member.id, argA) then
			Notice:FireClient(player, "Toast", "Vote recorded.")
			MatchService.broadcastSnapshot()
		end
	elseif kind == "Ability" then
		local targetId = if type(argA) == "string" then argA else nil
		local ok, msg = Match.useAbility(state, member.id, targetId, MatchService.rng, BotBrain)
		Notice:FireClient(player, "Toast", if ok then `{msg} used!` else msg)
	elseif kind == "Snatch" then
		-- the reach is staged on the client; the window, the one try and whose coat it was are settled here
		local ok, coat = Match.snatch(state, member.id, MatchService.rng, BotBrain)
		Notice:FireClient(player, "Snatch", "", {
			coat = if ok and coat then Config.Coats[coat] else nil,
			index = coat,
		})
		MatchService.broadcastSnapshot()
	elseif kind == "Strike" then
		if now - (lastStrikeAt[player] or 0) < Config.Match.StrikeCooldown then
			return
		end
		lastStrikeAt[player] = now
		local myPos = bodyPosition(member)
		if not myPos then
			return
		end
		local nearest: Member? = nil
		local bestDist = Config.Match.StrikeRange + 2
		for _, other in state.members do
			if other.id ~= member.id and Match.isActive(state, other) then
				local pos = bodyPosition(other)
				if pos then
					local dist = (pos - myPos).Magnitude
					if dist <= bestDist then
						bestDist = dist
						nearest = other
					end
				end
			end
		end
		if not nearest then
			Notice:FireClient(player, "Toast", "Nobody within strike range.")
			return
		end
		local result = Match.strike(state, member.id, nearest.id)
		Notice:FireClient(player, "Toast", result.msg)
	elseif kind == "Sabotage" and type(argA) == "string" then
		if not member.traitor then
			return
		end
		local car = if argA == "Engine" then 1 elseif argA == "Brakes" then 5 else 3
		local myPos = bodyPosition(member)
		if not myPos or World.carAt(myPos) ~= car then
			Notice:FireClient(player, "Toast", `Go to the {Net.CarNames[car]} to sabotage that.`)
			return
		end
		if state.watchHook and state.watchHook(state, car, member.id) then
			Notice:FireClient(player, "Toast", "Someone is watching! Wait until you are alone.")
			return
		end
		local ok, msg = Match.sabotage(state, member.id, argA, MatchService.rng)
		Notice:FireClient(player, "Toast", msg)
		if ok then
			humanSabotages[member.id] = (humanSabotages[member.id] or 0) + 1
			MetaService.grantXp(player, Config.Meta.XpSabotage, "sabotage")
		end
	elseif kind == "ColdSnap" then
		if not member.traitor then
			return
		end
		local myPos = bodyPosition(member)
		if not myPos then
			return
		end
		local car = World.carAt(myPos)
		local victim: Member? = nil
		local bestDist = 14
		for _, other in state.members do
			if not other.traitor and Match.isActive(state, other) then
				local pos = bodyPosition(other)
				if pos then
					local dist = (pos - myPos).Magnitude
					if dist <= bestDist then
						bestDist = dist
						victim = other
					end
				end
			end
		end
		if not victim then
			Notice:FireClient(player, "Toast", "Get closer to an isolated crewmate.")
			return
		end
		if Match.carOccupants(state, car, victim.id) > 0 then
			Notice:FireClient(player, "Toast", "Too many witnesses nearby!")
			return
		end
		local _ok, msg = Match.coldSnap(state, member.id, victim.id, MatchService.rng)
		Notice:FireClient(player, "Toast", msg)
	elseif kind == "SetRoute" and type(argA) == "string" then
		local profile = Profiles.get(player)
		if argA == "Junction" and profile and not Meta.junctionUnlocked(Config, profile, Profiles.now()) then
			Notice:FireClient(
				player,
				"Toast",
				`The Junction Route opens on day {Config.Meta.JunctionDay}, after {Config.Meta.JunctionVoyages} voyages.`
			)
			return
		end
		MatchService.routeOverride = if argA == "Junction" then "Junction" else "Classic"
		Notice:FireClient(player, "Toast", `The next voyage takes the {MatchService.routeOverride} route.`)
	end
end

-- ---------------------------------------------------------------- lifecycle

-- Only now can the player see the train: until here a bot kept the seat, so nobody is hunted behind a pre-roll ad.
local function climbAboard(player: Player)
	local state = MatchService.state
	if state and state.phase ~= "Ended" then
		local member = Match.addHuman(
			state,
			humanId(player),
			player.DisplayName,
			Meta.isRookie(Config, Profiles.get(player) or Profiles.load(player))
		)
		if member then
			local model = botModels[member.id]
			if model then
				model:Destroy()
				botModels[member.id] = nil
			end
			applyPlayerCharacter(player, member)
		end
		greet(state, player)
	end
	dressCabinShelf()
	MetaService.sync(player)
end

local function onPlayerAdded(player: Player)
	Profiles.load(player)
	player.CharacterAdded:Connect(function()
		task.defer(function()
			local state = MatchService.state
			local member = if state then state.byId[humanId(player)] else nil
			applyPlayerCharacter(player, member)
			if member and member.status == "Brig" then
				teleportPlayer(player, World.brigCenter)
			else
				placePlayer(player, state)
			end
		end)
	end)
	MetaService.sync(player)
	Arrival.when(player, function()
		climbAboard(player)
	end)
end

local function onPlayerRemoving(player: Player)
	Profiles.save(player)
	Profiles.forget(player)
	lastActionAt[player] = nil
	lastStrikeAt[player] = nil
	lastPingAt[player] = nil
	local state = MatchService.state
	if state then
		Match.removeHuman(state, humanId(player))
	end
	dressCabinShelf()
end

function MatchService.init()
	findBunker()
	MetaService.onCosmetics = function(player: Player)
		MetaService.dress(player)
		dressCabinShelf()
	end
	Action.OnServerEvent:Connect(handleAction)
	ProximityPromptService.PromptTriggered:Connect(handlePromptTriggered)
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	MatchService.startVoyage()

	task.spawn(function()
		local accumulator = 0
		while true do
			local dt = task.wait(0.25)
			local state = MatchService.state
			if state then
				state.aurora = MetaService.aurora()
				if state.phase ~= "Ended" then
					-- where people really stand decides who had an alibi
					for _, member in state.members do
						if not member.isBot then
							local pos = bodyPosition(member)
							local car = if pos then World.carAt(pos) else 0
							if car > 0 then
								member.car = car
							end
						end
					end
					if #Arrival.list() > 0 then -- the train waits for its first passenger
						Match.tick(state, dt, MatchService.rng, BotBrain)
					end
					local currentPhase: string = state.phase
					if currentPhase ~= lastPhase then
						local oldPhase = lastPhase
						lastPhase = currentPhase
						if currentPhase == "Hearing" then
							for _, player in Players:GetPlayers() do
								local member = state.byId[humanId(player)]
								if member and member.status == "Active" then
									teleportPlayer(player, Vector3.new(World.carX(3), World.FloorY + 3, 0))
								end
							end
						elseif currentPhase == "Ended" then
							finishVoyage(state)
						elseif oldPhase == "Hearing" and currentPhase == "Travel" then
							for _, player in Players:GetPlayers() do
								local member = state.byId[humanId(player)]
								if member and member.status == "Brig" then
									teleportPlayer(player, World.brigCenter)
								end
							end
						end
					end
					if state.leg > lastLeg then
						lastLeg = state.leg
						for _, player in Players:GetPlayers() do
							MetaService.grantXp(player, Config.Meta.XpLeg, `leg {state.leg}`)
						end
					end
					if
						state.phase == "Stop"
						and state.phaseEnds - state.t <= Config.Match.HornWarning
						and hornSentFor ~= state.leg
					then
						hornSentFor = state.leg
						Notice:FireAllClients("Horn", "Boarding horn! 10 seconds to departure.")
					end
				elseif os.clock() >= MatchService.intermissionEnds then
					MatchService.startVoyage()
				end

				-- rescue players who glitch out of bounds
				local platformOpen = state.phase == "Depot" or state.phase == "Stop" or state.phase == "Hearing"
				for _, player in Players:GetPlayers() do
					local character = player.Character
					local root = character and character:FindFirstChild("HumanoidRootPart")
					if root and root:IsA("BasePart") and not World.insideBounds(root.Position, platformOpen) then
						teleportPlayer(player, World.aboard(root.Position))
					end
				end

				processEvents(state)
				syncClues(state)
				updateBotRigs(state)
				updateWorldVisuals(state)

				accumulator += dt
				if accumulator >= 0.25 then
					accumulator = 0
					MatchService.broadcastSnapshot()
				end
			end
		end
	end)
end

return MatchService
