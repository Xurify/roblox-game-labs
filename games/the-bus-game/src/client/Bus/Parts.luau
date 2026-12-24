--!strict
--!native
--[[ Parts: what you bolt on the outside of the bus in the workshop. The ids are those of the shop (docs/contract.md, "Pay").
  local p = Parts.build(shell)
  p.list.horns:set(k)      0 not there, 0 to 1 while somebody bolts it on, 1 tight
What stands inside (seats, curtains, thermos, bread, bell) belongs to Inside. ]]
local Road = script.Parent.Parent.Road
local Carve = require(Road.Kit.Carve)
local Mesh = require(Road.Kit.Mesh)
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Paints = require(script.Parent.Paints)
local Shell = require(script.Parent.Shell)

local Parts = {}

local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, cos, sin = math.pi, math.cos, math.sin
local C = Paints.colour

export type Piece = { part: BasePart, home: CFrame, size: Vector3 }
export type Part = { pieces: { Piece }, from: Vector3, k: number, set: (Part, number, number?) -> () }

-- on its way it hovers in front of its place and trembles with every turn of the spanner
-- pop: 1 at the moment it sits, then down to 0: it is a little too big for a blink
local function set(self: Part, k: number, pop: number?)
	self.k = k
	local far = (1 - math.min(k * 1.25, 1)) ^ 2
	local shake = if k > 0 and k < 1 then sin(k * 90) * 0.05 * (1 - k) else 0
	for _, p in self.pieces do
		p.part.Transparency = if k <= 0 then 1 else 0
		p.part.CastShadow = k > 0
		p.part.Size = p.size * (1 + 0.14 * (pop or 0))
		p.part.CFrame = p.home + self.from * far
		if shake ~= 0 then
			p.part.CFrame *= ang(shake, 0, shake)
		end
		for _, l in p.part:GetChildren() do
			if l:IsA("SpotLight") then
				l.Enabled = k >= 1
			end
		end
	end
end

