--!strict
-- The meta clock (epoch seconds + tester offset): world events, merchant rotation, weekly remix.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)

local Config = Ctx.Config
local Economy = Ctx.Sim.Economy

local WorldClock = {
	offset = 0,
	forced = nil :: { kind: string, endsAt: number }?,
}

local state = ReplicatedStorage:FindFirstChild("GameState") :: Folder?
if not state then
	local f = Instance.new("Folder")
	f.Name = "GameState"
	f.Parent = ReplicatedStorage
	state = f
end
WorldClock.state = state :: Folder

function WorldClock.now(): number
	return Ctx.now() + WorldClock.offset
end

function WorldClock.event(): any
	return Economy.worldEvent(Config, WorldClock.now(), WorldClock.forced)
end

function WorldClock.eventKind(): string?
	return WorldClock.event().kind
end

function WorldClock.remix(): any
	return Economy.weeklyRemix(Config, WorldClock.now())
end

function WorldClock.skip(seconds: number)
	WorldClock.offset += seconds
	WorldClock.tick(true)
end

function WorldClock.force(kind: string?)
	if kind then
		WorldClock.forced = { kind = kind, endsAt = WorldClock.now() + Config.Events.EventSeconds }
	else
		WorldClock.forced = nil
	end
	WorldClock.tick(true)
end

local EVENT_TEXT = {
	frenzy = { "BALL FRENZY! Only special balls spawn, rewards x2", { 255, 160, 40 } },
	surge = { "MUTATION SURGE! Mutated balls are 13x more likely", { 200, 90, 255 } },
}

local lastKind: string? = nil
local lastSlot = -1
local lastDay = -1
local lastWeek = -1

-- Publishes clock attributes; fires hooks when an event, merchant slot, day or week changes.
function WorldClock.tick(force: boolean?)
	local now = WorldClock.now()
	local ev = WorldClock.event()
	local s = WorldClock.state
	s:SetAttribute("ClockOffset", WorldClock.offset)
	s:SetAttribute("Event", ev.kind or "")
	s:SetAttribute("EventEndsAt", ev.endsAt)
	s:SetAttribute("NextEvent", ev.nextKind)
	s:SetAttribute("NextEventAt", ev.nextAt)
	s:SetAttribute("MerchantEndsAt", Economy.merchantEndsAt(Config, now))
	local remix = WorldClock.remix()
	s:SetAttribute("Remix", remix.id)
	s:SetAttribute("RemixName", remix.name)
	s:SetAttribute("RemixDesc", remix.desc)
	s:SetAttribute("WeekEndsAt", Economy.weekEndsAt(now))

	if ev.kind ~= lastKind then
		if ev.kind and EVENT_TEXT[ev.kind] then
			local t = EVENT_TEXT[ev.kind]
			Net.announce(t[1], t[2])
		end
		lastKind = ev.kind
		if Ctx.hooks.eventChanged then
			Ctx.hooks.eventChanged(ev.kind)
		end
	end
	local slot = Economy.merchantSlot(Config, now)
	if slot ~= lastSlot then
		if lastSlot ~= -1 then
			Net.announce("The Bazaar merchant has new stock!", { 255, 210, 90 })
		end
		lastSlot = slot
		if Ctx.hooks.metaChanged then
			Ctx.hooks.metaChanged(nil)
		end
	end
	local day = Economy.dayNumber(now)
	local week = Economy.weekIndex(now)
	if day ~= lastDay or week ~= lastWeek or force then
		if lastWeek ~= -1 and week ~= lastWeek then
			Net.announce(`New week: {remix.name}! {remix.desc}`, { 120, 220, 255 })
		end
		lastDay, lastWeek = day, week
		if Ctx.hooks.dayChanged then
			Ctx.hooks.dayChanged()
		end
	end
end

return WorldClock
