--!nocheck
--[[ Kids who draw, without Studio: the real Folk, Pose and Cosy/Sketch run here inside the real bus, and a moment of it becomes a
picture, with the drawings painted by the game's own code. What fails there fails here as well, and says so.
The stand-ins are those of `live.luau` and `bus.luau` (docs/bus-checklist).
  lune run scripts/outside/drawing "$PWD/src" drawing.js
  node scripts/outside/drawing.mjs drawing.js <folder of three.min.js> <folder for the pictures> [scene] ]]
local fs, process, luau, R, serde, task =
	require("@lune/fs"),
	require("@lune/process"),
	require("@lune/luau"),
	require("@lune/roblox"),
	require("@lune/serde"),
	require("@lune/task")
local SRC, OUT = process.args[1], process.args[2]
local cache = {}
local CAMERA = { CFrame = R.CFrame.new(0, 3, -30) }
local node
local meta = {}
meta.__index = function(t, k)
	if k == "Parent" then
		return node(string.match(t.path, "^(.*)/[^/]+$"))
	end
	if k == "WaitForChild" or k == "FindFirstChild" then
		return function(_, n)
			return node(t.path .. "/" .. n)
		end
	end
	if k == "GetChildren" then
		return function()
			local list = {}
			for _, f in if fs.isDir(t.path) then fs.readDir(t.path) else {} do
				table.insert(list, node(t.path .. "/" .. string.gsub(f, "%.luau$", "")))
			end
			table.sort(list, function(a, b)
				return a.path < b.path
			end)
			return list
		end
	end
	return node(t.path .. "/" .. k)
end
function node(p)
	return setmetatable({ path = p }, meta)
end
local parts = {}
local function obj(class)
	local at = {}
	local P = { ClassName = class, Name = class, Transparency = 0 }
	function P:SetAttribute(k, v)
		at[k] = v
	end
	function P:GetAttribute(k)
		return at[k]
	end
	function P:IsA(c)
		return c == class or (c == "BasePart" and (class == "Part" or class == "MeshPart"))
	end
	function P:Destroy()
		self.Parent = nil
		self.gone = true
	end
	function P:FindFirstChild()
		return nil
	end
	function P:FindFirstChildOfClass()
		return nil
	end
	function P:FindFirstChildWhichIsA()
		return nil
	end
	function P:GetChildren()
		return P:GetDescendants()
	end
	function P:GetDescendants()
		local list = {}
		for _, q in rawget(P, "inside") or {} do
			if q.Parent == P then
				table.insert(list, q)
			end
		end
		return list
	end
	function P:GetPivot()
		return P.WorldPivot or R.CFrame.new()
	end
	function P:Emit() end
	function P:PivotTo(c)
		self.pivot = c
	end
	function P:Clone()
		local q = obj(class)
		for k, v in self do
			if type(v) ~= "function" and k ~= "Parent" then
				q[k] = v
			end
		end
		for k, v in at do
			q:SetAttribute(k, v)
		end
		return q
	end
	if class == "Part" or class == "MeshPart" then
		table.insert(parts, P)
	end
	return setmetatable(P, {
		__index = function(t, k)
			if k == "Position" and rawget(t, "CFrame") then
				return t.CFrame.Position
			end
			return nil
		end,
		__newindex = function(t, k, v)
			if k == "Position" then
				t.CFrame = R.CFrame.new(v) * t.CFrame.Rotation
			else
				if k == "Parent" and type(v) == "table" then
					local list = rawget(v, "inside") or {}
					rawset(v, "inside", list)
					table.insert(list, t)
				end
				rawset(t, k, v)
			end
		end,
	})
