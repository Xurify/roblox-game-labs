--!nocheck
--[[ The real figures without Studio: README.md beside this file. Runs Folk itself (poses, springs, faces) under Lune with
stand-ins for the Roblox services, and writes every mesh once and every part with its place.
  lune run scripts/kids/draw <src> <scenes.json> <out.js> ]]
local fs, process, luau, R, serde, task =
	require("@lune/fs"),
	require("@lune/process"),
	require("@lune/luau"),
	require("@lune/roblox"),
	require("@lune/serde"),
	require("@lune/task")
local SRC, SCENES, OUT = process.args[1], process.args[2], process.args[3]

-- ---------------------------------------------------------------- stand-ins
local node
local meta = {}
meta.__index = function(t, k)
	if k == "Parent" then
		return node(string.match(t.path, "^(.*)/[^/]+$"))
	elseif k == "Name" then
		return string.match(t.path, "[^/]+$")
	elseif k == "WaitForChild" or k == "FindFirstChild" then
		return function(_, n)
			return node(t.path .. "/" .. n)
		end
	elseif k == "IsA" then
		return function(_, c)
			return c == "ModuleScript"
		end
	elseif k == "GetChildren" then
		return function()
			local out = {}
			for _, f in fs.readDir(t.path) do
				local n = string.match(f, "^(.*)%.luau$")
				if n then
					table.insert(out, node(t.path .. "/" .. n))
				end
			end
			return out
		end
	end
	return node(t.path .. "/" .. k)
end
function node(p)
	return setmetatable({ path = p }, meta)
end
local any
any = setmetatable({}, {
	__index = function()
		return any
	end,
	__call = function()
		return any
	end,
})
local function obj(class)
	local at = {}
	local P = { ClassName = class, Name = class, Transparency = 0, Color = R.Color3.new(1, 1, 1), kids = {} }
	function P:SetAttribute(k, v)
		at[k] = v
	end
	function P:GetAttribute(k)
		return at[k]
	end
	function P:IsA(c)
		return c == class or c == "BasePart" and (class == "Part" or class == "MeshPart" or class == "WedgePart")
	end
	function P:Destroy()
		self.Parent = nil
		self.gone = true
	end
	function P:FindFirstChildOfClass() end
	function P:FindFirstChildWhichIsA() end
	function P:FindFirstAncestorWhichIsA() end
	function P:FindFirstChild() end
	function P:GetChildren()
		return self.kids
	end
	function P:GetDescendants()
		return self.kids
	end
	function P:GetPivot()
		return self.WorldPivot or R.CFrame.new()
	end
	function P:PivotTo(c)
		self.WorldPivot = c
	end
	function P:Emit() end
	function P:Clone()
		local q = obj(class)
		for k, v in self do
			if type(v) ~= "function" and k ~= "up" and k ~= "kids" then
				q[k] = v
			end
		end
		for k, v in at do
			q:SetAttribute(k, v)
		end
		return q
	end
	return setmetatable(P, {
		__index = function(t, k)
			if k == "Parent" then
				return rawget(t, "up")
			end
			return if k == "Position" and rawget(t, "CFrame") then t.CFrame.Position else nil
		end,
		__newindex = function(t, k, v)
			if k == "Parent" then
				local was = rawget(t, "up")
				if type(was) == "table" and rawget(was, "kids") then
					local i = table.find(was.kids, t)
					if i then
						table.remove(was.kids, i)
					end
				end
				rawset(t, "up", v)
				if type(v) == "table" and rawget(v, "kids") then
					table.insert(v.kids, t)
				end
			elseif k == "Position" then
				rawset(t, "CFrame", R.CFrame.new(v) * (rawget(t, "CFrame") or R.CFrame.new()).Rotation)
			else
				rawset(t, k, v)
			end
		end,
	})
