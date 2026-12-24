--!strict
-- The cat has it: a soft paw comes down over the picture, dark fur and purring, then light between the toes.
--   local p = Paw.new(parent)    p.play()    p.step(dt, camera)
local Look = require(script.Parent.Parent.Look)
local Spring = require(script.Parent.Parent.Ui.Spring)
local Workspace = game:GetService("Workspace")
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local FUR, LIGHT, PAD = Color3.fromRGB(214, 126, 56), Color3.fromRGB(240, 196, 146), Color3.fromRGB(206, 112, 112)

return {
	new = function(parent: Instance)
		local model = Look.model(nil, "Paw")
		local parts: { BasePart } = {}
		local rest: { { at: CFrame, toe: number } } = {}
		local function add(size: Vector3, at: CFrame, c: Color3, toe: number, m: Enum.Material?)
			local p = Look.part(model, "egg", size, cf(), c, m or Enum.Material.Fabric)
			p.CastShadow = false
			p:SetAttribute("Full", size)
			table.insert(parts, p)
			table.insert(rest, { at = at, toe = toe })
		end
		-- seen from below: the big pad, four toes in front, the arm goes up and away. Units: 1 = distance to the lens
		add(v3(1.9, 1.5, 0.7), cf(0, 0.2, -0.28), FUR, 0)
		add(v3(1.7, 2.6, 0.9), cf(0.1, 1.4, -0.6), FUR, 0)
		add(v3(0.86, 0.6, 0.3), cf(0, 0.16, 0.02), PAD, 0, Enum.Material.SmoothPlastic)
		for i, x in { -0.72, -0.26, 0.26, 0.72 } do
			local y = -0.52 + 0.3 * math.abs(x) ^ 1.6
			add(
				v3(0.56, 0.86, 0.6),
				cf(x * 1.05, y, -0.16) * ang(0, 0, x * -0.35),
				if i % 2 == 0 then FUR else LIGHT,
				i
			)
			add(
				v3(0.27, 0.34, 0.2),
				cf(x * 1.05, y + 0.04, 0.12) * ang(0, 0, x * -0.35),
				PAD,
				i,
				Enum.Material.SmoothPlastic
			)
			for j = -2, 2 do -- tufts between the toes
				add(
					v3(0.07, 0.34, 0.09),
					cf(x * 1.05 + 0.26 + j * 0.03, y + 0.16 + j * 0.04, 0.02) * ang(0, 0, 0.2 + j * 0.16),
					LIGHT,
					i
				)
			end
		end
		local t = math.huge
		local come = Spring.new(0, 1.7, 0.8)
		local open = Spring.new(0, 1.6, 0.85)
		local places: { CFrame } = {}
		return {
			busy = function(): boolean
				return t < 1.9
			end,
			play = function()
				t = 0
				come.x, come.v, open.x, open.v = 0, 0, 0, 0
				model.Parent = parent
			end,
			step = function(dt: number, cam: CFrame, fov: number)
				if t == math.huge then
					return
				end
				t += dt
				come.goal = if t < 1.15 then 1 else 0
				come.f = (if t < 1.15 then 2.1 else 1.1) * 2 * math.pi
				open.goal = if t > 0.62 then 1 else 0
				local c, o = come:step(dt), open:step(dt)
				if t > 1.2 and c < 0.02 then
					t = math.huge
					model.Parent = nil
					return
				end
				local k = 0.34 -- so close that no wall gets between
				local wide = math.tan(math.rad(fov / 2)) * 1.5
				local breathe = 0.02 * math.sin(t * 34)
				for i, r in rest do
					local at = r.at
					if r.toe > 0 then
						-- the toes spread, light falls between them
						local side = r.toe - 2.5
						at = cf(side * 0.2 * o, -0.1 * o, 0) * at * ang(-0.35 * o, 0, side * -0.12 * o)
					end
					local p = at.Position * wide
					parts[i].Size = parts[i]:GetAttribute("Full") :: Vector3 * wide * k
					places[i] = cam
						* cf(0, (1 - c) * 2.7 * k * wide, 0)
						* ang((1 - c) * -0.5, 0, 0)
						* cf(p.X * k, (p.Y + breathe) * k, (-1 + at.Z * wide * 0.8) * k)
						* at.Rotation
				end
				Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
			end,
		}
	end,
}
