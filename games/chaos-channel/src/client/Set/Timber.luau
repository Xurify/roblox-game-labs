--!strict
-- Draws the set walls going over: wobble, shadow, drop, dust. The server says which wall, which way and when.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Burst = require(Client:WaitForChild("Live", 10):WaitForChild("Burst", 10))
local Motion = require(Client:WaitForChild("Kit", 10):WaitForChild("Motion", 10))
local P = require(Client:WaitForChild("Palette", 10))
local Sfx = require(Client:WaitForChild("Kit", 10):WaitForChild("Sfx", 10))
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10))
local Fall = require(Shared:WaitForChild("Sim", 10):WaitForChild("Fall", 10))

local Timber = {}
Timber.shout = nil :: ((pos: Vector3) -> ())?

Timber.dropped = false -- a wall has gone over near the player, so they know

local CFG = Config.Timber
local known: { [BasePart]: Wall } = {}
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
type Piece = { part: BasePart, base: CFrame }
type Wall = {
	home: CFrame,
	size: Vector3,
	pieces: { Piece },
	card: boolean,
	link: number,
	cfg: Fall.Cfg,
	side: number,
	at: number,
	dropped: boolean,
	landed: boolean,
	raised: boolean,
	shadow: { BasePart },
}
local SCALE = { 0, 2, 4, 5, 7, 9, 11, 12, 14 }
local active: { [Wall]: boolean } = {}

local function pose(w: Wall, tip: number)
	local hinge = w.home * CF(0, 0.05, w.side * 0.8)
	local turn = hinge * ANG(w.side * tip, 0, 0) * hinge:Inverse()
	for _, p in w.pieces do
		p.part.CFrame = turn * p.base
	end
end

local function slab(size: Vector3, cf: CFrame, color: Color3): BasePart
	local s = Instance.new("Part")
	s.Name = "WallShadow"
	s.Anchored = true
	s.CanCollide = false
	s.CanQuery = false
	s.CanTouch = false
	s.CastShadow = false
	s.Material = Enum.Material.SmoothPlastic
	s.Size = size
	s.CFrame = cf
	s.Color = color
	s.Transparency = 1
	s.Parent = Workspace
	return s
end

-- Where it will land: the same tomato edge the falling rocks use, filling with shadow as it comes down.
local function mark(w: Wall)
	local mid = w.home * CF(0, 0.12, w.side * w.size.Y / 2)
	table.insert(w.shadow, slab(V3(w.size.X, 0.06, w.size.Y), mid, P.ChocolateDark))
	for _, s in { -1, 1 } do
		table.insert(w.shadow, slab(V3(0.7, 0.1, w.size.Y), mid * CF(s * (w.size.X / 2 - 0.35), 0.03, 0), P.Tomato))
		table.insert(w.shadow, slab(V3(w.size.X, 0.1, 0.7), mid * CF(0, 0.03, s * (w.size.Y / 2 - 0.35)), P.Tomato))
	end
end

local function unmark(w: Wall)
	for _, s in w.shadow do
		s:Destroy()
	end
	table.clear(w.shadow)
end

local function distance(pos: Vector3): number
	local cam = Workspace.CurrentCamera
	return if cam then (cam.Focus.Position - pos).Magnitude else 999
end

-- a countdown card: a light clap and a puff at its top edge
local function clap(w: Wall)
	local edge = w.home * CF(0, 0.8, w.side * w.size.Y * 0.95)
	local d = distance(edge.Position)
	if d < 130 then
		Sfx.play("impact", { at = edge.Position, range = 110, power = 0.35 })
		Burst.dust(edge.Position, 1.1, 5)
		Motion.shake(math.clamp(0.3 - d / 200, 0, 0.25))
	end
end

local function crash(w: Wall)
	if w.card then
		clap(w)
		return
	end
	local mid = w.home * CF(0, 1, w.side * w.size.Y / 2)
	local d = distance(mid.Position)
	if d > 150 then
		return -- the slam dips the music, so a wall across the lot must stay quiet
	end
	Sfx.play("slam", { at = mid.Position, range = 170 })
	Sfx.play("impact", { at = mid.Position, range = 130, power = 0.6 })
	for i = -2, 2 do
		local edge = w.home * CF(i / 2 * w.size.X * 0.46, 0.6, w.side * w.size.Y)
		Burst.dust(edge.Position, 1.5, 7)
	end
	for _, s in { -1, 1 } do
		Burst.dust((mid * CF(s * w.size.X * 0.5, 0, 0)).Position, 1.3, 6)
		Burst.chunks((mid * CF(s * w.size.X * 0.4, 0, 0)).Position, 5, 0.6)
	end
	Burst.hoop(mid.Position, w.size.X * 0.75, 0.45, P.Light)
	Motion.shake(math.clamp(0.95 - d / 110, 0.05, 0.8))
	if d < 40 then
		Motion.kickFov(-3)
	end
