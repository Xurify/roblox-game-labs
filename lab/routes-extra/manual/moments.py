"""Builds the route for the action pictures of the manual: the lab's own played climb, with a camera at the side.

  python lab/routes-extra/manual/moments.py lab/out/moments
  python lab/playtest.py scrap-titans --routes lab/out/moments --seconds 270 --out lab/out/moments-run

The climb is played with real keys, exactly as in lab/routes/scrap-titans.luau. Only the picture is taken from somewhere
else, and without the interface: an arm coming off, the arm landing on you, the strip of a charge, a dizzy foe.
"""
import os, sys

BLOCK = '''
	do -- the manual's camera
		local Run, Capture = game:GetService("RunService"), game:GetService("CaptureService")
		local seen = workspace.CurrentCamera
		Lab.eye = seen.CFrame
		Run:BindToRenderStep("ManualEye", Enum.RenderPriority.Camera.Value + 1, function() Lab.eye = seen.CFrame end)
		local function snap(name)
			local id
			Capture:CaptureScreenshot(function(c) id = c end)
			local e = os.clock() + 4 repeat task.wait() until id or os.clock() > e
			print("LAB_CMD shot " .. name .. " " .. tostring(id))
		end
		Lab.shot = function(name) if string.match(name, "^end") or string.match(name, "^foe") then snap(name) end end
		local hidden = {}
		local function hud(on)
			for _, g in Lab.gui:GetChildren() do
				if g:IsA("ScreenGui") then
					if not on and g.Enabled then hidden[g] = true g.Enabled = false
					elseif on and hidden[g] and g.Name ~= "Tester" then hidden[g] = nil g.Enabled = true end
				end
			end
		end
		local FLAT = Vector3.new(1, 0, 1)
		local function two()
			local a, b
			for _, m in workspace.Mechs:GetChildren() do
				if m:GetAttribute("Climb") and m.PrimaryPart and m.PrimaryPart.Position.Z < 4000 then
					if m:GetAttribute("Owner") == Lab.player.UserId then a = m elseif not m:GetAttribute("Empty") then b = m end
				end
			end
			return a, b
		end
		local shot, rung, turn = nil, 0, 0
		local fov, eye, at = 50, nil, nil
		local function place()
			local a, b = two()
			if a == nil or shot == nil then return end
			local p = a.PrimaryPart.Position
			local q = b and b.PrimaryPart.Position or shot.q or p + a.PrimaryPart.CFrame.LookVector * 40
			shot.q = q
			local way = (q - p) * FLAT
			if way.Magnitude < 1 then way = Vector3.zAxis end
			local dir = way.Unit
			if shot.kind ~= "wide" then shot.dir = shot.dir or dir dir = shot.dir end
			local across = dir:Cross(Vector3.yAxis) * shot.s
			local tall = b and b:GetExtentsSize().Y or 20
			local mine = a:GetExtentsSize().Y
			if shot.kind == "wide" then
				local far = math.max(way.Magnitude * 0.85, tall * 1.45)
				at = (p + q) / 2 * FLAT + Vector3.new(0, tall * 0.42, 0)
				eye = at + across * far - dir * far * 0.25 + Vector3.new(0, tall * 0.1, 0)
				fov = 50
			elseif shot.kind == "bolt" then
				at = p * FLAT + Vector3.new(0, mine * 0.55, 0) + dir * mine * 0.15
				eye = at + dir * mine * 1.25 + across * mine * 1.35 + Vector3.new(0, mine * 0.12, 0)
				fov = 52
			elseif shot.kind == "strip" then
				shot.p, shot.q0 = shot.p or p, shot.q0 or q
				local w = (shot.q0 - shot.p) * FLAT
				local far = math.max(w.Magnitude * 0.95, tall * 1.4)
				at = (shot.p + shot.q0) / 2 * FLAT + Vector3.new(0, tall * 0.25, 0)
				eye = at + across * far * 0.85 - dir * far * 0.55 + Vector3.new(0, far * 0.5, 0)
				fov = 55
			elseif shot.kind == "dizzy" then
				-- he looks where he ran, so the camera goes to his front, with room for the stars over his head
				local high = b and (b:GetAttribute("Cell") or 1) * 6.55 or 20
				shot.front = shot.front or (b and (b.PrimaryPart.CFrame.LookVector * FLAT).Unit or -dir)
				local aside = shot.front:Cross(Vector3.yAxis) * shot.s
				at = q * FLAT + Vector3.new(0, high * 0.62, 0)
				eye = at + shot.front * high * 1.6 + aside * high * 0.75 + Vector3.new(0, high * 0.04, 0)
				fov = 50
			end
		end
		local count = 0
		local function show(kind, seconds)
			if shot == nil then
				hud(false)
				Run:BindToRenderStep("ManualCam", Enum.RenderPriority.Last.Value, function()
					place()
					if eye then seen.CFrame = CFrame.lookAt(eye, at) seen.FieldOfView = fov end
				end)
			end
			turn += 1
			count += 1
			local mine = { kind = kind, s = if (rung + (if kind == "bolt" then 1 else 0)) % 2 == 0 then 1 else -1, ends = os.clock() + seconds, id = count }
			if kind == "strip" or kind == "dizzy" then mine.s = if turn % 2 == 0 then 1 else -1 end
			shot = mine
			task.spawn(function()
				local i = 0
				repeat
					task.wait(0.05)
					i += 1
					snap(string.format("m_%s%d_%02d_%02d", kind, rung, mine.id, i))
				until shot ~= mine or os.clock() > mine.ends
				if shot == mine then
					shot, eye = nil, nil
					Run:UnbindFromRenderStep("ManualCam")
					hud(true)
				end
			end)
		end
		local waiting = {}
		Run.Heartbeat:Connect(function()
			-- just before his arm comes off
			local _, b = two()
			if b == nil or shot or waiting[b] then return end
			for _, p in b:GetChildren() do
				if p:IsA("BasePart") and p:GetAttribute("Socket") == "armR" and (p:GetAttribute("Hp") or 1) < 0.6 then
					waiting[b] = true
					show("wide", 9)
					return
				end
			end
		end)
		game:GetService("ReplicatedStorage"):WaitForChild("Remotes", 20):WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
			if topic ~= "climb" then return end
			rung = p.rung or rung
			if p.event == "torn" and not p.own then task.delay(0.42, function() show("bolt", 2.6) end)
			elseif p.event == "bolt" then local mine = shot if mine then mine.ends = math.min(mine.ends, os.clock() + 0.9) end
			elseif p.event == "charge" then show("strip", 2.6)
			elseif p.event == "dizzy" then show("dizzy", 1.7) end
		end)
	end
'''

here = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(here, "..", "..", "routes", "scrap-titans.luau"), encoding="utf8").read()
for old, new in (
    ("return function(Lab)\n", "return function(Lab)" + BLOCK),
    ("cam.CFrame:PointToObjectSpace(aimAt)", "Lab.eye:PointToObjectSpace(aimAt)"),
    ("both = true", "both = false"),
):
    assert src.count(old) == 1, old
    src = src.replace(old, new)
os.makedirs(sys.argv[1], exist_ok=True)
open(os.path.join(sys.argv[1], "scrap-titans.luau"), "w", encoding="utf8", newline="\n").write(src)
