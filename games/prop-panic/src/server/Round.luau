--!strict
-- Authoritative round loop: Lobby -> Hide -> Hunt -> Results.
-- Owns Wind-up Keys, Toy Box rescue channels, Heartbeat Radar, hourly Lights Out,
-- role rotation, bot fill, modifiers, taunts and end-of-round payouts.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Arrival = require(script.Parent.Arrival)
local Deps = require(script.Parent.Deps)
local Ctx = require(script.Parent.Ctx)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Actors = require(script.Parent.Actors)
local Combat = require(script.Parent.Combat)
local Bots = require(script.Parent.Bots)
local Payout = require(script.Parent.Payout)
local Album = require(script.Parent.Album)
local World = require(script.Parent.World.World)
local PropCatalog = require(script.Parent.World.PropCatalog)

local Config = Deps.Config
local Net = Deps.Net
local Rewards = Deps.Rewards
local Events = Deps.Events
local Profile = Deps.Profile
local Tickle = Deps.Tickle
local Boo = Deps.Boo
local Turns = Deps.Turns

type Actor = Actors.Actor
type MapData = World.MapData

export type KeyObj = {
	id: number,
	pos: Vector3,
	active: boolean,
	wound: boolean,
	channelBy: Actor?,
	model: Model?,
	progressPart: BasePart?,
}

local Round = {}
Round.phase = "Lobby" :: string -- "Lobby" | "Hide" | "Hunt" | "Results"
Round.clock = Config.Round.ClockSeconds
Round.phaseEndsAt = 0
Round.map = nil :: MapData?
Round.selectedMapId = "Willow"
Round.modifiers = {
	GiantProps = false,
	TwoHunters = false,
	TinyMap = false,
} :: { [string]: boolean }
Round.keys = {} :: { KeyObj }
Round.keysDone = 0
Round.lightsOut = false
Round.lightsOutQueued = false
Round.radarOn = false
Round.winner = ""
Round.roundNumber = 0
Round.botBoos = 0
Round.lastBotBoo = 0
Round.forcedRole = {} :: { [Player]: string }

local lastLightsOutHour: number? = nil
local nextRadarAt = 0
local radarWarned = false
local lastSyncAt = 0
local lastFeaturedWeek = -1
local nextKeyId = 0
local rng = Random.new()

local function rt(): number
	return Workspace:GetServerTimeNow()
end

-- Hub visual updates --------------------------------------------------------

local function updateFeaturedPedestal()
	local anchor = World.featuredPedestal
	if anchor == nil then
		return
	end
	local week = Events.weekIndex(Config, Clock.now())
	if week == lastFeaturedWeek then
		return
	end
	lastFeaturedWeek = week
	local existing = anchor.Parent and anchor.Parent:FindFirstChild("FeaturedProp")
	if existing then
		existing:Destroy()
	end
	local kind = Events.featuredKind(Config, week)
	local m = PropCatalog.build(kind, CFrame.new(anchor.Position + Vector3.new(0, anchor.Size.Y / 2, 0)), nil)
	m.Name = "FeaturedProp"
	PropCatalog.applyMutation(m, "Golden")
	m.Parent = anchor.Parent
	anchor:SetAttribute("FeaturedKind", kind)
end

