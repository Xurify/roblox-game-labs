--!strict
-- Peg people: a turned wooden body and a round head. They are the players and dolls in the view from above, and sit at
-- the fire until real people do.
--   Pegs.load()                                 carve (yields, about 0.2 s)
--   Pegs.new(parent, kind, colour, tall): BasePart?
--       kind: "you" and "doll" (colour = the shirt), or a person's name (colour = their yarn)
--   Pegs.put(peg, at)                           at: CFrame on the floor; it looks towards -z
local Mesh = require(script.Parent.Kit.Mesh)
local Sewing = require(script.Parent.Kit.Sewing)

local Pegs = {}
local v2, v3, cf = Vector2.new, Vector3.new, CFrame.new
local INK = Color3.fromRGB(34, 26, 44)
local WOOD, WOODLOW = Color3.fromHex("DDA76E"), Color3.fromHex("8E5A31")
local JACKET = Color3.fromHex("3A3560")
local WHITE = Color3.new(1, 1, 1)
local made: { [string]: MeshPart } = {}

-- 1 stud tall. The parts that take the colour are white and separate from the parts that do not.
local function body(b: Mesh.Builder, c: Color3)
	b:lathe({
		v2(0.2, 0),
		v2(0.235, 0.03),
		v2(0.225, 0.2),
		v2(0.19, 0.42),
		v2(0.14, 0.53),
		v2(0.07, 0.58),
	}, 20, nil, c)
end
local function head(b: Mesh.Builder, skin: Color3, shut: boolean, hair: Color3?)
	b:blob(v3(0.42, 0.42, 0.42), 2, cf(0, 0.72, 0), skin)
	for s = -1, 1, 2 do
		if shut then
			-- two lids, painted
			for k = -1, 1 do
				b:box(
					v3(0.045, 0.018, 0.02),
					0.004,
					cf(
						s * 0.085 + k * 0.036,
						0.705 + math.abs(k) * 0.012,
						-0.196 + math.abs(s * 0.085 + k * 0.036) * 0.16
					) * CFrame.Angles(0, 0, k * 0.5),
					INK
				)
			end
		else
			b:blob(v3(0.045, 0.055, 0.03), 1, cf(s * 0.08, 0.715, -0.196), INK)
		end
	end
	if hair then
		b:blob(v3(0.46, 0.4, 0.45), 2, cf(0, 0.785, 0.035), hair, function(d)
			-- a fringe: nothing in front of the face
			return if d.Z < -0.2 and d.Y < 0.55 then 0.6 else 1
		end)
	end
end
local function done(b: Mesh.Builder, name: string): MeshPart?
	b:shade({ low = 0.72, high = 1.06, grain = 0.02, under = 0.25 })
	return b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = name })
end

