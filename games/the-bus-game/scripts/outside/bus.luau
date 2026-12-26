--!nocheck
-- Our models without Studio: see README.md beside this file
local fs, process, luau, R, serde, task =
	require("@lune/fs"),
	require("@lune/process"),
	require("@lune/luau"),
	require("@lune/roblox"),
	require("@lune/serde"),
	require("@lune/task")
local SRC, OUT = process.args[1], process.args[2]
local cache = {}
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
			return {}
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
		return {}
	end
	function P:GetDescendants()
		return {}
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
	P.geo = { p = b.p, c = b.c, f = b.f }
	P.mid = mid
	P.Size = hi - lo
	P.full = hi - lo
	P.CFrame = R.CFrame.new()
	P.Name = o and o.name or "x"
	P.smooth = o and o.smooth or 35
	P.Material = o and o.material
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
	elseif string.find(p, "Sfx$") or string.find(p, "SoundKit$") then
		r = any
	else
		r = load_(p)
	end
	if string.find(p, "client/Kit/Mesh$") then
		r.build = fake
	end
	if string.find(p, "Road/Kit/Carve$") then
		r.dress = function(q)
			return q
		end
		r.decal = function()
			return nil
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
		require = function(n)
			if type(n) ~= "string" then
				return req(n)
			end
			-- the modules in shared/Sim ask by path: "./Rng", "../Town"
			local at = string.match(p, "^(.*)/[^/]+$")
			while string.sub(n, 1, 3) == "../" do
				at, n = string.match(at, "^(.*)/[^/]+$"), string.sub(n, 4)
			end
			return req(node(at .. "/" .. string.gsub(n, "^%./", "")))
		end,
		game = game_,
		Vector3 = R.Vector3,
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
local result = {}
local function put(list, part, at, group, k)
	if not part or not part.geo then
		return
	end
	local g, pos, col = part.geo, {}, {}
	for i, p in g.p do
		local q = at * (p * (k or 1))
		table.insert(pos, math.round(q.X * 1000))
		table.insert(pos, math.round(q.Y * 1000))
		table.insert(pos, math.round(q.Z * 1000))
		local c = g.c[i]
		for _, x in { c.R, c.G, c.B } do
			table.insert(col, math.clamp(math.round(x * 255), 0, 255))
		end
	end
	table.insert(list, { group = group, name = part.Name, smooth = part.smooth, p = pos, c = col, f = g.f })
end
local Dress = req(node(SRC .. "/client/Folk/Dress"))
for _, spec in
	{
		{ "Hare", 1 },
		{ "Fox", 1 },
		{ "Hedgehog", 1 },
		{ "Duckling", 1 },
		{ "Goldfish", 1 },
		{ "Pufferfish", 1 },
		{ "Seahorse", 1 },
	}
do
	if not fs.isFile(SRC .. "/client/Folk/Kids/" .. spec[1] .. ".luau") then
		continue
	end
	local K = req(node(SRC .. "/client/Folk/Kids/" .. spec[1]))
	local look = spec[2]
	local jobs, rig, list = K.jobs(look), K.rig, {}
	local LEG = R.CFrame.Angles(math.rad(82), 0, 0)
	local body = cf(0, rig.hip, 0)
	local head = body * cf(rig.neck)
	local e = rig.eyes
	local joints = {}
	for n, d in rig.dangle or {} do
		joints[n] = (if d.parent == "head" then head else body) * d.at
	end
	for name, job in jobs do
		local j = string.split(name, "_")[1]
		local ok, part = pcall(job.make)
		if not ok then
			print("  !", spec[1], name, part)
			continue
		end
		if j == "head" then
			put(list, part, head, name)
		elseif j == "body" then
			put(list, part, body, "body")
		elseif j == "eyes" or j == "iris" or j == "joy" then
			put(list, part, head * cf(0, e.y, e.z), j)
		elseif j == "brow" then
			for s = -1, 1, 2 do
				put(list, part, head * cf(rig.brow.X * s, rig.brow.Y, rig.brow.Z), "head")
			end
		elseif j == "arm" or j == "fore" then
			for s = -1, 1, 2 do
				local a = body
					* cf(rig.shoulder.X * s, rig.shoulder.Y, rig.shoulder.Z)
					* R.CFrame.Angles(0.12, 0, s * 0.42)
				put(
					list,
					part,
					if j == "arm" then a else a * cf(0, -rig.arm, 0) * R.CFrame.Angles(0.5, 0, -s * 0.15),
					"body"
				)
			end
		elseif j == "leg" then
			for s = -1, 1, 2 do
				put(list, part, body * cf(rig.leg.x * s, 0, 0) * LEG, "leg")
			end
		elseif j == "bag" then
			put(list, part, body * rig.bag, "body")
		elseif joints[j] then
			put(list, part, joints[j], if rig.dangle[j].parent == "head" then "head" else "body")
		end
	end
	if K.mouths and K.mouths.smile then
		local ok, part = pcall(K.mouths.smile)
		if ok then
			put(list, part, head * cf(rig.mouth), "head")
		else
			print("mouth", part)
		end
	end
	-- the cap of a house, its ribbon and cloth are painted anew on the page
	local okc, cap = pcall(Dress.cap, "fam_01", rig.capBall)
	if okc then
		put(list, cap, head * rig.cap, "cap", rig.capSize or 1)
	end
	result[spec[1]] = { hip = rig.hip, parts = list }
end

