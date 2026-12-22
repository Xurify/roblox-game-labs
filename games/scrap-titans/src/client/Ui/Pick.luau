--!strict
-- First choice: three box lids on the bench, each with its machine climbing out of the picture.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Parent.Art)
local BotBuilds = require(ReplicatedStorage.Shared.Sim.BotBuilds)
local Box = require(script.Parent.Box)
local CameraDrive = require(script.Parent.Parent.CameraDrive)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Doll = require(script.Parent.Doll)
local Look = require(script.Parent.Parent.Mech.Look)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Pick = {}
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center

type Kit = {
	id: string,
	name: string,
	line: string,
	no: string,
	button: string,
	a: Color3,
	b: Color3,
	c: Color3,
	field: Color3,
}
local KITS: { Kit } = {
	{
		id = "Scrapper",
		name = "SCRAPPER",
		line = "Four blasters. Gets close.",
		no = "No. 01",
		button = "red",
		a = Art.RedDeep,
		b = Art.Red,
		c = Art.Yellow,
		field = rgb(250, 226, 170),
	},
	{
		id = "Longshot",
		name = "LONGSHOT",
		line = "Two rail guns. Stays far.",
		no = "No. 02",
		button = "blue",
		a = Art.BlueDeep,
		b = Art.Blue,
		c = rgb(140, 206, 255),
		field = rgb(214, 232, 246),
	},
	{
		id = "Bruiser",
		name = "BRUISER",
		line = "Thick armour. Never backs off.",
		no = "No. 03",
		button = "yellow",
		a = rgb(148, 88, 6),
		b = Art.Yellow,
		c = rgb(255, 244, 200),
		field = rgb(255, 232, 150),
	},
}

local gui: ScreenGui? = nil
local chosen = false
local onPick: (string) -> () = function(_: string) end

local SPECS: { [string]: { number } } = { Scrapper = { 5, 3, 4 }, Longshot = { 4, 2, 5 }, Bruiser = { 2, 5, 3 } }