end
local Surfaces = luau.load(fs.readFile(SRC .. "/shared/Sim/Surfaces.luau"), { debugName = "Surfaces" })()
local drawn = {}
local function built(b, o)
	if #b.f == 0 then
		return nil
	end
	local lo, hi = R.Vector3.one * math.huge, R.Vector3.one * -math.huge
	for _, v in b.p do
		lo, hi = lo:Min(v), hi:Max(v)
	end
	local P = obj("MeshPart")
	P.geo =
		{ p = b.p, c = b.c, f = b.f, u = b.u, mid = (lo + hi) / 2, full = hi - lo, smooth = o.smooth, uv = o.uv or 4 }
	P.Size, P.CFrame, P.Name = hi - lo, R.CFrame.new(), o.name or "Mesh"
	P.shiny = o.of == "sweet" or (o.reflectance or 0) > 0 or o.material == R.Enum.Material.Glass
	P.neon = o.material == R.Enum.Material.Neon or o.of == "glow"
	P.Color = o.color or P.Color
	local ink = process.args[4] ~= "woven" and Surfaces.DRAWINGS[o.of]
	if ink then
		drawn[o.of] = drawn[o.of]
			or {
				w = 256,
				h = 256,
				fn = function(x, y)
					local k = ink((x + 0.5) / 256, (y + 0.5) / 256)
					local c = Surfaces.INK
					return 1 + (c[1] / 255 - 1) * k, 1 + (c[2] / 255 - 1) * k, 1 + (c[3] / 255 - 1) * k
				end,
			}
		P.TextureContent = drawn[o.of]
	end
	P:SetAttribute("Offset", P.geo.mid)
	return P
end

local camera = { CFrame = R.CFrame.lookAt(R.Vector3.new(0, 3, -9), R.Vector3.new(0, 2, 0)) }
local game_ = {
	GetService = function(_, n)
		return if n == "ReplicatedStorage"
			then {
				WaitForChild = function()
					return node(SRC .. "/shared")
				end,
				Shared = node(SRC .. "/shared"),
			}
			else any
	end,
}
local cache, load_ = {}, nil
local function req(n)
	local p = n.path
	if cache[p] ~= nil then
		return cache[p]
	end
	local r
	if string.find(p, "Kit/Pace$") then
		r = { rest = function() end }
	elseif string.find(p, "Sfx$") or string.find(p, "SoundKit$") or string.find(p, "Folk/Puff$") then
		r = any
	else
		r = load_(p)
	end
	if string.find(p, "client/Kit/Mesh$") then
		r.build = built
	elseif string.find(p, "Folk/Kit/Paint$") then
		r.image = function(w, h, fn)
			return { w = w, h = h, fn = fn }
		end
	elseif string.find(p, "Folk/Shape$") then
		-- a knit only where the game draws one: process.args[4] = "woven" shows the old look
		r.cloth = function(what)
			return if process.args[4] == "woven" then what else nil
		end
	elseif string.find(p, "Folk/Carve$") then
		r.dress = function() end
	end
	cache[p] = r
	return r
end
local function rng(seed)
	local s = math.floor(math.abs(seed or 1)) % 2147483646 + 1
	local r = {}
	function r:NextNumber(a, b)
		s = s * 16807 % 2147483647
		local k = s / 2147483647
		return if a then a + (b - a) * k else k
	end
	function r:NextInteger(a, b)
		return math.floor(self:NextNumber(a, b + 0.999))
	end
	return r
