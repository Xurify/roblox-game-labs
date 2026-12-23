--!strict
-- Little cloth tags that hang in the world beside the thing you can use, with the key drawn on them.
-- One shows at a time, and only for what works right now.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Client = script.Parent.Parent
local Art = require(Client.Art)
local Fleet = require(Client.Fleet)
local Motion = require(Client.Kit.Motion)
local Screen = require(Client.Kit.Screen)
local ShipCarry = require(Client.ShipCarry)
local Things = require(Client.Things)
local Look = require(script.Parent.Look)
local Notes = require(script.Parent.Notes)

local Prompts = {
	-- Swing.luau fills this in: the strongbox you could swing to right now.
	swingTarget = (nil :: any) :: (() -> Vector3?)?,
	busy = false,
	-- Guide.luau decides when leaving the lantern is worth a word.
	offerLantern = function(): boolean
		return false
	end,
}

type Tag = {
	name: string,
	frame: Frame,
	cloth: ImageLabel,
	key: ImageLabel,
	pad: string,
	label: TextLabel,
	on: boolean,
	at: Vector3?,
	pos: Vector2?,
}

local gui: ScreenGui
local tags: { [string]: Tag } = {}
local state: { [string]: any } = {}
local shown = false
local reticle: Frame
local reticleArms: { Frame } = {}

local function tag(name: string, key: string, pad: string, text: string, kind: Look.Kind): Tag
	local w = 74 + #text * 11
	local f = Look.box(gui, w, 48, nil, Vector2.new(0.5, 1))
	f.Name = "Prompt" .. name
	f.Visible = false
	local cloth = Look.panel(f, kind, w - 24, 40, UDim2.fromOffset(24, 4))
	local cap = Look.key(f, key, 44, UDim2.fromOffset(0, 24), Vector2.new(0, 0.5))
	cap.ZIndex = 3
	local label = Look.title(f, text, 25, if kind == "sail" then Art.Ink else Art.Cream)
	Look.at(label, 52, 5, w - 60, 37)
	label.ZIndex = 3
	local t: Tag =
		{ name = name, frame = f, cloth = cloth, key = cap, pad = pad, label = label, on = false, at = nil, pos = nil }
	tags[name] = t
	return t
end

function Prompts.word(name: string, text: string)
	local t = tags[name]
	if t and t.label.Text ~= text then
		t.label.Text = text
		local w = 74 + #text * 11
		t.frame.Size = UDim2.fromOffset(w, 48)
		t.cloth.Size += UDim2.fromOffset(w - 24 - (t.cloth.AbsoluteSize.X > 0 and t.cloth.Size.X.Offset or w), 0)
		t.label.Size = UDim2.fromOffset(w - 60, 37)
	end
end

-- What a tag may not hang across: your own balloon and the sign under your lantern, as boxes on the screen.
type Box = { x0: number, y0: number, x1: number, y1: number }
local solid: { Box } = {}
local solidAt = -math.huge
-- The crate the winch will take: the nearest in reach that your own hull does not hide.
local aimed: Things.Crate? = nil

function Prompts.aim(): string?
	local id = if aimed then aimed.part:GetAttribute("CrateId") else nil
	return if type(id) == "string" then id else nil
end

-- Does the hull, taken as a plain box, stand between the eye and a point?
local function behind(hull: CFrame, half: Vector3, eye: Vector3, at: Vector3): boolean
	local a, b = hull:PointToObjectSpace(eye), hull:PointToObjectSpace(at)
	local d = b - a
	local enter, leave = 0, 1
	for _, axis in { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis } do
		local from, by, r = a:Dot(axis), d:Dot(axis), half:Dot(axis)
		if math.abs(by) < 1e-4 then
			if math.abs(from) > r then
				return false
			end
		else
			local p, q = (-r - from) / by, (r - from) / by
			enter = math.max(enter, math.min(p, q))
			leave = math.min(leave, math.max(p, q))
		end
	end
	return enter < leave
end

