--!strict
--[[ Board: today's twist as one painting on a wooden board, nailed to the workshop door you drive out of. From trip 30 there are two
of them, one on each leaf. No words: you see it from the wheel before you leave, and it swings away with the door.
  Board.make() -> MeshPart?       the middle of the board is the origin, the picture (Painting) looks along +z
  Board.places(n) -> { Vector3 }  where n boards hang, each on its own leaf: from the hinge, x towards the free edge ]]
local Painting = require(script.Parent.Painting)

local Board = {}
Board.SIZE = 9.4

local wood: MeshPart? = nil
function Board.make(): MeshPart?
	wood = wood or Painting.wood(Board.SIZE)
	return wood
end

function Board.places(n: number): { Vector3 }
	-- low enough to be seen under the mirror
	return table.create(n, Vector3.new(7.2, 8, 0.95))
end

return Board
