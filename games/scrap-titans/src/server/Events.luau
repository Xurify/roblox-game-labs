--!strict
-- Hourly world events (Scrapstorm, Colossus Rampage), weekly surge and live hub board.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Calendar = require(ReplicatedStorage.Shared.Sim.Calendar)
local Clock = require(script.Parent.Clock)
local Net = require(script.Parent.Net)
local World = require(script.Parent.World)

export type WorldSnapshot = {
	storm: boolean,
	stormLeft: number,
	rampage: boolean,
	rampageLeft: number,
	week: number,
	weeklyTitle: string,
	weeklyFeatured: string,
	nextWeekIn: number,
	merchantSlot: number,
	merchantLeft: number,
	clockOffset: number,
}

local Events = {}

local stormForcedUntil = 0
local rampageForcedUntil = 0
local lastStorm = false
local lastRampage = false
local nextBoardAt = 0

function Events.isStorm(now: number): (boolean, number)
	return Calendar.storm(Config.Events, now, stormForcedUntil)
end

function Events.isRampage(now: number): (boolean, number)
	return Calendar.rampage(Config.Events, now, rampageForcedUntil)
end

function Events.forceStorm(seconds: number)
	local now = Clock.now()
	stormForcedUntil = now + math.max(30, seconds)
	if not lastStorm then
		lastStorm = true
		World.setStorm(true)
		Net.broadcast("big", "SCRAPSTORM ACTIVE! 2x Scrap & 2x Mutation Drops for " .. Calendar.fmt(seconds))
	end
end

function Events.forceRampage(seconds: number)
	local now = Clock.now()
	rampageForcedUntil = now + math.max(30, seconds)
	if not lastRampage then
		lastRampage = true
		World.setRampage(true)
		Net.broadcast("big", "COLOSSUS RAMPAGE ACTIVE! 1.5x Raid Rewards for " .. Calendar.fmt(seconds))
	end
end

function Events.clearForced()
	stormForcedUntil = 0
	rampageForcedUntil = 0
	local now = Clock.now()
	local storm = Calendar.storm(Config.Events, now, 0)
	local rampage = Calendar.rampage(Config.Events, now, 0)
	if storm ~= lastStorm then
		lastStorm = storm
		World.setStorm(storm)
	end
	if rampage ~= lastRampage then
		lastRampage = rampage
		World.setRampage(rampage)
	end
end

function Events.snapshot(now: number): WorldSnapshot
	local storm, stormLeft = Events.isStorm(now)
	local rampage, rampageLeft = Events.isRampage(now)
	local week = Calendar.week(now)
	local weekly = Calendar.weekly(week, Defs.mutIds())
	local slot, merchantLeft = Calendar.merchantSlot(Config.Merchant.RotateSeconds, now)
	return {
		storm = storm,
		stormLeft = math.ceil(stormLeft),
		rampage = rampage,
		rampageLeft = math.ceil(rampageLeft),
		week = week,
		weeklyTitle = weekly.title,
		weeklyFeatured = weekly.featured,
		nextWeekIn = math.ceil(Calendar.secondsToNextWeek(now)),
		merchantSlot = slot,
		merchantLeft = math.ceil(merchantLeft),
		clockOffset = Clock.offset(),
	}
end

function Events.step(now: number, topListingLine: string, activePilots: number)
	local storm, stormLeft = Events.isStorm(now)
	if storm ~= lastStorm then
		lastStorm = storm
		World.setStorm(storm)
		if storm then
			Net.broadcast("big", "SCRAPSTORM BEGAN! 2x Scrap & 2x Mutation Drops!")
		else
			Net.broadcast("info", "Scrapstorm cleared. Next storm in " .. Calendar.fmt(stormLeft))
		end
	end

	local rampage = Events.isRampage(now)
	if rampage ~= lastRampage then
		lastRampage = rampage
		World.setRampage(rampage)
		if rampage then
			Net.broadcast("big", "COLOSSUS RAMPAGE! Raid rewards +50%!")
		else
			Net.broadcast("info", "Colossus Rampage is over. Raid rewards are back to normal.")
		end
	end

	if now >= nextBoardAt then
		nextBoardAt = now + 3
		local snap = Events.snapshot(now)
		local stormText = if snap.storm
			then "SCRAPSTORM: ACTIVE (" .. Calendar.fmt(snap.stormLeft) .. ")"
			else "NEXT SCRAPSTORM: " .. Calendar.fmt(snap.stormLeft)
		local rampText = if snap.rampage
			then "COLOSSUS RAMPAGE: ACTIVE (" .. Calendar.fmt(snap.rampageLeft) .. ")"
			else "NEXT RAMPAGE: " .. Calendar.fmt(snap.rampageLeft)
		local lines = {
			"  SCRAP TITANS // LIVE FEED",
			"  ----------------------------------------",
			"  " .. stormText,
			"  " .. rampText,
			"  WEEKLY: " .. snap.weeklyTitle,
			"  MERCHANT ROTATES IN: " .. Calendar.fmt(snap.merchantLeft),
			"  TOP BLUEPRINT: " .. topListingLine,
			"  ACTIVE PILOTS IN SECTOR: " .. tostring(activePilots),
		}
		World.setBoard(table.concat(lines, "\n"))
	end
end

return Events
