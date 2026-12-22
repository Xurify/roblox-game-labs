--!strict
--!optimize 2
-- Skins: how each prop skin looks on a sculpted body, in the house and in the interface.
local Skins = {}

local RGB = Color3.fromRGB
export type Skin = { color: Color3, shine: number, glow: Color3?, swatch: Color3 }
Skins.looks = {
	Classic = { color = RGB(255, 255, 255), shine = 0, swatch = RGB(236, 214, 190) },
	Candy = { color = RGB(255, 168, 206), shine = 0.04, swatch = RGB(255, 150, 196) },
	Polka = { color = RGB(158, 222, 255), shine = 0.02, swatch = RGB(120, 200, 245) },
	Plaid = { color = RGB(186, 226, 146), shine = 0, swatch = RGB(150, 206, 116) },
	Marble = { color = RGB(226, 232, 246), shine = 0.2, swatch = RGB(214, 222, 240) },
	Neon = { color = RGB(120, 255, 206), shine = 0.05, glow = RGB(90, 255, 200), swatch = RGB(90, 240, 190) },
	Frosted = { color = RGB(176, 220, 255), shine = 0.16, glow = RGB(200, 236, 255), swatch = RGB(160, 214, 255) },
	Aurora = { color = RGB(170, 200, 255), shine = 0.1, glow = RGB(120, 255, 190), swatch = RGB(130, 230, 214) },
	Volcanic = { color = RGB(255, 124, 84), shine = 0.02, glow = RGB(255, 130, 40), swatch = RGB(255, 112, 66) },
	Glitched = { color = RGB(200, 130, 255), shine = 0.06, glow = RGB(80, 255, 230), swatch = RGB(180, 106, 255) },
	VoidForged = { color = RGB(120, 84, 190), shine = 0.12, glow = RGB(150, 70, 255), swatch = RGB(96, 58, 170) },
	Golden = { color = RGB(255, 208, 96), shine = 0.24, glow = RGB(255, 226, 130), swatch = RGB(255, 200, 76) },
} :: { [string]: Skin }

function Skins.get(id: any): Skin
	return if type(id) == "string" and Skins.looks[id] then Skins.looks[id] else Skins.looks.Classic
end

function Skins.wear(body: MeshPart, id: any)
	local s = Skins.get(id)
	body.Color = s.color
	body.Reflectance = s.shine
end

return Skins
