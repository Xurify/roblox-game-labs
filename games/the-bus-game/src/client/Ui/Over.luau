--!strict
--[[ Over: what hangs over heads and things: the wish of a kid, a question mark, a paw that points.
  Over.want(figure, want?, gave?)     a felt patch 5.5 above the floor. nil: helped, it comes off; gave: it gave up, the patch falls
  Over.ring(figure, k?)               a ring around it that runs out: 1 full, 0 over. Without a wish it hangs there alone
  Over.doubt(figure, on)              a tag with a question mark
  Over.paw(at, stripe)                4 seconds in the colour of a coat
  Over.step(dt)    Over.clear() ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Words = require(ReplicatedStorage.Shared.Words)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Ring = require(script.Parent.Ring)
local Set = require(script.Parent.Set)

local Over = {}
type Hung = {
	flat: Frame,
	wide: UDim2,
	gui: BillboardGui,
	at: Attachment,
	by: any,
	body: Frame,
	size: UIScale,
	k: Move.Spring,
	turn: Move.Spring,
	t: number,
	what: string,
	left: number?, -- seconds since it was taken away
	gave: boolean,
	kind: "wish" | "doubt",
	seed: number,
	ring: Ring.Ring?,
	left_: number?, -- what the ring shows
	waited: number,
}
local wishes: { [any]: Hung } = {}
local doubts: { [any]: Hung } = {}
local leaving: { Hung } = {}
local paws: { { gui: Frame, at: Vector3, wide: UDim2, size: UIScale, k: Move.Spring, ring: ImageLabel, img: ImageLabel, t: number } } =
	{}

-- Glass draws only what is solid behind it and wipes out everything see-through in between: every patch before a window had a
-- hole. So what hangs over a head is drawn flat on the screen while I am in the bus, at the size it has in the room. From
-- outside it is a billboard again and stays behind the walls
local flats: ScreenGui? = nil
local function flat(): Frame
	local g = flats
	if not g then
		local new = Instance.new("ScreenGui")
		new.Name = "Patches"
		new.IgnoreGuiInset = true
		new.ResetOnSpawn = false
		new.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		new.DisplayOrder = 2
		new.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
		flats, g = new, new
	end
	local f = Instance.new("Frame")
	f.Name = "Patch"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Visible = false
	f.Parent = g
	return f
end
Over.half, Over.low = 0, 0 -- the clock of the storm hangs here: nothing may lie behind it
local function lay(f: Frame, cam: Camera, at: Vector3, size: UDim2)
	local p = cam:WorldToViewportPoint(at)
	f.Visible = p.Z > 0.6
	if f.Visible then
		local stud = cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2) * p.Z)
		-- very near it would fill the picture
		local most = cam.ViewportSize.Y * 0.2
		local w, h = size.X.Scale * stud + size.X.Offset, size.Y.Scale * stud + size.Y.Offset
		local k = math.min(1, most / h)
		f.Size = UDim2.fromOffset(w * k, h * k)
		local mid = cam.ViewportSize.X / 2
		local side = if p.X < mid then -1 else 1
		local aside = math.max(0, Over.half + w * k / 2 - math.abs(p.X - mid))
		local under = math.clamp((Over.low + 24 - (p.Y - h * k / 2)) / 48, 0, 1)
		f.Position = UDim2.fromOffset(p.X + side * aside * (if Over.half > 0 then under else 0), p.Y)
		f.ZIndex = math.max(1, 2000 - math.floor(p.Z * 10))
	end
end

-- the first three times a picture says what it means
local TIMES = 3
local met: { [string]: number } = {}
local function caption(body: Frame, what: string)
	met[what] = (met[what] or 0) + 1
	if met[what] > TIMES then
		return
	end
	local l = Instance.new("TextLabel")
	l.Name = "Means"
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.fromScale(0.5, 0.98)
	l.Size = UDim2.fromScale(1.7, 0.3)
	l.BackgroundColor3 = Color3.fromHex("2A2145")
	l.BorderSizePixel = 0
	l.FontFace = Look.BIG
	l.TextColor3 = Color3.fromHex("FFF1D2")
	l.TextScaled = true
	l.Text = Words.get("patch_" .. what)
	l.ZIndex = 3
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.3, 0)
	c.Parent = l
	local p = Instance.new("UIPadding")
	p.PaddingTop, p.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0)
	p.PaddingLeft, p.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
	p.Parent = l
	l.Parent = body
end