end
function load_(p)
	local file = if fs.isFile(p .. ".luau") then p .. ".luau" else p .. "/init.luau"
	local env = {
		script = node(p),
		-- the Sim modules ask for each other by "./Name"
		require = function(n)
			if type(n) == "string" then
				local dir = string.match(p, "^(.*)/[^/]+$")
				local up, name = string.match(n, "^(%.+)/(.+)$")
				return req(node((if up == ".." then string.match(dir, "^(.*)/[^/]+$") else dir) .. "/" .. name))
			end
			return req(n)
		end,
		game = game_,
		workspace = {
			CurrentCamera = camera,
			BulkMoveTo = function(_, parts, frames)
				for i, q in parts do
					q.CFrame = frames[i]
				end
			end,
			GetServerTimeNow = function()
				return 0
			end,
		},
		CFrame = setmetatable({
			lookAlong = function(at, d, u)
				return R.CFrame.lookAt(at, at + d, u or R.Vector3.yAxis)
			end,
		}, { __index = R.CFrame }),
		Instance = {
			new = function(c, up)
				local o = obj(c)
				o.Parent = up
				return o
			end,
		},
		Random = { new = rng },
		Content = any,
		-- here a Vector3 is no vector, so the few functions the arms use are done by hand
		vector = {
			create = R.Vector3.new,
			magnitude = function(v)
				return v.Magnitude
			end,
			dot = function(a, b)
				return a:Dot(b)
			end,
			cross = function(a, b)
				return a:Cross(b)
			end,
			normalize = function(v)
				return v.Unit
			end,
		},
		warn = print,
		task = task,
		tick = os.clock,
	}
	for _, k in
		{
			"Vector3",
			"Vector2",
			"Color3",
			"Enum",
			"UDim2",
			"UDim",
			"Rect",
			"NumberRange",
			"NumberSequence",
			"NumberSequenceKeypoint",
			"ColorSequence",
			"ColorSequenceKeypoint",
			"Font",
		}
	do
		env[k] = R[k]
	end
	return luau.load(fs.readFile(file), { debugName = p, environment = env })()
end

-- ---------------------------------------------------------------- the figures
local Folk = req(node(SRC .. "/client/Folk"))
local Town = req(node(SRC .. "/shared/Town"))
local Goods = req(node(SRC .. "/client/Folk/Goods"))
local BusPlan = req(node(SRC .. "/shared/BusPlan"))
local Fit = req(node(SRC .. "/client/Folk/Fit"))
local cf, v3 = R.CFrame.new, R.Vector3.new
Folk.hear = function() end
Goods.load()

local meshes, ids, pictures = {}, {}, {}
local function round(x: number, k: number): number
	return math.round(x * k) / k
end
local function meshOf(g): number
	if ids[g] then
		return ids[g]
	end
	local p, c, u, own = {}, {}, {}, false
	for i, q in g.p do
		for _, x in { q.X, q.Y, q.Z } do
			table.insert(p, round(x, 1e4))
		end
		local col = g.c[i]
		for _, x in { col.R, col.G, col.B } do
			table.insert(c, math.clamp(math.round(x * 255), 0, 255))
		end
		local s = g.u and g.u[i]
		own = own or s ~= nil
		table.insert(u, if s then round(s.X, 1e4) else -99)
		table.insert(u, if s then round(s.Y, 1e4) else 0)
	end
	local e = { p = p, c = c, f = g.f, smooth = g.smooth or 35, uv = g.uv }
	e.u = if own then u else nil
	table.insert(meshes, e)
	ids[g] = #meshes
	return #meshes
end
local function pictureOf(t): any
	if type(t) == "string" then
		return t
	elseif type(t) ~= "table" or not rawget(t, "fn") then
		return nil
	end
	for i, q in pictures do
		if q.fn == t.fn then
			return i
		end
	end
	local px = {}
	for y = 0, t.h - 1 do
		for x = 0, t.w - 1 do
			local r, g, b = t.fn(x, y)
			for _, k in { r, g, b } do
				table.insert(px, math.clamp(math.round(k * 255), 0, 255))
			end
		end
	end
	table.insert(pictures, { w = t.w, h = t.h, px = px, fn = t.fn })
	return #pictures
