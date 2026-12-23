--!strict
-- The sculpted athletes: jersey, shorts, high-tops, headbands and eight different heads.
-- Every piece hangs from its joint: limbs point down -Y, faces look down -Z.
local Kit = script.Parent:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Art = {}

local rgb = Color3.fromRGB
local V3 = Vector3.new
local V2 = Vector2.new
local PI = math.pi

Art.skins = { rgb(255, 205, 164), rgb(224, 160, 112), rgb(168, 104, 68), rgb(112, 68, 50) }
Art.hair = { rgb(44, 32, 44), rgb(120, 62, 36), rgb(238, 176, 76), rgb(58, 40, 66), rgb(206, 78, 52) }

export type Look = { main: Color3, dark: Color3, trim: Color3, skin: Color3 }

local function at(x: number, y: number, z: number): CFrame
	return CFrame.new(x, y, z)
end

local function flatRing(y: number, w: number, d: number, shape: number?, z: number?): any
	return Mesh.ring(CFrame.new(0, y, z or 0) * CFrame.Angles(PI / 2, 0, 0), w, d, 14, shape or 3)
end

local function finish(b: any): MeshPart?
	b:shade({ low = 0.8, tint = Theme.violet, grain = 0.015 })
	return b:build({ smooth = 55 })
end

local SHAPES: { [string]: (Look) -> any } = {}

function SHAPES.torso(l: Look): any
	local b = Mesh.new()
	b:loft({
		flatRing(-0.12, 1.12, 0.78),
		flatRing(0.3, 1.1, 0.76),
		flatRing(0.95, 1.4, 0.9),
		flatRing(1.45, 1.62, 0.95),
		flatRing(1.72, 1.36, 0.84),
		flatRing(1.86, 0.74, 0.62),
	}, { l.dark, l.main, l.main, l.main, l.main, l.trim })
	-- side panels and hem piping
	for _, s in { -1, 1 } do
		b:loft({
			Mesh.ring(at(s * 0.6, 0.02, 0) * CFrame.Angles(PI / 2, 0, 0), 0.26, 0.5, 8, 3),
			Mesh.ring(at(s * 0.68, 0.75, 0) * CFrame.Angles(PI / 2, 0, 0), 0.24, 0.5, 8, 3),
			Mesh.ring(at(s * 0.76, 1.3, 0) * CFrame.Angles(PI / 2, 0, 0), 0.16, 0.36, 8, 3),
		}, l.trim)
	end
	b:lathe({ V2(0.34, 1.8), V2(0.42, 1.9), V2(0.32, 2) }, 12, nil, l.trim)
	b:tube({ V3(0, 1.8, 0), V3(0, 2.15, 0) }, 0.26, 10, l.skin)
	return b
end

function SHAPES.hips(l: Look): any
	local b = Mesh.new()
	b:loft({
		flatRing(-0.42, 1.12, 0.82),
		flatRing(-0.1, 1.18, 0.84),
		flatRing(0.14, 1.1, 0.78),
		flatRing(0.24, 1.08, 0.76),
	}, { l.dark, l.dark, l.trim, l.trim })
	return b
end

function SHAPES.upper(l: Look): any
	local b = Mesh.new()
	b:blob(V3(0.74, 0.7, 0.74), 2, nil, l.main)
	b:tube({ V3(0, 0, 0), V3(0, -0.42, 0) }, function(t: number): number
		return 0.33 + t * 0.06
	end, 10, l.main)
	b:lathe({ V2(0.36, -0.46), V2(0.42, -0.42), V2(0.4, -0.34), V2(0.34, -0.32) }, 12, nil, l.trim)
	b:tube({ V3(0, -0.3, 0), V3(0, -0.92, 0) }, 0.23, 10, l.skin)
	b:blob(V3(0.48, 0.48, 0.48), 2, at(0, -0.92, 0), l.skin)
	return b
end

function SHAPES.fore(l: Look): any
	local b = Mesh.new()
	b:tube({ V3(0, 0, 0), V3(0, -0.4, 0), V3(0, -0.82, 0) }, function(t: number): number
		return 0.25 - t * 0.05
	end, 10, l.skin)
	b:lathe({ V2(0.22, -0.78), V2(0.29, -0.74), V2(0.29, -0.5), V2(0.22, -0.46) }, 12, nil, l.trim)
	-- a big mitten hand with a thumb, palm facing -Z
	b:blob(V3(0.56, 0.62, 0.36), 2, at(0, -1.02, 0), l.skin)
	b:blob(V3(0.2, 0.4, 0.22), 1, at(0.28, -0.94, -0.12) * CFrame.Angles(0, 0, 0.5), l.skin)
	return b
