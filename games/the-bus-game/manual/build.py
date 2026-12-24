"""Makes manual/index.html from page/page.html, copy.json and facts.json.

  python manual/build.py

{{hero.title}} in the page is a line of copy.json: its "text" when a writer has given one, else its "draft".
{lead} in the page or in a line is a number of facts.json, so nobody types a number by hand."""
import html, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
read = lambda n: open(os.path.join(HERE, n), encoding="utf8").read()
copy, facts = json.loads(read("copy.json")), json.loads(read("facts.json"))
bad, used = [], set()

def number(text, where):
    def one(m):
        if m[1] not in facts:
            bad.append(f"{where}: no fact called {m[1]}")
            return m[0]
        return str(facts[m[1]]["value"])
    return re.sub(r"\{([a-z]\w*)\}", one, text)

def line(m):
    key = m[1]
    used.add(key)
    if key not in copy:
        bad.append(f"page: no line called {key}")
        return m[0]
    slot = copy[key]
    text = number(slot.get("text") or slot["draft"], key)
    if len(text.split()) > slot["max_words"]:
        bad.append(f"{key}: {len(text.split())} words, {slot['max_words']} fit")
    if re.search(r"\balien", text, re.I):
        bad.append(f"{key}: says alien, the game says fake")
    return html.escape(text, quote=False)

page = re.sub(r"\{\{([\w.]+)\}\}", line, read("page/page.html"))
page = number(page, "page")
bad += [f"{k}: not on the page" for k in copy if k not in used]
bad += [f"missing picture {s}" for s in set(re.findall(r'(?:src|href)="(img/[^"]+)"', page) + re.findall(r"url\((img/[^)]+)\)", read("style.css"))) if not os.path.exists(os.path.join(HERE, s))]
open(os.path.join(HERE, "index.html"), "w", encoding="utf8", newline="\n").write(page)
waiting = sum("text" not in s for s in copy.values())
print("\n".join(bad) or "built")
print(f"{len(copy)} lines, {waiting} still wait for the writer")
sys.exit(bool(bad))