end
local function write(list, part)
	if not part.CFrame or (part.Transparency or 0) >= 1 then
		return
	end
	local e = {
		name = part.Name,
		at = { part.CFrame:GetComponents() },
		col = { part.Color.R, part.Color.G, part.Color.B },
		t = part.Transparency,
		shiny = part.shiny,
		neon = part.neon,
		pic = pictureOf(part.TextureContent),
	}
	if part.geo then
		local k = part.Size / part.geo.full
		e.mesh = meshOf(part.geo)
		e.mid = { part.geo.mid.X, part.geo.mid.Y, part.geo.mid.Z }
		e.k = { k.X, k.Y, k.Z }
	elseif part.Size then
		e.box = { part.Size.X, part.Size.Y, part.Size.Z }
		e.round = part.Shape == R.Enum.PartType.Ball
	else
		return
	end
	table.insert(list, e)
end

local function lookOf(kid: string): number
	return tonumber(string.sub(kid, 5)) * 7 + 3
end
local out = {}
local DO = {}
function DO.sit(f, q)
	f:sit(cf(q.x or 0, BusPlan.SEAT_Y, q.z or 0) * R.CFrame.Angles(0, math.rad(q.turn or 0), 0), true)
end
function DO.asleep(f, q)
	DO.sit(f, q)
	f:asleep(true)
end
function DO.belt(f, q)
	f.belts = true
	DO.sit(f, q)
end
function DO.wave(f)
	f:wave(9)
end
function DO.card(f)
	local m = obj("Model")
	local p = obj("Part")
	p.Size, p.CFrame, p.Color, p.Parent = v3(1.05, 0.68, 0.04), cf(), R.Color3.fromHex("FFF1D2"), m
	f:card(m)
end
function DO.blanket(f, q)
	DO.sit(f, q)
	f:receive("blanket", true)
end
function DO.cocoa(f, q)
	DO.sit(f, q)
	f:receive("cocoa", true)
end
function DO.frozen(f)
	f:frozen(1)
end
function DO.cold(f)
	f:sniffle(true)
end
function DO.led(f, q)
	f:lead(function()
		local at = v3((q.x or 0) - 1.85, 0, (q.z or 0) + 0.35)
		return { foot = at, right = v3(1, 0, 0), look = v3(0, 0, -1), hand = at + v3(0.7, 2.5, -0.4) }
	end, false)
end
function DO.held(f, q)
	f:carried(function()
		return cf(q.x or 0, 3, q.z or 0) * R.CFrame.Angles(0, math.rad(q.turn or 0), 0)
	end, q.lying)
end
function DO.want(f, q)
	if q.seat then
		DO.sit(f, q)
	end
	f:want(q.what)
end
function DO.hum(f, q)
	DO.sit(f, q)
	f:start("hum", 60)
	f.bitT = 20
end
function DO.start(f, q)
	if q.seat then
		DO.sit(f, q)
	end
	f:start(q.what, 60)
	f.bitT = 60 * (q.u or 0.5)
end
function DO.walk(f, q)
	f:walk({ v3(q.x or 0, 0, (q.z or 0) - 30) })
end
function DO.walkie(f, q)
	if q.seat then
		DO.sit(f, q)
	end
	f:walkie(q.how, q.nika)
end
function DO.proud(f)
	f:mood(1)
end

-- a family house: { name, house = "fam_03" }
local function house(scene)
	local Street = req(node(SRC .. "/client/Places/Spots/Street"))
	local Craft = req(node(SRC .. "/client/Places/Kit/Craft"))
	local home = Town.HOMES[scene.house]
	local set, list, tris = Craft.set(), {}, 0
	local colour = R.Color3.fromHex(home.colour)
	Street.carve(set, colour, home.mark)
	local made = set:build(scene.house)
	for _, part in made.parts do
		part.CFrame = part.CFrame or cf()
		write(list, part)
	end
	for name, at in { Door = cf(-2.3, 0.05, -0.1), Shield = cf(6.4, 9, 6.7), Walkie = Street.SILL } do
		local make = Street.pieces(colour, home.mark)[name]
		if make then
			local part = make()
			part.CFrame = at * cf(part:GetAttribute("Offset"))
			write(list, part)
		end
	end
	print(scene.name, made.triangles, "triangles", made.count)
	return list
end

