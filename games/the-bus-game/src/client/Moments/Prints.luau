--!strict
--!native
--[[ Prints: the paws of the storm, a sleepy bear of cloud. While it holds the bus they press against the glass from outside, more and more of them; each
thing the crew does takes one away, and when everybody pulled together they all slide off.
  Prints.load(parent)     Prints.come(hear)      they arrive, one after the other
  Prints.left(k, hear)    so many of them are still there, 1 to 0
  Prints.leave(k)         all go          Prints.step(dt) ]]
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local Prints = {}
local W, H = 128, 160
local PX = 60 -- pixels for one stud
local MOST = 16

type Print = {
	label: ImageLabel,
	at: Vector2,
	x: number, -- 0 not there, 1 pressed
	v: number,
	to: number,
	slip: number,
	wait: number,
	window: number,
	heard: boolean,
}
local prints: { Print } = {}
local pictures: { any } = {}
local live = false
local say: ((string, Vector3?, number?) -> ())? = nil

-- a big soft paw of cloud: a round palm and four round toes, no claws. What touches the glass is pale, the fur round it a haze
local TOES = { { 27, 69, 13, 15 }, { 49, 48, 14, 17 }, { 79, 48, 14, 17 }, { 101, 69, 13, 15 } }
local function round(x: number, y: number, cx: number, cy: number, rx: number, ry: number): number
	return (math.sqrt(((x - cx) / rx) ^ 2 + ((y - cy) / ry) ^ 2) - 1) * math.min(rx, ry)
end
local function melt(a: number, b: number, k: number): number
	local h = math.clamp(0.5 + 0.5 * (b - a) / k, 0, 1)
	return b * (1 - h) + a * h - k * h * (1 - h)
end
local function paint(flip: boolean): any
	local ok, image = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(W, H) })
	end)
	if not ok or not image then
		return nil
	end
	local buf = buffer.create(W * H * 4)
	local function soft(d: number, edge: number): number
		return math.clamp(0.5 - d / edge, 0, 1)
	end
	for y = 0, H - 1 do
		for x0 = 0, W - 1 do
			local x = if flip then W - 1 - x0 else x0
			local wob = math.sin(x * 0.13 + y * 0.05) * 1.2 + math.sin(y * 0.11 - x * 0.04 + 2) * 1.2
			local fur = round(x, y, 64, 100, 41, 34)
			local flat = melt(round(x, y, 64, 106, 28, 20), round(x, y, 64, 92, 17, 14), 10)
			for _, t in TOES do
				fur = melt(fur, round(x, y, t[1], t[2], t[3] + 6, t[4] + 6), 12)
				flat = math.min(flat, round(x, y, t[1], t[2], t[3] - 3, t[4] - 3))
			end
			local haze, pale = soft(fur + wob, 16) * 0.6, soft(flat + wob * 0.5, 9) * 0.62
			local a = pale + haze * (1 - pale)
			local k = if a > 0 then pale / a else 0
			local o = (y * W + x0) * 4
			buffer.writeu8(buf, o, 118 + (214 - 118) * k)
			buffer.writeu8(buf, o + 1, 122 + (218 - 122) * k)
			buffer.writeu8(buf, o + 2, 156 + (232 - 156) * k)
			buffer.writeu8(buf, o + 3, math.clamp(a, 0, 1) * 255)
		end
	end
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), buf)
	return image
end

