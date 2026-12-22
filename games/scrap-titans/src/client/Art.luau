--!strict
-- The one place for colour and lettering: a 1990s model-kit box, left out in the smog at sunset.
local Art = {}

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

Art.Red = hex("E23B2E")
Art.RedDeep = hex("8E1F1C")
Art.Blue = hex("2557C7")
Art.BlueDeep = hex("16306F")
Art.Yellow = hex("FFC61A")
Art.YellowDeep = hex("C98500")
Art.White = hex("F1EDE2")
Art.Bone = hex("CFC7B4")
Art.Gun = hex("3B4048")
Art.GunDark = hex("23262C")
Art.Black = hex("1B1B20")
Art.Orange = hex("F58A4B")
Art.Violet = hex("5B3A7A")
Art.Cyan = hex("6FE9FF")
Art.Green = hex("5FD35A")
Art.Rust = hex("9A4A2C")
Art.RustDark = hex("5A2C28")
Art.Dust = hex("A8785C")

local function face(name: string, weight: Enum.FontWeight, style: Enum.FontStyle?): Font
	return Font.new("rbxasset://fonts/families/" .. name .. ".json", weight, style or Enum.FontStyle.Normal)
end

-- Display: box lettering. Text: instruction-sheet type. Kit: serial numbers.
Art.Display = face("BuilderExtended", Enum.FontWeight.ExtraBold)
Art.DisplayItalic = face("BuilderExtended", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic)
Art.Text = face("RobotoMono", Enum.FontWeight.Bold)
Art.Kit = face("Michroma", Enum.FontWeight.Regular)

-- Type scale (pixels at 1600x900 before Screen.scale).
Art.Size = { Tiny = 14, Body = 17, Label = 21, Head = 32, Big = 52, Hero = 96 }

function Art.mix(a: Color3, b: Color3, t: number): Color3
	return a:Lerp(b, t)
end

return Art
