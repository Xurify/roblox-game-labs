--!strict
-- Prize trunk moment: rattle, burst, and the costume walks out dancing.
local Booth = require(script.Parent.Booth)
local Cast = require(script.Parent.Cast.Cast)
local Hud = require(script.Parent.Hud)
local Icons = require(script.Parent.Kit.Icons)
local Motion = require(script.Parent.Kit.Motion)
local P = require(script.Parent.Palette)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Sound = require(script.Parent.Sound)
local Ui = require(script.Parent.Ui)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local RunService = game:GetService("RunService")

local Reveal = {}
local new, label = Ui.new, Ui.label
local off, scale, V2 = UDim2.fromOffset, UDim2.fromScale, Vector2.new

local send: (string, any?) -> () = function(_: string, _: any?) end
local gui: ScreenGui
local waiting: { any } = {}
local open = false
Reveal.onClose = nil :: (() -> ())?
local closeNow: (() -> ())? = nil
local cut = false

-- The real odds of the rare part of this prize, from the same table the server rolls on.
function Reveal.oneIn(d: any): number
	local m = Ui.mutation(d.mutation)
	if m then
		return m.oneIn
	end
	local sum = 0
	for _, w in Config.RarityWeights :: any do
		sum += w
	end
	return math.max(1, math.round(sum / ((Config.RarityWeights :: any)[d.rarity] or sum)))
end

local function rays(parent: Instance, color: Color3, loud: boolean): Frame
	local f: Frame = new("Frame", parent, {
		Name = "Rays",
		AnchorPoint = V2(0.5, 0.5),
		Position = off(700, 380),
		Size = off(10, 10),
		BackgroundTransparency = 1,
		ZIndex = 1,
	})
	for i = 1, 9 do
		local r: Frame = new("Frame", f, {
			AnchorPoint = V2(0.5, 0.5),
			Position = scale(0.5, 0.5),
			Size = off(92, 2100),
			Rotation = i * 20,
			BackgroundColor3 = color,
			BackgroundTransparency = if loud then 0 else 0.35,
		})
		new("UIGradient", r, {
			Rotation = 90,
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.32, if loud then 0.25 else 0.5),
				NumberSequenceKeypoint.new(0.5, 0),
				NumberSequenceKeypoint.new(0.68, if loud then 0.25 else 0.5),
				NumberSequenceKeypoint.new(1, 1),
			}),
		})
	end
	return f
end

