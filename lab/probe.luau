-- Automatic playtest probe. Runs beside any driver and writes down what a player would complain about:
-- small text, text on text, text under a panel, a covered middle of the screen, something in front of the
-- camera, a hidden character, stalls, silence and over-repeated sounds. No agent has to look at anything.
-- playtest.py wraps a driver with this file; `start(Lab)` begins sampling and returns the report function.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local STEP = 0.5
local MIN_PX = 15.5 -- at 1600x900; phones use 11.5
local NEAR = 7

return function(Lab: any)
	local player = Players.LocalPlayer
	local pg = Lab.gui
	local touch = game:GetService("UserInputService").TouchEnabled
	local minPx = if touch then 11.5 else MIN_PX
	local found: { [string]: { [string]: { s: number, at: number, note: string? } } } = {}
	local function hit(kind: string, key: string, note: string?)
		local k = found[kind] or {}
		found[kind] = k
		local e = k[key]
		if e then
			e.s += STEP
		else
			k[key] = { s = STEP, at = Lab.time(), note = note }
		end
	end
	local samples, playing, busyUntil = 0, 0, 0
	local covered, hidden, near = 0, 0, 0
	local overlapS, tinyS = 0, 0
	local ranProbe, unread = false, 0

	-- parts a normal raycast cannot see
	local ghosts: { [BasePart]: boolean } = {}
	local function track(d: Instance)
		if d:IsA("BasePart") and not d.CanQuery then
			ghosts[d] = true
		end
	end
	for _, d in workspace:GetDescendants() do
		track(d)
	end
	workspace.DescendantAdded:Connect(function(d)
		task.defer(track, d)
	end)
	workspace.DescendantRemoving:Connect(function(d)
		ghosts[d :: any] = nil
	end)

	local function owner(i: Instance): string
		local names = { i.Name }
		local n = i.Parent
		while n and n ~= workspace and #names < 3 do
			table.insert(names, 1, n.Name)
			n = n.Parent
		end
		return table.concat(names, ".")
	end
	local function solid(i: Instance): boolean
		if i:IsA("Terrain") then
			return true
		end
		return i:IsA("BasePart") and i.Transparency < 0.5 and i.LocalTransparencyModifier < 0.5
	end
	-- Merged sculpts: the box can span a whole arena, so test the real surface. Each mesh is read once and turned
	-- into a set of filled cells (0.5 to 2.5 studs); until that is done the sculpt counts as empty.
	local AssetService = game:GetService("AssetService")
	local CELL_MAX, shapes, queue, working = 2.5, {} :: { [any]: any }, {}, false
	local function shapeOf(p: MeshPart): any
		local ok, key = pcall(function()
			local c = (p :: any).MeshContent
			return c.Object or (c.Uri ~= nil and c.Uri ~= "" and c.Uri) or p
		end)
		local k = if ok then key else p
		if shapes[k] == nil then
			shapes[k] = false
			table.insert(queue, { k = k, p = p })
		end
		return shapes[k]
	end
	local function readShape(p: MeshPart): any
		local em
		for _ = 1, 4 do
			local ok, r = pcall(function()
				return (AssetService :: any):CreateEditableMeshAsync((p :: any).MeshContent)
			end)
			if ok and r then
				em = r
				break
			end
			task.wait(0.5)
		end
		if not em then
			return nil
		end
		local size = em:GetSize()
		local cell = math.clamp(math.max(size.X, size.Y, size.Z) / 150, 0.5, CELL_MAX)
		local set, t = {}, os.clock()
		local at = {}
		for _, v in em:GetVertices() do
			at[v] = em:GetPosition(v)
		end
		for _, f in em:GetFaces() do
			local v = em:GetFaceVertices(f)
			local a, b, c = at[v[1]], at[v[2]], at[v[3]]
			if a and b and c then
				local n = math.clamp(
					math.ceil(math.max((b - a).Magnitude, (c - a).Magnitude, (c - b).Magnitude) / cell * 1.3),
					1,
					200
				)
				for i = 0, n do
					for j = 0, n - i do
						local q = a + (b - a) * (i / n) + (c - a) * (j / n)
						set[Vector3.new(q.X // cell, q.Y // cell, q.Z // cell)] = true
					end
				end
			end
			if os.clock() - t > 0.003 then
				ranProbe = true
				task.wait()
				t = os.clock()
			end
		end
		em:Destroy()
		return { set = set, cell = cell, size = size }
	end
	local function readQueue()
		if working then
			return
		end
		working = true
		task.spawn(function()
			while #queue > 0 do
				local e = table.remove(queue, 1) :: any
				busyUntil = math.max(busyUntil, os.clock() + 0.3)
				local ok, r = pcall(readShape, e.p)
				shapes[e.k] = if ok and r then r else nil
				if not (ok and r) then
					shapes[e.k] = { set = {}, cell = 1, size = Vector3.one }
					unread += 1
				end
			end
			working = false
		end)
	end
	-- first filled cell between two distances, in the part's own space
	local function inShape(p: MeshPart, o: Vector3, d: Vector3, t0: number, t1: number): number?
		local g = shapeOf(p)
		if not g then
			readQueue()
			return nil
		end
		local k = Vector3.new(g.size.X / p.Size.X, g.size.Y / p.Size.Y, g.size.Z / p.Size.Z)
		local set, cell = g.set, g.cell
		local a, step = o * k, d * k
		local t, by = t0 + 0.2, cell * 0.6 / math.max(step.Magnitude, 1e-4)
		while t < t1 do
			local q = a + step * t
			if set[Vector3.new(q.X // cell, q.Y // cell, q.Z // cell)] then
				return t
			end
			t += by
		end
		return nil
	end
	-- first solid thing on a ray, including parts with CanQuery off
	local function cast(
		from: Vector3,
		dir: Vector3,
		len: number,
		skip: Instance?,
		close: { BasePart }
	): (Instance?, number)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local ex: { Instance } = if skip then { skip } else {}
		local best, bestD = nil :: Instance?, len
		for _ = 1, 8 do
			params.FilterDescendantsInstances = ex
			local r = workspace:Raycast(from, dir * len, params)
			if not r then
				break
			end
			if solid(r.Instance) then
				best, bestD = r.Instance, r.Distance
				break
			end
			table.insert(ex, r.Instance)
		end
		for _, p in close do
			if not (skip and p:IsDescendantOf(skip)) then
				local o, d = p.CFrame:PointToObjectSpace(from), p.CFrame:VectorToObjectSpace(dir)
				local h = p.Size / 2
				local t0, t1 = 0, bestD
				for _, a in { "X", "Y", "Z" } do
					local oo, dd, hh = (o :: any)[a], (d :: any)[a], (h :: any)[a]
					if math.abs(dd) < 1e-5 then
						if math.abs(oo) > hh then
							t1 = -1
						end
					else
						local a0, a1 = (-hh - oo) / dd, (hh - oo) / dd
						t0, t1 = math.max(t0, math.min(a0, a1)), math.min(t1, math.max(a0, a1))
					end
				end
				if t1 > t0 and t0 < bestD then
					if p:IsA("MeshPart") then
						local t = inShape(p, o, d, t0, t1)
						if t then
							best, bestD = p, t
						end
					else
						best, bestD = p, t0
					end
				end
			end
		end
		return best, bestD
	end

	-- the ship, mech or cart the player rides: a small model round the character that moves with them
	local seenAt: { [Instance]: Vector3 } = {}
	local function ride(i: Instance): boolean
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local m, top = i:FindFirstAncestorWhichIsA("Model"), nil :: Model?
		while m and m ~= workspace do
			top = m
			m = m:FindFirstAncestorWhichIsA("Model")
		end
		if not top or not root then
			return false
		end
		local cf, size = top:GetBoundingBox()
		if size.Magnitude > 160 then
			return false
		end
		local o = cf:PointToObjectSpace(root.Position)
		if math.abs(o.X) > size.X / 2 + 4 or math.abs(o.Y) > size.Y / 2 + 6 or math.abs(o.Z) > size.Z / 2 + 4 then
			return false
		end
		seenAt[top] = seenAt[top] or cf.Position
		return (seenAt[top] - cf.Position).Magnitude > 3
	end
	local rideFill, rideN = 0, 0

	local function fade(o: Instance): number
		local a, n = 1, o.Parent
		while n and n ~= pg do
			if n:IsA("CanvasGroup") then
				a *= 1 - n.GroupTransparency
			end
			n = n.Parent
		end
		return a
	end
	local function isText(d: Instance): boolean
		return (d:IsA("TextLabel") or d:IsA("TextButton"))
			and (d :: any).TextTransparency < 0.6
			and string.find((d :: any).ContentText, "%w") ~= nil
			and not string.find(string.lower((d :: any).FontFace.Family), "icon") -- icon fonts store the picture's name as text
	end
	local function words(d: any): boolean
		local t = string.gsub(d.ContentText, "%s", "")
		if (utf8.len(t) or #t) <= 2 then
			return false
		end
		local n: Instance? = d
		for _ = 1, 3 do
			if
				n
				and (
					string.find(n.Name, "^Key")
					or string.find(n.Name, "^Cap$")
					or string.find(n.Name, "^Kbd")
					or string.find(n.Name, "^Test")
				)
			then
				return false
			end
			n = n and n.Parent
		end
		return true
	end
	local function px(d: any): number
		local b = d.TextBounds.Y
		if d.TextScaled then
			return b / (select(2, string.gsub(d.ContentText, "\n", "")) + 1)
		end
		local lines = math.max(1, math.round(b / math.max(1, d.TextSize)))
		return b / lines
	end
	local function drawn(d: any, ox: number, oy: number): (number, number, number, number)
		local b = d.TextBounds
		local ax = d.TextXAlignment == Enum.TextXAlignment.Left and 0
			or d.TextXAlignment == Enum.TextXAlignment.Right and 1
			or 0.5
		local ay = d.TextYAlignment == Enum.TextYAlignment.Top and 0
			or d.TextYAlignment == Enum.TextYAlignment.Bottom and 1
			or 0.5
		local x = ox + (d.AbsoluteSize.X - b.X) * ax
		local y = oy + (d.AbsoluteSize.Y - b.Y) * ay
		return x, y, x + b.X, y + b.Y
	end
	local function clipped(d: Instance, x0: number, y0: number, x1: number, y1: number): boolean
		local n = d.Parent
		while n and n:IsA("GuiObject") do
			if n.ClipsDescendants then
				local p, s = n.AbsolutePosition, n.AbsoluteSize
				if x1 < p.X or y1 < p.Y or x0 > p.X + s.X or y0 > p.Y + s.Y then
					return true
				end
			end
			n = n.Parent
		end
		return false
	end
	local function say(d: any): string
		return string.sub((string.gsub(d.ContentText, "[%c]", " ")), 1, 28)
	end
	local function where(d: Instance): string
		local p = d.Parent
		return (p and p.Name .. "." or "") .. d.Name
	end

	-- pictures of flagged moments, so a reader can check a claim without playing
	local shots, lastShot, shooting = {}, -99, false
	local function snap(kind: string)
		if shooting or (shots[kind] or 0) >= 2 or Lab.time() - lastShot < 5 then
			return
		end
		shots[kind] = (shots[kind] or 0) + 1
		lastShot, shooting = Lab.time(), true
		busyUntil = os.clock() + 1.5
		task.spawn(function()
			Lab.shot(string.format("flag_%s_%d", kind, Lab.time() // 1))
			shooting = false
			busyUntil = os.clock() + 0.5
		end)
	end

	local function sample()
		local cam = workspace.CurrentCamera
		local vp = cam.ViewportSize
		local inset = GuiService:GetGuiInset()
		samples += 1
		-- 1. how much of the middle is covered, and by what
		local n, c, by = 0, 0, {}
		for ix = 0, 6 do
			for iy = 0, 4 do
				local x, y = vp.X * (0.27 + 0.46 * ix / 6), vp.Y * (0.24 + 0.46 * iy / 4)
				n += 1
				for _, o in pg:GetGuiObjectsAtPosition(x - inset.X, y - inset.Y) do
					local op = false
					local soft = string.lower(o.Name)
					if
						string.find(soft, "glow")
						or string.find(soft, "ray")
						or string.find(soft, "shine")
						or string.find(soft, "halo")
					then
						op = false -- light, not a cover: the box is big and the picture nearly empty
					elseif o:IsA("ImageLabel") or o:IsA("ImageButton") then
						op = o.BackgroundTransparency < 0.4
							or (o.ImageTransparency < 0.3 and o.AbsoluteSize.X < vp.X * 0.8)
					elseif o:IsA("ViewportFrame") then
						op = true
					else
						op = o.BackgroundTransparency < 0.4
						if not op and isText(o) then
							-- the letters, not the wide box they stand in
							local x0, y0, x1, y1 = drawn(o :: any, o.AbsolutePosition.X, o.AbsolutePosition.Y)
							local gx, gy = x - inset.X, y - inset.Y
							op = gx >= x0 and gx <= x1 and gy >= y0 and gy <= y1
						end
					end
					if op and fade(o) > 0.6 then
						c += 1
						local sg = o:FindFirstAncestorWhichIsA("ScreenGui")
						local k = (sg and sg.Name .. "/" or "") .. where(o)
						by[k] = (by[k] or 0) + 1
						break
					end
				end
			end
		end
		local share = c / n
		local menu = share > 0.6 or cam.CameraType == Enum.CameraType.Scriptable and share > 0.4
		if not menu then
			playing += 1
			if share >= 0.12 then
				covered += 1
				local top, m = "", 0
				for k, v in by do
					if v > m then
						top, m = k, v
					end
				end
				hit("cover", top, string.format("%d%% of the middle", share * 100))
				if share >= 0.2 then
					snap("cover")
				end
			end
		end
		-- 2. text
		local items = {}
		for _, d in pg:GetDescendants() do
			if isText(d) and Lab.shown(d) then
				local t = d :: any
				local gui = d:FindFirstAncestorWhichIsA("LayerCollector")
				if gui and gui:IsA("ScreenGui") and fade(d) > 0.6 then
					local x0, y0, x1, y1 = drawn(t, t.AbsolutePosition.X, t.AbsolutePosition.Y)
					if
						x1 > 0
						and y1 > -inset.Y
						and x0 < vp.X
						and y0 < vp.Y - inset.Y
						and not clipped(d, x0, y0, x1, y1)
					then
						table.insert(
							items,
							{ d = d, x0 = x0, y0 = y0, x1 = x1, y1 = y1, o = gui.DisplayOrder, hud = true }
						)
						if x0 < -3 or y0 < -inset.Y - 3 or x1 > vp.X + 3 or y1 > vp.Y - inset.Y + 3 then
							hit("offscreen", say(d), where(d))
						end
						-- letters taller than their box are still drawn whole unless something clips or shortens them
						if
							not t.TextFits
							and (t.TextWrapped or t.ClipsDescendants or t.TextTruncate ~= Enum.TextTruncate.None)
						then
							hit("cut", say(d), where(d))
						end
					end
				end
			end
		end
		local boards = {}
		for _, root in { workspace :: Instance, pg } do
			for _, b in root:GetDescendants() do
				if b:IsA("BillboardGui") and b.Enabled then
					local a: any = b.Adornee or b.Parent
					if a and (a:IsA("BasePart") or a:IsA("Attachment") or a:IsA("Model")) then
						local at = if a:IsA("BasePart")
							then a.Position
							elseif a:IsA("Attachment") then a.WorldPosition
							else a:GetPivot().Position
						at += b.StudsOffsetWorldSpace + cam.CFrame:VectorToWorldSpace(b.StudsOffset)
						local dist = (at - cam.CFrame.Position).Magnitude
						local v, on = cam:WorldToViewportPoint(at)
						if on and dist < b.MaxDistance then
							table.insert(boards, { b = b, at = at, v = v, dist = dist })
						end
					end
				end
			end
		end
		for _, e in boards do
			local b: BillboardGui = e.b
			local seen: boolean? = nil
			for _, d in b:GetDescendants() do
				if
					isText(d)
					and (d :: any).Visible
					and (not d.Parent:IsA("GuiObject") or (d.Parent :: any).Visible)
				then
					if seen == nil then
						if b.AlwaysOnTop then
							seen = true
						else
							local dir = e.at - cam.CFrame.Position
							local p = RaycastParams.new()
							p.FilterDescendantsInstances = { b.Adornee or b.Parent }
							seen = workspace:Raycast(cam.CFrame.Position, dir * 0.97, p) == nil
						end
					end
					if seen then
						local t = d :: any
						local s = b.AbsoluteSize
						local lx, ly =
							e.v.X - inset.X - s.X / 2 + b.SizeOffset.X * s.X,
							e.v.Y - inset.Y - s.Y / 2 - b.SizeOffset.Y * s.Y
						local rel = t.AbsolutePosition - b.AbsolutePosition
						local x0, y0, x1, y1 = drawn(t, lx + rel.X, ly + rel.Y)
						table.insert(
							items,
							{ d = d, x0 = x0, y0 = y0, x1 = x1, y1 = y1, o = -1, world = b, dist = e.dist }
						)
					end
				end
			end
		end
		local anyTiny, anyOver = false, false
		for _, i in items do
			local p = px(i.d)
			if p < minPx and p > 5 and words(i.d) and (not i.world or i.dist < 90) then
				anyTiny = true
				hit(i.hud and "small" or "smallWorld", say(i.d), string.format("%d px %s", p, where(i.d)))
			end
		end
		for a = 1, #items do
			for b = a + 1, #items do
				local A, B = items[a], items[b]
				local ox, oy = math.min(A.x1, B.x1) - math.max(A.x0, B.x0), math.min(A.y1, B.y1) - math.max(A.y0, B.y0)
				if
					ox > 5
					and oy > 4
					and not (A.world and A.world == B.world)
					and (words(A.d) or words(B.d))
					and not (menu and A.o ~= B.o)
				then
					local small = math.min((A.x1 - A.x0) * (A.y1 - A.y0), (B.x1 - B.x0) * (B.y1 - B.y0))
					local same = say(A.d) == say(B.d) -- drop shadows are the same words twice
					local under = A.hud and B.hud and A.o ~= B.o and menu
					if ox * oy > small * 0.2 and not same and not under then
						anyOver = true
						hit(
							A.hud and B.hud and "textOnText" or "labelPile",
							say(A.d) .. " x " .. say(B.d),
							where(A.d) .. " x " .. where(B.d)
						)
					end
				end
			end
		end
		if anyOver then
			overlapS += 1
			snap("overlap")
		end
		if anyTiny then
			tinyS += 1
		end
		-- 3. HUD text lying under another panel
		if not menu then
			for _, i in items do
				if i.hud and words(i.d) then
					local list = pg:GetGuiObjectsAtPosition((i.x0 + i.x1) / 2, (i.y0 + i.y1) / 2)
					local at = table.find(list, i.d :: any)
					if at then
						for k = 1, at - 1 do
							local o = list[k]
							if
								o.BackgroundTransparency < 0.3
								and not o:IsDescendantOf(i.d)
								and not i.d:IsDescendantOf(o)
								and fade(o) > 0.7
								and o.AbsoluteSize.X > 8
								and o.AbsoluteSize.Y > 8
							then
								hit("under", say(i.d), "under " .. where(o))
								snap("under")
								break
							end
						end
					end
				end
			end
		end
		if menu then
			return
		end
		-- 4. the camera
		local eye = cam.CFrame.Position
		local close = {}
		for p in ghosts do
			local d = (p.Position - eye).Magnitude - p.Size.Magnitude / 2
			if d < 90 and p.Transparency < 0.5 and p.LocalTransparencyModifier < 0.5 then
				table.insert(close, p)
			end
		end
		local lens = {}
		-- A cockpit is meant to be around the lens: a game says so by naming its folder in workspace "Cab".
		local cab = workspace:FindFirstChild("Cab")
		for _, p in close do
			if not (cab and p:IsDescendantOf(cab)) and (p.Position - eye).Magnitude - p.Size.Magnitude / 2 < NEAR then
				table.insert(lens, p)
			end
		end
		local char = player.Character
		local hits, total, names = 0, 0, {}
		for ix = 0, 8 do
			for iy = 0, 4 do
				local r = cam:ViewportPointToRay(vp.X * (0.06 + 0.88 * ix / 8), vp.Y * (0.08 + 0.7 * iy / 4))
				total += 1
				local what = cast(r.Origin, r.Direction.Unit, NEAR, nil, lens)
				if what then
					hits += 1
					local k = if char and what:IsDescendantOf(char) then "own character" else owner(what)
					names[k] = (names[k] or 0) + 1
				end
			end
		end
		if hits / total > 0.22 then
			near += 1
			local top, m = "", 0
			for k, v in names do
				if v > m then
					top, m = k, v
				end
			end
			hit("lens", top, string.format("%d%% of the view within %d studs", hits / total * 100, NEAR))
			snap("lens")
		end
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local head = root.Position + Vector3.new(0, 1.2, 0)
			local v, on = cam:WorldToViewportPoint(head)
			local dir = head - eye
			if on and dir.Magnitude > 3 and dir.Magnitude < 120 and v.Z > 0 then
				local what = cast(eye, dir.Unit, dir.Magnitude - 1.5, char, close)
				if what and ride(what) then
					local h = 0
					for ix = 0, 4 do
						for iy = 0, 4 do
							local r = cam:ViewportPointToRay(vp.X * (0.3 + 0.1 * ix), vp.Y * (0.25 + 0.1 * iy))
							local w = cast(r.Origin, r.Direction.Unit, 90, char, close)
							h += if w and ride(w) then 1 else 0
						end
					end
					rideFill += h / 25
					rideN += 1
					if h / 25 > 0.5 then
						hit("ride", owner(what), string.format("%d%% of the middle", h * 4))
						snap("ride")
					end
				elseif what then
					hidden += 1
					hit("hidden", owner(what), string.format("%d studs in front", dir.Magnitude))
					snap("hidden")
				end
			end
		end
	end

	-- frames
	local frames, sum, stalls, worst, slow = 0, 0, {}, 0, 0
	local began = Lab.time()
	RunService.RenderStepped:Connect(function(dt)
		if ranProbe then
			ranProbe = false
			return
		end
		if os.clock() < busyUntil or Lab.time() - began < 6 then
			return
		end
		frames += 1
		sum += dt
		worst = math.max(worst, dt)
		if dt > 0.024 then
			slow += 1
		end
		if dt > 0.1 then
			table.insert(stalls, string.format("%ds:%dms", Lab.time(), dt * 1000))
		end
	end)
	-- sounds
	local plays: { [string]: number }, burst: { [string]: { number } } = {}, {}
	local loud: { [string]: number } = {}
	local starts, lastStart, gap, gapAt = 0, Lab.time(), 0, 0
	local function ear(d: Instance)
		if d:IsA("Sound") then
			d.Played:Connect(function()
				if d.Volume < 0.02 then
					return
				end
				local now = Lab.time()
				task.spawn(function()
					local top, t0 = 0, os.clock()
					while d.Parent and os.clock() - t0 < 1 do
						top = math.max(top, d.PlaybackLoudness / 1000 * d.Volume)
						task.wait()
					end
					loud[d.SoundId] = math.max(loud[d.SoundId] or 0, top)
				end)
				local id = d.Name .. " " .. string.sub(d.SoundId, -28)
				plays[id] = (plays[id] or 0) + 1
				starts += 1
				if now - lastStart > gap then
					gap, gapAt = now - lastStart, lastStart
				end
				lastStart = now
			end)
		end
	end
	for _, d in game:GetDescendants() do
		pcall(ear, d)
	end
	game.DescendantAdded:Connect(function(d)
		pcall(ear, d)
	end)
	local _ = burst

	local stop, errs = false, 0
	task.spawn(function()
		while not stop do
			local t = os.clock()
			local ok, e = pcall(sample)
			ranProbe = true
			if not ok then
				errs += 1
				if errs <= 3 then
					Lab.log("PROBE_ERR", e)
				end
			end
			task.wait(math.max(0.1, STEP - (os.clock() - t)))
		end
	end)

	return function()
		stop = true
		local function out(...)
			print("LAB_PROBE " .. string.format(...))
		end
		local secs = Lab.time() - began
		out("time|%.0f|%d|%d|%d", secs, samples, playing, unread)
		out(
			"frames|%.1f|%.1f|%.0f|%d|%s",
			frames / math.max(sum, 0.01),
			slow / math.max(frames, 1) * 100,
			worst * 1000,
			#stalls,
			table.concat(stalls, " ", 1, math.min(12, #stalls))
		)
		local p = math.max(playing, 1)
		out(
			"share|cover %.0f|hidden %.0f|lens %.0f|overlap %.0f|small %.0f|ride %.0f",
			covered / p * 100,
			hidden / p * 100,
			near / p * 100,
			overlapS / math.max(samples, 1) * 100,
			tinyS / math.max(samples, 1) * 100,
			rideFill / math.max(rideN, 1) * 100
		)
		for kind, list in found do
			local arr = {}
			local total = 0
			for k, e in list do
				if e.s >= 1.5 or kind == "hidden" or kind == "lens" then
					table.insert(arr, { k = k, e = e })
					total += 1
				end
			end
			table.sort(arr, function(a, b)
				return a.e.s > b.e.s
			end)
			out("count|%s|%d", kind, total)
			for i = 1, math.min(6, #arr) do
				out("item|%s|%.1f|%.0f|%s|%s", kind, arr[i].e.s, arr[i].e.at, arr[i].k, arr[i].e.note or "")
			end
		end
		local arr = {}
		for k, v in plays do
			table.insert(arr, { k = k, v = v })
		end
		table.sort(arr, function(a, b)
			return a.v > b.v
		end)
		out("sound|%.0f|%.1f|%.0f", starts / math.max(secs, 1) * 60, gap, gapAt)
		for i = 1, math.min(4, #arr) do
			out("cue|%d|%s", arr[i].v, arr[i].k)
		end
		local heard = {}
		for k, v in loud do
			table.insert(heard, { k = k, v = v })
		end
		table.sort(heard, function(a, b)
			return a.v > b.v
		end)
		for i = 1, math.min(12, #heard) do
			out("measured|%.3f|%s", heard[i].v, heard[i].k)
		end
		for _, d in player.PlayerScripts:GetDescendants() do
			if d.Name == "Sfx" and d:IsA("ModuleScript") then
				local ok, a, b, c = pcall(function()
					return (require :: any)(d).report()
				end)
				if ok then
					out("played|%s", string.sub(tostring(a), 1, 700))
					out("silent|%s", string.sub(tostring(b), 1, 700))
					if c then
						out("loudest|%s", tostring(c))
					end
				end
				break
			end
		end
	end
end
