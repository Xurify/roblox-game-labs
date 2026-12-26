--!strict
--[[ Depot: the yard where groups come together, as a player sees it: three copies of our bus, people, and what one can do there.
The server (server/Lobby) decides everything; here only wishes are sent.
  local d = Depot.new({ kit, bus, crew, ask, signs })
  d:build()          yields the first time: fourteen bakes, the rest are copies
  d:show(on)         puts the yard there, or away
  d:hear(data)       { buses, people } or { no = "full" | "shut" | "leaving" } or { refused = true }
  d:step(dt)         once per frame ]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local DepotPlan = require(ReplicatedStorage.Shared.DepotPlan)
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)
local Words = require(ReplicatedStorage.Shared.Words)
local Carve = require(script.Parent.Road.Kit.Carve)
local Stones = require(script.Parent.Road.Kit.Stones)
local Hands = require(script.Parent.Hands)
local Smoke = require(script.Parent.Kit.Smoke)
local Surface = require(script.Parent.Kit.Surface)
local Pictures = require(script.Parent.Ui.Pictures)
local Stages = require(script.Parent.Ui.Stages)
local Shapes = require(script.Shapes)
local Sign = require(script.Sign)

local Depot = {}
Depot.__index = Depot

local v3, cf = Vector3.new, CFrame.new
local WARM = Color3.fromRGB(255, 190, 118)
local me = Players.LocalPlayer
type Bus = {
	list: { number },
	seats: { { user: number, seat: number } },
	shut: boolean,
	first: number?,
	reached: number,
	leaves: number?,
	going: boolean,
}
export type Depot = {
	kit: any,
	source: any,
	crewKit: any,
	model: Folder?,
	building: boolean,
	signs: { Sign.Sign },
	buses: { Bus },
	folk: { [number]: { c: any, animal: string, stripe: number, player: any } },
	shown: boolean,
	uses: { Hands.Usable },
	label: TextLabel?,
	gui: ScreenGui?,
	said: number,
	sat: number?, -- my seat, 0 = the wheel
	mine: number?, -- my bus
	build: (Depot) -> (),
	show: (Depot, boolean) -> (),
	hear: (Depot, any) -> (),
	step: (Depot, number) -> (),
	say: (Depot, string, { [string]: any }?) -> (),
}

function Depot.new(kit: any): Depot
	return setmetatable({
		kit = kit,
		model = nil,
		building = false,
		signs = {},
		buses = {},
		folk = {},
		shown = false,
		uses = {},
		label = nil,
		gui = nil,
		said = 0,
		sat = nil,
		mine = nil,
	}, Depot) :: any
end

-- ---------------------------------------------------------------- what stands there
-- Our own bus once more, without what only the real one needs: its lamps with shadows, smoke, screens, and small things that
-- nobody sees from the yard
local function copy(from: Model): Model
	local m = Instance.new("Model")
	m.Name = "YardBus"
	for _, p in from:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.98 then
			local s = p.Size
			local inside = math.abs(p.Position.X) < BusPlan.INNER_X and p.Position.Y > 0.4
			if inside and math.max(s.X, s.Y, s.Z) < 0.8 then
				continue
			end
			local q = p:Clone()
			for _, x in q:GetDescendants() do
				if
					x:IsA("Light")
					or x:IsA("ParticleEmitter")
					or x:IsA("LayerCollector")
					or x:IsA("Sound")
					or x:IsA("Beam")
				then
					x:Destroy()
				end
			end
			q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch = true, false, false, false
			if inside then
				q.CastShadow = false
			end
			q.Parent = m
		end
	end
	return m