local function card(parent: Instance, kit: Kit, x: number, i: number)
	local W, H = 440, 610
	local slot =
		Box.frame(parent, { pos = UDim2.fromOffset(x, 172), size = UDim2.fromOffset(W, H), name = kit.id .. "Card" })
	local root = Box.frame(slot, {})
	Box.panel(root, "card", { size = UDim2.new(1, 8, 1, 10) })
	-- the picture
	local art = Box.frame(root, { pos = UDim2.fromOffset(18, 18), size = UDim2.fromOffset(W - 36, 372) }, kit.field)
	art.ClipsDescendants = true
	Box.outline(art, 4)
	Box.bands(art, {}, 118, {
		{ kit.a, 0.2 },
		{ kit.b, 0.5 },
		{ kit.c, 0.565 },
		{ Art.White, 0.6 },
		{ kit.field, 1 },
	})
	for n = 0, 6 do
		-- speed lines behind the machine
		local l = Box.frame(art, {
			pos = UDim2.fromScale(0.5, 0.62),
			size = UDim2.fromOffset(700, 3 + n % 3),
			anchor = Vector2.new(0, 0.5),
			rot = -160 + n * 23,
		}, Art.White)
		l.BackgroundTransparency = 0.72
	end
	local floor = Box.frame(art, { pos = UDim2.fromScale(0, 0.86), size = UDim2.fromScale(1, 0.2) }, kit.a)
	floor.BackgroundTransparency = 0.35
	local bp = BotBuilds.starter(kit.id, Defs.cpuOf)
	local view = Doll.portrait(root, bp.blocks :: any, Look.scheme(kit.id, "own"), {
		pos = UDim2.fromOffset(-34, -92),
		size = UDim2.fromOffset(W + 68, 500),
		yaw = 208,
		pitch = 3,
		zoom = 1.12,
		z = 4,
		pose = 0.35 + i * 0.2,
		ambient = rgb(150, 142, 164),
		light = rgb(255, 238, 214),
		dir = Vector3.new(0.8, -0.8, 1),
	})
	-- lettering
	Box.title(root, {
		text = kit.name,
		px = 62,
		color = if kit.button == "yellow" then Art.Yellow else Art.White,
		x = C,
		pos = UDim2.fromOffset(0, 346),
		size = UDim2.new(1, 0, 0, 72),
		z = 6,
		rot = -3,
	})
	Box.text(root, {
		text = kit.no,
		px = 18,
		font = Art.Kit,
		color = Art.White,
		stroke = 3,
		pos = UDim2.fromOffset(34, 28),
		size = UDim2.fromOffset(120, 28),
		z = 5,
	})
	Box.text(root, {
		text = "1/1",
		px = 18,
		font = Art.Kit,
		color = Art.White,
		stroke = 3,
		x = Enum.TextXAlignment.Right,
		pos = UDim2.new(1, -134, 0, 28),
		size = UDim2.fromOffset(100, 28),
		z = 5,
	})
	Box.text(
		root,
		{ text = kit.line, px = 20, x = C, pos = UDim2.fromOffset(16, 414), size = UDim2.new(1, -32, 0, 30), z = 5 }
	)
	-- spec pips
	local spec = SPECS[kit.id]
	for n, word in { "SPEED", "ARMOUR", "FIRE" } do
		local sx = 34 + (n - 1) * 126
		Box.text(
			root,
			{ text = word, px = 17, x = C, pos = UDim2.fromOffset(sx, 446), size = UDim2.fromOffset(120, 24), z = 5 }
		)
		for p = 1, 5 do
			local f = Box.frame(
				root,
				{ pos = UDim2.fromOffset(sx + 12 + (p - 1) * 20, 472), size = UDim2.fromOffset(15, 18), z = 5 },
				if p <= spec[n] then kit.b else rgb(200, 190, 168)
			)
			Box.outline(f, 2.5)
		end
	end
	local function go()
		if chosen then
			return
		end
		chosen = true
		Sfx.play("stamp")
		Motion.spring(Motion.scaleOf(root), { Scale = 1.08 }, 6, 0.4)
		onPick(kit.id)
	end
	Box.button(root, {
		text = "BUILD IT",
		px = 32,
		color = kit.button,
		key = tostring(i),
		pos = UDim2.fromOffset(30, 508),
		size = UDim2.new(1, -60, 0, 76),
		z = 6,
		name = kit.id,
		click = go,
	})
	-- the whole lid is the button
	local hit = Instance.new("TextButton")
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.new(1, 0, 0, 500)
	hit.ZIndex = 8
	hit.Parent = root
	hit.Activated:Connect(go)
	local over = false
	local function hover(on: boolean)
		if over ~= on and not chosen then
			over = on
			if on then
				Sfx.play("hover")
			end
			Motion.spring(root, {
				Position = UDim2.fromOffset(0, if on then -18 else 0),
				Rotation = if on then (if i == 1 then -1.5 elseif i == 3 then 1.5 else 0) else 0,
			}, 5, 0.55)
			Motion.spring(Motion.scaleOf(view), { Scale = if on then 1.07 else 1 }, 5, 0.5)
		end
	end
	slot.MouseEnter:Connect(function()
		hover(true)
	end)
	slot.MouseLeave:Connect(function()
		hover(false)
	end)
	-- a small breath, so the shelf never sits still
	local t0 = os.clock() + i
	local c: RBXScriptConnection
	c = RunService.RenderStepped:Connect(function()
		if not view:IsDescendantOf(game) then
			c:Disconnect()
			return
		end
		view.Position = UDim2.fromOffset(-34, -92 + math.sin((os.clock() - t0) * 1.7) * 4)
	end)
	slot.Position = UDim2.fromOffset(x, 172 + 900)
	task.delay(i * 0.07, function()
		Motion.spring(slot, { Position = UDim2.fromOffset(x, 172) }, 3.4, 0.68)
		Sfx.play("open")
	end)
	return go
end

function Pick.view(_: number): (CFrame, number?)
	local t = os.clock() * 0.12
	return CFrame.lookAt(Vector3.new(18 + math.sin(t) * 5, 9, 118), Vector3.new(-6, 66, -330)), 56
end

function Pick.show(pick: (string) -> ())
	if gui then
		return
	end
	chosen = false
	onPick = pick
	CameraDrive.cine(Pick.view)
	local g = Screen.layer("Pick", 30, true)
	gui = g
	local shade = Box.frame(g, {}, rgb(40, 16, 30))
	shade.BackgroundTransparency = 1
	Motion.tween(shade, 0.4, { BackgroundTransparency = 0.55 })
	local sheet = Box.sheet(g)
	local head = Box.frame(
		sheet,
		{ pos = UDim2.fromScale(0.5, 0), size = UDim2.fromOffset(620, 78), anchor = Vector2.new(0.5, 0) }
	)
	Box.panel(head, "tag-red", { rot = -2 })
	Box.title(head, { text = "PICK A KIT", px = 54, color = Art.White, x = C, rot = -2, z = 3 })
	Motion.enter(head, 0.3, 4, 0.5)
	local picks: { () -> () } = {}
	for i, kit in KITS do
		table.insert(picks, card(sheet, kit, 40 + (i - 1) * 480, i))
	end
	local link: RBXScriptConnection
	link = UserInputService.InputBegan:Connect(function(io: InputObject)
		local n = ({
			[Enum.KeyCode.One] = 1,
			[Enum.KeyCode.Two] = 2,
			[Enum.KeyCode.Three] = 3,
			[Enum.KeyCode.ButtonA] = 1,
		} :: { [Enum.KeyCode]: number })[io.KeyCode]
		if gui ~= g then
			link:Disconnect()
		elseif n and picks[n] then
			picks[n]()
		end
	end)
end

function Pick.hide()
	local g = gui
	if g then
		gui = nil
		g:Destroy()
	end
end

return Pick
