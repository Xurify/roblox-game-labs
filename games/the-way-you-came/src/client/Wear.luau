--!strict
-- What the rescued people give you: a scarf, a hat, a small lantern, paper wings, wooden hands. You wear it and so
-- does every doll of yours. Works on any R15 character, real or wooden.
--   Wear.load()                        carve once (yields)
--   Wear.put(model, gifts, lights)     gifts: { "scarf", "hat", "lantern", "wings", "hands" }; replaces what was worn.
--                                      lights false: the lantern shines without lighting the room (for dolls)
--   Wear.knit(b, name, uv): MeshPart?  builds a woollen mesh; Wear.dye(part, color) gives it its colour and stitches
--   Wear.wool                          the people's yarn colours by name
local Mesh = require(script.Parent.Kit.Mesh)
local Patterns = require(script.Parent.House.Patterns)
local Doll = require(script.Parent.Doll)

local Wear = {}
local v2, v3, cf = Vector2.new, Vector3.new, CFrame.new
local ang, pi = CFrame.Angles, math.pi
local WHITE = Color3.new(1, 1, 1)
Wear.wool = {
	Leah = Color3.fromHex("#7FD6C2"),
	Noah = Color3.fromHex("#B79BE8"),
	Maya = Color3.fromHex("#F2EEE2"),
	Liam = Color3.fromHex("#7FB6F2"),
} :: { [string]: Color3 }
Wear.cream = Color3.fromRGB(246, 238, 218)
local BRASS, INK, GLOW = Color3.fromRGB(226, 172, 70), Color3.fromRGB(40, 40, 62), Color3.fromRGB(255, 206, 120)
local made: { [string]: MeshPart } = {}

function Wear.knit(b: Mesh.Builder, name: string, uv: number?): MeshPart?
	b:shade({ low = 0.82, high = 1.05, grain = 0.03, under = 0.25 })
	local p = b:build({ smooth = 60, material = Enum.Material.Fabric, name = name, uv = uv or 0.9 })
	if p then
		p:SetAttribute("Wool", true)
	end
	return p
end

function Wear.dye(p: BasePart, color: Color3)
	p.Color = color
	if p:GetAttribute("Wool") then
		pcall(function()
			(p :: any).TextureContent = Patterns.knit(color)
		end)
	end
end

-- A ring of wool round y, r wide, thick as given.
local function ring(b: Mesh.Builder, y: number, rx: number, rz: number, thick: number, tilt: number, c: Color3)
	local line = {}
	for i = 0, 20 do
		local a = i / 20 * 2 * pi
		table.insert(line, v3(math.cos(a) * rx, y + math.sin(a) * tilt, math.sin(a) * rz))
	end
	b:tube(line, thick, 8, c)
end

-- A cap with a rolled brim and a bobble, for a head 1.2 wide. Sits with its brim at y 0. trim: only the brim and bobble
function Wear.cap(b: Mesh.Builder, trim: boolean)
	if trim then
		ring(b, 0.06, 0.69, 0.69, 0.13, 0, WHITE)
		b:blob(v3(0.5, 0.46, 0.5), 2, cf(0, 0.95, 0), WHITE, Mesh.rough(0.12, 5, 3))
	else
		b:lathe({
			v2(0.68, 0),
			v2(0.7, 0.12),
			v2(0.66, 0.36),
			v2(0.52, 0.6),
			v2(0.3, 0.76),
			v2(0.0005, 0.82),
		}, 20, nil, WHITE)
	end
end

