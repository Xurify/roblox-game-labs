--!strict
-- Look: the colours and the letters of everything on the interface. One place, so that it all belongs together.
local Look = {}

local hex = Color3.fromHex
Look.INK = hex("2B2440") -- what is printed or sewn: never pure black
Look.PAPER = hex("F3E4C2")
Look.CREAM = hex("FFF1D2")
Look.CORAL = hex("D34A38")
Look.TEAL = hex("1C6E74")
Look.BLUE = hex("20428A") -- enamel
Look.NAVY = hex("26305F")
Look.MUSTARD = hex("EE9828")
Look.BRASS = hex("E2AA4E")
Look.BLACK = hex("14111E") -- the thread, the roll

-- Big: road signs, tickets, the roll. Calm: small numbers and keys. See docs/decisions-ui.md
Look.BIG = Font.new("rbxasset://fonts/families/DenkOne.json")
Look.CALM = Font.new("rbxasset://fonts/families/JosefinSans.json", Enum.FontWeight.Bold)

-- what somebody wrote by hand: the log book
Look.HAND = Font.new("rbxasset://fonts/families/PatrickHand.json")
-- the six stripes a coat can have: what you point with is painted in the same colour
Look.STRIPE = {
	hex("D8402F"),
	hex("2F7FC4"),
	hex("3E9A54"),
	hex("8A55B0"),
	hex("F07FA8"),
	hex("F4F0E4"),
}

-- one colour for each passenger, the ink of their stamp
Look.KIND = {
	moth = hex("5E6B34"),
	hare = hex("B4572B"),
	lantern = hex("2D559C"),
	matchbox = hex("C93A2C"),
	paper = hex("6A4A7C"),
	snowman = hex("23808A"),
} :: { [string]: Color3 }

return Look
