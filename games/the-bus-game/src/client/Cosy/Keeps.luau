--!strict
--[[ Keeps: what kids have left behind, in its places in the bus (Sim/Keepsakes, BusPlan.KEEPS).
  local keeps = Keeps.new(parent)
  keeps:set({ "7:sticker:kid_12:3" })     only what is new is made, in the background
  Keeps.held(what, kid, look, art?) -> Model?   the same thing small, for the paw of whoever gives it. Yields
  Keeps.paint(kid, look, art?, upto?) -> Content?   a drawing, or as much of it as is there after `upto` steps. Yields
Every kind of thing is one mesh for the whole bus. The colour of the house goes over it, or a small picture made once. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Keepsakes = require(ReplicatedStorage.Shared.Sim.Keepsakes)
local Picture = require(ReplicatedStorage.Shared.Sim.Picture)
local Town = require(ReplicatedStorage.Shared.Town)

local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Pace = require(client.Kit.Pace)
local Carve = require(client.Road.Kit.Carve)
local Paint = require(client.Road.Kit.Paint)
local Draw = require(script.Parent.Draw)
local Shapes = require(script.Parent.Shapes)

local Keeps = {}
Keeps.__index = Keeps
local cf, ang = CFrame.new, CFrame.Angles
export type Keeps = any

local CREAM = Color3.fromRGB(246, 230, 194)
local SMOOTH: { [string]: number } = { star = 0, cushion = 60, scarf = 70, disc = 50, sheet = 60 }

-- one of each, made when the first one is needed
local store: { [string]: any } = {}
local busy: { [string]: { thread } } = {}
local function once(key: string, make: () -> any): any
	if store[key] ~= nil then
		return store[key] or nil
	end
	if busy[key] then
		table.insert(busy[key], coroutine.running())
		coroutine.yield()
		return store[key] or nil
	end
	busy[key] = {}
	local ok, made = pcall(make)
	if not ok then
		warn("[Cosy] " .. key .. ": " .. tostring(made))
	end
	store[key] = if ok and made then made else false
	local line = busy[key]
	busy[key] = nil :: any
	for _, t in line do
		task.defer(t)
	end
	return store[key] or nil
end
local function shape(name: string): MeshPart?
	return once("shape " .. name, function()
		local b = (Shapes :: any)[name]()
		local part = b:build({ name = "Keep_" .. name, smooth = SMOOTH[name] or 45, priority = 3 })
		if part then
			part.CastShadow = false
		end
		return part
	end)
end

local function colourOf(kid: string): (Color3, string, string)
	local k = Town.KIDS[kid]
	local home = if k then Town.HOMES[k.home] else nil
	return Color3.fromHex(if home then home.colour else "E9B44C"),
		if k then k.kind else "hare",
		if k then k.home else ""
end
-- knitted: every stitch is a small v
local function knit(x: number, y: number): number
	local u, v = (x / 4) % 1 - 0.5, (y / 4 + math.abs((x / 4) % 1 - 0.5)) % 1
	return 0.86 + 0.16 * (1 - math.abs(v - 0.5) * 2) - 0.1 * math.abs(u)
end

function Keeps.paint(kid: string, look: number, art: string?, upto: number?): Content?
	local _, kind, home = colourOf(kid)
	local w, h = 150, 120
	local own: Picture.Art? = Picture.read(art)
	local at = Draw.make({
		kid = kid,
		home = home,
		kind = kind,
		look = look,
		art = own,
		-- only a house uses these two: the one it says, and on a gift from the door the kid's own
		colour = Picture.colorOf(if own then own.color else home),
		number = Picture.numberOf(if own then own.number else home),
		of = Picture.steps(look),
		upto = upto,
	}, w, h, Pace.rest)
	return Paint.image(w, h, function(x: number, y: number)
		local r, g, b = at(x, y)
		return r, g, b, 1
	end)
end
local PICTURE: { [string]: (kid: string, look: number, art: string?) -> Content? } = {}
function PICTURE.drawing(kid, look, art)
	return Keeps.paint(kid, look, art)
end
function PICTURE.sticker(kid)
	local col, kind = colourOf(kid)
	return Paint.image(64, 64, (Draw.badge(kind, col:ToHex(), 64, Pace.rest)))
end
function PICTURE.cushion(kid, look)
	local col, kind = colourOf(kid)
	local head = Draw.badge(kind, col:ToHex(), 52, Pace.rest)
	local w, h = 88, 76
	return Paint.image(w, h, function(x: number, y: number)
		local c = col
		local edge = math.min(x, y, w - x, h - y)
		local hem = edge > 6 and edge < 10 or look % 3 == 0 and edge > 13 and edge < 15
		if hem or look % 3 == 1 and (y // 6) % 3 == 0 and (x < 20 or x > w - 20) then
			c = CREAM
		end
		local r, g, b = c.R, c.G, c.B
		local dx, dy = x - w / 2, y - h / 2
		if dx * dx + dy * dy < 21 * 21 then
			-- in stitches, not in lines
			r, g, b = head((dx // 2) * 2 + 27, (dy // 2) * 2 + 27)
		end
		local k = knit(x, y)
		return r * k, g * k, b * k, 1
	end)
end
function PICTURE.scarf(kid, look)
	local col = colourOf(kid)
	local wide = 10 + look % 3 * 5
	return Paint.image(24, 128, function(x: number, y: number)
		local c = if (y // wide) % 2 == 0 then col else CREAM
		if look > 6 and (y // wide) % 4 == 3 then
			c = col:Lerp(Color3.new(0.1, 0.1, 0.2), 0.45)
		end
		local k = knit(x, y)
		return c.R * k, c.G * k, c.B * k, 1
	end)
end
local function picture(what: string, kid: string, look: number, art: string?): Content?
	-- what does not depend on the look or on the kid itself is painted once for a whole house
	local col, kind = colourOf(kid)
	local key = if what == "drawing"
		then "drawing " .. kid .. look .. (art or "")
		elseif what == "sticker" then "sticker " .. kind .. col:ToHex()
		else what .. " " .. kind .. col:ToHex() .. look
	return once(key, function()
		return PICTURE[what](kid, look, art)
	end)
end

-- puts one of them together under `parent`. at: as in BusPlan.KEEPS
local function build(parent: Instance, what: string, kid: string, look: number, at: CFrame, size: number, art: string?)
	local function put(name: string, to: CFrame, color: Color3?, image: Content?): MeshPart?
		local t = shape(name)
		if not t then
			return nil
		end
		local p = Mesh.place(t, to, parent, size)
		p.CastShadow = false
		if color then
			p.Color = color
		end
		Carve.dress(p, image)
		return p
	end
	local col = colourOf(kid)
	-- hung up by a kid: never quite straight, and always the same way
	local tilt = ang(0, 0, ((look * 7 + (tonumber(string.sub(kid, 5)) or 0) * 3) % 9 - 4) * 0.022)
	if what == "drawing" then
		put("sheet", at * tilt, nil, picture(what, kid, look, art))
		for side = -1, 1, 2 do
			put("pin", at * tilt * cf(side * 0.42 * size, 0.34 * size, 0), if side > 0 then col else CREAM)
		end
	elseif what == "sticker" then
		put("disc", at * tilt * tilt, nil, picture(what, kid, look))
	elseif what == "star" then
		put("star", at * tilt * tilt, col:Lerp(Color3.new(1, 1, 1), 0.12))
	elseif what == "cushion" then
		put("cushion", at * ang(0, (look % 3 - 1) * 0.12, 0), nil, picture(what, kid, look))
	elseif what == "plant" then
		put("pot", at, col)
		put("leaves", at)
	elseif what == "scarf" then
		put("hook", at)
		put("scarf", at * ang(0, 0, (look % 3 - 1) * 0.04), nil, picture(what, kid, look))
	end
end

-- a drawing of the story: topic "table" or "ship" (Draw). wide: in studs. Hangs like the others, looks along -Z. Yields
function Keeps.story(kid: string, topic: string, wide: number): Model?
	local _, kind, home = colourOf(kid)
	local sheet = shape("sheet")
	local image = once("story " .. topic, function()
		local w, h = 200, 160
		local art = { topic = topic, animals = { "bear" }, jerks = {} }
		local at = Draw.make({ kid = kid, home = home, kind = kind, look = 1, art = art }, w, h, Pace.rest)
		return Paint.image(w, h, function(x: number, y: number)
			local r, g, b = at(x, y)
			return r, g, b, 1
		end)
	end)
	if not sheet then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Drawing"
	local size = wide / Shapes.SHEET.X
	local paper = Mesh.place(sheet, CFrame.identity, model, size)
	paper.CastShadow = false
	Carve.dress(paper, image)
	local pin = shape("pin")
	for side = -1, 1, 2 do
		if pin then
			local p = Mesh.place(pin, cf(side * 0.42 * size, 0.34 * size, 0), model, size)
			p.CastShadow, p.Color = false, if side > 0 then CREAM else Color3.fromRGB(217, 96, 75)
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

function Keeps.new(parent: Instance): Keeps
	local folder = Instance.new("Folder")
	folder.Name = "Keepsakes"
	folder.Parent = parent
	return setmetatable({ folder = folder, there = {} :: { [number]: { raw: string, model: Model } } }, Keeps)
end
function Keeps.set(self: Keeps, list: any)
	local want: { [number]: string } = {}
	for _, raw in if type(list) == "table" then list else {} do
		local k = Keepsakes.unpack(raw)
		if k and BusPlan.KEEPS[k.place] then
			want[k.place] = raw
		end
	end
	for place, x in self.there do
		if want[place] ~= x.raw then
			x.model:Destroy()
			self.there[place] = nil
		end
	end
	for place, raw in want do
		if not self.there[place] then
			local model = Instance.new("Model")
			model.Name = raw
			self.there[place] = { raw = raw, model = model }
			task.spawn(function()
				local k = Keepsakes.unpack(raw) :: Keepsakes.Keep
				local ok, why = pcall(build, model, k.what, k.kid, k.look, BusPlan.KEEPS[place].at, 1, k.art)
				if not ok then
					warn("[Cosy] " .. raw .. ": " .. tostring(why))
				end
				-- it may have been replaced while it was made
				local now = self.there[place]
				if now and now.model == model then
					model.Parent = self.folder
				else
					model:Destroy()
				end
			end)
		end
	end
end

function Keeps.held(what: string, kid: string, look: number, art: string?): Model?
	if not table.find(Keepsakes.AT, what) then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Gift"
	local low = if what == "scarf" then 0.3 elseif what == "cushion" then -0.25 else 0
	build(model, what, kid, look, cf(0, low, 0), if what == "sticker" then 1.5 elseif art then 1.05 else 0.85, art)
	for _, q in if art then model:GetChildren() else {} do
		if q.Name == "Keep_pin" then
			q:Destroy() -- straight from the pad: it has not hung anywhere yet
		end
	end
	model.WorldPivot = CFrame.identity
	return model
end

return Keeps
