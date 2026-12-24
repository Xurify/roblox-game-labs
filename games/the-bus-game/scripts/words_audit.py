"""Run a real Trip 1 route in hidden Studio and count every string shown on screen.

Usage:
  python scripts/words_audit.py <run_name> [--seconds 360] [--device iphone_XR] [--options "first = true, trips = 1"]
"""
import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path

GAME_DIR = Path(__file__).resolve().parent.parent
REPO_DIR = GAME_DIR.parent.parent

MONITOR_LUAU = r"""
	-- Word & job-sign monitor for real-game audit
	task.spawn(function()
		local cam = workspace.CurrentCamera
		local playerGui = Lab.player:WaitForChild("PlayerGui", 20)
		local seenText = {}
		local lastJobKey = ""
		local tStart = os.clock()

		local function cleanText(raw)
			if type(raw) ~= "string" then return "" end
			local s = string.gsub(raw, "<[^>]+>", "")
			s = string.gsub(s, "%s+", " ")
			s = string.match(s, "^%s*(.-)%s*$") or ""
			return s
		end

		local function isVisibleGui(obj)
			local cur = obj
			local layer = nil
			while cur and cur ~= game do
				if cur:IsA("LayerCollector") then
					layer = cur
					if not cur.Enabled then return false, nil end
					break
				elseif cur:IsA("GuiObject") then
					if not cur.Visible then return false, nil end
				end
				cur = cur.Parent
			end
			if not layer then return false, nil end
			if obj.TextTransparency >= 0.92 then return false, nil end
			if layer:IsA("ScreenGui") then
				if obj.AbsoluteSize.X < 2 or obj.AbsoluteSize.Y < 2 then return false, nil end
				local vp = cam and cam.ViewportSize or Vector2.new(1600, 900)
				local pos, sz = obj.AbsolutePosition, obj.AbsoluteSize
				local minY = layer.IgnoreGuiInset and -80 or 0
				if pos.X + sz.X < 0 or pos.X > vp.X or pos.Y + sz.Y < minY or pos.Y > vp.Y then
					return false, nil
				end
				return true, layer
			elseif layer:IsA("SurfaceGui") or layer:IsA("BillboardGui") then
				local target = layer.Adornee or layer.Parent
				if not target or not target:IsDescendantOf(workspace) then return false, nil end
				if target:IsA("BasePart") and cam then
					local dist = (target.Position - cam.CFrame.Position).Magnitude
					local maxDist = layer.MaxDistance > 0 and layer.MaxDistance or 60
					if dist > math.min(maxDist, 45) then return false, nil end
				end
				return true, layer
			end
			return false, nil
		end

		local function classify(obj, layer)
			local full = obj:GetFullName()
			if string.find(full, "%.Title%.") then return "title" end
			if string.find(full, "%.TripSign%.") then return "tripsign" end
			if string.find(full, "%.Prompt%.") then
				if string.find(full, "%.Key%.") then return "key" end
				return "prompt"
			end
			if string.find(full, "%.Radio%.") then return "radio" end
			if string.find(full, "%.Bubble%.") then return "bubble" end
			if string.find(full, "%.ReadCard%.") or string.find(full, "BusCard") or (layer:IsA("SurfaceGui") and (layer.Name == "Front" or layer.Name == "Back")) then return "card" end
			if string.find(full, "%.Report%.") or string.find(full, "%.Over%.") then return "report" end
			if string.find(full, "%.Purse%.") then return "purse" end
			if string.find(full, "%.Record%.") then return "record" end
			if string.find(full, "%.Storm%.") or string.find(full, "%.Gate%.") then return "storm" end
			if string.find(full, "%.Board%.") or string.find(full, "%.Coat%.") or string.find(full, "%.Stages%.") or string.find(full, "%.Log%.") or string.find(full, "%.NewPage%.") then return "menu" end
			if string.find(full, "%.RouteStrip%.") then return "route" end
			if string.find(full, "%.Note%.") then return "note" end
			if string.find(full, "%.Label%.") then
				local parent = obj.Parent
				if parent and parent:FindFirstChild("Ring") then
					return "alarm"
				end
				if parent and parent.AbsolutePosition.Y > (cam and cam.ViewportSize.Y * 0.65 or 550) then
					return "why"
				end
				return "guide"
			end
			return "other"
		end

		local function scanContainer(root, phase)
			if not root then return nil end
			local guideText = ""
			for _, obj in root:GetDescendants() do
				if obj:IsA("TextLabel") or obj:IsA("TextButton") then
					local txt = cleanText(obj.Text)
					if txt ~= "" then
						local ok, layer = isVisibleGui(obj)
						if ok and layer then
							local cat = classify(obj, layer)
							if cat == "guide" and guideText == "" then
								guideText = txt
							end
							local key = cat .. "|" .. txt
							if not seenText[key] then
								seenText[key] = true
								print(string.format("WORD_SEEN %.1f|%s|%s|%s|%s", os.clock() - tStart, tostring(phase), cat, obj:GetFullName(), txt))
							end
						end
					end
				end
			end
			return guideText
		end

		while not Lab.player:GetAttribute("Ready") do
			task.wait(0.2)
		end
		local RideMod = require(Lab.player.PlayerScripts.Client.Ride)
		while true do
			cam = workspace.CurrentCamera
			local now = RideMod.now()
			local st = now and now.state
			local phase = st and st.phase or "none"
			local guideText = scanContainer(playerGui, phase) or ""
			scanContainer(workspace, phase)

			if st then
				local meUser = Lab.player.UserId
				local inside, item = true, "-"
				for _, m in st.crew or {} do
					if m.user == meUser then
						inside = m.inside
						item = m.item or "-"
					end
				end
				local wants = {}
				for _, r in st.riders or {} do
					if r.want then table.insert(wants, r.want) end
				end
				local alienLoose = false
				for _, f in now.figures or {} do
					if f.alien then alienLoose = true end
				end
				local waiting = type(st.waiting) == "table" and #st.waiting or (st.waiting or 0)
				local spots = st.spots and #st.spots or 0
				local workId = st.work and st.work.id or "-"
				local jobKey = string.format("%s|%s|%s|%s|%s|%s|%s|%d|%d|%s|%s",
					tostring(phase), tostring(st.leg), tostring(inside), tostring(st.driver == meUser),
					tostring(item), tostring(st.broken or "-"), workId, waiting, spots,
					tostring(alienLoose), guideText)
				if jobKey ~= lastJobKey then
					lastJobKey = jobKey
					print(string.format("JOB_SIGN %.1f|%s|wants=%s|waving=%s", os.clock() - tStart, jobKey, table.concat(wants, ","), tostring(st.waving == true)))
				end
			end
			task.wait(0.2)
		end
	end)
"""


