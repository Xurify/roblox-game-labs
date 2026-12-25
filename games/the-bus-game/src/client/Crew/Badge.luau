--!strict
--!native
--[[ Badge: the sewn cloth badges on the sleeve of the raincoat, for trips 10, 25, 50 and 100 (Shared/Sim/Hand). Everybody sees them, and
the newest is on one's own left sleeve. They are worth nothing.
  Badge.get(n) -> MeshPart?          bent round a sleeve: 1 boat, 2 blimp, 3 submarine, 4 the bear. Looks along -Z, its middle is the pivot
  Badge.model(n, at?) -> Model?      flat, for the paw of whoever hands it over
  Badge.on(limb, out, y, r) -> CFrame     on a limb that hangs along -Y, r studs from its middle, on the side of `out`
  Badge.slots(count) -> { { arm, side, n } }     which one is sewn where: the newest on the lower left sleeve ]]
local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)

local Badge = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local sin, cos, pi = math.sin, math.cos, math.pi
local CREAM, YELLOW, INK, WOOD = c(250, 240, 218), c(244, 190, 62), c(52, 50, 66), c(150, 92, 58)
local CORAL, GLASS = c(214, 98, 78), c(176, 212, 214)
type B = Mesh.Builder

Badge.R = 0.31 -- how big one is on a sleeve
local BEND = 0.36 -- the sleeve under it

-- everything is drawn in a circle of 1, on cloth that lies in the plane of the picture. z: how far it stands out
local function felt(b: B, x: number, y: number, w: number, h: number, z: number, color: Color3, turn: number?)
	b:blob(v3(w, h, 0.1), 2, cf(x, y, -z) * ang(0, 0, turn or 0), color)
end
local function slab(b: B, x: number, y: number, w: number, h: number, z: number, color: Color3, turn: number?)
	b:box(v3(w, h, 0.09), 0.04, cf(x, y, -z) * ang(0, 0, turn or 0), color)
end
local function thread(b: B, points: { Vector3 }, r: number, color: Color3)
	b:tube(points, r, 6, color)
end
-- our bus from the side: the same one on every badge
local function bus(b: B, x: number, y: number, k: number, z: number)
	slab(b, x, y, 1.0 * k, 0.4 * k, z, YELLOW)
	slab(b, x + 0.04 * k, y + 0.22 * k, 0.86 * k, 0.16 * k, z, CREAM)
	for i = -1, 1 do
		slab(b, x + (i * 0.27 + 0.02) * k, y + 0.07 * k, 0.2 * k, 0.17 * k, z + 0.05, GLASS)
	end
	slab(b, x, y - 0.12 * k, 0.98 * k, 0.06 * k, z + 0.04, c(94, 146, 104))
end

local PICTURE: { { ground: Color3, edge: Color3, draw: (B) -> () } } = {
	{ -- trip 10: the boat
		ground = c(146, 192, 198),
		edge = CREAM,
		draw = function(b)
			bus(b, 0, 0.12, 1.08, 0.05)
			slab(b, 0, -0.2, 1.24, 0.17, 0.09, CORAL)
			for row = 0, 1 do
				local wave = {}
				for i = 0, 22 do
					local x = -0.74 + i / 22 * 1.48
					wave[i + 1] = v3(x * (1 - row * 0.24), -0.38 - row * 0.2 + 0.05 * sin(x * 13 + row * 1.6), -0.09)
				end
				thread(b, wave, 0.05, if row == 0 then c(70, 118, 142) else CREAM)
			end
		end,
	},
	{ -- trip 25: the blimp
		ground = c(240, 196, 150),
		edge = c(94, 146, 104),
		draw = function(b)
			felt(b, 0, 0.27, 1.42, 0.7, 0.03, CREAM)
			felt(b, 0, 0.27, 0.62, 0.71, 0.05, CORAL)
			felt(b, 0, 0.27, 0.22, 0.715, 0.08, CREAM)
			slab(b, 0.47, 0.33, 0.17, 0.17, 0.08, YELLOW, 0.3)
			for _, x in { -0.34, 0.34 } do
				thread(b, { v3(x, 0.0, -0.08), v3(x * 0.86, -0.26, -0.08) }, 0.022, WOOD)
			end
			bus(b, 0, -0.42, 0.82, 0.05)
		end,
	},
	{ -- trip 50: the submarine
		ground = c(66, 116, 124),
		edge = YELLOW,
		draw = function(b)
			felt(b, 0, -0.08, 1.36, 0.68, 0.04, YELLOW)
			slab(b, 0.02, -0.3, 1.1, 0.07, 0.1, c(94, 146, 104))
			for i = -1, 1 do
				felt(b, i * 0.34, -0.04, 0.25, 0.25, 0.09, CREAM)
				felt(b, i * 0.34, -0.04, 0.17, 0.17, 0.13, GLASS)
			end
			thread(b, { v3(0.1, 0.24, -0.06), v3(0.1, 0.54, -0.06), v3(-0.1, 0.54, -0.06) }, 0.05, CORAL)
			for i, q in { { 0.6, 0.34, 0.13 }, { 0.46, 0.56, 0.1 }, { -0.62, 0.42, 0.1 } } do
				felt(b, q[1], q[2], q[3], q[3], 0.03 + i * 0.002, c(196, 226, 224))
			end
		end,
	},
	{ -- trip 100: the bear of cloud, half asleep
		ground = c(72, 78, 116),
		edge = c(214, 160, 92),
		draw = function(b)
			local cloud, shade = c(214, 218, 230), c(176, 182, 204)
			for s = -1, 1, 2 do
				felt(b, s * 0.38, 0.4, 0.36, 0.36, 0.02, shade)
				felt(b, s * 0.38, 0.38, 0.19, 0.19, 0.07, c(236, 204, 196))
			end
			felt(b, 0, -0.02, 1.16, 0.96, 0.05, cloud)
			felt(b, -0.5, -0.34, 0.5, 0.36, 0.06, cloud)
			felt(b, 0.5, -0.34, 0.5, 0.36, 0.06, cloud)
			felt(b, 0, -0.2, 0.44, 0.32, 0.1, CREAM)
			felt(b, 0, -0.13, 0.15, 0.1, 0.15, INK)
			for s = -1, 1, 2 do
				-- two lanterns with round sleepy lids
				felt(b, s * 0.27, 0.08, 0.25, 0.25, 0.1, c(250, 206, 112))
				felt(b, s * 0.27, 0.15, 0.27, 0.2, 0.12, cloud)
				local lid = {}
				for i = 0, 8 do
					local x = i / 4 - 1
					lid[i + 1] = v3(s * 0.27 + x * 0.13, 0.055 + 0.05 * x * x, -0.165)
				end
				thread(b, lid, 0.016, shade)
			end
		end,
	},
}
Badge.COUNT = #PICTURE

