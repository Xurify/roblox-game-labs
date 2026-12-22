--!strict
-- The harbour board: somebody has chalked up where your wreck lies and what is still in it.
local Client = script.Parent.Parent
local Mesh = require(Client.Kit.Mesh)
local Theme = require(Client.Theme)
local Ink = require(script.Parent.Ink)
local Chalk = {}

local V = Vector3.new
local AT = CFrame.lookAt(V(101, 6.4, 15), V(74, 6.4, 5))
local WHITE, DUST = Color3.fromRGB(255, 244, 224), Color3.fromRGB(196, 164, 186)
local SLATE, WARM = Color3.fromRGB(62, 36, 66), Color3.fromRGB(255, 199, 114)
local ORDER = { "north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west" }

local gui: SurfaceGui? = nil
local shown = ""
local last: any = nil

function Chalk.job(): MeshPart?
	local b = Mesh.new()
	for _, x in { -6.3, 6.3 } do
		Ink.pole(b, V(x, -6, 0.3), V(x, 5.4, 0.3), 0.42, 0.34, Color3.fromRGB(178, 98, 74))
		b:blob(V(0.7, 0.75, 0.7), 2, CFrame.new(x, 5.8, 0.3), Color3.fromRGB(244, 176, 64))
	end
	b:box(V(12.4, 8.4, 0.5), 0.15, CFrame.new(0, 0.2, 0.2), SLATE)
	b:box(V(13.4, 0.8, 0.9), 0.2, CFrame.new(0, 4.6, 0.1), Color3.fromRGB(178, 98, 74))
	b:box(V(13.4, 0.8, 1.2), 0.2, CFrame.new(0, -4.2, 0), Color3.fromRGB(178, 98, 74))
	b:box(V(1, 0.3, 0.3), 0.08, CFrame.new(3.4, -3.65, -0.35), WHITE)
	b:box(V(0.7, 0.3, 0.3), 0.08, CFrame.new(4.6, -3.65, -0.3), Color3.fromRGB(240, 138, 93))
	return Ink.done(b, { line = 0.1, name = "ChalkBoard" })
end

function Chalk.start(t: { [string]: MeshPart })
	local mesh = t.chalk
	if mesh then
		Mesh.place(mesh, AT, workspace)
	end
	local face = Instance.new("Part")
	face.Name = "ChalkFace"
	face.Size = V(12, 8, 0.1)
	face.CFrame = AT * CFrame.new(0, 0.2, -0.12)
	face.Anchored = true
	face.CanCollide = false
	face.CanQuery = false
	face.Transparency = 1
	face.Parent = workspace
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(900, 600)
	g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	g.LightInfluence = 0
	g.Brightness = 1.4
	g.Parent = face
	gui = g
	Chalk.write(last)
end

local function dash(g: Instance, a: Vector2, b: Vector2, color: Color3, thick: number, gap: number)
	local d = b - a
	local n = math.max(1, math.floor(d.Magnitude / gap))
	for i = 0, n - 1 do
		local p = a + d * ((i + 0.5) / n)
		Theme.frame(g, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(p.X + (i % 3 - 1), p.Y + (i % 2) * 2),
			Size = UDim2.fromOffset(d.Magnitude / n * (if n > 1 then 0.62 else 1), thick + i % 2),
			Rotation = math.deg(math.atan2(d.Y, d.X)) + (i % 3 - 1) * 3,
			BackgroundColor3 = color,
			BackgroundTransparency = 0.08,
		})
	end
end

local function rough(g: Instance, at: Vector2, r: number, color: Color3)
	local n = 26
	for i = 0, n - 1 do
		local a, b = i / n * math.pi * 2, (i + 0.8) / n * math.pi * 2
		local w = r + (i % 3 - 1) * 1.5
		dash(
			g,
			at + Vector2.new(math.cos(a), math.sin(a)) * w,
			at + Vector2.new(math.cos(b), math.sin(b)) * w,
			color,
			4,
			999
		)
	end
end

local function say(g: Instance, s: string, x: number, y: number, w: number, size: number, color: Color3)
	Theme.text(g, s, size, color, {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, size * 1.2),
		Rotation = -1,
	})
end

-- `loop` is the state the server sends: the wreck if there is one, else the next mark.
function Chalk.write(loop: any)
	last = loop
	local g = gui
	if not g or typeof(loop) ~= "table" or typeof(loop.next) ~= "table" then
		return
	end
	local w, n = loop.wreck, loop.next
	local key =
		string.format("%s/%s/%s/%s", tostring(n.kind), tostring(n.value), tostring(n.bearing), tostring(w and w.them))
	if key == shown then
		return
	end
	shown = key
	g:ClearAllChildren()
	local mid = Vector2.new(230, 330)
	rough(g, mid, 178, DUST)
	for i = 0, 3 do
		local a = i * math.pi / 2
		local o = Vector2.new(math.cos(a), math.sin(a))
		dash(g, mid + o * 150, mid + o * 176, DUST, 5, 999)
	end
	Theme.text(g, "N", 40, DUST, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mid.X, mid.Y - 206),
		Size = UDim2.fromOffset(60, 44),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Theme.icon(g, "walker", 76, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(mid.X, mid.Y),
	})
	if w and n.kind == "wreck" then
		local a = math.rad(((table.find(ORDER, n.bearing) or 1) - 1) * 45)
		local o = Vector2.new(math.sin(a), -math.cos(a))
		dash(g, mid + o * 46, mid + o * 92, WARM, 7, 18)
		Theme.icon(g, "wreck", 96, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(mid.X + o.X * 130, mid.Y + o.Y * 130),
		})
		Theme.letter(g, "YOUR WRECK", 74, WARM, {
			Position = UDim2.fromOffset(436, 40),
			Size = UDim2.fromOffset(450, 74),
			Rotation = -2,
		}, 0, 0)
		say(g, Theme.number(tonumber(n.value) or 0) .. " aboard", 440, 126, 450, 56, WHITE)
		say(g, string.format("%d m %s", n.away or 0, tostring(n.bearing)), 440, 404, 450, 56, WHITE)
		local rows = { { "scrap", w.scrap }, { "core", w.cores }, { "glass", w.glass }, { "relic", w.relics } }
		local i = 0
		for _, r in rows do
			local v = tonumber(r[2]) or 0
			if v > 0 then
				Theme.icon(
					g,
					r[1] :: string,
					62,
					{ Position = UDim2.fromOffset(446 + (i % 2) * 214, 212 + (i // 2) * 84) }
				)
				say(g, Theme.number(v), 520 + (i % 2) * 214, 217 + (i // 2) * 84, 140, 46, WHITE)
				i += 1
			end
		end
		if w.captain then
			dash(g, Vector2.new(446, 502), Vector2.new(850, 498), DUST, 4, 40)
			say(
				g,
				string.format("%s  %d - %d  you", tostring(w.captain), w.them or 0, w.you or 0),
				440,
				514,
				450,
				40,
				WARM
			)
		end
	else
		Theme.letter(g, "NEXT MARK", 62, WARM, {
			Position = UDim2.fromOffset(436, 96),
			Size = UDim2.fromOffset(450, 74),
			Rotation = -2,
		}, 0, 0)
		Theme.letter(g, Theme.number(tonumber(n.value) or 100), 100, WHITE, {
			Position = UDim2.fromOffset(440, 190),
			Size = UDim2.fromOffset(450, 160),
			Rotation = -2,
		}, 0, 0)
		say(g, "brought home in one hold", 440, 370, 450, 38, WHITE)
	end
end

return Chalk