local function hang(by: any, kind: "wish" | "doubt", what: string, picture: string): Hung
	-- 1.9 studs, and never smaller than the second number in pixels: readable from the other end of the bus
	local small = Set.small()
	local size = if kind == "wish"
		then UDim2.new(1.75, if small then 14 else 22, 1.75, if small then 14 else 22)
		else UDim2.new(1.15, if small then 10 else 16, 1.45, if small then 12 else 20)
	if what == "frozen" then
		-- this one has a clock that everybody has to read, also from the other end of the bus
		size = UDim2.new(2.3, if small then 24 else 38, 2.3, if small then 24 else 38)
	end
	local gui, at = Set.hang(kind, size, { far = 90, light = if kind == "wish" then 0.25 else 0.3 })
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = gui
	local img = Goods.image(body, picture, 0, 0)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	return {
		flat = flat(),
		wide = size,
		gui = gui,
		at = at,
		by = by,
		body = body,
		size = Move.scale(body, 0.01),
		k = Move.spring(0, 15, 0.42),
		turn = Move.spring(-40, 10, 0.3),
		t = 0,
		waited = 0,
		what = what,
		left = nil,
		gave = false,
		kind = kind,
		seed = (tostring(what):len() * 1.7 + #leaving) % 6,
	}
end
local function off(h: Hung, gave: boolean)
	h.left, h.gave = 0, gave
	table.insert(leaving, h)
end

function Over.want(figure: any, want: string?, gave: boolean?, mute: boolean?)
	local have = wishes[figure]
	if have and have.what == want then
		return
	end
	if have then
		wishes[figure] = nil
		off(have, gave == true)
		Move.sound(if gave then "signs_gave_up" else "signs_helped", 0.6)
	end
	if want then
		local h = hang(figure, "wish", want, "wish_" .. want)
		h.k.to, h.turn.to = 1, 0
		if not mute then
			caption(h.body, want)
		end
		wishes[figure] = h
		Move.sound("signs_wish", 0.45)
	end
end
-- how long somebody waits before he gives up, seconds (Tune.WAIT). Nil: no clocks of its own
Over.patience = nil :: number?
Over.hold = false -- in the storm wave nobody's clock runs, except for those who are afraid
local rings: { [any]: number } = {}
function Over.ring(figure: any, k: number?)
	rings[figure] = k
	local h = wishes[figure]
	if k and not h then
		-- somebody whom nothing ails but the time: thunder is the picture for "hurry"
		Over.want(figure, "scared", nil, true)
		h = wishes[figure]
	end
	if h then
		h.left_ = k
	end
end
function Over.doubt(figure: any, on: boolean)
	local have = doubts[figure]
	if on and not have then
		local h = hang(figure, "doubt", "?", "doubt")
		h.k.to, h.turn.to = 1, 0
		doubts[figure] = h
		Move.sound("signs_doubt", 0.6)
	elseif not on and have then
		doubts[figure] = nil
		off(have, false)
	end
end

function Over.paw(at: Vector3, stripe: number)
	local small = Set.small()
	local gui = flat()
	local wide = UDim2.new(1.5, if small then 24 else 34, 1.5, if small then 24 else 34)
	local ring = Goods.image(gui, "pawring", 0, 0)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.ImageColor3 = Look.STRIPE[stripe] or Look.CREAM
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	body.ZIndex = 2
	body.Rotation = math.random(-14, 14)
	body.Parent = gui
	local img = Goods.image(body, "pawmark", 0, 0)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.ImageColor3 = Look.STRIPE[stripe] or Look.CREAM
	-- it lands: large, then flat on the thing
	local k = Move.spring(1.7, 22, 0.5)
	k.to = 1
	table.insert(
		paws,
		{ gui = gui, at = at, wide = wide, size = Move.scale(body, 1.7), k = k, ring = ring, img = img, t = 0 }
	)
	Move.sound("signs_paw", 0.8)
end

local function follow(h: Hung)
	local at = Set.place(h.by)
	if at then
		local inside = math.abs(at.X) < 9 and math.abs(at.Z) < 25 and at.Y < 6
		local y = if inside then 5.5 else at.Y + 4.4
		if h.kind == "doubt" then
			-- beside the head, so that the wish stays free
			h.at.WorldPosition = Vector3.new(at.X, y - 0.5, at.Z + 0.95)
		else
			-- close to my eyes it hangs a little lower, or it would be out of the picture
			local cam = workspace.CurrentCamera
			local far = if cam then (cam.CFrame.Position - at).Magnitude else 20
			local low = if inside then math.clamp((9 - far) / 5, 0, 1) * 0.45 else 0
			h.at.WorldPosition = Vector3.new(at.X, y - low, at.Z)
		end
	end
end
function Over.step(dt: number)
	local calm = Move.calm()
	local eye = workspace.CurrentCamera
	local mine = if eye then eye.CFrame.Position else Vector3.zero
	local inside = eye ~= nil and math.abs(mine.X) < 9 and math.abs(mine.Z) < 25 and mine.Y < 14
	local function show(h: Hung)
		if inside and eye then
			if h.body.Parent ~= h.flat then
				h.body.Parent = h.flat
			end
			lay(h.flat, eye, h.at.WorldPosition, h.wide)
		elseif h.body.Parent ~= h.gui then
			h.body.Parent = h.gui
			h.flat.Visible = false
		end
	end
	for _, map in { wishes, doubts } do
		for _, h in map do
			follow(h)
			show(h)
			h.t += dt
			local k = h.left_
			local all = Over.patience
			if h.kind == "wish" and h.what ~= "asleep" and h.what ~= "draw" and not k and all then
				if Over.hold and h.what ~= "scared" then
					h.waited -= dt
				end
				h.waited += dt
				-- the clock only comes when it begins to matter
				k = 1 - h.waited / all
				k = if (k :: number) < 0.6 then k else nil
			end
			local r = h.ring
			if k and not r then
				r = Ring.new(h.body, 0)
				r.frame.Size = UDim2.fromScale(1.22, 1.22)
				h.ring = r
			end
			if r then
				r.frame.Visible = k ~= nil
				if k then
					r.set(k)
				end
			end
			h.size.Scale = math.max(0.01, h.k:step(dt))
			local sway = if calm then 0 else math.sin(h.t * 1.6 + h.seed) * 3.2
			-- somebody who waits long gets restless: a little hop every now and then
			local hop = 0
			if h.t > 14 and not calm then
				local b = (h.t * 0.9) % 1.6
				hop = if b < 0.5 then math.sin(b / 0.5 * math.pi) * 0.09 else 0
			end
			h.body.Position = UDim2.fromScale(0.5, 0.5 - hop)
			h.body.Rotation = h.turn:step(dt) + sway + hop * 40
		end
	end
	for i = #leaving, 1, -1 do
		local h = leaving[i]
		local t = (h.left or 0) + dt
		h.left = t
		show(h)
		if h.gave then
			-- lets go and falls like a leaf
			h.body.Position = UDim2.fromScale(0.5 + math.sin(t * 7) * 0.3 * t, 0.5 + t * t * 3)
			h.body.Rotation = math.sin(t * 7) * 40
			h.size.Scale = math.max(0.01, 1 - math.max(0, t - 0.4) * 2.4)
		else
			-- a small jump for joy, then it spins away
			local k = if t < 0.12 then 1 + t * 2.6 else 1.31 - (t - 0.12) * 4.2
			h.size.Scale = math.max(0.01, k)
			h.body.Rotation = (t * t) * 900
			h.body.Position = UDim2.fromScale(0.5, 0.5 - math.sin(math.min(1, t / 0.42) * math.pi / 2) * 0.55)
		end
		if t > 0.8 or h.size.Scale <= 0.02 then
			h.flat:Destroy()
			h.gui:Destroy()
			h.at:Destroy()
			table.remove(leaving, i)
		end
	end
	for i = #paws, 1, -1 do
		local p = paws[i]
		p.t += dt
		if eye then
			lay(p.gui, eye, p.at, p.wide)
		end
		local out = math.clamp((p.t - 3.6) / 0.4, 0, 1)
		p.size.Scale = p.k:step(dt) * (1 + (if calm then 0 else math.sin(p.t * 5) * 0.03)) * (1 - out * 0.3)
		p.img.ImageTransparency = out
		local r = math.min(1, p.t / 0.45)
		p.ring.Size = UDim2.fromScale(0.7 + r * 1.3, 0.7 + r * 1.3)
		p.ring.ImageTransparency = 0.25 + r * 0.75
		if out >= 1 then
			p.gui:Destroy()
			table.remove(paws, i)
		end
	end
end
function Over.clear()
	for _, map in { wishes, doubts } :: { { [any]: Hung } } do
		for f, h in map do
			map[f] = nil
			h.flat:Destroy()
			h.gui:Destroy()
			h.at:Destroy()
		end
	end
end

return Over
