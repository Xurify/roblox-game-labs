--!strict
--!native
--[[ Marks: the number of each home as a carved relief, in the XY plane, looking along +Z. Asked for by the name of the house that
stands there (Town.HOMES[...].mark), because that is what a place knows about itself. ]]
local Client = script.Parent.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Town = require(ReplicatedStorage.Shared.Town)
local Digits = require(Client.Kit.Digits)
local Mesh = require(Client.Kit.Mesh)

local Marks = {}
type B = Mesh.Builder

Marks.INK = Color3.fromHex("33231F")

function Marks.text(name: string): string
	for _, h in Town.HOMES do
		if h.mark == name then
			return tostring(h.number)
		end
	end
	return ""
end
-- on the pale field of House.leaf and Bits.shield
function Marks.of(name: string): (b: B, at: CFrame) -> ()
	return function(b, at)
		Digits.draw(b, Marks.text(name), at, 1.72, Marks.INK, 0.2)
	end
end

return Marks
