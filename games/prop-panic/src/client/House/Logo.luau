--!strict
--!optimize 2
-- Logo: the game's name as nine stuffed felt letters, taller than a toy, standing on the hall rug.
-- They drop in one by one, sway while the title is up, and pop into stuffing when play begins.
local RunService = game:GetService("RunService")

local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Logo = {}
Logo.onPop = nil :: ((at: Vector3) -> ())?

local V3 = Vector3.new
local CF, ANG = CFrame.new, CFrame.Angles
local RGB = Color3.fromRGB
local FACE = Enum.Material.SmoothPlastic
local FAT = 0.15 -- stroke radius, in letter heights
local HIGH = 9 -- studs

Logo.center = CF(5, 0.3, 17) * ANG(0, math.rad(26), 0) -- the letters read from -Z

local CORAL, BUTTER, MINT, LAV = RGB(255, 122, 100), RGB(255, 206, 112), RGB(126, 214, 184), RGB(184, 156, 246)
local DYE = { CORAL, BUTTER, MINT, LAV, BUTTER, CORAL, LAV, BUTTER, MINT }

local function arc(cx: number, cy: number, rx: number, ry: number, from: number, to: number, n: number): { Vector3 }
	local out = {}
	for i = 0, n do
		local a = math.rad(from + (to - from) * i / n)
		out[i + 1] = V3(cx + math.cos(a) * rx, cy + math.sin(a) * ry, 0)
	end
	return out
end
local function line(x0: number, y0: number, x1: number, y1: number): { Vector3 }
	local out = {}
	for i = 0, 5 do
		out[i + 1] = V3(x0 + (x1 - x0) * i / 5, y0 + (y1 - y0) * i / 5, 0)
	end
	return out
end
local function bowl(): { Vector3 }
	local out = { V3(0, 0.86, 0), V3(0.16, 0.86, 0) }
	for _, p in arc(0.24, 0.64, 0.24, 0.22, 90, -90, 12) do
		table.insert(out, p)
	end
	table.insert(out, V3(0.12, 0.42, 0))
	table.insert(out, V3(0, 0.42, 0))
	return out
end

type Glyph = { wide: number, strokes: { { Vector3 } } }
local LO, HI = FAT, 1 - FAT
local GLYPH: { [string]: Glyph } = {
	P = { wide = 0.48, strokes = { line(0, LO, 0, HI), bowl() } },
	R = { wide = 0.5, strokes = { line(0, LO, 0, HI), bowl(), line(0.2, 0.42, 0.46, LO) } },
	O = { wide = 0.76, strokes = { arc(0.38, 0.5, 0.38, 0.36, 0, 360, 26) } },
	A = { wide = 0.66, strokes = { line(0, LO, 0.33, HI), line(0.33, HI, 0.66, LO), line(0.12, 0.38, 0.54, 0.38) } },
	N = { wide = 0.54, strokes = { line(0, LO, 0, HI), line(0, HI, 0.54, LO), line(0.54, LO, 0.54, HI) } },
	I = { wide = 0, strokes = { line(0, LO, 0, HI) } },
	C = { wide = 0.58, strokes = { arc(0.36, 0.5, 0.36, 0.36, 48, 312, 20) } },
}

