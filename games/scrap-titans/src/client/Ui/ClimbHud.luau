--!strict
-- The climb on screen: your paper doll with your height, the foe's name and health, five pips, one hint.
-- One message at a time. Everything else that a team fight shows stays away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Clear = require(script.Parent.Clear)
local Cab = require(ReplicatedStorage.Shared.Sim.Cab)
local CameraDrive = require(script.Parent.Parent.CameraDrive)
local Doll = require(script.Parent.Doll)
local Fx = require(script.Parent.Parent.Fx)
local Hud = require(script.Parent.Hud)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Rig = require(script.Parent.Parent.Mech.Rig)
local Rules = require(ReplicatedStorage.Shared.Sim.Climb)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Screen = require(script.Parent.Parent.Kit.Screen)

local ClimbHud = {}
ClimbHud.OnTold = nil :: (() -> ())?
ClimbHud.OnLeave = nil :: (() -> ())?
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center

local gui: ScreenGui
local doll: Doll.Live
local on = false
local parts: { [string]: any } = {}
local pips: { Frame } = {}
local state = { height = Rules.Start, rung = 0, wrecks = 0, best = 0, first = false, foe = 0, torn = false, bolts = 0 }
local fired, walked = false, false
local test = false -- in the test area: no ladder, no prizes, no hints
local away = false -- you lost and climb out: the screen is empty but for you
local told, telling, foeAt = false, false, 0
local prize: Highlight

local function metres(n: number): string
	return string.format("%.1f m", n)
end

local function paintOf(rung: number): Color3
	local p = Defs.paint(Rules.foe(math.max(1, rung), 0, 0.5).paint)
	return if p then Defs.color(p.color) else Art.Red
end

local leave: any
local askedAt = -9
local function askLeave()
	if not on then
		return
	end
	if test or os.clock() - askedAt < 3 then
		askedAt = -9
		local cb = ClimbHud.OnLeave
		if cb then
			cb()
		end
		return
	end
	askedAt = os.clock()
	leave.label.Text = "LEAVE? PRESS AGAIN"
	leave.root.Size = UDim2.fromOffset(250, 46)
	task.delay(3, function()
		leave.label.Text = "GARAGE"
		leave.root.Size = UDim2.fromOffset(150, 46)
	end)
end

local function build()
	-- bottom left: you
	local c =
		Box.cluster(gui, Vector2.new(0, 1), UDim2.new(0, 22, 1, -20), 300, 330, 0.5, UDim2.fromOffset(22, 62 + 165))
	local me = Box.frame(c, { name = "Me" })
	Box.panel(me, "blueprint", { pos = UDim2.fromOffset(0, 34), size = UDim2.fromOffset(250, 296), rot = -1.5 })
	parts.me = me
	local sheet = Box.frame(me, { pos = UDim2.fromOffset(0, 34), size = UDim2.fromOffset(250, 296), rot = -1.5 })
	Box.texture(sheet, "grid", 16)
	doll = Doll.live(me, {
		pos = UDim2.fromOffset(-6, 4),
		size = UDim2.fromOffset(262, 250),
		yaw = 202, -- from the front: you, in your own machine
		pitch = 10,
		zoom = 1,
		ambient = rgb(150, 156, 190),
		real = true,
		z = 3,
	})
	parts.hull = Box.bar(me, {
		pos = UDim2.fromOffset(18, 238),
		size = UDim2.fromOffset(214, 16),
		z = 5,
		name = "Hull",
	}, Art.Yellow)
	parts.height = Box.title(me, {
		text = metres(Rules.Start),
		px = 58,
		color = Art.Yellow,
		pos = UDim2.fromOffset(12, 252),
		size = UDim2.fromOffset(226, 64),
		x = C,
		z = 5,
		name = "Height",
	})
	-- top centre: him, and the ladder
	local top = Box.cluster(gui, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 14), 560, 110, 0.6)
	local foe = Box.frame(top, { name = "Foe", size = UDim2.fromOffset(560, 74) })
	parts.foe = foe
	parts.name = Box.title(foe, {
		text = "",
		px = 40,
		color = Art.White,
		x = C,
		anchor = Vector2.new(0.5, 0),
		pos = UDim2.fromScale(0.5, 0),
		size = UDim2.fromOffset(560, 48),
		hug = true,
		z = 3,
		name = "FoeName",
	})
	parts.bar = Box.bar(foe, {
		anchor = Vector2.new(0.5, 0),
		pos = UDim2.new(0.5, 0, 0, 50),
		size = UDim2.fromOffset(440, 20),
		name = "FoeBar",
	}, Art.Red)
	foe.Visible = false
	local row = Box.frame(top, {
		name = "Pips",
		anchor = Vector2.new(0.5, 0),
		pos = UDim2.new(0.5, 0, 0, 78),
		size = UDim2.fromOffset(5 * 40, 22),
	})
	parts.pips = row
	for i = 1, Rules.Rungs do
		-- Each rung is a little larger than the last, like the foes.
		local s = 12 + i * 2
		local p = Box.frame(row, {
			anchor = Vector2.new(0.5, 0.5),
			pos = UDim2.new(0, i * 40 - 20, 0.5, 0),
			size = UDim2.fromOffset(s, s),
			rot = 45,
		}, rgb(44, 46, 58))
		Box.outline(p, 3)
		pips[i] = p
	end
	-- the way home, asked twice because the parts of this climb stay behind
	local out = Box.cluster(gui, Vector2.zero, UDim2.fromOffset(112, 10), 250, 50, 0.8)
	parts.out = out
	table.insert(Clear.Fixed, me)
	table.insert(Clear.Fixed, foe)
	leave = Box.button(out, {
		text = "GARAGE",
		px = 22,
		color = "cream",
		key = "G",
		size = UDim2.fromOffset(150, 46),
		name = "Leave",
		click = askLeave,
	})
	prize = Instance.new("Highlight")
	prize.FillColor = Art.Yellow
	prize.FillTransparency = 0.7
	prize.OutlineColor = Art.Yellow
	prize.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	prize.Enabled = false
	prize.Parent = gui