-- A few times a second is plenty: what tags must avoid and which crate the winch is on.
local function survey(cam: Camera, here: Vector3, range: number)
	solidAt = os.clock()
	table.clear(solid)
	local own = if ShipCarry.isPiloting() then Fleet.own() else nil
	local rig = own and own.rig
	local covered: ((Vector3) -> boolean)? = nil
	if rig then
		local eye = cam.CFrame.Position
		-- Keel to rail, transom to stem.
		local deep = rig.beam * 0.42 + 0.6
		local hull = rig.root.CFrame * CFrame.new(0, (3 - deep) / 2, -4)
		local half = Vector3.new(rig.beam / 2, (3 + deep) / 2, rig.length / 2 + 5)
		covered = function(at: Vector3): boolean
			return behind(hull, half, eye, at)
		end
	end
	aimed = Things.nearest(here, range, covered) or Things.nearest(here, range + 70, covered)
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	for _, part in if rig then rig.balloon else {} do
		local cf, half = part.CFrame, part.Size * 0.46
		for _, arm in { cf.RightVector * half.X, cf.UpVector * half.Y, cf.LookVector * half.Z } :: { Vector3 } do
			for side = -1, 1, 2 do
				local p, front = cam:WorldToViewportPoint(cf.Position + arm * side)
				if front then
					x0 = math.min(x0, p.X)
					y0 = math.min(y0, p.Y)
					x1 = math.max(x1, p.X)
					y1 = math.max(y1, p.Y)
				end
			end
		end
	end
	if x1 > x0 then
		table.insert(solid, { x0 = x0, y0 = y0, x1 = x1, y1 = y1 })
	end
	local l = state.lantern
	if type(l) == "table" and l.lit then
		local hung = Vector3.new(l.x, l.y - 8.7, l.z)
		local p, front = cam:WorldToViewportPoint(hung)
		if front and p.Z < 170 then
			table.insert(solid, { x0 = p.X - 92, y0 = p.Y - 4, x1 = p.X + 92, y1 = p.Y + 42 })
		end
	end
end

-- The shortest step up or sideways that brings a tag clear.
local function aside(at: Vector2, w: number, h: number, ceiling: number, x0: number, x1: number): Vector2
	for _, b in solid do
		if at.X + w / 2 > b.x0 and at.X - w / 2 < b.x1 and at.Y > b.y0 and at.Y - h < b.y1 then
			local right, left = b.x1 + 8 + w / 2, b.x0 - 8 - w / 2
			local up = if b.y0 - 6 >= ceiling then at.Y - b.y0 + 6 else math.huge
			local over = if right + w / 2 < x1 then right - at.X else math.huge
			local back = if left - w / 2 > x0 then at.X - left else math.huge
			if up < math.huge and up <= over and up <= back then
				at = Vector2.new(at.X, b.y0 - 6)
			elseif over < math.huge and over <= back then
				at = Vector2.new(right, at.Y)
			elseif back < math.huge then
				at = Vector2.new(left, at.Y)
			end
		end
	end
	return at
end

-- Tags are smaller on a phone, where the button beside them already says the same word.
local function size(): number
	return Screen.scale() * (if UserInputService.TouchEnabled then 0.8 else 1)
end

local function set(name: string, at: Vector3?, lift: number)
	local t = tags[name]
	local cam = Workspace.CurrentCamera
	if not t or not cam then
		return
	end
	local on = at ~= nil and shown and not Prompts.busy
	if on ~= t.on then
		t.on = on
		if on then
			t.pos = nil
			t.frame.Visible = true
			local s = Motion.scaleOf(t.frame)
			s.Scale = 0.5
			Motion.spring(s, { Scale = size() }, 5, 0.55)
		else
			Motion.tween(Motion.scaleOf(t.frame), 0.12, { Scale = 0.01 })
			task.delay(0.13, function()
				if not t.on then
					t.frame.Visible = false
				end
			end)
		end
	end
	if on and at then
		local p, front = cam:WorldToViewportPoint(at + Vector3.new(0, lift, 0))
		local view = cam.ViewportSize
		local x, y = p.X, p.Y
		if not front then
			x, y = view.X - x, view.Y
		end
		-- Keep clear of the HUD pieces on the edges.
		local w, h = t.frame.Size.X.Offset * size(), t.frame.Size.Y.Offset * size()
		local ceiling = math.max(view.Y * 0.2, Notes.floor() + h + 8)
		local goal: Vector2
		if UserInputService.TouchEnabled then
			-- The thumbs own both lower corners: a tag hangs between the purse and the right-hand buttons.
			local x0, x1 = view.X * 0.275, view.X * 0.83
			local mid = math.clamp(x, x0 + w / 2, math.max(x0 + w / 2, x1 - w / 2))
			goal = aside(
				Vector2.new(mid, math.clamp(y, ceiling, math.max(ceiling, view.Y * 0.57))),
				w,
				h,
				ceiling,
				x0,
				x1 + 2
			)
		else
			goal = aside(
				Vector2.new(math.clamp(x, view.X * 0.2, view.X * 0.8), math.clamp(y, ceiling, view.Y * 0.76)),
				w,
				h,
				ceiling,
				view.X * 0.02,
				view.X * 0.98
			)
		end
		local pos = if t.pos then t.pos:Lerp(goal, 0.35) else goal
		t.pos = pos
		t.frame.Position = UDim2.fromOffset(pos.X, pos.Y + math.sin(os.clock() * 3) * 3)
	end