local function sew(char: string, dye: Color3): MeshPart?
	local glyph = GLYPH[char]
	local b = Mesh.new()
	local thread = RGB(255, 246, 228)
	local mid = glyph.wide / 2
	for _, stroke in glyph.strokes do
		local path = {}
		for i, p in stroke do
			path[i] = V3((p.X - mid) * HIGH, p.Y * HIGH, 0)
		end
		b:tube(path, FAT * HIGH, 14, dye)
		for _, tip in { path[1], path[#path] } do
			b:blob(V3(2, 2, 2) * FAT * HIGH, 3, CF(tip), dye)
		end
		-- running stitches along the front and the back
		local gap = 0
		for i = 2, #path do
			local a, c = path[i - 1], path[i]
			local len = (c - a).Magnitude
			local dir = (c - a).Unit
			local at = gap
			while at < len do
				local p = a + dir * at
				for _, z in { -1, 1 } do
					local q = p + V3(0, 0, z * FAT * HIGH * 0.99)
					b:blob(V3(0.16, 0.16, 0.62), 1, CFrame.lookAt(q, q + dir), thread)
				end
				at += 1.05
			end
			gap = at - len
		end
	end
	if char == "O" then
		-- a stuffed middle, so the eyes have a face to sit on
		b:blob(V3(0.74, 0.7, 0.2) * HIGH, 3, CF(0, 0.5 * HIGH, 0), dye:Lerp(RGB(255, 250, 236), 0.3))
	end
	b:shade({ low = 0.72, high = 1.06, under = 0.28, grain = 0.05, tint = RGB(96, 50, 120) })
	return b:build({ smooth = 70, material = FACE, name = "Letter" .. char })
end

local function eyeball(): MeshPart?
	local b = Mesh.new()
	b:blob(V3(1, 1.16, 0.5), 3, nil, RGB(255, 252, 244))
	b:blob(V3(0.52, 0.64, 0.24), 2, CF(0.05, -0.03, -0.2), RGB(52, 34, 66))
	b:blob(V3(0.18, 0.2, 0.1), 1, CF(0.16, 0.14, -0.32), RGB(255, 255, 255))
	return b:build({ smooth = 70, material = FACE, name = "Eye" })
end

type Letter = {
	part: MeshPart,
	size: Vector3,
	offset: Vector3,
	home: CFrame,
	born: number,
	landed: boolean,
	seed: number,
}
local letters: { Letter } = {}
local eyes: { { part: MeshPart, size: Vector3, side: number } } = {}
local face: Letter?
local folder: Folder?
local rig: RBXScriptConnection?
local shownAt: number? = nil

-- Sews the letters (yields). They stay out of sight until Logo.drop().
function Logo.build()
	local f = Instance.new("Folder")
	f.Name = "Logo"
	folder = f
	local n, left = 0, 0
	for row, word in { "PROP", "PANIC" } do
		local total = 0
		local gap = FAT * 2 + 0.07
		for i = 1, #word do
			total += GLYPH[string.sub(word, i, i)].wide + (if i > 1 then gap else 0)
		end
		local x = -total / 2
		for i = 1, #word do
			n += 1
			local id, char = n, string.sub(word, i, i)
			local wide = GLYPH[char].wide
			-- read from -Z, so the word runs toward -X
			local home = Logo.center
				* CF(-(x + wide / 2) * HIGH, if row == 1 then HIGH * 0.985 else 0, math.sin(id * 2.7) * 0.5)
				* ANG(0, math.pi + math.sin(id * 1.7) * 0.16, math.sin(id * 2.3) * 0.07)
			x += wide + gap
			left += 1
			task.spawn(function()
				Mesh.turn()
				local part = sew(char, DYE[id])
				if part then
					local l: Letter = {
						part = part,
						size = part.Size,
						offset = part:GetAttribute("Offset") :: Vector3,
						home = home,
						born = (if row == 2 then i - 1 else #"PANIC" + i - 1) * 0.085,
						landed = false,
						seed = id,
					}
					table.insert(letters, l)
					if char == "O" then
						face = l
					end
				end
				left -= 1
			end)
		end
	end
	local ball = eyeball()
	if ball then
		for _, s in { -1, 1 } do
			local e = ball:Clone()
			table.insert(eyes, { part = e, size = ball.Size * 2.5, side = s })
		end
	end
	while left > 0 do
		task.wait()
	end
end

local function pose(l: Letter, t: number)
	local age = t - l.born
	local y, squash = 0, 0
	if age < 0.42 then
		local k = math.max(0, age) / 0.42
		y = 44 * (1 - k * k)
		squash = -0.12 * k
	else
		local since = age - 0.42
		if not l.landed then
			l.landed = true
			Sfx.play("letter", { pitch = 0.86 + l.seed * 0.055 })
		end
		local ring = math.exp(-since * 5.5)
		squash = math.cos(since * 17) * 0.3 * ring
		y = math.abs(math.sin(since * 8.5)) * 1.1 * ring
	end
	local sway = ANG(0, math.sin(t * 1.1 + l.seed) * 0.05, math.sin(t * 1.6 + l.seed * 1.3) * 0.025)
	local wide, tall = 1 + squash * 0.6, 1 - squash
	l.part.Size = l.size * V3(wide, tall, wide)
	l.part.CFrame = l.home * CF(0, y, 0) * sway * CF(l.offset * V3(wide, tall, wide))
	if l == face then
		local blink = (t * 0.42 + 0.35) % 1
		local open = if blink < 0.045 then math.abs(blink / 0.045 - 0.5) * 2 else 1
		local look = math.sin(t * 1.3) * 0.16
		for _, e in eyes do
			e.part.Size = e.size * V3(1, math.max(0.06, open), 1)
			e.part.CFrame = l.part.CFrame * CF(e.side * 1.32, 0.35 * tall, 0.98) * ANG(0, math.pi + look, 0)
		end
	end
end

function Logo.drop()
	local f = folder
	if not f then
		return
	end
	f.Parent = workspace
	for _, l in letters do
		l.part.Parent = f
	end
	for _, e in eyes do
		e.part.Parent = f
	end
	-- a warm footlight, so the felt glows against the plum wall
	local lamp = Instance.new("Part")
	lamp.Size, lamp.Transparency, lamp.Anchored = V3(0.2, 0.2, 0.2), 1, true
	lamp.CanCollide, lamp.CanQuery, lamp.CanTouch = false, false, false
	lamp.CFrame = Logo.center * CF(3, 9, -17)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = RGB(255, 226, 180), 34, 1.7
	glow.Parent = lamp
	lamp.Parent = f
	local t0 = os.clock()
	shownAt = t0
	rig = RunService.PreRender:Connect(function()
		local t = os.clock() - t0
		for _, l in letters do
			pose(l, t)
		end
	end)
end

-- Bursts the letters one after another and tidies up.
function Logo.pop()
	if not shownAt then
		return
	end
	if rig then
		rig:Disconnect()
	end
	table.sort(letters, function(a: Letter, b: Letter)
		return a.seed < b.seed
	end)
	for i, l in letters do
		task.delay(i * 0.045, function()
			local at = l.part.Position
			if Logo.onPop then
				Logo.onPop(at)
			end
			Sfx.play("pop", { pitch = 0.9 + i * 0.05, volume = 0.5 })
			l.part:Destroy()
			if l == face then
				for _, e in eyes do
					e.part:Destroy()
				end
			end
		end)
	end
	task.delay(1.5, function()
		if folder then
			folder:Destroy()
		end
	end)
end

return Logo
