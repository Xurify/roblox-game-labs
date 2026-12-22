--!strict
-- Words: small grammar rules, so names dropped into a sentence still read as English.
local Words = {}

function Words.article(noun: string): string
	return if string.match(noun, "^[AEIOUaeiou]") then "an" else "a"
end
-- "Engineer" -> "an engineer" (or "An engineer" at the head of a sentence)
function Words.a(noun: string, head: boolean?): string
	local art = Words.article(noun)
	return (if head then string.upper(string.sub(art, 1, 1)) .. string.sub(art, 2) else art)
		.. " "
		.. string.lower(noun)
end
function Words.count(n: number, one: string, many: string?): string
	return `{n} {if n == 1 then one else many or one .. "s"}`
end

return Words
