--!strict
-- Crew names, tags, banners and crew levels. Pure.

local Crew = {}

export type Banner = { pattern: string, c1: number, c2: number }

function Crew.validName(name: any): (boolean, string?)
	if type(name) ~= "string" then
		return false, "Name required"
	end
	local trimmed = string.gsub(name, "^%s+", "")
	trimmed = string.gsub(trimmed, "%s+$", "")
	if #trimmed < 3 or #trimmed > 20 then
		return false, "3-20 characters"
	end
	if string.find(trimmed, "[^%w ]") then
		return false, "Letters, numbers and spaces only"
	end
	return true, nil
end

function Crew.tagFrom(name: string): string
	local tag = ""
	for word in string.gmatch(name, "%w+") do
		tag ..= string.upper(string.sub(word, 1, 1))
	end
	if #tag < 3 then
		tag = string.upper(string.sub(string.gsub(name, "%W", ""), 1, 3))
	end
	return string.sub(tag, 1, 4)
end

function Crew.validBanner(cfg: any, b: any): boolean
	if type(b) ~= "table" then
		return false
	end
	if type(b.c1) ~= "number" or type(b.c2) ~= "number" or type(b.pattern) ~= "string" then
		return false
	end
	if not cfg.BannerColors[b.c1] or not cfg.BannerColors[b.c2] then
		return false
	end
	return table.find(cfg.BannerPatterns, b.pattern) ~= nil
end

-- Crew level grows with members' combined round XP; each level is +500 crew XP.
function Crew.level(xp: number): (number, number)
	local lv = math.floor(xp / 500) + 1
	return lv, (xp % 500) / 500
end

return Crew