end

-- Four rope corners that close around the crate the winch will take.
local function buildReticle()
	reticle = Look.box(gui, 60, 60, nil, Vector2.new(0.5, 0.5))
	reticle.Name = "Reticle"
	reticle.Visible = false
	for i = 0, 3 do
		local arm =
			Look.box(reticle, 18, 18, UDim2.fromScale(i % 2, math.floor(i / 2)), Vector2.new(i % 2, math.floor(i / 2)))
		for side = 1, 2 do
			local bar = Instance.new("Frame")
			bar.BorderSizePixel = 0
			bar.BackgroundColor3 = Art.Cream
			bar.AnchorPoint = arm.AnchorPoint
			bar.Position = UDim2.fromScale(i % 2, math.floor(i / 2))
			bar.Size = if side == 1 then UDim2.new(1, 0, 0, 4) else UDim2.new(0, 4, 1, 0)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = bar
			local stroke = Instance.new("UIStroke")
			stroke.Color = Art.Ink
			stroke.Thickness = 1.5
			stroke.Transparency = 0.35
			stroke.Parent = bar
			bar.Parent = arm
			table.insert(reticleArms, bar)
		end
	end
end

local reticleSize = 120
local missed = -math.huge
local reticleShown = false
local reticleInRange: boolean? = nil
local reticleColor: Color3? = nil

-- The rope corners shake their head: nothing the winch can take from here.
function Prompts.miss()
	missed = os.clock()
end

local function stepReticle(at: Vector3?, color: Color3, inRange: boolean, dt: number)
	local cam = Workspace.CurrentCamera
	if not at or not cam or not shown or Prompts.busy then
		if reticleShown then
			reticleShown = false
			reticle.Visible = false
		end
		reticleSize = 130
		return
	end
	local p, front = cam:WorldToViewportPoint(at)
	if not front then
		if reticleShown then
			reticleShown = false
			reticle.Visible = false
		end
		return
	end
	if not reticleShown then
		reticleShown = true
		reticle.Visible = true
	end
	local goal = math.clamp(4200 / p.Z, 34, 130) * (if inRange then 1 else 1.5)
	reticleSize += (goal - reticleSize) * math.min(1, dt * 12)
	local s = reticleSize + math.sin(os.clock() * 6) * 2
	reticle.Size = UDim2.fromOffset(s, s)
	local shake = math.max(0, 1 - (os.clock() - missed) / 0.35)
	reticle.Position = UDim2.fromOffset(p.X + math.sin(shake * 22) * 12 * shake, p.Y)
	if inRange ~= reticleInRange or (inRange and color ~= reticleColor) then
		reticleInRange = inRange
		reticleColor = color
		local barColor = if inRange then color:Lerp(Art.Cream, 0.25) else Art.Cream
		local barAlpha = if inRange then 0 else 0.45
		for _, bar in reticleArms do
			bar.BackgroundColor3 = barColor
			bar.BackgroundTransparency = barAlpha
		end
	end
end

function Prompts.update(s: { [string]: any })
	state = s
end

function Prompts.show(on: boolean)
	shown = on
end

