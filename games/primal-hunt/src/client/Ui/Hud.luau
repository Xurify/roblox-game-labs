--!strict
-- The hunt, worn at the edges of sight: your mask and blood, the beast's hide, the tools in your hands.
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Cues = require(script.Parent.Cues)
local Input = require(Client.Input)
local Motion = require(Client.Kit.Motion)
local Pointer = require(script.Parent.Pointer)
local Portrait = require(script.Parent.Portrait)
local Scene = require(Client.World.Scene)
local Sfx = require(Client.Kit.Sfx)
local Sound = require(Client.Sound)
local State = require(Client.State)
local View = require(Client.View.Camera)

local Hud = {}
local U, V = UDim2.new, Vector2.new
local O, S = UDim2.fromOffset, UDim2.fromScale
local MID = V(0.5, 0.5)

local ICON = {
	Harpoon = "harpoon",
	Dome = "cage",
	Heal = "heal",
	Shield = "shield",
	Orbital = "skyfall",
	Guard = "guard",
	Claw = "claw",
	Breath = "breath",
	Pounce = "pounce",
	Burrow = "burrow",
	Stealth = "prowl",
}
local ROLE = {
	Snarer = Color3.fromHex("C98A3A"),
	Mender = Color3.fromHex("4FA58A"),
	Warden = Color3.fromHex("4C7FA0"),
	Striker = Color3.fromHex("C4532F"),
}

local canvas: Frame
local shown = false
local kitFor = ""

---------------------------------------------------------------- me

local me = {} :: { [string]: any }
local function buildMe()
	local root = Brush.box(canvas, { size = O(480, 132), pos = U(0, 26, 1, -20), anchor = V(0, 1) }, "Me")
	me.root = root
	me.back = Brush.art(root, "daub", { size = O(146, 146), pos = O(64, 66), anchor = MID }, Brush.Soot, 0.15)
	me.paint = Brush.art(root, "daub", { size = O(122, 122), pos = O(64, 66), anchor = MID, z = 2 }, Brush.Blood)
	me.face = Brush.box(root, { size = O(128, 128), pos = O(64, 62), anchor = MID, z = 3 }, "Face")
	me.blood = Brush.bar(root, { size = O(344, 52), pos = O(120, 34), z = 2 }, Brush.Blood)
	me.count = Brush.text(
		root,
		"",
		{ size = O(150, 48), pos = O(146, 33), z = 5 },
		{ size = 40, face = Brush.Heavy, outline = 2 }
	)
	me.fuel = Brush.bar(root, { size = O(286, 20), pos = O(130, 88), z = 2 }, Brush.Amber, "long")
	me.fuelWord = Brush.text(
		root,
		"",
		{ size = O(300, 34), pos = O(136, 104), z = 3 },
		{ size = 29, face = Brush.Strong, outline = 2 }
	)
end

---------------------------------------------------------------- the pack (or, for the beast, the prey)

local pack: { [string]: any } = {}
local packRow: Frame
local function mate(id: string, role: string): any
	local root = Brush.box(packRow, { size = O(86, 104) }, "Mate")
	local paint = Brush.art(
		root,
		"daub",
		{ size = O(80, 80), pos = O(43, 40), anchor = MID },
		(ROLE :: any)[role] or Brush.Blood,
		0.1
	)
	local face = Brush.box(root, { size = O(74, 74), pos = O(43, 38), anchor = MID, z = 2 }, "Face")
	local view = Portrait.show(face, Portrait.mask(role), { yaw = 166, pitch = 4, zoom = 1.12 })
	local skull = Brush.art(root, "skull", { size = O(46, 46), pos = O(43, 38), anchor = MID, z = 4 }, Brush.Bone)
	skull.Visible = false
	local bar = Brush.bar(root, { size = O(80, 16), pos = O(3, 82), z = 3 }, Brush.Bone, "long")
	Motion.enter(root, 0.5, 4, 0.6)
	return {
		root = root,
		paint = paint,
		view = view,
		skull = skull,
		bar = bar,
		hp = 1,
		id = id,
		color = (ROLE :: any)[role],
	}
