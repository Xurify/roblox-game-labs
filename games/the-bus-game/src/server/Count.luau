--!strict
--[[ Count: tells Roblox's onboarding funnel how far somebody came in their first three trips (Sim/Funnel has the steps).
Roblox only records this in a published game. In Studio the attribute "Funnel" on the player shows the last step instead. ]]
local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Funnel = require(ReplicatedStorage.Shared.Sim.Funnel)

local Count = {}
local STUDIO = RunService:IsStudio()
local sent: { [Player]: { [number]: boolean } } = {}

local function log(player: Player, step: number, name: string)
	local mine = sent[player]
	if not mine then
		mine = {}
		sent[player] = mine
	end
	-- Roblox ignores a second time too, but it would use up the requests of a minute
	if mine[step] then
		return
	end
	mine[step] = true
	if STUDIO then
		player:SetAttribute("Funnel", string.format("%d %s", step, name))
		return
	end
	task.spawn(function()
		local ok, why = pcall(function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, step, name)
		end)
		if not ok then
			warn("funnel: " .. tostring(why))
		end
	end)
end

function Count.joined(player: Player, trips: number)
	if trips == 0 then
		log(player, Funnel.JOINED, "Joined")
	end
end
function Count.hear(player: Player, trips: number, topic: string, data: any)
	local step, name = Funnel.step(player.UserId, trips, topic, data)
	if step and name then
		log(player, step, name)
	end
end
function Count.left(player: Player)
	sent[player] = nil
end

return Count
