"""Finds every number of the manual in the code of the game and writes facts.json: value, file, line.
Fails when a line is no longer there or says something else. python manual/facts.py [--write]"""
import json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.dirname(HERE)
SIM = "src/shared/Sim/"
# id: (file, the line, which group holds the value)
FIND = {
    "players_most": ("src/shared/Config.luau", r"MAX_PLAYERS = (\d+)"),
    "build": ("src/shared/Config.luau", r'Build = "([^"]+)"'),
    "seats": ("src/shared/BusPlan.luau", r"-- 1-(\d+) always"),
    "wish_wait": (SIM + "Tune.luau", r"^Tune.WAIT = (\d+)"),
    "blankets_alone": (SIM + "Tune.luau", r"^Tune.BLANKETS = \{ (\d+)"),
    "cups": (SIM + "Tune.luau", r"^Tune.CUPS = (\d+)"),
    "candy": (SIM + "Tune.luau", r"^Tune.CANDY, Tune.CANDY_BIG = (\d+)"),
    "eye_every": (SIM + "Tune.luau", r"^Tune.EYE = (\d+)"),
    "eye_long": (SIM + "Tune.luau", r"^Tune.EYE_LONG = (\d+)"),
    "hops": (SIM + "Tune.luau", r"^Tune.HOPS = (\d+)"),
    "get_up": (SIM + "Tune.luau", r"^Tune.GET_UP = (\d+)"),
    "alone_up": (SIM + "Tune.luau", r"^Tune.ALONE_UP = (\d+)"),
    "work_alone": (SIM + "Tune.luau", r"^Tune.WORK = (\d+)"),
    "fill": (SIM + "Tune.luau", r"^Tune.FILL = (\d+)"),
    "fuel_from": (SIM + "Tune.luau", r"^Tune.FUEL_FROM = (\d+)"),
    "boil_from": (SIM + "Tune.luau", r"^Tune.BOIL_FROM = (\d+)"),
    "lead": (SIM + "Tune.luau", r"^Tune.LEAD = (\d+)"),
    "lead_most": (SIM + "Tune.luau", r"^Tune.LEAD_MOST = (\d+)"),
    "caught": (SIM + "Tune.luau", r"^Tune.CAUGHT = (\d+)"),
    "calls_fired": (SIM + "Tune.luau", r"^Tune.CALLS_FIRED = (\d+)"),
    "boss_from": (SIM + "Tune.luau", r"^Tune.BOSS_FROM = (\d+)"),
    "nikita_from": (SIM + "Tune.luau", r"^Tune.NIKITA_FROM = (\d+)"),
    "thief_from": (SIM + "Tune.luau", r"^Tune.THIEF_FROM = (\d+)"),
    "pay_kid": (SIM + "Tune.luau", r"^Tune.PAY = \{ kid = (\d+)"),
    "boat_from": (SIM + "Plan.luau", r"local boatTrip = trip >= (\d+)"),
    "river_trip": (SIM + "Plan.luau", r"local river = trip % 5 == (\d+)"),
}
for part in ("bell", "spare", "thermos", "paint", "rack5", "curtains", "horns", "lamps", "cocoa2", "seats", "winch", "door"):
    FIND["price_" + part] = (SIM + "Profile.luau", r'id = "%s", price = (\d+)' % part)

facts, bad = {}, []
for key, (file, pattern) in FIND.items():
    lines = open(os.path.join(GAME, file), encoding="utf8").read().splitlines()
    hits = [(i + 1, m) for i, l in enumerate(lines) if (m := re.search(pattern, l))]
    if len(hits) != 1:
        bad.append(f"{key}: {len(hits)} lines fit in {file}")
        continue
    n, m = hits[0]
    facts[key] = {"value": int(m[1]) if m[1].isdigit() else m[1], "file": "games/the-bus-game/" + file, "line": n, "says": lines[n - 1].strip()[:140]}
path = os.path.join(HERE, "facts.json")
if "--write" in sys.argv:
    json.dump(facts, open(path, "w", encoding="utf8", newline="\n"), indent=1, ensure_ascii=False)
    open(path, "a").write("\n")
elif not bad:
    old = json.load(open(path, encoding="utf8"))
    bad = [f"{k}: {old.get(k, {}).get('value')} in the manual, {v['value']} in the game" for k, v in facts.items() if old.get(k, {}).get("value") != v["value"]]
print("\n".join(bad) or f"{len(facts)} facts are right")
sys.exit(bool(bad))