function Wear.load()
	made = Mesh.all({
		scarf = function()
			local b = Mesh.new()
			local pale = Color3.new(1, 1, 1)
			ring(b, 0, 0.5, 0.46, 0.17, 0.05, pale)
			ring(b, 0.17, 0.44, 0.41, 0.14, -0.05, Color3.new(0.86, 0.86, 0.86))
			-- one end down the front, one over the shoulder
			for i, e in
				{
					{ v3(0.24, -0.02, -0.5), v3(0.3, -0.5, -0.66), v3(0.27, -1.05, -0.62) },
					{ v3(-0.3, 0, 0.42), v3(-0.38, -0.4, 0.62), v3(-0.42, -0.9, 0.66) },
				}
			do
				local path = Mesh.curve(e, 5)
				local rings = {}
				for k, p in path do
					local q = path[math.min(k + 1, #path)]
					local o = path[math.max(k - 1, 1)]
					rings[k] = Mesh.ring(CFrame.lookAt(p, p + (q - o)), 0.42, 0.13, 10, 4)
				end
				local stripes = {}
				for k = 1, #path do
					stripes[k] = if k % 3 == 0 then Color3.new(0.96, 0.93, 0.86) else pale
				end
				b:loft(rings, stripes)
				local last = path[#path]
				for f = -2, 2 do
					b:tube(
						{ last + v3(f * 0.09, 0, 0), last + v3(f * 0.1, -0.2, if i == 1 then -0.01 else 0.02) },
						0.03,
						5,
						pale
					)
				end
			end
			return Wear.knit(b, "Scarf")
		end,
		hat = function()
			local b = Mesh.new()
			Wear.cap(b, false)
			return Wear.knit(b, "Hat")
		end,
		hatTrim = function()
			local b = Mesh.new()
			Wear.cap(b, true)
			return Wear.knit(b, "Bobble")
		end,
		lantern = function()
			local b = Mesh.new()
			b:lathe({ v2(0.2, -0.5), v2(0.24, -0.46), v2(0.24, -0.4), v2(0.17, -0.38) }, 10, nil, BRASS)
			b:lathe({ v2(0.24, 0), v2(0.22, 0.05), v2(0.1, 0.16), v2(0.0005, 0.18) }, 10, nil, BRASS)
			for i = 0, 3 do
				local a = i * pi / 2 + pi / 4
				b:tube(
					{ v3(math.cos(a) * 0.2, -0.42, math.sin(a) * 0.2), v3(math.cos(a) * 0.2, 0.02, math.sin(a) * 0.2) },
					0.025,
					5,
					BRASS
				)
			end
			local hoop = {}
			for i = 0, 10 do
				local a = i / 10 * pi
				table.insert(hoop, v3(math.cos(a) * 0.17, 0.12 + math.sin(a) * 0.24, 0))
			end
			b:tube(hoop, 0.025, 5, BRASS)
			return b:build({ smooth = 40, material = Enum.Material.Metal, name = "Lantern" })
		end,
		wings = function()
			local b = Mesh.new()
			-- folded from one sheet each: a few straight pleats
			for side = -1, 1, 2 do
				local root = v3(side * 0.12, 0, 0)
				local tips = {
					v3(side * 1.75, 1.35, 0.55),
					v3(side * 2.05, 0.7, 0.28),
					v3(side * 1.95, 0.05, 0.5),
					v3(side * 1.45, -0.62, 0.2),
					v3(side * 0.8, -1.05, 0.42),
				}
				for i = 1, #tips - 1 do
					local shade = if i % 2 == 0 then Color3.fromRGB(196, 214, 244) else Color3.fromRGB(250, 248, 240)
					for face = -1, 1, 2 do
						local o = v3(0, 0, face * 0.012)
						local a = b:vert(root + v3(0, 0.3 - i * 0.12, 0) + o, shade)
						local p, q = b:vert(tips[i] + o, shade), b:vert(tips[i + 1] + o, shade)
						if face * side > 0 then
							b:tri(a, q, p)
						else
							b:tri(a, p, q)
						end
					end
				end
				b:tube({ root + v3(0, 0.2, 0), tips[1] }, 0.03, 5, Color3.fromRGB(246, 232, 200))
			end
			return b:build({ smooth = 5, material = Enum.Material.SmoothPlastic, name = "Wings" })
		end,
	})
end

local function on(model: Model, name: string): BasePart?
	local p = model:FindFirstChild(name)
	return if p and p:IsA("BasePart") then p else nil
end

local function weld(template: MeshPart?, to: BasePart, at: CFrame, k: number, color: Color3): MeshPart?
	if not template then
		return nil
	end
	local p = Mesh.attach(template, to, at, k)
	p.Name = "Gift"
	Wear.dye(p, color)
	return p
end

-- One gift on its own, k times its size, not placed anywhere yet. Its "Offset" is still the full-size one.
function Wear.piece(name: string, k: number): MeshPart?
	local t = made[name]
	if not t then
		return nil
	end
	local p = t:Clone()
	p.Size *= k
	return p
end

function Wear.put(model: Model, gifts: { string }, lights: boolean?)
	for _, d in model:GetDescendants() do
		if d.Name == "Gift" then
			d:Destroy()
		end
	end
	local chest, hips, head = on(model, "UpperTorso"), on(model, "LowerTorso"), on(model, "Head")
	if not chest or not hips or not head then
		return
	end
	local neck = chest:FindFirstChild("NeckRigAttachment")
	local top = if neck and neck:IsA("Attachment") then neck.Position.Y else chest.Size.Y / 2
	local k = chest.Size.Y / 1.6
	local wide = if chest:FindFirstChild("Chest") then 0.45 else chest.Size.Z / 2
	for _, g in gifts do
		if g == "scarf" then
			weld(made.scarf, chest, cf(0, top + 0.02, 0), k, Wear.wool.Leah)
		elseif g == "hat" then
			-- on top of whatever hair there is
			local s = head.Size.Y / 1.2
			local up = 0.34
			for _, a in model:GetChildren() do
				if
					a:IsA("Accessory")
					and (a.AccessoryType == Enum.AccessoryType.Hair or a.AccessoryType == Enum.AccessoryType.Hat)
				then
					up = 0.46
				end
			end
			local at = cf(0, up * s, 0.05 * s) * ang(0.12, 0, -0.1)
			local size = s * (if up > 0.4 then 1.22 else 1)
			weld(made.hat, head, at, size, Wear.wool.Noah)
			weld(made.hatTrim, head, at, size, Wear.cream)
		elseif g == "lantern" then
			local p = weld(made.lantern, hips, cf(0.72 * k, -0.28 * k, -0.2) * ang(0, 0, 0.06), k * 0.95, WHITE)
			if p then
				local core = Instance.new("Part")
				core.Shape = Enum.PartType.Ball
				core.Size = Vector3.one * 0.3 * k
				core.Color = GLOW
				core.Material = Enum.Material.Neon
				core.CanCollide, core.CanQuery, core.CanTouch, core.Massless = false, false, false, true
				core.CastShadow = false
				core.Name = "Gift"
				local w = Instance.new("Weld")
				w.Part0, w.Part1 = hips, core
				w.C0 = cf(0.72 * k, -0.48 * k, -0.2)
				w.Parent = core
				core.Parent = hips
				if lights then
					local l = Instance.new("PointLight")
					l.Color = GLOW
					l.Range = 10
					l.Brightness = 0.7
					l.Parent = core
				end
			end
		elseif g == "wings" then
			weld(made.wings, chest, cf(0, 0.25 * k, wide + 0.06), k * 0.92, WHITE)
		elseif g == "hands" then
			for _, side in { "Left", "Right" } do
				local palm = on(model, side .. "Hand")
				if palm and not palm:FindFirstChild("WoodenHand") then
					local t = Doll.made.hand
					local a = palm:FindFirstChild(side .. "WristRigAttachment")
					if t then
						palm.Transparency = 1
						local out = if side == "Left" then -1 else 1
						local at = cf(if a and a:IsA("Attachment") then a.Position else Vector3.zero)
						weld(t, palm, at * cf(0, 0.12, 0) * ang(0, -out * 0.25, 0), 1.15, Doll.paints.pine.wood)
					end
				end
			end
		end
	end
end

Wear.brass, Wear.ink = BRASS, INK
return Wear
