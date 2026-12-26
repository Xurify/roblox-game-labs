--!strict
-- Portraits: only for the tester panel. Every kid twice: as it is painted and as it is, with its number. Ten at a time; every call
-- shows the next ten, after the last ones it closes
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Town = require(ReplicatedStorage.Shared.Town)
local Words = require(ReplicatedStorage.Shared.Words)
local Look = require(script.Parent.Look)
local Portrait = require(script.Parent.Portrait)
local Set = require(script.Parent.Set)

local Portraits = {}
local PAGE = 10
local at = 0
local shown: Frame? = nil

function Portraits.show(gui: Instance)
	if shown then
		shown:Destroy()
		shown = nil
	end
	local ids: { string } = {}
	for id in Town.KIDS do
		table.insert(ids, id)
	end
	table.sort(ids)
	if at >= #ids then
		at = 0
		return
	end
	local f = Set.frame(gui, "Portraits", 890, 420, 0, 0, 20)
	f.AnchorPoint, f.Position = Vector2.new(1, 1), UDim2.new(1, -60, 1, -12)
	f.BackgroundTransparency, f.BackgroundColor3 = 0, Color3.fromHex("A9B8BD")
	for i = 1, PAGE do
		local id = ids[at + i]
		if id then
			local x, y = 90 + (i - 1) % 5 * 177, 78 + (i - 1) // 5 * 208
			Set.kid(f, id, x - 42, y, 84, { z = 2 })
			Portrait.put(f, Portrait.look(nil, id), x + 42, y, 84, 110, { z = 2 })
			Set.text(f, Words.get(id), 22, Look.INK, x - 34, y + 76, 90, 26, { z = 3 })
			Set.number(f, Town.KIDS[id].home, x + 42, y + 78, 66, 40, 3)
		end
	end
	at += PAGE
	shown = f
end

return Portraits