end

---------------------------------------------------------------- the hide

local hide = {} :: { [string]: any }
local function buildHide(species: string)
	if hide.root then
		hide.root:Destroy()
	end
	local root = Brush.box(canvas, { size = O(620, 128), pos = U(0.5, 0, 0, 10), anchor = V(0.5, 0) }, "Hide")
	hide.root, hide.species = root, species
	local art = if species == "Gloomwing" then "beastWing" else "beast"
	local mine = State.side == "monster"
	Brush.art(root, "daub", { size = O(560, 150), pos = S(0.5, 0.42), anchor = MID, z = 0 }, Brush.Soot, 0.62)
	hide.blood = Brush.bar(
		root,
		{ size = O(440, 96), pos = U(0.5, 0, 0, 0), anchor = V(0.5, 0), z = 2 },
		if mine then Brush.Amber else Brush.Blood,
		art,
		Brush.Soot,
		0.1
	)
	hide.armor =
		Brush.bar(root, { size = O(330, 14), pos = U(0.5, 0, 0, 94), anchor = V(0.5, 0), z = 3 }, Brush.Bone, "long")
	hide.name = Brush.text(
		root,
		"",
		{ size = O(400, 38), pos = U(0.5, 0, 0, 104), anchor = V(0.5, 0), z = 3 },
		{ size = 40, face = Brush.Display, align = "center", outline = 2 }
	)
	hide.claws = {}
	for i = 1, 3 do
		local x = 536 + (i - 1) * 26
		Brush.art(root, "slash", { size = O(46, 74), pos = O(x, 44), anchor = MID, z = 2 }, Brush.Soot, 0.25)
		hide.claws[i] =
			Brush.art(root, "slash", { size = O(46, 74), pos = O(x, 42), anchor = MID, z = 3 }, Brush.Blood, 1)
	end
	hide.clock = Brush.text(
		root,
		"",
		{ size = O(120, 48), pos = O(-34, 22), z = 3 },
		{ size = 42, face = Brush.Display, align = "right", outline = 2 }
	)
	hide.stage = 0
end

---------------------------------------------------------------- the tools

type Slot = {
	root: Frame,
	icon: ImageLabel,
	count: TextLabel,
	wipe: UIGradient,
	name: string,
	was: number,
	ring: ImageLabel,
}
local tools: Frame
local slots: { Slot } = {}
local thumbs: { Instance } = {}

local function slot(s: any, at: UDim2, size: number)
	local root = Brush.box(tools, { size = O(size, size), pos = at, anchor = MID }, s.id)
	Brush.art(root, "daub", { size = S(1.2, 1.2), pos = S(0.5, 0.52), anchor = MID }, Brush.Soot, 0.12)
	local dim = Brush.art(root, "ring", { z = 2 }, Brush.Faded, 0.2)
	dim.Name = "Dim"
	local ring = Brush.art(root, "ring", { z = 3 }, Brush.Bone)
	local wipe = Instance.new("UIGradient")
	wipe.Rotation = -90
	wipe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.49, 0),
		NumberSequenceKeypoint.new(0.51, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	wipe.Offset = V(0, -0.5)
	wipe.Parent = ring
	local icon = Brush.art(
		root,
		(ICON :: any)[s.id] or "claw",
		{ size = S(0.62, 0.62), pos = S(0.5, 0.5), anchor = MID, z = 4 },
		Brush.Bone
	)
	local count = Brush.text(
		root,
		"",
		{ z = 6 },
		{ size = size * 0.46, face = Brush.Heavy, align = "center", outline = 2 }
	)
	Brush.key(root, s.key, { pos = S(0.5, 1.02), anchor = MID, z = 7 }, 32, s.pad)
	local hit = Instance.new("TextButton")
	hit.Name = s.id
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = S(1.1, 1.1)
	hit.Position = S(0.5, 0.5)
	hit.AnchorPoint = MID
	hit.ZIndex = 8
	hit.Parent = root
	hit.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			Input.use(s.id)
		end
	end)
	table.insert(slots, { root = root, icon = icon, count = count, wipe = wipe, name = s.id, was = 0, ring = ring })
