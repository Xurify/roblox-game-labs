--!strict
-- Player-facing names for toys and rewards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10)) :: any

local Names = {}

local TOYS: { [string]: string } = {
	Barrel = "Pickle Barrel",
	Crate = "Toy Crate",
	Lamp = "Reading Lamp",
	Plant = "Potted Plant",
	Bucket = "Sand Bucket",
	Cone = "Party Hat",
	Ball = "Beach Ball",
	Books = "Story Books",
	Pot = "Cooking Pot",
	Clock = "Mantel Clock",
	Tv = "Television",
	Bin = "Waste Bin",
	Teddy = "Teddy Bear",
	Blocks = "Letter Blocks",
	Drum = "Tin Drum",
	Toolbox = "Sewing Box",
	Tire = "Pool Ring",
	PaintCan = "Thread Spool",
	Bust = "Marble Cat",
}
function Names.toy(kind: string): string
	return TOYS[kind] or (string.gsub(kind, "(%l)(%u)", "%1 %2"))
end

function Names.skin(id: string): string
	for _, s in Config.Skins do
		if s.id == id then
			return s.name
		end
	end
	return id
end

local DANCES: { [string]: string } =
	{ Wobble = "Wobble", Spin = "Spinning Top", Moonwalk = "Moonwalk", Dance = "Teapot Dance" }
function Names.dance(id: string): string
	return DANCES[id] or id
end

function Names.reward(level: number): string?
	local r = Config.LevelRewards[level]
	if not r then
		return nil
	end
	if r.kind == "coins" then
		return string.format("%d coins", r.amount or 0)
	elseif r.kind == "skin" then
		return Names.skin(r.id) .. " fabric"
	elseif r.kind == "emote" then
		return r.id .. " dance"
	elseif r.kind == "class" then
		for _, c in Config.Classes do
			if c.id == r.id then
				return c.name
			end
		end
	end
	return r.id
end

function Names.nextReward(level: number): (number?, string?)
	for l = level + 1, level + 12 do
		local text = Names.reward(l)
		if text then
			return l, text
		end
	end
	return nil, nil
end

return Names
