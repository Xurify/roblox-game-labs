--!strict
--!native
-- A live flask: the liquid is redrawn from a small wave model, so it sloshes when you turn, drains when you throw,
-- bubbles while it brews and pops its cork.
local AssetService = game:GetService("AssetService")

local Theme = require(script.Parent.Theme)
local Motion = require(script.Parent.Kit.Motion)
local Art = require(script.Parent.Art)

local Flask = {}

local W, H = 90, 126
local SX, SY = 120 / W, 168 / H
local TOP, BOTTOM = 50, 151 -- liquid range in flask units
local mid = Vector2.new(0.5, 0.5)

local floor, sin, abs, min, max = math.floor, math.sin, math.abs, math.min, math.max

local mask: buffer? = nil
local shade: buffer? = nil
local function bake()
	local m, s = buffer.create(W * H), buffer.create(W * H * 4)
	for y = 0, H - 1 do
		for x = 0, W - 1 do
			local px, py = (x + 0.5) * SX - 60, (y + 0.5) * SY
			local d = Theme.flaskShape(px, py) + 6
			buffer.writeu8(m, y * W + x, floor(math.clamp(0.5 - d * 0.8, 0, 1) * 255))
			-- Round belly: bright on the lit flank, deep at the far side and at the foot.
			local v = 1.06 - 0.34 * math.clamp((px + 6) / 52, 0, 1) ^ 2 - 0.2 * math.clamp((py - 112) / 44, 0, 1)
			v += 0.16 * math.clamp(1 - abs(px + 26) / 16, 0, 1)
			buffer.writef32(s, (y * W + x) * 4, v)
		end
	end
	mask, shade = m, s
end

type Bubble = { x: number, y: number, r: number, v: number, w: number }
export type Flask = {
	root: GuiObject,
	body: Frame,
	w: number,
	element: string,
	slot: number,
	was: number,
	image: EditableImage?,
	liquid: ImageLabel,
	buf: buffer,
	level: number,
	tilt: number,
	tiltV: number,
	wave: number,
	phase: number,
	bubbles: { Bubble },
	spawnAt: number,
	color: Color3,
	glow: ImageLabel,
	glyph: ImageLabel,
	cork: ImageLabel,
	corkY: number,
	corkV: number,
	corkA: number,
	corkOut: boolean,
	callUntil: number,
	drawn: number,
}

function Flask.new(root: GuiObject, slot: number, w: number, y: number?): Flask
	if not mask then
		bake()
	end
	local h = floor(w * 1.4)
	local body = Theme.frame(root, UDim2.fromOffset(w, h), UDim2.new(0.5, 0, 0, y or 0), Vector2.new(0.5, 0))
	body.Name = "Flask"
	local glow = Theme.image(body, "glow", UDim2.fromScale(2.1, 1.5), UDim2.fromScale(0.5, 0.62), nil, mid)
	glow.ScaleType = Enum.ScaleType.Stretch
	glow.ImageTransparency = 1
	local cork = Theme.image(body, "cork", UDim2.fromScale(0.36, 0.25), UDim2.fromScale(0.5, 0.02), nil, mid)
	cork.ZIndex = 2
	local liquid = Instance.new("ImageLabel")
	liquid.Name = "Liquid"
	liquid.BackgroundTransparency = 1
	liquid.Size = UDim2.fromScale(1, 1)
	liquid.ZIndex = 3
	liquid.Parent = body
	local img: EditableImage? = nil
	pcall(function()
		local made = AssetService:CreateEditableImage({ Size = Vector2.new(W, H) })
		liquid.ImageContent = Content.fromObject(made)
		img = made
	end)
	if not img then
		Theme.image(body, "fill", UDim2.fromScale(1, 1)).ZIndex = 3
	end
	local glass = Theme.image(body, "glass", UDim2.fromScale(1, 1))
	glass.ZIndex = 4
	local glyph = Theme.glyph(body, "Fire", floor(w * 0.46), UDim2.fromScale(0.5, 0.625), Theme.Ink, mid)
	glyph.ZIndex = 5
	return {
		root = root,
		body = body,
		w = w,
		element = "",
		slot = slot,
		was = 0,
		image = img,
		liquid = liquid,
		buf = buffer.create(W * H * 4),
		level = 1,
		tilt = 0,
		tiltV = 0,
		wave = 0,
		phase = slot * 2,
		bubbles = {},
		spawnAt = 0,
		color = Theme.Sea,
		glow = glow,
		glyph = glyph,
		cork = cork,
		corkY = 0,
		corkV = 0,
		corkA = 0,
		corkOut = false,
		callUntil = 0,
		drawn = -1,
	}
end

function Flask.setElement(f: Flask, element: string)
	if f.element == element then
		return
	end
	f.element = element
	f.root.Visible = element ~= ""
	if element == "" then
		return
	end
	f.color = Art.element(element)
	f.glow.ImageColor3 = f.color
	Theme.setGlyph(f.glyph, element)
	f.wave = 1
	f.tiltV += 3
	Motion.pop(f.body, 0.16)
end

