--!strict
-- What the hunt looks like when something happens in it.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Client = script.Parent.Parent
local Mesh = require(Client.Kit.Mesh)
local Motion = require(Client.Kit.Motion)
local Sfx = require(Client.Kit.Sfx)
local Cast = require(Client.Actors.Cast)
local Scene = require(Client.World.Scene)
local Look = require(Client.World.Look)
local Air = require(Client.World.Air)
local State = require(Client.State)
local Sound = require(Client.Sound)
local View = require(Client.View.Camera)
local Input = require(Client.Input)
local Spark = require(script.Parent.Spark)
local Quarry = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10).Sim.Quarry)

local v3 = Vector3.new
local FACE = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Bold)

local Effects = {}

local ROLE = {
	Snarer = Color3.fromHex("FFB45A"),
	Mender = Color3.fromHex("8CF7B0"),
	Warden = Color3.fromHex("8CC4FF"),
	Striker = Color3.fromHex("FF7A5A"),
} :: { [string]: Color3 }

local function at(p: any, up: number?): Vector3
	return Scene.at(p.x, p.z, up or 0)
end

local function near(p: Vector3): number
	return (p - (workspace.CurrentCamera :: Camera).CFrame.Position).Magnitude
end

-- Shake that knows how far away it happened.
local function rumble(p: Vector3, strength: number, reach: number)
	local k = 1 - near(p) / reach
	if k > 0 then
		Motion.shake(strength * k)
	end
end

---------------------------------------------------------------- numbers in the air

type NumSlot = { gui: BillboardGui, label: TextLabel, stroke: UIStroke }
type Num = { gui: BillboardGui, label: TextLabel, stroke: UIStroke, t: number, pos: Vector3, vx: number, size: number }
local nums: { Num } = {}
local numPool: { NumSlot } = {}
function Effects.number(pos: Vector3, text: string, color: Color3, size: number?)
	if #nums > 14 then
		return
	end
	local slot = table.remove(numPool)
	local g: BillboardGui
	local l: TextLabel
	local s: UIStroke
	if slot then
		g, l, s = slot.gui, slot.label, slot.stroke
		g.Enabled = true
	else
		g = Instance.new("BillboardGui")
		g.Size = UDim2.fromOffset(200, 70)
		g.AlwaysOnTop = true
		g.LightInfluence = 0
		g.Adornee = workspace.Terrain
		g.ResetOnSpawn = false
		l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.FontFace = FACE
		l.Parent = g
		s = Instance.new("UIStroke")
		s.Color = Color3.fromHex("1A0E0A")
		s.Thickness = 2.5
		s.Parent = l
		g.Parent = (Players.LocalPlayer :: Player):FindFirstChildOfClass("PlayerGui")
	end
	g.StudsOffsetWorldSpace = pos
	l.Text = text
	l.TextColor3 = color
	l.TextSize = size or 34
	l.TextTransparency = 0
	s.Transparency = 0
	table.insert(
		nums,
		{ gui = g, label = l, stroke = s, t = 0, pos = pos, vx = (math.random() - 0.5) * 5, size = size or 34 }
	)
end

local function stepNumbers(dt: number)
	for i = #nums, 1, -1 do
		local n = nums[i]
		n.t += dt
		local k = n.t / 0.95
		local rise = 1 - (1 - math.min(1, k)) ^ 3
		n.gui.StudsOffsetWorldSpace = n.pos + v3(n.vx * k, 1 + rise * 4, 0)
		local pop = if n.t < 0.09 then 1.7 - n.t / 0.09 * 0.7 else 1
		n.label.TextSize = n.size * pop
		local alpha = math.clamp((k - 0.6) / 0.4, 0, 1)
		if n.label.TextTransparency ~= alpha then
			n.label.TextTransparency = alpha
			n.stroke.Transparency = alpha
		end
		if k >= 1 then
			n.gui.Enabled = false
			if #numPool < 16 then
				table.insert(numPool, { gui = n.gui, label = n.label, stroke = n.stroke })
			else
				n.gui:Destroy()
			end
			table.remove(nums, i)
		end
	end
end

---------------------------------------------------------------- things that stay a while

type Live = { t: number, time: number, step: (number, number) -> (), done: (() -> ())? }
local live: { Live } = {}
local function keep(time: number, step: (number, number) -> (), done: (() -> ())?): Live
	local l = { t = 0, time = time, step = step, done = done }
	table.insert(live, l)
	return l
end

local cache: { [string]: MeshPart } = {}
local function sculpt(name: string, fn: () -> MeshPart?): MeshPart?
	if not cache[name] then
		local m = fn()
		if m then
			cache[name] = m
		end
	end
	return cache[name]
end

local function spawnMesh(m: MeshPart?, cf: CFrame, size: Vector3?): MeshPart?
	if not m then
		return nil
	end
	local p = m:Clone()
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	if size then
		p.Size = size
	end
	p.CFrame = cf
	p.Parent = Spark.folder
	return p
end

local function cage(): MeshPart?
	return sculpt("cage", function()
		local b = Mesh.new()
		local white = Color3.new(1, 1, 1)
		for i = 0, 13 do
			local a = i / 14 * math.pi * 2
			local pts = {}
			for j = 0, 6 do
				local e = j / 6 * math.pi / 2
				local twist = a + e * 0.5
				table.insert(pts, v3(math.cos(twist) * math.cos(e), math.sin(e), math.sin(twist) * math.cos(e)) * 10)
			end
			b:tube(Mesh.curve(pts, 2), function(t: number)
				return 0.09 * (1 - t * 0.6)
			end, 4, white)
		end
		for _, e in { 0.3, 0.75 } do
			local pts = {}
			for j = 0, 28 do
				local a = j / 28 * math.pi * 2
				table.insert(pts, v3(math.cos(a) * math.cos(e), math.sin(e), math.sin(a) * math.cos(e)) * 10)
			end
			b:tube(pts, 0.05, 4, white)
		end
		return b:build({ material = Enum.Material.Neon, name = "Cage" })
	end)
end

local function pod(): MeshPart?
	return sculpt("pod", function()
		local b = Mesh.new()
		local skin = Color3.fromHex("5E2A22")
		b:blob(v3(9, 13, 9), 3, CFrame.new(0, 5.5, 0), skin, function(d: Vector3): number
			local rib = math.sin(math.atan2(d.Z, d.X) * 7 + d.Y * 4) * 0.07
			return 1 + rib + math.max(0, -d.Y) * 0.12
		end)
		for i = 0, 8 do
			local a = i / 9 * math.pi * 2 + (i % 2) * 0.2
			local r = 8 + (i % 3) * 2.4
			b:tube(
				Mesh.curve({
					v3(math.cos(a) * r, -0.6, math.sin(a) * r),
					v3(math.cos(a + 0.2) * r * 0.62, 1.4, math.sin(a + 0.2) * r * 0.62),
					v3(math.cos(a + 0.5) * 4.6, 6 + (i % 3), math.sin(a + 0.5) * 4.6),
				}, 5),
				function(t: number)
					return 0.55 - t * 0.35
				end,
				5,
				Color3.fromHex("3A1A18")
			)
		end
		b:shade({ low = 0.55, high = 1.35, grain = 0.12 } :: any)
		return b:build({ smooth = 60, material = Enum.Material.Leather, name = "Pod" })
	end)