end
local function fake(b, o)
	if #b.f == 0 then
		return nil
	end
	local lo, hi = R.Vector3.one * math.huge, R.Vector3.one * -math.huge
	for _, v in b.p do
		lo, hi = lo:Min(v), hi:Max(v)
	end
	local P = obj("MeshPart")
	local mid = (lo + hi) / 2
	P.geo = { p = b.p, c = b.c, f = b.f, u = b.u }
	P.mid = mid
	P.Size = hi - lo
	P.full = hi - lo
	P.CFrame = R.CFrame.new()
	P.Name = o and o.name or "x"
	P.smooth = o and o.smooth or 35
	P.Material = o and o.material
	P.Color = R.Color3.new(1, 1, 1)
	P:SetAttribute("Offset", mid)
	return P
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
local game_ = {
	GetService = function(_, n)
		if n == "ReplicatedStorage" then
			return {
				WaitForChild = function(_, s)
					return node(SRC .. "/shared")
				end,
				Shared = node(SRC .. "/shared"),
				FindFirstChild = function()
					return node(SRC .. "/shared")
				end,
			}
		end
		return any
	end,
}
local load_
local function req(n)
	local p = n.path
	if cache[p] ~= nil then
		return cache[p]
	end
	local r
	if string.find(p, "Kit/Pace$") then
		r = { rest = function() end }
	elseif string.find(p, "Cosy/Scratch$") then
		r = { play = function() end }
	elseif string.find(p, "Sfx$") or string.find(p, "SoundKit$") then
		r = any
	else
		r = load_(p)
	end
	if string.find(p, "client/Kit/Mesh$") then
		r.build = fake
	end
	if string.find(p, "Road/Kit/Carve$") then
		r.dress = function(q, image)
			if q and image then
				q.image = image
			end
			return q
		end
		r.decal = function(q, _, image)
			q.image = image
			return { Destroy = function() end }
		end
	end
	if string.find(p, "Inside/Art$") or string.find(p, "Bus/Paints$") then
		for _, k in { "weave", "curtain", "runner", "night", "glow", "beam" } do
			if r[k] then
				r[k] = function()
					return nil
				end
			end
		end
	end
	if string.find(p, "Road/Kit/Paint$") then
		-- small pictures are kept as they are, the big ones of the bus are left out
		r.image = function(w, h, fn)
			if w > 200 then
				return nil
			end
			local list = table.create(w * h * 4)
			for y = 0, h - 1 do
				for x = 0, w - 1 do
					local c = { fn(x + 0.5, y + 0.5) }
					for i = 1, 4 do
						table.insert(list, math.clamp(math.round(c[i] * 255), 0, 255))
					end
				end
			end
			return { w = w, h = h, px = list }
		end
	end
	if string.find(p, "Folk/Shape$") then
		r.cloth = function()
			return nil
		end
	end
	if string.find(p, "Folk/Carve$") then
		r.dress = function() end
	end
	cache[p] = r
	return r
end
function load_(p)
	local file = p .. ".luau"
	if not fs.isFile(file) then
		file = p .. "/init.luau"
	end
	local env = {
		script = node(p),
		require = function(what)
			if type(what) == "string" then
				-- "./Rng" and "../Town": the rules ask for each other this way
				local at = string.match(p, "^(.*)/[^/]+$")
				for step in string.gmatch(what, "[^/]+") do
					at = if step == "." then at elseif step == ".." then string.match(at, "^(.*)/[^/]+$") else at .. "/" .. step
				end
				return req(node(at))
			end
			return req(what)
		end,
		game = game_,
		Vector3 = R.Vector3,
		vector = {
			create = R.Vector3.new,
			magnitude = function(v)
				return v.Magnitude
			end,
			normalize = function(v)
				return v.Unit
			end,
			dot = function(a, b)
				return a:Dot(b)
			end,
			cross = function(a, b)
				return a:Cross(b)
			end,
		},
		Vector2 = R.Vector2,
		CFrame = setmetatable({
			lookAlong = function(p, d, u)
				return R.CFrame.lookAt(
					p,
					p + d,
					u or (if math.abs(d.Unit.Y) > 0.99 then R.Vector3.xAxis else R.Vector3.yAxis)
				)
			end,
		}, { __index = R.CFrame }),
		warn = print,
		Rect = R.Rect,
		UDim = R.UDim,
		NumberSequenceKeypoint = R.NumberSequenceKeypoint,
		ColorSequenceKeypoint = R.ColorSequenceKeypoint,
		BrickColor = R.BrickColor,
		Font = R.Font,
		Color3 = R.Color3,
		Enum = R.Enum,
		Instance = {
			new = function(c, p)
				local o = obj(c)
				o.Parent = p
				return o
			end,
		},
		UDim2 = R.UDim2,
		ColorSequence = R.ColorSequence,
		NumberSequence = R.NumberSequence,
		task = task,
		workspace = setmetatable({
			BulkMoveTo = function(_, ps, frames)
				for i, p in ps do
					p.CFrame = frames[i]
				end
			end,
			GetServerTimeNow = function()
				return 0
			end,
			CurrentCamera = CAMERA,
		}, { __index = any }),
		Content = any,
		tick = os.clock,
		NumberRange = R.NumberRange,
		Random = {
			new = function(seed)
				local s = seed or 1
				local r = {}
				function r:NextNumber(a, b)
					s = (s * 16807 + 11) % 2147483647
					local k = s / 2147483647
					return if a then a + (b - a) * k else k
				end
				function r:NextUnitVector()
					return R.Vector3.new(self:NextNumber(-1, 1), self:NextNumber(-1, 1), self:NextNumber(0.1, 1)).Unit
				end
				function r:NextInteger(a, b)
					return math.floor(self:NextNumber(a, b + 0.999))
				end
				return r
			end,
		},
	}
	return luau.load(fs.readFile(file), { debugName = p, environment = env })()