function Prints.load(parent: Instance)
	local f = Instance.new("Folder")
	f.Name = "StormPaws"
	f.Parent = parent
	task.spawn(function()
		for i = 1, 2 do
			pictures[i] = paint(i == 2)
			task.wait()
		end
		if not pictures[1] or not pictures[2] then
			return
		end
		local rng = Random.new(5)
		local guis: { SurfaceGui } = {}
		for i, w in BusPlan.WINDOWS do
			local p = Instance.new("Part")
			p.Name = "Pane" .. i
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Transparency = 1
			p.Size = Vector3.new(BusPlan.WINDOW_SIZE.X, BusPlan.WINDOW_SIZE.Y, 0.05)
			p.CFrame = w.at * CFrame.new(0, 0, -0.06)
			p.Parent = f
			local g = Instance.new("SurfaceGui")
			g.Face = Enum.NormalId.Front
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = PX
			g.LightInfluence = 0.55
			g.MaxDistance = 70
			g.ClipsDescendants = true
			g.Enabled = false
			g.Parent = p
			guis[i] = g
		end
		-- the ones you see from the aisle first, never two on the same spot
		for i = 1, MOST do
			local window = (i * 7) % 10 + 1
			local l = Instance.new("ImageLabel")
			l.Name = "Paw"
			l.BackgroundTransparency = 1
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.ImageContent = Content.fromObject(pictures[i % 2 + 1])
			l.ImageTransparency = 1
			l.Rotation = rng:NextNumber(-34, 34)
			local at = Vector2.new(
				(if i > 10 then 0.76 else 0.3) + rng:NextNumber(-0.08, 0.08),
				0.5 + rng:NextNumber(-0.14, 0.16)
			)
			l.Position = UDim2.fromScale(at.X, at.Y)
			l.Parent = guis[window]
			prints[i] = { label = l, at = at, x = 0, v = 0, to = 0, slip = 0, wait = 0, window = window, heard = false }
		end
	end)
end

function Prints.come(hear: (string, Vector3?, number?) -> ())
	live, say = true, hear
	for i, p in prints do
		p.to, p.slip, p.heard = 1, 0, false
		p.wait = 0.25 + i * 0.42 + (i % 3) * 0.11
	end
end
function Prints.left(k: number, hear: (string, Vector3?, number?) -> ())
	if not live then
		return
	end
	say = hear
	local stay = math.ceil(k * #prints)
	for i, p in prints do
		if i > stay and p.to == 1 then
			p.to = 0
			p.wait = 0
			hear("storm_letgo", BusPlan.WINDOWS[p.window].at.Position, 0.8)
		end
	end
end
function Prints.leave(wait: number)
	for i, p in prints do
		if p.to == 1 then
			p.to, p.wait = 0, wait + (i % 5) * 0.07
		end
	end
end

function Prints.step(dt: number)
	if not live then
		return
	end
	local any = false
	for _, p in prints do
		p.wait -= dt
		if p.wait <= 0 then
			local before = p.x
			if p.to == 1 then
				-- it slaps on: fast, a little too far, then it holds and slips
				p.v += ((1 - p.x) * 420 - p.v * 26) * math.min(dt, 0.03)
				p.x += p.v * math.min(dt, 0.03)
				p.slip = math.min(p.slip + dt * 0.012, 0.1)
				if not p.heard and p.x > 0.7 then
					p.heard = true
					local play = say
					if play then
						play("storm_hand", BusPlan.WINDOWS[p.window].at.Position)
					end
				end
			else
				p.v = 0
				p.x = math.max(0, p.x - dt * 2.6)
				p.slip += dt * 0.55
			end
			if p.x ~= before or p.to == 1 then
				local k = math.clamp(p.x, 0, 1.2)
				local s = if p.to == 1 then 1.5 - 0.5 * k else 1
				p.label.Size = UDim2.fromOffset(W * 1.5 * s, H * 1.5 * s)
				p.label.ImageTransparency = 1 - math.min(1, k)
				p.label.Position = UDim2.fromScale(p.at.X, p.at.Y + p.slip)
			end
		end
		any = any or p.x > 0 or p.to == 1
		local g = p.label.Parent :: SurfaceGui
		if p.x > 0 and not g.Enabled then
			g.Enabled = true
		end
	end
	if not any then
		live = false
		for _, p in prints do
			(p.label.Parent :: SurfaceGui).Enabled = false
		end
	end
end

return Prints