-- Replicates compact state for client HUDs via attributes on Net.RoundInfo.
function Round.sync()
	local info = Net.RoundInfo
	local map = Round.map
	info:SetAttribute("Phase", Round.phase)
	info:SetAttribute("Clock", math.max(0, math.ceil(Round.clock)))
	info:SetAttribute("PhaseEndsAt", Round.phaseEndsAt)
	info:SetAttribute("MapId", if map then map.id else Round.selectedMapId)
	info:SetAttribute("MapName", if map then map.name else "")
	info:SetAttribute("LightsOut", Round.lightsOut)
	info:SetAttribute("LightsOutQueued", Round.lightsOutQueued)
	info:SetAttribute("RadarOn", Round.radarOn)
	info:SetAttribute("KeysDone", Round.keysDone)
	info:SetAttribute("KeysTotal", Config.Round.KeysPerRound)
	info:SetAttribute("GiantProps", Round.modifiers.GiantProps == true)
	info:SetAttribute("TwoHunters", Round.modifiers.TwoHunters == true)
	info:SetAttribute("TinyMap", Round.modifiers.TinyMap == true)
	info:SetAttribute("Winner", Round.winner)
	info:SetAttribute("RoundNumber", Round.roundNumber)
	info:SetAttribute("SecondsToLightsOut", math.floor(Events.secondsToLightsOut(Config, Clock.now())))
	info:SetAttribute("FeaturedKind", Events.featuredKind(Config, Events.weekIndex(Config, Clock.now())))
	local hunters = Actors.inRole("hunter")
	info:SetAttribute("HunterCount", #hunters)
	info:SetAttribute("HunterType", if #hunters > 0 then hunters[1].hunterType else "Collector")
	local propsAll = Actors.inRole("prop")
	local propsFree = Actors.inRole("prop", true)
	info:SetAttribute("PropsAlive", #propsFree)
	info:SetAttribute("PropsTotal", #propsAll)
	local botCount = 0
	for _, a in Actors.list do
		if a.isBot then
			botCount += 1
		end
	end
	info:SetAttribute("BotCount", botCount)
	local boxedCount = #propsAll - #propsFree
	info:SetAttribute("PropsBoxed", boxedCount)
	info:SetAttribute("ToyBox", if map then map.toyBox else Vector3.zero)
end

-- Keys (5s mini-objectives that cut 15s from the clock) ---------------------

local function buildKeyModel(k: KeyObj): Model
	local m = Instance.new("Model")
	m.Name = "Key_" .. k.id
	local base = CFrame.new(k.pos)

	-- one plain part; every client dresses it as a brass wind-up key
	local shaft = Instance.new("Part")
	shaft.Name = "Shaft"
	shaft.Size = Vector3.new(2.6, 5, 2.6)
	shaft.CFrame = base * CFrame.new(0, 2.6, 0)
	shaft.Color = Color3.fromRGB(255, 208, 72)
	shaft.Transparency = 1
	shaft.Anchored = true
	shaft.CanCollide = false
	shaft.CanQuery = false
	shaft.CastShadow = false
	shaft.Parent = m
	m:AddTag("PP_Key")

	m:SetAttribute("KeyId", k.id)
	m.PrimaryPart = shaft
	m.Parent = World.keys
	return m
end

local function clearKeys()
	if World.keys then
		World.keys:ClearAllChildren()
	end
	table.clear(Round.keys)
	Round.keysDone = 0
end

local function activateNextKey()
	local activeCount = 0
	for _, k in Round.keys do
		if k.active then
			activeCount += 1
		end
	end
	if activeCount >= Config.Round.KeysActive then
		return
	end
	if Round.keysDone + activeCount >= Config.Round.KeysPerRound then
		return
	end
	for _, k in Round.keys do
		if not k.active and not k.wound then
			k.active = true
			k.model = buildKeyModel(k)
			return
		end
	end
end

local function spawnKeys(map: MapData)
	clearKeys()
	local spots = table.clone(map.keySpots)
	for i = #spots, 2, -1 do
		local j = rng:NextInteger(1, i)
		spots[i], spots[j] = spots[j], spots[i]
	end
	local count = math.min(Config.Round.KeysPerRound, #spots)
	for i = 1, count do
		nextKeyId += 1
		table.insert(Round.keys, {
			id = nextKeyId,
			pos = spots[i],
			active = false,
			wound = false,
			channelBy = nil,
			model = nil,
			progressPart = nil,
		})
	end
	for _ = 1, Config.Round.KeysActive do
		activateNextKey()
	end
end

function Round.findNearestKey(pos: Vector3, radius: number): KeyObj?
	local best: KeyObj? = nil
	local bestD = radius
	for _, k in Round.keys do
		if k.active and not k.wound then
			local d = (Vector3.new(k.pos.X, 0, k.pos.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			if d <= bestD then
				bestD = d
				best = k
			end
		end
	end
	return best
end

-- Channels (key winding & Toy Box rescue) -----------------------------------

function Round.cancelChannel(a: Actor)
	local ch = a.channel
	if ch == nil then
		return
	end
	a.channel = nil
	if ch.kind == "key" then
		for _, k in Round.keys do
			if k.channelBy == a then
				k.channelBy = nil
			end
		end
	end
	a.info:SetAttribute("ChannelKind", "")
	a.info:SetAttribute("ChannelEndsAt", 0)
	if a.player then
		Net.Notify:FireClient(a.player, "channel", { active = false })
	end
end

function Round.startChannel(a: Actor, kind: string, target: any?): boolean
	if Round.phase ~= "Hunt" or a.role ~= "prop" or a.state ~= "free" then
		return false
	end
	if a.channel ~= nil then
		return false
	end
	local pos = Actors.position(a)
	local map = Round.map
	if pos == nil or map == nil then
		return false
	end
	local duration = Config.Round.KeyWindSeconds
	if kind == "key" then
		local k = target :: KeyObj?
		if k == nil then
			k = Round.findNearestKey(pos, Config.Round.KeyRadius + 2)
		end
		if k == nil or not k.active or k.wound or (k.channelBy ~= nil and k.channelBy ~= a) then
			return false
		end
		if (Vector3.new(k.pos.X, 0, k.pos.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude > Config.Round.KeyRadius + 3 then
			return false
		end
		k.channelBy = a
		target = k
		duration = Config.Round.KeyWindSeconds
		Actors.makeNoise(a, 0.7)
	elseif kind == "rescue" then
		local boxed = false
		for _, o in Actors.list do
			if o.role == "prop" and o.state == "boxed" then
				boxed = true
				break
			end
		end
		if not boxed then
			return false
		end
		if
			(Vector3.new(map.toyBox.X, 0, map.toyBox.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			> Config.Round.RescueRadius + 4
		then
			return false
		end
		duration = Config.Round.RescueSeconds
		Actors.makeNoise(a, 0.8)
	else
		return false
	end
	if a.locked then
		Actors.setLocked(a, false)
	end
	local endsAt = rt() + duration
	a.channel = { kind = kind, endsAt = endsAt, target = target }
	a.info:SetAttribute("ChannelKind", kind)
	a.info:SetAttribute("ChannelEndsAt", endsAt)
	if a.player then
		Net.Notify:FireClient(a.player, "channel", {
			active = true,
			kind = kind,
			duration = duration,
			endsAt = endsAt,
		})
	end
	return true
end

local function finishKey(a: Actor, k: KeyObj)
	k.active = false
	k.wound = true
	k.channelBy = nil
	if k.model then
		k.model:Destroy()
		k.model = nil
	end
	Round.keysDone += 1
	Round.clock = math.max(0, Round.clock - Config.Round.KeyClockCut)
	a.stats.keys += 1
	Actors.makeNoise(a, 1)
	if a.player then
		local coins, xp = Rewards.liveKey(Config)
		a.stats.paidCoins += coins
		a.stats.paidXp += xp
		local p = Data.get(a.player)
		if p then
			Profile.bumpWeekly(p, "keys", 1)
			Profile.bumpStat(p, "keys", 1)
		end
		Payout.give(a.player, coins, xp, "Key wound")
	end
	Combat.fx("KeyWound", k.pos + Vector3.new(0, 3, 0), { cut = Config.Round.KeyClockCut })
	for _, player in Players:GetPlayers() do
		if player ~= a.player then
			Net.Notify:FireClient(player, "feed", {
				text = string.format("%s wound a key, %d seconds off", a.name, Config.Round.KeyClockCut),
			})
		end
	end
	activateNextKey()
	Round.sync()
	if Round.clock <= 0 then
		Round.finish("props")
	end
end

-- Actor management & bots ---------------------------------------------------

local function clearBots()
	for i = #Actors.list, 1, -1 do
		local a = Actors.list[i]
		if a.isBot then
			Actors.remove(a)
		end
	end
	if World.bots then
		World.bots:ClearAllChildren()
	end
end

local function teleportPlayer(player: Player, pos: Vector3, yaw: number?)
	local char = player.Character
	if char then
		char:PivotTo(CFrame.new(pos) * CFrame.Angles(0, yaw or 0, 0))
		local root = char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.Anchored = false
		end
	end
end

local function pickMap(): MapData
	local tiny: MapData? = World.maps.Tiny
	if Round.modifiers.TinyMap and tiny ~= nil then
		return tiny
	end
	local m: MapData? = World.maps[Round.selectedMapId]
	if m ~= nil then
		return m
	end
	return World.maps.Willow
end

local asked: { [Player]: boolean } = {} -- who saw "Your turn on the stairs?" this time
local saidYes: { [Player]: boolean } = {}
local pressed: { [Player]: boolean } = {} -- ready for the next round
local curtainRaised: { [Player]: boolean } = {} -- players who dismissed the title curtain

function Round.curtainUp(player: Player)
	curtainRaised[player] = true
end

local function readyHumanCount(): number
	local count = 0
	for _, player in Arrival.list() do
		if curtainRaised[player] then
			count += 1
		end
	end
	return count
end

local function seats(humans: { Player }): { any }
	local list = {}
	for _, pl in humans do
		local p = Data.get(pl)
		table.insert(list, {
			id = tostring(pl.UserId),
			rounds = if p then p.rounds else 0,
			waited = if p then p.roundsSinceHunter else 0,
			pref = if p then p.rolePref else "Prop",
			yes = saidYes[pl] == true,
			forced = Round.forcedRole[pl],
		})
	end
	return list
end

local function hunterSlotCount(): number
	return if Round.modifiers.TwoHunters then 2 else Config.Round.HunterSlots
end

local function assignRoles(humans: { Player })
	local hunterSlots = hunterSlotCount()
	local hunterPlayers: { [Player]: boolean } = {}

	-- Longest wait first, never two turns close together, and only people who said yes.
	for _, id in Turns.pick(seats(humans), hunterSlots) do
		for _, pl in humans do
			if tostring(pl.UserId) == id then
				hunterPlayers[pl] = true
			end
		end
	end

	-- Clear forced roles once consumed.
	table.clear(Round.forcedRole)

	for _, pl in humans do
		local a = Actors.forPlayer(pl)
		local p = Data.get(pl)
		if hunterPlayers[pl] then
			Actors.setRole(a, "hunter")
			if p then
				p.roundsSinceHunter = Turns.after(p.roundsSinceHunter, true, false)
				Actors.equipHunter(a, p.hunterHat)
			else
				Actors.equipHunter(a, nil)
			end
		else
			Actors.setRole(a, "prop")
			if p then
				p.roundsSinceHunter = Turns.after(p.roundsSinceHunter, false, asked[pl] == true)
			end
		end
	end
	table.clear(asked)
	table.clear(saidYes)
	table.clear(pressed)
end

local function fillBots(map: MapData)
	local hunterTarget = if Round.modifiers.TwoHunters then 2 else Config.Round.HunterSlots
	local propTarget = Config.Round.PropSlots
	local hunters = #Actors.inRole("hunter")
	local props = #Actors.inRole("prop")

	local anyRookie = false
	for _, a in Actors.list do
		if a.role == "prop" and not a.isBot and a.rookie then
			anyRookie = true
		end
	end

	while hunters < hunterTarget do
		local bot = Actors.newBot("hunter")
		bot.hunterType = if map.id == "Manor"
				and not anyRookie
				and rng:NextNumber() < 0.5
			then "Warden"
			else "Collector"
		Actors.sync(bot)
		Bots.startHunter(bot, World.hunterPen)
		hunters += 1
	end
	local spawns = map.propSpawns
	while props < propTarget do
		local bot = Actors.newBot("prop")
		local spawnPos = spawns[rng:NextInteger(1, #spawns)]
		Bots.startProp(bot, spawnPos)
		props += 1
	end
end

-- Phase transitions ---------------------------------------------------------

function Round.queueLightsOut()
	Round.lightsOutQueued = true
	Net.Notify:FireAllClients("announce", {
		text = "Lights out next round. Everything pays double!",
		color = Color3.fromRGB(255, 190, 90),
	})
	Round.sync()
end

function Round.start(forceLightsOut: boolean?)
	local humans = Arrival.list()
	if #humans == 0 then
		Round.phase = "Lobby"
		Round.phaseEndsAt = rt() + Config.Round.IntermissionSeconds
		Round.sync()
		return
	end
	clearBots()
	Combat.reset()
	local map = pickMap()
	Round.map = map
	Round.roundNumber += 1
	Round.winner = ""
	Round.radarOn = false
	Round.botBoos = 0
	radarWarned = false
	nextRadarAt = 0

	local hour = Events.hourIndex(Config, Clock.now())
	local eventDue = Events.lightsOutDue(Config, Clock.now(), lastLightsOutHour)
	if forceLightsOut or Round.lightsOutQueued or (Round.roundNumber > 1 and eventDue) then
		Round.lightsOut = true
		Round.lightsOutQueued = false
		lastLightsOutHour = hour
	else
		Round.lightsOut = false
	end

	assignRoles(humans)
	fillBots(map)
	spawnKeys(map)

	-- Lighting
	if Round.lightsOut then
		World.setLighting("dark")
		World.setRoomLights(map, false)
	elseif map.night then
		World.setLighting("night")
		World.setRoomLights(map, true)
	else
		World.setLighting("dusk")
		World.setRoomLights(map, true)
	end

	-- Place actors
	local spawns = map.propSpawns
	local propIdx = 0
	for _, a in Actors.list do
		if a.role == "prop" and not a.isBot and a.player then
			propIdx += 1
			local sp = spawns[(propIdx - 1) % #spawns + 1]
			teleportPlayer(a.player, sp + Vector3.new(0, 3, 0))
			-- Start disguised as a common object so players can hide immediately,
			-- and still encourage one-tap "Become Prop" to swap forms.
			local wish = a.nextKind
			a.nextKind = nil
			if wish and wish ~= a.kind then
				Actors.dress(a, wish, { roll = true })
			elseif a.kind == nil then
				Actors.dress(a, "Teapot", { roll = true })
			end
		elseif a.role == "hunter" then
			if Round.lightsOut then
				Actors.giveFlashlight(a)
			end
			if not a.isBot and a.player then
				teleportPlayer(a.player, World.hunterPen)
			end
		end
	end

	Album.begin(map)
	Round.phase = "Hide"
	Round.clock = Config.Round.ClockSeconds
	-- Somebody's very first round gets time to look around and read.
	local hideFor = Config.Round.HideSeconds
	for _, a in Actors.list do
		local p = if a.player then Data.get(a.player) else nil
		if p and p.rounds == 0 then
			hideFor = Config.Round.FirstHideSeconds
		end
	end
	Round.phaseEndsAt = rt() + hideFor
	Round.sync()

	Net.Notify:FireAllClients("phase", {
		phase = "Hide",
		mapName = map.name,
		lightsOut = Round.lightsOut,
		seconds = hideFor,
	})
	if Round.lightsOut then
		Net.Notify:FireAllClients("announce", {
			text = "Lights out! Double pay. Mind the lantern.",
			color = Color3.fromRGB(255, 195, 80),
		})
	end
end

-- The Collector never steps out right beside a player: he comes in through the room furthest from them.
local function doorFor(map: any): Vector3
	local best, chosen = 0, map.hunterSpawn
	for i = 0, #map.rooms do
		local at = if i == 0 then map.hunterSpawn else map.rooms[i].center + Vector3.new(0, 3, 0)
		local closest = math.huge
		for _, a in Actors.list do
			local pos = if a.player and a.role == "prop" then Actors.position(a) else nil
			if pos then
				closest = math.min(closest, (pos - at).Magnitude)
			end
		end
		if closest == math.huge then
			return map.hunterSpawn
		end
		if closest > best then
			best, chosen = closest, at
		end
	end
	return chosen
end

local function enterHunt()
	local map = Round.map
	if map == nil then
		return
	end
	Round.phase = "Hunt"
	Round.phaseEndsAt = rt() + Round.clock
	local door = doorFor(map)
	for _, a in Actors.list do
		if a.role == "hunter" then
			if a.isBot then
				Bots.placeHunter(a, door)
			elseif a.player then
				-- facing the middle of the room, not the wall he came through
				local mid = nil
				for _, room in map.rooms do
					local d = (room.center - door) * Vector3.new(1, 0, 1)
					if d.Magnitude > 4 and (mid == nil or d.Magnitude < mid.Magnitude) then
						mid = d
					end
				end
				teleportPlayer(a.player, door, if mid then math.atan2(-mid.X, -mid.Z) else 0)
			end
		end
	end
	Round.sync()
	Net.Notify:FireAllClients("phase", {
		phase = "Hunt",
		mapName = map.name,
		lightsOut = Round.lightsOut,
	})
end

function Round.finish(winner: string)
	if Round.phase == "Results" or Round.phase == "Lobby" then
		return
	end
	Round.phase = "Results"
	Round.winner = winner
	Round.phaseEndsAt = rt() + Config.Round.ResultsSeconds
	Round.radarOn = false
	for _, a in Actors.list do
		Round.cancelChannel(a)
	end

	local friends = Combat.friendsInRound()
	local turns = {}
	for _, id in Turns.ask(seats(Arrival.list()), hunterSlotCount()) do
		turns[id] = true
	end
	table.clear(pressed)
	Album.close()
	local summary: { any } = {}
	for _, a in Actors.list do
		if a.role == "none" then
			continue
		end
		local isProp = a.role == "prop"
		local won = (isProp and winner == "props" and a.state == "free") or (not isProp and winner == "hunter")
		local total = Rewards.payout(Config, {
			role = if isProp then "prop" else "hunter",
			won = won,
			keys = a.stats.keys,
			rescues = a.stats.rescues,
			catches = a.stats.catches,
			taunts = a.stats.taunts,
			lightsOut = Round.lightsOut,
			rareForm = a.stats.rareForm,
			friends = friends,
			rookie = a.rookie,
		})
		table.insert(summary, {
			name = a.name,
			role = a.role,
			won = won,
			coins = total.coins,
			xp = total.xp,
			keys = a.stats.keys,
			catches = a.stats.catches,
			rescues = a.stats.rescues,
		})
		if a.player then
			local remCoins = math.max(0, total.coins - a.stats.paidCoins)
			local remXp = math.max(0, total.xp - a.stats.paidXp)
			local p = Data.get(a.player)
			if p then
				p.rounds += 1
				if won and isProp then
					Profile.bumpWeekly(p, "survive", 1)
					Profile.bumpStat(p, "wins", 1)
				elseif won and not isProp then
					Profile.bumpStat(p, "hunterWins", 1)
				end
				Profile.bumpStat(p, "rounds", 1)
				if turns[tostring(a.player.UserId)] and a.role ~= "hunter" then
					asked[a.player] = true
				end
				Data.touch(a.player)
			end
			local story = Album.story(a, World.maps[Round.selectedMapId])
			Payout.give(
				a.player,
				remCoins,
				remXp,
				if not won then "Round complete" elseif a.role == "hunter" then "Every toy boxed" else "You all made it"
			)
			local after = Data.get(a.player)
			Net.Notify:FireClient(a.player, "results", {
				winner = winner,
				won = won,
				role = a.role,
				coins = total.coins,
				xp = total.xp,
				multiplier = total.multiplier,
				lightsOut = Round.lightsOut,
				rareForm = a.stats.rareForm,
				friends = friends,
				story = story,
				turn = asked[a.player] == true,
				level = after and Deps.Progression.fromXp(Config, after.xp),
				summary = summary,
			})
		end
	end
	Round.sync()
end

local function returnToLobby()
	clearBots()
	clearKeys()
	Combat.reset()
	Round.map = nil
	Round.phase = "Lobby"
	Round.lightsOut = false
	Round.radarOn = false
	Round.clock = Config.Round.ClockSeconds
	Round.phaseEndsAt = rt() + Config.Round.IntermissionSeconds
	World.setLighting("dusk")
	for _, a in Actors.list do
		if not a.isBot then
			Actors.setRole(a, "none")
			Actors.clearGear(a)
			if a.player then
				teleportPlayer(
					a.player,
					World.hubSpawn + Vector3.new(rng:NextNumber(-5, 5), 1, rng:NextNumber(-4, 4)),
					math.pi
				)
			end
		end
	end
	Round.sync()
	Net.Notify:FireAllClients("phase", { phase = "Lobby" })
end

-- "I'm in": picks the next shape (or the lantern) and starts as soon as everybody has pressed.
function Round.ready(player: Player, kind: any, hunter: boolean)
	if Round.phase ~= "Results" and Round.phase ~= "Lobby" then
		return
	end
	local a = Actors.forPlayer(player)
	if type(kind) == "string" and Album.hasShape(kind) then
		a.nextKind = kind
	end
	if hunter and asked[player] then
		saidYes[player] = true
	end
	pressed[player] = true
	Round.hurry()
end

function Round.hurry()
	local everyone = Arrival.list()
	local left = 0
	for _, pl in everyone do
		if not pressed[pl] then
			left += 1
		end
	end
	Net.RoundInfo:SetAttribute("ReadyLeft", left)
	if left == 0 and #everyone > 0 and (Round.phase == "Results" or Round.phase == "Lobby") then
		Round.phaseEndsAt = math.min(Round.phaseEndsAt, rt() + 1.2)
		Round.sync()
	end
end

function Round.left(player: Player)
	asked[player], saidYes[player], pressed[player], curtainRaised[player] = nil, nil, nil, nil
	task.defer(Round.hurry)
end

local function allPressed(): boolean
	for _, pl in Arrival.list() do
		if not pressed[pl] then
			return false
		end
	end
	return #Arrival.list() > 0
end

function Round.checkEnd()
	if Round.phase ~= "Hunt" then
		return
	end
	local freeProps = Actors.inRole("prop", true)
	if #freeProps == 0 then
		Round.finish("hunter")
	end
end

-- Player actions ------------------------------------------------------------

function Round.disguise(a: Actor, target: Instance?): boolean
	local now = rt()
	if now - a.lastDisguise < Config.Prop.DisguiseCooldown then
		return false
	end
	-- Allowed in lobby (hub disguise for instant H1 action!) or as a free prop.
	if a.role == "hunter" or a.state ~= "free" then
		return false
	end
	if target == nil or typeof(target) ~= "Instance" or not target:IsDescendantOf(Workspace) then
		return false
	end
	local cur: Instance? = target
	local model: Model? = nil
	while cur and cur ~= Workspace do
		if cur:IsA("Model") and cur:GetAttribute("Disguisable") then
			model = cur
			break
		end
		cur = cur.Parent
	end
	if model == nil then
		return false
	end
	local kind = (model :: Model):GetAttribute("Kind")
	if type(kind) ~= "string" then
		return false
	end
	local pos = Actors.position(a)
	if pos == nil then
		return false
	end
	local objPos = (model :: Model):GetPivot().Position
	if (objPos - pos).Magnitude > Config.Prop.DisguiseRange + 6 then
		return false
	end
	a.lastDisguise = now
	if a.channel then
		Round.cancelChannel(a)
	end
	Actors.dress(a, kind, { roll = true })
	Combat.fx("Morph", pos + Vector3.new(0, 2, 0), { kind = kind })
	return true
end

function Round.toggleLock(a: Actor, want: boolean?): boolean
	if a.role == "hunter" or a.state ~= "free" or a.kind == nil then
		return false
	end
	local target = if type(want) == "boolean" then want else not a.locked
	Actors.setLocked(a, target)
	local map, model = Round.map, a.model
	if target and map and model and a.player then
		local _, _, root = Actors.character(a)
		if root then
			local size = model:GetExtentsSize()
			local to = World.settle(map, root.Position, math.max(size.X, size.Z) / 2)
			if (to - root.Position).Magnitude > 0.05 then
				root.CFrame += to - root.Position
			end
		end
	end
	return true
end

function Round.taunt(a: Actor): boolean
	local now = rt()
	if now - a.lastRattle < 4 then
		return false
	end
	if a.state ~= "free" or a.role == "hunter" then
		return false
	end
	local pos = Actors.position(a)
	if pos == nil then
		return false
	end
	a.lastRattle = now
	Actors.makeNoise(a, 0.9)
	Combat.fx("Taunt", pos + Vector3.new(0, 3, 0), {})
	if Round.phase == "Hunt" and a.role == "prop" then
		a.stats.taunts += 1
		if a.player then
			local p = Data.get(a.player)
			if p then
				Profile.bumpWeekly(p, "taunt", 1)
				Profile.bumpStat(p, "taunts", 1)
			end
			if a.stats.taunts <= Config.Prop.TauntMaxPerRound then
				Ctx.Payout.give(a.player, Config.Prop.TauntCoins, 5, "Cheeky taunt!")
				a.stats.paidCoins += Config.Prop.TauntCoins
				a.stats.paidXp += 5
			end
		end
	end
	return true
end

-- Boxed prop rattle: shakes a random real object in the map to mislead hunters.
function Round.rattle(a: Actor): boolean
	if a.role ~= "prop" or a.state ~= "boxed" or Round.map == nil then
		return false
	end
	local now = rt()
	if now - a.lastRattle < Config.Round.RattleCooldown then
		return false
	end
	local objects = Round.map.objects
	if #objects == 0 then
		return false
	end
	a.lastRattle = now
	local obj = objects[rng:NextInteger(1, #objects)]
	local p = obj:GetPivot().Position
	Combat.fx("RattleObj", p + Vector3.new(0, 2, 0), {})
	if a.player then
		Payout.toast(a.player, "He heard that rattle", Color3.fromRGB(255, 220, 120))
	end
	return true
end

function Round.interact(a: Actor): boolean
	if Round.phase ~= "Hunt" or a.role ~= "prop" then
		return false
	end
	if a.state == "boxed" then
		return Round.rattle(a)
	end
	if a.channel then
		Round.cancelChannel(a)
		return true
	end
	local pos = Actors.position(a)
	local map = Round.map
	if pos == nil or map == nil then
		return false
	end
	-- Try Toy Box rescue first if near and someone is boxed.
	local boxed = false
	for _, o in Actors.list do
		if o.role == "prop" and o.state == "boxed" then
			boxed = true
			break
		end
	end
	if
		boxed
		and (Vector3.new(map.toyBox.X, 0, map.toyBox.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			<= Config.Round.RescueRadius + 3
	then
		return Round.startChannel(a, "rescue", nil)
	end
	local k = Round.findNearestKey(pos, Config.Round.KeyRadius + 2)
	if k then
		return Round.startChannel(a, "key", k)
	end
	return false
end

function Round.triggerRadarNow()
	if Round.phase ~= "Hunt" then
		return
	end
	Round.clock = math.min(Round.clock, Config.Round.RadarWindowSeconds)
	Round.radarOn = true
	radarWarned = true
	nextRadarAt = rt()
	Round.sync()
end

-- Per-frame tick ------------------------------------------------------------

local function stepRadar(now: number)
	if not Round.radarOn and Round.clock <= Config.Round.RadarWindowSeconds then
		if not radarWarned then
			radarWarned = true
			Net.Notify:FireAllClients("radarWarn", { seconds = 1 })
			nextRadarAt = now + 1
		elseif now >= nextRadarAt then
			Round.radarOn = true
			Round.sync()
			Net.Notify:FireAllClients("announce", {
				text = "Last minute! He can hear your heart.",
				color = Color3.fromRGB(255, 95, 95),
			})
		end
	end
	if Round.radarOn and now >= nextRadarAt then
		nextRadarAt = now + Config.Round.RadarIntervalSeconds
		local pings: { Vector3 } = {}
		local jitter = Config.Round.RadarJitter
		for _, a in Actors.list do
			if a.role == "prop" and a.state == "free" then
				local p = Actors.position(a)
				if p then
					table.insert(
						pings,
						p + Vector3.new(rng:NextNumber(-jitter, jitter), 2, rng:NextNumber(-jitter, jitter))
					)
				end
			end
		end
		for _, h in Actors.list do
			if h.role == "hunter" and h.player then
				Net.Fx:FireClient(h.player, "RadarPing", { pings = pings })
			end
		end
		Net.Notify:FireAllClients("radarPulse", {})
	end
end

local function hunterNear(pos: Vector3): (Actor?, number)
	local best, who = math.huge, nil :: Actor?
	for _, h in Actors.list do
		local hp = if h.role == "hunter" then Actors.position(h) else nil
		if hp and (hp - pos).Magnitude < best then
			best, who = (hp - pos).Magnitude, h
		end
	end
	return who, best
end

-- He gave up on this toy: his back is turned and the toy may jump out.
function Round.openBoo(a: Actor, now: number)
	local pos = Actors.position(a)
	local h = if pos then hunterNear(pos) else nil
	if not pos or not h or Round.phase ~= "Hunt" then
		return
	end
	Bots.turnAway(h, pos, Config.Boo.Turned)
	a.booUntil = now + Config.Boo.Window
	-- the danger is past: so is the itch
	a.tickle.level = 0
	a.info:SetAttribute("Tickle", 0)
	a.info:SetAttribute("BooUntil", a.booUntil)
end

-- The scare itself, for a player's toy or a bot's.
function Round.scare(a: Actor, h: Actor)
	local pos, hp = Actors.position(a), Actors.position(h)
	if not pos or not hp then
		return
	end
	a.boos += 1
	Album.booed(a, pos, hp)
	a.booUntil = 0
	a.info:SetAttribute("BooUntil", 0)
	Actors.setLocked(a, false)
	a.exposedUntil = rt() + Config.Boo.Dash
	Actors.sync(a)
	-- he spins round in the air and now knows exactly which toy you are
	if h.isBot and h.model then
		local look = Vector3.new(pos.X, hp.Y, pos.Z)
		if (look - hp).Magnitude > 0.5 then
			local at = h.model:GetPivot().Position
			h.model:PivotTo(CFrame.lookAt(at, Vector3.new(look.X, at.Y, look.Z)))
		end
	end
	Combat.fx("Boo", pos, { id = a.id, him = hp, cut = if a.player then Config.Boo.ClockCut else 0 })
	Combat.stun(h, Boo.dizzy(Config, h.player ~= nil), true)
	Actors.makeNoise(a, 1)
	Bots.forget(a)
end

function Round.boo(a: Actor)
	local pos = Actors.position(a)
	if Round.phase ~= "Hunt" or a.role ~= "prop" or a.state ~= "free" or not pos then
		return
	end
	local h, d = hunterNear(pos)
	if not h or not Boo.allowed(Config, rt(), a.booUntil, d) then
		return
	end
	Round.scare(a, h)
	if a.player then
		local choice = Boo.passChoice(Config, "boo", a.closeCalls)
		Payout.give(a.player, choice.coins, choice.xp, "Boo!")
		for _, player in Players:GetPlayers() do
			if player ~= a.player then
				Net.Notify:FireClient(player, "feed", { text = a.name .. " made the Collector jump" })
			end
		end
	end
	Round.clock = math.max(1, Round.clock - Config.Boo.ClockCut)
	Round.sync()
end

-- Second pass choice: slyly shift out of lock with a brief speed burst while the Collector's back is turned.
function Round.shift(a: Actor)
	local pos = Actors.position(a)
	if Round.phase ~= "Hunt" or a.role ~= "prop" or a.state ~= "free" or not pos then
		return
	end
	local h, d = hunterNear(pos)
	if not h or not Boo.allowed(Config, rt(), a.booUntil, d) then
		return
	end
	a.booUntil = 0
	a.info:SetAttribute("BooUntil", 0)
	Actors.setLocked(a, false)
	local choice = Boo.passChoice(Config, "shift", a.closeCalls)
	local char = a.player and a.player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and choice.speedBoost > 1 then
		local baseSpeed = hum.WalkSpeed
		hum.WalkSpeed = baseSpeed * choice.speedBoost
		task.delay(2.2, function()
			if hum.Parent and math.abs(hum.WalkSpeed - baseSpeed * choice.speedBoost) < 1 then
				hum.WalkSpeed = baseSpeed
			end
		end)
	end
	if a.player then
		Payout.give(a.player, choice.coins, choice.xp, "Sly shift!")
		Payout.toast(a.player, "Sly shift! Move to a bolder shelf", Color3.fromRGB(140, 235, 195))
	end
end

-- The Collector's dust: hold still beside him and your nose starts to itch.
local function stepTickle(now: number, dt: number)
	for _, a in Actors.list do
		if a.isBot or a.role ~= "prop" then
			continue
		end
		local pos = if a.state == "free" then Actors.position(a) else nil
		local near, sniffing = math.huge, false
		if pos then
			for _, h in Actors.list do
				local hp = if h.role == "hunter" and now >= h.stunUntil then Actors.position(h) else nil
				if hp then
					local d = (Vector3.new(hp.X, 0, hp.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
					if d < near then
						near = d
						sniffing = h.sniffUntil > now
					end
				end
			end
		end
		local was = a.tickle.level
		local cap = if a.rookie and a.closeCalls == 0 then Config.Tickle.FirstCap else nil
		if Tickle.step(Config, a.tickle, dt, near, sniffing, a.rookie, cap) and pos then
			a.lastSneeze = now
			Actors.makeNoise(a, 1)
			Bots.forget(a)
			Combat.fx("Sneeze", pos + Vector3.new(0, 3, 0), { id = a.id })
		end
		-- He leaned in, sniffed and left without a clue: that is worth something.
		if sniffing and near < Config.Tickle.Reach then
			a.sniffedAt = now
		elseif a.sniffedAt > 0 and now - a.sniffedAt > 0.6 then
			local clean = now - a.lastSneeze > 6 and a.state == "free" and near > 5
			a.sniffedAt = 0
			if clean and a.player and a.closeCalls < Config.Rewards.CloseCallMax then
				a.closeCalls += 1
				Payout.give(a.player, Config.Rewards.CloseCallCoins, Config.Rewards.CloseCallXp, "Close call!")
				Net.Fx:FireClient(a.player, "CloseCall", { pos = pos })
				Round.openBoo(a, now)
			end
		end
		if was ~= a.tickle.level then
			a.info:SetAttribute("Tickle", math.floor(a.tickle.level * 50 + 0.5) / 50)
		end
	end
end

function Round.pinch(a: Actor)
	if Round.phase == "Hunt" and a.role == "prop" and a.state == "free" then
		if Tickle.pinch(Config, a.tickle, rt()) then
			a.info:SetAttribute("Tickle", math.floor(a.tickle.level * 50 + 0.5) / 50)
		end
	end
end

function Round.step(dt: number)
	local now = rt()
	updateFeaturedPedestal()

	if Round.phase == "Lobby" then
		-- Hide clock waits until at least one arrived human has lowered the title curtains.
		if Boo.canStartHide(#Arrival.list(), readyHumanCount()) then
			if Round.phaseEndsAt == 0 then
				Round.phaseEndsAt = now + Config.Round.IntermissionSeconds
			elseif now >= Round.phaseEndsAt then
				Round.start(false)
			end
		else
			Round.phaseEndsAt = 0
		end
	elseif Round.phase == "Hide" then
		Round.clock -= dt
		if now >= Round.phaseEndsAt then
			enterHunt()
		end
	elseif Round.phase == "Hunt" then
		Round.clock -= dt
		if Round.clock <= 0 then
			Round.finish("props")
			return
		end
		-- Check channels
		for _, a in Actors.list do
			local ch = a.channel
			if ch then
				if a.state ~= "free" or a.role ~= "prop" then
					Round.cancelChannel(a)
				elseif now >= ch.endsAt then
					local kind = ch.kind
					local target = ch.target
					Round.cancelChannel(a)
					if kind == "key" and target then
						finishKey(a, target :: any)
					elseif kind == "rescue" then
						Combat.rescue(a)
					end
				end
			end
		end
		stepRadar(now)
		stepTickle(now, dt)
		Album.step(now)
	elseif Round.phase == "Results" then
		if now >= Round.phaseEndsAt then
			local go = allPressed()
			returnToLobby()
			if go then
				Round.start(false)
			end
		end
	end

	if now - lastSyncAt >= 0.4 then
		lastSyncAt = now
		Round.sync()
	end
end

return Round
