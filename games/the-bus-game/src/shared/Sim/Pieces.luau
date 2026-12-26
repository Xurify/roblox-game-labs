--!strict
--[[ Pieces: the pieces of part B in the order in which Trip asks them, each in a file of its own. A piece that is switched off in
Config.PART_B is never asked. Apart from Trip, because that file is as long as the type checker can take.
  Pieces(H) -> { { id, piece } }      H = what they may use from Trip ]]
local Ail = require("./Ail") :: (any) -> any
local Air = require("./Air") :: (any) -> any
local Cockpit = require("./Cockpit") :: (any) -> any
local Copycat = require("./Copycat") :: (any) -> any
local Blimp = require("./Blimp") :: (any) -> any
local Bold = require("./Bold") :: (any) -> any
local Boss = require("./Boss") :: (any) -> any
local Breaks = require("./Breaks") :: (any) -> any
local Calls = require("./Calls") :: (any) -> any
local Check = require("./Check") :: (any) -> any
local Clash = require("./Clash") :: (any) -> any
local Cloth = require("./Cloth") :: (any) -> any
local Drawing = require("./Drawing") :: any
local Frozen = require("./Frozen") :: (any) -> any
local Hatch = require("./Hatch") :: (any) -> any
local Strange = require("./Strange") :: (any) -> any
local Hum = require("./Hum") :: any
local Keepsakes = require("./Keepsakes") :: any
local Kind = require("./Kind") :: (any) -> any
local Leaver = require("./Leaver") :: (any) -> any
local Lock = require("./Lock") :: (any) -> any
local Loose = require("./Loose") :: (any) -> any
local Panel = require("./Panel") :: (any) -> any
local Paws = require("./Paws") :: (any) -> any
local Lull = require("./Lull") :: (any) -> any
local Petrol = require("./Petrol") :: (any) -> any
local Pranks = require("./Pranks") :: (any) -> any
local Rest = require("./Rest") :: (any) -> any
local Roof = require("./Roof") :: (any) -> any
local Rover = require("./Rover") :: (any) -> any
local Shelf = require("./Shelf") :: (any) -> any
local Silly = require("./Silly") :: (any) -> any
local Stories = require("./Stories") :: any
local Tells = require("./Tells") :: any
local Thief = require("./Thief") :: (any) -> any
local Turns = require("./Turns") :: (any) -> any
local Twist = require("./Twist") :: any
local Mess = require("./Mess") :: any
local Sunny = require("./Sunny") :: any

return function(H: any): { { id: string, piece: any } }
	return {
		{ id = "thief", piece = Thief(H) },
		{ id = "pranks", piece = Pranks(H) },
		{ id = "kind", piece = Kind(H) },
		{ id = "frozen", piece = Frozen(H) },
		{ id = "petrol", piece = Petrol(H) },
		{ id = "tyre", piece = Breaks(H) },
		{ id = "sunny", piece = Sunny.piece(H) },
		{ id = "rest", piece = Rest(H) },
		{ id = "boss", piece = Boss(H) },
		{ id = "turns", piece = Turns(H) },
		{ id = "leaver", piece = Leaver(H) },
		{ id = "calls", piece = Calls(H) },
		{ id = "air", piece = Air(H) },
		{ id = "blimp", piece = Blimp(H) },
		{ id = "twists", piece = Twist.piece(H) },
		{ id = "copycat", piece = Copycat(H) }, -- before check: it shows its card itself
		{ id = "check", piece = Check(H) },
		{ id = "shelf", piece = Shelf(H) }, -- before loose: "pick" and "own" are asked here first
		{ id = "cockpit", piece = Cockpit(H) }, -- before panel: that one shows its switches
		{ id = "panel", piece = Panel(H) },
		{ id = "silly", piece = Silly(H) },
		{ id = "lock", piece = Lock(H) },
		{ id = "loose", piece = Loose(H) },
		{ id = "rover", piece = Rover(H) },
		{ id = "bold", piece = Bold(H) },
		{ id = "tells", piece = Tells.piece(H) },
		{ id = "ail", piece = Ail(H) },
		{ id = "clash", piece = Clash(H) },
		{ id = "strange", piece = Strange(H) },
		{ id = "mess", piece = Mess.piece(H) },
		{ id = "draw", piece = Drawing.piece(H) }, -- before keeps: a kid with a picture of its own leaves nothing else
		{ id = "stories", piece = Stories.piece(H) },
		{ id = "keeps", piece = Keepsakes.piece(H) },
		{ id = "lull", piece = Lull(H) }, -- after everybody who plans something on a road
		{ id = "hatch", piece = Hatch(H) }, -- after lull and stories: it takes a road that nobody else wants
		{ id = "roof", piece = Roof(H) }, -- after hatch, for the same reason
		{ id = "cloth", piece = Cloth(H) },
		{ id = "hum", piece = Hum.piece(H) },
		{ id = "paws", piece = Paws(H) }, -- after the others: whoever let go in this step has let go
	}
end
