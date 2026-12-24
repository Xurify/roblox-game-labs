--!strict
-- Small helpers to build with: parts, walls with holes, and rigs (things whose pieces turn and slide).
local Make = {}

export type Hole = { a0: number, a1: number, y0: number, y1: number }

function Make.hex(s: string): Color3
	return Color3.fromHex(s)
end

function Make.part(
	parent: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- A wall along x (axis "z": it stands across z) or along z (axis "x"), with holes cut out of it.
function Make.wall(
	parent: Instance,
	origin: Vector3,
	axis: string,
	at: number,
	thick: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	holes: { Hole },
	color: Color3,
	material: Enum.Material?
)
	local cuts = { a0, a1 }
	for _, h in holes do
		if h.a0 > a0 and h.a0 < a1 then
			table.insert(cuts, h.a0)
		end
		if h.a1 > a0 and h.a1 < a1 then
			table.insert(cuts, h.a1)
		end
	end
	table.sort(cuts)
	local function put(l: number, r: number, b: number, t: number)
		if r - l < 0.01 or t - b < 0.01 then
			return
		end
		local mid, y = (l + r) / 2, (b + t) / 2
		local size, pos
		if axis == "z" then
			size, pos = Vector3.new(r - l, t - b, thick), Vector3.new(mid, y, at)
		else
			size, pos = Vector3.new(thick, t - b, r - l), Vector3.new(at, y, mid)
		end
		Make.part(parent, size, CFrame.new(origin + pos), color, material)
	end
	for i = 1, #cuts - 1 do
		local l, r = cuts[i], cuts[i + 1]
		local mid = (l + r) / 2
		local spans = { { y0, y1 } }
		for _, h in holes do
			if mid > h.a0 and mid < h.a1 then
				local next = {}
				for _, s in spans do
					if h.y1 <= s[1] or h.y0 >= s[2] then
						table.insert(next, s)
					else
						if h.y0 > s[1] then
							table.insert(next, { s[1], h.y0 })
						end
						if h.y1 < s[2] then
							table.insert(next, { h.y1, s[2] })
						end
					end
				end
				spans = next
			end
		end
		for _, s in spans do
			put(l, r, s[1], s[2])
		end
	end
end

type Group = { pivot: CFrame, cf: CFrame, parts: { { part: BasePart, at: CFrame } } }
export type Rig = {
	model: Model,
	base: CFrame,
	groups: { [string]: Group },
	-- size, position and turn are relative to the thing: x right, y up from its foot, z to its back (front looks to -z)
	add: (
		group: string?,
		size: Vector3,
		at: CFrame,
		color: Color3,
		material: Enum.Material?,
		shape: Enum.PartType?
	) -> Part,
	-- drawn parts (Shape.parts) that were drawn in the thing's own space; at = where that space sits, scale = its size
	mesh: (group: string?, parts: { MeshPart }, at: CFrame?, scale: number?) -> { MeshPart },
	joint: (name: string, pivot: CFrame) -> (),
	turn: (name: string, cf: CFrame) -> (),
	place: (CFrame) -> (),
}

function Make.rig(name: string, base: CFrame, parent: Instance): Rig
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	local groups: { [string]: Group } = { body = { pivot = CFrame.identity, cf = CFrame.identity, parts = {} } }
	local rig: Rig
	local function update(g: Group)
		local at = rig.base * g.pivot * g.cf * g.pivot:Inverse()
		for _, p in g.parts do
			p.part.CFrame = at * p.at
		end
	end
	rig = {
		model = model,
		base = base,
		groups = groups,
		add = function(
			group: string?,
			size: Vector3,
			at: CFrame,
			color: Color3,
			material: Enum.Material?,
			shape: Enum.PartType?
		): Part
			local g = groups[group or "body"]
			local p = Make.part(model, size, rig.base * at, color, material, shape)
			table.insert(g.parts, { part = p, at = at })
			return p
		end,
		mesh = function(group: string?, parts: { MeshPart }, at: CFrame?, scale: number?): { MeshPart }
			local g = groups[group or "body"]
			local k = scale or 1
			local out = {}
			for _, template in parts do
				local p = template:Clone()
				local off = template:GetAttribute("Offset") :: Vector3
				if k ~= 1 then
					p.Size = template.Size * k
				end
				local cf = (at or CFrame.identity) * CFrame.new(off * k)
				p.CFrame = rig.base * g.pivot * g.cf * g.pivot:Inverse() * cf
				p.Parent = model
				table.insert(g.parts, { part = p, at = cf })
				table.insert(out, p)
			end
			return out
		end,
		joint = function(n: string, pivot: CFrame)
			groups[n] = { pivot = pivot, cf = CFrame.identity, parts = {} } :: Group
		end,
		turn = function(n: string, cf: CFrame)
			local g = groups[n]
			g.cf = cf
			update(g)
		end,
		place = function(cf: CFrame)
			rig.base = cf
			for _, g in groups do
				update(g)
			end
		end,
	}
	return rig
end

return Make
