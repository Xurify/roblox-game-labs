--!strict
-- Pays coins and xp, toasts level-up unlocks and keeps leaderstats in step.

local Deps = require(script.Parent.Deps)
local Data = require(script.Parent.Data)

local Config = Deps.Config
local Net = Deps.Net

local Payout = {}

local function grantText(g: any): string
	if g.kind == "coins" then
		return string.format("+%d coins", g.amount or 0)
	elseif g.kind == "class" then
		local def = Deps.Profile.classDef(Config, g.id)
		return "New class: " .. (if def then def.name else tostring(g.id))
	elseif g.kind == "skin" then
		return "New skin: " .. tostring(g.id)
	elseif g.kind == "emote" then
		return "New emote: " .. tostring(g.id)
	elseif g.kind == "hunterCos" then
		return "New hunter hat: " .. tostring(g.id)
	elseif g.kind == "crate" then
		return "Free crate!"
	end
	return "Reward"
end

-- Coming back: one short line, never on a first visit.
function Payout.welcome(player: Player, coins: number, hatched: number)
	local p = Data.get(player)
	if p == nil or p.rounds < 1 then
		return
	end
	local line = string.format("Day %d in the house.", p.streak)
	if p.lastPhoto ~= "" and p.photos[p.lastPhoto] then
		line ..= string.format(" Your album is open at the %s.", string.lower(p.lastPhoto))
	elseif hatched > 0 then
		line ..= " Something hatched in the workshop."
	end
	if coins > 0 then
		line ..= string.format(" +%d coins", coins)
	end
	Payout.toast(player, line, Color3.fromRGB(255, 225, 110))
end

function Payout.leaderstats(player: Player)
	local p = Data.get(player)
	if p == nil then
		return
	end
	local ls = player:FindFirstChild("leaderstats")
	if ls == nil then
		local f = Instance.new("Folder")
		f.Name = "leaderstats"
		local c = Instance.new("IntValue")
		c.Name = "Coins"
		c.Parent = f
		local l = Instance.new("IntValue")
		l.Name = "Level"
		l.Parent = f
		f.Parent = player
		ls = f
	end
	local folder = ls :: Instance
	local coins = folder:FindFirstChild("Coins")
	local level = folder:FindFirstChild("Level")
	if coins and coins:IsA("IntValue") then
		coins.Value = p.coins
	end
	if level and level:IsA("IntValue") then
		level.Value = p.level
	end
end

-- Pays a player and announces every level reached on the way.
function Payout.give(player: Player?, coins: number, xp: number, reason: string?)
	if player == nil then
		return
	end
	local pl = player :: Player
	if coins ~= 0 then
		Data.addCoins(pl, coins)
	end
	local grants = if xp > 0 then Data.addXp(pl, xp) else {}
	if coins > 0 or xp > 0 then
		Net.Fx:FireClient(pl, "Coins", { coins = coins, xp = xp, reason = reason })
	end
	for _, g in grants do
		Net.Notify:FireClient(pl, "unlock", {
			level = g.level,
			text = grantText(g),
		})
		if (g.level or 0) % 5 == 0 then
			Net.Notify:FireAllClients("announce", {
				text = string.format("%s reached level %d!", pl.DisplayName, g.level or 0),
				color = Color3.fromRGB(140, 220, 255),
			})
		end
	end
	Payout.leaderstats(pl)
end

function Payout.toast(player: Player?, text: string, color: Color3?)
	if player then
		Net.Notify:FireClient(player, "toast", { text = text, color = color })
	end
end

return Payout