end

function SHAPES.thigh(l: Look): any
	local b = Mesh.new()
	b:tube({ V3(0, 0.05, 0), V3(0, -0.35, 0), V3(0, -0.68, 0) }, function(t: number): number
		return 0.36 + t * 0.06
	end, 12, l.dark)
	b:lathe({ V2(0.36, -0.74), V2(0.45, -0.7), V2(0.45, -0.6), V2(0.38, -0.56) }, 14, nil, l.trim)
	b:tube({ V3(0, -0.6, 0), V3(0, -1.02, 0) }, 0.27, 10, l.skin)
	-- knee pad
	b:blob(V3(0.62, 0.6, 0.6), 2, at(0, -1.04, -0.05), Theme.ink)
	b:blob(V3(0.4, 0.4, 0.3), 1, at(0, -1.04, -0.26), l.main)
	return b
end

function SHAPES.shin(l: Look): any
	local b = Mesh.new()
	b:tube({ V3(0, 0, 0), V3(0, -0.5, 0) }, 0.24, 10, l.skin)
	b:tube({ V3(0, -0.36, 0), V3(0, -0.98, 0) }, 0.27, 10, Theme.paper)
	b:lathe({ V2(0.27, -0.5), V2(0.31, -0.48), V2(0.31, -0.42), V2(0.27, -0.4) }, 12, nil, l.main)
	return b
end

-- High-top: origin at the ankle, sole 0.32 below it.
function SHAPES.shoe(l: Look): any
	local b = Mesh.new()
	b:loft({
		Mesh.ring(at(0, -0.02, 0.32), 0.42, 0.44, 12, 3),
		Mesh.ring(at(0, -0.02, 0.1), 0.56, 0.52, 12, 3),
		Mesh.ring(at(0, -0.06, -0.25), 0.6, 0.42, 12, 3),
		Mesh.ring(at(0, -0.1, -0.6), 0.6, 0.32, 12, 3),
		Mesh.ring(at(0, -0.13, -0.84), 0.4, 0.2, 12, 3),
	}, { l.main, l.main, l.main, Theme.paper, Theme.paper }, true, true)
	b:lathe({ V2(0.32, -0.1), V2(0.35, 0.26), V2(0.31, 0.34), V2(0.25, 0.34) }, 12, nil, l.main)
	b:loft({
		Mesh.ring(at(0, -0.25, 0.4), 0.5, 0.16, 12, 3),
		Mesh.ring(at(0, -0.25, 0), 0.66, 0.18, 12, 3),
		Mesh.ring(at(0, -0.25, -0.6), 0.7, 0.18, 12, 3),
		Mesh.ring(at(0, -0.24, -0.92), 0.48, 0.14, 12, 3),
	}, Theme.paper, true, true)
	for i = 0, 2 do
		b:box(V3(0.4, 0.06, 0.09), 0.02, at(0, 0.18 - i * 0.05, -0.26 - i * 0.15) * CFrame.Angles(0.5, 0, 0), Theme.ink)
	end
	b:lathe(
		{ V2(0.12, 0), V2(0.12, 0.05), V2(0, 0.06) },
		10,
		at(0.29, 0.1, 0) * CFrame.Angles(0, 0, -PI / 2),
		Theme.paper
	)
	b:lathe(
		{ V2(0.12, 0), V2(0.12, 0.05), V2(0, 0.06) },
		10,
		at(-0.29, 0.1, 0) * CFrame.Angles(0, 0, PI / 2),
		Theme.paper
	)
	return b
end

-- Heads. Origin at the neck, about 1.6 tall.
local function face(b: any, l: Look, mood: number)
	b:blob(V3(1.46, 1.46, 1.36), 3, at(0, 0.72, 0), l.skin, function(d: Vector3): number
		return if d.Y < -0.2 then 1 - 0.1 * math.abs(d.X) else 1
	end)
	b:blob(V3(0.28, 0.4, 0.26), 1, at(-0.73, 0.68, 0.04), l.skin)
	b:blob(V3(0.28, 0.4, 0.26), 1, at(0.73, 0.68, 0.04), l.skin)
	b:blob(V3(0.24, 0.2, 0.24), 1, at(0, 0.58, -0.7), l.skin:Lerp(rgb(214, 88, 74), 0.25))
	for _, s in { -1, 1 } do
		b:blob(V3(0.36, 0.44, 0.16), 2, at(s * 0.29, 0.78, -0.58) * CFrame.Angles(0, -s * 0.32, 0), Color3.new(1, 1, 1))
		b:blob(V3(0.2, 0.28, 0.12), 2, at(s * 0.26, 0.77, -0.665) * CFrame.Angles(0, -s * 0.28, 0), Theme.ink)
		b:blob(V3(0.07, 0.09, 0.06), 1, at(s * 0.26 + 0.05, 0.84, -0.725), Color3.new(1, 1, 1))
		local tilt = if mood == 1 then -0.34 elseif mood == 2 then 0.12 else -0.16
		b:box(V3(0.42, 0.1, 0.12), 0.03, at(s * 0.3, 1.07, -0.6) * CFrame.Angles(0.1, -s * 0.3, s * tilt), l.dark)
	end
	if mood == 2 then
		b:blob(V3(0.46, 0.26, 0.12), 1, at(0, 0.3, -0.58), rgb(130, 34, 52))
		b:box(V3(0.34, 0.08, 0.1), 0.02, at(0, 0.38, -0.61), Color3.new(1, 1, 1))
	else
		b:box(V3(0.34, 0.08, 0.1), 0.03, at(0.04, 0.3, -0.6) * CFrame.Angles(0, 0, 0.14), rgb(130, 34, 52))
	end
