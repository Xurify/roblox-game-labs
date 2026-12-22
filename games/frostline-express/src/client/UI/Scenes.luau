--!strict
-- Scenes: the two moments worth a camera. The lamps die in the tunnel and a flicker catches the saboteur,
-- and the voted-out suspect is left standing on the platform while the train pulls away.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Train = require(script.Parent.Parent.World.Train)
local Station = require(script.Parent.Parent.World.Station)
local Crew = require(script.Parent.Parent.World.Crew)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Cine = require(script.Parent.Cine)
local Flaps = require(script.Parent.Flaps)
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

Sfx.define("lampsOut", {
	layers = {
		{ s = "thud", pitch = 0.62, vol = 0.9 },
		{ s = "note", semi = -17, vol = 0.5, echo = 0.8 },
		{ s = "swish", pitch = 0.7, vol = 0.35, low = 2 },
	},
	group = "world",
})
Sfx.define("buzz", {
	layers = { { s = "bite", pitch = 2.3, vol = 0.22, len = 0.09, low = -30 }, { s = "step", pitch = 3, vol = 0.2 } },
	jitter = 0.12,
	group = "world",
})
Sfx.define("heart", {
	layers = { { s = "thud", pitch = 0.5, vol = 0.7 }, { s = "thud", pitch = 0.44, vol = 0.5, at = 0.19 } },
	group = "world",
})
Sfx.define("snapped", {
	layers = {
		{ s = "note", semi = 23, vol = 0.4, echo = 0.7 },
		{ s = "note", semi = 14, vol = 0.35, at = 0.05, echo = 0.7 },
		{ s = "bite", pitch = 1.2, vol = 0.35, len = 0.5, low = -12 },
	},
	group = "world",
})

------------------------------------------------------------------- the frame around a scene
local root: Frame
local topBar: Frame
local lowBar: Frame
local caption: TextLabel
local board: Frame
local rowName: any
local rowFate: any
local token = 0

local function bars(on: boolean)
	Motion.spring(topBar, { Size = UDim2.new(1, 0, if on then 0.1 else 0, if on then 60 else 0) }, 2.4, 1)
	Motion.spring(lowBar, { Size = UDim2.fromScale(1, if on then 0.13 else 0) }, 2.4, 1)
end
local function say(text: string)
	caption.Text = text
	caption.TextTransparency = 1
	Motion.tween(caption, 0.25, { TextTransparency = 0 })
end

function Scenes.init()
	root = Look.canvas("Scenes", 40)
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
		Position = UDim2.new(0.5, 0, 1, 260),
		Size = UDim2.fromOffset(720, 176),
	})
	rowName = Flaps.row(board, 20, 30, 50, P.Cream, { Position = UDim2.fromOffset(41, 30), ZIndex = 3 })
	rowFate = Flaps.row(board, 20, 30, 50, P.Amber, { Position = UDim2.fromOffset(41, 92), ZIndex = 3 })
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
function Scenes.a(role: string, big: boolean?): string
	local n = string.match(role, "^[AEIOU]") ~= nil
	return `{if big then "A" else "a"}{if n then "n" else ""} {role}`
end

local function begin(): number
	token += 1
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
		if mine == token then
			Scenes.skippable = true
		end
	end)
	return mine
end
local function done()
	Scenes.busy = false
	bars(false)
	caption.Text = ""
	Motion.spring(board, { Position = UDim2.new(0.5, 0, 1, 260) }, 2, 1)
	if Scenes.hush then
		Scenes.hush(true)
	end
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

function Scenes.glimpse(hat: string?, after: () -> ())
	local mine = begin()
	Scenes.dark(Config.Match.TunnelDark)
	local job = Layout.Jobs.FixBrakes
	Crew.clearFrom = 40
	task.delay(0.22, function()
		Scenes.scenery.land.enclose(40)
	end)
	local feet = V(job.stand.X, F, job.stand.Z)
	local stage = Instance.new("Folder")
	stage.Name = "Glimpse"
	stage.Parent = Workspace
	local fig =
		Crew.figure({ name = "Nobody", coat = 1, role = hat or "Conductor", tool = "toolSpanner" } :: any, stage)
	if fig then
		local worn = fig.parts.hat
		if not hat and worn then
			worn.Transparency = 1
		end
		for _, p in fig.parts :: any do
			p.Color = Color3.fromRGB(10, 9, 14)
			p.Material = Enum.Material.SmoothPlastic
			p.CastShadow = false
		end
	end
	-- the one lamp that still sparks hangs behind the figure, so all you get is the outline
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
	for i = 1, 2 do
		local e = Train.plain(V(0.05, 0.05, 0.05), CF(), P.Cream, Enum.Material.Neon, 1)
		e.Parent = stage
		local h = Train.halo(e, 0.42, Color3.fromRGB(255, 236, 200), 1)
		if h then
			table.insert(eyes, h)
		end
		eyeParts[i] = e
	end
	local eyeFrom = V(feet.X - 10.4, F + 4.6, 3.1)
	local toCam = CFrame.lookAt(feet, V(eyeFrom.X, F, eyeFrom.Z))
	local atWork = CFrame.lookAt(feet, V(job.at.X, F, job.at.Z))
	local heard, lit = 0, 0
	local beat = 0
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
							Sfx.sting({ { 0, -13 }, { 0, -12 }, { 0, -6 }, { 0.05, 6 }, { 0.09, 7 } }, 0.5, 0.9)
							Motion.shake(0.4)
							say(if hat then `{Scenes.a(hat :: string, true)}'s hat.` else "They saw you.")
						end
					end
				end
			end
			if t > beat then
				beat += 0.86
				Sfx.play("heart")
			end
			lit = b
			light.Brightness = 2 * lit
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
					for i, p in eyeParts do
						p.CFrame = CF(head + toCam.RightVector * (if i == 1 then -0.21 else 0.21))
					end
					for _, e in eyes do
						e.ImageTransparency = gaze
					end
				elseif fig.model.Parent then
					fig.model:Destroy()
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
			stage:Destroy()
			Crew.clearFrom = math.huge
			if mine == token then
				done()
				after()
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
	Sfx.play("whoosh")
	Sfx.sting({ { 0, -5 }, { 0.5, -9 }, { 1, -12 } }, 0.4, 0.9)
	Motion.spring(board, { Position = UDim2.new(0.5, 0, 0.87, -14) }, 1.9, 0.75)
	rowName.set("", true)
	rowFate.set("", true)
	rowFate.color(if who.traitor then Color3.fromRGB(255, 92, 78) else P.Mint)
	local function mid(text: string): string
		text = string.upper(string.sub(text, 1, 20))
		return string.rep(" ", math.floor((20 - #text) / 2)) .. text
	end
	task.delay(0.45, function()
		rowName.set(mid(tostring(who.name)))
	end)
	task.delay(2.2, function()
		if mine ~= token then
			return
		end
		rowFate.set(mid(if who.traitor then "was a traitor" else "was innocent"))
		task.wait(0.5)
		if who.traitor then
			Sfx.play("reward")
		else
			Sfx.sting({ { 0, -8 }, { 0.12, -9 }, { 0.3, -13 } }, 0.5, 0.9)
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
