--!strict
--!native
-- Fork: where the road parts. Two real wooden signs with lamps: left Next stop, right Depot. Built from the cross-section of the
-- landscape it stands in, so it is stone in the sea and paper in the paper valley. Origin = the place where the bus halts.
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Path = require(script.Parent.Path)
local Types = require(script.Parent.Types)

local Fork = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local pi = math.pi
local FONT = Font.new("rbxasset://fonts/families/DenkOne.json")
Fork.WORDS = { "Next stop", "Depot" }

-- poses along a branch, seen from the halting place
local function branch(side: number, from: number, to: number, step: number): { CFrame }
	local out = {}
	local pos, s = Vector3.zero, 0
	table.insert(out, CFrame.identity)
	while s < to do
		local h = side * Path.branch(s + step / 2)
		pos += v3(math.sin(h), 0, -math.cos(h)) * step
		s += step
		if s >= from then
			table.insert(out, cf(pos) * ang(0, -side * Path.branch(s), 0))
		end
	end
	return out
end

local function board(parent: Instance, at: CFrame, words: string, wide: number, flip: boolean, wood: Color3)
	local tall = 5.6
	local b = Mesh.new()
	local w, h = wide / 2, tall / 2
	-- an arrow-shaped plank, worn at the edges
	local outline = {
		v2(-w, -h),
		v2(w - 0.4, -h + 0.1),
		v2(w + 1.7, 0.05),
		v2(w - 0.3, h),
		v2(-w + 0.3, h - 0.08),
		v2(-w + 0.75, 0.1),
	}
	if flip then
		local turned = {}
		for i = #outline, 1, -1 do
			table.insert(turned, v2(-outline[i].X, outline[i].Y))
		end
		outline = turned
	end
	b:extrude(outline, 0.5, 0.12, at, wood)
	local small = {}
	for i, q in outline do
		small[i] = q * 0.93
	end
	b:extrude(small, 0.56, 0.03, at, Color3.fromRGB(246, 232, 200))
	for _, x in { -w * 0.8, w * 0.86 } do
		b:lathe(
			{ v2(0.16, 0), v2(0.12, 0.08), v2(0, 0.1) },
			8,
			at * cf(if flip then -x else x, h * 0.62, 0.28) * ang(pi / 2, 0, 0),
			Color3.fromRGB(110, 82, 60)
		)
	end
	b:shade({ low = 0.88, high = 1.04, grain = 0.12 })
	Carve.set(b, parent, CFrame.identity, { smooth = 30, name = "Board" })
	local face =
		Carve.part(parent, v3(wide - 0.8, tall - 0.5, 0.05), at * cf(0, 0, 0.3) * ang(0, pi, 0), Color3.new(1, 1, 1))
	face.Transparency = 1
	face.Name = "Words"
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 25 -- letters never get bigger than 100 pixels, so few pixels make big letters
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.MaxDistance = 600
	gui.Parent = face
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.FontFace = FONT
	text.Text = words
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(34, 26, 62)
	text.Parent = gui
end

function Fork.build(land: Types.Land): Model
	local model = Instance.new("Model")
	model.Name = "Fork"
	local root = Carve.part(model, Vector3.one, CFrame.identity, Color3.new(1, 1, 1))
	root.Transparency = 1
	root.Name = "Root"
	model.PrimaryPart = root
	-- both ways, each its own mesh; the right one lies a finger deeper where they overlap
	for i, side in { -1, 1 } do
		local b = Mesh.new()
		local poses = branch(side, 0, 400, 10)
		if i == 2 then
			for k, p in poses do
				poses[k] = p * cf(0, -0.06, 0)
			end
		end
		Carve.ribbon(b, poses, land.road, 0.14)
		local way = Carve.set(b, model, CFrame.identity, { smooth = 60, name = "Way", uv = 14 })
		if land.dress then
			Carve.dress(way, land.dress())
		end
	end
	-- the island between them, with the post. From the wheel both boards are seen under the mirror
	local at = v3(0, -1.5, -76)
	local b = Mesh.new()
	b:blob(
		v3(20, 5, 26),
		2,
		cf(at + v3(0, -0.6, 0)),
		land.post:Lerp(Color3.fromRGB(80, 110, 110), 0.6),
		Mesh.rough(0.1, 2, 4)
	)
	for i = 0, 6 do
		b:blob(
			v3(3.4, 2.4, 3) * (0.7 + (i % 3) * 0.25),
			1,
			cf(at + v3(math.cos(i * 0.9) * 8, 0.6, math.sin(i * 0.9) * 10)),
			Color3.fromRGB(128, 136, 164),
			Mesh.rough(0.2, 1.6, i)
		)
	end
	b:tube(Mesh.curve({ at, at + v3(0.2, 8, 0), at + v3(-0.15, 16, 0) }, 6), function(t)
		return 0.75 - t * 0.2
	end, 10, land.post)
	b:lathe({ v2(0.95, 0), v2(0.6, 0.9), v2(0, 1.5) }, 10, cf(at + v3(-0.15, 15.9, 0)), Color3.fromRGB(214, 74, 56))
	for _, x in { -1, 1 } do
		b:tube(
			Mesh.curve({
				at + v3(0, 14.6, 0),
				at + v3(x * 4, 16.4, 0.8),
				at + v3(x * 7.4, 16, 1.6),
				at + v3(x * 7.6, 15.2, 1.6),
			}, 4),
			0.12,
			6,
			Color3.fromRGB(60, 58, 80)
		)
		b:lathe(
			{ v2(0.7, 0), v2(0.4, 0.5), v2(0, 0.7) },
			10,
			cf(at + v3(x * 7.6, 14.9, 1.6)),
			Color3.fromRGB(60, 58, 80)
		)
	end
	b:shade({ low = 0.62, high = 1.05, grain = 0.12 })
	Carve.set(b, model, CFrame.identity, { smooth = 45, name = "Post" })
	board(model, cf(at + v3(-7.4, 11.2, 0.9)) * ang(0, 0.1, 0.035), Fork.WORDS[1], 18, true, land.post)
	board(model, cf(at + v3(6, 5, 0.9)) * ang(0, -0.1, -0.03), Fork.WORDS[2], 14, false, land.post)
	for _, x in { -7.6, 7.6 } do
		local bulb = Carve.part(model, Vector3.one * 0.95, cf(at + v3(x, 14.6, 1.6)), Types.AMBER, Enum.Material.Neon)
		bulb.Shape = Enum.PartType.Ball
		bulb.CastShadow = false
		bulb.Name = "Bulb"
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 196, 120)
		light.Range = 22
		light.Brightness = 1.2
		light.Parent = bulb
	end
	return model
end

return Fork
