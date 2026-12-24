--!strict
-- The autopsy page: a machine drawn like a kit instruction. Bare plastic, inked red where it was
-- really hit, the limb that came off lying beside it on its runner, and percentages on leader lines.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Art = require(script.Parent.Parent.Art)
local Autopsy = require(ReplicatedStorage.Shared.Sim.Autopsy)
local Box = require(script.Parent.Box)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Doll = require(script.Parent.Doll)
local Look = require(script.Parent.Parent.Mech.Look)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Diagram = {}
local rgb = Color3.fromRGB
local PLASTIC = rgb(226, 224, 220)
local TAN = math.tan(math.rad(10))

export type Case = {
	blocks: { Autopsy.Block },
	wounds: { Autopsy.Wound },
	report: Autopsy.Report,
	shot: string?,
}
type Mover = { part: BasePart, from: CFrame, to: CFrame, hop: number }

local function kindOf(id: string): string
	local d = Defs.get(id)
	return if d then d.kind else "frame"
end

local function heat(t: number): Color3
	if t <= 0.02 then
		return PLASTIC
	elseif t < 0.4 then
		return rgb(255, 226, 120):Lerp(Art.Yellow, t / 0.4)
	elseif t < 0.75 then
		return Art.Yellow:Lerp(Art.Orange, (t - 0.4) / 0.35)
	end
	return Art.Orange:Lerp(Art.Red, (t - 0.75) / 0.25)
end

local function stage(parent: Instance, w: number, h: number): (ViewportFrame, WorldModel, Camera)
	local v = Instance.new("ViewportFrame")
	v.Name = "Kit"
	v.BackgroundTransparency = 1
	v.Size = UDim2.fromOffset(w, h)
	v.ZIndex = 3
	v.LightColor = rgb(255, 246, 230)
	v.Ambient = rgb(150, 146, 166)
	v.LightDirection = Vector3.new(0.7, -1, 0.8)
	local world = Instance.new("WorldModel")
	world.Parent = v
	local cam = Instance.new("Camera")
	cam.FieldOfView = 20
	cam.Parent = v
	v.CurrentCamera = cam
	v.Parent = parent
	return v, world, cam
end

local function frameOn(cam: Camera, model: Model, w: number, h: number, yaw: number)
	local box, size = model:GetBoundingBox()
	local wide = size.X * math.abs(math.cos(math.rad(yaw))) + size.Z * math.abs(math.sin(math.rad(yaw)))
	local far = math.max(size.Y * h / (h - 130), wide * h / (w - 236)) / 2 / TAN
	cam.CFrame = CFrame.new(box.Position + Vector3.new(0, size.Y * 0.07, 0))
		* CFrame.Angles(0, math.rad(yaw), 0)
		* CFrame.Angles(-math.rad(7), 0, 0)
		* CFrame.new(0, 0, far + size.Z / 2)
end

local function project(cam: Camera, p: Vector3, w: number, h: number): Vector2
	local r = cam.CFrame:PointToObjectSpace(p)
	local d = math.max(0.1, -r.Z) * TAN
	return Vector2.new(w / 2 + r.X / d * h / 2, h / 2 - r.Y / d * h / 2)
end

local function move(host: Instance, list: { Mover }, wait: number, time: number, done: (() -> ())?)
	local t0 = os.clock() + wait
	for _, m in list do
		m.part.CFrame = m.from
	end
	local c: RBXScriptConnection
	c = RunService.RenderStepped:Connect(function()
		if not host:IsDescendantOf(game) then
			c:Disconnect()
			return
		end
		local t = math.clamp((os.clock() - t0) / time, 0, 1)
		if t > 0 then
			local e = t * t * (3 - 2 * t)
			for _, m in list do
				m.part.CFrame = m.from:Lerp(m.to, e) + Vector3.new(0, math.sin(t * math.pi) * m.hop, 0)
			end
		end
		if t >= 1 then
			c:Disconnect()
			if done then
				done()
			end
		end
	end)
end