end

local function shard(): MeshPart?
	return sculpt("shard", function()
		local b = Mesh.new()
		b:blob(v3(1.6, 0.5, 2.4), 1, CFrame.identity, Color3.fromHex("7A3427"), Mesh.rough(0.4, 1.4, 5))
		return b:build({ material = Enum.Material.Leather, name = "Shard" })
	end)
end

local function spear(): MeshPart?
	return sculpt("spear", function()
		local b = Mesh.new()
		b:tube({ v3(0, 0, 3), v3(0, 0, -1.6) }, 0.12, 6, Look.Bark)
		b:tube({ v3(0, 0, -1.4), v3(0, 0, -2.8) }, function(t: number)
			return 0.34 * (1 - t) + 0.01
		end, 5, Look.Bone)
		for _, s in { -1, 1 } do
			b:tube({ v3(0, 0, -2), v3(0.5 * s, 0, -1.2) }, function(t: number)
				return 0.14 * (1 - t) + 0.01
			end, 4, Look.Bone)
		end
		return b:build({ smooth = 40, material = Enum.Material.Wood, name = "Spear" })
	end)
end

function Effects.paw(): MeshPart?
	return sculpt("paw", function()
		local b = Mesh.new()
		local w = Color3.new(1, 1, 1)
		b:blob(v3(1.1, 0.1, 1), 1, CFrame.new(0, 0, 0.35), w)
		for i = -1, 1 do
			b:tube({ v3(i * 0.42, 0, -0.35), v3(i * 0.72, 0, -1.35) }, function(t: number)
				return 0.2 * (1 - t) + 0.02
			end, 5, w)
		end
		return b:build({ material = Enum.Material.Neon, name = "Paw" })
	end)
end

-- A shaft of light standing on the ground.
local function shaft(pos: Vector3, width: number, height: number, color: Color3): (Beam, () -> ())
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Transparency = 1
	part.Size = v3(1, 1, 1)
	part.Position = pos
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	b.Position = v3(0, height, 0)
	a.Parent, b.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a, b
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = 2
	beam.Width0, beam.Width1 = width, width * 0.6
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.88),
		NumberSequenceKeypoint.new(0.6, 0.95),
		NumberSequenceKeypoint.new(1, 1),
	})
	beam.Parent = part
	-- Light has no hard edge: narrower beams inside build up the core.
	for i, share in { 0.72, 0.46, 0.22 } do
		local core = beam:Clone()
		core.Attachment0, core.Attachment1 = a, b
		core.Width0, core.Width1 = width * share, width * share * 0.6
		core.ZOffset = i * 0.05
		core.Parent = part
	end
	part.Parent = Spark.folder
	return beam, function()
		part:Destroy()
	end
end
Effects.shaft = shaft

---------------------------------------------------------------- the signature: something bigger climbs out

local pods: { [string]: { part: MeshPart, stop: () -> (), scale: number } } = {}

local SHED = State.Config.Monster.EvolveSeconds
local function cocoon(ev: any)
	local _, t = Cast.beast(ev.id)
	local pos = if t then t.pos else at(ev.pos)
	local scale = if (tonumber(ev.value) or 2) >= 3 then 1.55 else 0.95
	local part = spawnMesh(pod(), CFrame.new(pos))
	if not part then
		return
	end
	local full = part.Size * scale
	local offset = part:GetAttribute("Offset") :: Vector3
	local beam, stop = shaft(pos, 9 * scale, 150, Look.Blood)
	local glow = Instance.new("PointLight")
	glow.Color = Look.Blood
	glow.Range = 40
	glow.Brightness = 0
	glow.Parent = part
	-- A cold edge so the dark lump reads against the dark trees.
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.OutlineColor = Look.Amber
	rim.OutlineTransparency = 0.15
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Parent = part
	pods[ev.id] = { part = part, stop = stop, scale = scale }
	Sfx.play("cocoon", { at = pos, range = 300 } :: any)
	local beat, struck, hushed = 0, 0, false
	keep(9, function(time: number, dt: number)
		if not pods[ev.id] or pods[ev.id].part ~= part then
			return
		end
		if State.place == "results" then
			pods[ev.id] = nil
			part:Destroy()
			stop()
			return
		end
		beat += dt * (1.1 + time * 0.55)
		local pulse = math.max(0, math.sin(beat * math.pi * 2)) ^ 3
		local grow = 1 - (1 - math.min(1, time / 1.2)) ^ 3
		local swell = grow * (1 + pulse * 0.07)
		part.Size = v3(full.X * swell, full.Y * grow * (1 + pulse * 0.03), full.Z * swell)
		part.CFrame = CFrame.new(pos)
			* CFrame.Angles(0, time * 0.08, math.sin(time * 26) * 0.012 * time * 0.4)
			* CFrame.new(offset * scale * grow)
		glow.Brightness = 1.5 + pulse * 5
		beam.Width0 = (6 + pulse * 5) * scale
		if time > SHED - 0.3 then
			if not hushed then
				hushed = true
				Sound.hush(0.45)
			end
		elseif math.floor(beat + 0.75) > struck then
			struck = math.floor(beat + 0.75)
			rumble(pos, 0.28, 130)
			Sound.heart(pos + v3(0, 5, 0), time / SHED)
			if time > SHED * 0.55 then
				Sfx.play("thunk", { at = pos, range = 260, pitch = 0.5 + time * 0.12, vol = 1.4 } :: any) -- it splits
			end
			Spark.puff("ember", pos + v3(0, 6 * scale, 0), 4, 8)
		end
	end, function()
		if pods[ev.id] and pods[ev.id].part == part then
			pods[ev.id] = nil
			part:Destroy()
			stop()
		end
	end)
end

-- What it can do now, in words anyone understands.
local GROWN: { [string]: string } = {
	Magma = "Its fire burns hotter now",
	Spring = "It will pounce more often now",
	Bastion = "Its plates are thicker now",
	Frenzy = "Its claws cut deeper now",
	Echo = "Its scream hits harder now",
	Draft = "It will dive more often now",
	Umbral = "Its plates are thicker now",
	Talon = "Its talons cut deeper now",
}

