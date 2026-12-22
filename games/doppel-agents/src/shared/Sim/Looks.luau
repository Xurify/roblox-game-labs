--!strict
-- Appearance data for the shared block rig. Everyone (NPC, bot, player) is drawn from
-- these tables, so a copied look is pixel-identical to the NPC it came from.

export type Role = "guest" | "staff" | "security" | "vip"
export type RGB = { number }
export type Look = {
	role: Role,
	skin: RGB,
	top: RGB,
	bottom: RGB,
	accent: RGB,
	hair: RGB,
	hat: string, -- "none" | "side" | "cap" | "tophat" | "beret" | "fedora" | "mask" | "bun" | "wave" | "bob" | "feather" | "tiara"
}
export type CatalogItem = { id: string, name: string, tier: string, price: number, look: Look }

local Looks = {}

local Skins: { RGB } = {
	{ 255, 224, 196 },
	{ 234, 192, 150 },
	{ 198, 148, 104 },
	{ 150, 104, 70 },
	{ 104, 70, 46 },
	{ 72, 48, 34 },
}
local Hairs: { RGB } = { { 30, 26, 24 }, { 92, 60, 36 }, { 200, 160, 90 }, { 150, 60, 40 }, { 210, 210, 210 } }

-- Each role reads at a glance: guests are colourful, staff wear whites/greens, security
-- charcoal with a red accent, vips gold-and-plum. That legibility is what makes zones fair.
local RoleTops: { [string]: { RGB } } = {
	guest = {
		{ 138, 34, 52 },
		{ 34, 124, 118 },
		{ 232, 168, 52 },
		{ 52, 60, 112 },
		{ 240, 226, 198 },
		{ 44, 38, 50 },
	},
	staff = { { 250, 244, 230 }, { 226, 216, 196 } },
	security = { { 46, 54, 96 }, { 40, 48, 84 } },
	vip = { { 112, 38, 92 }, { 30, 26, 36 } },
}
local RoleBottoms: { [string]: { RGB } } = {
	guest = { { 38, 34, 44 }, { 52, 46, 58 } },
	staff = { { 40, 36, 44 } },
	security = { { 32, 38, 68 } },
	vip = { { 30, 26, 34 }, { 72, 26, 58 } },
}
local RoleAccents: { [string]: { RGB } } = {
	guest = { { 246, 236, 214 }, { 34, 28, 36 }, { 226, 172, 72 }, { 190, 50, 56 } },
	staff = { { 176, 40, 52 }, { 34, 28, 36 } },
	security = { { 214, 164, 70 } },
	vip = { { 230, 184, 76 } },
}
-- Hats also decide the cut: buns, waves, bobs, feathers and tiaras wear gowns.
local RoleHats: { [string]: { string } } = {
	guest = { "none", "none", "side", "fedora", "mask", "beret", "bun", "wave", "bob", "feather" },
	staff = { "none", "side" },
	security = { "cap" },
	vip = { "tophat", "tiara", "mask" },
}
local Gowns = { bun = true, wave = true, bob = true, feather = true, tiara = true }

Looks.Skins = Skins
Looks.Hairs = Hairs
Looks.RoleTops = RoleTops
Looks.RoleBottoms = RoleBottoms
Looks.RoleAccents = RoleAccents
Looks.RoleHats = RoleHats