local function line(parent: Instance, a: Vector2, b: Vector2)
	local d = b - a
	local f = Box.frame(parent, {
		anchor = Vector2.new(0.5, 0.5),
		pos = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2),
		size = UDim2.fromOffset(d.Magnitude, 3),
		rot = math.deg(math.atan2(d.Y, d.X)),
		z = 5,
	}, Art.Black)
	local dot = Box.frame(parent, {
		anchor = Vector2.new(0.5, 0.5),
		pos = UDim2.fromOffset(b.X, b.Y),
		size = UDim2.fromOffset(13, 13),
		z = 6,
	}, Art.Red)
	Box.corner(dot, 7)
	Box.outline(dot, 3)
	return f, dot
end

-- A sprue frame around a part: two rails, two rungs and the little gates that hold it.
local function runner(model: Model, center: Vector3, size: Vector3)
	local w, t = size.X + 1.2, size.Y + 0.9
	local function bar(sz: Vector3, at: Vector3)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Material = Enum.Material.SmoothPlastic
		p.Color = rgb(168, 170, 178)
		p.Size = sz
		p.CFrame = CFrame.new(center + at)
		p.Parent = model
	end
	for _, s in { -1, 1 } do
		bar(Vector3.new(0.32, t, 0.32), Vector3.new(s * w / 2, 0, 0))
		bar(Vector3.new(w + 0.32, 0.32, 0.32), Vector3.new(0, s * t / 2, 0))
		bar(Vector3.new(0.7, 0.2, 0.2), Vector3.new(s * (w / 2 - 0.35), t * 0.16 * s, 0))
	end
end

