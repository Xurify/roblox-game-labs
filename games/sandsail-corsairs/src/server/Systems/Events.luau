--!strict
-- World events: hourly Caravan Convoy, Glass Rain (x3 mutation odds), and Sandstorm front.
local Ctx = require(script.Parent.Ctx)
local Data = require(script.Parent.Data)
local World = require(script.Parent.World)

local Events = {}

Events.caravanLive = false
Events.caravanEndsAt = 0
Events.glassRainActive = false
Events.glassRainEndsAt = 0
Events.sandstormActive = false
Events.sandstormEndsAt = 0

local lastHourSeen = -1
local liveCaravan: any = nil

function Events.triggerCaravan(sectorId: string?, targetShip: any?)
	local sec = sectorId or "shallows"
	local pos = if targetShip
		then targetShip.deck.Position + Vector3.new(340, 0, 80)
		else World.sectorCenter(sec) + Vector3.new(0, 0, -240)
	if liveCaravan and liveCaravan.alive then
		return
	end
	if Ctx.Combat then
		liveCaravan = Ctx.Combat.spawnCaravan(sec, pos, targetShip, true)
	end
	Events.caravanLive = true
	Events.caravanEndsAt = Ctx.now() + Ctx.Config.Events.CaravanDuration
	Ctx.announce("HOURLY EVENT: Boss Caravan Convoy spotted in " .. Ctx.Config.Sectors[sec].name .. "!", "gold")
	Ctx.fxAll("event", { kind = "caravan", active = true })
end

function Events.triggerGlassRain()
	Events.glassRainActive = true
	Events.glassRainEndsAt = Ctx.now() + Ctx.Config.Events.GlassRainSeconds
	Ctx.mutationMul = Ctx.Config.Events.GlassRainMutationMul
	Ctx.announce("GLASS RAIN: 3x rare mutation odds across all sectors!", "gold")
	Ctx.fxAll("event", { kind = "glassrain", active = true })
end

function Events.triggerSandstorm()
	Events.sandstormActive = true
	Events.sandstormEndsAt = Ctx.now() + Ctx.Config.Events.SandstormSeconds
	Ctx.announce("SANDSTORM WARNING: Visibility dropping! Reach an extraction beacon!", "bad")
	Ctx.fxAll("event", { kind = "sandstorm", active = true })
end

function Events.onGlobalCaravanSunk(_ship: any, by: Player?)
	liveCaravan = nil
	Events.caravanLive = false
	if by then
		local s = Data.get(by)
		if s then
			s.profile.scrap += 260
			s.profile.cores += 5
			s.profile.stats.caravans += 1
			s.dirty = true
			Data.addXp(by, 50)
			Ctx.announce(string.format("%s brought down the Caravan Convoy!", by.DisplayName), "gold")
		end
	end
end

function Events.summary()
	local now = Ctx.now()
	local st = Ctx.Clock.state(Ctx.Config, now)
	return {
		caravanLive = Events.caravanLive or st.caravanLive,
		caravanNext = st.caravanNext,
		glassRain = Events.glassRainActive,
		sandstorm = Events.sandstormActive,
		merchantLeft = st.merchantLeft,
		season = st.season,
		seasonDay = st.seasonDay,
		weekLeft = st.weekLeft,
	}
end

function Events.tick(_dt: number)
	local now = Ctx.now()
	local hour = math.floor(now / Ctx.Config.Events.CaravanEverySeconds)
	if lastHourSeen == -1 then
		lastHourSeen = hour
	elseif hour > lastHourSeen then
		lastHourSeen = hour
		Events.triggerCaravan("shallows", nil)
	end
	if Events.caravanLive and now >= Events.caravanEndsAt then
		Events.caravanLive = false
		liveCaravan = nil
		Ctx.fxAll("event", { kind = "caravan", active = false })
	end
	if Events.glassRainActive and now >= Events.glassRainEndsAt then
		Events.glassRainActive = false
		Ctx.mutationMul = 1
		Ctx.fxAll("event", { kind = "glassrain", active = false })
	end
	if Events.sandstormActive and now >= Events.sandstormEndsAt then
		Events.sandstormActive = false
		Ctx.fxAll("event", { kind = "sandstorm", active = false })
	end
end

return Events