-- things by themselves: { name, things = { { what, x, y, turn } } }
local function things(scene)
	local list = {}
	for _, q in scene.things do
		local part, off = Goods.part(q[1])
		part.CFrame = cf(q[2] or 0, q[3] or 0, 0) * R.CFrame.Angles(0, math.rad(q[4] or 0), 0) * off
		print(q[1], #part.geo.f // 3, "triangles")
		write(list, part)
	end
	return list
end

for _, scene in serde.decode("json", fs.readFile(SCENES)) do
	if scene.things then
		table.insert(out, { name = scene.name, parts = things(scene), shots = scene.shots, who = {} })
		continue
	end
	if scene.house then
		table.insert(out, { name = scene.name, parts = house(scene), shots = scene.shots, who = {} })
		continue
	end
	local made, list, tris = {}, {}, {}
	local eye = scene.eye or { 0, 3, -9 }
	local to = scene.to or { 0, 1.5, 0 }
	camera.CFrame = R.CFrame.lookAt(v3(eye[1], eye[2], eye[3]), v3(to[1], to[2], to[3]))
	for i, q in scene.who do
		local kid = q.kid and Town.KIDS[q.kid]
		local parent = obj("Model")
		local f = Folk.new(parent, q.kind or kid.kind, q.look or lookOf(q.kid), {
			home = q.home or kid and kid.home,
			grown = q.grown,
			costume = q.costume,
		})
		f:place(cf(q.x or 0, q.y or 0, q.z or 0) * R.CFrame.Angles(0, math.rad(q.turn or 0), 0))
		f.nextBit, f.nextBlink, f.nextGaze, f.bit = math.huge, math.huge, math.huge, nil
		f.gaze = if q.look_at_camera == false then { yaw = 0, pitch = 0 } else { cam = true }
		if q["do"] then
			DO[q["do"]](f, q)
		end
		if q.shut then
			f.holdShut = q.shut
		end
		if q.face then
			f.force = function(P)
				P.mouth, P.open = q.face, 0.7
				P.joy = q.joy
			end
		end
		f.t = 3
		made[i] = f
	end
	for _ = 1, math.round((scene.seconds or 1.2) * 60) do
		for i, f in made do
			f.nextBlink = math.huge
			f.gaze = if scene.who[i].look_at_camera == false then { yaw = 0, pitch = 0 } else { cam = true }
			if scene.lean then
				f:lean(scene.lean)
			end
			f:step(1 / 60)
		end
		task.wait()
	end
	for i, f in made do
		tris[i] = 0
		for _, p in f.pieces do
			if p.on then
				write(list, p.part)
				tris[i] += if p.part.geo then #p.part.geo.f // 3 else 0
			end
		end
		for _, extra in { f.snotPart } do
			write(list, extra)
		end
		for _, card in if f.cardParts then f.cardParts.list else {} do
			write(list, card)
		end
		if f.belt > 0.5 then
			-- the strap as Bus/Belts lays it: only its middle line
			local fit = Fit.BELT[f.kind]
			for side = -1, 1, 2 do
				for k = 0, 22 do
					local at = Fit.worn(fit, side, k / 22)
					local p = obj("Part")
					p.Size, p.CFrame, p.Color = v3(0.09, 0.16, 0.05), f.J.body * cf(at), R.Color3.fromHex("5A4A5E")
					write(list, p)
				end
			end
		end
		local head = f.J.head
		scene.who[i].head = { head.X, head.Y, head.Z }
	end
	table.insert(out, {
		name = scene.name,
		parts = list,
		shots = scene.shots,
		wide = scene.wide,
		high = scene.high,
		who = scene.who,
		tris = tris,
	})
	print(scene.name, #list .. " parts", table.concat(tris, " "))
	for _, f in made do
		f:destroy()
	end
end
for _, q in pictures do
	q.fn = nil
end
fs.writeFile(OUT, "window.KIDS=" .. serde.encode("json", { meshes = meshes, pictures = pictures, scenes = out }))
process.exit(0)