local function sew(n: number): B
	local q = PICTURE[n]
	local b = Mesh.new()
	b:lathe({ v2(0, -0.05), v2(0.98, -0.05), v2(1, 0), v2(0.96, 0.03), v2(0, 0.03) }, 36, ang(-pi / 2, 0, 0), q.ground)
	q.draw(b)
	-- a thick sewn edge, and long stitches inside it that somebody made by hand
	local rim = {}
	for i = 0, 37 do
		-- its two ends lie in each other, at the bottom
		local a = i / 36 * 2 * pi - pi / 2
		rim[i + 1] = v3(cos(a) * 0.97, sin(a) * 0.97, -0.02)
	end
	b:tube(rim, 0.09, 8, q.edge)
	for i = 0, 17 do
		local a = i / 18 * 2 * pi + 0.03 * sin(i * 5)
		b:box(v3(0.17, 0.035, 0.035), 0.012, cf(cos(a) * 0.82, sin(a) * 0.82, -0.045) * ang(0, 0, a + pi / 2), q.edge)
	end
	b:shade({ low = 0.94, high = 1.02, under = 0.1, grain = 0.05 })
	return b
end
local function cut(n: number, bent: boolean): MeshPart?
	local b = sew(n)
	for i, p in b.p do
		local q = p * Badge.R
		if bent then
			local a, r = q.X / BEND, BEND - q.Z
			q = v3(sin(a) * r, q.Y, BEND - cos(a) * r)
		end
		b.p[i] = q
	end
	-- felt takes no shine
	return b:build({ smooth = 48, name = "Badge" .. n, material = Enum.Material.Fabric, uv = 3 })
end

local made: { [string]: MeshPart | boolean } = {}
local function once(n: number, bent: boolean): MeshPart?
	local key = n .. (if bent then "bent" else "flat")
	while made[key] == true do
		task.wait()
	end
	if made[key] == nil then
		made[key] = true
		local ok, part = pcall(cut, n, bent)
		if not ok then
			warn("[Crew] badge " .. n .. ": " .. tostring(part))
		end
		made[key] = if ok and part then part :: MeshPart else false
	end
	local part = made[key]
	return if typeof(part) == "boolean" then nil else part :: MeshPart?
end
function Badge.get(n: number): MeshPart?
	return if PICTURE[n] then once(n, true) else nil
end
function Badge.model(n: number, at: CFrame?): Model?
	local part = if PICTURE[n] then once(n, false) else nil
	if not part then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "Badge"
	local p = Mesh.place(part, at or CFrame.identity, m, 1.7)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	m.WorldPivot = CFrame.identity
	return m
end

function Badge.on(limb: CFrame, out: Vector3, y: number, r: number): CFrame
	local up = limb.UpVector
	local side = out - up * out:Dot(up)
	side = if side.Magnitude > 0.05 then side.Unit else -limb.LookVector
	-- the picture stands upright on the arm, its face looks away from it
	return CFrame.fromMatrix(limb.Position + up * y + side * r, up:Cross(-side), up, -side)
end

export type Slot = { arm: string, side: number, n: number }
local PLACES = { { "fore", -1 }, { "upper", -1 }, { "upper", 1 }, { "fore", 1 } } :: { { any } }
function Badge.slots(count: number): { Slot }
	local list = {}
	for i = 1, math.clamp(count, 0, #PICTURE) do
		local q = PLACES[i]
		list[i] = { arm = q[1], side = q[2], n = count - i + 1 }
	end
	return list
end

return Badge
