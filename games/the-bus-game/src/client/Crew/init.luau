--!strict
--[[ Crew: who you are. Big gentle animals in yellow raincoats, and your own two paws. docs/contract.md, part 3.
Friends: Crew.new(kit, player, animal, stripe), then carry, work, sit, arms, point, sticky, fly, courage, badges, curl, step, destroy;
  small ones: foam(seconds), hat(on), bump() (sits down hard), startle().
Me: Crew.paws (Paws). Once a frame, after my paws, Cabin brings the room to life: what hangs, the wheel, who is in the mirror.
Crew.rack: the coats on the hooks in the workshop (Hooks); Cabin hangs them up there by itself.
Nothing here waits: a figure whose pieces are still being made shows up a moment later. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Town = require(ReplicatedStorage.Shared.Town)
local Art = require(script.Parent.Bus.Inside.Art)
local Figure = require(script.Figure)
local Paws = require(script.Paws)
local Cabin = require(script.Cabin)
local Chase = require(script.Chase)
local Hooks = require(script.Hooks)
local Animals = require(script.Animals)
local Rack = require(script.Parent.Bus.Inside.Rack)
local Sketch = require(script.Parent.Cosy.Sketch)
local Surface = require(script.Parent.Kit.Surface)

local Crew = {}
Crew.__index = Crew
Crew.STRIPES = Art.STRIPES
Crew.ANIMALS = Animals.NAMES
Crew.paws = Paws
local v3, cf = Vector3.new, CFrame.new

-- how a thing is held, and how big it is in a paw of that size
local HOLD: { [string]: { any } } = {
	blanket = { "hug", 1.5 },
	wet = { "hug", 1 },
	cocoa = { "mug", 1.75 },
	candy = { "mug", 1.45 },
	medicine = { "mug", 1.5 },
	water = { "mug", 1.25 },
	mop = { "pole", 1 },
	broom = { "pole", 1 },
	rag = { "mug", 1.2 },
	extinguisher = { "gun", 1.1 },
	plank = { "hug", 0.62 },
	part = { "hug", 1.05 },
	cork = { "mug", 1 },
	case = { "hug", 1.15 },
	pencil = { "mug", 1.6 },
	card = { "hug", 0.9 }, -- only the copycat has one
	picture = { "hug", 1.2 },
	bread = { "mug", 1 },
	nozzle = { "gun", 1 },
	can = { "gun", 0.9 },
	lunchbox = { "hug", 1.15 },
	kidmug = { "mug", 1.35 },
}
for home in Town.HOMES do
	HOLD["bag_" .. home] = { "hug", 1.2 }
	for what, k in { kite = 0.9, ring = 0.8, pack = 0.8, teddy = 1.1, satchel = 1.2 } :: { [string]: number } do
		HOLD[what .. "_" .. home] = { "hug", k }
	end
end

function Crew.load()
	Figure.load()
end

-- a thing in somebody's paws. May take a moment
function Crew.thingFor(kit: any, item: string): Model?
	if item == "wet" then
		return Rack.bundle()
	end
	local own = Sketch.thing(item) -- the case, a pencil, a picture
	if own then
		return own
	end
	if item == "plank" then
		local m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Size, p.Color = v3(5, 0.34, 1.3), Color3.fromRGB(196, 146, 92)
		Surface.put(p, "wood")
		p.Parent = m
		m.PrimaryPart = p
		return m
	end
	local ok, m = pcall(kit.things, item)
	return if ok then m else nil
end

function Crew.new(kit: any, player: any, animal: string, stripe: number): any
	local self: any = setmetatable({
		kit = kit,
		player = player,
		k = 100,
		top = 100,
		wish = 0, -- counts what it was asked to hold: only the newest one counts
	}, Crew)
	task.spawn(function()
		local ok, f = pcall(Figure.new, kit.parent, animal, stripe)
		if not ok then
			warn("[Crew] " .. tostring(f))
			return
		end
		if self.gone then
			f:destroy()
			return
		end
		self.fig, self.model = f, f.model
		f:glow(self.k, self.top)
		f:sew(self.sewn or 0)
		if self.item then
			Crew.carry(self, self.item, self.given)
		end
	end)
	return self
end

function Crew.courage(self: any, k: number, top: number)
	if self.k - k >= 12 and self.fig then
		self.fig:startle()
	end
	if k == self.k and top == self.top then
		return
	end
	self.k, self.top = k, top
	if self.fig then
		self.fig:glow(k, top)
	end
end
-- how many badges are on its sleeves
function Crew.badges(self: any, count: number)
	self.sewn = count
	if self.fig then
		self.fig:sew(count)
	end
end
function Crew.curl(self: any, on: boolean)
	self.round = on
end
function Crew.carry(self: any, item: string?, model: Model?)
	self.item, self.given = item, model
	self.wish += 1
	local f = self.fig
	if not f then
		return
	end
	f.item = item
	f:hold(nil)
	local how = item and (HOLD[item] or HOLD[string.match(item, "^%l+") or ""])
		or (if item == "kid" and model then { "kid", 1 } else nil)
	if not item or not how then
		return -- an alien, or a kid led by the hand, is put there by the glue: it is a figure of its own
	end
	if model then
		-- a kid is handed over standing upright, looking to -Z: its feet are where it is held by
		if item == "kid" then
			local at, size = model:GetBoundingBox()
			model.WorldPivot = cf(at.Position - v3(0, size.Y / 2, 0))
		end
		f:hold(model, how[1], 1)
		return
	end
	local wish = self.wish
	task.spawn(function()
		local m = Crew.thingFor(self.kit, item)
		if m and self.wish == wish and self.fig and not self.gone then
			self.fig:hold(m, how[1], how[2])
		elseif m then
			m:Destroy()
		end
	end)
end
function Crew.work(self: any, job: string?)
	self.job = job
	local at: Vector3? = nil
	local kind, n = string.match(job or "", "^(%a+):(%d+)$")
	local i = tonumber(n)
	if kind == "lamp" and i and BusPlan.LAMPS[i] then
		at = BusPlan.LAMPS[i] + Vector3.new(0, 3, 0) -- the glass, flat on the ceiling
	elseif (kind == "window" or kind == "curtain") and i and BusPlan.WINDOWS[i] then
		at = BusPlan.WINDOWS[i].at.Position
	elseif kind == "leak" and i then
		at = BusPlan.LEAKS[i]
	elseif job == "burner" then
		at = BusPlan.BURNER
	elseif job == "sew" or job == "sack" or job == "strap" then
		at = BusPlan.HATCH
	elseif job == "panel" then
		at = BusPlan.PANEL.Position
	elseif job == "fuse" then
		at = BusPlan.FUSE.Position
	end
	self.jobAt = at
end
function Crew.sit(self: any, at: CFrame?)
	self.seat = at
	self.atWheel = at ~= nil and (at.Position - BusPlan.DRIVER.Position).Magnitude < 2.5
end
-- which paw leads a kid: "right", "left" or "both" (Pair)
function Crew.holds(self: any, which: string?)
	self.leads = which
end
function Crew.arms(self: any, on: boolean)
	self.open = on
end
function Crew.point(self: any, at: Vector3)
	if self.fig then
		self.fig:point(at)
	end
end
function Crew.action(self: any, kind: string, at: Vector3?)
	if self.fig then
		self.fig:action(kind, at)
	end
end
function Crew.spray(self: any, on: boolean)
	if self.fig then
		self.fig:spray(on)
	end
end
function Crew.charge(self: any, k: number)
	if self.fig then
		self.fig:charge(k)
	end
end
function Crew.nozzleCFrame(self: any): CFrame?
	return if self.fig then self.fig:nozzleCFrame() else nil
end
function Crew.sticky(self: any, seconds: number)
	if self.fig then
		self.fig:sticky(seconds)
	end
end
function Crew.spit(self: any, seconds: number?)
	if self.fig then
		self.fig:spit(seconds or 4.5)
	end
end
function Crew.foam(self: any, seconds: number?)
	if self.fig then
		self.fig:foam(seconds or 6)
	end
end
function Crew.hat(self: any, on: boolean)
	if self.fig then
		self.fig:hat(on)
	end
end
function Crew.bump(self: any)
	if self.fig then
		self.fig:bump()
	end
end
function Crew.startle(self: any)
	if self.fig then
		self.fig:startle()
	end
end
function Crew.fly(self: any, from: Vector3, to: Vector3, seconds: number)
	self.air = { from = from, to = to, t = 0, long = seconds }
end
-- missed the bus: runs after it and jumps onto the back step
function Crew.chase(self: any, from: Vector3, floats: boolean?)
	self.run = { way = Chase.new(from, floats), t = 0 }
end

-- Roblox's own body is only there to walk with
local function hide(self: any, c: Model)
	if self.body == c then
		return
	end
	self.body = c
	local function off(d: Instance)
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).Transparency = 1
		elseif d:IsA("ParticleEmitter") or d:IsA("Fire") or d:IsA("Sparkles") then
			(d :: any).Enabled = false
		end
	end
	for _, d in c:GetDescendants() do
		off(d)
	end
	if self.watch then
		self.watch:Disconnect()
	end
	self.watch = c.DescendantAdded:Connect(off)
end

-- the first one at the hatch goes up the ladder until its head is outside, a second one helps from below. Not me: my eyes stay
-- where they are, and I would see my own boots
local above: any = nil
local LADDER, HIGH = cf(BusPlan.HATCH.X, 0, BusPlan.HATCH.Z + 0.2) * CFrame.Angles(0, math.pi, 0), 7.2
local function climbs(self: any, at: CFrame, dt: number): CFrame
	local wants = self.job == "strap" and self.player ~= game:GetService("Players").LocalPlayer
	if wants and not above then
		above = self
	elseif not wants and above == self then
		above = nil
	end
	local k = math.clamp((self.up or 0) + (if above == self then dt * 1.5 else -dt * 2), 0, 1)
	self.up = k
	if k <= 0 then
		return at
	end
	-- to the ladder first, then up
	return at:Lerp(LADDER, math.min(1, k * 3)) + v3(0, HIGH * math.clamp((k - 0.25) / 0.75, 0, 1), 0)
end

function Crew.step(self: any, dt: number)
	local c = self.player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local f = self.fig
	if not root or not f then
		return
	end
	hide(self, c)
	-- who is behind me moves 25 times a second: only the mirror sees it, and that has no more pictures than that
	local cam = workspace.CurrentCamera.CFrame
	local off = root.Position - cam.Position
	self.owed = (self.owed or 0) + dt
	if off.Magnitude > 4 and off.Unit:Dot(cam.LookVector) < 0.1 and self.owed < 0.04 then
		return
	end
	dt, self.owed = self.owed, 0
	local hum = c:FindFirstChildOfClass("Humanoid")
	local low = if hum and hum.HipHeight > 0 then hum.HipHeight + root.Size.Y / 2 else 3
	local at: CFrame = root.CFrame * cf(0, -low, 0)
	if not hum and not self.seat and Cabin.inside(at.Position) then
		at = at - v3(0, at.Y, 0) -- a stand-in of the tester panel climbs to whatever it reaches for: on the floor with it
	end
	f.air = nil
	if self.air then
		local a = self.air
		a.t += dt
		local k = math.min(a.t / a.long, 1)
		local way = v3(a.to.X - a.from.X, 0, a.to.Z - a.from.Z)
		local p = (a.from :: Vector3):Lerp(a.to, k) + v3(0, math.sin(k * math.pi) * 4, 0)
		at = if way.Magnitude > 0.1 then CFrame.lookAt(p, p + way) else cf(p)
		f.air = true
		if k >= 1 then
			self.air = nil
			f.air = nil
			f:bump()
		end
	end
	local run = self.run
	if run then
		run.t += dt
		local foot, ahead, high = run.way.at(run.t)
		at = CFrame.lookAt(foot, foot + ahead)
		f.air = if high then true else nil
		if run.t >= run.way.long then
			self.run = nil
			f:bump()
		end
	end
	at = climbs(self, at, dt)
	if self.thud ~= Cabin.thud then
		self.thud = Cabin.thud
		if not self.seat and not self.round and os.clock() - Cabin.thud < 0.3 and Cabin.inside(at.Position) then
			f:bump()
		end
	end
	f.job, f.jobAt, f.seat, f.arms, f.round = self.job, self.jobAt, self.seat, self.open, self.round
	f.atWheel, f.leads = self.atWheel, self.leads
	if self.seat and self.kit.bus then
		f.steer = self.kit.bus.steer
	end
	f:step(dt, at)
	local eye = workspace.CurrentCamera.CFrame.Position
	local far = (eye - at.Position - v3(0, math.clamp(eye.Y - at.Y, 0.5, 4.5), 0)).Magnitude
	f:fade(math.clamp((3.4 - far) / 1.4, 0, 1) * 0.82)
end
function Crew.hand(self: any): CFrame
	return if self.fig then self.fig:grip() else cf(0, -40, 0)
end
function Crew.rightHand(self: any): Vector3?
	return if self.fig then self.fig:rightHand() else nil
end
function Crew.leftHand(self: any): Vector3?
	return if self.fig then self.fig:leftHand() else nil
end
function Crew.destroy(self: any)
	self.gone = true
	if self.watch then
		self.watch:Disconnect()
	end
	if self.fig then
		self.fig:destroy()
	end
end

-- five coats on hooks: who do you want to be? at = the middle of the row, its -Z looks at the wall. Yields
function Crew.rack(
	kit: any,
	at: CFrame,
	now: () -> (string, number),
	done: (string, number) -> (),
	parent: Instance?
): any
	return Hooks.new(kit, parent or kit.parent, at, now, done)
end
(Cabin :: any).rack, (Cabin :: any).mine = Crew.rack, Paws.mine

-- my paws come first, then the room around me
local step = Paws.step
Paws.item_ = Crew.thingFor
Paws.step = function(camera: Camera, dt: number)
	step(camera, dt)
	if Paws.kit then
		Cabin.step(Paws.kit, camera, dt)
	end
end

return Crew
