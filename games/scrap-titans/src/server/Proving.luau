--!strict
-- The test area: your own Mecha, every part in the game for free, targets that stand up again, and nothing
-- to win or lose. Friends share it. On your screen it is the same Mecha, camera and cockpit as in a climb.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Graft = require(ReplicatedStorage.Shared.Sim.Graft)
local Rules = require(ReplicatedStorage.Shared.Sim.Climb)

local Climb = require(script.Parent.Climb)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Mechs = require(script.Parent.Mechs)
local Net = require(script.Parent.Net)
local Session = require(script.Parent.Session)
local World = require(script.Parent.World)

local Proving = {}
Proving.Zone = "test"

type Guest = { ride: Graft.Worn?, on: { [number]: boolean }, dealt: { { number } }, sent: number }
type Target = { rung: number, at: CFrame, walks: number, mech: Mechs.Mech?, back: number }

local guests: { [Player]: Guest } = {}
local RISE = 2.5 -- seconds until a wrecked target stands again
local WINDOW = 3 -- seconds the damage meter looks back
local base = CFrame.new(World.ProvingCenter)
-- From easy to far: one of every size up to the fourth foe, and two that walk.
local targets: { Target } = {
	{ rung = 1, at = base * CFrame.new(-26, 0, -14), walks = 0, back = 0 },
	{ rung = 2, at = base * CFrame.new(26, 0, -34), walks = 0, back = 0 },
	{ rung = 4, at = base * CFrame.new(0, 0, -78), walks = 0, back = 0 },
	{ rung = 1, at = base * CFrame.new(0, 0, -44), walks = 26, back = 0 },
	{ rung = 3, at = base * CFrame.new(-10, 0, -104), walks = 44, back = 0 },
}

local function raise(t: Target, now: number)
	local f = Rules.foe(t.rung, 0, 0.5)
	local worn: Graft.Worn = { armR = f.part, armL = f.side }
	local m = Mechs.spawn({
		blocks = Graft.blocks(worn, f.paint),
		name = f.name,
		pilot = "TARGET",
		team = 2,
		zone = Proving.Zone,
		owner = nil,
		isBot = true,
		isDummy = t.walks == 0,
		cf = t.at * CFrame.Angles(0, math.pi, 0),
		fit = {
			cell = Rules.cell(f.height),
			speed = 9,
			hull = f.hull,
			limb = { armR = f.limb, armL = f.limb },
			worn = worn,
		},
		now = now,
	})
	t.mech = m
end

-- The parts that are switched on, on top of the arm you always have.
-- They are as large as the foes would drop them to you now.
local function outfit(g: Guest, clears: number): Graft.Worn
	if g.ride then
		return g.ride
	end
	local worn = Rules.startWorn()
	for rung = 1, Rules.Rungs do
		if g.on[rung] then
			worn = (Graft.bolt(worn, Rules.foe(rung, clears, 0.5).part))
		end
	end
	return worn
end

local function sum(g: Guest, now: number): number
	local total = 0
	for i = #g.dealt, 1, -1 do
		if now - g.dealt[i][1] > WINDOW then
			table.remove(g.dealt, i)
		else
			total += g.dealt[i][2]
		end
	end
	return total / WINDOW
end

local function tell(player: Player, g: Guest, height: number, now: number)
	local on: { boolean } = {}
	for i = 1, Rules.Rungs do
		on[i] = g.on[i] == true
	end
	Net.sync(player, "proving", { on = on, height = height, dps = sum(g, now) })
end

-- `kit`, `ride` and `rungs`: a parked machine from the garage, to try as it stands. Without them it is your own.
function Proving.enter(player: Player, kit: string?, ride: Graft.Worn?, rungs: { number }?)
	local st, prof = Session.get(player), Data.get(player)
	if st == nil or prof == nil then
		return
	end
	local now = Clock.now()
	Session.despawn(st)
	local g: Guest = { ride = ride, on = {}, dealt = {}, sent = 0 }
	for _, rung in rungs or {} do
		g.on[rung] = true
	end
	guests[player] = g
	st.mode, st.matchId, st.raidId = "test", nil, nil
	local worn = outfit(g, prof.climb.clears)
	local m = Mechs.spawn({
		blocks = Graft.blocks(worn, ""),
		name = kit or "Climber",
		pilot = player.DisplayName,
		team = 1,
		zone = Proving.Zone,
		owner = player,
		isBot = false,
		cf = base * CFrame.new(((st.bay - 1) % 8 - 3.5) * 14, 0.2, 58),
		fit = Climb.fitFor(worn),
		now = now,
	})
	st.mech = m
	-- The client shows it like a climb without a foe.
	Session.sendMode(st, { mode = "climb", test = true, at = World.ProvingCenter })
	Net.sync(player, "climb", {
		event = "start",
		test = true,
		rung = 0,
		height = Rules.height(worn),
		best = prof.climb.best,
		view = prof.climb.view,
		told = prof.climb.told,
	})
	tell(player, g, Rules.height(worn), now)
end

function Proving.leave(player: Player)
	guests[player] = nil
end

-- `rung` 1 to 5 switches that part on or off, 0 takes everything off, 6 puts everything on.
function Proving.fit(player: Player, rung: number)
	local g, st = guests[player], Session.get(player)
	local m = if st then st.mech else nil
	if g == nil or m == nil or not m.alive or rung < 0 or rung > Rules.Rungs + 1 then
		return
	end
	g.ride = nil
	if rung == 0 or rung > Rules.Rungs then
		for i = 1, Rules.Rungs do
			g.on[i] = rung > 0
		end
	else
		g.on[rung] = not g.on[rung]
	end
	local prof = Data.get(player)
	local worn, now = outfit(g, if prof then prof.climb.clears else 0), Clock.now()
	Mechs.regraft(m, Graft.blocks(worn, ""), Climb.fitFor(worn), true, now)
	table.clear(g.dealt)
	tell(player, g, Rules.height(worn), now)
end

function Proving.onHit(attacker: Mechs.Mech?, victim: Mechs.Mech, amount: number)
	local g = if attacker and attacker.owner then guests[attacker.owner] else nil
	if g and victim.zone == Proving.Zone then
		table.insert(g.dealt, { Clock.now(), amount })
	end
end

function Proving.step(now: number)
	if next(guests) == nil then
		-- Nobody here: nothing stands, walks or costs anything.
		for _, t in targets do
			if t.mech then
				if t.mech.alive then
					Mechs.remove(t.mech)
				end
				t.mech = nil
				Mechs.sweep(Proving.Zone)
			end
		end
		return
	end
	for i, t in targets do
		local m = t.mech
		if m and not m.alive then
			t.mech, t.back = nil, now + RISE
		elseif m == nil and now >= t.back then
			Mechs.sweep(Proving.Zone)
			raise(t, now)
		elseif m and t.walks > 0 then
			local goal = math.sin(now * 0.22 + i) * t.walks
			local gap = base:PointToObjectSpace(m.root.Position).X - (t.at.Position - base.Position).X
			local ahead = m.root.Position + Vector3.zAxis * 60
			-- it faces you, so its own right is your left
			Mechs.setInput(m, math.clamp((gap - goal) * 0.2, -1, 1), 0, ahead, false, false)
		end
	end
	for player, g in guests do
		if now - g.sent > 0.3 then
			g.sent = now
			Net.sync(player, "proving", { dps = sum(g, now) })
		end
	end
end

return Proving
