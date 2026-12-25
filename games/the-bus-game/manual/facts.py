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
    "candy_back": (SIM + "Tune.luau", r"^Tune.CANDY_BACK = (\d+)"),
    "eye_every": (SIM + "Tune.luau", r"^Tune.EYE = (\d+)"),
    "eye_long": (SIM + "Tune.luau", r"^Tune.EYE_LONG = (\d+)"),
    "hops": (SIM + "Tune.luau", r"^Tune.HOPS = (\d+)"),
    "box_escape": (SIM + "Tune.luau", r"^Tune.BOX_ESCAPE = (\d+)"),
    "get_up": (SIM + "Tune.luau", r"^Tune.GET_UP = (\d+)"),
    "alone_up": (SIM + "Tune.luau", r"^Tune.ALONE_UP = (\d+)"),
    "mug_courage": (SIM + "Tune.luau", r"^Tune.MUG = (\d+)"),
    "song_courage": (SIM + "Tune.luau", r"^Tune.SONG = (\d+)"),
    "work_alone": (SIM + "Tune.luau", r"^Tune.WORK = (\d+)"),
    "fill": (SIM + "Tune.luau", r"^Tune.FILL = (\d+)"),
    "fuel_from": (SIM + "Tune.luau", r"^Tune.FUEL_FROM = (\d+)"),
    "boil_from": (SIM + "Tune.luau", r"^Tune.BOIL_FROM = (\d+)"),
    "boil_sec": (SIM + "Tune.luau", r"^Tune.BOIL = (\d+)"),
    "tyre_bumps": (SIM + "Tune.luau", r"^Tune.TYRE_BUMPS = (\d+)"),
    "jam_from": (SIM + "Tune.luau", r"^Tune.JAM_FROM = (\d+)"),
    "jam_knocks": (SIM + "Tune.luau", r"^Tune.JAM_KNOCKS = (\d+)"),
    "lamps_from": (SIM + "Tune.luau", r"^Tune.LAMPS_FROM = (\d+)"),
    "damp_from": (SIM + "Tune.luau", r"^Tune.DAMP_FROM = (\d+)"),
    "damp_sec": (SIM + "Tune.luau", r"^Tune.DAMP = (\d+)"),
    "dry_sec": (SIM + "Tune.luau", r"^Tune.DRY = (\d+)"),
    "dry_fan": (SIM + "Tune.luau", r"^Tune.DRY_FAN = (\d+)"),
    "rack_base": (SIM + "Tune.luau", r"^Tune.RACK = (\d+)"),
    "rack_big": (SIM + "Tune.luau", r"^Tune.RACK_BIG = (\d+)"),
    "air_sec": (SIM + "Tune.luau", r"^Tune.AIR = (\d+)"),
    "sit_sec": (SIM + "Tune.luau", r"^Tune.SIT = (\d+) -- hold"),
    "stay_sec": (SIM + "Tune.luau", r"^Tune.STAY = (\d+)"),
    "leaver_from": (SIM + "Tune.luau", r"^Tune.LEAVER_FROM = (\d+)"),
    "frozen_from": (SIM + "Tune.luau", r"^Tune.FROZEN_FROM = (\d+)"),
    "frozen_time": (SIM + "Tune.luau", r"^Tune.FROZEN_TIME = (\d+)"),
    "ice_fine": (SIM + "Tune.luau", r"^Tune.ICE_FINE = (\d+)"),
    "twins_from": (SIM + "Tune.luau", r"^Tune.TWINS_FROM = (\d+)"),
    "twins_sec": (SIM + "Tune.luau", r"^Tune.TWINS = (\d+)"),
    "lead": (SIM + "Tune.luau", r"^Tune.LEAD = (\d+)"),
    "lead_most": (SIM + "Tune.luau", r"^Tune.LEAD_MOST = (\d+)"),
    "caught": (SIM + "Tune.luau", r"^Tune.CAUGHT = (\d+)"),
    "free_lead": (SIM + "Tune.luau", r"^Tune.FREE = (\d+)"),
    "calls_warn": (SIM + "Tune.luau", r"^Tune.CALLS_WARN, Tune.CALLS_FINE = (\d+)"),
    "calls_fine": (SIM + "Tune.luau", r"^Tune.CALLS_WARN, Tune.CALLS_FINE = \d+, (\d+)"),
    "calls_fired": (SIM + "Tune.luau", r"^Tune.CALLS_FIRED = (\d+)"),
    "boss_from": (SIM + "Tune.luau", r"^Tune.BOSS_FROM = (\d+)"),
    "boss_tick": (SIM + "Tune.luau", r"^Tune.BOSS_TICK = (\d+)"),
    "boss_cocoa": (SIM + "Tune.luau", r"^Tune.BOSS_COCOA = (\d+)"),
    "trainee_from": (SIM + "Tune.luau", r"^Tune.TRAINEE_FROM = (\d+)"),
    "thief_from": (SIM + "Tune.luau", r"^Tune.THIEF_FROM = (\d+)"),
    "foam_sec": (SIM + "Tune.luau", r"^Tune.FOAM = (\d+)"),
    "in_box_sec": (SIM + "Tune.luau", r"^Tune.IN_BOX = (\d+)"),
    "pay_kid": (SIM + "Tune.luau", r"^Tune.PAY = \{ kid = (\d+)"),
    "pay_rescue": (SIM + "Tune.luau", r"rescue = (\d+)"),
    "rescue_lead": (SIM + "Tune.luau", r"^Tune.RESCUE = (\d+)"),
    "boat_from": (SIM + "Plan.luau", r"local boatTrip = trip >= (\d+)"),
    "river_trip": (SIM + "Plan.luau", r"local river = trip % 5 == (\d+)"),
}
for part in ("bell", "spare", "thermos", "paint", "rack5", "curtains", "horns", "rackfan", "lamps", "rackup", "cocoa2", "seats", "winch", "door"):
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
