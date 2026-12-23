--!strict
-- On the porch: who you are, what you own, and the one thing to do.
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Motion = require(Client.Kit.Motion)
local Pointer = require(script.Parent.Pointer)
local Portrait = require(script.Parent.Portrait)
local Scene = require(Client.World.Scene)
local Screen = require(Client.Kit.Screen)
local State = require(Client.State)

local Yard = {}
local U, V = UDim2.new, Vector2.new

local canvas: Frame
local me: Frame, purse: Frame, act: Frame, ask: Frame
local shown = false
local role = ""
local bones = 0
local spot: string? = nil

Yard.hunt = (nil :: any) :: () -> ()
Yard.open = (nil :: any) :: (string?) -> ()

-- Things in the lodge you can walk up to, and the page each one opens.
local STATIONS = {
	{ at = Vector3.new(0, 0, -40), page = "Hunt", words = "Choose your hunter" },
	{ at = Vector3.new(21, 0, -34), page = "Workshop", words = "Workbench" },
	{ at = Vector3.new(16, 0, -56), page = "Merchant", words = "Merchant" },
	{ at = Vector3.new(-15, 0, -60), page = "Records", words = "Contracts" },
	{ at = Vector3.new(-20, 0, -30), page = "Trophies", words = "Trophy wall" },
}

local EVENT = { BloodMoon = "Blood Moon", Stampede = "Stampede", Chaos = "Chaos hunt" }

local draw = {} :: { [string]: any }

local function profile()
	local p = State.profile
	if not p then
		return
	end
	if p.preferredRole ~= role then
		role = p.preferredRole
		draw.mask:ClearAllChildren()
		Portrait.show(draw.mask, Portrait.mask(role), { yaw = 166, pitch = 4, zoom = 1.12 })
		Motion.pop(draw.mask, 0.8)
		draw.as.Text = role
	end
	if draw.rank.Text ~= tostring(p.rank) then
		draw.rank.Text = tostring(p.rank)
		Motion.pop(draw.rank, 1)
	end
	draw.next.Text = if p.nextLabel and p.nextLabel ~= "" then "Next: " .. p.nextLabel else "Apex hunter"
	draw.grow.set(p.nextProgress or p.progress or 0)
	if p.bones ~= bones then
		Motion.count(draw.bones, bones, p.bones, if bones == 0 then 0.01 else 0.7)
		if bones ~= 0 then
			Motion.pop(draw.bones, 0.8)
		end
		bones = p.bones
	end
end

