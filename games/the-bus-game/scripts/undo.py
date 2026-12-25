"""Takes each rule of the control panel away, one at a time, and looks whether the case that guards it fails.

python scripts/undo.py        -> one line for each rule; works on a copy, never on the real files
"""
import os, pathlib, shutil, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

GAME = pathlib.Path(__file__).resolve().parents[1]
LUNE = shutil.which("lune") or os.path.expanduser("~/.rokit/bin/lune")
SIM = "src/shared/Sim/"
LEAN, PANEL = "../../client/Panel/Lean", "../../client/Panel/init"
# what is undone, file, old text, new text, spec, words from the name of its case
RULES = [
    ("reach of the panel", "Panel", "or not H.near(self, m, self.bus.PANEL.Position, 4)\n\t\tthen", "then", "panel", "nobody from the back"),
    ("driver may press", "Trip", "row = true, shut = true", "shut = true", "panel", "the driver reaches"),
    ("press gap", "Panel", "< self.tune.PRESS_GAP", "< 0", "panel", "faster than a paw"),
    ("cold kid gets warm", "Panel", "if r.heated >= tune.HEAT_CARE and self.t >= (r.worse or 0) then", "if false then", "panel", "a heated row warms"),
    ("too hot", "Panel", "if calm and h.idle > tune.HEAT_NEED", "if false and h.idle > tune.HEAT_NEED", "panel", "makes its kids sweat"),
    ("cools down", "Panel", "if r.cools >= tune.HEAT_COOL then", "if false then", "panel", "makes its kids sweat"),
    ("needed rows do not overheat", "Panel", "if needed or not h.on then 0", "if not h.on then 0", "panel", "while somebody in it is cold"),
    ("trip 2 only shows it", "Panel", "and self.plan.trip > tune.HEAT_FROM then", "then", "panel", "while somebody in it is cold"),
    ("no blanket wish in a warm row", "Trip", 'what = pieces(self, "wish", r, what) or what', "", "panel", "nobody in a warm row"),
    ("heater only dries", "Trip", "(r.blanket or row == self.bus.ROWS)", "(r.blanket or row == 1 or row == self.bus.ROWS)", "panel", "nobody in a warm row"),
    ("motor shuts windows", "Panel", "H.window(self, n, false, nil, nil)", "", "panel", "one button shuts"),
    ("motor rests", "Panel", "and self.t >= self.motorAt and open > 0", "and open > 0", "panel", "one button shuts"),
    ("motor counts in the storm", "Panel", "H.stormJob(self)", "", "panel", "held by the storm"),
    ("fourth blows the fuse", "Panel", "\t\t\tblow(self, by)\n", "", "panel", "the fourth blows"),
    ("motor takes power", "Panel", "local n = if self.motor then 1 else 0", "local n = 0", "panel", "takes power only"),
    ("lamps come back", "Panel", "self.seatHeat[row].on, self.seatHeat[row].idle = true, 0", "", "panel", "the fuse box is"),
    ("fuse from its trip on", "Panel", 'if Panel.has(self, "fuse") then', "if true then", "panel", "only clicks"),
    ("fourth lamp", "Panel", "if self.parts.fuse4 then self.tune.POWER_MORE else", "if false then 0 else", "panel", "makes room for four"),
    ("red waits for the last one", "Silly", "and not self.silly and", "and", "panel", "the red button does each"),
    ("red never twice the same", "Silly", "if name ~= self.sillyLast then", "if true then", "panel", "the red button does each"),
    ("red waits for danger and lever", "Silly", "and not quiet(self)", "", "panel", "waits for the lever"),
    ("red gives way", "Silly", "or quiet(self))", ")", "panel", "waits for the lever"),
    ("row thaws", "Frozen", "(if row then 1 else 0) +", "", "panel", "a frozen kid"),
    ("blanket thaws", "Frozen", "+ (if r.wrapped then 1 else 0)", "", "trip", "a frozen kid"),
    ("ice thaws slower", "Frozen", "(if r.iced then self.tune.THAW_ICE else 1)", "1", "trip", "a frozen kid"),
    ("fake presses", "Panel", "\t\tturn(self, row, nil)\n", "", "panel", "a fake that gets"),
    ("fake never blows the fuse", "Panel", "local free = Panel.used(self) < Panel.power(self)", "local free = true", "panel", "a fake that gets"),
    ("caught fake stops", "Panel", 'if self.riders[f.id] ~= r or a.mode ~= "kid" then', "if false then", "panel", "caught on its way"),
    ("locked bus rolls", "Lock", "if self.lock and not self.driver then self.bus.DRIVE else nil", "nil", "panel", "holds the bus"),
    ("locked bus keeps its lane", "Trip", "elseif not (self :: any).lock then", "else", "panel", "holds the bus"),
    ("lock warns", "Lock", "if not x.warned and", "if false and", "panel", "holds the bus"),
    ("lock ends", "Lock", "if self.t >= x.till then", "if false then", "panel", "holds the bus"),
    ("steering opens the lock", "Lock", "or m and (math.abs(m.steer) > 0.3 or m.slow)", "", "panel", "whoever steers"),
    ("lock looks ahead", "Lock", "and Lock.clear(self) >= self.tune.LOCK_LEAST", "", "panel", "does not lock before"),
    ("lock only at the wheel", "Lock", "if self.driver ~= m.user or not Lock.may", "if not Lock.may", "panel", "does not lock before"),
    ("brake rolls things", "Loose", "\tfunction Loose.brake(self: any)\n\t\tLoose.roll(self)", "\tfunction Loose.brake(self: any)", "panel", "a hard brake"),
    ("swerve rolls things", "Loose", "if self.swerved > self.tune.SWERVE then", "if false then", "panel", "steering hard"),
    ("three at most", "Loose", "or out >= tune.LOOSE_MOST then", "then", "panel", "three at most"),
    ("room to walk past", "Loose", "side * (1.5 + self.rng:next() * 0.5)", "side * (0.2 + self.rng:next() * 0.5)", "panel", "three at most"),
    ("stumble", "Loose", 'H.tell(self, "sat"', 'H.tell(self, "x"', "panel", "stumbles for a moment"),
    ("stumble once", "Loose", "self.safe[u] = self.t + 4", "", "panel", "stumbles for a moment"),
    ("given back", "Loose", "r.mood = math.min(1, r.mood + self.tune.LOOSE_MOOD)", "", "panel", "stumbles for a moment"),
    ("put down again", "Loose", "\t\t\t\ttable.insert(self.loose, x)\n\t\t\t\tself.safe[m.user]", "\t\t\t\tself.safe[m.user]", "panel", "put down for something"),
    ("goes home with its owner", "Loose", "if not self.riders[x.owner] then\n\t\t\t\ttable.remove", "if false then\n\t\t\t\ttable.remove", "panel", "put down for something"),
    ("kid presses the button", "Rover", "if self.on.silly and H.silly.press(self, nil, x.id) then", "if false then", "panel", "a bored kid"),
    ("kid walks back with you", "Rover", "if not m then\n", "if true then\n", "panel", "take its paw"),
    ("kid sits down for a danger", "Rover", "or self.danger ~= nil or", "or", "panel", "when a danger comes"),
    ("sign of a gas station", "Petrol", "local free = not self.danger or", "local free = not self.danger or false and", "trip", "a danger hides"),
    ("walks away", LEAN, "if walked > 0.12 or turned then", "if turned then", "lean", "it ends for everything"),
    ("looks away", LEAN, "if walked > 0.12 or turned then", "if walked > 0.12 then", "lean", "it ends for everything"),
    ("falls", LEAN, "or Hands.curled or", "or", "lean", "it ends for everything"),
    ("a cutscene ends it", LEAN, "or Hands.isAway() or", "or", "lean", "it ends for everything"),
    ("events end it", PANEL, "if Lean.on and ends and ends(data) then", "if false then", "lean", "it ends for everything"),
    ("the seat ends it", LEAN, "or Hands.driving ~= wasDriving then", "then", "lean", "whoever drives keeps"),
    ("the driver stays", LEAN, "if not Hands.driving and h and", "if h and", "lean", "whoever drives keeps"),
    ("one owner of the picture", LEAN, "if Rig.owns(track) then", "if true then", "lean", "one owner"),
    ("no leaning into a scene", LEAN, "or not Rig.free() or", "or", "lean", "one owner"),
    ("a tap beside it", LEAN, "elseif not onBoard(ray) then", "elseif false then", "lean", "640 x 360, Touch"),
    ("pressed where it is seen", LEAN, "local inset = GuiService:GetGuiInset()", "local inset = Vector2.zero", "lean", "1920 x 1080"),
    ("clear of the thumbs", LEAN, "if touch() and Hands.driving then THUMB else 0", "0", "lean", "640 x 360, driving"),
    ("the mouse moves on", LEAN, "if at ~= pointer or Lean.chosen == nil then", "if Lean.chosen == nil then", "lean", "the mouse shows"),
    ("dark switches", PANEL, "if not p or p.out then", "if not p then", "lean", "a dark panel"),
    ("a bold one presses", "Bold", "H.panel.front(self, a.id)", "local _ = a", "panel", "a bold fake at the door"),
    ("a bold one waits for its trip", "Panel", 'if Panel.has(self, "fiddle") then\n\t\t\tmeddle', 'if true then\n\t\t\tmeddle', "panel", "a bold fake at the door"),
    ("nobody at the locked wheel", "Bold", 'if act.what == "wheel" and (self.driver or self.lock) then', 'if act.what == "wheel" and self.driver then', "panel", "while the wheel is locked"),
    ("a bold one waits for the other", "Bold", "if self.plot or self.fiddler or", "if self.plot or", "panel", "never two fakes"),
    ("the other waits for a bold one", "Panel", "or self.plot --", "--", "panel", "never two fakes"),
    ("sick is not cold", "Panel", 'if r.want == "cold" then', 'if r.want == "cold" or r.want == "sick" then', "panel", "a warm seat does nothing"),
    ("shakes its head", "Panel", " and self.t >= (r.worse or 0) then", " then", "panel", "after the wrong thing"),
    ("not the one it whispers to", "Rover", "and not (self.plot and self.plot.to == r.rider.id)", "", "panel", "a kid that a fake whispers"),
    ("state for late friends", "Panel", "state.panel = show(self)", "", "panel", "joins late"),
]


def one(rule):
    name, file, old, new, spec, case = rule
    with tempfile.TemporaryDirectory() as d:
        for sub in ("src", "tests"):
            shutil.copytree(GAME / sub, f"{d}/{sub}")
        p = pathlib.Path(d, SIM + file + ".luau")
        text = p.read_text()
        if text.count(old) < 1:
            return name, "NOT FOUND in " + file
        p.write_text(text.replace(old, new, 1))
        out = subprocess.run([LUNE, "run", "tests/only", spec, case], cwd=d, capture_output=True, text=True, timeout=120)
        said = out.stdout + out.stderr
        ran = "ok  " in said or "FAIL" in said
        failed = "FAIL" in said or out.returncode != 0
        return name, ("fails without it" if ran and failed else "STILL PASSES" if ran else "case not run: " + said[-300:])


with ThreadPoolExecutor(os.cpu_count() or 4) as pool:
    bad = 0
    for name, what in pool.map(one, RULES):
        bad += what != "fails without it"
        print(f"{'ok  ' if what == 'fails without it' else 'BAD '} {name}: {what}")
print(f"{len(RULES)} rules, {bad} without a guard")
sys.exit(bad > 0)