end

local function thumb(name: string, icon: string, at: UDim2, size: number, color: Color3, down: (boolean) -> ())
	local b = Instance.new("ImageButton")
	b.Name = name
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.ImageTransparency = 1
	b.Size = O(size, size)
	b.Position = at
	b.AnchorPoint = MID
	b.Parent = tools
	Brush.art(b, "daub", { size = S(1.16, 1.16), pos = S(0.5, 0.53), anchor = MID }, Brush.Soot, 0.2)
	Brush.art(b, "daub", { z = 2 }, color, 0.06)
	Brush.art(b, icon, { size = S(0.56, 0.56), pos = S(0.5, 0.5), anchor = MID, z = 3 }, Brush.Bone)
	b.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			Motion.spring(Motion.scaleOf(b), { Scale = 0.88 }, 8, 0.8)
			down(true)
		end
	end)
	b.InputEnded:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.Touch then
			Motion.spring(Motion.scaleOf(b), { Scale = 1 }, 5, 0.5)
			down(false)
		end
	end)
	table.insert(thumbs, b)
end

local function buildTools()
	local touch = Input.device == "touch"
	local key = State.side .. State.role .. tostring(touch)
	if key == kitFor then
		return
	end
	kitFor = key
	tools:ClearAllChildren()
	table.clear(slots)
	table.clear(thumbs)
	local list = Input.slots()
	if not touch then
		local size = 92
		for i, s in list do
			slot(s, U(1, -72 - (#list - i) * 116, 1, -82), size)
		end
		return
	end
	local hunter = State.side == "hunter"
	thumb("Fire", if hunter then "target" else "claw", U(1, -214, 1, -118), 150, Brush.Blood, Input.trigger)
	if hunter then
		thumb("Jump", "jet", U(1, -78, 1, -78), 108, Brush.Amber:Lerp(Brush.Faded, 0.35), function(on: boolean)
			Input.jump(on)
		end)
	end
	local arc = { O(-78, -206), O(-190, -262), O(-318, -218), O(-352, -92) }
	local n = 0
	for _, s in list do
		if s.id ~= "Claw" then
			n += 1
			local a = arc[n]
			slot(s, U(1, a.X.Offset, 1, a.Y.Offset), 96)
		end
	end
end

---------------------------------------------------------------- the middle: aim, hit marks, one prompt

local aim = {} :: { [string]: any }
local function buildAim()
	local root = Brush.box(canvas, { size = O(60, 60), pos = S(0.5, 0.5), anchor = MID }, "Aim")
	aim.root = root
	local dot = Brush.box(root, { size = O(6, 6), pos = S(0.5, 0.5), anchor = MID, z = 3 }, "Dot")
	dot.BackgroundTransparency = 0
	dot.BackgroundColor3 = Brush.Bone
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = dot
	local line = Instance.new("UIStroke")
	line.Color = Brush.Soot
	line.Thickness = 1.5
	line.Transparency = 0.3
	line.Parent = dot
	aim.dot = dot
	aim.fangs = {}
	for i = 0, 3 do
		local hold = Brush.box(root, { size = O(60, 60), pos = S(0.5, 0.5), anchor = MID, z = 2 }, "Fang")
		hold.Rotation = 45 + i * 90
		local f = Brush.box(hold, { size = O(3, 13), pos = U(0.5, 0, 0.5, -22), anchor = V(0.5, 1) }, "Edge")
		f.BackgroundTransparency = 0.15
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Brush.Bone
		aim.fangs[i + 1] = f
	end
	aim.gap = 22
	aim.hot = 0
end

local ask = {} :: { [string]: any }
local function buildAsk()
	local root = Brush.box(canvas, { size = O(480, 86), pos = U(0.5, 0, 1, -196), anchor = MID }, "Ask")
	root.Visible = false
	Brush.art(root, "stroke", {}, Brush.Soot, 0.12)
	local row = Brush.box(root, { z = 2 })
	Brush.line(row, 14, false, "center")
	ask.root, ask.row = root, row
	ask.what = ""
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.Name = "AskTouch"
	hit.BackgroundTransparency = 1
	hit.Size = S(1, 1)
	hit.ZIndex = 5
	hit.Parent = root
	local function press()
		local act: (() -> ())? = ask.act
		if act then
			act()
		end
	end
	hit.Activated:Connect(function()
		if Input.device == "touch" then
			press()
		end
	end)
	ask.set = function(key: string?, words: string?, icon: string?, act: (() -> ())?)
		local id = (key or "") .. (words or "") .. Input.device
		if words == nil then
			id = ""
		end
		if id == ask.what then
			return
		end
		ask.what = id
		ask.act = act
		if words == nil then
			root.Visible = false
			return
		end
		for _, c in row:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		if key then
			Brush.key(row, key, {}, 50)
		end
		if icon and (key == nil or Input.device == "touch") then
			Brush.art(row, icon, { size = O(50, 50) }, Brush.Amber)
		end
		local t = Brush.text(row, words, { size = O(0, 78) }, { size = 42, face = Brush.Display })
		t.AutomaticSize = Enum.AutomaticSize.X
		root.Visible = true
		Motion.enter(root, 0.75, 4.5, 0.6)
		Sfx.play("tap", { pitch = 0.8, vol = 0.5 })
	end
end

---------------------------------------------------------------- reading the hunt

local marks = {} :: { [string]: any }
local lastHp = 0
local heat = 0

local function read(snap: any)
	if not shown then
		return
	end
	local mine = State.mine()
	local m = if State.side == "monster" then mine else State.monster()
	if m and hide.species ~= m.species then
		buildHide(m.species)
	end
	buildTools()

	-- me
	if mine then
		local role = State.role
		if me.role ~= role .. State.side then
			me.role = role .. State.side
			me.face:ClearAllChildren()
			if State.side == "monster" then
				Portrait.show(me.face, Portrait.beast(role, mine.stage), { yaw = 40, pitch = 8, zoom = 1.25 })
				me.paint.ImageColor3 = Brush.Faded
			else
				Portrait.show(me.face, Portrait.mask(role), { yaw = 194, pitch = 4, zoom = 1.12 })
				me.paint.ImageColor3 = (ROLE :: any)[role] or Brush.Blood
			end
			lastHp = mine.hp
			me.blood.set(mine.hp / mine.maxHp, true)
		end
		if State.side == "hunter" then
			me.blood.set(mine.hp / mine.maxHp)
			me.fuel.set(State.fuel / 100)
			local low = mine.hp / mine.maxHp < 0.35
			me.blood.color(if low then Color3.fromHex("FF7A4F") else Brush.Blood)
			local words = ""
			if mine.shield then
				words = "Shielded"
			end
			me.fuelWord.Text = words
			if low and mine.state == "up" then
				Cues.mood(Brush.Blood, 0.55)
			elseif me.low then
				Cues.mood(Brush.Soot, 1)
			end
			me.low = low
		else
			me.blood.set(mine.evo / math.max(1, mine.evoNeed))
			me.blood.color(Brush.Glow:Lerp(Brush.Faded, 0.25))
			me.fuel.root.Visible = false
			me.fuelWord.Position = O(136, 88)
			me.fuelWord.Text = if mine.stage >= 3
				then "Titan"
				elseif mine.canEvolve then "Ready to shed your skin"
				else "Eat to grow"
		end
		local n = if State.side == "hunter" then math.ceil(mine.hp) else math.floor(mine.evo)
		if me.n ~= n then
			me.n = n
			me.count.Text = tostring(n)
		end
		if mine.hp < lastHp - 1 then
			local hurt = (lastHp - mine.hp) / mine.maxHp
			Cues.sting(Brush.Blood, math.clamp(0.3 + hurt * 3, 0.3, 0.85))
			Motion.impulse(me.root, "Position", U(0, -260 * math.min(1, 0.3 + hurt * 4), 0, 0), 6, 0.35)
			Motion.shake(math.clamp(hurt * 2.4, 0.08, 0.5))
			Sfx.play("hit", { power = math.clamp(0.35 + hurt * 4, 0.35, 1) })
		end
		lastHp = mine.hp
	end

	-- the pack
	local seen: { [string]: boolean } = {}
	for _, h in snap.hunters do
		if h.id ~= State.actorId then
			seen[h.id] = true
			local p = pack[h.id]
			if not p then
				p = mate(h.id, h.role)
				pack[h.id] = p
			end
			local k = h.hp / h.maxHp
			if k < p.hp - 0.03 then
				Motion.impulse(Motion.scaleOf(p.root), "Scale", -4, 5, 0.4)
			end
			p.hp = k
			p.bar.set(k)
			local up = h.state == "up"
			p.skull.Visible = not up
			p.view.ImageTransparency = if up then 0 else 0.6
			p.paint.ImageColor3 = if up then p.color else Brush.Soot
		end
	end
	for id, p in pack do
		if not seen[id] then
			p.root:Destroy()
			pack[id] = nil
		end
	end

	-- the hide
	if m and hide.root then
		hide.blood.set(m.hp / m.maxHp)
		hide.armor.set((m.armor or 0) / math.max(1, m.maxArmor or 1))
		local words = m.name or ((if m.mutation then m.mutation .. " " else "") .. m.species)
		if m.evolving then
			words = "It is changing"
		elseif m.staggered then
			words = "Staggered"
		elseif m.trapped then
			words = "Caged"
		elseif m.slowed then
			words = "Speared"
		end
		if hide.name.Text ~= words then
			hide.name.Text = words
			hide.name.TextColor3 = if m.staggered
					or m.trapped
					or m.slowed
					or m.evolving
				then Brush.Amber
				elseif m.mutation then Cast.mutationColor(m.mutation)
				else Brush.Bone
			local plate: GuiObject = hide.name
			Motion.pop(plate, 0.6)
		end
		for i, c in hide.claws do
			local full = i <= m.stage
			local near = i == m.stage + 1 and (m.evo / math.max(1, m.evoNeed)) or 0
			c.ImageTransparency = if full then 0 elseif near > 0 then 1 - near * 0.75 else 1
			c.ImageColor3 = if full then Brush.Blood else Brush.Amber
		end
		if m.stage ~= hide.stage then
			if hide.stage > 0 then
				Motion.impulse(Motion.scaleOf((hide :: any).root), "Scale", 8, 4, 0.4)
			end
			hide.stage = m.stage
		end
		local left = math.max(0, (snap.timeCap or 720) - (snap.now or 0))
		hide.clock.Text = Brush.time(left)
		hide.clock.TextColor3 = if left < 60 then Brush.Blood else Brush.Bone
	end

	-- what the drums say
	local away = 999
	if m and State.side == "hunter" then
		away = (Scene.at(m.x, m.z, 0) - Cast.feet).Magnitude
	elseif mine then
		for _, h in snap.hunters do
			away = math.min(away, (Scene.at(h.x, h.z, 0) - Cast.feet).Magnitude)
		end
	end
	local want = math.clamp(1.15 - away / 130, 0.25, 1)
	if m and m.stage == 3 then
		want = math.max(want, 0.7)
	end
	heat += (want - heat) * 0.12
	Sound.heat(heat)
end

local function prompts()
	local snap = State.snap
	local mine = State.mine()
	if not snap or not mine or Cues.film then
		ask.set(nil, nil)
		return
	end
	if State.side == "monster" then
		if mine.canEvolve and not mine.evolving then
			ask.set("F", "Shed your skin", "paw", function()
				State.send("evolve")
			end)
			return
		end
		if mine.eating then
			ask.set(nil, "Eating", "meat")
			return
		end
		for i = 1, #snap.wild, 5 do
			if snap.wild[i + 4] == 2 then
				local at = Scene.at(snap.wild[i + 2], snap.wild[i + 3], 0)
				if (at - Cast.feet).Magnitude < 13 then
					ask.set("E", "Eat", "meat", function()
						State.send("eat")
					end)
					return
				end
			end
		end
		ask.set(nil, nil)
		return
	end
	if mine.state == "downed" then
		ask.set(nil, "Hold on. A friend can lift you", "heal")
		return
	elseif mine.state ~= "up" then
		ask.set(nil, "Back in a moment", "skull")
		return
	end
	for _, h in snap.hunters do
		if h.state == "downed" and (Scene.at(h.x, h.z, 0) - Cast.feet).Magnitude < 22 then
			ask.set(nil, "Stay close to lift " .. h.role, "heal")
			return
		end
	end
	local coil = State.threat(Cast.feet)
	local beast = coil and Cast.tracks[coil.id]
	if coil and beast then
		local hidden = beast.info.stealth or beast.info.burrowed -- a spear finds nothing there
		if not hidden and State.cooldown("Harpoon") <= 0.15 and (beast.pos - Cast.feet).Magnitude < 76 then
			ask.set("RMB", "Spear it now", "harpoon", function()
				Input.use("Harpoon")
			end)
			return
		elseif (coil.at - Cast.feet).Magnitude < coil.radius + 1 then
			ask.set(nil, "Run clear", "paw")
			return
		end
	end
	ask.set(nil, nil)
end

local markClock = 0
local lastAimGap, lastAimHot, lastAimSharp = -1, -1, false

local function frame(dt: number)
	if not shown then
		return
	end
	if canvas.Visible == Cues.film then
		canvas.Visible = not Cues.film
	end
	local hunter = State.side == "hunter"
	-- tools
	for _, s in slots do
		local left, full = State.cooldown(s.name)
		local k = if left > 0 then 1 - left / math.max(full, 0.1) else 1
		local wantY = 0.5 - k
		if math.abs(s.wipe.Offset.Y - wantY) > 0.002 then
			s.wipe.Offset = V(0, wantY)
		end
		local words = if left > 0.05 then tostring(math.ceil(left)) else ""
		if s.count.Text ~= words then
			s.count.Text = words
		end
		local wantAlpha = if left > 0.05 then 0.72 else 0
		if s.icon.ImageTransparency ~= wantAlpha then
			s.icon.ImageTransparency = wantAlpha
		end
		if s.was > 0.05 and left <= 0.05 then
			Motion.pop(s.root, 1.2)
			Sfx.play("ready", { vol = 0.5 })
		end
		s.was = left
	end
	-- aim
	local film = View.filming() or Cues.film
	local showAim = hunter and not film and not View.menu
	if aim.root.Visible ~= showAim then
		aim.root.Visible = showAim
	end
	if showAim then
		local hot = Input.target ~= nil
		local wantHot = if hot then 1 else 0
		local wantGap = (if Input.firing then 25 else 20) - aim.hot * 7
		aim.hot += (wantHot - aim.hot) * (1 - math.exp(-dt * 18))
		if math.abs(aim.hot - wantHot) < 0.002 then
			aim.hot = wantHot
		end
		aim.gap += (wantGap - aim.gap) * (1 - math.exp(-dt * 16))
		if math.abs(aim.gap - wantGap) < 0.02 then
			aim.gap = wantGap
		end
		local sharp = Input.sharp and hot
		if math.abs(aim.gap - lastAimGap) > 0.02 or math.abs(aim.hot - lastAimHot) > 0.002 or sharp ~= lastAimSharp then
			lastAimGap, lastAimHot, lastAimSharp = aim.gap, aim.hot, sharp
			local c = Brush.Bone:Lerp(if sharp then Brush.Amber else Brush.Blood, aim.hot)
			local pos = U(0.5, 0, 0.5, -aim.gap)
			local alpha = 0.55 - aim.hot * 0.5
			for _, f in aim.fangs do
				f.Position = pos
				f.BackgroundColor3 = c
				f.BackgroundTransparency = alpha
			end
		end
	end
	-- pointers
	Pointer.from(Cast.feet)
	markClock += dt
	if markClock >= 0.1 then
		markClock = 0
		local snap = State.snap
		if snap then
			local beast: Vector3? = nil
			if hunter then
				local m = State.monster()
				if m and m.hp > 0 then
					beast = Scene.at(m.intelX or m.x, m.intelZ or m.z, 6 + m.stage * 4)
					marks.beast.words = if (m.seenAgo or 0) > 5 then "Last seen" else ""
				end
			end
			marks.beast.at = if film then nil else beast
			local down: Vector3? = nil
			for _, h in snap.hunters do
				if hunter and h.state == "downed" and h.id ~= State.actorId then
					down = Scene.at(h.x, h.z, 6)
				end
			end
			marks.down.at = down
			local food: Vector3? = nil
			local best = 400
			if not hunter and not film then
				local mine = State.mine()
				if mine and not mine.canEvolve and mine.stage < 3 then
					for i = 1, #snap.wild, 5 do
						local at = Scene.at(snap.wild[i + 2], snap.wild[i + 3], 5)
						local d = (at - Cast.feet).Magnitude - (if snap.wild[i + 4] == 2 then 60 else 0)
						if d < best then
							best, food = d, at
						end
					end
				end
			end
			marks.food.at = food
			local core: Vector3? = nil
			if (snap.beaconHp or 0) > 0 and snap.beaconHp < (snap.beaconMax or 0) and snap.hotspotPos then
				core = Scene.at(snap.hotspotPos.x, snap.hotspotPos.z, 12)
			end
			marks.beacon.at = core
		end
		prompts()
	end
end

function Hud.start()
	canvas = Brush.canvas("Hunt", 10)
	canvas.Visible = false
	buildMe()
	packRow = Brush.box(canvas, { size = O(640, 104), pos = U(0, 40, 1, -160), anchor = V(0, 1) }, "Pack")
	Brush.line(packRow, 14)
	tools = Brush.box(canvas, {}, "Tools")
	buildAim()
	buildAsk()
	marks.beast = Pointer.new(canvas, "claw", Brush.Blood, 74)
	marks.beast.near = 46
	marks.down = Pointer.new(canvas, "heal", Brush.Glow:Lerp(Brush.Faded, 0.3), 58)
	marks.down.words = "Down"
	marks.down.near = 8
	marks.food = Pointer.new(canvas, "meat", Brush.Amber, 58)
	marks.food.near = 9
	marks.beacon = Pointer.new(canvas, "flame", Brush.Glow:Lerp(Brush.Faded, 0.3), 58)
	marks.beacon.words = "Beacon under attack"
	marks.beacon.near = 20
	State.on("snapshot", read)
	State.on("joinedMatch", function()
		me.role, kitFor = "", ""
		for id, p in pack do
			p.root:Destroy()
			pack[id] = nil
		end
		if hide.root then
			hide.root:Destroy()
			hide.root, hide.species = nil, nil
		end
	end)
	State.on("used", function(name: any)
		for _, s in slots do
			if s.name == name then
				Motion.impulse(Motion.scaleOf(s.root), "Scale", -6, 6, 0.4)
			end
		end
	end)
	State.on("refused", function(name: any)
		for _, s in slots do
			if s.name == name then
				Motion.impulse(s.root, "Position", U(0, 240, 0, 0), 9, 0.3)
			end
		end
		Sfx.play("refuse")
	end)
	State.on("hitmark", function(kind: any)
		if not shown then
			return
		end
		local big = kind ~= "light"
		for _, f in aim.fangs do
			f.Size = O(if big then 5 else 4, if big then 24 else 18)
			f.BackgroundColor3 = if kind == "kill" or kind == "sore" then Brush.Amber else Brush.Bone
			Motion.spring(f, { Size = O(3, 13) }, 7, 0.9)
		end
		aim.gap = if big then 9 else 14
	end)
	RunService.RenderStepped:Connect(frame)
end

function Hud.show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	canvas.Visible = on
	if not on then
		Cues.mood(Brush.Soot, 1)
		me.low = false
		ask.set(nil, nil)
		Sound.heat(0.1)
		return
	end
	me.fuel.root.Visible = true
	me.fuelWord.Position = O(136, 106)
	me.root.Position = U(0, -460, 1, -20)
	Motion.spring(me.root, { Position = U(0, 26, 1, -20) }, 3.2, 0.78)
	tools.Position = O(0, 220)
	Motion.spring(tools, { Position = O(0, 0) }, 3.2, 0.78)
end

return Hud