end

local function showPips()
	for i, p in pips do
		p.BackgroundColor3 = if i <= state.wrecks
			then paintOf(i)
			elseif i == state.rung then Art.White
			else rgb(44, 46, 58)
	end
end

local shownHeight = Rules.Start
local function setHeight(h: number, instant: boolean?)
	local label = parts.height :: TextLabel
	if instant then
		label.Text = metres(h)
	elseif h ~= shownHeight then
		Motion.count(label, shownHeight, h, if h > shownHeight then 0.7 else 0.25, metres)
		Motion.pop(label, if h > shownHeight then 0.5 else 0.2)
	end
	label.TextColor3 = if not instant and h < shownHeight - 0.01 then Art.Red else Art.Yellow
	shownHeight = h
end

-- Torn parts still lying about; the nearest one is the one the key takes.
local function nearestPrize(pos: Vector3): (Model?, number)
	local debris = if test then nil else workspace:FindFirstChild("Debris")
	local best: Model? = nil
	local gap = Rules.Reach + state.height
	for _, c in if debris then debris:GetChildren() else {} do
		if c:IsA("Model") and c:GetAttribute("Stay") and c:GetAttribute("BoltTo") == nil and c.PrimaryPart then
			local d = (c.PrimaryPart.Position - pos).Magnitude
			if d < gap then
				best, gap = c, d
			end
		end
	end
	return best, gap
end

-- The highlight has to sit on the drawn parts, not on the server's invisible boxes.
local heldFor: Model? = nil
local glowBox: Model? = nil
local function mark(limb: Model?)
	if limb == heldFor then
		return
	end
	heldFor = limb
	if glowBox then
		-- hand the shells back before the box goes
		for _, m in glowBox:GetChildren() do
			local rig = Rig.get(m:GetAttribute("RigId") :: number?)
			m.Parent = if rig then rig.folder else nil
		end
		glowBox:Destroy()
		glowBox = nil
	end
	prize.Enabled = limb ~= nil
	if limb == nil then
		return
	end
	local box = Instance.new("Model")
	box.Name = "Prize"
	for id, rig in Rig.All do
		for _, s in rig.shells do
			if s.free and s.part.Parent == limb then
				s.mesh:SetAttribute("RigId", id)
				s.mesh.Parent = box
			end
		end
	end
	box.Parent = workspace
	glowBox = box
	prize.Adornee = box
end

