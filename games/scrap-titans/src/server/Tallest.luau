--!strict
-- The board in the lobby: the tallest Mecha anybody has built. Keeps working without saves, with whoever is here.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Data = require(script.Parent.Data)
local World = require(script.Parent.World)

local Tallest = {}
local SHOWN, REST = 8, 90
local store: OrderedDataStore? = nil
local world: { [number]: number } = {} -- best height by user id, from every server
local names: { [number]: string } = {}
local sent: { [number]: number } = {}
local nextLook = 0
local busy = false

local function nameOf(id: number): string
	local here = Players:GetPlayerByUserId(id)
	if here then
		return here.DisplayName
	end
	if names[id] == nil then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		names[id] = if ok then name else "PILOT"
	end
	return names[id]
end

local function show()
	local all = table.clone(world)
	for _, p in Players:GetPlayers() do
		local prof = Data.get(p)
		if prof and prof.climb.best > 0 then
			all[p.UserId] = math.max(all[p.UserId] or 0, prof.climb.best)
		end
	end
	local rows: { { number } } = {}
	for id, best in all do
		table.insert(rows, { id, best })
	end
	table.sort(rows, function(a: { number }, b: { number }): boolean
		return a[2] > b[2]
	end)
	local lines: { string } = {}
	for i = 1, math.min(SHOWN, #rows) do
		local name = string.gsub(nameOf(rows[i][1]), "[|\n]", "")
		table.insert(lines, `{name}|{string.format("%.1f m", rows[i][2])}`)
	end
	World.MapFolder:SetAttribute("Tallest", table.concat(lines, "\n"))
end

local function stat(p: Player, best: number)
	local folder = p:FindFirstChild("leaderstats")
	if folder == nil then
		folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = p
	end
	local v = folder and folder:FindFirstChild("Best m")
	if v == nil then
		v = Instance.new("NumberValue")
		v.Name = "Best m"
		v.Parent = folder
	end
	(v :: NumberValue).Value = math.floor(best * 10 + 0.5) / 10
end

local function look()
	pcall(function()
		store = store or DataStoreService:GetOrderedDataStore("ScrapTitans_Tallest_v1")
		local s = store :: OrderedDataStore
		for _, p in Players:GetPlayers() do
			local prof = Data.get(p)
			-- ordered stores hold whole numbers only: tenths of a metre
			local best = if prof then math.floor(prof.climb.best * 10 + 0.5) else 0
			if best > 0 and p.UserId > 0 and sent[p.UserId] ~= best then
				s:SetAsync(tostring(p.UserId), best)
				sent[p.UserId] = best
			end
		end
		for _, row in s:GetSortedAsync(false, SHOWN):GetCurrentPage() do
			local id = tonumber(row.key)
			if id then
				world[id] = row.value / 10
			end
		end
	end)
end

-- Something changed for this player: a new best, or they just came in.
function Tallest.note(p: Player)
	local prof = Data.get(p)
	stat(p, if prof then prof.climb.best else 0)
	task.spawn(show)
end

function Tallest.step(now: number)
	if busy or now < nextLook then
		return
	end
	busy, nextLook = true, now + REST
	task.spawn(function()
		look()
		show()
		busy = false
	end)
end

return Tallest