end

local function band(b: any, color: Color3, trim: Color3)
	local prof = { V2(0.735, 1.02), V2(0.79, 1.06), V2(0.785, 1.26), V2(0.7, 1.32) }
	b:lathe(prof, 20, CFrame.new() * CFrame.new(0, 0, 0), color)
	b:box(V3(0.3, 0.2, 0.08), 0.03, at(0, 1.17, -0.77), trim)
end

local HEADS: { (b: any, l: Look, hair: Color3) -> () } = {
	-- spiky hair, headband
	function(b, l, hair)
		face(b, l, 1)
		b:blob(V3(1.62, 1.24, 1.5), 2, at(0, 1.12, 0.12), hair)
		for i = 0, 6 do
			local a = i / 7 * PI * 2
			b:lathe(
				{ V2(0.26, 0), V2(0.16, 0.34), V2(0, 0.66) },
				6,
				at(math.cos(a) * 0.42, 1.4, math.sin(a) * 0.4 + 0.06)
					* CFrame.Angles(math.sin(a) * 0.6, 0, -math.cos(a) * 0.6),
				hair
			)
		end
		b:lathe({ V2(0.28, 0), V2(0.16, 0.4), V2(0, 0.72) }, 6, at(0, 1.5, 0), hair)
		band(b, l.main, l.trim)
	end,
	-- afro, headband
	function(b, l, hair)
		face(b, l, 2)
		b:blob(V3(2.15, 1.8, 2), 3, at(0, 1.42, 0.24), hair, Mesh.rough(0.05, 5, 3))
		band(b, l.main, l.trim)
	end,
	-- cap worn backwards
	function(b, l, hair)
		face(b, l, 3)
		b:lathe({ V2(0.77, 1), V2(0.79, 1.18), V2(0.66, 1.5), V2(0.36, 1.68), V2(0, 1.74) }, 18, nil, l.main)
		b:lathe({ V2(0.79, 1), V2(0.83, 1.04), V2(0.81, 1.14), V2(0.76, 1.16) }, 18, nil, l.dark)
		b:loft({
			Mesh.ring(at(0, 1.05, 0.62), 1.1, 0.12, 10, 3),
			Mesh.ring(at(0, 0.98, 1.1), 1, 0.1, 10, 3),
			Mesh.ring(at(0, 0.9, 1.34), 0.6, 0.08, 10, 3),
		}, l.dark, true, true)
		b:blob(V3(0.16, 0.12, 0.16), 1, at(0, 1.76, 0), l.trim)
		b:blob(V3(1.42, 0.5, 0.9), 2, at(0, 0.86, 0.36), hair)
	end,
	-- high ponytail
	function(b, l, hair)
		face(b, l, 2)
		b:blob(V3(1.62, 1.3, 1.52), 2, at(0, 1.06, 0.14), hair)
		b:tube(
			Mesh.curve({ V3(0, 1.5, 0.4), V3(0, 1.85, 0.85), V3(0, 1.4, 1.35), V3(0, 0.7, 1.45) }, 5),
			function(t: number): number
				return 0.34 * (1 - t * 0.75)
			end,
			9,
			hair
		)
		b:lathe(
			{ V2(0.2, 0), V2(0.3, 0.04), V2(0.3, 0.16), V2(0.2, 0.2) },
			10,
			at(0, 1.58, 0.5) * CFrame.Angles(0.7, 0, 0),
			l.trim
		)
		band(b, l.main, l.trim)
	end,
	-- flat-top
	function(b, l, hair)
		face(b, l, 1)
		b:loft(
			{ flatRing(0.95, 1.5, 1.4, 3, 0.06), flatRing(1.4, 1.56, 1.46, 3, 0.06), flatRing(2, 1.66, 1.5, 4, 0.04) },
			hair,
			false,
			true
		)
		band(b, l.trim, l.main)
	end,
	-- two buns
	function(b, l, hair)
		face(b, l, 3)
		b:blob(V3(1.62, 1.3, 1.52), 2, at(0, 1.08, 0.14), hair)
		b:blob(V3(0.78, 0.78, 0.78), 2, at(-0.62, 1.72, 0.1), hair)
		b:blob(V3(0.78, 0.78, 0.78), 2, at(0.62, 1.72, 0.1), hair)
		b:lathe(
			{ V2(0.2, 0), V2(0.28, 0.08), V2(0.2, 0.14) },
			10,
			at(-0.45, 1.48, 0.1) * CFrame.Angles(0, 0, 0.6),
			l.main
		)
		b:lathe(
			{ V2(0.2, 0), V2(0.28, 0.08), V2(0.2, 0.14) },
			10,
			at(0.45, 1.48, 0.1) * CFrame.Angles(0, 0, -0.6),
			l.main
		)
	end,
	-- mohawk and goggles
	function(b, l, hair)
		face(b, l, 1)
		for i = 0, 5 do
			local a = -0.5 + i * 0.42
			b:lathe(
				{ V2(0.24, 0), V2(0.2, 0.4), V2(0, 0.8 - math.abs(i - 2) * 0.07) },
				6,
				at(0, 0.8 + math.cos(a) * 0.62, math.sin(a) * 0.66) * CFrame.Angles(a, 0, 0),
				l.main
			)
		end
		b:lathe({ V2(0.73, 0.98), V2(0.77, 1.02), V2(0.76, 1.14), V2(0.72, 1.16) }, 18, nil, Theme.ink)
		b:blob(V3(0.56, 0.4, 0.24), 2, at(-0.3, 1.2, -0.66), l.trim)
		b:blob(V3(0.56, 0.4, 0.24), 2, at(0.3, 1.2, -0.66), l.trim)
		b:blob(V3(0.4, 0.26, 0.2), 1, at(-0.3, 1.2, -0.74), Theme.gold)
		b:blob(V3(0.4, 0.26, 0.2), 1, at(0.3, 1.2, -0.74), Theme.gold)
		local _ = hair
	end,
	-- beanie with pompom
	function(b, l, hair)
		face(b, l, 2)
		b:blob(V3(1.5, 0.6, 1.4), 2, at(0, 0.9, 0.14), hair)
		b:lathe(
			{ V2(0.78, 0.98), V2(0.86, 1.02), V2(0.86, 1.28), V2(0.79, 1.3), V2(0.74, 1.6), V2(0.4, 1.9), V2(0, 1.98) },
			18,
			nil,
			{ l.trim, l.trim, l.trim, l.main, l.main, l.main, l.dark }
		)
		b:blob(V3(0.5, 0.5, 0.5), 2, at(0, 2.08, 0), l.trim, Mesh.rough(0.12, 6, 2))
	end,
}
Art.headCount = #HEADS