-- The best seat in the house: eight ways round the beast, three distances, and the one that sees most of it.
local function seat(pos: Vector3, dir: Vector3, far: number, tall: number): (number, Vector3)
	local best, bestFar, bestDir = -9, far, dir
	for i, turn in { 24, -24, 60, -60, 100, -100, 145, 190 } do
		local d = CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(dir)
		local across = d:Cross(v3(0, 1, 0))
		for j, reach in { 1, 0.86, 0.74 } do
			local flat = pos + d * far * reach
			local eye = v3(flat.X, math.max(Scene.ground(flat.X, flat.Z) + 5.5, pos.Y + 4), flat.Z)
			if Cast.solid(eye, 3) then
				continue
			end
			local seen = 0
			for _, off in { -0.55, 0, 0.55 } do
				for _, up in { 0.35, 0.9 } do
					local goal = pos + across * off * tall + v3(0, tall * up, 0)
					local open = true
					for step = 1, 11 do
						local p = goal:Lerp(eye, step / 11)
						if Cast.solid(p, 0.7) or p.Y < Scene.ground(p.X, p.Z) then
							open = false
							break
						end
					end
					if open then
						seen += 1
					end
				end
			end
			local score = seen - i * 0.08 - j * 0.3
			local hats = 0
			for _, t in Cast.tracks do -- nobody's hat in the lens
				if t.kind == "hunter" then
					local to = v3(t.pos.X - eye.X, 0, t.pos.Z - eye.Z)
					if to.Magnitude < 13 and to:Dot(d) < 3 then
						hats += 1.6
					end
				end
			end
			-- A hat is a smaller nuisance than a trunk across the whole picture.
			score -= math.min(hats, 2.4)
			if score > best then
				best, bestFar, bestDir = score, far * reach, d
			end
		end
	end
	return bestFar, bestDir
end

local function shatter(ev: any)
	local p = pods[ev.id]
	local _, t = Cast.beast(ev.id)
	local pos = if t then t.pos else at(ev.pos)
	pods[ev.id] = nil
	if p then
		p.part:Destroy()
		p.stop()
	end
	local stage = tonumber(ev.value) or 2
	local big = stage * 0.6
	for i = 1, 16 do
		local piece = spawnMesh(shard(), CFrame.new(pos))
		if piece then
			local a = i / 16 * math.pi * 2 + math.random() * 0.4
			local out = 18 + math.random() * 34
			local vel = v3(math.cos(a) * out, 26 + math.random() * 40, math.sin(a) * out)
			local spin = v3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 22
			local size = piece.Size * (0.8 + math.random() * 1.6) * big
			keep(2.2, function(time: number)
				local k = math.max(0.02, 1 - math.max(0, time - 1.5) / 0.7)
				local at2 = pos + v3(0, 5, 0) + vel * time - v3(0, 55 * time * time, 0)
				local floor = Scene.ground(at2.X, at2.Z) + 0.2
				if at2.Y < floor then
					at2 = v3(at2.X, floor, at2.Z)
				end
				piece.Size = size * k
				piece.CFrame = CFrame.new(at2) * CFrame.Angles(spin.X * time, spin.Y * time, spin.Z * time)
			end, function()
				piece:Destroy()
			end)
		end
	end
	Spark.flash(pos + v3(0, 9, 0), Look.Amber, 14, 60, 0.9)
	Spark.puff("fire", pos + v3(0, 5, 0), 26, 7)
	Spark.puff("ember", pos + v3(0, 7, 0), 70, 6)
	Spark.puff("dust", pos + v3(0, 1, 0), 34, 10)
	Spark.puff("leaf", pos + v3(0, 14, 0), 60, 26)
	Spark.ring(pos + v3(0, 0.8, 0), 4, 46 * big, 0.9, Look.Amber)
	Spark.ring(pos + v3(0, 0.6, 0), 2, 30 * big, 1.2, Look.Blood)
	Sfx.play("burst", { at = pos, range = 500 } :: any)
	if near(pos) < 260 then
		Sound.born()
	end
	Air.flock(pos + v3(0, 20, 0))
	Air.flock(pos + v3(14, 26, 8))
	rumble(pos, 1, 260)
	task.delay(0.55, function()
		Sfx.play("bigRoar", { at = pos, range = 600 } :: any)
		rumble(pos, 0.9, 260)
		Motion.kickFov(9)
		Spark.ring(pos + v3(0, 1, 0), 6, 60 * big, 1.1, Look.Bone, 0.55)
	end)
	-- Everyone gets the good seat for it.
	if State.place == "hunt" and near(pos) < 420 then
		local from = Cast.feet - pos
		from = v3(from.X, 0, from.Z)
		local dir = if from.Magnitude > 4 then from.Unit else v3(0, 0, 1)
		local mine = State.side == "monster"
		if mine then
			dir = v3(View.look.X, 0, View.look.Z).Unit
		end
		local tall = ({ 0, 9, 15 })[stage] or 9
		local far, clearDir = seat(pos, dir, ({ 0, 30, 46 })[stage] or 30, tall)
		dir = clearDir
		local side = dir:Cross(v3(0, 1, 0))
		View.subject = pos + v3(0, 5, 0)
		local top, spot = tall, pos
		State.emit("cinema", { on = true, stage = stage, id = ev.id, text = GROWN[tostring(ev.text)] })
		View.film(
			2.5,
			function(k: number): CFrame
				local e = 1 - (1 - k) ^ 2.4
				-- Whole beast in the picture, crown to claws, wherever it rears.
				local rig, body = Cast.beast(ev.id)
				if rig and body then
					local head = rig.headCF.Position
					if (head - pos).Magnitude < 45 then
						top += (math.clamp(head.Y - pos.Y + 3, tall, tall * 2) - top) * 0.12
						spot = spot:Lerp(v3((body.pos.X + head.X) / 2, pos.Y, (body.pos.Z + head.Z) / 2), 0.12)
						View.subject = spot + v3(0, 5, 0)
					end
				end
				local back = math.max(far * (0.8 + e * 0.2), top * 1.5 + 4)
				local p2 = spot + dir * back + side * (1.5 - e * 3)
				local low = math.max(Scene.ground(p2.X, p2.Z) + 4, pos.Y + 3.5)
				local high = low
				for step = 1, 5 do -- look over a rise in the ground that would hide its feet
					local f = step / 6
					local q = spot:Lerp(p2, f)
					local base = spot.Y + 2.5
					high = math.max(high, base + (Scene.ground(q.X, q.Z) + 1.5 - base) / f)
				end
				local eye = v3(p2.X, math.min(high, low + 9), p2.Z)
				return CFrame.lookAt(eye, spot + v3(0, top * (0.42 + e * 0.1), 0))
			end,
			58,
			0.7,
			function()
				State.emit("cinema", { on = false })
			end
		)
	end
end

---------------------------------------------------------------- tracks

