--!strict
--!native
--[[ Road: the bus stands still and the world moves past it. Everything here is worked out from a seed and a distance, so
every player sees the same road without a single message about it. Client only, it decides nothing.

  local road = Road.new(parent)
  road:load({ "SEA", "TOWN" })          carves landscapes. Yields 1 to 3 s each, do it behind the title. A landscape that was
                                        not loaded is carved when setLeg asks for it
  road:setLeg(kind, seed, length)       "SEA", "PAPER", "WIRES", "TOWN" (or small letters), length in studs. Same landscape as
                                        before: the road just goes on. Another one: mist closes 20 to 80 studs down the road, the
                                        landscapes change places in it, and it opens again until 300
  road:jump(kind, seed, length, distance)  for tests: there at once, without the mist. Yields
  road:setTravel(distance, speed)       studs since the start of the leg, studs per second. Call it as rarely as you like, it runs
                                        on by itself. A distance that never starts at 0 again is fine too. To stand exactly right
                                        at the end say: length - studs that are still to go
  road:setSway(x)                       place in the lane, -1 left to 1 right edge of the road, up to 1.4 beside it
  road:bump(k)                          one jolt, 0 to 1
  road:arrive(place)                    a Model or Folder, built where it stands when the bus is there. It glides in to the end of
                                        the leg. Only anchored parts travel. Or a table { id }: you move the place
                                        yourself. The road always keeps BusPlan.STOP free, and for id "depot" the ground of
                                        Road.depot(), which stands across the road
  road:leave()                          forgets the place at once (else it rolls away behind you)
  road:setFork(on)                      call it right after setLeg: this leg ends at a fork with two signs, not at a stop
  road:take(side)                       "L" = Next stop, "R" = Depot: the road goes on along that branch. Then setLeg
  road:drop(model, gone)                somebody was put off: the model stands on the road and gets smaller; gone() after that
  road:step(dt)                         once per frame
  road:at(dist, x, y?) -> CFrame        where that place of this leg is now (dist studs after its start, x beside the middle)
  road:carry(model, dist, stay?, lowest?) a model built where it stands when the bus is there: comes along with the road and is in
                                        front of the door at `dist`. While it stands still you may move its parts, the road takes
                                        them along from where they are. Attribute "Still" is true then. Returns { remove }
  road:clear(dist, x0, x1, z0, z1)      nothing of the landscape beside the road stands there (z as seen from the bus at dist)
  road:hold(name, dist, box, floor)     something that stands across the road (Lou's hall): while it is there nothing of the
                                        landscape stands in its box, measured with the real size of every thing, and the road
                                        itself lies under its floor. Say it every frame, it costs nothing; dist = nil lets go
  road:swap()                           the bus stands in a hall: another landscape comes at once, without mist
  road:side(x)                          the road begins x studs beside the bus (behind one of the hall's two gates): in the first
                                        50 studs the bus swings over to it
  road:setBumps(bumps)                  leg.bumps: two holes with water, one for each row of wheels. Call it after setLeg
  road:setSink(y, seconds)              the town goes down (BusPlan.SINK)
  road:setLight(k)                      0 golden evening, 1 green-grey. Not needed when Storm runs: it does that itself
  road:plan(plan)                       once at the start of a trip, before the first setLeg. From it the road knows the leg after
                                        this one (so nothing has to bend while you look), where the bus will stand for a trouble,
                                        and which landscapes to carve next. Works without, only less smoothly
  road:raise(dist)                      the bus has broken down there: in the air a piece of street comes up under it
  road:halt(dist)                       straight and level there: the bus will stand at dist. plan() does it for troubles
  Road.now                              the road that was made last
  Road.depot()                          the warm hall at the end of the line, as a place for arrive (Model, built once)
Read: road.pull (sideways pull for Bus.lean), road.distance, road.moment (0..1 while the big quiet thing is there, or nil),
road.kind, road.frame, road.count, road.sky (a colour for Bus.setSky). ]]
local Path = require(script.Path)
local Pace = require(script.Parent.Kit.Pace)
local Look = require(script.Look)
local Heaven = require(script.Heaven)
local Weather = require(script.Weather)
local Types = require(script.Types)
local Quality = require(script.Parent.Quality)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Stations = require(Shared.Sim.Stations)
local Tune = require(Shared.Sim.Tune)
local SkyWay = require(Shared.Sim.SkyWay)
local Standing = require(Shared.Sim.Standing)
local Surface = require(script.Parent.Kit.Surface)

local Road = {}
Road.__index = Road
Road.LANE = 3.5 -- studs from the middle of the road at sway 1 (BusPlan.LANE)
Road.now = nil :: any
Road.MIST = 90 -- studs after which the landscapes change places
Road.portal = nil :: ((any, string) -> any)? -- what the bus drives through meanwhile (Moments/Portal)
local AWAY = CFrame.new(0, 9000, 0)
local LANDS = { "HILL" }
-- these come with a tunnel or an arch of their own (Moments/Portal), the others change in a bank of mist
local GATES = { SEA = true, PAPER = true, WIRES = true, TOWN = true }
local RISE, DEEP = 1.1, 60 -- seconds and studs in which a place comes up that was called too late
local STOP = { x0 = 10, x1 = 230, z0 = -130, z1 = 90 } -- free ground beside a standing bus, as in BusPlan

-- where a leg makes the bus stand on the way, in studs
type LegPlan = { land: string, seed: number, length: number, halts: { number } }

export type Item = Types.Item
export type Land = Types.Land

type Scene = {
	land: Land,
	path: Path.Path,
	items: { Item },
	parts: { BasePart },
	frames: { CFrame },
	from: { number }, -- first and last slot of every layer that stands
	to: { number },
	seed: number,
	piece: number, -- which piece of the path is this leg
	light: Look.Light,
	sky: string, -- which of the painted skies hangs over it
	lamps: { Item },
	glows: { Item }, -- windows and lamps that come on when it gets dark
	limit: number, -- nothing is put up beyond this: the fork stands there
	statics: any,
}
type Place = {
	parts: { BasePart },
	homes: { CFrame },
	frames: { CFrame },
	path: Path.Path?, -- nil: its landscape waits behind the mist
	s: number,
	late: number, -- 1: still under the ground, 0: there
	still: boolean,
	owner: Instance?, -- gets the attribute "Still"
	floor: boolean?, -- goes down with the town
	lowest: number?, -- but not further than this
	stay: number?, -- carried things: taken away so far behind the bus
}
type Dropped = { model: Model, at: CFrame, s: number, gone: (() -> ())? }

type Zone = { x0: number, x1: number, z0: number, z1: number, s: number, own: NumberRange?, hole: boolean? }
-- box: x and z as seen from the bus when it stands at dist. floor: what is lower than this may stay
type Hold = { dist: number, box: Rect, floor: number, scene: Scene?, s: number }
-- the ground people walk on at a stop: there the real size of a thing counts, not its middle
local YARD = { box = Rect.new(9.5, -52, 58, 34), floor = -1.3 }
-- the same where the bus stands in the middle of a leg: planks and crowns lie on the pavement, a petrol station needs its yard
local KERB = Rect.new(9.5, -64, 24, 26)
local PUMPS = Rect.new(9.5, -52, 64, 48)
local LANE = Rect.new(-38, -90, -12, 90) -- where the Other Bus drives beside us
local WIDE = Rect.new(9.5, -52, 64, 230) -- the wrong one has to be seen from afar
local LEFT = Rect.new(-34, -90, -9.5, 90) -- two lights, one on each side: nothing may stand before them
local RIGHT = Rect.new(9.5, -90, 34, 90)
-- how much room somebody who stands there needs: true = a petrol station, "both" = both sides
local function room(kind: any): { Rect }
	return if kind == "both"
		then { LEFT, RIGHT }
		elseif kind == "far" then { WIDE }
		elseif kind == "left" then { LANE }
		elseif kind then { PUMPS }
		else { KERB }
end
export type Road = typeof(setmetatable(
	{} :: {
		folder: Folder,
		kind: string,
		lands: { [string]: Land },
		skies: { [string]: Sky },
		pools: { [MeshPart]: { BasePart } },
		scene: Scene?,
		waiting: { kind: string, seed: number, length: number, halts: { number }? }?,
		standing: Standing.Standing,
		sunny: boolean, -- the quiet trip (Sim/Sunny)
		from: number, -- where the leg begins on the path
		length: number,
		raw: number, -- what setTravel said last, and what it said when the leg began
		base: number?,
		grow: number, -- the bends of a new leg grow out of the straight road
		distance: number,
		target: number,
		speed: number,
		sway: number,
		swayWant: number,
		swaySpeed: number,
		pull: number,
		jolt: number,
		time: number,
		frame: CFrame,
		moved: boolean,
		veil: number,
		mist: Look.Light?, -- what one sees outside while this land is not made yet
		place: Place?,
		carried: { Place },
		bumpItems: { any },
		sink: number,
		sinkFrom: number,
		sinkTo: number,
		sinkT: number,
		sinkFor: number,
		black: boolean,
		sunk: boolean, -- the sky under water hangs
		deepSky: Sky?, -- painted when a trip dives (Road.deep)
		hidden: boolean, -- see swap
		gateX: number, -- see side, and where on the path that was
		gateS: number,
		dropped: { Dropped },
		moon: Part?,
		wetMoon: Part?,
		lights: { { part: Part, light: PointLight, item: Item? } },
		lightClock: number,
		weather: Weather.Weather,
		moment: number?,
		big: { [string]: any },
		stages: { [string]: any },
		sky: Color3,
		zones: { Zone },
		nextZone: Zone?,
		holds: { [string]: Hold },
		pumps: { [number]: any }, -- the halts that need more room (room)
		yaw: number,
		swept: number,
		count: number,
		loading: { [string]: boolean },
		forkModel: Model?,
		forkAt: number,
		forkWaits: boolean,
		gate: any,
		legs: { LegPlan },
		leg: number, -- which of them this is, 0 when nobody told
		before: string, -- the landscape we came from
		glowClock: number,
		press: number, -- a halt that is still being pressed flat, 0 to 1
	},
	Road
))

function Road.new(parent: Instance): Road
	local folder = Instance.new("Folder")
	folder.Name = "Road"
	folder.Parent = parent
	local lights: { { part: Part, light: PointLight, item: Item? } } = {}
	for i = 1, 3 do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Transparency = 1
		p.Size = Vector3.one * 0.2
		p.CFrame = AWAY
		p.Name = "PassingLight"
		p.Parent = folder
		local l = Instance.new("PointLight")
		l.Range = 34
		l.Brightness = 0
		l.Shadows = i == 1 and Quality.current.passingShadows
		l.Parent = p
		lights[i] = { part = p, light = l }
	end
	local self: Road = setmetatable({
		folder = folder,
		kind = "",
		lands = {},
		skies = {},
		pools = {},
		scene = nil,
		waiting = nil,
		standing = Standing.new(),
		sunny = false,
		from = 0,
		length = 1,
		raw = 0,
		base = 0,
		grow = 1,
		distance = 0,
		target = 0,
		speed = 0,
		sway = 0,
		swayWant = 0,
		swaySpeed = 0,
		pull = 0,
		jolt = 0,
		time = 0,
		frame = CFrame.identity,
		moved = true,
		veil = 0,
		mist = nil,
		place = nil,
		dropped = {},
		moon = nil,
		wetMoon = nil,
		lights = lights,
		lightClock = 0,
		weather = Weather.new(folder),
		moment = nil,
		big = {},
		stages = {},
		sky = Color3.fromRGB(30, 50, 120),
		zones = {},
		nextZone = nil,
		holds = {},
		pumps = {},
		yaw = 999,
		swept = -1e9,
		count = 0,
		loading = {},
		forkModel = nil,
		forkAt = 0,
		forkWaits = false,
		gate = nil,
		carried = {},
		bumpItems = {},
		sink = 0,
		sinkFrom = 0,
		sinkTo = 0,
		sinkT = 1,
		sinkFor = 1,
		black = false,
		sunk = false,
		deepSky = nil,
		hidden = false,
		gateX = 0,
		gateS = -1e9,
		legs = {},
		leg = 0,
		before = "",
		glowClock = 0,
		press = 1,
	}, Road)
	Road.now = self
	Quality.onChange(function(settings)
		self.lights[1].light.Shadows = settings.passingShadows
		local scene = self.scene
		if scene then
			for _, item in scene.items do
				local far = item.template:GetAttribute("Behind")
				local wantShadow = item.template.CastShadow
					and not (typeof(far) == "number" and far >= settings.propShadowBehind)
					and not (settings.propShadowBehind == 0 and item.part.Size.Magnitude < 20)
				item.part.CastShadow = wantShadow
			end
		end
		self.moved = true
	end)
	return self
end

local function find(kind: string): Instance?
	return script:FindFirstChild(string.sub(kind, 1, 1) .. string.lower(string.sub(kind, 2)))
end
-- A landscape that nobody has built yet is the hill.
local function known(name: string): string
	local kind = string.upper(name)
	return if find(kind) then kind else "HILL"
end

-- On the road before the first landscape is carved (a friend with a quicker computer drove off): mist in its light, not a black nothing.
function Road.wait(self: Road, name: string)
	local module = find(known(name))
	if not self.scene and module and module:IsA("ModuleScript") then
		self.mist = ((require(module) :: any) :: Land).light
	end
end

-- Every carved thing of a landscape and its painted sky.
function Road.load(self: Road, kinds: { string }?)
	for _, name in kinds or LANDS do
		local kind = known(name)
		if self.lands[kind] then
			continue
		end
		if self.loading[kind] then
			while self.loading[kind] do
				task.wait()
			end
			continue
		end
		self.loading[kind] = true
		local began = os.clock()
		local ok, err = pcall(function()
			local module = find(kind)
			assert(module and module:IsA("ModuleScript"), "no landscape " .. kind)
			local land = (require(module) :: any) :: Land
			local left = 2
			task.spawn(function()
				local good, why = pcall(land.load)
				if not good then
					warn("[Road] " .. kind .. ": " .. tostring(why))
				end
				left -= 1
			end)
			task.spawn(function()
				self.skies[kind] = Heaven.paint(land.sky)
				left -= 1
			end)
			while left > 0 do
				task.wait()
			end
			self.lands[kind] = land
			if game:GetService("RunService"):IsStudio() then
				print(string.format("[Road] %s is there after %.1f s", kind, os.clock() - began))
			end
			-- dark and late skies are only needed later during storm/dusk
			if land.dark or land.late then
				task.spawn(function()
					if land.dark and not self.skies[kind .. "*"] then
						self.skies[kind .. "*"] = Heaven.paint(land.dark, 256)
					end
					if land.late and not self.skies[kind .. "+"] then
						self.skies[kind .. "+"] = Heaven.paint(land.late.sky, 384)
					end
				end)
			end
		end)
		self.loading[kind] = nil
		if not ok then
			warn("[Road] " .. tostring(err))
		end
	end
end

-- ---------------------------------------------------------------- things along the road
local function take(self: Road, template: MeshPart): BasePart
	local pool = self.pools[template]
	if not pool then
		pool = {}
		self.pools[template] = pool
	end
	local p = table.remove(pool)
	if not p then
		p = template:Clone()
		p.Parent = self.folder
		self.count += 1
	end
	local far = template:GetAttribute("Behind")
	local q = Quality.current
	local cast = template.CastShadow
		and not (typeof(far) == "number" and far >= q.propShadowBehind)
		and not (q.propShadowBehind == 0 and (p :: BasePart).Size.Magnitude < 20)
	if (p :: BasePart).CastShadow ~= cast then
		(p :: BasePart).CastShadow = cast
	end
	return p :: BasePart
end

local function giveBack(self: Road, item: Item)
	local p = item.part
	p.CFrame = AWAY
	table.insert(self.pools[item.template], p)
end

-- How far a thing reaches over the floor of a box that stands at s: nil = it is not in it
local function over(path: Path.Path, item: Item, s: number, box: Rect, floor: number): number?
	-- far away along the road: not worth a closer look
	if math.abs(item.s - s) > 420 then
		return nil
	end
	local rel = path:stand(s):ToObjectSpace(item.map)
	local half = item.part.Size / 2
	local x, y, z = rel.XVector, rel.YVector, rel.ZVector
	local p = rel.Position
	local hx = math.abs(x.X) * half.X + math.abs(y.X) * half.Y + math.abs(z.X) * half.Z
	local hz = math.abs(x.Z) * half.X + math.abs(y.Z) * half.Y + math.abs(z.Z) * half.Z
	if p.X + hx <= box.Min.X or p.X - hx >= box.Max.X or p.Z + hz <= box.Min.Y or p.Z - hz >= box.Max.Y then
		return nil
	end
	local top = p.Y + math.abs(x.Y) * half.X + math.abs(y.Y) * half.Y + math.abs(z.Y) * half.Z
	return if top > floor then top - floor else nil
end
-- May it stay where something stands across the road? The road itself goes under the floor
local function fits(self: Road, scene: Scene, item: Item): boolean
	for _, h in self.holds do
		if h.scene == scene then
			local high = over(scene.path, item, h.s, h.box, h.floor)
			if high then
				if not item.ground or high > 1.4 then
					return false
				end
				-- Keep the road under the hall floor without creating a steep cliff at the yard boundary.
				-- What lies wholly inside goes all the way down: it stuck out of the planks
				local z = scene.path:stand(h.s):PointToObjectSpace(item.map.Position).Z
				local within = z > h.box.Min.Y + 34 and z < h.box.Max.Y - 34
				local drop = if within then high + 0.05 else math.min(high + 0.02, 0.14)
				item.base = CFrame.new(0, -drop, 0) * item.base
				item.map = item.base * item.offset
			end
		end
	end
	return true
end

-- True when a non-ground prop overlaps a stop yard or halt kerb/pump zone.
local function inKeepOut(self: Road, scene: Scene, item: Item): boolean
	if item.ground then
		return false
	end
	for i, p in scene.path.pieces do
		local e = p.from + p.length
		for _, h in p.halts do
			for _, box in room(self.pumps[h]) do
				if over(scene.path, item, p.from + h, box, YARD.floor) then
					return true
				end
			end
		end
		if
			(p.stand and over(scene.path, item, e, YARD.box, YARD.floor))
			or (i == 1 and over(scene.path, item, p.from, YARD.box, YARD.floor))
		then
			return true
		end
	end
	return false
end

-- A place with water in it brings the ground on its side of the road along (Places/Spots/Dock). half: so far a piece of the bank
-- reaches before and behind its middle. A piece that sticks out of the place stays, so that no gap opens at its ends
local function holed(q: Zone, z: number, half: number): boolean
	return z - half > q.s - q.z1 and z + half < q.s - q.z0
end

local function put(
	self: Road,
	scene: Scene,
	template: MeshPart?,
	s: number,
	at: CFrame,
	scale: (number | Vector3)?,
	tint: Color3?,
	o: Types.Options?
): Item?
	if not template then
		return nil
	end
	local x = at.X
	local opt: Types.Options = o or {}
	s += opt.along or 0
	local wide = opt.wide or 0
	-- a stop has its own ground and houses to the right of the road
	local z = s - at.Z
	if opt.ground then
		-- the depot lies on its own floor, there is no road in it
		for _, q in self.zones do
			local own = q.own
			if own and z > q.s - own.Max and z < q.s - own.Min or q.hole and opt.bank and holed(q, z, opt.bank) then
				return nil
			end
		end
	else
		for _, q in self.zones do
			if x + wide > q.x0 and x - wide < q.x1 and z > q.s - q.z1 - wide and z < q.s - q.z0 + wide then
				return nil
			end
		end
		if x + wide > STOP.x0 - 1 and x - wide < STOP.x1 then
			for i, p in scene.path.pieces do
				if i == 1 and z > p.from - STOP.z1 - wide and z < p.from - STOP.z0 + wide then
					return nil
				end
				local e = p.from + p.length
				if p.stand and z > e - STOP.z1 - wide and z < e - STOP.z0 + wide then
					return nil
				end
			end
		end
		for _, p in scene.path.pieces do
			local e = p.from + p.length
			if not p.stand and z > e + 8 and z < e + 330 and math.abs(x) < 150 + wide then
				return nil
			end
		end
	end
	local k: any = scale or 1
	local part = take(self, template)
	local size = template.Size * k
	if part.Size ~= size then
		part.Size = size
	end
	local color = tint or template.Color
	if part.Color ~= color then
		part.Color = color
	end
	local offset = CFrame.new((template:GetAttribute("Offset") :: Vector3) * k)
	local base = scene.path:pose(s) * at
	if opt.map then
		base = opt.map
	elseif opt.axis then
		base = scene.path:axis(s) * at
	elseif not opt.ground and not opt.slope then
		base = scene.path:stand(s) * at
	end
	local item: Item = {
		axis = opt.axis == true,
		fixed = opt.map ~= nil,
		glow = opt.glow,
		shown = 0,
		at = at,
		slot = s,
		part = part,
		template = template,
		base = base,
		map = base * offset,
		offset = offset,
		s = s,
		move = opt.move,
		ground = opt.ground == true,
		bank = opt.bank,
		slope = opt.slope,
		far = false,
		layer = 0,
		behind = (template:GetAttribute("Behind") :: number?) or 160,
		lamp = opt.lamp,
		lampColor = opt.lampColor,
	}
	if not fits(self, scene, item) or inKeepOut(self, scene, item) then
		giveBack(self, item)
		return nil
	end
	local i = #scene.items + 1
	scene.items[i] = item
	scene.parts[i] = part
	scene.frames[i] = AWAY
	if item.lamp then
		table.insert(scene.lamps, item)
	end
	if item.glow then
		part.Transparency = 1
		table.insert(scene.glows, item)
	end
	self.moved = true
	return item
end

local function part(item: Item): BasePart
	return item.part
end
local function drop(self: Road, scene: Scene, keep: (Item) -> boolean)
	local items, parts, frames = scene.items, scene.parts, scene.frames
	local n = #items
	local i = 1
	while i <= n do
		local item = items[i]
		if keep(item) then
			i += 1
		else
			giveBack(self, item)
			if item.lamp then
				local at = table.find(scene.lamps, item)
				if at then
					table.remove(scene.lamps, at)
				end
			end
			if item.glow then
				local at = table.find(scene.glows, item)
				if at then
					table.remove(scene.glows, at)
				end
				part(item).Transparency = 0
			end
			items[i], parts[i], frames[i] = items[n], parts[n], frames[n]
			items[n], parts[n], frames[n] = nil, nil, nil
			n -= 1
		end
	end
end

local function close(self: Road, scene: Scene)
	Look.dark(0)
	drop(self, scene, function()
		return false
	end)
	if scene.statics then
		(scene.statics :: any).folder.Parent = nil
	end
	for _, l in self.lights do
		l.item = nil
		l.light.Brightness = 0
		l.part.CFrame = AWAY
	end
	for _, big in self.big do
		if big.model then
			big.model.Parent = nil
		end
	end
	self.moment = nil
end

-- Puts up what has come into sight and takes away what is far behind. `most` = slots per call; math.huge at the start.
-- How far a place is from the big quiet thing of its leg, so that nothing stands in front of it.
local function nearMoment(scene: Scene, s: number): number
	local moment = scene.land.moment
	if moment then
		for i, p in scene.path.pieces do
			if i % 3 == 1 and s >= p.from and s < p.from + p.length and p.length > moment.before + moment.after then
				return s - (p.from + p.length * moment.at)
			end
		end
	end
	return 1e6
end

local function stream(self: Road, scene: Scene, d: number, most: number): boolean
	local left = most
	local done = true
	local farScale = Quality.current.farScale
	for index, layer in scene.land.layers do
		local layerScale = if layer.far then 1 else farScale
		local first = math.ceil((d - layer.behind * layerScale) / layer.every)
		local last = math.floor(
			math.min(d + layer.ahead * layerScale, if layer.far then math.huge else scene.limit) / layer.every
		)
		if scene.to[index] < scene.from[index] or scene.to[index] < first then
			scene.from[index], scene.to[index] = first, first - 1
		end
		while scene.to[index] < last and left > 0 do
			local i = scene.to[index] + 1
			scene.to[index] = i
			left -= 1
			local s = i * layer.every
			local rng = Random.new(scene.seed * 131 + index * 7919 + i * 17)
			local ctx: Types.Context = {
				s = s,
				i = i,
				near = nearMoment(scene, s),
				rng = rng,
				put = function(template, at, scale, tint, o)
					local item = put(self, scene, template, s, at, scale, tint, o)
					if item then
						item.far = layer.far == true
						item.layer = index
					end
					return item
				end,
				pose = function(at: number)
					return scene.path:pose(at)
				end,
				calm = math.abs(scene.path:curve(s)) < 0.02,
				path = scene.path,
				seed = scene.seed,
			}
			layer.slot(ctx)
		end
		if scene.to[index] < last then
			done = false
		end
		scene.from[index] = math.max(scene.from[index], first)
	end
	return done
end

-- Finishes background detail meshes for a landscape and puts them into the road that is there (zero missing road).
local moreLoaded: { [string]: boolean } = {}
function Road.loadMore(self: Road, kinds: { string }?)
	for _, name in kinds or LANDS do
		local kind = known(name)
		if moreLoaded[kind] then
			continue
		end
		local land = self.lands[kind]
		if not land or not land.loadMore then
			continue
		end
		moreLoaded[kind] = true
		local ok, err = pcall(land.loadMore)
		if not ok then
			warn("[Road] " .. kind .. " more: " .. tostring(err))
		else
			if land.statics then
				local old = self.stages[kind]
				local rebuilt = land.statics(self.folder)
				self.stages[kind] = rebuilt
				if self.scene and self.scene.land == land then
					rebuilt.folder.Parent = self.folder
					self.scene.statics = rebuilt
				end
				if old and (old :: any).folder then
					(old :: any).folder:Destroy()
				end
			end
			if self.scene and self.scene.land == land then
				-- one layer in every frame, each taken away and put back at once: nothing is ever missing, and no frame stands still.
				-- Every slot has a seed of its own, so all that was there already comes back in the same place
				local scene = self.scene
				for index in scene.land.layers do
					task.wait()
					if self.scene ~= scene then
						break -- the next road is made with the new pieces anyway
					end
					drop(self, scene, function(item)
						return item.layer ~= index
					end)
					scene.from[index], scene.to[index] = 1, 0
					stream(self, scene, self.from + self.distance, 10000)
					self.moved = true
				end
			end
		end
	end
end

-- The legs that follow this one in the same landscape: their bends are there before anybody sees them.
local function ahead(self: Road, scene: Scene)
	local now = self.legs[self.leg]
	if not now then
		return
	end
	local path = scene.path
	for i = self.leg + #path.pieces - scene.piece + 1, #self.legs do
		local l = self.legs[i]
		if l.land ~= self.kind then
			break
		end
		path:add(l.seed, l.length, 1, l.halts)
	end
	for i = self.leg + 1, #self.legs do
		local kind = self.legs[i].land
		if not self.lands[kind] then
			task.spawn(function()
				self:load({ kind })
			end)
			break
		end
	end
end
-- everything stands where the path is now
local function pose(self: Road, scene: Scene, from: number)
	for _, item in scene.items do
		if item.slot > from and not item.fixed then
			local path = scene.path
			local at = if item.axis
				then path:axis(item.slot)
				elseif item.ground or item.slope then path:pose(item.slot)
				else path:stand(item.slot)
			item.base = at * item.at
			item.map = item.base * item.offset
		end
	end
	drop(self, scene, function(item)
		return fits(self, scene, item) and not inKeepOut(self, scene, item)
	end)
end

-- Making a landscape takes seconds, and meanwhile somebody can ask for the next road. Only the newest wish is laid, and what is
-- there is cleared after the wait, not before it: else the street of the older one stays in the middle of the bus for ever.
-- false: another one came in between
local wish: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any
local function open(self: Road, kind: string, seed: number, length: number, halts: { number }?): boolean
	local mine = (wish[self] or 0) + 1
	wish[self] = mine
	self:load({ kind })
	local land = self.lands[kind]
	if not land or wish[self] ~= mine then
		return false
	end
	self.before = self.kind
	if self.scene then
		close(self, self.scene)
	end
	-- the bus broke down before this landscape was there: it is laid with the street already under it
	local stands, streets = self.standing:opened(), Types.streets[seed]
	if stands and streets then
		Types.streets[seed] = SkyWay.raise(streets, stands) or streets
	end
	local scene: Scene = {
		land = land,
		path = Path.new(seed, length, if land.style then land.style(self.before) else nil, halts),
		items = {},
		parts = {},
		frames = {},
		from = table.create(#land.layers, 0),
		to = table.create(#land.layers, -1),
		seed = seed,
		piece = 1,
		light = land.light,
		sky = kind,
		lamps = {},
		glows = {},
		limit = math.huge,
		statics = nil,
	}
	local late = land.late
	if late and late.after[self.before] then
		scene.light, scene.sky = late.light, kind .. "+"
	end
	Look.late = if scene.light ~= land.light then 1 else 0
	if self.sunny and land.day then
		scene.light, scene.sky = land.day.light, kind .. "#"
		Look.late = 0
		if not self.skies[scene.sky] then
			self.skies[scene.sky] = Heaven.paint(land.day.sky, 384)
		end
	end
	self.scene = scene
	self.kind = kind
	self.from, self.length, self.grow, self.press = 0, length, 1, 1
	self.gateX, self.gateS = 0, -1e9
	for _, h in self.holds do
		h.scene, h.s = scene, h.dist
	end
	ahead(self, scene)
	if land.statics then
		-- built once for each landscape, then only put away and taken out again
		local statics = self.stages[kind] or land.statics(self.folder)
		self.stages[kind] = statics
		statics.folder.Parent = self.folder
		scene.statics = statics
	end
	local sky = self.skies[scene.sky]
	if sky then
		Heaven.hang(if Look.wet > 0.2 and self.deepSky then self.deepSky else sky)
		self.black = false
		self.yaw = 999
		self.swept = -1e9
	end
	if not self.moon then
		self.moon = Heaven.moon(self.folder, land.moon.size)
	end
	if land.moon.water and not self.wetMoon then
		self.wetMoon = Heaven.moon(self.folder, land.moon.size, true)
	end
	for _, m in { self.moon, self.wetMoon } :: { Part } do
		local gui = m:FindFirstChildOfClass("BillboardGui") :: BillboardGui
		gui.Size = UDim2.fromScale(land.moon.size, land.moon.size)
		gui.Enabled = land.moon.size > 0 and (m == self.moon or land.moon.water == true)
	end
	self.sky = land.sky.mid:Lerp(land.sky.horizon, 0.4)
	Look.apply(scene.light, self.veil)
	self.weather:set(land.weather)
	if land.moment and not self.big[kind] then
		self.big[kind] = land.moment.build()
	end
	self.moved = true
	return true
end

-- ---------------------------------------------------------------- what the game says
-- ground that has to be empty from now on
local function clear(self: Road, scene: Scene, zones: { Zone })
	for _, q in zones do
		table.insert(self.zones, q)
		drop(self, scene, function(item)
			local z = item.slot - item.at.Z
			return item.ground or not (z > q.s - q.z1 and z < q.s - q.z0 and item.at.X > q.x0 and item.at.X < q.x1)
		end)
	end
	self.moved = true
end

-- Which leg of the plan this is, and where the bus will have to stand on it.
local function lookUp(self: Road, kind: string, seed: number, length: number): { number }?
	for i = self.leg + 1, #self.legs do
		local l = self.legs[i]
		if l.seed == seed and l.land == kind and math.abs(l.length - length) < 1 then
			self.leg = i
			return l.halts
		end
	end
	self.leg = 0
	return nil
end

-- The sun comes out over a landscape that is there already, or goes. Its sky is painted meanwhile
local function daylight(self: Road)
	local scene = self.scene
	local day = if scene then scene.land.day else nil
	if not scene or not day then
		return
	end
	local name = self.kind .. "#"
	if self.sunny == (scene.sky == name) then
		return
	elseif not self.sunny then
		scene.light, scene.sky = scene.land.light, self.kind
	else
		scene.light, scene.sky = day.light, name
		Look.late = 0
	end
	Look.apply(scene.light, self.veil)
	task.spawn(function()
		if not self.skies[scene.sky] then
			self.skies[scene.sky] = Heaven.paint(day.sky, 384)
		end
		local sky = self.skies[scene.sky]
		if sky and self.scene == scene and Look.wet <= 0.2 then
			Heaven.hang(sky)
			self.black, self.yaw = false, 999
		end
	end)
end
-- plan: a TripTypes.Plan
function Road.plan(self: Road, plan: any)
	self.sunny = plan.sunny == true
	daylight(self)
	self.legs, self.leg, self.pumps = {}, 0, {}
	local stations = Stations.of(plan, Tune)
	for i, leg in plan.legs do
		local length = leg.seconds * Path.SPEED
		local halts = {}
		if leg.trouble then
			table.insert(halts, leg.trouble.at * length)
		end
		if stations[i] then
			table.insert(halts, stations[i] * length)
			self.pumps[stations[i] * length] = true
		end
		if leg.land == "SKY" then
			Types.streets[leg.seed] = SkyWay.streets(leg, stations[i])
			Types.stops[leg.seed] = leg.stop.kind
		end
		if leg.danger and (leg.danger.id == "falsestation" or leg.danger.id == "light") then
			-- what pretends to be a petrol station needs as much room, and two lights have to be seen from far away
			table.insert(halts, leg.danger.at * length + Tune.STRANGE_FAR)
			self.pumps[leg.danger.at * length + Tune.STRANGE_FAR] = if leg.danger.id == "light" then "both" else "far"
		end
		if leg.danger and leg.danger.id == "otherbus" then
			-- it drives beside us for some seconds: no tree may stand in its way
			for k = 180, 860, 170 do
				local at = leg.danger.at * length + k
				if at < length - 80 then
					table.insert(halts, at)
					self.pumps[at] = "left"
				end
			end
		end
		table.insert(self.legs, { land = known(leg.land), seed = leg.seed, length = length, halts = halts })
	end
	-- the first leg may have been announced already: then its bends and those of the next ones are laid now
	local scene, waiting = self.scene, self.waiting
	if waiting then
		waiting.halts = lookUp(self, waiting.kind, waiting.seed, waiting.length)
	elseif scene then
		local p = scene.path.pieces[scene.piece]
		local halts = lookUp(self, self.kind, p.seed, p.length)
		if halts then
			for i = #scene.path.pieces, scene.piece + 1, -1 do
				table.remove(scene.path.pieces, i)
			end
			if #halts > 0 then
				p.halts = halts
			end
			p.k, self.grow = 1, 1
			ahead(self, scene)
			scene.path:lay()
			pose(self, scene, p.from)
			self.moved = true
		end
	end
end

-- the bus stands at dist and did not plan to: a landscape without ground brings some. nil = it drives again
function Road.raise(self: Road, dist: number?)
	local scene = self.scene
	local now = self.standing:ask(dist, scene ~= nil and not self.waiting)
	if not scene or not now then
		return
	end
	local raise = (scene.land :: any).raise :: ((any, any, number, any) -> ())?
	if raise ~= nil then
		local p = scene.path.pieces[scene.piece]
		raise(self, p, now, function(template: MeshPart?, s: number, at: CFrame, scale: any, o: Types.Options)
			put(self, scene, template, p.from + s, at, scale, nil, o)
		end)
		self.moved = true
	end
end
-- wide: more room than the kerb (room)
function Road.halt(self: Road, dist: number, wide: any)
	local scene = self.scene
	if not scene or self.waiting then
		return
	end
	local p = scene.path.pieces[scene.piece]
	for _, h in p.halts do
		if math.abs(h - dist) < 30 then
			return
		end
	end
	table.insert(p.halts, dist)
	if wide then
		self.pumps[dist] = wide
	end
	p.soft, self.press = 0, 0
	drop(self, scene, function(item)
		for _, box in if item.ground then {} else room(wide) do
			if over(scene.path, item, p.from + dist, box, YARD.floor) then
				return false
			end
		end
		return true
	end)
end

function Road.setLeg(self: Road, name: string, seed: number, length: number)
	local kind = known(name)
	local scene = self.scene
	self.standing:left()
	self.moment = nil
	self.base = nil
	local halts = lookUp(self, kind, seed, length)
	if not scene then
		self.distance, self.target = 0, 0
		local laid = open(self, kind, seed, length, halts)
		local new = self.scene
		if laid and new then
			-- another landscape can take its place meanwhile: what is laid for the old one then would stay for ever
			while self.scene == new and not stream(self, new, 0, 24) do
				task.wait()
			end
		end
		return
	end
	local d = self.from + self.distance
	local path = scene.path
	local last = path.pieces[scene.piece]
	if kind == self.kind and not self.waiting and math.abs(d - last.from - last.length) < 80 then
		-- the same landscape: the road goes on where it is
		if self.gate then
			self.gate:close()
			self.gate = nil
		end
		local next = path.pieces[scene.piece + 1]
		if next and next.seed == seed and math.abs(next.length - length) < 1 then
			self.from = next.from
			self.grow = 1
		else
			for i = #path.pieces, scene.piece + 1, -1 do
				table.remove(path.pieces, i)
			end
			self.from = path:add(seed, length, 0, halts)
			self.grow = 0
		end
		scene.piece += 1
		self.press = 1
		self.distance = math.max(0, d - self.from)
		self.target = self.distance
		self.length = length
		scene.limit = math.huge
		if not last.stand then
			for i, layer in scene.land.layers do
				if not layer.far then
					scene.to[i] = math.min(scene.to[i], math.floor((last.from + last.length + 4) / layer.every))
				end
			end
		end
		self.moved = true
		return
	end
	-- another one: the old landscape goes on beyond its end until the mist has closed
	self.from = d
	self.distance, self.target = 0, 0
	self.waiting = { kind = kind, seed = seed, length = length, halts = halts }
	self.length = length
	if self.gate then
		self.gate:close()
	end
	self.gate = if Road.portal and GATES[kind] then Road.portal(self, kind) else nil
	if self.gate then
		clear(self, scene, self.gate:zones(d))
	end
	task.spawn(function()
		self:load({ kind })
	end)
end

function Road.jump(self: Road, name: string, seed: number, length: number, distance: number)
	self.standing:left()
	self.waiting = nil
	if self.gate then
		self.gate:close()
		self.gate = nil
	end
	self.zones = {}
	self.gateX, self.gateS = 0, -1e9
	self:leave()
	self:setFork(false)
	self.veil = 0
	if not open(self, known(name), seed, length, lookUp(self, known(name), seed, length)) then
		return
	end
	self.distance, self.target, self.raw, self.base, self.speed = distance, distance, distance, 0, 0
	local scene = self.scene
	if scene then
		while self.scene == scene and not stream(self, scene, distance, 24) do
			task.wait()
		end
	end
end

function Road.setTravel(self: Road, distance: number, speed: number)
	if not self.base then
		-- the first word about this leg: does the count go on, or did it start again?
		self.base = if distance > 60 and math.abs(distance - self.raw) < 200 then self.raw else 0
	end
	local base = self.base :: number
	self.raw = distance
	self.target = distance - base
	self.speed = speed
	if math.abs(self.target - self.distance) > 60 then
		self.distance = self.target
	end
end
function Road.setSway(self: Road, x: number)
	self.swayWant = math.clamp(x, -1.4, 1.4)
end
function Road.bump(self: Road, k: number)
	self.jolt = math.max(self.jolt, k)
end

-- A place that stands across the road (the depot) says how much ground it needs. What is already there goes.
-- here: it stands around the bus now, not at the end of the leg
local function free(self: Road, need: any, own: any, here: boolean?, hole: boolean?)
	if typeof(need) ~= "Rect" then
		return
	end
	local function zone(s: number): Zone
		return { x0 = need.Min.X, x1 = need.Max.X, z0 = need.Min.Y, z1 = need.Max.Y, s = s, own = own, hole = hole }
	end
	local scene = self.scene
	if not scene then
		self.zones = { zone(0) } -- the night starts here
	elseif self.waiting and not here then
		self.nextZone = zone(self.length)
	else
		local q = zone(self.from + (if here then self.distance else self.length))
		table.insert(self.zones, q)
		drop(self, scene, function(item)
			local z = item.slot - item.at.Z
			local on = z > q.s - q.z1 and z < q.s - q.z0
			if item.ground and own then
				return not (z > q.s - own.Max and z < q.s - own.Min)
			end
			if hole and item.bank then
				return not holed(q, z, item.bank)
			end
			return item.ground or not (on and item.at.X > q.x0 and item.at.X < q.x1)
		end)
	end
	self.moved = true
end

local function gather(place: Instance): ({ BasePart }, { CFrame })
	local parts: { BasePart }, homes: { CFrame } = {}, {}
	for _, d in place:GetDescendants() do
		if d:IsA("BasePart") and d.Anchored then
			table.insert(parts, d)
			table.insert(homes, d.CFrame)
		end
	end
	return parts, homes
end

function Road.arrive(self: Road, what: Instance | { [string]: any })
	local scene = self.scene
	if typeof(what) ~= "Instance" then
		local spec = what :: { [string]: any }
		if spec.id == "depot" then
			local hall = Road.depot()
			free(self, hall:GetAttribute("Free"), hall:GetAttribute("Own"), spec.here)
		elseif
			type(spec.x0) == "number"
			and type(spec.x1) == "number"
			and type(spec.z0) == "number"
			and type(spec.z1) == "number"
		then
			free(self, Rect.new(spec.x0, spec.z0, spec.x1, spec.z1), nil, spec.here, spec.hole)
		end
		return
	end
	if not scene then
		return
	end
	local place: Instance = what
	self:leave()
	local parts, homes = gather(place)
	local left = self.length - self.distance
	self.place = {
		parts = parts,
		homes = homes,
		frames = table.create(#parts, AWAY),
		path = if self.waiting then nil else scene.path,
		s = self.length + (if self.waiting then 0 else self.from),
		-- called too late: it comes up out of the ground, at the one spot where the road is level for it. It used to slide along
		-- the road, and its lawn is one flat plate: on a hill that stood 8 studs over the pavement and waved
		late = if left > 1 and left < 380 then 1 else 0,
		still = false,
		owner = place,
	}
	free(self, place:GetAttribute("Free"))
	self.moved = true
end

function Road.leave(self: Road)
	local place = self.place
	if place then
		self.place = nil
		for i in place.parts do
			place.frames[i] = AWAY
		end
		workspace:BulkMoveTo(place.parts, place.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Road.at(self: Road, dist: number, x: number?, y: number?): CFrame
	local scene = self.scene
	if not scene or self.waiting then
		return CFrame.new(x or 0, y or 0, self.distance - dist)
	end
	local s = self.from + dist
	local side = 0
	if math.abs(s - self.gateS) < 1 and self.gateX ~= 0 then
		-- At d = gateS the hall is centered on the bus (x = 0); as the bus rolls out it aligns with the open gate (x = -gateX).
		side = self.gateX
	end
	local at = self.frame * scene.path:pose(s) * CFrame.new((x or 0) - side, y or 0, 0)
	-- in the air everything beside the street is as far below the bus as the street is
	return if self.kind == "SKY" then CFrame.new(0, self.sink, 0) * at else at
end

-- stay: studs behind the bus where the road lets go of it
function Road.carry(self: Road, model: Instance, dist: number, stay: number?, lowest: number?): { remove: () -> () }
	local parts, homes = gather(model)
	local place: Place = {
		parts = parts,
		homes = homes,
		frames = table.create(#parts, AWAY),
		path = nil,
		s = self.from + dist,
		late = 0,
		still = false,
		owner = model,
		floor = true,
		lowest = lowest,
		stay = stay or 420,
	}
	table.insert(self.carried, place)
	self.moved = true
	return {
		remove = function()
			local i = table.find(self.carried, place)
			if i then
				table.remove(self.carried, i)
			end
		end,
	}
end

function Road.clear(self: Road, dist: number, x0: number, x1: number, z0: number, z1: number)
	local scene = self.scene
	if scene then
		local d = self.from + self.distance
		for i = #self.zones, 1, -1 do
			if d - self.zones[i].s > 900 then
				table.remove(self.zones, i)
			end
		end
		clear(self, scene, { { x0 = x0, x1 = x1, z0 = z0, z1 = z1, s = self.from + dist } })
	end
end

function Road.hold(self: Road, name: string, dist: number?, box: Rect?, floor: number?)
	local scene = self.scene
	if not dist or not box then
		self.holds[name] = nil
		return
	end
	local h = self.holds[name]
	local s = self.from + dist
	if math.abs(s - self.gateS) < 1 and self.gateX ~= 0 then
		box = Rect.new(box.Min.X - self.gateX, box.Min.Y, box.Max.X - self.gateX, box.Max.Y)
	end
	if h and h.scene == scene and math.abs(h.s - s) < 0.5 and h.box == box then
		h.dist = dist
		return
	end
	local new: Hold = { dist = dist, box = box, floor = (floor or -1.5) - 0.03, scene = scene, s = s }
	self.holds[name] = new
	if scene then
		drop(self, scene, function(item)
			return fits(self, scene, item)
		end)
		self.moved = true
	end
end
-- The bus stands in a hall and nobody sees the road: the next landscape comes at once, without mist
function Road.swap(self: Road)
	if self.waiting and not self.gate and self.distance < Road.MIST then
		self.hidden = true
	end
end

function Road.side(self: Road, x: number)
	local s = self.from + self.distance
	if x ~= self.gateX or math.abs(s - self.gateS) > 0.5 then
		self.gateX, self.gateS = x, s
		self.moved = true
	end
end

function Road.setSink(self: Road, y: number, seconds: number?)
	self.sinkFrom, self.sinkTo = self.sink, y
	self.sinkT, self.sinkFor = 0, math.max(seconds or 6, 0.01)
end

-- how much of the daylight the drawn curtains keep out, 0 to 1
function Road.setRoom(_: Road, k: number)
	Look.room(k)
end
-- the sky as it is seen from under the water. Yields; once is enough
function Road.deep(self: Road)
	if not self.deepSky then
		self.deepSky = Heaven.paint({
			zenith = Color3.fromRGB(92, 186, 188),
			mid = Color3.fromRGB(72, 168, 182),
			horizon = Color3.fromRGB(80, 182, 196),
			ground = Color3.fromRGB(78, 178, 192),
			stars = 0,
			clouds = 0,
			cloudLight = Color3.fromRGB(92, 186, 188),
			cloudDark = Color3.fromRGB(72, 168, 182),
			glowAt = Vector3.new(0.2, 1, -0.2),
			glow = Color3.fromRGB(168, 232, 222),
			seed = 5,
		}, 256)
	end
end
function Road.setLight(_: Road, k: number)
	Look.storm(k)
end

function Road.setBumps(self: Road, bumps: { { at: number, x: number } })
	for _, b in self.bumpItems do
		b.carry.remove()
		b.model:Destroy()
	end
	self.bumpItems = {}
	local scene = self.scene
	local build = if scene then scene.land.bump else nil
	if not build then
		return
	end
	for i, b in bumps do
		local model = build(i)
		model:PivotTo(CFrame.new(b.x * Road.LANE, 0, 0))
		model.Parent = self.folder
		table.insert(self.bumpItems, { model = model, carry = self:carry(model, b.at * self.length, 60) })
	end
end

function Road.setFork(self: Road, on: boolean)
	if self.forkModel then
		self.forkModel:Destroy()
		self.forkModel = nil
	end
	self.forkWaits = on and self.waiting ~= nil
	local scene = self.scene
	if not scene or not on or self.waiting then
		return
	end
	local piece = scene.path.pieces[scene.piece]
	piece.stand = false
	local e = piece.from + piece.length
	local model = (require(script:FindFirstChild("Fork") :: any) :: any).build(scene.land) :: Model
	model.Parent = self.folder
	self.forkModel = model
	self.forkAt = e
	scene.limit = e + 4
	drop(self, scene, function(item)
		return item.far or item.slot <= e + 4
	end)
	for i, layer in scene.land.layers do
		if not layer.far then
			scene.to[i] = math.min(scene.to[i], math.floor((e + 4) / layer.every))
		end
	end
	self.moved = true
end

function Road.take(self: Road, side: string)
	local scene = self.scene
	if not scene then
		return
	end
	local piece = scene.path.pieces[scene.piece]
	piece.fork = if side == "L" then -1 else 1
	scene.path:lay()
	scene.limit = math.huge
	self.moved = true
end

function Road.drop(self: Road, model: Model, gone: (() -> ())?)
	local scene = self.scene
	if scene then
		local s = self.from + self.distance
		table.insert(self.dropped, { model = model, at = self.frame:Inverse() * model:GetPivot(), s = s, gone = gone })
	end
end

-- Where the end of this leg is now, seen from the bus. nil while it lies in a landscape that has not come yet.
function Road.ending(self: Road): CFrame?
	local scene = self.scene
	return if scene and not self.waiting then self.frame * scene.path:pose(self.from + self.length) else nil
end
-- Remembers the spot where the bus is, and says later where it has got to. nil: another landscape came
function Road.mark(self: Road): any
	return if self.scene == nil then nil else { scene = self.scene, s = self.from + self.distance }
end
function Road.spot(self: Road, mark: any): CFrame?
	local scene = self.scene
	return if scene and scene == mark.scene then self.frame * scene.path:pose(mark.s) else nil
end

function Road.depot(): Model
	return (require(script:FindFirstChild("Depot") :: any) :: any).build()
end

-- ---------------------------------------------------------------- every frame
function Road.ride(self: Road, place: Place, here: boolean, d: number, dt: number)
	local s = place.s
	local scene = self.scene
	local at
	if scene and here and s - d < 1500 and d - s < 1200 then
		place.late = math.max(0, place.late - dt / RISE)
		if math.abs(s - d) < 0.02 and place.late == 0 and self.speed == 0 then
			at = CFrame.identity
		else
			-- while the town sinks or rises, the place comes with it to the height it was built for
			local down = if place.floor
				then math.max(self.sink, place.lowest or -math.huge)
				else self.sink - self.sinkTo
			at = CFrame.new(0, down - DEEP * place.late ^ 2, 0) * self.frame * scene.path:pose(s)
		end
	else
		at = AWAY
	end
	local still = at == CFrame.identity
	if still and place.still then
		return
	end
	if place.still then
		-- doors have opened and trunks have rolled meanwhile: from here they come along as they are
		for i, p in place.parts do
			place.homes[i] = p.CFrame
		end
	end
	if still ~= place.still then
		place.still = still
		if place.owner then
			place.owner:SetAttribute("Still", still)
		end
	end
	for i, home in place.homes do
		place.frames[i] = at * home
	end
	workspace:BulkMoveTo(place.parts, place.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

local function lamps(self: Road, scene: Scene, d: number, dt: number)
	-- the lamps by the road are only bright glass; three real lights hop along to the nearest of them
	self.lightClock -= dt
	if self.lightClock <= 0 then
		self.lightClock = 0.15
		local near: { { item: Item, far: number } } = {}
		for _, item in scene.lamps do
			local far = math.abs(item.s - d - 6)
			if far < 110 then
				table.insert(near, { item = item, far = far })
			end
		end
		table.sort(near, function(a: { item: Item, far: number }, b: { item: Item, far: number })
			return a.far < b.far
		end)
		local taken: { [Item]: boolean } = {}
		local maxLights = Quality.current.passingLights
		for i = 1, math.min(maxLights, #near) do
			taken[near[i].item] = true
		end
		for _, l in self.lights do
			if l.item and taken[l.item] then
				taken[l.item] = nil
			else
				l.item = nil
			end
		end
		for item in taken do
			for _, l in self.lights do
				if not l.item then
					l.item = item
					local _, color = Surface.lamp(1, item.lampColor or Color3.fromRGB(255, 186, 110))
					l.light.Color = color
					break
				end
			end
		end
	end
	for _, l in self.lights do
		local item = l.item
		if item and item.lamp then
			l.part.CFrame = self.frame * item.base * CFrame.new(item.lamp)
			local far = math.abs(item.s - d - 6)
			l.light.Brightness = Surface.lamp(scene.land.lampLight or 0.8, l.light.Color)
				* math.clamp((110 - far) / 60, 0, 1)
				* (if item.glow then item.shown else 1)
		elseif l.light.Brightness > 0 then
			l.light.Brightness = 0
		end
	end
end

-- Windows and lamps come on one after the other while it gets dark. Ten times a second is enough.
local function glows(self: Road, scene: Scene, d: number, dt: number)
	self.glowClock -= dt
	if self.glowClock > 0 then
		return
	end
	self.glowClock = 0.1
	local lit = math.max(Look.gloom, Look.late, Look.wet)
	for _, item in scene.glows do
		local g = item.glow :: Types.Glow
		if g.by then
			local k = g.by(item.s - d, self.time)
			if k ~= item.shown then
				item.shown = k
				item.part.Transparency = 1 - k
			end
			continue
		end
		local on = lit >= g.from and (g.near == nil or item.shown > 0 or item.s - d < g.near)
		local want = if on then 1 else 0
		if item.shown ~= want then
			item.shown = if want > item.shown then math.min(1, item.shown + 0.34) else math.max(0, item.shown - 0.34)
			item.part.Transparency = 1 - item.shown
		end
	end
end

function Road.step(self: Road, dt: number)
	dt = math.min(dt, 0.1)
	self.time += dt
	if self.mist and not self.scene then
		Look.apply(self.mist, 1)
		Look.sheet(self.folder)
	end
	Look.step(dt)
	self.weather:step(dt, self.speed)
	-- run on between two messages and slide towards the truth
	if self.speed ~= 0 or self.target ~= self.distance then
		self.target += self.speed * dt
		self.distance += self.speed * dt
		local gap = self.target - self.distance
		self.distance = if math.abs(gap) < 0.01 then self.target else self.distance + gap * (1 - math.exp(-dt * 5))
		self.moved = true
	end
	if self.sinkT < 1 then
		self.sinkT = math.min(1, self.sinkT + dt / self.sinkFor)
		self.sink = self.sinkFrom + (self.sinkTo - self.sinkFrom) * (self.sinkT ^ 2 * (3 - 2 * self.sinkT))
		self.moved = true
	end
	local waiting = self.waiting
	local gate = self.gate
	-- the bus is on its way into a landscape that is not carved yet
	Pace.hurry = waiting ~= nil and not self.lands[waiting.kind]
	if waiting and gate and self.distance > gate.swap and not (self.lands[waiting.kind] and gate.made) then
		gate:wait(self.distance)
	end
	if
		waiting
		and (self.hidden or self.distance >= (if gate then gate.swap else Road.MIST))
		and self.lands[waiting.kind]
	then
		self.waiting = nil
		self.hidden = false
		local fork = self.forkWaits
		self:setFork(false)
		local place = self.place
		if place and place.path then
			self:leave()
		end
		for _, x in self.dropped do
			if x.gone then
				x.gone()
			end
		end
		self.dropped = {}
		self.zones = if self.nextZone then { self.nextZone } else {}
		self.nextZone = nil
		if gate then
			gate.swapped = true
			for _, q in gate:zones(0) do
				table.insert(self.zones, q)
			end
			Look.cross(0.75)
		end
		open(self, waiting.kind, waiting.seed, waiting.length, waiting.halts)
		local new = self.scene
		if gate and new then
			-- no bends before the bus is out of it
			new.path.pieces[1].calm = gate.last
			new.path:lay()
		end
		if place and not place.path and new then
			place.path = new.path
		end
		if fork then
			self:setFork(true)
		end
		waiting = nil
	end
	local scene = self.scene
	if not scene then
		return
	end
	-- the server may stop the bus exactly at the end: then nothing may be a hair off
	local d = self.from + self.distance
	local rest = math.clamp(math.abs(self.length - self.distance) / 40, 0, 1) * math.clamp(self.distance / 40, 0, 1)

	-- the bends of a leg that has just been announced come out of the straight road, slowly
	if self.grow < 1 then
		self.grow = math.min(1, self.grow + dt / 2.6)
		local piece = scene.path.pieces[scene.piece]
		piece.k = self.grow * self.grow * (3 - 2 * self.grow)
		scene.path:lay()
		pose(self, scene, piece.from)
		self.moved = true
	end
	if self.press < 1 then
		self.press = math.min(1, self.press + dt / 2.6)
		local piece = scene.path.pieces[scene.piece]
		piece.soft = self.press * self.press * (3 - 2 * self.press)
		scene.path:lay()
		pose(self, scene, piece.from)
		self.moved = true
	end

	-- mist: closes before the change, opens after it
	local veil = 0
	if gate then
		veil = gate:veil(self.distance)
	elseif waiting then
		veil = math.clamp((self.distance - 18) / 62, 0, 1)
	elseif self.veil > 0 then
		veil = math.clamp(1 - (self.distance - Road.MIST - 25) / 185, 0, 1)
	end
	if math.abs(veil - self.veil) > 0.004 or (veil == 0 and self.veil ~= 0) then
		self.veil = veil
		Look.veil(scene.light, veil)
	end
	Look.sheet(self.folder)

	-- the bus in its lane: we cannot move the bus, so the world leans the other way
	local before = self.sway
	self.sway += (self.swayWant * rest - self.sway) * (1 - math.exp(-dt * 7))
	self.swaySpeed += ((self.sway - before) / math.max(dt, 1e-3) - self.swaySpeed) * (1 - math.exp(-dt * 8))
	local bend = if waiting then 0 else scene.path:curve(d) * rest * math.clamp(self.speed / 46, 0, 1.3)
	self.pull += (bend * 0.8 + self.swaySpeed * 0.5 - self.pull) * (1 - math.exp(-dt * 4))
	local off = math.clamp((math.abs(self.sway) - 0.94) / 0.2, 0, 1) * math.clamp(self.speed / 30, 0, 1)
	self.jolt = math.max(0, self.jolt - dt * 2.4)
	local rough = 0.035 * math.clamp(self.speed / 50, 0, 1) + off * 0.3 + self.jolt * 0.5
	local shake = self.speed > 0.1 or self.jolt > 0
	if shake or math.abs(self.sway - before) > 1e-4 then
		self.moved = true
	end
	if self.moved then
		local n1, n2, n3 = 0, 0, 0
		if shake then
			n1 = math.noise(d * 0.11, 0.5, 3) * rough * 2
			n2 = math.noise(d * 0.06, 7.5, 1) * rough * 0.03
			n3 = math.noise(d * 0.08, 3.5, 9) * rough * 0.05
		end
		local lean = CFrame.new(-self.sway * Road.LANE, n1 * rest, 0)
			* CFrame.Angles(n2 * rest, self.swaySpeed * 0.035, (n3 - self.pull * 0.022) * rest)
		if self.gateX ~= 0 then
			-- At d = gateS the road meets the chosen gate (gateX). As the bus leaves it steers along the floor tracks into that gate
			-- (0 -> 28 studs), so the hall moves to -gateX and the bus passes straight through the open 28-stud doorway onto the road.
			local into = math.clamp((d - self.gateS) / 28, 0, 1)
			into = into * into * (3 - 2 * into)
			lean = CFrame.new(self.gateX * (1 - into), 0, 0) * lean
		end
		self.frame = lean * scene.path:pose(d):Inverse()
	end

	if self.moved then
		local all = stream(self, scene, d, if self.veil > 0.6 then 6 else 2)
		-- looked through every few studs, not every frame: what is left behind is out of sight long before
		if scene.items[1] and math.abs(d - self.swept) > 5 then
			self.swept = d
			drop(self, scene, function(item)
				return item.s > d - item.behind - 30
			end)
		end
		self.moved = not all
	end

	-- everything moves at once
	local frame, time = CFrame.new(0, self.sink, 0) * self.frame, self.time
	local items, frames = scene.items, scene.frames
	for i, item in items do
		if item.move then
			frames[i] = frame * item.base * item.move(item.s - d, time) * item.offset
		else
			frames[i] = frame * item.map
		end
	end
	if #items > 0 then
		workspace:BulkMoveTo(scene.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if scene.statics then
		scene.statics.step(frame, d, dt, time, frame * scene.path:axis(d))
	end
	lamps(self, scene, d, dt)
	local each = scene.land.each
	if each then
		each(self, scene, d, dt)
	end
	local roof = false
	for _, q in self.zones do
		roof = roof or math.abs(q.s - d) < 66
	end
	if gate then
		roof = roof or gate:roof(self.distance)
		if not gate:step(frame * scene.path:pose(self.from + gate.at), self.distance, self.folder) then
			self.gate = nil
		end
	end
	self.weather:cover(roof or Look.wet > 0.3)

	-- the place of the next (or last) stop, and everything else that comes along
	local place = self.place
	if place then
		self:ride(place, place.path == scene.path, d, dt)
	end
	for i = #self.carried, 1, -1 do
		local q = self.carried[i]
		self:ride(q, true, d, dt)
		if d - q.s > (q.stay or 420) then
			table.remove(self.carried, i)
		end
	end
	if self.forkModel then
		self.forkModel:PivotTo(frame * scene.path:pose(self.forkAt))
	end
	for i = #self.dropped, 1, -1 do
		local x = self.dropped[i]
		x.model:PivotTo(frame * x.at)
		if d - x.s > 700 then
			table.remove(self.dropped, i)
			if x.gone then
				x.gone()
			end
		end
	end

	glows(self, scene, d, dt)

	-- the painted sky of the storm takes over when hardly any of the evening is left
	local black = self.skies[self.kind .. "*"] ~= nil and Look.gloom > (if self.black then 0.55 else 0.68)
	local sunk = Look.wet > 0.2 and self.deepSky ~= nil
	if black ~= self.black or sunk ~= self.sunk then
		self.black, self.sunk = black, sunk
		Heaven.hang(if sunk then self.deepSky :: Sky else self.skies[if black then self.kind .. "*" else scene.sky])
		self.yaw = 999
	end

	-- moon and stars turn with the bends
	local look = frame.LookVector
	local yaw = math.deg(math.atan2(-look.X, -look.Z))
	if math.abs(yaw - self.yaw) > 0.08 then
		self.yaw = yaw
		local sky = self.skies[if self.black then self.kind .. "*" else scene.sky]
		Look.turn(yaw)
		if sky then
			sky.SkyboxOrientation = Vector3.new(0, yaw, 0)
		end
		local moon = scene.land.moon
		local dir = CFrame.Angles(0, math.rad(yaw), 0) * moon.dir.Unit
		if self.moon then
			self.moon.CFrame = CFrame.new(dir * 1500 + Vector3.new(0, 5, 0))
		end
		if self.wetMoon and moon.water then
			self.wetMoon.CFrame = CFrame.new(Vector3.new(dir.X, -dir.Y, dir.Z) * 1500 + Vector3.new(0, 5, 0))
		end
	end

	-- the one big quiet thing
	local moment = scene.land.moment
	local big = self.big[self.kind]
	if moment and big and not waiting and scene.piece % 3 == 1 and self.length > moment.before + moment.after then
		local s = self.from + self.length * moment.at
		local p = (d - (s - moment.before)) / (moment.before + moment.after)
		if p > 0 and p < 1 then
			if not self.moment then
				big.model.Parent = self.folder
			end
			self.moment = p
			local at = if moment.axis then scene.path:axis(s) else scene.path:pose(s)
			moment.step(big, p, frame * at, time, dt, d - s)
		elseif self.moment then
			self.moment = nil
			big.model.Parent = nil
		end
	end
end

function Road.destroy(self: Road)
	Pace.hurry = false
	self.folder:Destroy()
end

return Road