local slow = 0
local function step(dt: number)
	if not on then
		return
	end
	slow += dt
	if slow < 0.1 then
		return
	end
	slow = 0
	local m = CameraDrive.myMech()
	local own = Rig.get(if m then m:GetAttribute("Id") :: number? else nil)
	-- The dashboard has your hull and your height on it, so the card with both stays out of that view.
	local inside = own ~= nil and own.inside
	if away then
		mark(nil)
		return
	end
	if parts.me.Visible == inside then
		parts.me.Visible = not inside
		Hud.raise(inside)
	end
	local id = if m then m:GetAttribute("Id") :: number? else nil
	local rig = Rig.get(id)
	doll.watch(id)
	if not inside then
		doll.step(nil)
	end
	local hull = if m then (m:GetAttribute("Health") :: number?) or 1 else 0
	parts.hull.set(hull)
	parts.hull.color(if hull < 0.35 then Art.Red else Art.Yellow)
	local foe = Rig.get(state.foe)
	local limbLeft = 1
	if foe and foe.model.Parent then
		parts.bar.set((foe.model:GetAttribute("Health") :: number?) or 1)
		for _, p in foe.parts do
			if p.Parent == foe.model and p:GetAttribute("Socket") == "armR" then
				limbLeft = math.min(limbLeft, (((p:GetAttribute("Hp") :: number?) or 1) - 0.5) * 2)
			end
		end
	end
	if rig == nil then
		mark(nil)
		Hud.coach({}, "")
		return
	end
	walked = walked or rig.vel.Magnitude > 6
	fired = fired or CameraDrive.Firing
	local limb = nearestPrize(rig.pos)
	mark(limb)
	Hud.bolt(limb ~= nil)
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	if limb then
		Hud.coach(if touch then {} else { "E" }, "BOLT IT ON")
	elseif state.first and state.bolts == 0 and not state.torn and foe then
		if not fired then
			Hud.coach(
				if touch then {} else { "CLICK" },
				if touch then "HOLD FIRE ON HIS BIG ARM" else "HOLD TO SHOOT HIS BIG ARM"
			)
		elseif limbLeft < 0.6 then
			Hud.coach({}, "KEEP GOING, IT'S COMING OFF")
		else
			Hud.coach({}, "SHOOT THE BLUE ARM")
		end
	elseif state.first and not walked and state.bolts == 0 then
		Hud.coach(if touch then {} else { "W", "A", "S", "D" }, if touch then "PUSH THE STICK TO WALK" else "WALK")
	elseif Cab.hint(told, state.rung, os.clock() - foeAt - Rules.Drop, inside, foe == nil) then
		telling = true
		Hud.coach(if touch then {} else { "V" }, if touch then "TAP VIEW TO SIT INSIDE" else "SIT IN THE COCKPIT")
	else
		if telling then
			-- Said once, ever.
			telling, told = false, true
			if ClimbHud.OnTold then
				ClimbHud.OnTold()
			end
		end
		Hud.coach({}, "")
	end
end

-- News from the server. Each event says at most one thing.
function ClimbHud.update(p: { [string]: any })
	local event = tostring(p.event)
	state.rung = tonumber(p.rung) or state.rung
	state.wrecks = tonumber(p.wrecks) or state.wrecks
	state.best = tonumber(p.best) or 0
	state.first = p.first == true
	state.foe = tonumber(p.foe) or 0
	state.height = tonumber(p.height) or state.height
	showPips()
	if event == "start" then
		test = p.test == true
		parts.pips.Visible = not test
		state.bolts = 0
		told = p.told == true
		CameraDrive.setView(p.view == "in")
		setHeight(state.height, true)
		shownHeight = state.height
		parts.foe.Visible = false
	elseif event == "foe" then
		foeAt = os.clock()
		parts.name.Text = `{p.name}  {math.floor((tonumber(p.tall) or 0) + 0.5)} m`
		parts.name.TextColor3 = paintOf(state.rung):Lerp(Art.White, 0.35)
		parts.bar.color(paintOf(state.rung))
		parts.bar.set(1, true)
		parts.foe.Visible = true
		Motion.enter(parts.foe, 0.6, 4, 0.6)
		local line = tostring(p.line)
		task.delay(Rules.Drop + 0.15, function()
			if on and state.foe == tonumber(p.foe) then
				Hud.stamp(line, Art.White, false, true, 2.4)
			end
		end)
	elseif event == "torn" then
		if p.own then
			Hud.stamp(`YOUR {p.loot} IS OFF`, Art.Red, false, true)
		else
			Hud.stamp("RIPPED IT OFF!", Art.Yellow, true, true)
			state.torn = true
		end
		Fx.tear(p.own == true)
	elseif event == "bolt" then
		state.bolts += 1
		setHeight(state.height)
		Hud.stamp(if p.back then "BACK ON" else metres(state.height), Art.Yellow, not p.back, true)
	elseif event == "shrunk" then
		setHeight(state.height)
	elseif event == "lost" then
		away = true
		for _, name in { "me", "foe", "pips", "out" } do
			parts[name].Visible = false
		end
		Hud.hush(true)
	elseif event == "wreck" then
		parts.bar.set(0)
		task.delay(0.5, function()
			parts.foe.Visible = false
		end)
	end
end

-- The number on the card, outside a climb.
function ClimbHud.tall(height: number)
	state.height = height
	setHeight(height)
end

function ClimbHud.show(v: boolean)
	on = v
	gui.Enabled = v
	if v then
		fired, walked = false, false
		if away then
			away = false
			parts.me.Visible, parts.out.Visible, parts.pips.Visible = true, true, not test
		end
	else
		mark(nil)
		doll.watch(nil)
	end
end

function ClimbHud.init()
	gui = Screen.layer("Climb", 11)
	gui.Enabled = false
	build()
	RunService.RenderStepped:Connect(step)
	UserInputService.InputBegan:Connect(function(io: InputObject, typed: boolean)
		if not typed and io.KeyCode == Enum.KeyCode.G then
			askLeave()
		end
	end)
end

return ClimbHud
