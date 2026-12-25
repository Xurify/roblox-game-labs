--!strict
--[[ Route: the strip over the windscreen: a painted landscape that winds behind glass. The little bus stays where it is, the
places come towards it from the right, and the storm hangs behind it: the gap is the lead. What the storm has reached is gone.
  Route.new(parent, at: CFrame) -> r
  r.set(plan, state)     whenever something changes          r.lead(by)     a jump: a small ticket says how much
  r.step(dt, dist?, lead?)   Drive tells the newest of both  r.destroy() ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Town = require(ReplicatedStorage.Shared.Town)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local Words = require(ReplicatedStorage.Shared.Words)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Route = {}
local W, H = 904, 122 -- the glass, units
local BUS, GAP = 306, 128 -- where the bus stands, how far the next place is
local FULL = 120 -- seconds of lead at the left end
local GROUND = 101

type Spot = { frame: Frame, dots: { [string]: ImageLabel }, kid: Frame?, at: number, shake: Move.Spring }

-- which kids of this trip belong to a stop. An alien in disguise only repeats a name, so it is never counted
local function belongs(plan: TripTypes.Plan): { { string } }
	local street: { [string]: number } = {}
	local last = 0
	for i, leg in plan.legs do
		if leg.stop.kind == "home" and leg.stop.home then
			street[leg.stop.home] = i
		elseif leg.stop.kind == "lantern" then
			last = i
		end
	end
	local list: { { string } } = {}
	for i in plan.legs do
		list[i] = {}
	end
	local seen: { [string]: boolean } = {}
	local function add(kid: string, home: string)
		if not seen[kid] then
			seen[kid] = true
			local i = street[home] or last
			if i > 0 then
				table.insert(list[i], kid)
			end
		end
	end
	for _, leg in plan.legs do
		for _, w in leg.stop.waiting do
			add(w.rider.kid, w.rider.home)
		end
		for _, w in if leg.wave then leg.wave.kids else {} do
			add(w.wait.rider.kid, w.wait.rider.home)
		end
	end
	return list
end
Route.belongs = belongs

function Route.new(parent: Instance, at: CFrame): any
	local part = Instance.new("Part")
	part.Name = "RouteStrip"
	part.Size = Vector3.new(BusPlan.ROUTE_SIZE.X, BusPlan.ROUTE_SIZE.Y, 0.12)
	-- towards the passengers, bent down to the one at the wheel
	part.CFrame = CFrame.lookAt(at.Position, at.Position + Vector3.new(0, -0.22, 1))
	part.Color = Color3.fromHex("5A2E22")
	Surface.put(part, "wood")
	part.Transparency = 1
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Strip"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(1400, 210)
	-- a lamp behind the glass
	gui.LightInfluence = 0.15
	gui.Brightness = 1.05
	gui.MaxDistance = 80
	gui.Parent = part
	local all = Set.frame(gui, "All", 1000, 150, 700, 105)
	Move.scale(all, 1.4)
	local glass = Set.frame(all, "Glass", W, H, 500, 75, 1)
	glass.ClipsDescendants = true
	local lands: { ImageLabel } = {}
	for i = 1, 7 do
		lands[i] = Set.image(glass, "strip", 0, H / 2, 1, H / 240)
	end
	local LAND = 400 * H / 240
	local row = Set.frame(glass, "Places", W, H, W / 2, H / 2, 2)
	local dark = Instance.new("Frame")
	dark.Name = "Dark"
	dark.BorderSizePixel = 0
	dark.BackgroundColor3 = Color3.fromHex("1C2038")
	dark.Size = UDim2.fromOffset(10, H)
	dark.ZIndex = 3
	dark.Parent = glass
	local fade = Instance.new("UIGradient")
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.6, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = dark
	local bus = Set.frame(glass, "Bus", 190, 104, BUS, H - 41, 5)
	Move.scale(bus, 0.62)
	Set.image(bus, "b_bus", 95, 52, 1)
	local cloud = Set.frame(glass, "Cloud", 460, 220, 0, 50, 6)
	Move.scale(cloud, 0.66)
	Set.image(cloud, "b_cloud", 230, 110, 2)
	-- once somebody has seen what it is, it has ears and two sleepy lights here, too
	local bear: { GuiObject } = {}
	local function dot(x: number, y: number, size: number, color: Color3, z: number, of: Instance): Frame
		local f = Instance.new("Frame")
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(x, y), UDim2.fromOffset(size, size)
		f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = color, 0, z
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = f
		f.Parent = of
		return f
	end
	local lids: { Frame } = {}
	for i, x in { 318, 404 } do
		local ear = dot(x, 34 + i * 6, 50, Color3.fromRGB(58, 56, 88), 1, cloud)
		dot(25, 27, 24, Color3.fromRGB(38, 36, 62), 2, ear)
		local lamp = dot(x + (if i == 1 then 16 else -14), 92, 20, Color3.fromRGB(255, 208, 122), 3, cloud)
		lids[i] = lamp
		table.insert(bear, ear)
		table.insert(bear, lamp)
	end
	local known: boolean? = nil
	Set.image(all, "stripglass", 500, 75, 7)
	Set.image(all, "stripcase", 500, 75, 8)
	-- what a good or a bad thing was worth
	local slip = Set.frame(all, "Slip", 150, 50, 430, 52, 9)
	Set.image(slip, "pay", 75, 25, 1, 0.62).Size = UDim2.fromOffset(150, 58)
	local slipText = Set.text(slip, "", 26, Look.TEAL, 75, 24, 122, 34, { z = 2 })
	slip.Visible = false
	part.Parent = parent

	local spots: { Spot } = {}
	local plan: TripTypes.Plan? = nil
	local now: TripTypes.State? = nil
	local lead = Move.spring(75, 5, 0.75)
	local travel = Move.spring(0, 9, 1)
	local rock = Move.spring(0, 12, 0.3)
	local slipT = 9
	local clock = 0
	local drawn = ""

	local function build(p: TripTypes.Plan)
		row:ClearAllChildren()
		spots = {}
		local kids = belongs(p)
		for i, leg in p.legs do
			local s = leg.stop
			local f = Set.frame(row, s.kind, 120, 120, 0, GROUND - 60 * 0.7 + 9, 2)
			Move.scale(f, 0.74)
			local spot: Spot = { frame = f, dots = {}, kid = nil, at = i, shake = Move.spring(0, 16, 0.3) }
			if s.kind == "home" then
				Set.image(f, "b_walls", 60, 60, 1, 1, Set.colour(s.home))
				Set.image(f, "b_home", 60, 60, 2)
				Set.number(f, s.home, 60, 78, 66, 54, 3)
			elseif s.kind == "rescue" then
				Set.image(f, "b_tree", 60, 60, 1)
			elseif s.kind == "wreck" then
				-- the little bus of the fakes: ours, smaller and in their green
				Set.image(f, "b_bus", 60, 66, 1, 0.62, Color3.fromHex("9BD88A"))
			else
				Set.image(f, "b_" .. s.kind, 60, 60, 1)
				if s.kind == "lantern" then
					Set.number(f, "lantern", 60, 76, 56, 50, 3)
				end
			end
			local list = kids[i]
			local n = #list
			for k, kid in list do
				-- two rows when there are many
				local rows = if n > 5 then 2 else 1
				local per = math.ceil(n / rows)
				local r, c = (k - 1) // per, (k - 1) % per
				local wide = math.min(24, 120 / per)
				local d = Set.image(
					f,
					"b_dot",
					60 + (c - (math.min(per, n - r * per) - 1) / 2) * wide,
					-8 + (r - rows + 1) * 21,
					4
				)
				spot.dots[kid] = d
			end
			spots[i] = spot
		end
		if p.legs[1] then
			-- where we come from
			local f = Set.frame(row, "workshop", 120, 120, 0, GROUND - 60 * 0.7 + 9, 2)
			Move.scale(f, 0.74)
			Set.image(f, "b_workshop", 60, 60, 1)
			spots[0] = { frame = f, dots = {}, at = 0, shake = Move.spring(0, 16, 0.3) }
		end
	end

	local r = { part = part }
	function r.set(p: TripTypes.Plan?, state: TripTypes.State)
		now = state
		if p and (p ~= plan or drawn ~= `{p.seed} {p.trip}`) then
			plan = p
			drawn = `{p.seed} {p.trip}`
			build(p)
			travel.x = math.max(0, state.leg - 1)
		end
		if not plan then
			return
		end
		-- dots of those who are home
		local home: { [string]: boolean } = {}
		local name: { [number]: string } = {}
		for _, leg in plan.legs do
			for _, w in leg.stop.waiting do
				name[w.rider.id] = w.rider.kid
			end
			for _, w in if leg.wave then leg.wave.kids else {} do
				name[w.wait.rider.id] = w.wait.rider.kid
			end
		end
		for _, id in state.home do
			if name[id] then
				home[name[id]] = true
			end
		end
		for i, s in spots do
			for kid, d in s.dots do
				if home[kid] and d.Name ~= "Home" then
					d.Name = "Home"
					Goods.show(d, "b_doton")
					s.shake.v += 6
					Move.sound("signs_dot", 0.6)
				end
			end
			-- we have the card of whoever waits under this tree
			local card = if i > 0 then plan.legs[i].stop.card else nil
			local mine = card ~= nil and table.find(state.cards, card) ~= nil
			if mine and not s.kid then
				s.kid = Set.kid(s.frame, card :: string, 78, 84, 62, { z = 5, today = true })
				s.shake.v += 10
				Move.sound("signs_rescue", 0.7)
			elseif not mine and s.kid then
				s.kid:Destroy()
				s.kid = nil
			end
		end
	end
	function r.lead(by: number)
		if by == 0 then
			return
		end
		slipText.Text = Words.get(if by > 0 then "hud_lead_up" else "hud_lead_down", { n = math.abs(math.round(by)) })
		slipText.TextColor3 = if by > 0 then Look.TEAL else Look.CORAL
		slipT = 0
		slip.Visible = true
		rock.v += if by > 0 then 3 else -7
	end
	local lastX = -1
	function r.step(dt: number, dist: number?, ahead: number?)
		local s = now
		local p = plan
		if not s then
			return
		end
		clock += dt
		local calm = Move.calm()
		-- along the strip
		local leg = if p then p.legs[s.leg] else nil
		local went = 0
		if s.leg > 0 and leg then
			local k = (dist or s.dist) / (leg.seconds * BusPlan.DRIVE)
			went = s.leg - 1 + (if s.phase == "stop" then 1 else math.clamp(k, 0, 1))
		end
		if math.abs(went - travel.x) > 1.5 then
			travel.x = went
		end
		travel.to = went
		local x = travel:step(dt)
		if math.abs(x - lastX) > 0.0008 then
			lastX = x
			local shift = (-x * GAP) % LAND
			for i, l in lands do
				l.Position = UDim2.fromOffset(math.floor((i - 2) * LAND + shift + LAND / 2), H / 2)
			end
			for i, spot in spots do
				local where = BUS + (i - x) * GAP
				spot.frame.Visible = where > -70 and where < W + 70
				spot.frame.Position = UDim2.fromOffset(where, GROUND - 60 * 0.7 + 9)
			end
		end
		for _, spot in spots do
			if not Move.rests(spot.shake) then
				spot.frame.Rotation = spot.shake:step(dt) * 1.5
				if spot.kid then
					spot.kid.Position = UDim2.fromOffset(78, 84 - math.abs(spot.shake.x) * 3)
				end
			end
		end
		-- the storm
		lead.to = math.clamp(ahead or s.lead, 0, FULL)
		local l = lead:step(dt)
		local near = math.clamp((22 - l) / 22, 0, 1)
		local edge = BUS - 52 - l / FULL * (BUS - 60)
		local sway = if calm then 0 else math.sin(clock * 1.3) * 3 + math.sin(clock * 21) * 2.2 * near
		cloud.Position =
			UDim2.fromOffset(edge - 460 * 0.33 + 6 + sway, 48 + (if calm then 0 else math.sin(clock * 0.9) * 2))
		dark.Size = UDim2.fromOffset(math.max(0, edge - 10), H)
		local seen = Players.LocalPlayer:GetAttribute("BearSeen") == true
		if seen ~= known then
			known = seen
			for _, f in bear do
				f.Visible = seen
			end
		end
		if seen then
			-- it blinks, slowly
			local shut = math.clamp(1 - math.abs(clock % 7 - 3.5) / 0.4, 0, 1)
			for _, lamp in lids do
				lamp.Size = UDim2.fromOffset(20, 20 - 17 * shut)
			end
		end
		local moving = s.phase == "road" or s.phase == "caught"
		bus.Position =
			UDim2.fromOffset(BUS, H - 41 + (if moving and not calm then math.abs(math.sin(clock * 9)) * -1.6 else 0))
		bus.Rotation = rock:step(dt) + (if moving and not calm then math.sin(clock * 6) * 0.7 else 0)
		if slipT < 2 then
			slipT += dt
			local a = math.clamp(slipT / 0.16, 0, 1)
			local b = math.clamp((slipT - 1.5) / 0.3, 0, 1)
			slip.Position = UDim2.fromOffset(440, 60 - 10 * a + b * 90)
			slip.Rotation = -5 + (1 - a) * 20 + b * 30
			slip.Visible = b < 1
		end
	end
	function r.destroy()
		part:Destroy()
	end
	return r
end
Route.town = Town

return Route