type Print = { part: MeshPart, t: number }
local prints: { Print } = {}
local lastPrint: Vector3? = nil
local function track(ev: any)
	local pos = at(ev.pos, 0.16)
	local from = lastPrint
	lastPrint = pos
	local dir = if from and (pos - from).Magnitude < 40 then pos - from else v3(0, 0, -1)
	if dir.Magnitude < 0.5 then
		return
	end
	local m = State.monster()
	local s = 1.5 + ((m and m.stage) or 1) * 0.7
	local part = spawnMesh(
		Effects.paw(),
		CFrame.lookAt(pos, pos + v3(dir.X, 0, dir.Z)) * CFrame.new((#prints % 2 - 0.5) * 2.4, 0, 0)
	)
	if part then
		part.Size *= s
		part.Color = Look.Glow
		part.CastShadow = false
		table.insert(prints, { part = part, t = 0 })
	end
end
Effects.prints = prints

---------------------------------------------------------------- events

local on = State.on

on("fx:evolveStart", cocoon)
on("fx:cocoonBroken", function(ev: any)
	local p = pods[ev.id]
	if p then
		pods[ev.id] = nil
		p.part:Destroy()
		p.stop()
	end
	local pos = at(ev.pos, 5)
	Sfx.play("crack", { at = pos, range = 340 } :: any)
	Spark.ring(pos + v3(0, 1, 0), 3, 28, 0.7, Look.Glow)
	Spark.puff("glow", pos, 45, 4)
	Spark.puff("ember", pos, 35, 4)
	Effects.number(pos + v3(0, 5, 0), "Cocoon broken!", Look.Glow, 52)
	rumble(pos, 0.7, 160)
	local rig = Cast.beast(ev.id)
	if rig then
		rig:act("knock")
		rig:flash(1.4)
	end
end)
on("fx:evolved", shatter)
on("fx:trail", track)
on("fx:flock", function(ev: any)
	local pos = at(ev.pos, 24)
	Air.flock(pos)
	Sfx.play("birds", { at = pos, range = 260 } :: any)
end)

on("fx:harpoon", function(ev: any)
	local h = Cast.tracks[ev.by]
	local prey = Cast.tracks[ev.id]
	if not (h and h.rig and prey and prey.rig) then
		return
	end
	h.rig:throw()
	local mine = h.mine
	Sfx.play("harpoon", { at = prey.pos, range = 200 } :: any)
	local function chest(): Vector3
		return if prey.kind == "monster" and prey.rig
			then (prey.rig.root :: CFrame).Position
			else prey.pos + v3(0, 2, 0)
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Transparency = 1
	part.Size = v3(1, 1, 1)
	part.Position = h.pos
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = part, part
	local rope = Instance.new("Beam")
	rope.Attachment0, rope.Attachment1 = a, b
	rope.FaceCamera = true
	rope.Width0, rope.Width1 = 0.24, 0.24
	rope.Segments = 18
	rope.Color = ColorSequence.new(Look.Amber, Look.Bone)
	rope.LightEmission = 0.5
	rope.LightInfluence = 0.3
	rope.Transparency = NumberSequence.new(0)
	rope.Parent = part
	part.Parent = Spark.folder
	local tip = spawnMesh(spear(), CFrame.new(h.pos))
	local start = h.rig.muzzle :: Vector3
	local struck = false
	keep(math.max(0.6, tonumber(ev.value) or 3), function(time: number)
		if not h.rig or not prey.rig then
			return
		end
		local muzzle = h.rig.muzzle :: Vector3
		local goal = chest()
		local k = math.min(1, time / 0.13)
		local head = start:Lerp(goal, k)
		a.WorldPosition, b.WorldPosition = muzzle, head
		local slack = if k < 1 then 0 else math.sin(time * 34) * math.exp(-time * 3) * 2.4
		rope.CurveSize0, rope.CurveSize1 = slack, -slack
		if tip then
			tip.CFrame = CFrame.lookAt(head - (goal - start).Unit * 1.4, goal + (goal - start).Unit)
		end
		if k >= 1 and not struck then
			struck = true
			Spark.puff("blood", head, 14, 1)
			Spark.puff("ember", head, 10, 1)
			Spark.flash(head, Look.Amber, 6, 26, 0.3)
			prey.rig:act("hurt")
			if prey.kind == "monster" then
				prey.rig:flash()
			end
			if mine then
				Motion.shake(0.4)
				Motion.kickFov(-5)
				State.emit("hitmark", "heavy")
			end
		end
	end, function()
		part:Destroy()
		if tip then
			tip:Destroy()
		end
	end)
end)

on("fx:dome", function(ev: any)
	local pos = at(ev.pos)
	local r = tonumber(ev.value) or 42
	Sfx.play("cage", { at = pos, range = 400 } :: any)
	Spark.ring(pos + v3(0, 1, 0), 2, r, 0.8, Look.Amber, 0.65)
	rumble(pos, 0.5, 160)
	local part = spawnMesh(cage(), CFrame.new(pos))
	if part then
		part.Color = Look.Amber
		part.CastShadow = false
		local full = part.Size * (r / 10)
		local offset = (part:GetAttribute("Offset") :: Vector3) * (r / 10)
		local span = State.Config.Roles.Snarer.Abilities.Dome.Duration
		local baseCf = CFrame.new(pos - v3(0, 1, 0))
		local grown = false
		keep(span, function(time: number)
			local k = 1 - (1 - math.min(1, time / 0.55)) ^ 4
			if not grown then
				part.Size = full * math.max(0.02, k)
				if time >= 0.55 then
					part.Size = full
					grown = true
				end
			end
			part.CFrame = baseCf * CFrame.Angles(0, time * 0.05, 0) * CFrame.new(offset * (if grown then 1 else k))
			local out = math.max(0, time - (span - 1.2)) / 1.2
			-- The bars sweep past the lens while it opens, so they stay thin until it stands.
			local open = 0.4 * (1 - math.clamp((time - 0.3) / 0.4, 0, 1))
			-- A bar beside the lens is a beam across the whole picture: near the wall the cage is only a shimmer.
			local wall = math.abs(near(pos) - r * k)
			local close = if k < 0.99 and wall < 8 then 1 else 0.88 * math.clamp((28 - wall) / 10, 0, 1)
			local alpha = math.max(0.35 + 0.15 * math.sin(time * 3) + out * 0.5 + open, close)
			if math.abs(part.Transparency - alpha) > 0.005 then
				part.Transparency = alpha
			end
		end, function()
			part:Destroy()
		end)
	end
end)

on("fx:heal", function(ev: any)
	local pos = at(ev.pos)
	Sfx.play("heal", { at = pos, range = 160 } :: any)
	Spark.ring(pos + v3(0, 0.6, 0), 2, 32, 0.9, ROLE.Mender)
	Spark.puff("glow", pos + v3(0, 3, 0), 40, 14)
	Spark.flash(pos + v3(0, 5, 0), ROLE.Mender, 4, 40, 0.7)
end)

local function ward(ev: any)
	local t = Cast.tracks[ev.id]
	if not t then
		return
	end
	Sfx.play("shield", { at = t.pos, range = 140 } :: any)
	Spark.ring(t.pos + v3(0, 0.6, 0), 1, 8, 0.5, ROLE.Warden)
	local ball = Instance.new("Part")
	ball.Name = "Ward"
	ball.Shape = Enum.PartType.Ball
	ball.Material = Enum.Material.ForceField
	ball.Color = ROLE.Warden
	ball.Anchored = true
	ball.CastShadow = false
	ball.CanCollide, ball.CanQuery, ball.CanTouch = false, false, false
	ball.Size = v3(1, 1, 1)
	ball.Parent = Spark.folder
	local span = if ev.kind == "guard" then 4 else 6
	keep(span, function(time: number)
		local k = 1 - (1 - math.min(1, time / 0.25)) ^ 3
		local s = 8.4 * k + math.sin(time * 9) * 0.12
		ball.Size = v3(s, s, s)
		ball.CFrame = CFrame.new(t.pos + v3(0, 3, 0))
		-- It snaps shut in full light, then thins to a rim: my own stands between the lens and the fight.
		local calm = math.clamp((time - 0.25) / 0.35, 0, 1)
		local out = math.clamp((time - span + 0.4) / 0.4, 0, 1)
		local thin = 0.1 + (if t.mine then 0.72 else 0.45) * calm
		ball.Transparency = if State.place == "results" then 1 else thin + (1 - thin) * out -- nobody is shown inside it there
	end, function()
		ball:Destroy()
	end)
end
on("fx:shield", ward)
on("fx:guard", ward)

on("fx:orbitalCall", function(ev: any)
	local pos = at(ev.pos)
	local delay = tonumber(ev.value) or 3
	local beam, stop = shaft(pos, 1, 220, ROLE.Warden)
	Sfx.play("ready", { at = pos, range = 300 } :: any)
	local tick = 0
	keep(delay, function(time: number, dt: number)
		tick += dt
		beam.Width0 = 1 + time / delay * 5
		if tick > 0.4 then
			tick = 0
			Spark.ring(pos + v3(0, 0.8, 0), 22, 3, 0.45, ROLE.Warden, 0.4)
		end
	end, stop)
end)
on("fx:orbitalHit", function(ev: any)
	local pos = at(ev.pos)
	local beam, stop = shaft(pos, 26, 260, Color3.fromHex("DCEEFF"))
	keep(0.6, function(time: number)
		beam.Width0 = 26 * (1 - time / 0.6)
		beam.Width1 = beam.Width0
	end, stop)
	Sfx.play("explosion", { at = pos, range = 500 } :: any)
	Spark.puff("fire", pos + v3(0, 3, 0), 40, 12)
	Spark.puff("dust", pos + v3(0, 1, 0), 40, 16)
	Spark.puff("ember", pos + v3(0, 4, 0), 60, 10)
	Spark.puff("leaf", pos + v3(0, 10, 0), 40, 24)
	Spark.ring(pos + v3(0, 0.8, 0), 3, 30, 0.7, ROLE.Warden)
	Spark.flash(pos + v3(0, 8, 0), Color3.fromHex("CFE6FF"), 14, 60, 0.6)
	rumble(pos, 1, 240)
	Air.flock(pos + v3(0, 24, 0))
end)

on("fx:pounce", function(ev: any)
	local rig, t = Cast.beast(ev.id)
	if not (rig and t) then
		return
	end
	rig:act("pounce")
	Sfx.play("claw", { at = t.pos, range = 160, pitch = 0.7 } :: any)
	local land = at(ev.pos)
	Spark.puff("dust", t.pos + v3(0, 0.5, 0), 10, 5)
	local mine = t.mine
	local coil = State.coils[ev.id]
	State.coils[ev.id] = nil
	if coil and coil.inside and State.side == "hunter" then
		local gap = (v3(land.X, 0, land.Z) - v3(Cast.feet.X, 0, Cast.feet.Z)).Magnitude
		if gap > coil.radius then
			Sfx.play("whoosh")
			Effects.number(Cast.feet + v3(0, 5, 0), "Clear!", Look.Bone, 40)
			Motion.kickFov(5)
		end
	end
	if mine then
		local char = (Players.LocalPlayer :: Player).Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local way = land - t.pos
			local flat = v3(way.X, 0, way.Z)
			local air = 0.55
			local lift = workspace.Gravity * air / 2
			root.AssemblyLinearVelocity = flat / air + v3(0, lift, 0)
			-- Humanoids brake in the air, so the leap is held on its line until it lands.
			keep(air, function(time: number)
				if root.Parent then
					root.AssemblyLinearVelocity = flat / air + v3(0, lift - workspace.Gravity * time, 0)
				end
			end, function()
				if root.Parent then
					root.AssemblyLinearVelocity = v3(0, -20, 0)
				end
			end)
		end
		Motion.kickFov(7)
	end
	task.delay(0.5, function()
		local p = if t.rig then t.pos else land
		Spark.puff("dust", p + v3(0, 0.5, 0), 24, 8)
		Spark.ring(p + v3(0, 0.6, 0), 2, 12 + t.info.stage * 3, 0.5, Look.Bone, 0.5)
		Sfx.play("heavyHit", { at = p, range = 220 } :: any)
		rumble(p, 0.35 + t.info.stage * 0.18, 120)
	end)
end)

-- The coil: it sinks, its edge burns, and the ground where it will land counts down around the ring.
local STONES = 22
on("fx:coil", function(ev: any)
	local rig, t = Cast.beast(ev.id)
	if not (rig and t) then
		return
	end
	local wait = tonumber(ev.value) or 1.15
	local spot = at(ev.pos)
	local radius = State.Config.Species[t.info.species].Abilities.Pounce.Radius
	local coil = { id = ev.id, at = spot, radius = radius, mark = not t.mine, inside = false }
	State.coils[ev.id] = coil
	rig:act("coil")
	Sfx.play("roar", { at = t.pos, range = 260, pitch = 0.62 } :: any)
	Sfx.play("creak", { at = t.pos, range = 200, pitch = 0.7 } :: any)
	Spark.puff("dust", t.pos + v3(0, 0.5, 0), 8, 4)
	coil.inside = (v3(spot.X, 0, spot.Z) - v3(Cast.feet.X, 0, Cast.feet.Z)).Magnitude < radius
	if coil.inside and State.side == "hunter" then
		Sfx.play("heart")
	end
	local stones: { BasePart } = {}
	for i = 1, STONES do
		local a = i / STONES * math.pi * 2
		local x, z = spot.X + math.cos(a) * radius, spot.Z + math.sin(a) * radius
		local x2, z2 = spot.X + math.cos(a + 0.1) * radius, spot.Z + math.sin(a + 0.1) * radius
		local here = v3(x, Scene.ground(x, z) + 0.35, z)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Material = Enum.Material.Neon
		p.Color = Look.Blood
		p.Transparency = 0.25
		-- tall enough to clear grass and the dips in the ground
		p.Size = v3(0.5, 1.3, radius * math.pi * 2 / STONES * 0.62)
		p.CFrame = CFrame.lookAt(here, v3(x2, Scene.ground(x2, z2) + 0.35, z2))
		p.Parent = Spark.folder
		stones[i] = p
	end
	local lit = 0
	local held, off = false, false
	-- The leap arrives by its own event, a little late on a slow line, so the ring waits for it.
	keep(wait + 0.6, function(time: number)
		-- A shattered crystal, a spear or a death breaks the coil early: the snapshot says so.
		if t.info.coiled then
			held = true
		elseif held and not off then
			off = true
			if time < wait and State.coils[ev.id] == coil then
				State.coils[ev.id] = nil
			end
		end
		if State.coils[ev.id] ~= coil then
			for _, p in stones do
				p.Transparency = math.min(1, p.Transparency + 0.12)
			end
			return
		end
		local want = math.min(STONES, math.floor(time / wait * STONES + 0.5))
		while lit < want do
			lit += 1
			local p = stones[lit]
			p.Color = Color3.fromHex("FF7A33")
			p.Transparency = 0
			p.Size += v3(0.35, 0.9, 0)
		end
	end, function()
		for _, p in stones do
			p:Destroy()
		end
		if State.coils[ev.id] == coil then
			State.coils[ev.id] = nil
		end
	end)
end)

-- A spear in a coiled beast: the leap dies under it and it goes over on its side.
on("fx:felled", function(ev: any)
	State.coils[ev.id] = nil
	local rig, t = Cast.beast(ev.id)
	if not (rig and t) then
		return
	end
	local mine = ev.by == State.actorId
	task.delay(0.13, function() -- the spear is in the air that long
		if not t.rig then
			return
		end
		rig:act("fell")
		rig:hang(if mine then 0.16 else 0.1)
		rig:flash(1.6)
		local p = t.pos
		local chest = p + v3(0, 3 + t.info.stage * 2, 0)
		Sfx.play("crack", { at = p, range = 340 } :: any)
		Sfx.play("thunk", { at = p, range = 260, pitch = 0.7 } :: any)
		Spark.flash(chest, Look.Amber, 14, 60, 0.45)
		Spark.puff("ember", chest, 50, 3)
		Spark.puff("blood", chest, 26, 2)
		Effects.number(chest + v3(0, 5, 0), "Brought down!", Look.Amber, if mine then 58 else 40)
		if mine then
			Motion.kickFov(-14)
			Motion.shake(0.7)
			State.emit("hitmark", "kill")
			State.emit("broughtDown")
		end
		task.delay(0.5, function() -- and now the weight of it
			local q = t.pos
			Sfx.play("heavyHit", { at = q, range = 320, pitch = 0.8 } :: any)
			Sfx.play("roar", { at = q, range = 260, pitch = 1.35 } :: any)
			Spark.puff("dust", q + v3(0, 0.6, 0), 46, 11)
			Spark.puff("leaf", q + v3(0, 2, 0), 34, 12)
			Spark.ring(q + v3(0, 0.6, 0), 3, 20 + t.info.stage * 4, 0.6, Look.Bone, 0.45)
			rumble(q, 0.75, 160)
			Air.flock(q + v3(0, 22, 0))
		end)
	end)
end)

on("fx:breath", function(ev: any)
	local rig, t = Cast.beast(ev.id)
	if not (rig and t) then
		return
	end
	rig:act("breath")
	Sfx.play("breath", { at = t.pos, range = 260 } :: any)
	local gloom = t.info.species == "Gloomwing"
	local tick = 0
	keep(0.8, function(time: number, dt: number)
		tick += dt
		if tick > 0.05 and t.rig then
			tick = 0
			local head = t.rig.headCF :: CFrame
			local cone = CFrame.lookAt(t.rig.mouth, t.rig.mouth + head.LookVector * 10)
				* CFrame.Angles(-math.pi / 2, 0, 0)
			Spark.puff(if gloom then "glow" else "fire", cone, 7, 1, 16)
			Spark.puff("ember", cone, 5, 1, 24)
			if time < 0.1 then
				Spark.flash(t.rig.mouth, if gloom then Look.Glow else Look.Amber, 8, 40, 0.9)
				rumble(t.pos, 0.4, 90)
			end
		end
	end)
end)

on("fx:burrow", function(ev: any)
	local pos = at(ev.pos)
	Sfx.play("burrow", { at = pos, range = 200 } :: any)
	Spark.puff("dust", pos, 26, 7)
	Spark.puff("leaf", pos, 14, 5)
	rumble(pos, 0.35, 90)
end)
-- The first time you meet: it tells the whole forest, and a second later the birds go up behind it.
on("fx:contact", function(_ev: any)
	local m = State.monster()
	if not m then
		return
	end
	local pos = at({ x = m.x, z = m.z }, 5)
	local close = 1 - math.clamp(near(pos) / 220, 0, 1)
	Sfx.play("roar", { at = pos, range = 420, power = math.clamp(close * 0.6 + m.stage * 0.16, 0.2, 1) } :: any)
	rumble(pos, 0.35, 120)
	task.delay(1, function()
		Air.flock(pos + v3(0, 22, 0))
		Sfx.play("birds", { at = pos + v3(0, 22, 0), range = 260 } :: any)
	end)
end)

on("fx:stealth", function(ev: any)
	local pos = at(ev.pos)
	Sfx.play("whoosh", { at = pos, range = 120 } :: any)
	Spark.puff("dust", pos + v3(0, 2, 0), 12, 5)
end)

on("fx:eatStart", function(ev: any)
	local _, t = Cast.beast(ev.id)
	if t then
		Sfx.play("chomp", { at = t.pos, range = 130 } :: any)
	end
end)
on("fx:ate", function(ev: any)
	local rig, t = Cast.beast(ev.id)
	if rig and t then
		Sfx.play("chomp", { at = t.pos, range = 150 } :: any)
		Spark.puff("blood", rig.mouth, 16, 1.4)
		Spark.puff("glow", t.pos + v3(0, 3, 0), 10, 3)
		if t.mine then
			Effects.number(t.pos + v3(0, 5, 0), "+" .. tostring(math.floor(tonumber(ev.value) or 0)), Look.Glow, 44)
			Motion.shake(0.25)
		end
	end
end)

on("fx:wildKill", function(ev: any)
	local pos = at(ev.pos, 2)
	Spark.puff("blood", pos, 12, 1.5)
	Spark.puff("leaf", pos, 8, 2)
	Sfx.play("thunk", { at = pos, range = 120 } :: any)
	if ev.by == State.actorId then
		State.emit("hitmark", "kill")
	end
end)

on("fx:crystal", function(ev: any)
	local pos = at(ev.pos, 9)
	Sfx.play("crack", { at = pos, range = 300 } :: any)
	Spark.puff("glow", pos, 50, 3)
	Spark.puff("ember", pos, 30, 3)
	Spark.flash(pos, Look.Glow, 12, 50, 0.6)
	Effects.number(pos + v3(0, 3, 0), "Shattered!", Look.Glow, 44)
	rumble(pos, 0.6, 140)
	local rig = Cast.beast(ev.id)
	if rig then
		rig:act("knock")
		rig:flash()
	end
end)

on("fx:downed", function(ev: any)
	local t = Cast.tracks[ev.id]
	if t then
		Sfx.play("down", { at = t.pos, range = 240 } :: any)
		Spark.puff("dust", t.pos, 12, 3)
		if t.mine then
			Motion.shake(0.8)
		end
	end
end)
on("fx:revived", function(ev: any)
	local pos = at(ev.pos)
	Sfx.play("rally", { at = pos, range = 200 } :: any)
	Spark.puff("glow", pos + v3(0, 2, 0), 34, 3)
	Spark.ring(pos + v3(0, 0.6, 0), 1, 10, 0.6, Look.Glow)
end)
on("fx:respawn", function(ev: any)
	Spark.puff("glow", at(ev.pos, 2), 20, 3)
end)

on("fx:monsterDead", function(ev: any)
	local rig, t = Cast.beast(ev.id)
	if not (rig and t) then
		return
	end
	rig:act("die")
	local pos = t.pos
	local pod_ = pods[ev.id]
	if pod_ then
		pods[ev.id] = nil
		pod_.part:Destroy()
		pod_.stop()
	end
	Sfx.play("bigRoar", { at = pos, range = 500, pitch = 0.8 } :: any)
	Spark.ring(pos + v3(0, 1, 0), 4, 44, 1.2, Look.Amber)
	Spark.puff("ember", pos + v3(0, 6, 0), 60, 8)
	task.delay(0.62, Sound.hush, 0.3)
	task.delay(0.9, function()
		Spark.puff("dust", pos, 40, 14)
		Sfx.impact(0.8)
		Sfx.play("burst", { at = pos, range = 400, pitch = 0.8 } :: any)
		rumble(pos, 1, 220)
	end)
	local from = v3(Cast.feet.X - pos.X, 0, Cast.feet.Z - pos.Z)
	local dir = if from.Magnitude > 3 then from.Unit else v3(0, 0, 1)
	local r, open = seat(pos, dir, 22 + t.info.stage * 7, 5 + t.info.stage * 3)
	dir = open
	View.subject = pos + v3(0, 4, 0)
	View.film(3.4, function(k: number): CFrame
		local a = CFrame.Angles(0, (k - 0.5) * 0.5, 0):VectorToWorldSpace(dir)
		local eye = pos + a * r
		eye = v3(eye.X, math.max(Scene.ground(eye.X, eye.Z) + 5, pos.Y + 6 + k * 5), eye.Z)
		return CFrame.lookAt(eye, pos + v3(0, 4 - k * 2, 0))
	end, 56, 0.8)
end)

on("claw", function(e: any)
	Sfx.play("claw", { at = e.pos, range = 150, pitch = 1.15 - e.stage * 0.18 } :: any)
end)
local treadAt = 0
on("footfall", function(e: any)
	-- A heavy tread, not a patter: one step in two or three, slower as it grows, and none that nobody could hear.
	local now = os.clock()
	local range = 60 + e.stage * 70
	if e.front and now > treadAt and near(e.pos) < range * 0.7 then
		treadAt = now + 0.55 + e.stage * 0.15
		Sfx.play("footfall" .. e.stage, { at = e.pos, range = range } :: any)
	end
	if e.stage > 1 then
		rumble(e.pos, 0.08 + (e.stage - 1) * 0.1, 40 + e.stage * 30)
	end
	if e.stage == 3 or math.random() < 0.3 then
		Spark.puff("dust", e.pos, 1 + e.stage, 1 + e.stage)
	end
end)

on("jetApproved", function(msg: any)
	local char = (Players.LocalPlayer :: Player).Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		local v = root.AssemblyLinearVelocity
		local push = v3(v.X, 0, v.Z) * 1.25
		root.AssemblyLinearVelocity = v3(push.X, tonumber(msg.power) or 55, push.Z)
	end
	Sfx.play("jet", { at = Cast.feet, range = 90 } :: any)
	Spark.puff("dust", Cast.feet, 8, 3)
	Spark.puff("fire", Cast.feet + v3(0, 1.5, 0), 6, 1)
	Motion.kickFov(4)
end)

---------------------------------------------------------------- guns

local shotAt: { [string]: number } = {}
local kickBack = 0
-- Three rifles beside you are a hiss that buries your own. The pack takes turns: one shot stands for the volley.
local packAt, packRole = 0, ""
local landAt = 0

local function flat(d: Vector3): any
	local f = v3(d.X, 0, d.Z)
	f = if f.Magnitude > 0.01 then f.Unit else v3(0, 0, 1)
	return { x = f.X, z = f.Z }
end
local function plan(p: Vector3): any
	return { x = p.X, z = p.Z }
end

local function shoot(t: any, goal: Vector3, hit: boolean, prey: any)
	local role = t.info.role
	local color = ROLE[role] or Look.Amber
	local from = t.rig.muzzle :: Vector3
	local spread = if t.mine then 0.35 else 1.1
	local to = goal + v3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * spread * 2
	t.rig:shoot()
	Spark.puff("ember", from, 2, 0.2)
	if t.mine then
		Spark.flash(from, color, 1.6, 11, 0.07)
		kickBack = math.min(1, kickBack + 0.4)
	end
	local now = os.clock()
	if t.mine then
		Sfx.play("shot" .. role, { at = from, range = 140 } :: any)
	elseif now > packAt + (if role == packRole then 0.4 else 0) and near(from) < 90 then
		packAt, packRole = now + 0.7 + math.random() * 0.6, role
		Sfx.play("shot" .. role, { at = from, range = 110, vol = 0.45 } :: any)
	end
	Spark.bolt(from, to, color, function()
		if hit then
			Spark.puff("ember", to, 4, 0.4)
			if prey and prey.rig then
				if prey.kind == "monster" then
					prey.rig:flash(if t.mine then 0.55 else 0.15)
					if t.mine then
						Spark.puff("blood", to, 2, 0.4)
					end
				else
					prey.rig:hurt()
				end
			end
			if t.mine then
				if
					prey
					and prey.info
					and prey.info.worst
					and Quarry.zone(flat(prey.rig.root.LookVector), plan(prey.pos), plan(Cast.feet))
						== prey.info.worst
				then
					Sfx.play("sore", { at = to, range = 200 } :: any)
					Spark.puff("ember", to, 9, 0.7)
					State.emit("hitmark", "sore")
				else
					-- Six bolts a second land as one steady beat of two or three.
					if os.clock() > landAt then
						landAt = os.clock() + 0.32
						Sfx.play("thunk", { at = to, range = 200, vol = 0.9 } :: any)
					end
					State.emit("hitmark", "light")
				end
			end
		else
			Spark.puff("dust", to, 2, 0.4)
		end
	end, if role == "Striker" then 0.22 else nil)
end

-- The dummy on the porch: it rocks, sheds straw, and counts.
local dummyKick, dummySpin = 0, 0
on("dummyHit", function(msg: any)
	dummyKick += 1.2
	local pos = Scene.dummyBase.Position
	Spark.puff("leaf", pos + v3(0, 1, 0), 3, 1.4, nil, Look.Amber)
	Sfx.play("dummy", { at = pos, range = 120 } :: any)
	Effects.number(pos + v3(0, 2.5, 0), tostring(msg.damage or 18), Look.Bone, 34)
	State.emit("hitmark", "light")
end)

local dealt = -1
local pending, pendingAt = 0, 0
on("snapshot", function()
	local me = State.side == "hunter" and State.hunter() or nil
	if not me then
		dealt = -1
		return
	end
	if dealt >= 0 and me.dealt > dealt then
		pending += me.dealt - dealt
	end
	dealt = me.dealt
end)

local function guns(dt: number, now: number)
	for id, t in Cast.tracks do
		if t.kind == "hunter" and t.rig and t.info.state == "up" then
			local role = State.Config.Roles[t.info.role :: string]
			local prey, goal, hit = nil, nil :: Vector3?, false
			if t.mine then
				if Input.firing and not Input.locked and not View.menu then
					prey = if Input.target then Cast.tracks[Input.target :: string] else nil
					goal = Input.targetAt or Input.aimPoint()
					hit = prey ~= nil
				end
			elseif t.info.firing then
				prey = Cast.tracks[t.info.firing :: string]
				if prey and prey.rig then
					goal = if prey.kind == "monster" then (prey.rig.root :: CFrame).Position else prey.pos + v3(0, 2, 0)
					hit = true
				end
			end
			if goal and now > (shotAt[id] or 0) then
				shotAt[id] = now + 1 / role.FireRate
				shoot(t, goal :: Vector3, hit, prey)
			end
		end
	end
	-- On the porch the gun still works.
	if State.place == "yard" and Input.firing and not View.menu then
		local l = Cast.lodge[Players.LocalPlayer]
		if l and l.rig and now > (shotAt.yard or 0) then
			shotAt.yard = now + 1 / State.Config.Roles[l.info.role].FireRate
			local close = (Scene.dummyBase.Position - Cast.feet).Magnitude < 75
			shoot(l, if close then Scene.dummyBase.Position + v3(0, 0.6, 0) else Cast.feet + View.look * 80, false, nil)
		end
	end
	kickBack *= math.exp(-dt * 12)
	View.pitch += kickBack * dt * 0.05
end

-- Your own feet: moss in the forest, planks in the lodge. Roblox's plastic patter is switched off.
local walked, was = 0, Vector3.zero
local function tread(_dt: number)
	local gone = v3(Cast.feet.X - was.X, 0, Cast.feet.Z - was.Z).Magnitude
	was = Cast.feet
	if gone > 6 or Cast.air > 0.5 or State.side == "monster" then
		return
	end
	walked += gone
	if walked < 6.2 then
		return
	end
	walked = 0
	local char = (Players.LocalPlayer :: Player).Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local patter = root and root:FindFirstChild("Running")
	if patter and patter:IsA("Sound") then
		patter.Volume = 0
	end
	Sfx.play("stepSoft", { pitch = if State.place == "yard" then 1.25 else 0.85 })
end

function Effects.start()
	task.spawn(function()
		pod()
		shard()
		Effects.paw()
		cage()
		spear()
		Spark.warm()
	end)
	RunService.PreSimulation:Connect(function(dt: number)
		local now = os.clock()
		guns(dt, now)
		Spark.step(dt)
		stepNumbers(dt)
		for i = #live, 1, -1 do
			local l = live[i]
			l.t += dt
			if l.t >= l.time then
				table.remove(live, i)
				if l.done then
					l.done()
				end
			else
				l.step(l.t, dt)
			end
		end
		tread(dt)
		for i = #prints, 1, -1 do
			local p = prints[i]
			p.t += dt
			local k = p.t / 20
			local shy = math.clamp((near(p.part.Position) - 8) / 10, 0.35, 1)
			p.part.Transparency = 1 - (1 - k) * (0.62 + 0.2 * math.sin(p.t * 2.4 + i)) * shy
			if k >= 1 or State.place == "yard" then
				p.part:Destroy()
				table.remove(prints, i)
			end
		end
		if pending > 0 and now > pendingAt then
			pendingAt = now + 0.24
			local pos = Input.targetAt
			if pos then
				local big = pending >= 34
				if big then
					Sfx.play("heavyHit", { at = pos, range = 220, vol = 0.8 } :: any)
				end
				Effects.number(
					pos + v3(0, 2, 0),
					tostring(math.floor(pending)),
					if big then Look.Amber else Look.Bone,
					if big then 56 else 34
				)
			end
			pending = 0
		end
		if Scene.dummy and (math.abs(dummyKick) > 1e-4 or math.abs(dummySpin) > 1e-4) then
			dummySpin += (-dummyKick * 60 - dummySpin * 5) * dt
			dummyKick += dummySpin * dt
			dummyKick = math.clamp(dummyKick, -1.6, 1.6)
			local off = (Scene.dummy:GetAttribute("Offset") :: Vector3?) or Vector3.zero
			if math.abs(dummyKick) <= 1e-4 and math.abs(dummySpin) <= 1e-4 then
				dummyKick, dummySpin = 0, 0
				Scene.dummy.CFrame = Scene.dummyBase * CFrame.new(off)
			else
				Scene.dummy.CFrame = Scene.dummyBase
					* CFrame.new(0, -3.6, 0)
					* CFrame.Angles(dummyKick * 0.28, 0, dummyKick * 0.1)
					* CFrame.new(0, 3.6, 0)
					* CFrame.new(off)
			end
		end
	end)
end

return Effects
