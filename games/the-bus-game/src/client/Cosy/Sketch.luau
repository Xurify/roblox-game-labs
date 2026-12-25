--!strict
--[[ Sketch: shows what Sim/Drawing decides: the case on its shelf, on a bench or in somebody's paws, the pad on a lap with the picture
that grows on it, the pencil that rolled away, a finger on a foggy window, the small lamps.
  local sketch = Sketch.new({ kit, bus })
  sketch:set(all, step?, data?)     state.draw, and what has just happened
  sketch:step(dt, figures)
  sketch:offers(add, item, mine)    what I can do now, in the words of Ride
  sketch:wish(id) -> boolean        the picture of a pencil belongs over its head
  sketch:seen(user, item) -> string "case_4" "pencil_4" "picture:kid_12:3:b1200": which one it is. Sketch.thing knows them
  Sketch.thing(name) -> Model?      to hold, its foot at the pivot. Yields
  Sketch.pose(f, P, t)              called by Cosy for a seated kid with f.sketch
A picture is painted once for each step, never in between. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Keepsakes = require(ReplicatedStorage.Shared.Sim.Keepsakes)
local Town = require(ReplicatedStorage.Shared.Town)

local client = script.Parent.Parent
local Carve = require(client.Road.Kit.Carve)
local Paint = require(client.Road.Kit.Paint)
local Draw = require(script.Parent.Draw)
local Keeps = require(script.Parent.Keeps)
local Pencils = require(script.Parent.Pencils)
local Scratch = require(script.Parent.Scratch)
local Shapes = require(script.Parent.Shapes)

local Sketch = {}
Sketch.__index = Sketch
export type Sketch = any
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, min, max = math.sin, math.cos, math.pi, math.min, math.max

-- ---------------------------------------------------------------- the pieces, each made when somebody first needs it
local made: { [string]: MeshPart } = {}
local making: { [string]: boolean } = {}
local function template(key: string, build: () -> any): MeshPart?
	while making[key] do
		task.wait()
	end
	if not made[key] then
		making[key] = true
		local ok, part = pcall(function(): any
			return build():build({ name = "Sketch_" .. key, smooth = 32, priority = 2 })
		end)
		making[key] = nil
		if ok and part then
			part.CastShadow = false
			made[key] = part
		elseif not ok then
			warn("[Sketch] " .. key .. ": " .. tostring(part))
		end
	end
	return made[key]
end
local function caseKey(missing: { number }, pad: boolean, flat: boolean): string
	table.sort(missing)
	return "case " .. table.concat(missing, ",") .. (if flat then " flat" elseif pad then "" else " open")
end
local function casePart(missing: { number }, pad: boolean, flat: boolean): MeshPart?
	return template(caseKey(missing, pad, flat), function()
		local gone: { [number]: boolean } = {}
		for _, n in missing do
			gone[n] = true
		end
		return Pencils.case(gone, pad and not flat, flat)
	end)
end
local function pencilPart(n: number): MeshPart?
	return template("pencil " .. n, function()
		return Pencils.pencil(n)
	end)
end
local function sheetPart(): MeshPart?
	return template("sheet", Shapes.sheet)
end

-- a mesh keeps its middle in Offset: this puts the point it was modelled around to `at`
local function put(part: BasePart, at: CFrame)
	part.CFrame = at * cf((part:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
end
local function own(t: MeshPart?, parent: Instance, at: CFrame?): MeshPart?
	if not t then
		return nil
	end
	local p = t:Clone()
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	if at then
		put(p, at)
	end
	p.Parent = parent
	return p
end

function Sketch.thing(name: string): Model?
	local kind = string.match(name, "^%l+")
	if kind == "picture" then
		local kid, look, art = string.match(name, "^picture:(kid_%d%d):(%d):(%w+)$")
		return if kid then Keeps.held("drawing", kid, tonumber(look) or 1, art) else nil
	elseif kind ~= "case" and kind ~= "pencil" then
		return nil
	end
	local n = tonumber(string.match(name, "_(%d+)$"))
	local m = Instance.new("Model")
	m.Name = kind
	local p = if kind == "case"
		then own(casePart(if n then { n } else {}, true, false), m, CFrame.identity)
		else own(pencilPart(n or 1), m, cf(0, 0.05, 0) * ang(0.5, 0, 0))
	if p then
		p.CastShadow = kind == "case"
		m.PrimaryPart = p
	end
	m.WorldPivot = CFrame.identity
	if p then
		p.PivotOffset = p.CFrame:Inverse()
	end
	return m
end

-- ---------------------------------------------------------------- places
local ON_LAP = ang(-pi / 2, 0, 0) * ang(0, pi, 0) -- a sheet that hung on a wall lies down, its top edge away from the kid
-- on the bench: on the empty place beside it. When somebody sits there, folded open on the arm between the two of them (the
-- second value): on the cushion it would go through the arm, and with its lid up into both of them
local function besides(n: number, taken: { [number]: boolean }): (CFrame, boolean)
	local s = BusPlan.SEATS[n]
	local other = if n % 2 == 1 then n + 1 else n - 1
	local at, o = s.at.Position, BusPlan.SEATS[other]
	if o and taken[other] then
		local mid = at:Lerp(o.at.Position, 0.5)
		return cf(mid.X, BusPlan.ARM.Y, mid.Z + BusPlan.ARM.Z) * ang(0, pi / 2, 0), true
	end
	local p = if o then at:Lerp(o.at.Position, 0.9) else at
	return cf(p.X, BusPlan.SEAT_Y + 0.1, p.Z - 0.35), false
end
Sketch.besides = besides
local function windowOf(seat: number): (number, any)
	local s = BusPlan.SEATS[seat]
	local n = s.row + (if s.side == "L" then 0 else 5)
	return n, BusPlan.WINDOWS[n]
end
-- the middle of what a finger draws: the lowest place of the pane, where a kid gets that stands on its bag and stretches
local function pane(seat: number): CFrame
	local s = BusPlan.SEATS[seat]
	local side = if s.side == "L" then -1 else 1
	return cf(side * 8.6, 5.06, s.at.Position.Z - 0.8) * ang(0, side * pi / 2, 0)
end
local function lampAt(seat: number): CFrame
	local s = BusPlan.SEATS[seat]
	local side = if s.side == "L" then -1 else 1
	return cf(side * 8.44, 3.66, s.at.Position.Z + 0.75) * ang(0, side * pi / 2, 0)
end

function Sketch.new(o: any): Sketch
	local folder = Instance.new("Folder")
	folder.Name = "Sketch"
	folder.Parent = o.kit.parent
	local self = setmetatable({
		o = o,
		folder = folder,
		all = nil :: any,
		pages = {} :: { [number]: any }, -- what is shown of each: pad, sheet, pencil, picture
		case = nil :: MeshPart?,
		caseKey = "",
		caseWish = 0,
		caseTo = BusPlan.CASE :: CFrame,
		casePut = nil :: MeshPart?,
		casePutAt = nil :: CFrame?,
		caseFlat = false,
		missing = {} :: { number },
		out = false, -- the pad lies on somebody's lap
		pencil = nil :: any, -- on the floor
		lights = {} :: { [number]: any },
		fingers = {} :: { [number]: any },
		taken = {} :: { [number]: boolean },
		t = 0,
	}, Sketch)
	task.spawn(function()
		own(template("ledge", Pencils.ledge), folder, cf(BusPlan.CASE.X, BusPlan.CASE.Y, BusPlan.BOARD) * ang(0, pi, 0))
		-- one lamp for every bench downstairs: the odd seat is the one at the wall
		local lamp = template("lamp", Pencils.lamp)
		for n = 1, 17, 2 do
			own(lamp, folder, lampAt(n))
		end
	end)
	return self
end

-- ---------------------------------------------------------------- the picture on the pad
local function hand(kid: string): any
	local k = Town.KIDS[kid]
	return Draw.hand({ kid = kid, home = if k then k.home else "" })
end
-- the two colors this kid likes, in turn. The last lines are the dark ones
local function pencilOf(p: any): number
	local h = hand(p.kid)
	local n = Pencils.nearest(if p.n % 3 == 1 then h.b elseif p.n % 3 == 2 then h.l else h.a)
	return n
end
local function paints(_: Sketch, page: any, p: any)
	local key = p.art .. ":" .. p.n
	if page.key == key then
		return
	end
	page.key = key
	task.spawn(function()
		local image = Keeps.paint(p.kid, p.look, p.art, p.n)
		-- the next step may have been quicker
		if page.key == key and not page.gone then
			page.image = image
			if page.sheet then
				Carve.dress(page.sheet, image)
			end
		end
	end)
end
local function clears(page: any)
	page.gone = true
	for _, k in { "pad", "sheet", "pencil" } do
		if page[k] then
			page[k]:Destroy()
			page[k] = nil
		end
	end
	if page.f then
		page.f.sketch, page.f.cardUp = nil, nil
		if page.card and not page.f.gone and page.f.cardModel == page.card then
			page.f:card(nil)
		end
	end
end
local function draws(self: Sketch, p: any): any
	local page: any = { id = p.id, shook = 99 }
	task.spawn(function()
		local pad, sheet = template("pad", Pencils.pad), sheetPart()
		if page.gone then
			return
		end
		page.pad = own(pad, self.folder)
		page.sheet = own(sheet, self.folder)
		if page.sheet and page.image then
			Carve.dress(page.sheet, page.image)
		end
	end)
	return page
end
local function takesPencil(self: Sketch, page: any, n: number)
	if page.color == n then
		return
	end
	page.color = n
	task.spawn(function()
		local t = pencilPart(n)
		if page.gone or page.color ~= n then
			return
		end
		if page.pencil then
			page.pencil:Destroy()
		end
		page.pencil = own(t, self.folder)
	end)
end
-- finished: off the pad and up in front of its chest
local function holds(_: Sketch, page: any, p: any, f: any)
	if page.showing then
		return
	end
	page.showing = true
	task.spawn(function()
		local model = Keeps.held("drawing", p.kid, p.look, p.art)
		if not model then
			return
		end
		if page.gone or f.gone or not page.showing or f.pose == nil then
			model:Destroy()
			return
		end
		page.card = model
		f.cardUp = 0.3 -- over the strap of its bag: this one is meant to be seen
		f:card(model)
	end)
end

-- ---------------------------------------------------------------- the news
local SOUND: { [string]: string } = {
	starts = "paper",
	jerk = "jerk",
	solved = "pencil",
	shows = "tear",
	taken = "paper",
	hung = "hang",
	back = "paper",
}
function Sketch.set(self: Sketch, all: any, step: string?, d: any?)
	self.all = all
	if not all then
		return
	end
	local there: { [number]: boolean } = {}
	local missing, out = {}, false
	if all.gap then
		table.insert(missing, all.gap)
	end
	for _, p in all.pages do
		local busy = p.step == "draws"
		if busy or p.step == "shows" then
			there[p.id] = true
			local page = self.pages[p.id]
			if not page then
				page = draws(self, p)
				self.pages[p.id] = page
			end
			page.p = p
			if busy then
				out = true
				paints(self, page, p)
				local n = pencilOf(p)
				if n == all.gap then
					n = n % 12 + 1 -- that one is under a seat
				end
				takesPencil(self, page, n)
				if not table.find(missing, n) then
					table.insert(missing, n)
				end
			end
		end
	end
	for id, page in self.pages do
		if not there[id] then
			clears(page)
			self.pages[id] = nil
		end
	end
	self.missing, self.out = missing, out
	self:box()
	if self.case then
		self.case.Transparency = if all.case.at == "hand" then 1 else 0
	end
	-- the one on the floor
	local lost = all.pencil
	if not lost and self.pencil then
		self.pencil.gone = true
		if self.pencil.part then
			self.pencil.part:Destroy()
		end
		self.pencil = nil
	elseif lost and all.gap and (not self.pencil or self.pencil.to ~= lost.at) then
		local was = self.pencil
		local x: any = was or { t = 0 }
		x.from = if was then was.to elseif d and d.from then d.from else lost.at
		x.to, x.t = lost.at, 0
		self.pencil = x
		if not was then
			task.spawn(function()
				local t = pencilPart(all.gap)
				if not x.gone then
					x.part = own(t, self.folder)
				end
			end)
		end
	end
	-- the lamps
	local lit: { [number]: boolean } = {}
	for _, seat in all.lights do
		lit[seat] = true
		if not self.lights[seat] then
			local wall = if seat % 2 == 1 then seat else seat - 1
			local bulb = Instance.new("Part")
			bulb.Name, bulb.Shape, bulb.Material = "ReadingLight", Enum.PartType.Ball, Enum.Material.Neon
			bulb.Color, bulb.Size = Color3.fromRGB(255, 214, 150), Vector3.one * 0.15
			bulb.Anchored, bulb.CanCollide, bulb.CanTouch, bulb.CanQuery, bulb.CastShadow =
				true, false, false, false, false
			bulb.CFrame = lampAt(wall) * Pencils.BULB
			local light = Instance.new("SpotLight")
			light.Color, light.Range, light.Angle, light.Brightness = Color3.fromRGB(255, 206, 140), 7, 110, 2.2
			light.Face, light.Shadows = Enum.NormalId.Bottom, false
			light.Parent = bulb
			bulb.Parent = self.folder
			self.lights[seat] = bulb
			self.o.kit.sound("lamp_on", bulb.Position, 0.5)
		end
	end
	for seat, bulb in self.lights do
		if not lit[seat] then
			bulb:Destroy()
			self.lights[seat] = nil
		end
	end
	if d and d.id and self.pages[d.id] and step == "jerk" then
		self.pages[d.id].shook = 0
	end
	local name = step and SOUND[step]
	if name then
		local at = nil
		if d and d.place and BusPlan.KEEPS[d.place] then
			at = BusPlan.KEEPS[d.place].at.Position
		end
		for _, p in all.pages do
			if d and p.id == d.id and p.seat then
				at = BusPlan.SEATS[p.seat].at.Position + v3(0, 1, 0)
			end
		end
		if at then
			Scratch.play(name, at)
		end
	elseif step == "case" and all.case.at ~= "seat" then
		Scratch.play(if lost or all.case.at == "hand" or not all.gap then "case" else "pencil", self.caseTo.Position)
	elseif step == "pencil" and lost then
		Scratch.play("rolls", lost.at)
	end
end
-- the case: only made anew when another pencil is missing, the pad is out, or it lies another way
function Sketch.box(self: Sketch)
	self.caseWish += 1
	local wish = self.caseWish
	local missing, pad, flat = self.missing, not self.out, self.caseFlat
	local key = caseKey(missing, pad, flat)
	if key == self.caseKey and self.case then
		return
	end
	task.spawn(function()
		local t = casePart(missing, pad, flat)
		if self.caseWish ~= wish or not t then
			return
		end
		if self.case then
			self.case:Destroy()
		end
		self.caseKey = key
		self.case = own(t, self.folder, self.caseTo)
		if self.case then
			self.case.CastShadow = true
			self.case.Transparency = if self.all.case.at == "hand" then 1 else 0
		end
	end)
end
function Sketch.wish(self: Sketch, id: number): boolean
	for _, p in if self.all then self.all.pages else {} do
		if p.id == id then
			return p.step == "asks" and not p.hush or p.step == "draws" and p.need ~= nil
		end
	end
	return false
end
function Sketch.seen(self: Sketch, user: number, item: string): string
	local all = self.all
	if item == "picture" then
		for _, p in if all then all.pages else {} do
			if p.by == user then
				return string.format("picture:%s:%d:%s", p.kid, p.look, p.art)
			end
		end
	elseif (item == "case" or item == "pencil") and all and all.gap then
		return item .. "_" .. all.gap
	end
	return item
end

-- ---------------------------------------------------------------- what I can do
function Sketch.offers(
	self: Sketch,
	add: (string, any, string, any?) -> (),
	item: string?,
	me: number,
	figures: { [number]: any },
	keeps: { string }?
)
	local all = self.all
	if not all then
		return
	end
	local used, asking = false, false
	for _, p in all.pages do
		used = used or p.step == "draws" or p.join == true
		asking = asking or p.step == "asks" and not p.hush and not p.join
	end
	for _, p in all.pages do
		local fig = figures[p.id]
		local seat = p.seat and BusPlan.SEATS[p.seat]
		if not fig or not seat then
			continue
		end
		local at: Vector3 = seat.at.Position + v3(0, 1.5, 0)
		local more = { rim = fig.f.model, near = 0.3 }
		local case = p.step == "asks" and not p.hush and (p.join or item == "case")
		if case or p.step == "draws" and p.need == "color" and item == "pencil" then
			add("draw:" .. p.id, at, "draw_give", more)
		elseif p.step == "draws" and p.need == "sharp" then
			add("sharpen:" .. p.id, at, "draw_sharpen", more)
		elseif p.step == "draws" and p.need == "light" then
			add("reading:" .. p.id, at, "draw_light", more)
		elseif p.step == "shows" and (not item or item == "case" or item == "pencil") then
			add("draw:" .. p.id, at, "draw_take", more)
		elseif p.step == "taken" and p.by == me and item == "picture" then
			add("draw:" .. p.id, at, "draw_give", { rim = fig.f.model })
		end
	end
	if item == "case" then
		add("case", BusPlan.CASE.Position + v3(0, 0.5, 0), "put_back", { range = 7 })
	elseif all.case.at ~= "hand" and not used then
		-- only what somebody asked for calls out; otherwise it is a thing like the blankets
		add("case", self.caseTo.Position + v3(0, 0.5, 0), "case_take", {
			range = 7,
			near = if asking then 0.12 else -0.02,
			key = if asking then "!" else nil,
			rim = self.case,
		})
	end
	if all.pencil and item ~= "pencil" then
		add("pencil", all.pencil.at + v3(0, 0.2, 0), "draw_pencil", {
			range = 6,
			near = 0.2,
			rim = self.pencil and self.pencil.part,
		})
	end
	if item == "picture" then
		for _, n in Keepsakes.walls(keeps or {}) do
			add("hang:" .. n, BusPlan.KEEPS[n].at.Position, "draw_hang", { range = 9, near = 0.12 })
		end
	end
	if item == "case" or item == "pencil" or item == "picture" then
		add("letgo", BusPlan.IN, "put_back", { anywhere = true })
	end
end

-- ---------------------------------------------------------------- how it sits there
local PAD = cf(0, 0.27, -0.98) * ang(0.34, 0, 0) -- from its hips: on the knees, tipped towards its face
Sketch.PAD = PAD
-- where on the paper the pencil is just now, -0.5 to 0.5 both ways
local function nib(q: any, t: number): (number, number, number)
	local pause = (t * 0.31 + q.id * 0.37) % 1
	local lift = if pause > 0.82 then sin((pause - 0.82) / 0.18 * pi) else 0
	local k = q.n / max(q.of, 1)
	local x = sin(t * 7.3) * 0.09 + sin(t * 0.9 + q.id) * 0.2
	local y = cos(t * 7.3 + 0.7) * 0.05 + 0.2 - k * 0.32 + sin(t * 0.53) * 0.06
	return x, y, lift
end
-- how far it has to turn to look at me
local function towards(f: any): number
	local cam = workspace.CurrentCamera
	if not cam then
		return 0
	end
	local d = f.root:PointToObjectSpace(cam.CFrame.Position)
	return math.clamp(math.atan2(-d.X, -d.Z), -1.3, 1.3)
end
local HOP = 0.32
Sketch.HOP = HOP
-- how thick its bag is, lying on its back
local function bagOf(f: any): number
	for _, p in f.pieces do
		if p.joint == "bag" then
			return p.base.Z
		end
	end
	return 0
end
function Sketch.pose(f: any, P: any, t: number)
	local q = f.sketch
	if not q or f.s < 0.9 then
		return
	end
	local rig = f.rig
	local sh: Vector3 = rig.shoulder
	f.nextBit = max(f.nextBit, t + 2)
	if q.what == "asks" then
		-- it stands up on its seat and hops, and each hop is a stroke on the glass. Then it looks round at you
		local side: number = q.side
		local u = (t + q.id) % 6.6
		P.rise += rig.hip - (rig.sitUp or 0.16)
		-- it has put its school bag under its feet
		local bag = bagOf(f)
		if bag > 0 then
			P.rise += bag
			f.bagAt = f.root * cf(side * 0.32, BusPlan.SEAT_Y, 0) * ang(0, f.twist.x * 0.7, 0) * ang(-pi / 2, 0, 0)
		end
		f.atPane = true
		P.legL, P.legR, P.together = 0, 0, 0.5
		P.side += side * 0.32
		if u < 2.4 then
			local h = u % 0.6 / 0.6
			local up = 4 * h * (1 - h)
			P.rise += up * HOP
			-- all of it turns to the pane: a kid only reaches what is in front of it
			P.turn = -side * 1.25
			P.R = v3(0.12 + sin(u * 5) * 0.16, sh.Y + 0.74, -0.74)
			P.L = v3(-0.42, sh.Y + 0.2, -0.62)
			P.gazeYaw, P.gazePitch = -side * 1.3, 0.35
			P.mouth, P.open, P.browUp = "o", 0.3, 0.5
			P.flap, P.quick = up * 0.6, 260
		else
			P.gazeCam = true
			P.turn = towards(f) * 0.6
			P.mouth, P.browUp = "smile", 0.75
			P.pitch += 0.05
			P.roll += sin(t * 1.4) * 0.07
			local paw = v3(side * (sh.X + 0.2), sh.Y + 0.42, -0.42)
			if side > 0 then
				P.R = paw
			else
				P.L = paw
			end
		end
		return
	elseif q.what ~= "draws" then
		-- the finished picture: held out to whoever is there
		P.turn = towards(f) * 0.6
		P.gazeCam, P.browUp, P.mouth = true, 0.5, "smile"
		return
	end
	local x, y, lift = nib(q, t)
	local still = q.need ~= nil or q.shook < 1.8
	if still then
		x, y, lift = 0.24, 0, 1
	end
	local tip = PAD * v3(x, 0.1 + lift * 0.16, -y * 0.8)
	P.R = tip + v3(0.24, 0.16, 0.1) -- out to the side: straight up the pencil would end in its chin
	if rig.bag and math.abs(rig.bag.X) > 0.3 then
		f.bagAt = (f.J.body or f.root) * cf(0, 0, 0.42) * rig.bag -- a bag at the hip makes room for the pad
	end
	P.L = PAD * v3(-0.5, 0.12, 0.16)
	P.quick = 220
	P.bow -= 0.05
	P.gazeYaw, P.gazePitch = -x * 0.8, -0.5
	P.pitch -= 0.04
	P.mouth, P.browUp, P.shut = "small", 0.1, 0.06
	P.legL, P.legR = rig.sitLeg or 1.18, rig.sitLeg or 1.18 -- a lap has to be still
	if q.shook < 0.35 then
		-- both paws fly up with the bump
		local k = 1 - q.shook / 0.35
		P.R += v3(0.12, 0.28, 0) * k
		P.L += v3(-0.12, 0.22, 0) * k
		P.rise += 0.1 * k
		P.mouth, P.open, P.browUp, P.shut = "o", 0.6, 1, 0
	elseif q.shook < 1.8 then
		-- looks at what has become of its line, and finds it is not so bad
		P.gazeYaw, P.gazePitch = 0.15, -0.6
		P.roll += 0.16
		P.mouth = if q.shook < 1.1 then "o" else "smile"
		P.browUp = 0.7
	elseif q.need == "pose" then
		-- its pencil measures you
		P.gazeCam, P.gazeYaw, P.gazePitch = true, nil, nil
		P.R = v3(0.34, sh.Y + 0.42, -0.86)
		P.shut, P.mouth = 0.3, "smile"
	elseif q.need then
		P.gazeCam, P.gazeYaw, P.gazePitch = true, nil, nil
		P.browUp, P.mouth = 0.8, "small"
	elseif (t * 0.11 + q.id * 0.23) % 1 < 0.1 then
		P.gazeCam, P.gazeYaw, P.gazePitch = true, nil, nil
		P.mouth, P.browUp = "smile", 0.5
	end
end

-- ---------------------------------------------------------------- every frame
local function finger(self: Sketch, p: any, dt: number)
	local x = self.fingers[p.id]
	if not x then
		local n, w = windowOf(p.seat)
		local part = Instance.new("Part")
		part.Name, part.Size, part.Transparency = "Finger", v3(2, 1.25, 0.02), 1
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.CFrame = pane(p.seat)
		part.Parent = self.folder
		x = { part = part, t = 0, n = 0, window = n, w = w }
		self.fingers[p.id] = x
	end
	x.t += dt
	x.seen = self.t
	local n = min(Pencils.STROKES, 1 + x.t // 2.4)
	if x.n ~= n then
		x.n = n
		local bus = self.o.bus
		if bus and bus.fogWindow then
			(bus :: any):fogWindow(x.w.row, x.w.side, 0.75)
		end
		task.spawn(function()
			local image = Paint.image(96, 72, Pencils.finger(n))
			if image and x.n == n and not x.gone then
				local d = Carve.decal(x.part, Enum.NormalId.Front, image)
				if x.decal then
					x.decal:Destroy()
				end
				x.decal = d
			end
		end)
		Scratch.play("finger", x.part.Position)
	end
end
-- used: seats on which something lies or somebody of the crew sits
function Sketch.step(self: Sketch, dt: number, figures: { [number]: any }, used: { [number]: boolean }?)
	local all = self.all
	if not all then
		return
	end
	self.t += dt
	local taken: { [number]: boolean } = if used then table.clone(used) else {}
	local sits = false -- the one who draws, or has just drawn
	for id, fig in figures do
		if fig.seat then
			taken[fig.seat] = true
			sits = sits or fig.seat == all.case.seat and id == all.case.owner
		end
	end
	self.taken = taken
	local flat = false
	if all.case.at ~= "seat" or not all.case.seat then
		self.caseTo = BusPlan.CASE
	elseif sits then
		self.caseTo, flat = besides(all.case.seat, taken)
	else
		local p = BusPlan.SEATS[all.case.seat].at.Position
		self.caseTo = cf(p.X, BusPlan.SEAT_Y + 0.1, p.Z - 0.35)
	end
	if flat ~= self.caseFlat then
		self.caseFlat = flat
		self:box()
	end
	if self.case and (self.casePut ~= self.case or self.casePutAt ~= self.caseTo) then
		self.casePut, self.casePutAt = self.case, self.caseTo
		put(self.case, self.caseTo)
	end
	local x = self.pencil
	if x and x.part then
		x.t = min(1, x.t + dt / 0.9)
		local k = 1 - (1 - x.t) ^ 2
		local from, to = x.from :: Vector3, x.to :: Vector3
		local far = (to - from) * v3(1, 0, 1)
		local p = v3(from.X, 0, from.Z) + far * k
		local high = Pencils.LONG * 0.07 + max(0, 1 - x.t * 2.6) * min(from.Y, 1.6)
		local turn = if far.Magnitude > 0.1 then math.atan2(far.X, far.Z) else 0.6
		-- it lies across the way it rolls
		put(
			x.part,
			cf(p.X, high, p.Z)
				* ang(0, turn + pi / 2, 0)
				* ang(k * far.Magnitude * 9, 0, 0)
				* ang(pi / 2, 0, 0)
				* cf(0, -Pencils.LONG / 2, 0)
		)
	end
	for _, p in all.pages do
		local fig = figures[p.id]
		local f = fig and fig.f
		if not f or f.pose == nil then
			continue
		end
		if p.step == "asks" and not p.hush and not p.join and fig.seat and fig.seat % 2 == 1 then
			local q = f.sketch
			if not q or q.what ~= "asks" then
				q = { what = "asks", id = p.id, side = 1 }
				f.sketch = q
			end
			q.side = if f.root:PointToObjectSpace(pane(fig.seat).Position).X >= 0 then 1 else -1
			finger(self, p, dt)
		elseif p.step ~= "draws" and not (p.step == "shows" and f.sketch and f.sketch.what == "shows") then
			f.sketch = nil
		end
		local page = self.pages[p.id]
		if page then
			page.f = f
			page.shook += dt
			local seated = fig.seat ~= nil and f.s > 0.9 and not fig.arms
			if p.step == "draws" then
				local q = f.sketch
				if not q or q.what ~= "draws" then
					q = { what = "draws", id = p.id }
					f.sketch = q
				end
				q.n, q.of, q.need, q.shook = p.n, p.of, p.need, page.shook
				local body: CFrame = f.J and f.J.body or f.root
				local pad = body * PAD
				local shown = seated and not p.hush
				if page.pad then
					put(page.pad, pad)
					page.pad.Transparency = if shown then 0 else 1
				end
				if page.sheet then
					-- it hangs on the plane of its back: that one lies on the pile
					put(page.sheet, pad * cf(0, 0.064, 0.02) * ON_LAP)
					page.sheet.Transparency = if shown then 0 else 1
				end
				if page.pencil then
					local nx, ny, lift = nib(q, f.t)
					if q.need or q.shook < 1.8 then
						nx, ny, lift = 0.24, 0, 1
					end
					local tip = pad * v3(nx, 0.085 + lift * 0.16, -ny * 0.8)
					local paw: Vector3 = body * f.handR.p
					local up = paw - tip
					up = if up.Magnitude > 0.05 then up.Unit else body.UpVector
					local right = up:Cross(body.LookVector)
					right = if right.Magnitude > 0.05 then right.Unit else body.RightVector
					put(page.pencil, CFrame.fromMatrix(tip, right, up))
					page.pencil.Transparency = if shown and p.need ~= "color" then 0 else 1
				end
				if shown and not p.need and page.shook > 1.8 then
					page.scratch = (page.scratch or 0) - dt
					if page.scratch <= 0 then
						page.scratch = 0.34 + (sin(f.t * 1.7) + 1) * 0.3
						Scratch.play("draws", pad.Position)
					end
				end
			elseif p.step == "shows" then
				for _, k in { "pad", "sheet", "pencil" } do
					if page[k] then
						page[k]:Destroy()
						page[k] = nil
					end
				end
				if seated and not fig.want then
					f.sketch = f.sketch or { what = "shows", id = p.id }
					holds(self, page, p, f)
				elseif page.showing then
					page.showing = false
					if page.card and f.cardModel == page.card then
						f:card(nil)
					end
					page.card = nil
				end
			end
		end
	end
	for id, q in self.fingers do
		if q.seen ~= self.t then
			-- the breath goes, and what was drawn in it
			local bus = self.o.bus
			if bus and bus.fogWindow then
				(bus :: any):fogWindow(q.w.row, q.w.side, 0)
			end
			q.part:Destroy()
			q.gone = true
			self.fingers[id] = nil
		end
	end
end

return Sketch