local function draw(f: Flask)
	local img, m, s = f.image, mask, shade
	if not img or not m or not s then
		return
	end
	local buf = f.buf
	buffer.fill(buf, 0, 0)
	local c = f.color
	local r, g, b = c.R * 255, c.G * 255, c.B * 255
	local base = (BOTTOM - (BOTTOM - TOP) * f.level) / SY
	local amp = (0.7 + f.wave * 6)
	for x = 0, W - 1 do
		local dx = x - W / 2
		local top = base + dx * f.tilt + sin(x * 0.13 + f.phase) * amp * 0.6 + sin(x * 0.29 - f.phase * 1.7) * amp * 0.3
		for y = max(0, floor(top)), H - 1 do
			local i = y * W + x
			local a = buffer.readu8(m, i)
			if a > 0 then
				local depth = y + 1 - top
				local v = buffer.readf32(s, i * 4)
				local lift = 0
				if depth < 5 then
					-- The surface itself catches the light.
					lift = if depth < 3 then 0.62 else 0.26
				elseif depth < 22 then
					lift = 0.14 * (1 - (depth - 5) / 17)
				end
				local o = i * 4
				buffer.writeu8(buf, o, min(255, (r + (255 - r) * lift) * v))
				buffer.writeu8(buf, o + 1, min(255, (g + (255 - g) * lift) * v))
				buffer.writeu8(buf, o + 2, min(255, (b + (255 - b) * lift) * v))
				buffer.writeu8(buf, o + 3, if depth < 1 then a * max(depth, 0) else a)
			end
		end
	end
	for _, bub in f.bubbles do
		local rad = bub.r
		for y = max(0, floor(bub.y - rad)), min(H - 1, floor(bub.y + rad)) do
			for x = max(0, floor(bub.x - rad)), min(W - 1, floor(bub.x + rad)) do
				local o = (y * W + x) * 4
				if buffer.readu8(buf, o + 3) > 200 then
					local d = math.sqrt((x - bub.x) ^ 2 + (y - bub.y) ^ 2)
					if d <= rad then
						local k = if d > rad - 1.3 then 0.6 else 0.28
						for j = 0, 2 do
							local q = buffer.readu8(buf, o + j)
							buffer.writeu8(buf, o + j, q + (255 - q) * k)
						end
					end
				end
			end
		end
	end
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(W, H), buf)
end

-- push: sideways acceleration of the hand holding it. Returns "cast" or "ready" on the frame either happens.
function Flask.step(f: Flask, dt: number, cooldown: number, push: number): string?
	if f.element == "" or not f.root.Visible then
		return nil
	end
	local now = os.clock()
	local event: string? = nil
	if cooldown > 0 and f.was <= 0 then
		event = "cast"
		f.corkOut = true
		f.corkV = -950
		f.tiltV += if f.slot == 1 then 7 else -7
		f.wave = 1
		f.glow.ImageTransparency = 0
		Motion.impulse(Motion.scaleOf(f.body), "Scale", -2.2, 7, 0.4)
		f.body.Rotation = if f.slot == 1 then 13 else -13
		Motion.spring(f.body, { Rotation = 0 }, 4, 0.35)
	elseif cooldown <= 0 and f.was > 0 then
		event = "ready"
		f.corkOut = false
		f.corkY, f.corkV = -46, 260
		f.glow.ImageTransparency = 0.15
		f.wave = max(f.wave, 0.5)
		Motion.pop(f.body, 0.12)
	end
	f.was = cooldown

	-- Drain fast, brew back up.
	local goal = 1 - cooldown
	f.level += (goal - f.level) * min(1, dt * (if goal < f.level then 16 else 10))
	f.tiltV += (push - f.tilt * 150 - f.tiltV * 3.2) * dt
	f.tilt = math.clamp(f.tilt + f.tiltV * dt, -0.6, 0.6)
	f.wave = max(max(0, f.wave - dt * 0.9), min(0.4, abs(f.tiltV) * 0.06), if cooldown > 0 then 0.28 else 0)
	f.phase += dt * (3 + f.wave * 9)

	-- Cork.
	if f.corkOut then
		f.corkV += 2600 * dt
		f.corkY += f.corkV * dt
		f.corkA += dt * 620 * (if f.slot == 1 then -1 else 1)
		f.cork.ImageTransparency = math.clamp(f.corkY / 120, 0, 1)
	else
		f.corkV += (-f.corkY * 420 - f.corkV * 22) * dt
		f.corkY += f.corkV * dt
		f.corkA = 0
		f.cork.ImageTransparency = 0
	end
	f.cork.Position = UDim2.new(
		0.5,
		if f.corkOut then f.corkA * 0.11 else 0,
		0.02,
		math.clamp(f.corkY * f.w / 132, -200, if f.corkOut then 300 else 4)
	)
	f.cork.Rotation = f.corkA

	-- Bubbles: a few at rest, a rolling boil while brewing.
	local base = (BOTTOM - (BOTTOM - TOP) * f.level) / SY
	if now > f.spawnAt and #f.bubbles < 9 then
		f.spawnAt = now + (if cooldown > 0 then 0.07 else 0.35 + math.random() * 0.5)
		table.insert(f.bubbles, {
			x = W / 2 + (math.random() - 0.5) * 46,
			y = H - 16 - math.random() * 6,
			r = 1.6 + math.random() * (if cooldown > 0 then 3.4 else 2.2),
			v = 20 + math.random() * (if cooldown > 0 then 60 else 16),
			w = math.random() * 6,
		})
	end
	for i = #f.bubbles, 1, -1 do
		local bub = f.bubbles[i]
		bub.y -= bub.v * dt
		bub.x += sin(now * 5 + bub.w) * 7 * dt
		if bub.y - bub.r < base + 1 then
			table.remove(f.bubbles, i)
			f.wave = max(f.wave, 0.12)
		end
	end

	-- Called: this flask completes the mix, so it hops and glows until thrown.
	local called = now < f.callUntil and cooldown <= 0
	local rest = if called then 0.35 + sin(now * 12) * 0.25 else 1
	f.glow.ImageTransparency += (rest - f.glow.ImageTransparency) * min(1, dt * (if called then 14 else 4))
	f.glyph.ImageTransparency = cooldown * 0.55

	if now - f.drawn > 1 / 20 then
		f.drawn = now
		draw(f)
	end
	return event
end

return Flask