local kids = result
parts = parts
table.clear(parts)
local BusPlan = req(node(SRC .. "/shared/BusPlan"))
local function try(name, fn)
	local ok, e = pcall(fn)
	if not ok then
		print("FAILED", name, e)
	end
	return e
end
local model = obj("Model")
local shell = try("shell", function()
	return req(node(SRC .. "/client/Bus/Shell")).build(model)
end)
local room = try("inside", function()
	return req(node(SRC .. "/client/Bus/Inside")).new(model)
end)
-- one step: it hangs the straps, the washing and the needles where they belong
try("step", function()
	room:step(0.001)
end)
try("gifts", function()
	-- what the small stories leave in the bus, all of it at once
	local T, S_ = req(node(SRC .. "/client/Stories/Things")), req(node(SRC .. "/client/Stories"))
	for name, at in S_.HOME do
		T.build(name, at, model)
	end
end)
-- a third word: cloth, dry, boat, dive, air (the lever); rope, tub, open, lock, swim (the round door at the back)
local mode, stand = process.args[3], {}
if mode == "cloth" then
	room:cover(true)
elseif mode == "dry" or mode == "boat" or mode == "dive" or mode == "air" then
	room:lever(mode)
	for _ = 1, 60 do
		room:step(0.05)
	end
elseif mode then
	try("hatch", function()
		local Hatch = req(node(SRC .. "/client/Hatch"))
		local function swing(k)
			local h = shell.hatch
			local at = h.home * R.CFrame.Angles(0, k * 1.9, 0)
			h.part.CFrame = at * cf(h.part:GetAttribute("Offset"))
			for _, q in parts do
				if q.Name == "Pane" and q.Parent == h.part then
					q.CFrame = at * cf(-2, 0, 0)
				end
			end
			local w = shell.hatchWheel
			w.part.CFrame = at * w.home * cf(w.part:GetAttribute("Offset"))
		end
		local bus = {
			hatch = function(_, k)
				swing(k)
			end,
			hatchTurn = function() end,
		}
		local back = Hatch.new({ parent = model, sound = function() end }, bus)
		local f = { root = R.CFrame.new(), step = function() end, wave = function() end }
		if mode == "lock" or mode == "swim" then
			back:lock(true)
			back.innerWant = if mode == "lock" then 1 else 0
		else
			back:open(true)
		end
		if mode == "rope" or mode == "tub" then
			back:comes(f, mode == "tub")
			for _ = 1, 60 do
				back:step(0.05, 46, nil)
			end
			back:rope()
			back:pull(0.6)
		end
		for _ = 1, 100 do
			back:step(0.05, if mode == "lock" or mode == "swim" then 0 else 46, nil)
		end
		if mode == "swim" then
			swing(1)
			f.root = cf(0, 0.3, 22.7)
		end
		if mode ~= "open" and mode ~= "lock" then
			table.insert(stand, { f.root:GetComponents() })
		end
	end)
end
try("keeps", function()
	-- every place for what kids leave behind is taken
	local plan = req(node(SRC .. "/shared/BusPlan"))
	local list = {}
	local kids = { "kid_12", "kid_09", "kid_23", "kid_26", "kid_33", "kid_42" }
	for i, k in plan.KEEPS do
		list[i] = string.format("%d:%s:%s:%d", i, k.what, kids[i % #kids + 1], i % 6 + 1)
	end
	req(node(SRC .. "/client/Cosy/Keeps")).new(model):set(list)
end)
try("mess", function()
	-- a few of the things that lie about: prints from the door, a puddle, a paper
	room:mess(1, R.Vector3.new(0.3, 0, -9), "paws")
	room:mess(2, R.Vector3.new(0.3, 0, -5.5), "paws")
	room:mess(3, R.Vector3.new(-0.6, 0, 1), "cocoa")
	room:mess(4, R.Vector3.new(0.9, 0, -2.4), "wrapper")
	for _ = 1, 40 do
		room:step(0.1)
	end
end)
local out, tris = {}, 0
for _, q in parts do
	if q.gone or not q.Parent or (q.Transparency or 0) >= 1 then
		continue
	end
	local e = {
		name = q.Name,
		t = q.Transparency,
		mat = tostring(q.Material),
		col = if q.Color then { q.Color.R, q.Color.G, q.Color.B } else nil,
	}
	if q.geo then
		local k = q.Size / q.full
		local pos, col = {}, {}
		for i, p in q.geo.p do
			local w = q.CFrame * ((p - q.mid) * k)
			pos[#pos + 1] = math.round(w.X * 1000)
			pos[#pos + 1] = math.round(w.Y * 1000)
			pos[#pos + 1] = math.round(w.Z * 1000)
			local c = q.geo.c[i]
			for _, x in { c.R, c.G, c.B } do
				col[#col + 1] = math.clamp(math.round(x * 255), 0, 255)
			end
		end
		e.p, e.c, e.f, e.smooth = pos, col, q.geo.f, q.smooth
		tris += #q.geo.f // 3
	elseif q.Size and q.CFrame then
		e.box = { q.Size.X, q.Size.Y, q.Size.Z }
		e.at = { q.CFrame:GetComponents() }
	else
		continue
	end
	table.insert(out, e)
end
local seats = {}
for i, s in BusPlan.SEATS do
	if i <= 18 then
		seats[i] = { s.at:GetComponents() }
	end
end
print(#out, "parts", tris, "triangles")
fs.writeFile(OUT, "window.BUS=" .. serde.encode("json", { parts = out, kids = kids, seats = seats, stand = stand }))
