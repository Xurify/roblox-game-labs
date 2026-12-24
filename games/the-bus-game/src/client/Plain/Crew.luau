--!strict
--[[ Stand-in for src/client/Crew: a yellow raincoat with a coloured stripe, five glowing buttons, a round head and a cap; curled up
a yellow ball. Of your own you see what you carry, a sleeve with the same five buttons, and the edge of the hood. ]]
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
	-- courage: five buttons, each is 20 of 100
	self.buttons = {}
	for i = 1, 5 do
		local b = Make.ball(m, v3(0.42, 0.42, 0.2), cf(), "FFE27A", { Material = Enum.Material.Neon })
		add(b, cf(0, 1.15 + i * 0.42, -1.16 + math.abs(i - 3) * 0.05))
		self.buttons[i] = b
	end
	self.ball = Make.ball(m, v3(3.3, 3, 3.3), cf(), coat, { Transparency = 1 })
	self.hole = Make.ball(m, v3(0.9, 0.9, 0.3), cf(), "2B2430", { Transparency = 1 })
	self.k, self.top = 100, 100
	m.Parent = kit.parent
	return self
end
-- the buttons go out from the top. One that stays dark until the workshop has no glow at all
local GLOW, DIM, DEAD = Color3.fromHex("D9A83A"), Color3.fromHex("8A5E22"), Color3.fromHex("4A3A30")
local function shine(buttons: { any }, k: number, top: number)
	for i, b in buttons do
		local part = math.clamp((k - (i - 1) * 20) / 20, 0, 1)
		b.Color = if i * 20 > top then DEAD else DIM:Lerp(GLOW, part)
		b.Material = if part > 0.05 and i * 20 <= top then Enum.Material.Neon else Enum.Material.SmoothPlastic
	end
end
function Crew.courage(self: any, k: number, top: number)
	self.k, self.top = k, top
	shine(self.buttons, k, top)
end
function Crew.curl(self: any, on: boolean)
	self.round = on
end
function Crew.carry(self: any, item: string?)
	if self.held then
		self.held:Destroy()
	end
	self.held = nil
	if item and item ~= "alien" and item ~= "kid" then -- both are figures, Ride moves them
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
-- white from top to toe for a moment
function Crew.foam(self: any, seconds: number?)
	for _, x in self.parts do
		local was = x.p:GetAttribute("was") or x.p.Color
		x.p:SetAttribute("was", was)
		x.p.Color = Color3.new(1, 1, 1)
		task.delay(seconds or 6, function()
			x.p.Color = was
		end)
	end
end
-- a hat out of the Lost and Found box
function Crew.hat(self: any, on: boolean)
	if on and not self.topper then
		self.topper = Make.post(self.model, 1, 1.2, cf(), "7B4FA0")
		table.insert(self.parts, { p = self.topper, at = cf(0, 5.8, 0.1) * CFrame.Angles(0, 0, 0.12) })
	elseif not on and self.topper then
		table.remove(self.parts)
		self.topper:Destroy()
		self.topper = nil
	end
end
-- down on the floor for a second
function Crew.bump(self: any)
	self.down = 1.1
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
	if self.k < 40 and not self.round then
		base *= cf(math.sin(self.t * 47) * 0.05, 0, 0) -- shaking
	end
	if (self.down or 0) > 0 then
		self.down -= dt
		base *= cf(0, -1.3, 0) * CFrame.Angles(-0.25, 0, 0)
	end
	for _, p in self.parts do
		p.p.CFrame = base * p.at
		p.p.LocalTransparencyModifier = if self.round then 1 elseif near then 0.75 else 0
	end
	self.rolled = (self.rolled or 0) + moved * dt / 1.6
	local ball = at
		* cf(0, 1.5, 0)
		* CFrame.Angles(if moved > 0.5 then -self.rolled else 0, 0, math.sin(self.t * 2) * 0.06)
	self.ball.CFrame, self.hole.CFrame = ball, ball * cf(0, 0.5, -1.45)
	self.ball.Transparency = if self.round then (if near then 0.6 else 0) else 1
	self.hole.Transparency = if self.round and not near then 0 else 1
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

-- your own hands: what you carry, low on the right; a sleeve with five small buttons, low on the left; and the edge of the hood
local held: Model? = nil
local sleeve: Model? = nil
local small: { any } = {}
local hood: ScreenGui? = nil
local edges: { Frame } = {}
local mine = { k = 100, top = 100, round = false, shown = 0 }
local function dress(kit: any)
	local m = Instance.new("Model")
	m.Name = "Sleeve"
	Make.post(m, 1.7, 0.56, cf() * CFrame.Angles(math.pi / 2, 0, 0), "F2B632")
	Make.ball(m, v3(0.6, 0.52, 0.7), cf(0, 0, -1), "7A5236")
	for i = 1, 5 do
		small[i] =
			Make.ball(m, v3(0.15, 0.09, 0.15), cf(0, 0.28, 0.6 - i * 0.24), "FFE27A", { Material = Enum.Material.Neon })
	end
	m.WorldPivot = CFrame.identity
	m.Parent = kit.parent
	sleeve = m
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "PlainHood", true, false, 1
	for i = 1, 4 do
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.fromHex("C98F1E")
		f.BorderSizePixel = 0
		f.Parent = gui
		edges[i] = f
	end
	gui.Parent = kit.me:WaitForChild("PlayerGui", 10)
	hood = gui
end
Crew.paws = {
	kit = nil :: any,
	item = function(item: string?)
		if held then
			held:Destroy()
			held = nil
		end
		local kit: any = Crew.paws.kit
		if item and item ~= "alien" and item ~= "kid" and kit then
			local m: Model = kit.things(item)
			m.Parent = kit.parent
			held = m
		end
	end,
	courage = function(k: number, top: number)
		mine.k, mine.top = k, top
		shine(small, k, top)
	end,
	curl = function(on: boolean)
		mine.round = on
	end,
	step = function(camera: Camera, dt: number)
		local kit: any = Crew.paws.kit
		if not sleeve and kit then
			dress(kit)
			shine(small, mine.k, mine.top)
		end
		if sleeve then
			local shake = if mine.k < 40 then math.sin(os.clock() * 47) * 0.015 else 0
			sleeve:PivotTo(
				camera.CFrame
					* (if mine.round then cf(0, -9, 0) else cf(-1.9 + shake, -1.75, -2.5))
					* CFrame.Angles(0.35, -0.5, 0.1)
			)
		end
		-- below 40 the hood creeps in, at most a fifth of the picture; as a ball you look through a hole
		local to = if mine.round then 0.27 elseif mine.k < 40 then 0.05 * (40 - mine.k) / 40 else 0
		mine.shown += (to - mine.shown) * math.min(1, dt * 6)
		if hood then
			hood.Enabled = mine.shown > 0.003
			local e = mine.shown
			edges[1].Size = UDim2.fromScale(1, e)
			edges[2].Size, edges[2].Position = UDim2.fromScale(1, e), UDim2.fromScale(0, 1 - e)
			edges[3].Size = UDim2.fromScale(e, 1)
			edges[4].Size, edges[4].Position = UDim2.fromScale(e, 1), UDim2.fromScale(1 - e, 0)
		end
		if held then
			held:PivotTo(camera.CFrame * cf(1.5, -1.9, -2.6) * CFrame.Angles(0, 0.4, 0))
		end
	end,
}

return Crew