function Yard.start()
	canvas = Brush.canvas("Yard", 10)
	canvas.Visible = false

	me = Brush.box(canvas, { size = UDim2.fromOffset(460, 128), pos = U(0, 26, 1, -22), anchor = V(0, 1) }, "Me")
	Brush.art(
		me,
		"daub",
		{ size = UDim2.fromOffset(140, 140), pos = UDim2.fromOffset(62, 64), anchor = V(0.5, 0.5) },
		Brush.Soot,
		0.2
	)
	draw.mask = Brush.box(
		me,
		{ size = UDim2.fromOffset(128, 128), pos = UDim2.fromOffset(62, 62), anchor = V(0.5, 0.5), z = 3 },
		"Mask"
	)
	Brush.text(
		me,
		"Rank",
		{ size = UDim2.fromOffset(80, 40), pos = UDim2.fromOffset(288, 20), z = 3 },
		{ size = 38, face = Brush.Display, outline = 2, align = "right" }
	)
	draw.rank = Brush.text(
		me,
		"1",
		{ size = UDim2.fromOffset(90, 56), pos = UDim2.fromOffset(378, 6), z = 3 },
		{ size = 54, face = Brush.Heavy, color = Brush.Amber, outline = 2 }
	)
	draw.grow =
		Brush.bar(me, { size = UDim2.fromOffset(290, 24), pos = UDim2.fromOffset(136, 64), z = 2 }, Brush.Amber, "long")
	draw.next = Brush.text(
		me,
		"",
		{ size = UDim2.fromOffset(440, 38), pos = UDim2.fromOffset(140, 88), z = 3 },
		{ size = 31, face = Brush.Strong, outline = 2 }
	)

	purse = Brush.box(canvas, { size = UDim2.fromOffset(300, 150), pos = U(1, -26, 0, 18), anchor = V(1, 0) }, "Purse")
	local tag = Brush.art(purse, "scrap", { size = UDim2.fromOffset(220, 64), pos = U(1, 0, 0, 0), anchor = V(1, 0) })
	Brush.art(tag, "bone", { size = UDim2.fromOffset(44, 44), pos = UDim2.fromOffset(20, 9), z = 2 }, Brush.Blood)
	draw.bones = Brush.text(
		tag,
		"0",
		{ size = U(1, -92, 1, -6), pos = UDim2.fromOffset(74, 0), z = 2 },
		{ size = 38, face = Brush.Heavy, color = Brush.Ink, align = "center" }
	)
	draw.event = Brush.text(
		purse,
		"",
		{ size = UDim2.fromOffset(340, 40), pos = U(1, -4, 0, 132), anchor = V(1, 0) },
		{ size = 31, face = Brush.Strong, align = "right", outline = 2 }
	)
	draw.lodge = Brush.button(
		purse,
		{ size = UDim2.fromOffset(200, 60), pos = U(1, 0, 0, 68), anchor = V(1, 0) },
		{ text = "Lodge", kind = "bone", size = 36, key = "Tab" },
		function()
			Yard.open(nil)
		end
	)

	act = Brush.box(canvas, { size = UDim2.fromOffset(380, 130), pos = U(0.5, 0, 1, -26), anchor = V(0.5, 1) }, "Act")
	Brush.button(
		act,
		{ size = UDim2.fromOffset(330, 92), pos = UDim2.fromScale(0.5, 1), anchor = V(0.5, 1) },
		{ text = "Hunt", kind = "blood", size = 58, key = "H" },
		function()
			Yard.hunt()
		end
	)
	draw.as = Brush.text(
		me,
		"",
		{ size = UDim2.fromOffset(170, 48), pos = UDim2.fromOffset(140, 14), z = 3 },
		{ size = 42, face = Brush.Display, outline = 2 }
	)

	ask = Brush.box(canvas, { size = UDim2.fromOffset(340, 64), pos = U(0.5, 0, 0.64, 0), anchor = V(0.5, 0.5) }, "Ask")
	ask.Visible = false
	draw.askButton = Brush.button(ask, {}, { text = "Open", kind = "bone", size = 28, key = "E" }, function()
		Yard.open(spot)
	end)

	local gate = Pointer.new(canvas, "skull", Brush.Blood, 62)
	gate.words = "The gate"
	gate.near = 14

	State.on("profile", profile)
	State.on("interact", function()
		if shown and spot then
			Yard.open(spot)
		end
	end)

	local gatePos = Vector3.new(0, Scene.ground(0, 118) + 13, 118)
	gate.at = gatePos
	local clock = 0
	RunService.Heartbeat:Connect(function(dt: number)
		if not shown then
			return
		end
		Pointer.from(Cast.feet)
		clock += dt
		if clock < 0.15 then
			return
		end
		clock = 0
		local q = State.profile and State.profile.quarry
		local out = q and q.open and q.open[#q.open]
		gate.words = if out then out.Name else "The gate"
		local near: any = nil
		local best = 11
		for _, s in STATIONS do
			local d = ((s.at - Cast.feet) * Vector3.new(1, 0, 1)).Magnitude
			if d < best then
				near, best = s, d
			end
		end
		local page = near and near.page
		if page ~= spot then
			spot = page
			ask.Visible = page ~= nil
			if near then
				draw.askButton.text(near.words)
				Motion.enter(ask, 0.8, 4, 0.6)
			end
		end
		local p = State.profile
		if p then
			local now = p.nextEventIn - (os.clock() - (p.heard or os.clock()))
			local on: string? = nil
			for id in p.events or {} do
				on = (EVENT :: any)[id]
			end
			local txt = if on
				then on .. " now"
				elseif p.nextEvent then ((EVENT :: any)[p.nextEvent] or p.nextEvent) .. " in " .. Brush.time(now)
				else ""
			if draw.event.Text ~= txt then
				draw.event.Text = txt
			end
			local col = if on then Brush.Blood:Lerp(Brush.Bone, 0.25) else Brush.Bone
			if draw.event.TextColor3 ~= col then
				draw.event.TextColor3 = col
			end
		end
	end)
	profile()
end

function Yard.show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	canvas.Visible = on
	if on then
		profile()
		local compact = Screen.compact()
		-- Set here, not at build time: the phone's viewport size arrives after start().
		draw.lodge.root.Size = UDim2.fromOffset(176, if compact then 88 else 56)
		draw.event.Position = U(1, -6, 0, if compact then 160 else 130)
		local rest = {
			{ me, U(0, 26, 1, -22), UDim2.fromOffset(-420, 0) },
			{ purse, U(1, -26, 0, 18), UDim2.fromOffset(340, 0) },
			{ act, U(0.5, 0, 1, if compact then -14 else -26), UDim2.fromOffset(0, 200) },
		}
		for i, r in rest do
			local o, at, off = r[1] :: Frame, r[2] :: UDim2, r[3] :: UDim2
			o.Position = at + off
			task.delay(0.05 * i, function()
				Motion.spring(o, { Position = at }, 3.4, 0.78)
			end)
		end
	end
end

return Yard