end


local cf, v3 = R.CFrame.new, R.Vector3.new
local function mod(path: string)
	return req(node(SRC .. "/" .. path))
end
local BusPlan = mod("shared/BusPlan")
local Picture = mod("shared/Sim/Picture")
local Town = mod("shared/Town")
local Folk = mod("client/Folk")
Folk.hear = function() end
local WORLD = { Name = "World" }

local function export(list, q, group)
	if q.gone or not q.Parent or (q.Transparency or 0) >= 1 and not q.image then
		return
	end
	local e = {
		group = group,
		name = q.Name,
		t = if q.image then 0 else q.Transparency,
		mat = tostring(q.Material),
		smooth = q.smooth,
		col = if q.Color then { q.Color.R, q.Color.G, q.Color.B } else nil,
		image = q.image,
	}
	if q.geo then
		local k, pos, col, uv = q.Size / q.full, {}, {}, nil
		if q.image then
			uv = {}
		end
		for i, p in q.geo.p do
			local w = q.CFrame * ((p - q.mid) * k)
			for _, x in { w.X, w.Y, w.Z } do
				table.insert(pos, math.round(x * 10000))
			end
			local c = q.geo.c[i]
			for _, x in { c.R, c.G, c.B } do
				table.insert(col, math.clamp(math.round(x * 255), 0, 255))
			end
			if uv then
				local t = q.geo.u and q.geo.u[i]
				table.insert(uv, if t then t.X else 0)
				table.insert(uv, if t then t.Y else 0)
			end
		end
		e.p, e.c, e.f, e.uv = pos, col, q.geo.f, uv
	elseif q.Size and q.CFrame then
		e.box, e.at = { q.Size.X, q.Size.Y, q.Size.Z }, { q.CFrame:GetComponents() }
	else
		return
	end
	table.insert(list, e)
end

-- ---------------------------------------------------------------- the bus, once
local bus = {}
do
	local model = obj("Model")
	model.Parent = WORLD
	mod("client/Bus/Shell").build(model)
	local room = mod("client/Bus/Inside").new(model)
	room:step(0.001)
	for _, q in parts do
		export(bus, q, "bus")
	end
	table.clear(parts)
end

