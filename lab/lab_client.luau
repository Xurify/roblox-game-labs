-- Injected into the lab copy only: mutes audio, captures frames, audits UI, drives input.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local CaptureService = game:GetService("CaptureService")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui", 20)
local cfg = HttpService:JSONDecode(script:FindFirstChild("Config").Value)

-- Mute without touching Sound.Volume, so audits still see the real mix.
local mute = Instance.new("SoundGroup")
mute.Name = "__LabMute"
mute.Volume = 0
mute.Parent = SoundService
local soundLog = {}
local function hush(d: Instance)
	if d:IsA("SoundGroup") and d ~= mute then
		d.Volume = 0
		d:GetPropertyChangedSignal("Volume"):Connect(function()
			if d.Volume ~= 0 then
				d.Volume = 0
			end
		end)
	elseif d:IsA("Wire") and d.TargetInstance and d.TargetInstance:IsA("AudioDeviceOutput") then
		d.TargetInstance = nil
	elseif d:IsA("Sound") then
		if d.SoundGroup == nil then
			d.SoundGroup = mute
		end
		d.Played:Connect(function()
			local e = soundLog[d.SoundId] or { n = 0, loaded = false }
			e.n += 1
			e.loaded = e.loaded or d.IsLoaded
			soundLog[d.SoundId] = e
			task.delay(2, function()
				e.loaded = e.loaded or d.IsLoaded
			end)
		end)
	end
end
for _, d in game:GetDescendants() do
	pcall(hush, d)
end
game.DescendantAdded:Connect(function(d)
	pcall(hush, d)
end)

-- Keep hidden Studio playtests from calling Win32 ClipCursor across winsta0.
if not cfg.allowMouseLock then
	local function unlockMouse()
		if UIS.MouseBehavior ~= Enum.MouseBehavior.Default then
			UIS.MouseBehavior = Enum.MouseBehavior.Default
		end
	end
	pcall(unlockMouse)
	UIS:GetPropertyChangedSignal("MouseBehavior"):Connect(function()
		task.defer(pcall, unlockMouse)
	end)
	RunService:BindToRenderStep("__LabUnlockMouse", Enum.RenderPriority.Last.Value + 1, function()
		pcall(unlockMouse)
	end)
end

