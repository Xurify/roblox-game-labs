"""words.py: turns docs/copy.md into src/shared/Words.luau.
  python scripts/words.py            writes it
  python scripts/words.py --check    fails when the two differ (for check.sh)
Every table row "| id | who | when | line |" counts. "no text" means that a picture is enough: the id exists, its line is ""."""
import re, sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
rows, where, inside = {}, {}, False
for n, line in enumerate((root / "docs/copy.md").read_text(encoding="utf-8").splitlines(), 1):
    if not line.startswith("|"):
        inside = False
        continue
    cells = [c.strip().replace(r"\|", "|") for c in re.split(r"(?<!\\)\|", line)[1:-1]]
    if cells == ["id", "who", "when", "line"]:
        inside = True
    elif inside and not set(cells[0]) <= set("-: "):
        if len(cells) != 4 or not re.fullmatch(r"[a-z][a-z0-9_]*", cells[0]):
            sys.exit(f"copy.md:{n}: not a row with four cells and a clean id: {line}")
        if cells[0] in rows:
            sys.exit(f"copy.md:{n}: {cells[0]} is already in line {where[cells[0]]}")
        rows[cells[0]], where[cells[0]] = "" if cells[3] == "no text" else cells[3], n

quote = lambda s: '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'
out = """--!strict
-- Made by scripts/words.py from docs/copy.md. Never typed by hand: change copy.md and run it again.
local Words = {}

-- the line with this id. words fills what stands in braces: Words.get("shop_no_coins", { n = "12" })
-- An id that does not exist gives "" and is written down in Words.missing
function Words.get(id: string, words: { [string]: any }?): string
	local line = Words.LINE[id]
	if not line then
		Words.missing[id] = true
		return ""
	end
	if words then
		line = string.gsub(line, "{(%w+)}", function(name)
			local w = words[name] or words[string.lower(name)]
			return if w == nil then "{" .. name .. "}" else tostring(w)
		end)
	end
	return line
end
Words.missing = {} :: { [string]: boolean }
function Words.has(id: string): boolean
	return (Words.LINE[id] or "") ~= ""
end

Words.LINE = {
""" + "".join(f"\t{k} = {quote(v)},\n" for k, v in rows.items()) + """} :: { [string]: string }

return Words
"""
path = root / "src/shared/Words.luau"
have = path.read_text(encoding="utf-8") if path.exists() else ""
if "--check" in sys.argv:
    if have != out:
        sys.exit("Words.luau does not match docs/copy.md: run python scripts/words.py")
    print(f"{len(rows)} lines, the same as in copy.md")
else:
    path.write_text(out, encoding="utf-8", newline="\n")
    print(f"{len(rows)} lines")
