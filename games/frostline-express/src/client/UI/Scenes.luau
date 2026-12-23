--!strict
-- Scenes: the two moments worth a camera. The lamps die in the tunnel and a flicker catches the saboteur,
-- and the voted-out suspect is left standing on the platform while the train pulls away.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Config = require(ReplicatedStorage.Shared.Config)
local Words = require(ReplicatedStorage.Shared.Sim.Words)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Train = require(script.Parent.Parent.World.Train)
local Station = require(script.Parent.Parent.World.Station)
local Crew = require(script.Parent.Parent.World.Crew)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Cine = require(script.Parent.Cine)
local Flaps = require(script.Parent.Flaps)
local Sounds = require(script.Parent.Sounds)
local P = Look.P

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles
local F = Layout.FloorY

local Scenes = {
	busy = false,
	scenery = nil :: any,
	hush = nil :: ((boolean) -> ())?, -- hides and returns the HUD
}

------------------------------------------------------------------- the frame around a scene
local scenesGui: ScreenGui
local root: Frame
local topBar: Frame
local lowBar: Frame
local caption: TextLabel
local board: Frame
local boardSize: UIScale
local BELOW, ABOVE = UDim2.new(0.5, 0, 1, 260), UDim2.new(0.5, 0, 0, -40)
local boardHome = BELOW -- where the sign waits, off the screen
local rowName: any
local rowFate: any
local token = 0
local uiBuilt = false