-- Multiplayer smoke run (mp.py): report what this client sees, take no pictures, never end the test.
if cfg.players then
	local frames = 0
	RunService.RenderStepped:Connect(function()
		frames += 1
	end)
	local driver = script:FindFirstChild("Driver")
	if driver then
		task.spawn(function()
			require(driver)({
				player = player,
				log = function(...)
					print("LAB_MP", player.Name, ...)
				end,
			})
		end)
	end
	while true do
		local before = frames
		task.wait(8)
		local ps = {}
		for _, p in Players:GetPlayers() do
			local c = p.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			table.insert(ps, string.format("%s@%s", p.Name, r and tostring(r.Position // 1) or "nil"))
		end
		print("LAB_MP", player.Name, "things", #workspace:GetDescendants(), "fps", (frames - before) // 8, table.concat(ps, " | "))
	end
end

local Lab = {}
Lab.player = player
Lab.gui = pg
Lab.cfg = cfg
local t0 = os.clock()
function Lab.time(): number
	return os.clock() - t0
end
function Lab.log(...)
	local t = {}
	for i = 1, select("#", ...) do
		t[i] = tostring((select(i, ...)))
	end
	print("LAB_LOG " .. string.format("%.1f ", Lab.time()) .. table.concat(t, " "))
end
function Lab.wait(s: number)
	task.wait(s)
end
function Lab.shot(name: string)
	local done, id = false, nil
	CaptureService:CaptureScreenshot(function(contentId)
		id = contentId
		done = true
	end)
	local s = os.clock()
	while not done and os.clock() - s < 8 do
		task.wait()
	end
	if not id then
		Lab.log("shot failed (no capture)", name)
		return
	end
	local vp = workspace.CurrentCamera.ViewportSize
	local top = GuiService.TopbarInset
	local list = false
	pcall(function()
		list = game:GetService("StarterGui"):GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
	end)
	print(string.format("LAB_CMD shot %s %s %d %d %d %d %d %d", (string.gsub(name, "%s", "_")), tostring(id), vp.X, vp.Y, top.Min.X, top.Height, list and 1 or 0, UIS.TouchEnabled and 1 or 0))
	task.wait(0.25)
end
-- Real OS-level input, posted to the hidden Studio window by the runner.
local vpOff = nil
function Lab.key(name: string, hold: number?)
	print("LAB_CMD key " .. name .. " " .. (hold or 0.08))
	task.wait((hold or 0.08) + 0.25)
end
function Lab.keyDown(name: string)
	print("LAB_CMD keydown " .. name)
	task.wait(0.15)
end
function Lab.keyUp(name: string)
	print("LAB_CMD keyup " .. name)
	task.wait(0.15)
end
function Lab.clickAt(x: number, y: number, hold: number?)
	local vp = workspace.CurrentCamera.ViewportSize
	print(string.format("LAB_CMD click %.3f %.1f %.1f %.1f %.1f", hold or 0.08, x, y, vp.X, vp.Y))
	task.wait((hold or 0.08) + 0.35)
end
function Lab.click(target: any, hold: number?): boolean
	local o = target
	if type(target) == "string" then
		o = Lab.find(target)
	end
	if not o then
		Lab.log("click: not found", tostring(target))
		return false
	end
	local inset = GuiService:GetGuiInset()
	local sg = o:FindFirstAncestorWhichIsA("ScreenGui")
	local p = o.AbsolutePosition + o.AbsoluteSize / 2
	if sg then
		p += inset
	end
	Lab.clickAt(p.X, p.Y, hold)
	return true
end
local function shown(o: Instance): boolean
	local n: Instance? = o
	while n and n ~= pg do
		if n:IsA("GuiObject") and not n.Visible then
			return false
		end
		if n:IsA("LayerCollector") and not n.Enabled then
			return false
		end
		if n:IsA("CanvasGroup") and n.GroupTransparency > 0.95 then
			return false
		end
		n = n.Parent
	end
	return n == pg
end
Lab.shown = shown
-- Finds a visible GuiObject by exact Name, or by visible text (case-insensitive substring).
function Lab.find(q: string): GuiObject?
	local lq = string.lower(q)
	local byText
	for _, d in pg:GetDescendants() do
		if d:IsA("GuiObject") and shown(d) then
			if d.Name == q then
				return d
			end
			if not byText and (d:IsA("TextButton") or d:IsA("TextLabel")) and string.find(string.lower(d.ContentText), lq, 1, true) then
				byText = d
			end
		end
	end
	if byText and not byText:IsA("GuiButton") then
		return byText:FindFirstAncestorWhichIsA("GuiButton") or byText
	end
	return byText
end
local function clipRect(o: GuiObject)
	local x0, y0 = o.AbsolutePosition.X, o.AbsolutePosition.Y
	local x1, y1 = x0 + o.AbsoluteSize.X, y0 + o.AbsoluteSize.Y
	local n: Instance? = o.Parent
	while n and n:IsA("GuiObject") do
		if n.ClipsDescendants then
			x0 = math.max(x0, n.AbsolutePosition.X)
			y0 = math.max(y0, n.AbsolutePosition.Y)
			x1 = math.min(x1, n.AbsolutePosition.X + n.AbsoluteSize.X)
			y1 = math.min(y1, n.AbsolutePosition.Y + n.AbsoluteSize.Y)
		end
		n = n.Parent
	end
	return x0, y0, x1, y1
end
-- Mechanical UI lint: small touch targets, clipped text, off-screen, top-bar collisions, overlaps.
function Lab.audit(tag: string)
	local vp = workspace.CurrentCamera.ViewportSize
	local inset = GuiService:GetGuiInset()
	local top = GuiService.TopbarInset
	local issues = {}
	local function add(s)
		if #issues < 40 then
			table.insert(issues, s)
		end
	end
	local btns, texts = {}, {}
	for _, d in pg:GetDescendants() do
		if d:IsA("GuiObject") and d:FindFirstAncestorWhichIsA("ScreenGui") and shown(d) and d.AbsoluteSize.X > 1 and d.AbsoluteSize.Y > 1 then
			local x0, y0, x1, y1 = clipRect(d)
			y0 += inset.Y
			y1 += inset.Y
			if x1 - x0 > 2 and y1 - y0 > 2 then
				local isText = (d:IsA("TextLabel") or d:IsA("TextButton")) and d.TextTransparency < 0.9 and d.ContentText ~= ""
				if d:IsA("GuiButton") and d.Active then
					table.insert(btns, { d, x0, y0, x1, y1 })
					if (x1 - x0 < 43.5 or y1 - y0 < 43.5) and not d:GetAttribute("LabIgnore") then
						add(string.format("SMALL %s %dx%d", d:GetFullName(), x1 - x0, y1 - y0))
					end
				end
				if isText then
					table.insert(texts, { d, x0, y0, x1, y1 })
					if not d.TextFits then
						add(string.format("TEXT_CLIPPED %s '%s' size=%d", d:GetFullName(), string.sub(d.ContentText, 1, 40), d.TextSize))
					end
					local px = d.TextBounds.Y / math.max(1, select(2, string.gsub(d.ContentText, "\n", "")) + 1)
					if px < 10.5 then
						add(string.format("TEXT_TINY %s '%s' ~%dpx", d:GetFullName(), string.sub(d.ContentText, 1, 30), px))
					end
				end
				if isText or d:IsA("GuiButton") then
					if x0 < -2 or y0 < -2 or x1 > vp.X + 2 or y1 > vp.Y + 2 then
						add(string.format("OFFSCREEN %s (%d,%d)-(%d,%d) vp=%dx%d", d:GetFullName(), x0, y0, x1, y1, vp.X, vp.Y))
					end
					-- Roblox's own top-left buttons live in y<inset, x<TopbarInset.Min.X
					if y0 < inset.Y - 4 and x0 < top.Min.X - 2 then
						add(string.format("UNDER_TOPBAR %s at (%d,%d) topbar free from x=%d", d:GetFullName(), x0, y0, top.Min.X))
					end
				end
			end
		end
	end
	for i = 1, #btns do
		for j = i + 1, #btns do
			local a, b = btns[i], btns[j]
			if not a[1]:IsDescendantOf(b[1]) and not b[1]:IsDescendantOf(a[1]) then
				local ox = math.min(a[4], b[4]) - math.max(a[2], b[2])
				local oy = math.min(a[5], b[5]) - math.max(a[3], b[3])
				if ox > 6 and oy > 6 then
					local sa, sb = a[1]:FindFirstAncestorWhichIsA("ScreenGui"), b[1]:FindFirstAncestorWhichIsA("ScreenGui")
					local full = (a[4] - a[2] > vp.X * 0.9) or (b[4] - b[2] > vp.X * 0.9)
					if not full then
						add(string.format("OVERLAP %s x %s (%s/%s)", a[1]:GetFullName(), b[1]:GetFullName(), sa and sa.DisplayOrder or 0, sb and sb.DisplayOrder or 0))
					end
				end
			end
		end
	end
	-- Text that collides with something in another branch of the UI. Uses drawn text bounds, not label boxes.
	local function drawn(e)
		local d = e[1]
		local b = d.TextBounds
		local ax = d.TextXAlignment == Enum.TextXAlignment.Left and 0 or d.TextXAlignment == Enum.TextXAlignment.Right and 1 or 0.5
		local ay = d.TextYAlignment == Enum.TextYAlignment.Top and 0 or d.TextYAlignment == Enum.TextYAlignment.Bottom and 1 or 0.5
		local x = d.AbsolutePosition.X + (d.AbsoluteSize.X - b.X) * ax
		local y = d.AbsolutePosition.Y + inset.Y + (d.AbsoluteSize.Y - b.Y) * ay
		return math.max(e[2], x), math.max(e[3], y), math.min(e[4], x + b.X), math.min(e[5], y + b.Y)
	end
	local function order(o)
		local sg = o:FindFirstAncestorWhichIsA("ScreenGui")
		return sg and sg.DisplayOrder or 0
	end
	local seen = {}
	for i, t in texts do
		local ax0, ay0, ax1, ay1 = drawn(t)
		for _, set in { btns, texts } do
			for j, b in set do
				if b[1] ~= t[1] and not (set == texts and j <= i) and not t[1]:IsDescendantOf(b[1]) and not b[1]:IsDescendantOf(t[1]) and order(t[1]) == order(b[1]) then
					local bx0, by0, bx1, by1 = b[2], b[3], b[4], b[5]
					if set == texts then
						bx0, by0, bx1, by1 = drawn(b)
					end
					local ox, oy = math.min(ax1, bx1) - math.max(ax0, bx0), math.min(ay1, by1) - math.max(ay0, by0)
					local big = (bx1 - bx0) > vp.X * 0.9
					local key = t[1]:GetFullName() .. b[1]:GetFullName()
					if ox > 5 and oy > 4 and not big and not seen[key] then
						seen[key] = true
						add(string.format("TEXT_OVERLAP '%s' x %s '%s'", string.sub(t[1].ContentText, 1, 26), b[1]:GetFullName(), set == texts and string.sub(b[1].ContentText, 1, 26) or ""))
					end
				end
			end
		end
	end
	local okL, listOn = pcall(function()
		return game:GetService("StarterGui"):GetCoreGuiEnabled(Enum.CoreGuiType.PlayerList)
	end)
	if okL and listOn and not UIS.TouchEnabled then
		add("PLAYERLIST Roblox's player list is still enabled and covers the top-right corner")
	end
	Lab.log(string.format("AUDIT %s vp=%dx%d buttons=%d texts=%d issues=%d", tag, vp.X, vp.Y, #btns, #texts, #issues))
	for _, s in issues do
		print("LAB_AUDIT " .. tag .. " " .. s)
	end
end
function Lab.fps(seconds: number): number
	local n, s = 0, os.clock()
	while os.clock() - s < seconds do
		RunService.RenderStepped:Wait()
		n += 1
	end
	return n / (os.clock() - s)
end
-- Free camera for beauty shots: Lab.cam(eye, target, fov); Lab.cam() restores.
local prevType, prevFov
function Lab.cam(eye: Vector3?, target: Vector3?, fov: number?)
	local cam = workspace.CurrentCamera
	RunService:UnbindFromRenderStep("__LabCam")
	if not eye then
		if prevType then
			cam.CameraType = prevType
			cam.FieldOfView = prevFov
		end
		return
	end
	prevType = prevType or cam.CameraType
	prevFov = prevFov or cam.FieldOfView
	RunService:BindToRenderStep("__LabCam", Enum.RenderPriority.Last.Value, function()
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(eye :: Vector3, target :: Vector3)
		cam.FieldOfView = fov or 70
	end)
	task.wait(0.3)
end
function Lab.root(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function Lab.finish()
	local list = {}
	for id, e in soundLog do
		table.insert(list, string.format("%s x%d%s", id, e.n, e.loaded and "" or " NOT_LOADED"))
	end
	table.sort(list)
	for _, s in list do
		print("LAB_SOUND " .. s)
	end
	Lab.log("finished; parts=" .. #workspace:GetDescendants() .. " fps=" .. string.format("%.0f", Lab.fps(1)))
	print("LAB_CMD end")
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end
local driver = script:FindFirstChild("Driver")
local ok, err = pcall(function()
	if driver then
		(require :: any)(driver)(Lab)
	else
		for _, t in cfg.shots do
			while Lab.time() < t do
				task.wait()
			end
			Lab.shot("t" .. t)
			Lab.audit("t" .. t)
		end
	end
end)
if not ok then
	print("LAB_DRIVER_ERR " .. tostring(err))
end
Lab.finish()
