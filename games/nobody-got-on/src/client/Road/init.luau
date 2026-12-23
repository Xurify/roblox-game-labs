--!strict
--!native
--[[ Road: the bus stands still and the world moves past it. Everything here is worked out from a seed and a distance, so
every player sees the same road without a single message about it. Client only, it decides nothing.

  local road = Road.new(parent)
  road:load({ "SEA", "TOWN" })          carves landscapes. Yields 1 to 3 s each, do it behind the title. A landscape that was
                                        not loaded is carved when setLeg asks for it (you may then see it a moment late)
  road:setLeg(kind, seed, length)       "SEA", "PAPER", "WIRES", "TOWN". The old landscape stays until the mist has closed,
                                        90 studs down the road, then the new one is there. Distance starts at 0 again
  road:setTravel(distance, speed)       where the server says we are; call it as rarely as you like, it runs on by itself
  road:setSway(x)                       place in the lane, -1 left to 1 right. Beyond 0.75 the wheels are on the verge
  road:bump(k)                          one jolt, 0 to 1
  road:arrive(place)                    Model or Folder, built where it stands when the bus is there (BusPlan.STEP_OUT). It
                                        stands at the end of the leg and glides in. Call it any time before the end; only
                                        anchored parts travel, so bring living things in after the bus has stopped
  road:leave()                          forgets the place at once (else it stays until the mist)
  road:setFork(on)                      the leg ends at a fork with two signs, not at a stop
  road:take(side)                       "L" = Next stop, "R" = Depot: the way goes on along that branch
  road:drop(model, gone)                somebody was put off: the model stands on the road and gets smaller; gone() after that
  road:step(dt)                         once per frame
  road.depot()                          the warm hall at the end of the line, as a place for arrive (Model, built once)
Read: road.pull (sideways pull for Bus.lean), road.distance, road.moment (0..1 while the big quiet thing is there, or nil),
road.kind, road.frame, road.count. Path.bend(seed, length, s) gives the bends to the rules. ]]
local Path = require(script.Path)
local Look = require(script.Look)
local Heaven = require(script.Heaven)
local Mesh = require(script.Kit.Mesh)
local Weather = require(script.Weather)
local Types = require(script.Types)

local Road = {}
Road.__index = Road
Road.LANE = 4 -- studs from the middle of the road at sway 1
Road.MIST = 90 -- studs after which the landscapes change places
local AWAY = CFrame.new(0, 9000, 0)
local LANDS = { "SEA", "PAPER", "WIRES", "TOWN" }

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
	length: number,
	fork: boolean,
	lamps: { Item },
	statics: any,
}
type Place = {
	parts: { BasePart },
	homes: { CFrame },
	frames: { CFrame },
	path: Path.Path,
	s: number,
	late: number,
	still: boolean,
}
type Dropped = { model: Model, at: CFrame, path: Path.Path, s: number, gone: (() -> ())? }

