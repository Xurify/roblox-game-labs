--!strict
-- The navigator's palette, lettering and a few helpers shared by every scene and screen.
local C = Color3.fromRGB

local Art = {}

Art.Peach = C(255, 201, 163)
Art.Cream = C(255, 243, 224)
Art.Lilac = C(201, 182, 217)
Art.Copper = C(192, 113, 58)
Art.Timber = C(138, 90, 59)
Art.TimberDark = C(82, 50, 38)
Art.Teal = C(30, 92, 102)
Art.TealDeep = C(16, 52, 62)
Art.Indigo = C(55, 64, 110)
Art.Red = C(216, 65, 47)
Art.Brass = C(226, 172, 84)
Art.BrassDark = C(140, 92, 44)
Art.Gold = C(255, 212, 116)
Art.Ink = C(62, 38, 32)
Art.InkSoft = C(122, 88, 68)
Art.Parchment = C(244, 224, 186)
Art.Moss = C(132, 156, 82)

Art.Display = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Regular, Enum.FontStyle.Normal)
Art.Text = Font.new("rbxasset://fonts/families/Ubuntu.json", Enum.FontWeight.Medium, Enum.FontStyle.Normal)
Art.TextBold = Font.new("rbxasset://fonts/families/Ubuntu.json", Enum.FontWeight.Bold, Enum.FontStyle.Normal)

Art.Zone = {
	calm = C(236, 178, 120),
	gale = C(94, 164, 176),
	contested = C(216, 65, 47),
	abyss = C(142, 104, 190),
} :: { [string]: Color3 }

Art.Mutation = {
	gilded = C(255, 206, 84),
	volcanic = C(255, 104, 48),
	stormcharged = C(104, 206, 255),
	voidforged = C(170, 104, 255),
	prismatic = C(255, 150, 210),
	auroral = C(116, 240, 180),
} :: { [string]: Color3 }

function Art.commas(n: number): string
	local s = tostring(math.floor(n + 0.5))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

function Art.short(n: number): string
	if n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.1fk", n / 1e3)
	end
	return Art.commas(n)
end

function Art.time(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	if s >= 3600 then
		return string.format("%dh %02dm", s // 3600, (s % 3600) // 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end

return Art
