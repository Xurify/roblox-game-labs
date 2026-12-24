--!strict
-- The garage: one hall, a bay for everybody. Your Mecha stands in yours with an empty seat, and you walk
-- about in it as yourself. Climbing in starts a climb, and every climb ends back here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cab = require(ReplicatedStorage.Shared.Sim.Cab)
local Graft = require(ReplicatedStorage.Shared.Sim.Graft)
local Rules = require(ReplicatedStorage.Shared.Sim.Climb)

local Climb = require(script.Parent.Climb)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Mechs = require(script.Parent.Mechs)
local Net = require(script.Parent.Net)
local Session = require(script.Parent.Session)
local Tallest = require(script.Parent.Tallest)
local World = require(script.Parent.World)

local Hangar = {}

-- You on foot are as large as you are in the seat, so the machine keeps its size when you climb in.
local SIZE = Cab.inside(Rules.cell(Rules.height(Rules.startWorn())) / 2)

-- Machines without an owner in the bays nobody uses: what a few good climbs look like.
local PARKED: { [number]: { kit: string, worn: { [string]: number } } } = {
	[3] = { kit = "Longshot", worn = { armL = 1, shoulderR = 2 } },
	[4] = { kit = "Bulwark", worn = { armL = 2, shoulderR = 3, shoulderL = 1, back = 4 } },
	[6] = { kit = "Stormcoil", worn = { armL = 3 } },
}
local REACH = 70 -- studs from a parked machine to the body that climbs in, with room for a slow connection
local parked: { [number]: Mechs.Mech } = {}

local function sign(bay: number, who: string, best: number)
	local pad = World.BayParts[bay]
	if pad then
		pad:SetAttribute("Who", who)
		pad:SetAttribute("Best", best)
	end
end

local function wornOf(rungs: { [string]: number }): Graft.Worn
	local worn = Rules.startWorn()
	for socket, rung in rungs do
		worn[socket] = Rules.foe(rung, 0, 0.5).part
	end
	return worn
end

local function park(bay: number)
	local row = PARKED[bay]
	if row == nil or parked[bay] then
		return
	end
	local worn = wornOf(row.worn)
	local m = Mechs.spawn({
		blocks = Graft.blocks(worn, ""),
		name = row.kit,
		pilot = "",
		team = 0,
		zone = "bay",
		owner = nil,
		isBot = true,
		cf = World.Bays[bay],
		fit = Climb.fitFor(worn),
		now = Clock.now(),
	})
	if m then
		m.model:SetAttribute("Empty", true)
		m.model:SetAttribute("Parked", bay) -- anybody may climb in and take it to the test area
		parked[bay] = m
	end
end

local function dropBody(player: Player)
	local char = player.Character
	player.Character = nil
	if char then
		char:Destroy()
	end
end

local function inBay(player: Player): boolean
	local st = Session.get(player)
	return st ~= nil and st.mode == "bay" and player.Parent == Players
end

local function body(player: Player, spot: CFrame)
	local ok = pcall(function()
		player:LoadCharacterAsync()
	end)
	local char = player.Character
	if not (ok and char) then
		return
	end
	if not inBay(player) then
		dropBody(player)
		return
	end
	char:ScaleTo(SIZE)
	char:PivotTo(spot * CFrame.new(0, 3.4 * SIZE, 0))
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 15
		hum.UseJumpPower = false
		hum.JumpHeight = 5
		hum.Died:Once(function()
			task.wait(1)
			if inBay(player) then
				body(player, spot)
			end
		end)
	end
end

local function sync(player: Player)
	local prof = Data.get(player)
	if prof then
		Net.sync(player, "bay", { shelf = prof.climb.shelf, best = prof.climb.best, runs = prof.climb.runs })
	end
end

function Hangar.enter(player: Player)
	local st, prof = Session.get(player), Data.get(player)
	if st == nil or prof == nil then
		return
	end
	Session.despawn(st)
	st.mode, st.matchId, st.raidId = "bay", nil, nil
	local bay = (st.bay - 1) % #World.Bays + 1
	local stray = parked[bay]
	if stray then
		parked[bay] = nil
		Mechs.remove(stray)
	end
	local worn = Climb.outfit(player)
	local m = Mechs.spawn({
		blocks = Graft.blocks(worn, ""),
		name = "Climber",
		pilot = player.DisplayName,
		team = 0,
		zone = "bay",
		owner = player,
		isBot = false,
		cf = World.Bays[bay],
		fit = Climb.fitFor(worn),
		now = Clock.now(),
	})
	if m then
		m.model:SetAttribute("Empty", true)
	end
	st.mech = m
	sign(bay, player.DisplayName, prof.climb.best)
	Tallest.note(player)
	Session.sendMode(st, { at = World.HangarCenter, bay = bay })
	sync(player)
	task.spawn(body, player, World.BaySpots[bay])
end

-- Roblox's own controls, for as long as you are on foot. Your screen asks once your body has arrived there.
local function onFoot(player: Player, yes: boolean)
	player.DevComputerMovementMode = if yes
		then Enum.DevComputerMovementMode.UserChoice
		else Enum.DevComputerMovementMode.Scriptable
	player.DevTouchMovementMode = if yes
		then Enum.DevTouchMovementMode.UserChoice
		else Enum.DevTouchMovementMode.Scriptable
end

function Hangar.leave(player: Player)
	local st = Session.get(player)
	if st == nil or st.mode ~= "bay" then
		return
	end
	Session.despawn(st)
	onFoot(player, false)
	dropBody(player)
	st.mode = "none"
end

function Hangar.walk(player: Player)
	if inBay(player) and player.Character then
		onFoot(player, true)
	end
end

-- Another part off your wall: it is on the Mecha at once.
function Hangar.wear(player: Player, index: number)
	local st, prof = Session.get(player), Data.get(player)
	local m = if st then st.mech else nil
	if st == nil or prof == nil or m == nil or st.mode ~= "bay" then
		return
	end
	local part = table.remove(prof.climb.shelf, index)
	if part then
		table.insert(prof.climb.shelf, 1, part)
		Data.markDirty(player)
		local worn = Climb.outfit(player)
		Mechs.regraft(m, Graft.blocks(worn, ""), Climb.fitFor(worn), true, Clock.now())
		sync(player)
	end
end

-- You climbed into a parked machine: what it is made of, for the test area. A fresh one stands there a moment later.
function Hangar.borrow(player: Player, bay: number): (string?, Graft.Worn?, { number }?)
	local row, m = PARKED[bay], parked[bay]
	local char = player.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if row == nil or m == nil or not inBay(player) then
		return nil, nil, nil
	end
	if root and root:IsA("BasePart") and (root.Position - World.Bays[bay].Position).Magnitude > REACH then
		return nil, nil, nil
	end
	parked[bay] = nil
	Mechs.remove(m)
	task.delay(2, function()
		for _, p in Players:GetPlayers() do
			local st = Session.get(p)
			if st and st.mode == "bay" and (st.bay - 1) % #World.Bays + 1 == bay then
				return
			end
		end
		park(bay)
	end)
	local rungs = {}
	for _, rung in row.worn do
		table.insert(rungs, rung)
	end
	return row.kit, wornOf(row.worn), rungs
end

-- The bay stays yours until you leave the game; then somebody's old machine stands there again.
function Hangar.forget(bay: number)
	sign(bay, "", 0)
	park(bay)
end

function Hangar.init()
	for bay in PARKED do
		park(bay)
	end
end

return Hangar
