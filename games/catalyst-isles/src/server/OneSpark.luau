--!strict
-- One Spark, server side: hands out the rows of courtyards, plays every throw with the shared rules and
-- keeps the farthest court. The client only says which urn and which flask.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ReactionData = require(ReplicatedStorage.Shared.Sim.ReactionData)
local Spark = require(ReplicatedStorage.Shared.Sim.Spark)
local Clock = require(script.Parent.Clock)
local Combat = require(script.Parent.Combat)
local Economy = require(script.Parent.Economy)
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)

local OneSpark = {}
OneSpark.Door = Vector3.new(Spark.Origin.x, 4, Spark.Origin.z + 18)

local RULES = ReactionData.Reactions :: any
local COOLDOWN = 1
local NEWS = 10 -- a new best is told to the server from this court on
local WATCH = 90 -- studs from the middle of the court: near enough to see it
local rng = Random.new()
local newest: Spark.Row? = nil
local runs: { [Player]: Spark.Run } = setmetatable({}, { __mode = "k" }) :: any
local lastThrow: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local invited: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function saveOf(p: any): Spark.Save
	local save = Spark.load(p.spark)
	p.spark = save :: any
	return save
end

-- Other clients read this to show a friend's court.
local function show(player: Player, run: Spark.Run)
	player:SetAttribute("SparkRun", if run.over then nil else `{run.seed}:{run.court}`)
end

local function start(player: Player, save: Spark.Save): Spark.Run
	local before = runs[player]
	local row = Spark.nextRow(newest, if before then before.row else nil, function()
		return rng:NextInteger(1, 2147483000)
	end)
	newest = row
	local run = Spark.start(row, save)
	runs[player] = run
	show(player, run)
	return run
end

-- What the client needs to draw the court. The first one stands ready before anybody walks in.
function OneSpark.view(player: Player): { [string]: any }?
	local p = PlayerData.get(player)
	if not p then
		return nil
	end
	local save = saveOf(p)
	local run = runs[player] or start(player, save)
	return {
		seed = run.seed,
		court = run.court,
		over = run.over,
		runs = save.runs,
		top = save.top,
	}
end

-- One quiet pointer per visit, once a new player has banked and knows how reactions work.
function OneSpark.invite(player: Player)
	local p = PlayerData.get(player)
	if p and not invited[player] and saveOf(p).runs == 0 and p.kills >= 3 then
		invited[player] = true
		Net.coach(player, "One Spark: one throw, break the urns", 30, nil, Vector3.new(-60, 0, -84))
	end
end

-- Walking in, or pressing Again. A run that is still going is kept.
function OneSpark.enter(player: Player)
	local p = PlayerData.get(player)
	if not p then
		return
	end
	local run = runs[player]
	-- Standing on the first court without a throw: join the row the others are on now.
	local idle = run ~= nil and run.court == 1 and newest ~= nil and newest.id > run.row
	if not run or run.over or idle then
		run = start(player, saveOf(p))
	end
	Net.Notify:FireClient(player, { kind = "spark_run", text = "", spark = OneSpark.view(player) })
	Economy.mark(player)
end

function OneSpark.throw(player: Player, c: Combat.Combatant, args: { [string]: any }, now: number)
	local p, run = PlayerData.get(player), runs[player]
	local at = Combat.pos(c)
	if not p or not run or run.over or c.matchId or not at or not Spark.inside(at.X, at.Z, 4) then
		return
	end
	if now - (lastThrow[player] or 0) < COOLDOWN then
		return
	end
	local urn, element = tonumber(args.urn), Spark.Openers[tonumber(args.slot) or 0]
	if not urn or urn % 1 ~= 0 or urn < 1 or urn > Spark.Urns or not element or args.court ~= run.court then
		return
	end
	lastThrow[player] = now
	local save = saveOf(p)
	local court = Spark.court(RULES, run.seed, run.court)
	local chain = Spark.play(RULES, court.urns, urn, element)
	local verdict = Spark.record(save, run, court, chain.count)
	local paid = 0
	if verdict.reached then
		local R = Config.Rewards
		paid = Spark.pay(save, Clock.now(), R.SparkCourtShards, R.SparkHourShards)
		p.shards += paid
	end
	show(player, run)
	Net.Notify:FireClient(player, {
		kind = "spark",
		text = "",
		seed = court.seed,
		court = court.n,
		urn = urn,
		element = element,
		reached = verdict.reached,
		newBest = verdict.newBest,
		paid = paid,
		spark = OneSpark.view(player),
	})
	-- Whoever stands near enough sees the same throw.
	for _, other in Players:GetPlayers() do
		local oc = Combat.byPlayer[other]
		local there = if other ~= player and oc then Combat.pos(oc) else nil
		if there and (there - Vector3.new(Spark.Origin.x, there.Y, Spark.Origin.z)).Magnitude < WATCH then
			Net.Notify:FireClient(other, {
				kind = "spark_watch",
				text = "",
				from = player.UserId,
				seed = court.seed,
				court = court.n,
				urn = urn,
				element = element,
			})
		end
	end
	Economy.mark(player)
	if verdict.newBest and run.court >= NEWS then
		-- After the chain has played out on the thrower's screen.
		task.delay(chain.breaks[#chain.breaks].depth * 0.42 + 2, function()
			if player.Parent then
				Net.announce(`{player.DisplayName} reached court {run.court} in One Spark`, nil, player)
			end
		end)
	end
end

-- Tester: on to a later court of the same run.
function OneSpark.skip(player: Player, courts: number)
	OneSpark.enter(player)
	local run = runs[player]
	if run then
		run.court += courts
		show(player, run)
		Net.Notify:FireClient(player, { kind = "spark_run", text = "", spark = OneSpark.view(player) })
	end
end

return OneSpark
