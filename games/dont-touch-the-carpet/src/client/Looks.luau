--!strict
-- Two looks for the same hotel. A kind is what something is made of: a painted skin with a tint, or an engine material.
local c = Color3.fromRGB
local M = Enum.Material

export type Kind = {
	skin: string?,
	tint: Color3,
	material: Enum.Material?,
	uv: number?, -- studs per picture
	smooth: number?,
	shine: number?,
	clear: number?,
}
export type Look = {
	name: string,
	kinds: { [string]: Kind },
	skins: { string },
	carpet: string,
	border: string,
	lamp: Color3,
	lampPower: number,
	ambient: Color3,
	outdoor: Color3,
	exposure: number,
	window: Color3, -- light through the windows
	windowPower: number,
	contrast: number,
	saturation: number,
	tint: Color3,
	haze: Color3,
	density: number,
	bloom: number,
	day: boolean,
}

local night: Look = {
	name = "night",
	carpet = "carpetNight",
	border = "borderNight",
	skins = { "carpetNight", "borderNight", "wallNight", "floorNight", "wood", "brass", "silver", "velvet" },
	kinds = {
		wood = { skin = "wood", tint = c(112, 48, 30), uv = 5 },
		dark = { skin = "wood", tint = c(62, 26, 20), uv = 5 },
		panel = { skin = "wood", tint = c(104, 20, 26), uv = 6 },
		beam = { skin = "wood", tint = c(70, 34, 24), uv = 7 },
		ceiling = { tint = c(24, 66, 56), material = M.SmoothPlastic },
		wall = { skin = "wallNight", tint = c(255, 255, 255), uv = 5 },
		floor = { skin = "floorNight", tint = c(255, 255, 255), uv = 9 },
		brass = { skin = "brass", tint = c(255, 226, 180), uv = 3 },
		silver = { skin = "silver", tint = c(255, 255, 255), uv = 3 },
		sofa = { skin = "velvet", tint = c(20, 128, 116), uv = 3, smooth = 70 },
		chair = { skin = "velvet", tint = c(222, 146, 40), uv = 3, smooth = 70 },
		curtain = { skin = "velvet", tint = c(140, 16, 28), uv = 3, smooth = 80 },
		marble = { tint = c(236, 226, 208), material = M.Marble },
		stone = { tint = c(28, 62, 56), material = M.Marble },
		shade = { tint = c(255, 196, 112), material = M.Neon },
		bulb = { tint = c(255, 226, 170), material = M.Neon },
		glass = { tint = c(255, 236, 200), material = M.Glass, clear = 0.35 },
		case = { skin = "velvet", tint = c(142, 82, 42), uv = 4 },
		case2 = { skin = "velvet", tint = c(30, 66, 96), uv = 4 },
		leaf = { tint = c(40, 104, 58), material = M.SmoothPlastic, smooth = 60 },
		china = { tint = c(238, 238, 232), material = M.SmoothPlastic, shine = 0.06, smooth = 60 },
		blue = { tint = c(30, 80, 160), material = M.SmoothPlastic, shine = 0.05, smooth = 60 },
		red = { tint = c(206, 28, 36), material = M.SmoothPlastic, smooth = 60 },
		black = { tint = c(14, 12, 18), material = M.SmoothPlastic },
	},
	lamp = c(255, 176, 92),
	lampPower = 1,
	ambient = c(26, 26, 44),
	outdoor = c(26, 26, 44),
	exposure = 0.2,
	window = c(96, 142, 255),
	windowPower = 1,
	contrast = 0.08,
	saturation = -0.02,
	tint = c(255, 250, 244),
	haze = c(40, 44, 74),
	density = 0.16,
	bloom = 0.5,
	day = false,
}

local day: Look = table.clone(night)
day.name = "day"
day.carpet = "carpetDay"
day.border = "borderDay"
day.skins = { "carpetDay", "borderDay", "wallDay", "floorDay", "wood", "brass", "silver", "velvet" }
day.kinds = table.clone(night.kinds)
day.kinds.wood = { skin = "wood", tint = c(224, 160, 108), uv = 5 }
day.kinds.dark = { tint = c(250, 240, 226), material = M.SmoothPlastic }
day.kinds.panel = { tint = c(252, 236, 224), material = M.SmoothPlastic }
day.kinds.beam = { tint = c(252, 240, 228), material = M.SmoothPlastic }
day.kinds.ceiling = { tint = c(250, 214, 206), material = M.SmoothPlastic }
day.kinds.wall = { skin = "wallDay", tint = c(255, 255, 255), uv = 7 }
day.kinds.floor = { skin = "floorDay", tint = c(255, 255, 255), uv = 9 }
day.kinds.sofa = { skin = "velvet", tint = c(250, 178, 60), uv = 3, smooth = 70 }
day.kinds.chair = { skin = "velvet", tint = c(238, 96, 90), uv = 3, smooth = 70 }
day.kinds.curtain = { skin = "velvet", tint = c(70, 176, 168), uv = 3, smooth = 80 }
day.kinds.stone = { tint = c(250, 232, 220), material = M.Marble }
day.lamp = c(255, 214, 160)
day.lampPower = 0.35
day.ambient = c(122, 104, 116)
day.outdoor = c(122, 104, 116)
day.exposure = 0.1
day.window = c(255, 196, 120)
day.windowPower = 1
day.contrast = 0.06
day.saturation = 0.06
day.tint = c(255, 250, 246)
day.haze = c(255, 214, 190)
day.density = 0.12
day.bloom = 0.4
day.day = true

return { night = night, day = day } :: { [string]: Look }