end
local function light(parent: Instance, at: CFrame, range: number, power: number)
	local p = Carve.part(parent, Vector3.one * 0.2, at, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CastShadow = false
	local l = Instance.new("PointLight")
	l.Brightness, l.Color = Surface.lamp(power, WARM)
	l.Range, l.Shadows = range, false
	l.Parent = p
end
local function put(parent: Instance, pair: Shapes.Pair, at: CFrame)
	for _, t in { pair.body, pair.glow } :: { MeshPart? } do
		if t then
			local p = t:Clone()
			p.CFrame = at * cf(t:GetAttribute("Offset") :: Vector3)
			p.Parent = parent
		end
	end
end

function Depot.build(self: Depot)
	while self.building do
		task.wait()
	end
	if self.model then
		return
	end
	self.building = true
	local folder = Instance.new("Folder")
	folder.Name = "DepotYard"
	local ok, why = pcall(function()
		local made = Shapes.build()
		local ground = DepotPlan.ORIGIN * cf(0, DepotPlan.GROUND, 0)
		put(folder, made.yard, ground)
		put(folder, made.green, ground)
		for _, pair in { made.water, made.far } do
			if pair.body then
				pair.body.CastShadow = false
			end
			put(folder, pair, ground)
		end
		for i, q in DepotPlan.TREES do
			put(folder, made.tree, ground * cf(q + v3(0, 0.5, 0)) * CFrame.Angles(0, i * 2.3, 0))
		end
		for _, h in Shapes.HOUSES do
			put(folder, made.house[h.n], ground * h.at)
		end
		for _, at in DepotPlan.LAMPS do
			put(folder, made.lamp, ground * cf(at))
			light(folder, ground * cf(at + v3(0, 9.4, 0)), 30, 1.3)
		end
		light(folder, DepotPlan.LOU * cf(0, 9, -6), 26, 1.1)
		-- Lou has the stove on
		local chimney = Carve.part(folder, Vector3.one * 0.2, ground * Shapes.CHIMNEY, Color3.new(1, 1, 1))
		chimney.Transparency, chimney.CastShadow = 1, false
		Smoke.new(chimney, 0.9)
		local X, Z0, Z1 = DepotPlan.X, DepotPlan.Z0, DepotPlan.Z1
		local floor = Carve.part(
			folder,
			v3(X * 2 + 60, 2, Z1 - Z0 + 60),
			ground * cf(0, -1, (Z0 + Z1) / 2),
			Color3.fromRGB(150, 124, 128),
			"matt"
		)
		floor.CastShadow = false
		Carve.tiles(floor, Enum.NormalId.Top, Stones.street(), 16, Color3.fromRGB(240, 222, 222))
		-- the places of the buses are painted on the stones
		for i, frame in DepotPlan.BUS do
			for _, x in if i == 1 then { -12.5, 15.5 } else { 15.5 } do
				local line = Carve.part(
					folder,
					v3(0.5, 0.06, 52),
					frame * cf(x, DepotPlan.GROUND + 0.04, 1),
					Color3.fromRGB(240, 220, 186)
				)
				line.CastShadow = false
			end
		end
		-- the town on the board
		local town = Carve.part(folder, v3(12.2, 7.4, 0.1), DepotPlan.BOARD * cf(0, 6.4, -0.32), Color3.new(1, 1, 1))
		town.CastShadow = false
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 40
		g.LightInfluence = 0.7
		g.Parent = town
		local l = Instance.new("ImageLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundColor3 = Color3.fromHex("E5A08C")
		l.BorderSizePixel = 0
		l.ScaleType = Enum.ScaleType.Crop
		l.Parent = g
		Pictures.put(l, "stage1_phone")
		l.BackgroundTransparency = 0
		-- the buses. One copy, and copies of that
		local one = copy(self.kit.bus.model)
		for i, frame in DepotPlan.BUS do
			local m = if i == #DepotPlan.BUS then one else one:Clone()
			for _, p in m:GetChildren() do
				(p :: BasePart).CFrame = frame * (p :: BasePart).CFrame
			end
			for _, z in { -11, 1, 13 } do
				light(m, frame * cf(0, 8, z), 17, 1.2)
			end
			light(m, frame * cf(11, 7, BusPlan.DOOR.Position.Z), 12, 0.9)
			m.Parent = folder
			self.signs[i] = Sign.new(folder, frame)
		end
	end)
	if not ok then
		warn("[Depot] " .. tostring(why))
	end
	self.model = folder
	self.building = false
end

-- ---------------------------------------------------------------- what one can do there
local function mine(self: Depot): Bus?
	return if self.mine then self.buses[self.mine] else nil
end
local function drive(self: Depot)
	local b = mine(self)
	local reached = if b then b.reached else 1
	if reached <= 1 then
		self.kit.ask("depot", "drive", 1)
		return
	end
	-- whoever sits at the wheel chooses among what the group has open
	Hands.hold(true)
	Stages.show({
		reached = reached,
		drive = function(trip)
			Hands.hold(false)
			self.kit.ask("depot", "drive", trip)
		end,
		back = function()
			Hands.hold(false)
		end,
	})
end
local function invite(self: Depot)
	task.spawn(function()
		local ok, can = pcall(function()
			return SocialService:CanSendGameInviteAsync(me)
		end)
		if ok and can then
			ok = pcall(function()
				SocialService:PromptGameInvite(me)
			end)
		end
		if not ok or not can then
			self:say("ui_yard_noinvite")
		end
	end)
end

local function uses(self: Depot)
	local function add(spec: any)
		table.insert(self.uses, Hands.add(spec))
	end
	for i in DepotPlan.BUS do
		local function free(seat: number): boolean
			local b = self.buses[i]
			if self.mine ~= i or self.sat or not b or b.going then
				return false
			end
			for _, s in b.seats do
				if s.seat == seat then
					return false
				end
			end
			return true
		end
		for _, seat in { 0, table.unpack(DepotPlan.SEATS) } do
			add({
				at = DepotPlan.seat(i, seat).Position + v3(0, if seat == 0 then 1 else 0.6, 0),
				range = 6.5,
				icon = if seat == 0 then "yard_wheel" else "yard_sit",
				near = if seat == 0 then 0.05 else 0,
				ok = function()
					return free(seat)
				end,
				act = function()
					self.kit.ask("depot", "sit", seat)
				end,
			})
		end
		-- whoever got on first may shut the door for others
		add({
			at = (DepotPlan.BUS[i] * cf(8.4, 5, BusPlan.DOOR.Position.Z)).Position,
			range = 7,
			icon = function()
				local b = self.buses[i]
				return if b and b.shut then "yard_open" else "yard_shut"
			end,
			ok = function()
				local b = self.buses[i]
				return self.mine == i and not self.sat and b ~= nil and b.first == me.UserId
			end,
			act = function()
				local b = self.buses[i]
				self.kit.ask("depot", "shut", not (b and b.shut))
			end,
		})
	end
	local function stand()
		self.kit.ask("depot", "stand")
	end
	add({
		at = Vector3.zero,
		range = 0,
		anywhere = true,
		icon = function()
			return if self.sat == 0 then "yard_drive" else "yard_stand"
		end,
		ok = function()
			local b = mine(self)
			return self.sat ~= nil and b ~= nil and not b.going and not Stages.isOpen()
		end,
		act = function()
			if self.sat == 0 then
				drive(self)
			else
				stand()
			end
		end,
		alt = { icon = "yard_stand", act = stand },
	})
	add({
		at = (DepotPlan.BOARD * cf(0, 6, -0.5)).Position,
		range = 13,
		icon = "yard_invite",
		act = function()
			invite(self)
		end,
	})
	add({
		at = (DepotPlan.LOU * cf(0, 5.4, -0.6)).Position,
		range = 13,
		icon = "yard_alone",
		act = function()
			self.kit.ask("alone")
		end,
	})
end

-- one line at the lower edge: why something did not work, and when the bus leaves
function Depot.say(self: Depot, id: string, words: { [string]: any }?)
	local l = self.label
	if not l then
		local g = Instance.new("ScreenGui")
		g.Name = "YardLine"
		g.IgnoreGuiInset = true
		g.ResetOnSpawn = false
		g.DisplayOrder = 5
		local made = Instance.new("TextLabel")
		made.AnchorPoint = Vector2.new(0.5, 1)
		made.Position = UDim2.fromScale(0.5, 0.86)
		made.AutomaticSize = Enum.AutomaticSize.X
		made.Size = UDim2.fromOffset(0, 54)
		made.BackgroundColor3 = Color3.fromHex("2A2145")
		made.FontFace = Font.new("rbxasset://fonts/families/DenkOne.json")
		made.TextSize = 28
		made.TextColor3 = Color3.fromHex("FFF6E2")
		Instance.new("UICorner", made).CornerRadius = UDim.new(0.26, 0)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 24), UDim.new(0, 24)
		pad.Parent = made
		made.Parent = g
		g.Parent = me:WaitForChild("PlayerGui", 20)
		self.gui, self.label, l = g, made, made
	end
	if l then
		l.Text = Words.get(id, words)
		self.said = os.clock()
	end
end

-- ---------------------------------------------------------------- people
local function playerOf(user: number): any
	local p = Players:GetPlayerByUserId(user)
	if p then
		return p
	end
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m:GetAttribute("User") == user then
			return { UserId = user, Name = m.Name, Character = m }
		end
	end
	return nil
end
local function people(self: Depot, list: { any })
	local here: { [number]: boolean } = {}
	for _, o in list do
		if o.user == me.UserId then
			continue
		end
		here[o.user] = true
		local f = self.folk[o.user]
		if f and (f.animal ~= o.animal or f.stripe ~= o.stripe) then
			f.c:destroy()
			self.folk[o.user], f = nil, nil
		end
		if not f then
			local p = playerOf(o.user)
			if p then
				local ok, c = pcall(self.kit.crew.new, self.kit.kit, p, o.animal, o.stripe)
				if ok then
					self.folk[o.user] = { c = c, animal = o.animal, stripe = o.stripe, player = p }
				end
			end
		end
	end
	for user, f in self.folk do
		if not here[user] then
			f.c:destroy()
			self.folk[user] = nil
		end
	end
end

function Depot.hear(self: Depot, data: any)
	if data.no then
		self:say("ui_yard_" .. data.no)
		return
	elseif data.refused then
		self:say("ui_yard_refused")
		return
	end
	if not data.buses then
		return
	end
	self.buses = data.buses
	people(self, data.people)
	self.mine, self.sat = nil, nil
	for i, b in self.buses do
		for _, user in b.list do
			if user == me.UserId then
				self.mine = i
			end
		end
		for _, s in b.seats do
			if s.user == me.UserId then
				self.sat = s.seat
			end
			local f = self.folk[s.user]
			if f then
				f.c:sit(DepotPlan.seat(i, s.seat))
			end
		end
	end
	for user, f in self.folk do
		local sits = false
		for _, b in self.buses do
			for _, s in b.seats do
				sits = sits or s.user == user
			end
		end
		if not sits then
			f.c:sit(nil)
		end
	end
end

function Depot.show(self: Depot, on: boolean)
	if on == self.shown then
		return
	end
	self.shown = on
	local m = self.model
	if m then
		m.Parent = if on then workspace else nil
	end
	if on then
		uses(self)
		self:say("ui_yard_hello")
	else
		for _, u in self.uses do
			u.remove()
		end
		self.uses = {}
		people(self, {})
		self.buses, self.mine, self.sat = {}, nil, nil
		if Stages.isOpen() then
			Stages.hide()
			Hands.hold(false)
		end
		if self.gui then
			self.gui:Destroy()
			self.gui, self.label = nil, nil
		end
	end
end

function Depot.step(self: Depot, dt: number)
	if not self.shown then
		return
	end
	for _, f in self.folk do
		f.c:step(dt)
	end
	local now = workspace:GetServerTimeNow()
	for i, sign in self.signs do
		local b = self.buses[i]
		if b then
			sign.set(#b.list, Tune.DEPOT.SEATS, b.shut and #b.list > 0)
		else
			sign.set(0, Tune.DEPOT.SEATS, false)
		end
	end
	local b = mine(self)
	if b and b.leaves then
		self:say("ui_yard_leaves", { n = math.max(1, math.ceil(b.leaves - now)) })
	elseif b and b.going then
		self:say("ui_yard_going")
	end
	local l = self.label
	if l then
		local age = os.clock() - self.said
		local k = math.clamp((3.4 - age) * 2.5, 0, 1)
		l.TextTransparency = 1 - k
		l.BackgroundTransparency = 1 - 0.86 * k
		if GuiService.ReducedMotionEnabled then
			l.Visible = k > 0
		end
	end
end

return Depot