local function ensureUi()
	if uiBuilt then
		return
	end
	uiBuilt = true
	root, scenesGui = Look.canvas("Scenes", 40)
	scenesGui.Enabled = false
	local function bar(y: number): Frame
		return Look.frame(root, {
			AnchorPoint = Vector2.new(0, y),
			Position = UDim2.new(0, 0, y, if y == 0 then -60 else 0),
			Size = UDim2.fromScale(1, 0),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(7, 7, 12),
		})
	end
	topBar, lowBar = bar(0), bar(1)
	caption = Look.text(lowBar, "", 30, P.Cream, {
		FontFace = Look.Display,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	board = Look.plate(root, "board", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = BELOW,
		Size = UDim2.fromOffset(720, 176),
	})
	boardSize = Instance.new("UIScale")
	boardSize.Parent = board
	rowName = Flaps.row(board, 20, 30, 50, P.Cream, { Position = UDim2.fromOffset(41, 30), ZIndex = 3 })
	rowFate = Flaps.row(board, 20, 30, 50, P.Amber, { Position = UDim2.fromOffset(41, 92), ZIndex = 3 })
end

local function bars(on: boolean)
	Motion.spring(topBar, { Size = UDim2.new(1, 0, if on then 0.1 else 0, if on then 60 else 0) }, 2.4, 1)
	Motion.spring(lowBar, { Size = UDim2.fromScale(1, if on then 0.13 else 0) }, 2.4, 1)
end
local function say(text: string)
	caption.Text = text
	caption.TextTransparency = 1
	Motion.tween(caption, 0.25, { TextTransparency = 0 })
end

-- a line in the middle of the twenty flaps
local function centred(text: string): string
	text = string.upper(string.sub(text, 1, 20))
	return string.rep(" ", math.floor((20 - #text) / 2)) .. text
end

function Scenes.init()
	UserInputService.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if
			Scenes.busy
			and Scenes.skippable
			and (
				t == Enum.UserInputType.MouseButton1
				or t == Enum.UserInputType.Touch
				or input.KeyCode == Enum.KeyCode.Space
				or input.KeyCode == Enum.KeyCode.ButtonA
			)
		then
			Cine.stop()
		end
	end)
end
Scenes.skippable = false
Scenes.a = Words.a

-- `held`: a scene with something to press; it says itself when it may be skipped
local function begin(held: boolean?): number
	ensureUi()
	token += 1
	scenesGui.Enabled = true
	Scenes.busy = true
	Scenes.skippable = false
	Bus.close()
	if Scenes.hush then
		Scenes.hush(false)
	end
	caption.Text = ""
	bars(true)
	local mine = token
	task.delay(1.2, function()
		if mine == token and not held then
			Scenes.skippable = true
		end
	end)
	return mine
end
local function done()
	local mine = token
	Scenes.busy = false
	bars(false)
	caption.Text = ""
	Motion.spring(board, { Position = boardHome }, 2, 1)
	if Scenes.hush then
		Scenes.hush(true)
	end
	task.delay(0.7, function()
		if mine == token and not Scenes.busy and scenesGui then
			scenesGui.Enabled = false
		end
	end)
end

------------------------------------------------------------------- the tunnel
local darkToken = 0
-- Just the lamps: every carriage goes black for a few seconds, lanterns become the only light.
function Scenes.dark(seconds: number)
	darkToken += 1
	local mine = darkToken
	local sc = Scenes.scenery
	Sfx.play("lampsOut")
	Motion.shake(0.25)
	sc.dark = 0.55
	task.delay(0.09, function()
		sc.dark = 0.1
	end)
	task.delay(0.2, function()
		sc.dark = 1
	end)
	task.delay(seconds, function()
		if mine ~= darkToken then
			return
		end
		sc.dark = 0.4
		Sfx.play("buzz")
		task.wait(0.12)
		sc.dark = 0.9
		task.wait(0.1)
		sc.dark = 0
		Sfx.play("buzz")
	end)
end

-- when the lamp catches: start, length, strength
local FLICKER =
	{ { 0.75, 0.13, 0.8 }, { 1.35, 0.22, 1 }, { 1.62, 0.08, 0.5 }, { 2.35, 1.15, 1.15 }, { 4.05, 0.2, 0.9 } }

-- The coat goes to slate so its colour gives nobody away. The hat is the clue and keeps its own.
local function disguise(parts: any, hat: string?)
	for name, p in parts do
		if name ~= "hat" then
			p.Color = Color3.fromRGB(64, 68, 88)
			p.Material = Enum.Material.SmoothPlastic
		elseif not hat then
			p.Transparency = 1
		else
			p.Transparency = 0
		end
		p.CastShadow = false
	end
end

type ScrapPiece = { part: BasePart, at: CFrame }
type EyeRig = { part: BasePart, halo: ImageLabel? }
type Pool = {
	saboteur: Crew.Figure?,
	hats: { [string]: BasePart },
	hatOffs: { [string]: CFrame },
	ownArm: BasePart?,
	ownArmOff: CFrame,
	scrap: { ScrapPiece },
	eyes: { EyeRig },
}
local pool: Pool? = nil
local ROLES = { "Engineer", "Cook", "Doctor", "Conductor", "Hunter" }

local function buildPool(): Pool
	local templates = if Scenes.scenery then Scenes.scenery.templates else nil
	local hats: { [string]: BasePart } = {}
	local hatOffs: { [string]: CFrame } = {}
	local fig = Crew.figure({ name = "Nobody", coat = 1, role = "Conductor", tool = "toolSpanner" } :: any, nil)
	if fig then
		disguise(fig.parts, "Conductor")
		if fig.parts.hat then
			hats.Conductor = fig.parts.hat
			hatOffs.Conductor = fig.off.hat
		end
		if templates then
			for _, role in ROLES do
				if not hats[role] then
					local tmpl = templates["hat" .. role]
					if tmpl then
						local h = tmpl:Clone()
						h.CastShadow = false
						hats[role] = h
						hatOffs[role] = CF((tmpl:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
					end
				end
			end
		end
	end
	local ownArm: BasePart? = nil
	local ownArmOff = CF()
	if templates and templates.crewArm then
		local arm = templates.crewArm:Clone()
		arm.CastShadow = false
		ownArm = arm
		ownArmOff = CF((templates.crewArm:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	end
	local scrap: { ScrapPiece } = {}
	local function cloth(size: Vector3, at: CFrame, wedge: boolean?): BasePart
		local p: BasePart
		if wedge then
			local w = Instance.new("WedgePart")
			w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
			w.Size = size
			p = w
		else
			p = Train.plain(size, CF(), P.Cream, Enum.Material.SmoothPlastic, 0)
		end
		p.CastShadow = false
		p.Transparency = 1
		p.Parent = nil
		local piece: ScrapPiece = { part = p, at = at }
		table.insert(scrap, piece)
		return p
	end
	for i = -1, 1 do
		local tilt = ANG(0.1 * i, 0.32 * i, 0.09 * i)
		cloth(V(0.27, 0.62 - 0.06 * math.abs(i), 0.05), CF(0.24 * i, -0.36, 0.03 * math.abs(i)) * tilt)
		cloth(
			V(0.05, 0.2 + 0.07 * (i + 1), 0.26),
			CF(0.24 * i, -0.76 - 0.03 * i, 0.03 * math.abs(i)) * tilt * ANG(math.pi, math.pi / 2, 0),
			true
		)
	end
	local button = Train.plain(V(0.05, 0.17, 0.17), CF(), P.Brass, Enum.Material.Metal, 1)
	button.Shape = Enum.PartType.Cylinder
	button.Parent = nil
	local buttonPiece: ScrapPiece = { part = button, at = CF(0.02, -0.5, 0.07) * ANG(0, math.pi / 2, 0) }
	table.insert(scrap, buttonPiece)
	local eyes: { EyeRig } = {}
	for i = 1, 2 do
		local e = Train.plain(V(0.05, 0.05, 0.05), CF(), P.Cream, Enum.Material.Neon, 1)
		e.Parent = nil
		eyes[i] = { part = e, halo = Train.halo(e, 0.42, Color3.fromRGB(255, 236, 200), 1) }
	end
	return {
		saboteur = fig,
		hats = hats,
		hatOffs = hatOffs,
		ownArm = ownArm,
		ownArmOff = ownArmOff,
		scrap = scrap,
		eyes = eyes,
	}
end

local function ensurePool(): Pool
	if not pool then
		pool = buildPool()
	end
	return pool :: Pool
end

local function equipSaboteur(p: Pool, hat: string?, stage: Instance): Crew.Figure?
	local fig = p.saboteur
	if not fig then
		return nil
	end
	local wantRole = if hat and p.hats[hat] then hat else "Conductor"
	local activeHat = p.hats[wantRole]
	for role, h in p.hats do
		h.Parent = if role == wantRole then fig.model else nil
	end
	if activeHat then
		fig.parts.hat = activeHat
		fig.off.hat = p.hatOffs[wantRole]
		activeHat.Transparency = if hat then 0 else 1
	end
	fig.model.Parent = stage
	return fig
end

function Scenes.warm()
	ensurePool()
end

function Scenes.glimpse(hat: string?, dark: number, after: () -> ())
	local mine = begin()
	Scenes.dark(dark)
	local job = Layout.Jobs.FixBrakes
	Crew.clearFrom = 40
	task.delay(0.22, function()
		Scenes.scenery.land.enclose(40)
	end)
	local feet = V(job.stand.X, F, job.stand.Z)
	local stage = Instance.new("Folder")
	stage.Name = "Glimpse"
	stage.Parent = Workspace
	local p = ensurePool()
	local fig = equipSaboteur(p, hat, stage)
	-- lit like a film shot: the lamp that still sparks hangs behind, a low ember key rakes across the face and
	-- moonlight from the balcony door edges the far shoulder
	local function aimed(at: Vector3, to: Vector3, color: Color3, angle: number): SpotLight
		local mount = Train.plain(V(0.2, 0.2, 0.2), CFrame.lookAt(at, to), P.Amber, Enum.Material.SmoothPlastic, 1)
		mount.Parent = stage
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Color = color
		spot.Angle = angle
		spot.Range = 16
		spot.Brightness = 0
		spot.Parent = mount
		return spot
	end
	local chest = V(feet.X, F + 3.6, feet.Z)
	local key = aimed(V(feet.X - 5.2, F + 1.6, feet.Z + 6.4), chest, Color3.fromRGB(255, 150, 84), 46)
	local rim = aimed(V(feet.X + 2.6, F + 7.6, feet.Z - 3.2), chest, Color3.fromRGB(120, 168, 255), 70)
	local lampAt = V(feet.X + 4.4, F + 6.2, feet.Z + 0.7)
	local bulb = Train.plain(V(0.3, 0.3, 0.3), CF(lampAt), P.Amber, Enum.Material.Neon, 1)
	bulb.Parent = stage
	local glow = Train.halo(bulb, 13, Color3.fromRGB(255, 176, 92), 1)
	local core = Train.halo(bulb, 4, Color3.fromRGB(255, 240, 210), 1)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 176, 100)
	light.Range = 10
	light.Brightness = 0
	light.Shadows = true
	light.Parent = bulb
	local eyes: { ImageLabel } = {}
	local eyeParts: { BasePart } = {}
	for i, e in p.eyes do
		e.part.Parent = stage
		if e.halo then
			e.halo.ImageTransparency = 1
			table.insert(eyes, e.halo)
		end
		eyeParts[i] = e.part
	end
	local eyeFrom = V(feet.X - 10.4, F + 4.6, 3.1)
	local toCam = CFrame.lookAt(feet, V(eyeFrom.X, F, eyeFrom.Z))
	local atWork = CFrame.lookAt(feet, V(job.at.X, F, job.at.Z))
	local heard, lit = 0, 0
	local beat = 0
	local hushed = false
	-- the waltz loses its tune, something stirs under the floor, then nothing at all, then it looks at you
	Sounds.force(3)
	Sfx.play("dread")
	Cine.play(
		function(t: number): (CFrame, number)
			local b = 0
			for i, f in FLICKER do
				if t >= f[1] and t < f[1] + f[2] then
					local u = (t - f[1]) / f[2]
					b = f[3] * (0.72 + 0.28 * math.noise(t * 31, i)) * (if u > 0.86 then 0.4 else 1)
					if math.noise(t * 17, 9) > 0.42 then
						b *= 0.25
					end
					if heard < i then
						heard = i
						Sfx.play("buzz")
						if i == 2 then
							Sfx.play("snapped")
							Motion.shake(0.3)
							say("Someone is at the brakes.")
						elseif i == 4 then
							Sfx.play("beast")
							Motion.shake(0.6)
							say(if hat then `{Scenes.a(hat :: string, true)}'s hat.` else "They saw you.")
						end
					end
				end
			end
			if t > 2.02 and not hushed then
				hushed = true
				Sfx.duck(1, 0.33)
			end
			if t > beat and (t < 1.9 or t > 3.4) then
				beat = math.max(beat + 0.86, t)
				Sfx.play("heart")
			end
			lit = b
			light.Brightness = 2 * lit
			-- the key swells as it turns to face you, and stays a breath after the lamp drops
			local turned = math.clamp((t - 1.9) / 0.5, 0, 1) * (1 - math.clamp((t - 3.55) / 0.2, 0, 1))
			key.Brightness = 1.1 * lit + 2.6 * turned
			rim.Brightness = 1.6 * math.min(1, lit) + 2.4 * turned
			if glow then
				glow.ImageTransparency = 1 - 0.8 * math.min(1, lit)
			end
			if core then
				core.ImageTransparency = 1 - 0.95 * math.min(1, lit)
			end
			if fig then
				if t < 1.9 then
					Crew.pose(fig, atWork, t, 0, 0, "Repair", 1, 0)
				elseif t < 3.75 then
					Crew.pose(fig, toCam, 0, 0, 0, nil, 0, 0)
					local head = toCam * V(0, 4.15, -0.62)
					local gaze = if t > 2.6 and t < 3.62 then 0.1 else 1
					for i, part in eyeParts do
						part.CFrame = CF(head + toCam.RightVector * (if i == 1 then -0.21 else 0.21))
					end
					for _, e in eyes do
						e.ImageTransparency = gaze
					end
				elseif fig.model.Parent then
					fig.model.Parent = nil
					for _, e in eyes do
						e.ImageTransparency = 1
					end
				end
			end
			local k = math.clamp(t / 4.6, 0, 1)
			local push = 1 - (1 - k) * (1 - k)
			local eye = eyeFrom + V(3.2 * push, -0.1 * push, -2.1 * push)
			local wob = V(0, math.sin(t * 9) * 0.03, math.sin(t * 5.3) * 0.04)
			return CFrame.lookAt(eye + wob, feet + V(0.8, 3.1, 0)), 56 - 8 * push
		end,
		4.6,
		function()
			if fig then
				fig.model.Parent = nil
			end
			for _, e in p.eyes do
				e.part.Parent = nil
			end
			stage:Destroy()
			Crew.clearFrom = math.huge
			Sounds.force(nil)
			if mine == token then
				done()
				after()
			end
		end
	)
end

------------------------------------------------------------------- the chase
-- Straight after the glimpse the saboteur runs up the aisle at you, out of the dark. One grab, timed to a closing ring.
-- The server decides whose coat it was; this only stages the grab and shows what came away in the hand.
local RUN = 0.35 -- the far door bangs open
local SLOW = 1.5 -- the world drags, the ring appears
local NEAR = 2.2 -- from here a grab connects
local HIT = 2.72 -- the ring closes
local GONE = 3.02 -- past you
local HOLD = 2.9 -- how long the scrap is held up

local grabUI: Frame
local grabSize: UIScale
local ring: Frame
local ringLine: UIStroke
local disc: Frame
local discLine: UIStroke
local cap: TextLabel
local prompt: TextLabel
local pressed: (() -> ())? = nil
local answer: any = nil

local function round(parent: Instance, size: number, color: Color3, thick: number, solid: number): (Frame, UIStroke)
	local f = Look.frame(parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size),
		BackgroundTransparency = solid,
		BackgroundColor3 = Color3.fromRGB(20, 20, 38),
	})
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thick
	s.Parent = f
	return f, s
end
local function buildGrab()
	grabUI = Look.frame(root, {
		Name = "Grab",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.66),
		Size = UDim2.fromOffset(150, 150),
		Visible = false,
	})
	grabSize = Instance.new("UIScale")
	grabSize.Parent = grabUI
	ring, ringLine = round(grabUI, 330, P.Cream, 5, 1)
	disc, discLine = round(grabUI, 124, P.Brass, 5, 0.12)
	cap = Look.text(disc, "E", 54, P.Cream, {
		FontFace = Look.Display,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	prompt = Look.text(grabUI, "Grab the coat", 28, P.Cream, {
		FontFace = Look.Display,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(420, 36),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeTransparency = 0.4,
		TextStrokeColor3 = Color3.fromRGB(7, 7, 12),
	})
	UserInputService.InputBegan:Connect(function(input)
		local t, k = input.UserInputType, input.KeyCode
		if
			pressed
			and (
				t == Enum.UserInputType.MouseButton1
				or t == Enum.UserInputType.Touch
				or k == Enum.KeyCode.E
				or k == Enum.KeyCode.Space
				or k == Enum.KeyCode.ButtonX
				or k == Enum.KeyCode.ButtonA
			)
		then
			pressed()
		end
	end)
end

-- What the server says came away: { coat = "Moss", rgb = index }
function Scenes.snatched(data: any)
	answer = data
end

-- who else aboard wears this coat, as you would say it
local function wearers(coat: string): string
	local names = {}
	local snap = Bus.snap
	for _, c in (if snap then snap.crew else {}) :: any do
		if c.coat == coat and c.status == "Active" and not (snap.me and c.id == snap.me.id) then
			table.insert(names, tostring(c.name))
		end
	end
	local worn = string.lower(coat)
	return if #names == 0
		then `Nobody else aboard wears {worn}.`
		elseif #names == 1 then `Only {names[1]} wears {worn}.`
		else `{table.concat(names, ", ", 1, #names - 1)} or {names[#names]}. They wear {worn}.`
end

function Scenes.chase(hat: string?, after: (coat: string?) -> ())
	local mine = begin(true)
	answer = nil
	if not grabUI then
		buildGrab()
	end
	local last = UserInputService:GetLastInputType()
	local pad = string.find(last.Name, "Gamepad") ~= nil
	local touch = not pad and UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	cap.Text = if pad then "X" elseif touch then "Grab" else "E"
	cap.TextSize = if touch then 36 else 54
	local small = Screen.compact()
	grabUI.Position = UDim2.fromScale(0.5, if small then 0.6 else 0.66)
	grabSize.Scale = if small then 0.66 else 1

	local char = Players.LocalPlayer.Character
	local body = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local car = math.clamp(math.floor((if body then body.Position.X else 0) / Layout.CarPitch + 3.5), 1, 4)
	-- in the cab, well clear of the firebox: its glow bleaches whatever is held up beside it
	local eye = V(Layout.carX(car) - (if car == 1 then 1 else 7), F + 4.7, 0)
	Crew.clearFrom = eye.X - 3
	local stage = Instance.new("Folder")
	stage.Name = "Chase"
	stage.Parent = Workspace
	local p = ensurePool()
	local fig = equipSaboteur(p, hat, stage)
	local function lampOf(color: Color3, range: number): (Part, PointLight)
		local mount = Train.plain(V(0.1, 0.1, 0.1), CF(eye), color, Enum.Material.Neon, 1)
		mount.Parent = stage
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = range
		l.Brightness = 0
		l.Parent = mount
		return mount, l
	end
	-- one cold light runs behind them and draws the outline; one warm one is the lantern in your other hand
	local rim, rimLight = lampOf(Color3.fromRGB(140, 175, 255), 11)
	local own, ownLight = lampOf(Color3.fromRGB(255, 196, 128), 9)
	local eyes = p.eyes
	for _, e in eyes do
		e.part.Parent = stage
		if e.halo then
			e.halo.ImageTransparency = 1
		end
	end
	-- your own sleeve and mitten
	local me = Bus.me()
	local myCoat = 1
	for i, name in Config.Coats do
		if me and me.coat == name then
			myCoat = i
		end
	end
	local arm = p.ownArm
	local armOff = p.ownArmOff
	if arm then
		arm.Color = Crew.coatColor(myCoat)
		arm.Parent = stage
	end
	-- the scrap: a few ragged pleats of cloth, one brass button
	local scrap = p.scrap
	for _, s in scrap do
		s.part.Transparency = 1
		s.part.Parent = stage
	end

	local gap, phase, clock = 19, 0, 0
	local stepAt, heartAt, notYet = 0, 0, -1
	local grabbed: number? = nil
	local torn: number? = nil
	local missed = false
	local opened = false
	local pull = 0
	local coat: string? = nil

	pressed = function()
		if grabbed or missed or clock < SLOW - 0.15 or clock < notYet then
			return
		end
		if clock < NEAR then
			-- too soon costs a beat, not the chance
			notYet = clock + 0.3
			pull = 0.6
			prompt.Text = "Not yet!"
			Sfx.play("whoosh")
			return
		end
		grabbed = clock
		Bus.act("Snatch")
		Sfx.play("heavyHit")
		Motion.shake(0.7)
	end
	prompt.Text = "Grab the coat"
	say("They are running this way.")
	Sounds.force(3)
	Cine.play(
		function(t: number): (CFrame, number)
			local dt = math.clamp(t - clock, 0, 0.1)
			clock = t
			if t > RUN and not opened then
				opened = true
				Sfx.play("doorSlide")
				Sfx.play("dread")
			end
			-- how far off they are: a sprint, then the last few strides drag
			local slow = t > SLOW
			if grabbed and t < grabbed + 0.14 then
				dt *= 0 -- hit-stop: cloth in the fist
			elseif grabbed or t > HIT then
				gap -= 26 * dt
			elseif slow then
				gap += (2.3 + 5.6 * math.max(0, HIT - t) / (HIT - SLOW) - gap) * math.min(1, dt * 14)
			elseif t > RUN then
				gap = 19 - (19 - 7.9) * (t - RUN) / (SLOW - RUN)
			end
			phase += dt * (if slow and not grabbed then 5.5 else 17)
			if t > stepAt and gap > -2 then
				stepAt = t + (if slow then 0.5 else 0.17)
				Sfx.play("footWood", { at = V(eye.X + gap, F, 0) })
			end
			if slow and t > heartAt and not torn then
				heartAt = t + 0.5
				Sfx.play("heart")
			end
			local feet = V(eye.X + gap, F, 0.35)
			if fig then
				local cf = CFrame.lookAt(feet, V(eye.X - 60, F, 0.35))
				Crew.pose(fig, if gap > -4 then cf else cf - V(0, 300, 0), t, phase, 1, nil, 0, 0)
				local head = cf * V(0, 4.15, -0.75)
				for i, e in eyes do
					e.part.CFrame = CF(head + V(0, 0, if i == 1 then -0.21 else 0.21))
					if e.halo then
						e.halo.ImageTransparency = if gap > 0.5 and t > 0.15 then 0.1 else 1
					end
				end
			end
			rim.CFrame = CF(feet + V(3.2, 5.6, 1.5))
			rimLight.Brightness = if gap > -2 then 3 * math.clamp((t - RUN) * 3, 0, 1) else 0

			-- the server's answer arrives while the hit still rings
			if grabbed and not torn and not missed and t > grabbed + 0.14 then
				if answer and answer.coat then
					torn = t
					coat = answer.coat
					local rgb = Crew.coatColor(answer.index or 1)
					for i, s in scrap do
						s.part.Transparency = 0
						if i < #scrap then
							s.part.Color = rgb:Lerp(Color3.new(1, 1, 1), if i % 2 == 0 then 0.05 else 0.16)
						end
					end
					Sfx.play("snapped")
					Sfx.play("found")
					Motion.shake(0.45)
					local text = string.upper(`{answer.coat} coat`)
					rowName.set("", true)
					rowFate.set("", true)
					rowFate.color(rgb:Lerp(Color3.new(1, 1, 1), 0.35))
					rowName.set(centred("torn from a"))
					rowFate.set(centred(text))
					-- from above, so it never covers what is in your hand
					local k = if small then 0.62 else 0.86
					boardSize.Scale = k
					boardHome = ABOVE
					board.Position = ABOVE
					Motion.spring(board, { Position = UDim2.new(0.5, 0, 0.13, 176 * k) }, 1.9, 0.75)
					say(wearers(answer.coat))
				elseif answer or t > grabbed + 0.7 then
					missed = true
				end
			elseif not grabbed and t > GONE and not missed then
				missed = true
				Sfx.play("gust")
				say("Cold air. They are gone.")
			end
			Scenes.skippable = torn ~= nil and t > torn + 1.2
			if torn and t > torn + HOLD or missed and t > GONE + 1.1 then
				task.defer(Cine.stop)
			end

			-- the ring
			local live = t > SLOW - 0.1 and not grabbed and not missed
			grabUI.Visible = live
			if live then
				local k = math.clamp((HIT - t) / (HIT - SLOW), 0, 1)
				local size = 124 + 210 * k
				ring.Size = UDim2.fromOffset(size, size)
				prompt.Position = UDim2.new(0.5, 0, 0.5, size / 2 + 6)
				local hot = t >= NEAR
				ringLine.Color = if hot then P.Amber else P.Cream
				discLine.Color = if hot then P.Amber else P.Brass
				disc.BackgroundColor3 = if hot then P.Lacquer else Color3.fromRGB(20, 20, 38)
				local beatSize = 124 + (if hot then 12 * math.abs(math.sin(t * 16)) else 0)
				disc.Size = UDim2.fromOffset(beatSize, beatSize)
				if hot and prompt.Text ~= "Now!" then
					prompt.Text = "Now!"
					Sfx.play("tick")
				end
			end

			-- the view: braced in the aisle, dragged round as the cloth tears, then down to what is in your hand
			local turn, lift, fov = 0, 0, 60
			if slow and not torn then
				fov = 60 - 9 * math.clamp((t - SLOW) / 0.8, 0, 1)
			end
			if grabbed then
				local u = t - grabbed
				turn = if u < 0.14 then 0 else -0.5 * math.sin(math.clamp((u - 0.14) / 0.55, 0, 1) * math.pi)
				fov = 51 + 9 * math.clamp((u - 0.14) / 0.2, 0, 1)
			elseif missed then
				turn = -0.35 * math.sin(math.clamp((t - GONE) / 0.7, 0, 1) * math.pi)
			end
			if torn then
				lift = math.clamp((t - torn - 0.2) / 0.5, 0, 1)
				lift = lift * lift * (3 - 2 * lift)
				fov -= 12 * lift
			end
			local sway = V(0, math.sin(t * 9) * 0.03, math.sin(t * 5.3) * 0.04)
			local cam = CFrame.lookAt(eye + sway, eye + V(10, -0.8, 0)) * ANG(-0.06 * lift, turn, 0)
			own.CFrame = cam * CF(-0.9, 0.35, -0.3 - 0.9 * lift)
			ownLight.Brightness = if torn then 0.7 else 0.25 + 0.5 * math.clamp((9 - gap) / 7, 0, 1)

			-- the arm: braced low, out at the grab, then the fist comes up with the cloth hanging from it
			pull = math.max(0, pull - dt * 2.4)
			local reach = if grabbed then 1 else pull
			local up = math.clamp((t - SLOW + 0.3) / 0.4, 0, 1)
			local out = CF(0.95, -1.75 + 0.5 * up, -0.1) * ANG(math.rad(58), 0, 0)
			out = out:Lerp(CF(0.55, -0.75, -0.85) * ANG(math.rad(86), 0.12, 0), reach)
			if torn then
				-- shoulder low at the right edge, fist up beside the middle of the picture
				local up2 = -V(-1.05, 2.05, -0.7).Unit
				out = out:Lerp(CFrame.fromMatrix(V(1.35, -0.98, -3.1), up2:Cross(Vector3.zAxis).Unit, up2), lift)
			end
			if arm then
				arm.CFrame = cam * out * armOff
			end
			if torn then
				local fist = cam * out * V(0, -1.45, 0)
				-- it hangs on the near side of the mitten, turned to the lamp
				local hang = CFrame.fromMatrix(fist - cam.LookVector * 0.42 * lift, cam.RightVector, Vector3.yAxis)
					* ANG(math.sin(t * 7) * 0.06, 0.2, 0)
				for _, s in scrap do
					s.part.CFrame = hang * s.at
				end
			end
			return cam, fov
		end,
		9,
		function()
			pressed = nil
			grabUI.Visible = false
			if fig then
				fig.model.Parent = nil
			end
			if arm then
				arm.Parent = nil
			end
			for _, e in eyes do
				e.part.Parent = nil
			end
			for _, s in scrap do
				s.part.Parent = nil
			end
			stage:Destroy()
			Crew.clearFrom = math.huge
			Sounds.force(nil)
			if mine == token then
				done()
				after(coat)
			end
		end
	)
end

------------------------------------------------------------------- left behind
function Scenes.leftBehind(who: any, after: () -> ())
	local mine = begin()
	local stage = Instance.new("Folder")
	stage.Name = "LeftBehind"
	stage.Parent = Workspace
	local fig = Crew.figure(
		{ name = who.name, coat = who.coat or 1, role = who.role or "Conductor", tool = "toolLantern" },
		stage
	)
	local lamp = Train.plain(V(0.2, 0.2, 0.2), CF(), P.Amber, Enum.Material.Neon, 1)
	lamp.Parent = stage
	Train.halo(lamp, 5, Color3.fromRGB(255, 190, 110), 0.35)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 190, 120)
	l.Range = 18
	l.Brightness = 1.3
	l.Parent = lamp
	Sounds.force(3)
	Sfx.play("whoosh")
	task.delay(0.5, function()
		Sounds.whistle(false)
	end)
	boardSize.Scale = if Screen.compact() then 0.62 else 1
	boardHome = BELOW
	board.Position = BELOW
	Motion.spring(board, { Position = UDim2.new(0.5, 0, 0.87, -14) }, 1.9, 0.75)
	rowName.set("", true)
	rowFate.set("", true)
	rowFate.color(if who.traitor then Color3.fromRGB(255, 92, 78) else P.Mint)
	task.delay(0.45, function()
		rowName.set(centred(tostring(who.name)))
	end)
	task.delay(2.2, function()
		if mine ~= token then
			return
		end
		rowFate.set(centred(if who.traitor then "was a traitor" else "was innocent"))
		task.wait(0.5)
		if who.traitor then
			Sfx.play("guilty")
		else
			Sfx.play("innocent")
		end
		Motion.shake(0.2)
	end)
	local x0 = 21
	Cine.play(
		function(t: number): (CFrame, number)
			local x = x0 + Station.offset
			local feet = V(x, F, 15.5)
			if fig then
				local stand = CFrame.lookAt(feet, V(2, F, 13)) -- keeps watching the train go
				Crew.pose(fig, stand, t, 0, 0, if t > 1.2 then "Patrol" else nil, math.clamp(t - 1.2, 0, 1), 0)
				local glass = fig.parts.glass
				lamp.CFrame = if glass then glass.CFrame else CF(feet + V(0, 3, 0))
			end
			local eye = V(9 - 3 * math.clamp(t / 6, 0, 1), F + 4.7 + math.sin(t * 7) * 0.03, 12)
			return CFrame.lookAt(eye, feet + V(0, 2.9 + math.min(3, Station.offset * 0.03), 0)),
				50 - math.clamp(t, 0, 6) * 2.2
		end,
		6,
		function()
			Sounds.force(nil)
			stage:Destroy()
			if mine == token then
				done()
				after()
			end
		end
	)
end

local _ = ANG
return Scenes
