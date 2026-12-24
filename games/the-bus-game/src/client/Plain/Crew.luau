--!strict
-- Stand-in for src/client/Crew: a yellow raincoat with a coloured stripe, a round head and a cap. No paws of your own.
local Make = require(script.Parent.Make)

local Crew = {}
Crew.__index = Crew
Crew.STRIPES = { "D6402F", "2F7FB8", "4B9A55", "7B4FA0", "F4EFE2", "2B2430" }
local HEADS = { bear = "7A5236", goose = "F4F0E6", toad = "7C9A4A", badger = "4A4650", goat = "D9CBB2" }
local cf, v3 = CFrame.new, Vector3.new

function Crew.new(kit: any, player: any, animal: string, stripe: number): any
	local self: any = setmetatable({}, Crew)
	self.kit, self.player, self.t = kit, player, 0
	local m = Instance.new("Model")
	m.Name = "Crew"
	self.model, self.parts = m, {}
	local function add(p: Part, at: CFrame)
		table.insert(self.parts, { p = p, at = at })
	end
	local coat, band = "F2B632", Crew.STRIPES[stripe] or "D6402F"
	add(Make.ball(m, v3(2.9, 3.4, 2.4), cf(), coat), cf(0, 2.1, 0))
	add(Make.post(m, 0.9, 2.7, cf(), coat), cf(0, 1, 0) * CFrame.Angles(0, 0, math.pi / 2))
	add(Make.post(m, 0.3, 2.95, cf(), band), cf(0, 1.75, 0) * CFrame.Angles(0, 0, math.pi / 2))
	local head = HEADS[animal] or "7A5236"
	add(Make.ball(m, v3(1.9, 1.7, 1.8), cf(), head), cf(0, 4.4, 0))
	add(Make.ball(m, v3(2, 0.9, 2), cf(), coat), cf(0, 5, 0.05))
	add(Make.ball(m, v3(0.6, 0.45, 0.7), cf(), if animal == "goose" then "E8853A" else head), cf(0, 4.25, -0.95))
	for _, s in { -1, 1 } do
		add(Make.ball(m, v3(0.24, 0.3, 0.14), cf(), "1C1A26"), cf(s * 0.36, 4.55, -0.82))
		add(Make.ball(m, v3(0.85, 1.9, 0.9), cf(), coat), cf(s * 1.45, 2.7, -0.2))
		add(Make.ball(m, v3(0.8, 0.6, 1.1), cf(), "3A2C2A"), cf(s * 0.6, 0.28, -0.1))
	end
	m.Parent = kit.parent
	return self
end
function Crew.carry(self: any, item: string?)
	if self.held then
		self.held:Destroy()
	end
	self.held = nil
	if item and item ~= "alien" then
		self.held = self.kit.things(item)
		self.held.Parent = self.model
	end
end
function Crew.work(self: any, job: string?)
	self.job = job
end
function Crew.sit(self: any, at: CFrame?)
	self.seat = at
end
function Crew.arms(self: any, on: boolean)
	self.open = on
end
function Crew.sticky(self: any, seconds: number)
	self.goo = seconds
end
function Crew.fly(self: any, from: Vector3, to: Vector3, seconds: number)
	self.air = { from = from, to = to, t = 0, long = seconds }
end
function Crew.step(self: any, dt: number)
	self.t += dt
	local c = self.player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	-- Roblox's own body is only there to walk with
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = 1
		end
	end
	local hum = c:FindFirstChildOfClass("Humanoid")
	local low = if hum then hum.HipHeight + root.Size.Y / 2 else 3
	local at = root.CFrame * cf(0, -low, 0)
	local moved = if self.last then (at.Position - self.last).Magnitude / math.max(dt, 1e-3) else 0
	self.last = at.Position
	if self.air then
		local a = self.air
		a.t += dt
		local k = math.min(a.t / a.long, 1)
		at = cf(a.from:Lerp(a.to, k) + v3(0, math.sin(k * math.pi) * 5, 0)) * CFrame.Angles(self.t * 9, 0, self.t * 5)
		if k >= 1 then
			self.air = nil
		end
	end
	local walk = math.clamp(moved / 14, 0, 1)
	local base = at
		* cf(0, math.abs(math.sin(self.t * 8)) * 0.22 * walk, 0)
		* CFrame.Angles(if self.job then math.sin(self.t * 8) * 0.12 else 0, 0, math.sin(self.t * 8) * 0.07 * walk)
	local near = (workspace.CurrentCamera.CFrame.Position - at.Position - v3(0, 4, 0)).Magnitude < 3
	for _, p in self.parts do
		p.p.CFrame = base * p.at
		p.p.LocalTransparencyModifier = if near then 0.75 else 0
	end
	if self.held then
		self.held:PivotTo(base * cf(0, 2.3, -1.7))
	end
end
function Crew.hand(self: any): CFrame
	local c = self.player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	return if root then root.CFrame * cf(0, -0.3, -2) else cf()
end
function Crew.destroy(self: any)
	self.model:Destroy()
end

-- your own hands: only what you carry, low on the right
local held: Model? = nil
Crew.paws = {
	kit = nil :: any,
	item = function(item: string?)
		if held then
			held:Destroy()
			held = nil
		end
		local kit: any = Crew.paws.kit
		if item and item ~= "alien" and kit then
			local m: Model = kit.things(item)
			m.Parent = kit.parent
			held = m
		end
	end,
	step = function(camera: Camera, _dt: number)
		if held then
			held:PivotTo(camera.CFrame * cf(1.5, -1.9, -2.6) * CFrame.Angles(0, 0.4, 0))
		end
	end,
}

return Crew