function Prompts.start()
	gui = Screen.layer("CloudwrightPrompts", 5)
	buildReticle()
	tag("Grapple", "F", "X", "Grapple", "teal")
	tag("Swing", "G", "R1", "Swing to the strongbox", "red")
	tag("Bell", "B", "▲", "Ring the bell", "red")
	tag("Helm", "E", "Y", "Take the helm", "teal")
	tag("Lantern", "L", "L1", "Leave your lantern", "sail")
	tag("Patch", "P", "◀", "Patch the hull", "red")
	local onPad = false
	local function recap()
		local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
		if pad == onPad then
			return
		end
		onPad = pad
		for _, t in tags do
			local label = t.key:FindFirstChildWhichIsA("TextLabel")
			if label then
				local old = label.Text
				label.Text = t.pad
				t.pad = old
			end
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(recap)
	recap()
	local touch = UserInputService.TouchEnabled
	for _, t in tags do
		t.key.Visible = not touch
	end
	local wasHidden = false
	RunService.PreRender:Connect(function(dt)
		if not shown or Prompts.busy then
			if not wasHidden then
				wasHidden = true
				for name in tags do
					set(name, nil, 0)
				end
				stepReticle(nil, Art.Cream, false, dt)
			end
			return
		end
		wasHidden = false
		local ship = ShipCarry.read()
		local root = ShipCarry.getOwnShipRoot()
		if not ship or not root then
			for name in tags do
				set(name, nil, 0)
			end
			stepReticle(nil, Art.Cream, false, dt)
			return
		end
		local here = ship.Position
		local piloting = ShipCarry.isPiloting()
		local range = (tonumber(state.winchRange) or 70) + 14
		local full = (tonumber(state.holdCount) or 0) >= (tonumber(state.cargoMax) or 8)
		local cam = Workspace.CurrentCamera
		if cam and os.clock() - solidAt > 0.1 then
			survey(cam, here, range)
		end
		local crate = if aimed and not aimed.hidden and aimed.part.Parent then aimed else nil
		local inRange = crate ~= nil and (crate.part.Position - here).Magnitude <= range
		local dockAt: Vector3? = nil
		if state.canDock and (tonumber(state.holdCount) or 0) > 0 then
			for _, dock in Config.World.Docks :: { any } do
				local at = Vector3.new(dock.pos[1], dock.pos[2], dock.pos[3])
				if (at - here).Magnitude < 150 then
					dockAt = at + Vector3.new(0, 14, 0)
				end
			end
		end
		local swing = if Prompts.swingTarget and not dockAt then (Prompts.swingTarget :: any)() else nil
		local breach = (tonumber(state.breaches) or 0) > 0
		if full then
			swing = nil
		end
		set("Bell", dockAt, 6)
		set("Swing", swing, 8)
		-- The lantern: offered beside a wreck or an isle worth coming back to, and beside the light itself.
		local l = state.lantern
		local lightAt: Vector3? = nil
		if type(l) == "table" and piloting and not swing and not dockAt then
			local away = if l.lit then (Vector3.new(l.x, l.y, l.z) - here).Magnitude else math.huge
			if l.near and away < Config.Lantern.Take and (tonumber(l.crates) or 0) > 0 then
				lightAt = Vector3.new(l.x, l.y + 6, l.z)
				Prompts.word("Lantern", "Take it in")
			elseif l.lit ~= true and l.clear and (tonumber(state.tutorial) or 0) > 0 and Prompts.offerLantern() then
				-- Off the starboard rail, so the sky over the bow stays open.
				lightAt = (root.CFrame * CFrame.new(16, -3, 2)).Position
				Prompts.word("Lantern", "Leave your lantern")
			end
		end
		local taken = dockAt ~= nil or swing ~= nil
		local mend = breach and not taken
		taken = taken or mend
		set("Lantern", if taken then nil else lightAt, 4)
		taken = taken or lightAt ~= nil
		set("Patch", if mend then (root.CFrame * CFrame.new(0, 6, 0)).Position else nil, 0)
		set("Helm", if piloting then nil else (root.CFrame * CFrame.new(0, 7, 10)).Position, 0)
		local target = if crate and not full and not dockAt then crate.part.Position else nil
		-- The key only needs teaching early on; after that the rope corners say it all.
		local teach = inRange and (tonumber(state.tutorial) or 0) < 1 or (inRange and (tonumber(state.rank) or 1) <= 2)
		-- Only one tag hangs in the sky at a time; reeling a crate in is the smallest offer.
		if taken then
			teach = false
		end
		-- A tag with nothing under it reads as a mistake: it goes when the crate leaves the picture.
		if teach and target and cam then
			local p, front = cam:WorldToViewportPoint(target)
			local v = cam.ViewportSize
			teach = front and p.X > v.X * 0.04 and p.X < v.X * 0.96 and p.Y > 0 and p.Y < v.Y * 0.97
			-- Nor does it hang across the sign over your own lantern.
			if teach and type(l) == "table" and l.lit then
				local sign, ahead = cam:WorldToViewportPoint(Vector3.new(l.x, l.y - 9, l.z))
				local at = cam:WorldToViewportPoint(target + Vector3.new(0, 5, 0))
				teach = not (ahead and math.abs(sign.X - at.X) < 270 and math.abs(sign.Y - at.Y) < 80)
			end
		end
		set("Grapple", if teach and piloting then target else nil, 5)
		stepReticle(target, if crate then crate.color else Art.Cream, inRange, dt)
	end)
end

return Prompts