local function pick<T>(list: { T }, rand: () -> number): T
	return list[math.floor(rand() * #list) + 1]
end

function Looks.random(role: Role, rand: () -> number): Look
	return {
		role = role,
		skin = pick(Looks.Skins, rand),
		top = pick(Looks.RoleTops[role], rand),
		bottom = pick(Looks.RoleBottoms[role], rand),
		accent = pick(Looks.RoleAccents[role], rand),
		hair = pick(Looks.Hairs, rand),
		hat = pick(Looks.RoleHats[role], rand),
	}
end

function Looks.isGown(l: Look): boolean
	return Gowns[l.hat] == true and (l.role == "guest" or l.role == "vip")
end

local TopNames = { "red", "teal", "gold", "blue", "white", "black" }

-- How a witness would put it: "The waiter", "The countess", "The lady in teal".
function Looks.describe(l: Look): string
	if l.role == "staff" then
		return "The waiter"
	elseif l.role == "security" then
		return "The guard"
	elseif l.role == "vip" then
		return if Looks.isGown(l) then "The countess" else "The baron"
	end
	local name, best = "black", math.huge
	for i, c in RoleTops.guest do
		local d = (c[1] - l.top[1]) ^ 2 + (c[2] - l.top[2]) ^ 2 + (c[3] - l.top[3]) ^ 2
		if d < best then
			name, best = TopNames[i], d
		end
	end
	return (if Looks.isGown(l) then "The lady in " else "The gentleman in ") .. name
end

local function hex(c: RGB): string
	return string.format("%02x%02x%02x", math.floor(c[1]), math.floor(c[2]), math.floor(c[3]))
end

local function unhex(s: string): RGB
	return {
		tonumber(string.sub(s, 1, 2), 16) or 0,
		tonumber(string.sub(s, 3, 4), 16) or 0,
		tonumber(string.sub(s, 5, 6), 16) or 0,
	}
end

-- One short string per look, so clients can dress a rig from a single attribute.
function Looks.encode(l: Look): string
	return table.concat({ l.role, l.hat, hex(l.skin), hex(l.top), hex(l.bottom), hex(l.accent), hex(l.hair) }, " ")
end

function Looks.decode(s: string): Look?
	local w = string.split(s, " ")
	if #w ~= 7 then
		return nil
	end
	return {
		role = w[1] :: Role,
		hat = w[2],
		skin = unhex(w[3]),
		top = unhex(w[4]),
		bottom = unhex(w[5]),
		accent = unhex(w[6]),
		hair = unhex(w[7]),
	}
end

function Looks.copy(l: Look): Look
	return {
		role = l.role,
		skin = table.clone(l.skin),
		top = table.clone(l.top),
		bottom = table.clone(l.bottom),
		accent = table.clone(l.accent),
		hair = table.clone(l.hair),
		hat = l.hat,
	}
end

local function look(role: Role, top: RGB, bottom: RGB, accent: RGB, hat: string): Look
	return {
		role = role,
		skin = Looks.Skins[2],
		top = top,
		bottom = bottom,
		accent = accent,
		hair = Looks.Hairs[1],
		hat = hat,
	}
end

-- Agent outfits: your true colours, shown in the safehouse, on exposure and on the podium.
Looks.Catalog = {
	{
		id = "trench",
		name = "Field Trench",
		tier = "common",
		price = 0,
		look = look("guest", { 150, 120, 80 }, { 50, 46, 40 }, { 30, 30, 30 }, "none"),
	},
	{
		id = "slate",
		name = "Slate Suit",
		tier = "common",
		price = 450,
		look = look("guest", { 90, 96, 110 }, { 50, 54, 64 }, { 230, 230, 230 }, "none"),
	},
	{
		id = "citrus",
		name = "Citrus Jacket",
		tier = "common",
		price = 500,
		look = look("guest", { 240, 170, 40 }, { 40, 40, 46 }, { 30, 30, 30 }, "cap"),
	},
	{
		id = "teal",
		name = "Teal Tailcoat",
		tier = "common",
		price = 550,
		look = look("guest", { 40, 140, 140 }, { 30, 40, 50 }, { 230, 200, 90 }, "none"),
	},
	{
		id = "beret",
		name = "Painter's Beret",
		tier = "common",
		price = 560,
		look = look("guest", { 200, 80, 70 }, { 60, 60, 70 }, { 240, 240, 240 }, "beret"),
	},
	{
		id = "mint",
		name = "Mint Waistcoat",
		tier = "common",
		price = 600,
		look = look("guest", { 150, 220, 180 }, { 60, 70, 70 }, { 30, 30, 30 }, "none"),
	},
	{
		id = "plum",
		name = "Plum Velvet",
		tier = "rare",
		price = 1100,
		look = look("vip", { 110, 40, 110 }, { 40, 20, 40 }, { 230, 190, 70 }, "none"),
	},
	{
		id = "frost",
		name = "Frost Blazer",
		tier = "rare",
		price = 1200,
		look = look("guest", { 200, 230, 250 }, { 90, 110, 140 }, { 255, 255, 255 }, "none"),
	},
	{
		id = "ember",
		name = "Ember Coat",
		tier = "rare",
		price = 1250,
		look = look("guest", { 220, 80, 30 }, { 50, 20, 20 }, { 250, 200, 60 }, "fedora"),
	},
	{
		id = "orchid",
		name = "Orchid Gown",
		tier = "rare",
		price = 1300,
		look = look("vip", { 220, 120, 200 }, { 120, 50, 110 }, { 250, 250, 250 }, "bun"),
	},
	{
		id = "night",
		name = "Night Shift",
		tier = "rare",
		price = 1400,
		look = look("staff", { 30, 40, 70 }, { 20, 24, 40 }, { 120, 190, 255 }, "cap"),
	},
	{
		id = "opera",
		name = "Opera Black",
		tier = "epic",
		price = 2400,
		look = look("vip", { 20, 20, 24 }, { 14, 14, 16 }, { 200, 30, 50 }, "tophat"),
	},
	{
		id = "aurora",
		name = "Aurora Silk",
		tier = "epic",
		price = 2600,
		look = look("guest", { 80, 220, 190 }, { 70, 60, 160 }, { 250, 120, 220 }, "none"),
	},
	{
		id = "ivory",
		name = "Ivory Marshal",
		tier = "epic",
		price = 2800,
		look = look("security", { 236, 230, 214 }, { 60, 56, 50 }, { 200, 160, 60 }, "fedora"),
	},
	{
		id = "comet",
		name = "Comet Courier",
		tier = "epic",
		price = 3000,
		look = look("staff", { 250, 250, 255 }, { 40, 60, 120 }, { 255, 160, 40 }, "cap"),
	},
	{
		id = "noir",
		name = "Noir Pack",
		tier = "premium",
		price = -1,
		look = look("guest", { 16, 16, 18 }, { 10, 10, 12 }, { 255, 255, 255 }, "tophat"),
	},
} :: { CatalogItem }

function Looks.catalogItem(id: string): CatalogItem?
	for _, item in Looks.Catalog do
		if item.id == id then
			return item
		end
	end
	return nil
end

return Looks