-- ---------------------------------------------------------------- moments
local Cosy = mod("client/Cosy")
local Sketch = mod("client/Cosy/Sketch")
local heard = {}
local kit = {
	parent = WORLD,
	sound = function(name)
		heard[name] = (heard[name] or 0) + 1
	end,
}
local result = {}
-- kids: { { kid, seat, look? } }. pages as in state.draw. pass: seconds before the picture
local function scene(name: string, kids, all, pass: number, before)
	table.clear(parts)
	local cosy = Cosy.new({
		kit = kit,
		sketch = true,
		bus = {
			inside = { model = WORLD },
			fogWindow = function(_, row, side)
				local p = obj("Part")
				p.Name, p.Size, p.Color = "Fog", v3(4.7, 4, 0.02), R.Color3.fromRGB(214, 222, 236)
				p.Transparency, p.keep = 0.4, true
				p.CFrame = R.CFrame.lookAt(
					v3(if side == "L" then -8.84 else 8.84, 6.8, BusPlan.ROW_Z[row]),
					v3(0, 6.8, BusPlan.ROW_Z[row])
				)
				p.Parent = WORLD
			end,
		},
		playerOf = function() end,
	})
	CAMERA.CFrame = cf(-1.4, 4.9, -5.6)
	local figures = {}
	for i, k in kids do
		local town = Town.KIDS[k[1]]
		local f = Folk.new(WORLD, town.kind, k[3] or Town.look(k[1]), { home = town.home })
		f:sit(BusPlan.SEATS[k[2]].at, true)
		figures[i] = { f = f, seat = k[2] }
	end
	all.case = all.case or { at = "home" }
	all.lights = all.lights or {}
	for _, p in all.pages do
		p.kid, p.seat = kids[p.id][1], kids[p.id][2]
		p.look = p.look or 5
		p.of = Picture.steps(p.look)
		p.art = Picture.pack(p.art)
		p.n = math.min(p.n or 0, p.of)
	end
	local function run(seconds: number)
		for _ = 1, math.round(seconds * 60) do
			for _, fig in figures do
				fig.f:step(1 / 60)
			end
			cosy:step(1 / 60, figures, { crew = {} })
		end
	end
	cosy.sketch:set(all, nil, nil)
	if all.keeps then
		cosy:keeps(all.keeps)
	end
	task.wait()
	if before then
		before(cosy.sketch, run, all, figures)
	end
	run(pass)
	task.wait()
	run(0.05)
	local list = {}
	for _, fig in figures do
		for _, p in fig.f.pieces do
			if p.on then
				export(list, p.part, "kid")
			end
		end
		local card = fig.f.cardParts
		for _, q in if card then card.list else {} do
			q.Parent = WORLD
			export(list, q, "card")
		end
	end
	for _, q in parts do
		if q.Parent == cosy.sketch.folder or q.keep and not q.gone then
			export(list, q, "sketch")
		elseif string.find(q.Name, "^Keep_") and q.Parent and q.Parent.Name ~= "Gift" and q.Parent.Parent then
			export(list, q, "keep")
		end
	end
	table.insert(result, { id = name, parts = list })
end
local function art(topic: string, more)
	local a = { topic = topic, animals = { "goose" }, weather = "rain", kind = "hare", jerks = {} }
	for k, v in more or {} do
		a[k] = v
	end
	return a
end
local HARE, HOG, DUCK, FOX = "kid_09", "kid_12", "kid_33", "kid_24"
for kid, k in Town.KIDS do
	if k.home == "fam_14" and (FOX == "kid_24" or kid < FOX) then
		FOX = kid
	end
end
local OTHERS = { { HOG, 3 }, { DUCK, 11 } }
local function with(...)
	local list = { ... }
	for _, k in OTHERS do
		table.insert(list, k)
	end
	return list
end

scene("case", with({ HOG, 1 }), { pages = {} }, 0.5)
-- so far into what it does: a hop and a stroke for each 0.6 s of the first 2.4, then a look at you
local function into(u: number)
	return function(_, run, _, figures)
		run(5)
		run(((u - (figures[1].f.t + 1)) % 6.6))
	end
