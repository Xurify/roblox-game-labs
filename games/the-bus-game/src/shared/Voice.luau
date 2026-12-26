--!strict
--[[ Voice: whose voice says a line. Every speaker has one wordless sound, say_<voice>, and the id of a line knows who speaks. New
kinds of lines take a voice that exists, so nobody has to record or measure anything for them.
  Voice.of("qui_fam_2") -> "fam"      the end of the id may be missing: "qui_fam_" ]]
local Voice = {}

local TELLS: { [string]: string } = { st5 = "mch", st6 = "mrg", st7 = "boss" } -- Lou, Marge and Arthur Cole tell these three
local KINDS: { [string]: string } = {
	st = "k", -- the stories have the voice of the kids, the fakes of trip 20 their own
	ky = "k",
	jun = "fam",
	t = "a",
	wth = "rad",
	bolt = "rad",
}
-- here the second word says who it is
local WHO: { [string]: { [string]: string } } = {
	cpy = { alien = "a", radio = "rad" },
	qui = { radio = "rad", ["end"] = "rad", fam = "fam" },
	roof = { back = "fam" },
}

function Voice.of(line: string): string
	if line == "roof_back_3" then
		return "rad" -- found by nobody we know: Marge says it
	end
	local kind = string.match(line, "^%a+") or ""
	local who = WHO[kind]
	if who then
		return who[string.match(line, "^%a+_(%a+)") or ""] or "k"
	end
	return TELLS[string.sub(line, 1, 3)] or KINDS[kind] or kind
end

return Voice
