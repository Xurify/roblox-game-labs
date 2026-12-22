--!strict
-- One Spark, server side: counts the three tries of the day, plays the throw with the shared rules and
-- keeps the result in the profile. The client only says which urn and which flask.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local COOLDOWN = 1.5
local lastThrow: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local invited: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

-- What the client needs to draw the court: the day, the tries used and yesterday, if they were there.
function OneSpark.view(player: Player): { [string]: any }?
	local p = PlayerData.get(player)
	if not p then
		return nil
	end
	local save = Spark.today(p.spark, Spark.day(Clock.now()))
	p.spark = save :: any
	return {
		day = save.day,
		tries = save.tries,
		best = save.best,
		yesterday = Spark.yesterday(save),
		courts = save.courts,
	}
end

-- One quiet pointer per visit, once a new player has banked and knows how reactions work.
function OneSpark.invite(player: Player)
	local p = PlayerData.get(player)
	if p and not invited[player] and p.spark.courts == 0 and p.kills >= 3 then
		invited[player] = true
		Net.coach(player, "One Spark is open: one throw, twelve urns", 30, nil, Vector3.new(-60, 0, -84))
	end
end

function OneSpark.throw(player: Player, c: Combat.Combatant, args: { [string]: any }, now: number)
	local p = PlayerData.get(player)
	local at = Combat.pos(c)
	if not p or c.matchId or not at or not Spark.inside(at.X, at.Z, 4) then
		return
	end
	if now - (lastThrow[player] or 0) < COOLDOWN then
		return
	end
	local urn, element = tonumber(args.urn), Spark.Openers[tonumber(args.slot) or 0]
	if not urn or urn % 1 ~= 0 or urn < 1 or urn > Spark.Urns or not element then
		return
	end
	lastThrow[player] = now
	local save = Spark.today(p.spark, Spark.day(Clock.now()))
	p.spark = save :: any
	local court = Spark.court(RULES, save.day)
	local run = Spark.play(RULES, court.urns, urn, element)
	local verdict = Spark.record(save, court, run.count)
	Net.Notify:FireClient(player, {
		kind = "spark",
		text = "",
		day = save.day,
		urn = urn,
		element = element,
		count = run.count,
		counted = verdict.counted,
		triesLeft = verdict.triesLeft,
		newBest = verdict.newBest,
		solved = verdict.solved,
		best = save.best,
		tries = save.tries,
	})
	Economy.mark(player)
	if verdict.solved then
		-- After the chain has played out on the thrower's screen.
		task.delay(run.breaks[#run.breaks].depth * 0.42 + 2, function()
			if player.Parent then
				Net.announce(`{player.DisplayName} found the best spark of the day: {run.count} urns`, nil, player)
			end
		end)
	end
end

return OneSpark