end
scene("asks", with({ HOG, 5 }, { FOX, 6 }), { pages = { { id = 1, step = "asks", art = art("bus") } } }, 0, into(1.55))
scene("looks", with({ HOG, 5 }, { FOX, 6 }), { pages = { { id = 1, step = "asks", art = art("bus") } } }, 0, into(4.6))
scene(
	"draws",
	with({ HOG, 5 }),
	{ case = { at = "seat", seat = 5, owner = 1 }, pages = { { id = 1, step = "draws", n = 5, art = art("bus") } } },
	2.2
)
scene(
	"duck",
	with({ DUCK, 7 }, { FOX, 8 }),
	{ case = { at = "seat", seat = 7, owner = 1 }, pages = { { id = 1, step = "draws", n = 4, art = art("friend", { kind = "fox" }) } } },
	2.2
)
scene("two", with({ HARE, 5 }, { FOX, 6 }), {
	case = { at = "seat", seat = 5, owner = 1 },
	pages = {
		{ id = 1, step = "draws", n = 6, look = 5, art = art("you", { animals = { "toad" } }) },
		{ id = 2, step = "draws", n = 3, look = 3, art = art("tree", { animals = { "toad", "bear" } }) },
	},
}, 2.6)
scene("jerk", with({ FOX, 5 }), {
	case = { at = "seat", seat = 5, owner = 1 },
	pages = {
		{
			id = 1,
			step = "draws",
			n = 5,
			art = art("bus", { weather = "dry", jerks = { { step = 1, way = 6, hard = 2, made = 0 } } }),
		},
	},
}, 0.5, function(sketch, run, all)
	run(2)
	sketch:set(all, "jerk", { id = 1 })
end)
do
	local keeps = {}
	for i, q in
		{
			{ HARE, art("you", { animals = { "toad" } }) },
			{ FOX, art("bus", { weather = "dry", jerks = { { step = 3, way = 6, hard = 2, made = 4 } } }) },
			{ HOG, art("tree", { animals = { "toad", "goose" } }) },
			{ DUCK, art("friend", { kind = "fox" }) },
		}
	do
		table.insert(keeps, string.format("%d:drawing:%s:5:%s", ({ 1, 4, 6, 2 })[i], q[1], Picture.pack(q[2])))
	end
	scene("hung", with({ HARE, 5 }), { keeps = keeps, pages = {} }, 1)
end
scene("pencil", with({ HOG, 5 }), {
	case = { at = "seat", seat = 5, owner = 1 },
	gap = 5,
	pencil = { at = v3(-2.9, 0, 0.6) },
	pages = { { id = 1, step = "draws", n = 4, need = "color", art = art("bus") } },
}, 2)
scene("light", with({ FOX, 5 }), {
	case = { at = "seat", seat = 5, owner = 1 },
	lights = { 5 },
	pages = { { id = 1, step = "draws", n = 5, art = art("storm") } },
}, 2)
scene(
	"shows",
	with({ FOX, 6 }, { HARE, 5 }),
	{ case = { at = "seat", seat = 6, owner = 1 }, pages = { { id = 1, step = "shows", n = 7, art = art("bus") } } },
	2
)
-- the two drawings of the story on their wall, as client/Stories hangs them
scene("wall", with({ HARE, 5 }), { pages = {} }, 0.2, function()
	local pages, home = {
		family = { "kid_56", "table", 2.5 },
		ship = { "kid_51", "ship", 2.1 },
	}, {
		family = cf(-BusPlan.INNER_X + 0.1, 10.3, -13.9) * R.CFrame.Angles(0, -math.pi / 2, 0.03),
		ship = cf(-BusPlan.INNER_X + 0.1, 10.2, -16.5) * R.CFrame.Angles(0, -math.pi / 2, -0.04),
	}
	for name, q in pages do
		local m = mod("client/Cosy/Keeps").story(q[1], q[2], q[3])
		m.Parent = WORLD
		for _, part in m:GetDescendants() do
			part.CFrame = home[name] * part.CFrame
		end
	end
end)
-- in my own paws, as the camera sees it: eye at 0, 0, 0, looks to -Z. The paws themselves are not drawn
local HOLD = mod("client/Crew/Paws").HOLD
for _, name in { "case_5", "pencil_5", "picture:" .. FOX .. ":5:" .. Picture.pack(art("bus")) } do
	table.clear(parts)
	local list, h = {}, HOLD[string.match(name, "^%l+")]
	local m = Sketch.thing(name)
	assert(m, name)
	for _, q in m:GetDescendants() do
		local at = cf(h.x, h.y, h.z) * h.turn
		q.Size *= h.k
		q.CFrame = at * (q.CFrame.Rotation + q.CFrame.Position * h.k)
		export(list, q, "paws")
	end
	table.insert(result, { id = "paws-" .. string.match(name, "^%l+"), parts = list, alone = true })
end
local names = {}
for n in heard do
	table.insert(names, n)
end
table.sort(names)
print(#result, "moments. heard:", table.concat(names, " "))
fs.writeFile(OUT, "window.BUS=" .. serde.encode("json", bus) .. ";window.SCENES=" .. serde.encode("json", result))