local function play(d: any)
	open, cut = true, false
	Hud.hide("reveal", true)
	local mutation = Ui.mutation(d.mutation)
	local color = if mutation then mutation.color else Ui.rarity(d.rarity)
	local grand = d.rarity == "Legendary" or d.rarity == "Epic" or d.mutation ~= nil
	local dim: TextButton = new(
		"TextButton",
		gui,
		{ Name = "RevealDim", Size = scale(1, 1), BackgroundColor3 = P.ChocolateDark, BackgroundTransparency = 1 }
	)
	Motion.tween(dim, 0.2, { BackgroundTransparency = 0.04 })
	local fit: Frame = new(
		"Frame",
		dim,
		{ AnchorPoint = V2(0.5, 0.5), Position = scale(0.5, 0.5), Size = off(1400, 860), BackgroundTransparency = 1 }
	)
	local k = Instance.new("UIScale")
	k.Parent = fit
	local v = Screen.viewport()
	k.Scale = math.min(v.Y / 860, v.X / 1000)

	-- the trunk
	local box: Frame = new("Frame", fit, {
		AnchorPoint = V2(0.5, 0.5),
		Position = off(700, -260),
		Size = off(460, 420),
		BackgroundTransparency = 1,
		ZIndex = 4,
	})
	Hud.prop(box, "PrizeTrunk", { yaw = 32, pitch = 16, zoom = 1.15 })
	Motion.spring(box, { Position = off(700, 440) }, 2.6, 0.55)
	Sfx.play("whoosh")
	task.wait(0.32)
	Sfx.play("thump")
	Motion.shake(0.3)
	local skip = false
	local c = dim.Activated:Connect(function()
		skip = true
	end)
	Sound.drumroll(if grand then 1.3 else 0.9)
	for i = 1, if grand then 4 else 3 do
		if skip then
			break
		end
		Motion.impulse(box, "Rotation", (if i % 2 == 0 then -1 else 1) * (180 + i * 90), 6, 0.25)
		Motion.pop(box, 0.12 + i * 0.05)
		Sfx.play("knock", { pitch = 0.9 + i * 0.12 })
		task.wait(0.27)
	end
	c:Disconnect()

	-- burst
	local flash: Frame = new("Frame", dim, { Size = scale(1, 1), BackgroundColor3 = P.Light, ZIndex = 30 })
	Motion.tween(flash, 0.35, { BackgroundTransparency = 1 })
	Sfx.play("trunk")
	Sfx.play(if grand then "grand" else "ready")
	Sound.applause(if grand then 2.4 else 1.2, 0.9)
	Motion.shake(if grand then 0.7 else 0.4)
	box:Destroy()
	-- the studio takes the colour of the prize
	local night = color:Lerp(Color3.new(0, 0, 0), if mutation then 0.74 else 0.8)
	dim.BackgroundColor3 = night
	local fan = rays(fit, color, mutation ~= nil)
	if mutation then
		for i, r in { 640, 520, 400 } do
			local ring: Frame = new("Frame", fit, {
				Name = "Halo",
				AnchorPoint = V2(0.5, 0.5),
				Position = off(700, 400),
				Size = off(r, r),
				BackgroundColor3 = color:Lerp(P.Light, i * 0.26),
				Corner = r / 2,
				ZIndex = 2,
			})
			Motion.enter(ring, 0.08 * i, 2.6, 0.5)
		end
	end
	Motion.enter(fan, 0.1, 2.4, 0.7)
	local spin = RunService.RenderStepped:Connect(function(dt)
		fan.Rotation += dt * 14
	end)
	local look = Cast.look(d.outfit, d.mutation, 4)
	local step = math.random(1, 4)
	local seed = math.random() * 9
	local function figure(x: number, y: number, z: number, o: Booth.Options)
		local f: Frame = new("Frame", fit, {
			AnchorPoint = V2(0.5, 0.5),
			Position = off(700 + x, 388 + y),
			Size = off(700, 600),
			BackgroundTransparency = 1,
			ZIndex = z,
		})
		o.dance, o.zoom, o.yaw, o.seed = step, 1, 14, seed
		Booth.show(f, look, o)
		Motion.enter(f, 0.15, 3, 0.42)
	end
	if mutation then
		-- rim light on both shoulders, in the colour of the finish
		local rim = color:Lerp(P.Light, 0.35)
		figure(-7, -4, 4, { flat = rim })
		figure(7, -4, 4, { flat = rim })
	end
	figure(0, 0, 5, {
		plinth = if mutation then color else P.Tomato,
		light = if mutation then color:Lerp(Color3.new(1, 1, 1), 0.45) else nil,
	})
	local name = Ui.lettering(
		fit,
		string.upper(d.label),
		if #d.label > 18 then 58 else 76,
		{ size = off(1200, 96), pos = off(700, 694), anchor = V2(0.5, 0.5), z = 7 },
		{ P.ChocolateDark, color, P.ChocolateDark },
		5
	)
	Motion.enter(name.root, 0.4, 4, 0.45)
	local function tag(text: string, x: number, w: number, bg: Color3, ink: Color3)
		local t: Frame = new("Frame", fit, {
			AnchorPoint = V2(0.5, 0.5),
			Position = off(x, 44),
			Size = off(w, 56),
			BackgroundColor3 = bg,
			Corner = 14,
			Stroke = { P.ChocolateDark, 4 },
			ZIndex = 8,
		})
		label(t, text, 28, ink, { font = Ui.Display })
		Motion.enter(t, 0.4, 4, 0.45)
	end
	local rarityInk = if d.rarity == "Rare" or d.rarity == "Common" then P.ChocolateDark else P.Cream
	if mutation then
		-- the finish is the rare part, so it gets the big plate and the real odds
		tag(`{string.upper(d.rarity)} COSTUME`, 478, 330, Ui.rarity(d.rarity), rarityInk)
		tag(`{string.upper(mutation.name)}  1 IN {mutation.oneIn}`, 880, 450, color, mutation.ink)
	else
		tag(`{string.upper(d.rarity)}  1 IN {Reveal.oneIn(d)}`, 700, 330, color, rarityInk)
	end
	-- scraps of ticket paper
	for i = 1, if mutation then 70 else 34 do
		local bit: Frame = new("Frame", fit, {
			AnchorPoint = V2(0.5, 0.5),
			Position = off(700, 430),
			Size = off(math.random(12, 22), math.random(8, 14)),
			Rotation = math.random(0, 360),
			BackgroundColor3 = if mutation
				then ({ color, P.Light, color:Lerp(P.Light, 0.5) })[i % 3 + 1]
				else P.Stripes[i % #P.Stripes + 1],
			ZIndex = 6,
		})
		local a = math.random() * math.pi * 2
		local r = math.random(260, 620)
		Motion.tween(bit, 1.5 + math.random(), {
			Position = off(700 + math.cos(a) * r, 430 + math.sin(a) * r * 0.7 + 260),
			Rotation = math.random(-500, 500),
			BackgroundTransparency = 1,
		}, Enum.EasingStyle.Quad)
	end
	local shut = false
	if mutation then
		-- the finish sheds sparks for as long as you look at it
		task.spawn(function()
			while not shut and fit.Parent do
				local x = 700 + math.random(-230, 230)
				local size = math.random(8, 20)
				local spark: Frame = new("Frame", fit, {
					AnchorPoint = V2(0.5, 0.5),
					Position = off(x, math.random(420, 610)),
					Size = off(size, size),
					Rotation = 45,
					BackgroundColor3 = color:Lerp(P.Light, math.random() * 0.7),
					ZIndex = 6,
				})
				Motion.tween(spark, 1.3, {
					Position = off(x + math.random(-50, 50), math.random(90, 300)),
					Size = off(2, 2),
					Rotation = 225,
				})
				task.delay(1.3, function()
					spark:Destroy()
				end)
				task.wait(0.06)
			end
		end)
	end
	local function close()
		if shut then
			return
		end
		shut = true
		closeNow = nil
		spin:Disconnect()
		Motion.tween(k, 0.16, { Scale = k.Scale * 0.86 })
		Motion.tween(dim, 0.16, { BackgroundTransparency = 1 })
		task.wait(0.1)
		dim:Destroy()
		if #waiting > 0 then
			play(table.remove(waiting, 1))
		else
			open = false
			Hud.hide("reveal", false)
			local f = Reveal.onClose
			if f then
				f()
			end
		end
	end
	closeNow = close
	if cut then
		close()
		return
	end
	task.wait(0.35)
	if shut then
		return
	end
	local wear = Ui.button(fit, {
		name = "WearPrize",
		text = "WEAR IT",
		icon = "tshirt",
		color = P.Tomato,
		size = off(280, 80),
		pos = off(546, 784),
		anchor = V2(0.5, 0.5),
		px = 32,
		radius = 22,
		key = "E",
		pad = "xbox-a",
		z = 9,
		on = function()
			send("equip", { uid = d.uid })
			close()
		end,
	})
	local keep = Ui.button(fit, {
		name = "KeepPrize",
		text = "KEEP IT",
		icon = "clothes-hanger",
		color = P.Teal,
		size = off(280, 80),
		pos = off(854, 784),
		anchor = V2(0.5, 0.5),
		px = 32,
		radius = 22,
		z = 9,
		on = close,
	})
	Motion.enter(wear.root, 0.5, 4, 0.5)
	Motion.enter(keep.root, 0.5, 4, 0.5)
	-- never strand someone who walked away
	task.delay(12, close)
end

function Reveal.show(d: any)
	if open then
		table.insert(waiting, d)
	else
		task.spawn(play, d)
	end
end
-- The prize is already theirs, so anything that needs the screen may cut in.
function Reveal.close()
	table.clear(waiting)
	cut = true
	local f = closeNow
	if f then
		task.spawn(f)
	end
end
function Reveal.isOpen(): boolean
	return open
end
function Reveal.init(sendFn: (string, any?) -> ())
	send = sendFn
	gui = Screen.layer("Reveal", 44, true)
	local _ = Icons
end

return Reveal