local cache: { [string]: MeshPart | false } = {}
local pending: { [string]: boolean } = {}

local function key(c: Color3): string
	return c:ToHex()
end

-- Returns the template for one piece in one look, building it the first time. Yields.
function Art.piece(name: string, l: Look, head: number?, hair: Color3?): MeshPart?
	local k: string
	if name == "head" then
		k = `head/{key(l.main)}/{key(l.trim)}/{key(l.skin)}/{head or 1}/{if hair then key(hair) else ""}`
	elseif name == "hips" or name == "shoe" then
		k = `{name}/{key(l.main)}/{key(l.trim)}`
	else
		k = `{name}/{key(l.main)}/{key(l.trim)}/{key(l.skin)}`
	end
	while pending[k] do
		task.wait()
	end
	local hit = cache[k]
	if hit ~= nil then
		return if hit then hit else nil
	end
	pending[k] = true
	local part: MeshPart? = nil
	if name == "head" then
		local b = Mesh.new()
		HEADS[((head or 1) - 1) % #HEADS + 1](b, l, hair or Art.hair[1])
		part = finish(b)
	else
		part = finish(SHAPES[name](l))
	end
	cache[k] = part or false
	pending[k] = nil
	return part
end

function Art.look(team: string, skin: Color3): Look
	local main = Theme.team(team)
	return {
		main = main,
		dark = if main == Theme.coral
			then rgb(86, 34, 70)
			elseif main == Theme.teal then rgb(12, 62, 88)
			else rgb(96, 52, 60),
		trim = Theme.paper,
		skin = skin,
	}
end

return Art