function Parts.build(shell: Shell.Shell): { [string]: Part }
	local s = shell.outer
	local folder = Instance.new("Folder")
	folder.Name = "Parts"
	folder.Parent = shell.model
	local list: { [string]: Part } = {}
	local function add(id: string, from: Vector3, parts: { BasePart? })
		local pieces: { Piece } = {}
		for _, p in parts do
			if p then
				p.Parent = folder
				table.insert(pieces, { part = p, home = p.CFrame, size = p.Size })
			end
		end
		local part: Part = { pieces = pieces, from = from, k = 0, set = set }
		part:set(0)
		list[id] = part
	end
	local function make(b: Mesh.Builder, name: string): MeshPart?
		b:shade({ low = 0.86, high = 1.05, under = 0.25, grain = 0.05 })
		return Carve.set(b, nil, CFrame.identity, { smooth = 45, name = name, reflectance = 0.06 })
	end

	-- the spare wheel on its hook beside the hatch
	local wheel = shell.wheels[1]
	if wheel then
		local w = wheel.part:Clone()
		w.Size *= 0.86
		w.CFrame = cf(4.5, 2.3, 25.35) * ang(0, -pi / 2, 0) * cf((wheel.part:GetAttribute("Offset") :: Vector3) * 0.86)
		add("spare", v3(0, 0, 3), { w })
	end

	-- two brass trumpets along the edge of the roof
	local h = Mesh.new()
	for _, x in { -1, 1 } do
		for i = 0, 1 do
			local long = 4.4 - i * 1.3
			local home = cf((7.7 + i * 0.75) * x, 10.75 + i * 0.35, -18.4) * ang(-0.05, -0.05 * x, 0)
			h:lathe({
				v2(0.16, 0),
				v2(0.17, long * 0.45),
				v2(0.26, long * 0.72),
				v2(0.46, long * 0.9),
				v2(0.86, long),
				v2(0.9, long + 0.06),
				v2(0.78, long + 0.02),
				v2(0.32, long * 0.85),
				v2(0.05, long * 0.7),
			}, 20, home * ang(-pi / 2, 0, 0), C.brass)
			h:blob(v3(0.62, 0.62, 0.7), 2, home * cf(0, 0, 0.1), C.coral)
			for _, z in { 0.7, 2 } do
				h:tube({ (home * cf(0, 0, -z)).Position, (home * cf(-0.35 * x, -0.9, -z)).Position }, 0.08, 6, C.iron)
			end
		end
	end
	add("horns", v3(0, 3, -1), { make(h, "Horns") })

	-- two search lamps on the roof, one on each side of the sign
	local l = Mesh.new()
	local lit: { BasePart? } = {}
	for _, x in { -1, 1 } do
		local home = cf(6.1 * x, 12.7, -21.2) * ang(-0.1, -0.1 * x, 0)
		local turn = home * ang(-pi / 2, 0, 0)
		l:lathe(
			{ v2(0.2, -1), v2(0.8, -0.7), v2(1.1, 0), v2(1.16, 0.34), v2(1.02, 0.4), v2(0.94, 0.26) },
			24,
			turn,
			C.teal
		)
		l:lathe({ v2(1.18, 0.2), v2(1.2, 0.3), v2(1.18, 0.4) }, 24, turn, C.brass)
		l:tube({ (home * cf(0, -1, 0.2)).Position, (home * cf(0, -2.6, 0.2)).Position }, 0.16, 8, C.brass)
		local lens = Shell.lens(0.98, 0.26, Color3.new(1, 1, 1), Color3.fromRGB(190, 120, 50))
		local p =
			Carve.set(lens, nil, turn * cf(0, 0.26, 0), { smooth = 60, name = "Search", material = Enum.Material.Neon })
		if p then
			p.Color = Color3.fromRGB(180, 150, 104)
			p.CastShadow = false
			local spot = Instance.new("SpotLight")
			-- the lens looks along +Y of its mesh
			spot.Face = Enum.NormalId.Top
			spot.Angle, spot.Range, spot.Brightness = 46, 60, 2.6
			spot.Color = Color3.fromRGB(255, 226, 176)
			spot.Parent = p
			table.insert(lit, p)
		end
	end
	table.insert(lit, make(l, "SearchLamps"))
	add("lamps", v3(0, 3.5, -1), lit)

	-- the winch: a drum of rope on the bumper, with a hook
	local w = Mesh.new()
	local at = cf(0, -0.35, -26.95)
	w:lathe(
		{ v2(0.75, -1.35), v2(0.75, -1.15), v2(0.46, -1.1), v2(0.46, 1.1), v2(0.75, 1.15), v2(0.75, 1.35) },
		20,
		at * ang(0, 0, pi / 2),
		C.iron
	)
	for i = 0, 12 do
		local x = -0.98 + i * 0.163
		w:lathe({ v2(0.48, -0.08), v2(0.6, 0), v2(0.48, 0.08) }, 14, at * cf(x, 0, 0) * ang(0, 0, pi / 2), C.honey)
	end
	for _, x in { -1.55, 1.55 } do
		w:box(v3(0.22, 1.5, 1.5), 0.07, at * cf(x, 0, 0.1), C.coral)
	end
	w:tube(
		Mesh.curve(
			{ (at * cf(1.7, 0, 0)).Position, (at * cf(2.1, 0, 0)).Position, (at * cf(2.1, 0.6, -0.1)).Position },
			3
		),
		0.09,
		6,
		C.brass
	)
	local hook = {}
	for i = 0, 8 do
		local t = -0.6 + i / 8 * 4
		hook[i + 1] = (at * cf(0.2, -0.75, -0.62) * cf(cos(t) * 0.26, sin(t) * 0.26, 0)).Position
	end
	w:tube({ (at * cf(0.2, 0, -0.58)).Position, hook[4] }, 0.07, 6, C.honey)
	w:tube(hook, 0.09, 7, C.brass)
	add("winch", v3(0, 0, -3), { make(w, "Winch") })

	-- a second chimney for the second tap
	local c = Mesh.new()
	local x, z = BusPlan.TEA.X - 0.6, BusPlan.TEA.Z - 2
	local base = s:roof(x) - 0.6
	c:tube(Mesh.curve({ v3(x, base, z), v3(x, base + 1.4, z), v3(x + 0.3, base + 2, z) }, 4), 0.27, 10, C.brass)
	c:lathe({ v2(0.62, 0), v2(0.58, 0.1), v2(0, 0.5) }, 14, cf(x + 0.3, base + 2.25, z), C.teal)
	add("cocoa2", v3(0, 3, 0), { make(c, "Chimney2") })
	return list
end

return Parts