function Pegs.load()
	local jobs: { [string]: () -> MeshPart? } = {
		you = function()
			local b = Mesh.new()
			body(b, JACKET)
			head(b, Color3.fromHex("F0C49A"), false, Color3.fromHex("8A3F22"))
			return done(b, "You")
		end,
		doll = function()
			local b = Mesh.new()
			body(b, WOODLOW)
			b:lathe({ v2(0.15, 0.5), v2(0.16, 0.53), v2(0.08, 0.58) }, 16, nil, WOODLOW)
			head(b, WOOD, true, nil) -- bare wood, so nobody takes it for you
			return done(b, "Doll")
		end,
		shirt = function() -- the coloured front between the jacket's halves
			local b = Mesh.new()
			b:lathe(
				{ v2(0.22, 0.02), v2(0.243, 0.05), v2(0.233, 0.2), v2(0.198, 0.42), v2(0.15, 0.53) },
				20,
				nil,
				WHITE
			)
			-- keep only what looks forward
			local f = {}
			for i = 1, #b.f, 3 do
				local m = (b.p[b.f[i]] + b.p[b.f[i + 1]] + b.p[b.f[i + 2]]) / 3
				if m.Z < -0.12 then
					for k = 0, 2 do
						table.insert(f, b.f[i + k])
					end
				end
			end
			b.f = f
			b:shade({ low = 0.8, high = 1.05, grain = 0.02 })
			return b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = "Shirt" })
		end,
		coat = function()
			local b = Mesh.new()
			body(b, WHITE)
			b:shade({ low = 0.72, high = 1.06, grain = 0.03, under = 0.25 })
			return b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = "Coat" })
		end,
		cap = function()
			local b = Mesh.new()
			b:lathe(
				{ v2(0.225, 0.77), v2(0.22, 0.86), v2(0.16, 0.95), v2(0.06, 0.99), v2(0, 0.99) },
				20,
				cf(0, 0, 0.01),
				WHITE
			)
			b:shade({ low = 0.8, high = 1.05, grain = 0.03 })
			return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "Cap" })
		end,
		bowler = function()
			local b = Mesh.new()
			b:lathe(
				{ v2(0.3, 0.83), v2(0.3, 0.85), v2(0.2, 0.86), v2(0.2, 0.96), v2(0.14, 1.03), v2(0, 1.05) },
				20,
				cf(0, 0, 0.01),
				WHITE
			)
			b:shade({ low = 0.75, high = 1.05, grain = 0.03 })
			return b:build({ smooth = 50, material = Enum.Material.SmoothPlastic, name = "Bowler" })
		end,
		boat = function()
			local b = Mesh.new()
			b:extrude(
				{ v2(-0.3, 0.82), v2(0.3, 0.82), v2(0.2, 0.94), v2(0, 1.12), v2(-0.2, 0.94) },
				0.3,
				0.02,
				cf(0, 0, 0),
				WHITE
			)
			b:shade({ low = 0.8, high = 1.05, grain = 0.02 })
			return b:build({ smooth = 20, material = Enum.Material.SmoothPlastic, name = "Boat" })
		end,
		trim = function() -- the cream band and the bobble
			local b = Mesh.new()
			b:lathe(
				{ v2(0.232, 0.755), v2(0.25, 0.775), v2(0.25, 0.81), v2(0.23, 0.83) },
				20,
				cf(0, 0, 0.01),
				Sewing.cotton
			)
			b:blob(v3(0.13, 0.13, 0.13), 1, cf(0, 1.02, 0.01), Sewing.cotton)
			b:shade({ low = 0.9, high = 1.05, grain = 0.02 })
			return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, name = "Trim" })
		end,
	}
	for name, skin in Sewing.skin do
		jobs["head" .. name] = function()
			local b = Mesh.new()
			local hair = Sewing.hair[name]
			head(b, skin, false, nil)
			for s = -1, 1, 2 do
				b:blob(v3(0.12, 0.26, 0.14), 1, cf(s * 0.19, 0.66, 0.03), hair)
				b:blob(v3(0.05, 0.035, 0.02), 1, cf(s * 0.13, 0.665, -0.172), Color3.fromHex("F09C86"))
			end
			b:blob(v3(0.42, 0.34, 0.3), 1, cf(0, 0.72, 0.09), hair)
			return done(b, "Head")
		end
	end
	made = Mesh.all(jobs)
	Pegs.loaded = true
end
Pegs.loaded = false

function Pegs.new(parent: Instance, kind: string, colour: Color3, tall: number): BasePart
	-- the pieces share one middle, so one invisible part carries them all
	local hold = Instance.new("Part")
	hold.Name = "Peg"
	hold.Anchored = true
	hold.CanCollide, hold.CanQuery, hold.CanTouch = false, false, false
	hold.CastShadow = false
	hold.Transparency = 1
	hold.Size = Vector3.one * 0.05
	hold.CFrame = CFrame.identity
	local function add(name: string, tint: Color3?)
		local t = made[name]
		if t then
			local p = Mesh.attach(t, hold, nil, tall)
			p.CastShadow = true
			if tint then
				p.Color = tint
			end
		end
	end
	if kind == "you" or kind == "doll" then
		add(kind)
		add("shirt", colour)
	else
		add("coat", colour)
		add(if made["head" .. kind] then "head" .. kind else "headLeah")
		add(if kind == "Noah" then "bowler" elseif kind == "Liam" then "boat" else "cap", colour)
		if kind ~= "Noah" and kind ~= "Liam" then
			add("trim")
		end
	end
	if #hold:GetChildren() == 0 then
		-- the engine refused meshes: a cone and a ball
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Size = Vector3.one * tall * 0.8
		b.Color = colour
		b.CanCollide, b.CanQuery, b.CanTouch = false, false, false
		b.Massless = true
		local w = Instance.new("Weld")
		w.Part0, w.Part1 = hold, b
		w.C0 = cf(0, tall * 0.4, 0)
		w.Parent = b
		b.Parent = hold
	end
	hold.Parent = parent
	return hold
end

function Pegs.put(peg: BasePart, at: CFrame)
	peg.CFrame = at
end

return Pegs