-- What the fight did. Returns nothing; everything lives under `parent` and goes with it.
function Diagram.case(parent: Instance, case: Case, w: number, h: number)
	local host = Box.frame(parent, { size = UDim2.fromOffset(w, h), z = 2, name = "Case" })
	local _, world, cam = stage(host, w, h)
	local model = Look.statue(case.blocks, Look.scheme("Scrapper", "own"), 0.35)
	local dmg: { [number]: number } = {}
	local lost: { [number]: boolean } = {}
	local zone: { [number]: string } = {}
	local top = 1
	for i, b in case.blocks do
		zone[i] = Autopsy.zone(b, kindOf(b.id))
		for _, wd in case.wounds do
			if wd.x == b.x and wd.y == b.y and wd.z == b.z then
				dmg[i] = wd.dmg
				lost[i] = wd.lost ~= nil
				top = math.max(top, wd.dmg)
			end
		end
	end
	local gone: { [string]: boolean } = {}
	for _, p in case.report.parts do
		gone[p.zone] = p.lost and p.zone ~= "chest" and p.zone ~= "core"
	end
	local groups: { [string]: { BasePart } } = {}
	local half = 0
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local k = p:GetAttribute("K") :: number
			p.Material = Enum.Material.SmoothPlastic
			p.Color = PLASTIC
			local z = zone[k]
			groups[z] = groups[z] or {}
			table.insert(groups[z], p)
			if lost[k] and not gone[z] then
				p.Transparency = 0.7
			end
		end
	end
	-- Limbs that came off hang beside the machine at their own side, back on the runner.
	local movers: { Mover } = {}
	local spot: { [string]: Vector3 } = {}
	local boxes: { [string]: { mid: Vector3, size: Vector3 } } = {}
	for z, parts in groups do
		local lo: Vector3, hi: Vector3 = Vector3.one * 1e5, Vector3.one * -1e5
		for _, p in parts do
			local r, v, u = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector
			local e = Vector3.new(
				math.abs(r.X) * p.Size.X + math.abs(v.X) * p.Size.Y + math.abs(u.X) * p.Size.Z,
				math.abs(r.Y) * p.Size.X + math.abs(v.Y) * p.Size.Y + math.abs(u.Y) * p.Size.Z,
				math.abs(r.Z) * p.Size.X + math.abs(v.Z) * p.Size.Y + math.abs(u.Z) * p.Size.Z
			) / 2
			lo, hi = lo:Min(p.Position - e) :: Vector3, hi:Max(p.Position + e) :: Vector3
		end
		boxes[z] = { mid = (lo + hi) / 2, size = hi - lo }
		spot[z] = (lo + hi) / 2
		if not gone[z] then
			half = math.max(half, math.abs(lo.X), math.abs(hi.X))
		end
	end
	for _, z in { "legL", "legR", "armL", "armR" } do
		local bx = boxes[z]
		if gone[z] and bx then
			local side = if bx.mid.X < 0 then -1 else 1
			local y = math.max(bx.mid.Y, bx.size.Y / 2 + 0.6)
			local leg = if side < 0 then "legL" else "legR"
			if z ~= leg and gone[leg] then
				y = math.max(y, spot[leg].Y + boxes[leg].size.Y / 2 + bx.size.Y / 2 + 1.4)
			end
			local to = CFrame.new(side * (half + bx.size.X / 2 + 1.1), y, bx.mid.Z)
			spot[z] = to.Position
			runner(model, to.Position, bx.size)
			for _, p in groups[z] do
				local ghost = p:Clone()
				ghost.Color = rgb(120, 140, 190)
				ghost.Transparency = 0.82
				ghost.Parent = model
				table.insert(
					movers,
					{ part = p, from = p.CFrame, to = to * CFrame.new(bx.mid):ToObjectSpace(p.CFrame), hop = 1.5 }
				)
				p.CFrame = movers[#movers].to
			end
		end
	end
	model.Parent = world
	frameOn(cam, model, w, h, 196)
	if #movers > 0 then
		move(host, movers, 0.55, 0.4, function()
			Sfx.play("unsnap")
		end)
	end
	-- Ink the hits in, worst last.
	local seen = 0
	local order = table.clone(case.report.parts)
	table.sort(order, function(a: Autopsy.Part, b: Autopsy.Part): boolean
		return a.share < b.share
	end)
	for _, part in order do
		if part.share > 0 then
			seen += 1
			task.delay(0.45 + seen * 0.13, function()
				if host:IsDescendantOf(game) then
					Sfx.play("tick")
					for _, p in groups[part.zone] or {} do
						local k = p:GetAttribute("K") :: number
						Motion.tween(p, 0.25, { Color = heat(((dmg[k] or 0) / top) ^ 0.65) })
					end
				end
			end)
		end
	end
	-- Numbers on leader lines, biggest first, stacked down whichever side the part is on.
	local tags: { { part: Autopsy.Part, at: Vector2, left: boolean, y: number } } = {}
	for i = #order, 1, -1 do
		local p = order[i]
		if (p.share >= 7 or p.zone == case.shot) and #tags < 5 and spot[p.zone] then
			local at = project(cam, spot[p.zone], w, h)
			table.insert(tags, { part = p, at = at, left = at.X < w / 2, y = at.Y })
		end
	end
	local worst = case.shot or case.report.lead
	for _, left in { true, false } do
		local col = {}
		for _, t in tags do
			if t.left == left then
				table.insert(col, t)
			end
		end
		table.sort(col, function(a: any, b: any): boolean
			return a.at.Y < b.at.Y
		end)
		local y = 128
		for _, t in col do
			local tall = if t.part.zone == worst then 84 else 62
			y = math.max(y, math.min(t.at.Y - tall / 2, h - 170))
			t.y = y
			y += tall + 14
		end
	end
	for i, t in tags do
		local big = t.part.zone == worst
		local tw, th = if big then 164 else 126, if big then 84 else 62
		local x = if t.left then 16 else w - 16 - tw
		task.delay(0.95 + i * 0.12, function()
			if not host:IsDescendantOf(game) then
				return
			end
			line(host, Vector2.new(if t.left then x + tw else x, t.y + th / 2), t.at)
			local tag = Box.frame(
				host,
				{ pos = UDim2.fromOffset(x, t.y), size = UDim2.fromOffset(tw, th), z = 7 },
				if big then Art.Yellow else Art.White
			)
			Box.outline(tag, 4)
			Box.text(tag, {
				text = t.part.label,
				px = 18,
				fit = true,
				x = Enum.TextXAlignment.Center,
				pos = UDim2.fromOffset(8, if big then 8 else 4),
				size = UDim2.new(1, -16, 0, 22),
				z = 8,
			})
			Box.text(tag, {
				text = `{t.part.share}%`,
				px = if big then 44 else 27,
				font = Art.Display,
				x = Enum.TextXAlignment.Center,
				pos = UDim2.fromOffset(4, if big then 30 else 25),
				size = UDim2.new(1, -8, 0, if big then 46 else 32),
				z = 8,
			})
			Motion.pop(tag, 0.3)
			Sfx.play("tick")
		end)
	end
end

-- A palm-sized kit with one part marked in red.
function Diagram.mini(parent: Instance, blocks: { Autopsy.Block }, mark: string?, w: number, h: number)
	local _, world, cam = stage(parent, w, h)
	local model = Look.statue(blocks, Look.scheme("Scrapper", "own"), 0.35)
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local b = blocks[p:GetAttribute("K") :: number]
			p.Material = Enum.Material.SmoothPlastic
			p.Color = if mark and b and Autopsy.zone(b, kindOf(b.id)) == mark then Art.Red else rgb(196, 192, 186)
		end
	end
	model.Parent = world
	local box, size = model:GetBoundingBox()
	local far = math.max(size.Y, size.X * h / w) / 2 / TAN * 1.12
	cam.CFrame = CFrame.new(box.Position)
		* CFrame.Angles(0, math.rad(196), 0)
		* CFrame.Angles(-math.rad(7), 0, 0)
		* CFrame.new(0, 0, far + size.Z / 2)
end

-- The same machine mended and painted, with the new part flying in and snapping home.
function Diagram.fixed(
	parent: Instance,
	blocks: { Autopsy.Block },
	scheme: any,
	op: Autopsy.Op,
	w: number,
	h: number,
	done: () -> ()
)
	local host = Box.frame(parent, { size = UDim2.fromOffset(w, h), z = 2, name = "Fixed" })
	local _, world, cam = stage(host, w, h)
	local model = Look.statue(blocks :: any, scheme, 0.35)
	model.Parent = world
	frameOn(cam, model, w, h, 196)
	Doll.crew(model, scheme)
	local movers: { Mover } = {}
	local mid = Vector3.zero
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local b = blocks[p:GetAttribute("K") :: number]
			if b and b.x == op.x and b.y == op.y and b.z == op.z then
				mid += p.Position
				table.insert(movers, { part = p, from = p.CFrame, to = p.CFrame, hop = 0 })
			end
		end
	end
	mid /= math.max(1, #movers)
	local side = if mid.X < 0 then -1 else 1
	local start = CFrame.new(mid + Vector3.new(side * 9, 2, -9)) * CFrame.Angles(0.5, 1.4 * side, 0.6)
	for _, m in movers do
		m.from = start * CFrame.new(mid):ToObjectSpace(m.to)
	end
	move(host, movers, 0.12, 0.38, function()
		local at = project(cam, mid, w, h)
		for _, m in movers do
			local c = m.part.Color
			m.part.Color = Color3.new(1, 1, 1)
			Motion.tween(m.part, 0.6, { Color = c })
		end
		local ring = Box.frame(host, {
			anchor = Vector2.new(0.5, 0.5),
			pos = UDim2.fromOffset(at.X, at.Y),
			size = UDim2.fromOffset(60, 60),
			z = 6,
		})
		Box.corner(ring, 200)
		local s = Instance.new("UIStroke")
		s.Color = Art.Yellow
		s.Thickness = 9
		s.Parent = ring
		Motion.tween(ring, 0.45, { Size = UDim2.fromOffset(240, 240) })
		Motion.tween(s, 0.45, { Thickness = 0, Transparency = 1 })
		Sfx.play("refit")
		done()
	end)
end

return Diagram
