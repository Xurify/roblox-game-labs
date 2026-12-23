--!strict
-- A long corridor: doors, one runner of carpet, pools of light, the lift at the end. z from +10 (near) to -120.
local Carpet = require(script.Parent.Carpet)
local Weave = require(script.Parent.Weave)
local Props = require(script.Parent.Props)
local Looks = require(script.Parent.Looks)
local Hall = require(script.Parent.Hall)
local Make = require(script.Parent.Make)
local Lounge = require(script.Parent.Lounge)

local Corridor = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
Corridor.W, Corridor.H, Corridor.L = 19, 17, 132

local function door(p: Props.Drawing, z: number, side: number)
	local at = cf(side * Corridor.W / 2, 0, z) * ang(0, if side > 0 then pi / 2 else -pi / 2, 0)
	local d, w, b = p("dark"), p("wood"), p("brass")
	for x = -1, 1, 2 do
		d:box(v3(0.8, 10.6, 0.9), 0.12, at * cf(x * 2.9, 5.3, -0.2))
		b:box(v3(0.14, 10.4, 0.14), 0.03, at * cf(x * 2.45, 5.2, -0.6))
	end
	d:box(v3(7.2, 1, 1.1), 0.16, at * cf(0, 10.9, -0.25))
	w:box(v3(5, 10.4, 0.3), 0.03, at * cf(0, 5.2, 0.02))
	for x = -1, 1, 2 do
		d:box(v3(1.9, 5, 0.14), 0.06, at * cf(x * 1.12, 7.1, -0.18))
		w:box(v3(1.6, 4.7, 0.2), 0.08, at * cf(x * 1.12, 7.1, -0.22))
		d:box(v3(1.9, 2.9, 0.14), 0.06, at * cf(x * 1.12, 2.3, -0.18))
		w:box(v3(1.6, 2.6, 0.2), 0.08, at * cf(x * 1.12, 2.3, -0.22))
	end
	b:lathe(
		{ v2(0.1, 0), v2(0.12, 0.3), v2(0.3, 0.42), v2(0.3, 0.6), v2(0, 0.7) },
		14,
		at * cf(1.95, 4.3, -0.15) * ang(-pi / 2, 0, 0)
	)
	b:lathe({ v2(0.62, 0), v2(0.62, 0.08), v2(0, 0.1) }, 20, at * cf(0, 9.3, -0.2) * ang(-pi / 2, 0, 0))
end

function Corridor.build(parent: Instance, look: Looks.Look): (Folder, Props.Set, Carpet.Rug)
	Lounge.light(look)
	Weave.keep(look.skins)
	Weave.load(look.skins)
	local folder = Instance.new("Folder")
	folder.Name = "Corridor"
	folder.Parent = parent
	local props = Props.new(look)
	props:load({
		"sconce",
		"console",
		"lamp",
		"vase",
		"plinth",
		"pin",
		"bell",
		"cases",
		"trolley",
		"chair",
		"candle",
		"crown",
	})
	local W, H, L = Corridor.W, Corridor.H, Corridor.L
	local mid = -L / 2 + 12
	local shell = props:sculpt("shell", function(p: Props.Drawing)
		p("floor"):box(v3(W, 1, L), 0.02, cf(0, -0.5, mid))
		p("ceiling"):box(v3(W, 0.6, L), 0.02, cf(0, H + 0.3, mid))
		for i = 0, 9 do
			p("beam"):box(v3(W, 1, 1.3), 0.15, cf(0, H - 0.4, 5 - i * 14))
		end
	end)
	shell.Parent = folder
	for side = -1, 1, 2 do
		local posts = {}
		for i = 0, 8 do
			table.insert(posts, -L / 2 + 10 + i * 14)
		end
		local wall = props:sculpt("wall", function(p: Props.Drawing)
			Hall.wall(p, L, H, {}, 6, posts)
		end)
		wall:PivotTo(cf(side * W / 2, 0, mid) * ang(0, if side > 0 then pi / 2 else -pi / 2, 0))
		wall.Parent = folder
	end
	local doors = props:sculpt("doors", function(p: Props.Drawing)
		for i = 0, 8 do
			door(p, 0 - i * 14, -1)
			door(p, 0 - i * 14, 1)
		end
	end)
	doors.Parent = folder
	for i = 0, 8 do
		for side = -1, 1, 2 do
			-- some lamps are out: pools of light with dark between
			-- and the lamps above the thing are out, so it is seen against the light behind it
			local lit = (i == 1 and side < 0) or (i == 5 and side > 0) or i == 6 or i == 8
			local at = cf(side * (W / 2 - 1.3), 9.4, 7 - i * 14) * ang(0, if side > 0 then pi / 2 else -pi / 2, 0)
			local s = props:put("sconce", at, folder)
			if lit then
				Make.point(folder, (at * cf(0, 1.4, -1.9)).Position, look.lamp, if i == 1 then 0.9 else 1.5, 21, i < 7)
			else
				local glass = s:FindFirstChild("shade")
				if glass and glass:IsA("BasePart") then
					glass.Material = Enum.Material.SmoothPlastic
					glass.Color = Color3.fromRGB(120, 104, 84)
				end
			end
		end
	end
	local back = -L + 12
	local wall = props:sculpt("wall", function(p: Props.Drawing)
		Hall.wall(p, W, H, { { x = 0, w = 10, y0 = 0, y1 = 12.5 } }, 6, {})
		Hall.lift(p, 2.2)
	end)
	wall:PivotTo(cf(0, 0, back) * ang(0, pi, 0))
	wall.Parent = folder
	Make.point(folder, v3(0, 9, back - 4), Color3.fromRGB(255, 210, 140), 2.4, 20)
	Make.spot(folder, v3(0, 9, back - 6), v3(0, 0, back + 40), Color3.fromRGB(255, 196, 116), 8, 60, 60, true)
	local rug = Carpet.new(folder, cf(0, 0, mid), {
		width = 14,
		depth = L - 6,
		border = 2.2,
		cell = 0.42,
		field = Weave.get(look.carpet),
		edge = Weave.get(look.border),
		fringeEnds = false,
	})
	return folder, props, rug
end
Corridor.mid = -Corridor.L / 2 + 12

return Corridor