export type Road = typeof(setmetatable(
	{} :: {
		folder: Folder,
		kind: string,
		lands: { [string]: Land },
		skies: { [string]: Sky },
		pools: { [MeshPart]: { BasePart } },
		scene: Scene?,
		waiting: { kind: string, seed: number, length: number }?,
		past: number, -- how far the old scene goes on beyond its own end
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
		place: Place?,
		dropped: { Dropped },
		moon: Part?,
		wetMoon: Part?,
		lights: { { part: Part, light: PointLight, item: Item? } },
		lightClock: number,
		weather: Weather.Weather,
		moment: number?,
		big: { [string]: any },
		yaw: number,
		count: number,
		loading: { [string]: boolean },
		forkModel: Model?,
		side: number,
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
		l.Shadows = i == 1
		l.Parent = p
		lights[i] = { part = p, light = l }
	end
	return setmetatable({
		folder = folder,
		kind = "",
		lands = {},
		skies = {},
		pools = {},
		scene = nil,
		waiting = nil,
		past = 0,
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
		place = nil,
		dropped = {},
		moon = nil,
		wetMoon = nil,
		lights = lights,
		lightClock = 0,
		weather = Weather.new(folder),
		moment = nil,
		big = {},
		yaw = 999,
		count = 0,
		loading = {},
		forkModel = nil,
		side = 0,
	}, Road)
end

-- Every carved thing of a landscape and its painted sky.
function Road.load(self: Road, kinds: { string }?)
	for _, kind in kinds or LANDS do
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
		local ok, err = pcall(function()
			local module = script:FindFirstChild(string.sub(kind, 1, 1) .. string.lower(string.sub(kind, 2)))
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
	return p :: BasePart
end

local function giveBack(self: Road, item: Item)
	local p = item.part
	p.CFrame = AWAY
	table.insert(self.pools[item.template], p)
end

local function put(
	self: Road,
	scene: Scene,
	template: MeshPart?,
	s: number,
	at: CFrame,
	scale: number?,
	tint: Color3?,
	o: Types.Options?
): Item?
	if not template then
		return nil
	end
	local x = at.X
	local opt: Types.Options = o or {}
	-- the stop has its own ground and houses to the right of the road
	local wide = opt.wide or 0
	if not opt.ground and x + wide > 9 then
		local z = s - at.Z
		if math.abs(z) < 92 + wide or math.abs(z - scene.length) < 92 + wide then
			if x - wide < 150 then
				return nil
			end
		end
	end
	if scene.fork and not opt.ground then
		local z = s - at.Z
		if z > scene.length + 8 and z < scene.length + 320 and math.abs(x) < 170 + wide then
			return nil
		end
	end
	local k = scale or 1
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
	local item: Item = {
		part = part,
		template = template,
		base = base,
		map = base * offset,
		offset = offset,
		s = s,
		move = opt.move,
		lamp = opt.lamp,
		lampColor = opt.lampColor,
	}
	local i = #scene.items + 1
	scene.items[i] = item
	scene.parts[i] = part
	scene.frames[i] = AWAY
	if item.lamp then
		table.insert(scene.lamps, item)
	end
	self.moved = true
	return item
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
			items[i], parts[i], frames[i] = items[n], parts[n], frames[n]
			items[n], parts[n], frames[n] = nil, nil, nil
			n -= 1
		end
	end
end

local function close(self: Road, scene: Scene)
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
local function stream(self: Road, scene: Scene, d: number, most: number): boolean
	local left = most
	local done = true
	for index, layer in scene.land.layers do
		local first, last = math.ceil((d - layer.behind) / layer.every), math.floor((d + layer.ahead) / layer.every)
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
				rng = rng,
				length = scene.length,
				put = function(template, at, scale, tint, o)
					return put(self, scene, template, s, at, scale, tint, o)
				end,
				pose = function(at: number)
					return scene.path:pose(at)
				end,
				fork = scene.fork,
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

local function open(self: Road, kind: string, seed: number, length: number)
	if self.scene then
		close(self, self.scene)
	end
	self:load({ kind })
	local land = self.lands[kind]
	if not land then
		return
	end
	local scene: Scene = {
		land = land,
		path = Path.new(seed, length),
		items = {},
		parts = {},
		frames = {},
		from = table.create(#land.layers, 0),
		to = table.create(#land.layers, -1),
		seed = seed,
		length = length,
		fork = false,
		lamps = {},
		statics = nil,
	}
	self.scene = scene
	self.kind = kind
	self.past = 0
	if land.statics then
		local statics = land.statics(self.folder)
		statics.folder.Parent = self.folder
		scene.statics = statics
	end
	local sky = self.skies[kind]
	if sky then
		Heaven.hang(sky)
		self.yaw = 999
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
	Look.apply(land.light, self.veil)
	self.weather:set(land.weather)
	if land.moment and not self.big[kind] then
		self.big[kind] = land.moment.build()
	end
	self.moved = true
end

-- ---------------------------------------------------------------- what the game says
function Road.setLeg(self: Road, kind: string, seed: number, length: number)
	if not self.scene then
		self.distance, self.target = 0, 0
		open(self, kind, seed, length)
		local scene = self.scene
		if scene then
			while not stream(self, scene, 0, 24) do
				task.wait()
			end
		end
	else
		-- the old landscape goes on beyond its end until the mist has closed
		self.past += self.scene.length
		if self.waiting then
			self.past = self.scene.length
		end
		self.waiting = { kind = kind, seed = seed, length = length }
		self.distance, self.target = 0, 0
		task.spawn(function()
			self:load({ kind })
		end)
	end
	self.moment = nil
end

function Road.setTravel(self: Road, distance: number, speed: number)
	self.target = distance
	self.speed = speed
	if math.abs(self.target - self.distance) > 60 then
		self.distance = distance
	end
end
function Road.setSway(self: Road, x: number)
	self.swayWant = math.clamp(x, -1.6, 1.6)
end
function Road.bump(self: Road, k: number)
	self.jolt = math.max(self.jolt, k)
end

function Road.arrive(self: Road, place: Instance)
	local scene = self.scene
	if not scene then
		return
	end
	self:leave()
	local parts: { BasePart }, homes: { CFrame } = {}, {}
	for _, d in place:GetDescendants() do
		if d:IsA("BasePart") and d.Anchored then
			table.insert(parts, d)
			table.insert(homes, d.CFrame)
		end
	end
	local path, s = scene.path, scene.length
	if self.waiting then
		-- the leg has been announced but the mist is not there yet: the place belongs to the new line
		path = Path.new(self.waiting.seed, self.waiting.length)
		s = self.waiting.length
	end
	local left = s - self.distance
	self.place = {
		parts = parts,
		homes = homes,
		frames = table.create(#parts, AWAY),
		path = path,
		s = s,
		-- called too late: it comes from further away and catches up
		late = if left > 1 and left < 380 then 380 - left else 0,
		still = false,
	}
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

function Road.setFork(self: Road, on: boolean)
	local scene = self.scene
	if not scene then
		return
	end
	scene.fork = on
	if on then
		local model = (require(script:FindFirstChild("Fork") :: any) :: any).build(scene.land, scene.path, scene.length)
		model.Parent = self.folder
		self.forkModel = model
		drop(self, scene, function(item)
			return item.s < scene.length + 4
		end)
		for i, layer in scene.land.layers do
			scene.to[i] = math.min(scene.to[i], math.floor((scene.length + 4) / layer.every))
		end
	elseif self.forkModel then
		self.forkModel:Destroy()
		self.forkModel = nil
	end
	self.moved = true
end

function Road.take(self: Road, side: string)
	local scene = self.scene
	if not scene then
		return
	end
	scene.path.fork = if side == "L" then -1 else 1
	scene.path:lay()
	drop(self, scene, function(item)
		return item.s < scene.length + 4
	end)
	for i, layer in scene.land.layers do
		scene.to[i] = math.min(scene.to[i], math.floor((scene.length + 4) / layer.every))
	end
	self.moved = true
end

function Road.drop(self: Road, model: Model, gone: (() -> ())?)
	local scene = self.scene
	if scene then
		local s = self.distance + self.past
		table.insert(
			self.dropped,
			{ model = model, at = self.frame:Inverse() * model:GetPivot(), path = scene.path, s = s, gone = gone }
		)
	end
end

function Road.depot(): Model
	return (require(script:FindFirstChild("Depot") :: any) :: any).build()
end

-- ---------------------------------------------------------------- every frame
local function lamps(self: Road, scene: Scene, d: number, dt: number)
	-- the lamps by the road are only bright glass; three real lights hop along to the nearest of them
	self.lightClock -= dt
	if self.lightClock <= 0 then
		self.lightClock = 0.15
		local near: { { item: Item, far: number } } = {}
		for _, item in scene.lamps do
			local far = math.abs(item.s - item.base.X * 0 - d - 6)
			if far < 110 then
				table.insert(near, { item = item, far = far })
			end
		end
		table.sort(near, function(a: { item: Item, far: number }, b: { item: Item, far: number })
			return a.far < b.far
		end)
		local taken: { [Item]: boolean } = {}
		for i = 1, math.min(3, #near) do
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
					l.light.Color = item.lampColor or Color3.fromRGB(255, 186, 110)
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
			l.light.Brightness = 2.4 * math.clamp((110 - far) / 60, 0, 1)
		elseif l.light.Brightness > 0 then
			l.light.Brightness = 0
		end
	end
end

function Road.step(self: Road, dt: number)
	dt = math.min(dt, 0.1)
	self.time += dt
	self.weather:step(dt, self.speed)
	-- run on between two messages and slide towards the truth
	if self.speed ~= 0 or self.target ~= self.distance then
		self.target += self.speed * dt
		self.distance += self.speed * dt
		local gap = self.target - self.distance
		self.distance = if math.abs(gap) < 0.01 then self.target else self.distance + gap * (1 - math.exp(-dt * 5))
		self.moved = true
	end
	local waiting = self.waiting
	if waiting and self.distance >= Road.MIST and self.lands[waiting.kind] then
		self.waiting = nil
		self:setFork(false)
		if self.place and self.place.path == (self.scene :: Scene).path then
			self:leave()
		end
		for _, x in self.dropped do
			if x.gone then
				x.gone()
			end
		end
		self.dropped = {}
		open(self, waiting.kind, waiting.seed, waiting.length)
		waiting = nil
	end
	local scene = self.scene
	if not scene then
		return
	end
	-- the server may stop the bus exactly at the end: then nothing may be a hair off
	local d = self.distance + self.past
	local rest = math.clamp(math.abs(scene.length - d) / 40, 0, 1) * math.clamp(d / 40, 0, 1)
	if waiting then
		rest = math.clamp(self.distance / 40, 0, 1)
	end

	-- mist: closes before the change, opens after it
	local veil = 0
	if waiting then
		veil = math.clamp((self.distance - 18) / 62, 0, 1)
	elseif d < 330 and self.veil > 0 then
		veil = math.clamp(1 - (d - Road.MIST - 25) / 190, 0, 1)
	end
	if math.abs(veil - self.veil) > 0.004 or (veil == 0 and self.veil ~= 0) then
		self.veil = veil
		Look.veil(scene.land.light, veil)
	end

	-- the bus in its lane: we cannot move the bus, so the world leans the other way
	local before = self.sway
	self.sway += (self.swayWant * rest - self.sway) * (1 - math.exp(-dt * 7))
	self.swaySpeed += ((self.sway - before) / math.max(dt, 1e-3) - self.swaySpeed) * (1 - math.exp(-dt * 8))
	local bend = Path.bend(scene.path.seed, scene.length, d) * math.clamp(self.speed / 55, 0, 1.3)
	self.pull += (bend * 0.8 + self.swaySpeed * 0.5 - self.pull) * (1 - math.exp(-dt * 4))
	local off = math.clamp((math.abs(self.sway) - 0.72) / 0.3, 0, 1) * math.clamp(self.speed / 30, 0, 1)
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
		self.frame = lean * scene.path:pose(d):Inverse()
	end

	if self.moved then
		local all = stream(self, scene, d, if self.veil > 0.6 then 6 else 2)
		if scene.items[1] then
			local edge = d
			for _, layer in scene.land.layers do
				edge = math.min(edge, d - layer.behind)
			end
			drop(self, scene, function(item)
				return item.s > d - (item.template:GetAttribute("Behind") :: number? or 160) - 30
			end)
		end
		self.moved = not all
	end

	-- everything moves at once
	local frame, time = self.frame, self.time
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
		scene.statics.step(frame, d, dt, time)
	end
	lamps(self, scene, d, dt)

	-- the place of the next (or last) stop
	local place = self.place
	if place then
		local s = place.s
		local at
		if place.path == scene.path then
			place.late = if place.late > 0.5 then place.late * math.exp(-dt * 1.5) else 0
			if math.abs(s - d) < 0.02 and place.late == 0 and self.speed == 0 then
				at = CFrame.identity
			else
				at = frame * place.path:pose(s + place.late)
			end
		else
			at = AWAY
		end
		if at ~= CFrame.identity or not place.still then
			place.still = at == CFrame.identity
			for i, home in place.homes do
				place.frames[i] = at * home
			end
			workspace:BulkMoveTo(place.parts, place.frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
	if self.forkModel then
		self.forkModel:PivotTo(frame * scene.path:pose(scene.length))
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

	-- moon and stars turn with the bends
	local look = frame.LookVector
	local yaw = math.deg(math.atan2(-look.X, -look.Z))
	if math.abs(yaw - self.yaw) > 0.08 then
		self.yaw = yaw
		local sky = self.skies[self.kind]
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
	if moment and big and not waiting then
		local s = scene.length * moment.at
		local p = (d - (s - moment.before)) / (moment.before + moment.after)
		if p > 0 and p < 1 then
			if not self.moment then
				big.model.Parent = self.folder
			end
			self.moment = p
			moment.step(big, p, frame * scene.path:pose(s), time, dt, d - s)
		elseif self.moment then
			self.moment = nil
			big.model.Parent = nil
		end
	end
end

function Road.destroy(self: Road)
	self.folder:Destroy()
end

-- the carving waits its turn, so that nothing stutters while somebody plays
local clock = os.clock()
Road.slice = 0.004
Mesh.pace = function()
	if os.clock() - clock > Road.slice then
		task.wait()
		clock = os.clock()
	end
end

return Road