def load_excluded_phrases() -> list[str]:
    """Load exact kid names (kid_01..), place names (plc_01..), and family names (fam_01..) from Words.luau."""
    words_lua = (GAME_DIR / "src/shared/Words.luau").read_text(encoding="utf-8")
    phrases: set[str] = set()
    for match in re.finditer(r'\b((?:kid|plc|fam)_\d+)\s*=\s*"([^"]*)"', words_lua):
        val = match.group(2).strip()
        if val:
            phrases.add(val)
    # Longest phrases first so "Lantern House" strips cleanly before shorter tokens
    return sorted(phrases, key=len, reverse=True)


def count_words(text: str, excluded_phrases: list[str]) -> list[str]:
    """Return words in text, excluding exact kid names, place names, family names, bare time deltas (+8s), and pure numbers."""
    cleaned = text
    for phrase in excluded_phrases:
        cleaned = re.sub(r"\b" + re.escape(phrase) + r"\b", " ", cleaned, flags=re.IGNORECASE)
    cleaned = re.sub(r"[+-]?\d+\s*s\b", " ", cleaned)
    return re.findall(r"[A-Za-z]+(?:'[A-Za-z]+)?", cleaned)


def validate_job_sign_events(job_entries: list[dict]) -> dict:
    """Validate logged real-route JOB_SIGN transitions against the game state.
    Format: phase|leg|inside|driving|item|broken|workId|waiting|spots|alienLoose|sign|wants=...
    Note: transitions within 0.6s of a state change are given grace for Sense's 0.25s poll + fade.
    """
    errors: dict[str, int] = {
        "workshop": 0,
        "stop": 0,
        "driving": 0,
        "storm_wave": 0,
        "broken_bus": 0,
        "alien_on_board": 0,
        "kid_wants": 0,
    }
    error_samples: list[str] = []
    states_seen: set[str] = set()

    for i, ev in enumerate(job_entries):
        t = ev["t"]
        parts = ev["raw"].split("|")
        if len(parts) < 12:
            continue
        phase, leg, inside_s, driving_s, item, broken, work_id, wait_s, spots_s, alien_s, sign, wants_s = parts[:12]
        inside = inside_s == "true"
        driving = driving_s == "true"
        waiting = int(wait_s) if wait_s.isdigit() else 0
        spots = int(spots_s) if spots_s.isdigit() else 0
        alien_loose = alien_s == "true"
        wants = [w for w in wants_s.replace("wants=", "").split(",") if w]
        waving = len(parts) > 12 and parts[12] == "waving=true"
        # Ignore transient transition frames (0.6s) or slide-out fade frames (1.2s when next event clears sign)
        next_ev = job_entries[i + 1] if i + 1 < len(job_entries) else None
        next_t = next_ev["t"] if next_ev else t + 2.0
        next_parts = next_ev["raw"].split("|") if next_ev else []
        next_sign = next_parts[10] if len(next_parts) > 10 else ""
        duration = next_t - t
        if duration < 0.6 or (duration < 1.3 and sign != "" and next_sign == ""):
            continue

        if phase == "workshop":
            states_seen.add("workshop")
            if "next stop" in sign.lower():
                errors["workshop"] += 1
                error_samples.append(f"t={t:.1f}s workshop showed '{sign}'")
            if driving and sign != "":
                errors["workshop"] += 1
                error_samples.append(f"t={t:.1f}s workshop driving showed '{sign}'")
        elif phase == "stop":
            states_seen.add("stop")
            if alien_loose:
                states_seen.add("alien_on_board")
                if inside and "grab" not in sign.lower() and "fake" not in sign.lower():
                    errors["alien_on_board"] += 1
                    error_samples.append(f"t={t:.1f}s stop+alienLoose(inside) showed '{sign}'")
            elif waiting + spots > 0 and sign != "" and "card" not in sign.lower() and "let" not in sign.lower() and "carry" not in sign.lower():
                errors["stop"] += 1
                error_samples.append(f"t={t:.1f}s stop(waiting={waiting+spots}) showed '{sign}'")
        elif phase == "trouble":
            states_seen.add("broken_bus")
            if work_id != "-" and sign == "" and work_id != "petrol":
                errors["broken_bus"] += 1
                error_samples.append(f"t={t:.1f}s trouble({work_id}) showed empty sign")
        elif phase == "road":
            states_seen.add("driving")
            if waving:
                states_seen.add("storm_wave")
                if driving and sign != "" and "slow" not in sign.lower() and "curb" not in sign.lower():
                    errors["storm_wave"] += 1
                    error_samples.append(f"t={t:.1f}s wave driving showed '{sign}'")
            if broken != "-":
                states_seen.add("broken_bus")
                if driving and not waving and "brake" not in sign.lower() and "pull" not in sign.lower():
                    errors["broken_bus"] += 1
                    error_samples.append(f"t={t:.1f}s road+broken({broken}) driving showed '{sign}'")
            if alien_loose or item == "alien":
                states_seen.add("alien_on_board")
                if item == "alien" and "box" not in sign.lower():
                    errors["alien_on_board"] += 1
                    error_samples.append(f"t={t:.1f}s carrying alien showed '{sign}'")
                elif alien_loose and not driving and "grab" not in sign.lower() and "fake" not in sign.lower():
                    errors["alien_on_board"] += 1
                    error_samples.append(f"t={t:.1f}s road+alienLoose showed '{sign}'")
            if wants:
                states_seen.add("kid_wants")

    return {
        "states_seen": sorted(states_seen),
        "errors_by_state": errors,
        "total_errors": sum(errors.values()),
        "samples": error_samples[:15],
    }