end

local function step()
	if next(active) == nil then
		return
	end
	local now = Workspace:GetServerTimeNow()
	for w in active do
		local t = now - w.at
		local land = Fall.landsAt(w.cfg)
		pose(w, Fall.tip(w.cfg, t))
		if t < land then
			local u = math.clamp(t / land, 0, 1)
			for i, s in w.shadow do
				s.Transparency = if i == 1 then 0.8 - u * 0.4 else 0.15 + math.abs(math.sin(t * 9)) * 0.35
			end
			if not w.dropped and t >= w.cfg.WarnSeconds then
				w.dropped = true
				if not w.card then
					Sfx.play("whoosh", { at = w.home.Position, range = 120 })
				end
			end
		elseif not w.landed then
			w.landed = true
			unmark(w)
			if t < land + 0.6 then
				crash(w)
			end
		elseif not w.raised and t >= land + CFG.DownSeconds then
			w.raised = true
			if not w.card or w.link == 0 then
				Sfx.play("clunk", { at = w.home.Position, range = 70, power = 0.4 })
			end
		end
	end
end

local function stop(w: Wall)
	active[w] = nil
	unmark(w)
	pose(w, 0)
end

-- `dressing` is everything drawn on the wall: meshes and painted signs.
function Timber.register(part: BasePart, foot: CFrame, dressing: { Instance })
	local w: Wall = {
		home = foot,
		size = part.Size,
		pieces = {},
		card = part:GetAttribute("Kind") == "Count",
		link = 0,
		cfg = Fall.timing(CFG, false, 0),
		side = 1,
		at = 0,
		dropped = false,
		landed = false,
		raised = false,
		shadow = {},
	}
	for _, d in dressing do
		local p = if d:IsA("BasePart") then d else d:FindFirstAncestorWhichIsA("BasePart")
		if p then
			table.insert(w.pieces, { part = p, base = p.CFrame })
		end
	end
	known[part] = w
	part.Destroying:Once(function()
		known[part] = nil
	end)
	local function read()
		local at = part:GetAttribute("FellAt") :: number?
		if not at then
			if active[w] then
				stop(w)
			end
			return
		end
		unmark(w)
		w.at, w.side = at, (part:GetAttribute("FallSide") :: number?) or 1
		w.link = (part:GetAttribute("Link") :: number?) or 0
		w.cfg = Fall.timing(CFG, w.card, w.link)
		w.dropped, w.landed, w.raised = false, false, false
		active[w] = true
		if Workspace:GetServerTimeNow() - at < Fall.landsAt(w.cfg) then
			-- a card gives itself away; the shadow is for the big ones
			if not w.card or w.link == 0 then
				mark(w)
			end
			local top = (foot * CF(0, part.Size.Y * 0.8, 0)).Position
			if w.card then
				-- the run plays its way up a scale
				Sfx.play("knock", { at = foot.Position, range = 140, pitch = 2 ^ (SCALE[w.link % #SCALE + 1] / 12) })
			else
				Sfx.play("knock", { at = foot.Position, range = 120 })
				Sfx.play("flutter", { at = foot.Position, range = 90 })
			end
			if Timber.shout and w.link == 0 and distance(top) < 95 then
				Timber.shout(top)
			end
			if distance(top) < 30 then
				Timber.dropped = true
			end
		end
	end
	part:GetAttributeChangedSignal("FellAt"):Connect(read)
	read()
end

-- The standing wall in mallet reach, if there is one: "card" for a countdown card.
function Timber.near(): string?
	local ch = Players.LocalPlayer.Character
	local me = ch and ch:FindFirstChild("HumanoidRootPart")
	if not (me and me:IsA("BasePart")) then
		return nil
	end
	for _, w in known do
		if not active[w] and (w.home.Position - me.Position).Magnitude < 26 then
			local p = w.home:PointToObjectSpace(me.Position)
			if Fall.push(p.X, p.Z, w.size.X / 2, CFG.Reach) then
				return if w.card then "card" else "wall"
			end
		end
	end
	return nil
end

function Timber.init()
	RunService.RenderStepped:Connect(step)
end

return Timber