def analyze_log(log_path: Path) -> dict:
    excluded = load_excluded_phrases()
    text = log_path.read_text(encoding="utf-8", errors="replace")
    seen_entries = []
    job_entries = []
    errors = []
    played_line = ""

    for line in text.splitlines():
        if " Error " in line[:20]:
            errors.append(line.strip())
        if "PLAYED trips" in line:
            played_line = line.strip()
        m_word = re.search(r"WORD_SEEN\s+([\d.]+)\|([^|]*)\|([^|]*)\|([^|]*)\|(.*)", line)
        if m_word:
            t, phase, cat, path, txt = m_word.groups()
            seen_entries.append({
                "t": float(t),
                "phase": phase,
                "cat": cat,
                "path": path,
                "text": txt.strip(),
            })
        m_job = re.search(r"JOB_SIGN\s+([\d.]+)\|(.*)", line)
        if m_job:
            job_entries.append({"t": float(m_job.group(1)), "raw": m_job.group(2)})

    by_cat: dict[str, list[dict]] = {}
    all_words_trip1: list[str] = []
    all_words_no_title: list[str] = []
    unique_words_trip1: set[str] = set()
    unique_words_no_title: set[str] = set()
    seen_prompt_words: set[str] = set()

    for entry in seen_entries:
        cat = entry["cat"]
        txt = entry["text"]
        path = entry["path"]
        # Skip single-key caps, numeric coin counter, and Studio-only Tester toggle button ("T")
        if cat in ("key", "purse") or ".Tester." in path:
            continue
        words = count_words(txt, excluded)
        # Deduplicate repeated charge counters on the exact same prompt (e.g. "Pour 6/6", "Pour 5/6")
        if cat == "prompt":
            base_key = " ".join(w.lower() for w in words)
            if base_key in seen_prompt_words:
                continue
            seen_prompt_words.add(base_key)
        entry["counted_words"] = words
        by_cat.setdefault(cat, []).append(entry)
        all_words_trip1.extend(words)
        unique_words_trip1.update(w.lower() for w in words)
        if cat not in ("title", "menu"):
            all_words_no_title.extend(words)
            unique_words_no_title.update(w.lower() for w in words)

    job_validation = validate_job_sign_events(job_entries)

    return {
        "played": played_line,
        "errors": errors[:20],
        "total_strings_seen": len(seen_entries),
        "total_words_all": len(all_words_trip1),
        "unique_words_all": len(unique_words_trip1),
        "total_words_in_trip": len(all_words_no_title),
        "unique_words_in_trip": len(unique_words_no_title),
        "by_cat_counts": {
            k: {
                "strings": len(v),
                "words": sum(len(x["counted_words"]) for x in v),
                "items": [(x["text"], len(x["counted_words"]), x["phase"]) for x in v],
            }
            for k, v in sorted(by_cat.items())
        },
        "job_validation": job_validation,
        "job_sign_events": job_entries,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("name")
    ap.add_argument("--seconds", type=int, default=360)
    ap.add_argument("--device", default="")
    ap.add_argument("--options", default="first = true, trips = 1")
    ap.add_argument("--analyze-only", action="store_true")
    args = ap.parse_args()

    out_dir = REPO_DIR / "lab" / "out" / args.name
    log_path = out_dir / "the-bus-game" / "output.log"

    if not args.analyze_only:
        if out_dir.exists():
            import shutil
            shutil.rmtree(out_dir)
        (out_dir / "routes").mkdir(parents=True, exist_ok=True)

        base_route = (GAME_DIR / "scripts/play/the-bus-game.luau").read_text(encoding="utf-8")
        injected = base_route.replace(
            "local OPTIONS = {} --OPTIONS",
            f"local OPTIONS = {{ {args.options} }}",
            1,
        ).replace(
            "return function(Lab)\n",
            "return function(Lab)\n" + MONITOR_LUAU + "\n",
            1,
        )
        (out_dir / "routes/the-bus-game.luau").write_text(injected, encoding="utf-8", newline="\n")

        env = os.environ.copy()
        rokit_bin = str(Path.home() / ".rokit" / "bin")
        env["PATH"] = rokit_bin + os.pathsep + env.get("PATH", "")

        rbxl = out_dir / "the-bus-game.rbxl"
        r_build = subprocess.run(
            ["rojo", "build", "default.project.json", "-o", str(rbxl)],
            cwd=str(GAME_DIR),
            env=env,
            capture_output=True,
            text=True,
        )
        if r_build.returncode != 0:
            sys.exit(f"rojo build failed:\n{r_build.stdout}\n{r_build.stderr}")

        cmd = [
            sys.executable,
            str(REPO_DIR / "lab/playtest.py"),
            "the-bus-game",
            "--builds",
            str(out_dir),
            "--routes",
            str(out_dir / "routes"),
            "--seconds",
            str(args.seconds),
            "--out",
            str(out_dir),
        ]
        if args.device:
            cmd += ["--device", args.device]
        subprocess.run(cmd, cwd=str(REPO_DIR), env=env)

    if not log_path.exists():
        sys.exit(f"No log found at {log_path}")

    report = analyze_log(log_path)
    report_path = out_dir / "words_report.json"
    report_path.write_text(json.dumps(report, indent=2), encoding="utf-8")

    print(f"=== WORDS AUDIT: {args.name} ===")
    print(f"Played: {report['played']}")
    print(f"Errors: {len(report['errors'])}")
    print(f"Total words (all screen text, excl. kid/place names): {report['total_words_all']} (unique: {report['unique_words_all']})")
    print(f"Total words (in trip, excl. title/menu): {report['total_words_in_trip']} (unique: {report['unique_words_in_trip']})")
    print("--- By category ---")
    for cat, info in report["by_cat_counts"].items():
        print(f"  {cat:10s}: {info['words']:3d} words across {info['strings']:2d} strings")
        for txt, wc, phase in info["items"]:
            print(f"      [{phase:8s}] ({wc:2d}w) {txt}")
    jv = report["job_validation"]
    print(f"--- Job sign validation: {jv['total_errors']} errors (states seen: {', '.join(jv['states_seen'])}) ---")
    for st_name, cnt in jv["errors_by_state"].items():
        if cnt:
            print(f"  ERROR {st_name}: {cnt}")
    for sample in jv["samples"]:
        print(f"  ! {sample}")
    print(f"--- Job sign transitions ({len(report['job_sign_events'])}) ---")
    for ev in report["job_sign_events"][:40]:
        print(f"  t={ev['t']:5.1f}s  {ev['raw']}")


if __name__ == "__main__":
    main()
