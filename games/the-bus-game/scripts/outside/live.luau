--!nocheck
--[[ The kids alive, without Studio: the real Folk and Pose run here, second by second, and a moment of it becomes a picture.
What fails while somebody moves fails here as well, and says so. The stand-ins grew out of `bus.luau` on docs/bus-checklist.
  lune run scripts/outside/live "$PWD/src" live.js
Then `node scripts/outside/figures.mjs live.js shots.json ...`: one figure of the file is one moment (SCENES at the bottom). ]]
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
	if k == "IsA" then
		return function()
			return true
		end
	end
	if k == "Name" then
		return string.match(t.path, "([^/]+)$")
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
		local list = {}
		for _, q in if class == "Model" then parts else {} do
			if q.Parent == self then
				table.insert(list, q)
			end
		end
		return list
	end
	function P:Emit() end
	-- (what lies in a model comes along)
	function P:PivotTo(c)
		local by = c * (self.pivot or R.CFrame.new()):Inverse()
		self.pivot = c
		for _, q in parts do
			if q.Parent == self and q.CFrame then
				q.CFrame = by * q.CFrame
			end
		end
	end
	function P:ScaleTo(k)
		local at, by = self:GetPivot(), k / (self.scale or 1)
		self.scale = k
		for _, q in parts do
			if q.Parent == self and q.CFrame then
				local off = at:ToObjectSpace(q.CFrame)
				q.Size, q.CFrame = q.Size * by, at * R.CFrame.new(off.Position * by) * off.Rotation
			end
		end
	end
	function P:GetPivot()
		return self.pivot or R.CFrame.new()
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
			if k == "Position" and rawget(t, "CFrame") then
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
		elseif n == "Lighting" then
			return { Brightness = 1.2 }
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
		-- the rules of the game (Shared/Sim) name each other by path
		require = function(n)
			if type(n) == "string" then
				local dir = string.match(p, "^(.*)/[^/]+$")
				local rest = n
				while string.sub(rest, 1, 3) == "../" do
					dir, rest = string.match(dir, "^(.*)/[^/]+$"), string.sub(rest, 4)
				end
				return req(node(dir .. "/" .. string.gsub(rest, "^%./", "")))
			end
			return req(n)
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
local Folk = req(node(SRC .. "/client/Folk"))
local heard = {}
Folk.hear = function(name)
	heard[name] = (heard[name] or 0) + 1
end
local result = {}
-- everybody who is there now, as one figure
local function moment(id, figures, bench)
	local list = {}
	for _, f in figures do
		for _, p in f.pieces do
			local part = p.part
			if p.on and part.geo and part.CFrame then
				local g, pos, col, k = part.geo, {}, {}, part.Size / part.full
				for i, q in g.p do
					local w = part.CFrame * ((q - part.mid) * k)
					for _, x in { w.X, w.Y, w.Z } do
						table.insert(pos, math.round(x * 1000))
					end
					for _, x in { g.c[i].R, g.c[i].G, g.c[i].B } do
						table.insert(col, math.clamp(math.round(x * 255), 0, 255))
					end
				end
				table.insert(list, {
					group = p.joint,
					name = part.Name,
					smooth = part.smooth,
					t = part.Transparency or 0,
					p = pos,
					c = col,
					f = g.f,
				})
			end
		end
	end
	if bench then
		local b = req(node(SRC .. "/client/Kit/Mesh")).new()
		b:box(v3(7, 1.7, 2.4), 0.2, cf(0, 0.85, 0.9), R.Color3.fromHex("A8603C"))
		local pos, col = {}, {}
		for i, q in b.p do
			for _, x in { q.X, q.Y, q.Z } do
				table.insert(pos, math.round(x * 1000))
			end
			for _, x in { b.c[i].R, b.c[i].G, b.c[i].B } do
				table.insert(col, math.round(x * 255))
			end
		end
		table.insert(list, { group = "bench", name = "Bench", smooth = 30, t = 0, p = pos, c = col, f = b.f })
	end
	table.insert(result, { id = id, parts = list })
end
local function pass(figures, seconds, each)
	for _ = 1, math.round(seconds * 60) do
		for _, f in figures do
			f:step(1 / 60)
		end
		if each then
			each()
		end
	end
end
local PARENT = { Name = "World" }
local function seated(kind, look, x, home)
	local f = Folk.new(PARENT, kind, look, { home = home, bowl = home == "fam_16" and kind == "hare" })
	f:sit(cf(x, 1.7, 0.8), true)
	return f
end

-- ---------------------------------------------------------------- SCENES
local NIKA, TAVI, BO, LANA = 374, 381, 388, 395
-- one by one, to be turned round: Lana, Lana with her bowl, Nika, their parents
for _, who in
	{
		{ "hare", LANA },
		{ "hare", LANA, true },
		{ "shark", NIKA },
		{ "shark", 1, nil, true },
		{ "shark", 2, nil, true },
	}
do
	local f = Folk.new(PARENT, who[1], who[2], { home = "fam_16", bowl = who[3], grown = who[4] })
	if who[3] then
		f:bowl(true, nil, true)
	end
	f:place(cf())
	pass({ f }, 1.6)
	f.bit, f.nextBit, f.nextBlink = nil, math.huge, math.huge -- a quiet face for the picture
	pass({ f }, 0.6)
	moment("stand", { f })
	f:destroy()
end
-- on the last stretch Lana puts on her bowl of air. Nika helps, then once more alone
do
	local a, b = seated("shark", NIKA, -1.3, "fam_16"), seated("hare", LANA, 1.3, "fam_16")
	pass({ a, b }, 1.5)
	moment("sisters", { a, b }, true)
	b:bowl(true, a)
	assert(b.bit == "airbowl" and a.bit == "airbowlhelp", "nobody does anything")
	for i, s in { 0.7, 0.65, 0.4, 0.3, 0.5 } do
		pass({ a, b }, s)
		moment("bowl" .. i, { a, b }, true)
	end
	pass({ a, b }, 1.5)
	assert(b.airy.worn and b.airy.u == 1, "the bowl is not on")
	moment("bowlon", { a, b }, true)
	b:bowl(false)
	assert(not b.airy.worn, "the bowl is still on")
	pass({ a, b }, 1)
	-- something comes in between: it sits all the same
	b:bowl(true)
	pass({ b }, 0.5)
	b:want("scared")
	pass({ b }, 0.1)
	assert(b.airy.worn and b.airy.u == 1, "scared without a bowl")
	a:destroy()
	b:destroy()
end
-- Nika beside a goldfish that is scared, and nobody comes to help
do
	local a, b = seated("shark", NIKA, -1.3, "fam_16"), seated("goldfish", 241, 1.3, "fam_10")
	b:want("scared")
	pass({ a, b }, 3)
	assert(a.bit == "comfort", "Nika does nothing")
	assert(b.wish == "scared", "Nika solved it")
	moment("paw", { a, b }, true)
	b:want(nil)
	pass({ a, b }, 9)
	a:destroy()
	b:destroy()
end
-- each of them with what is its own
for name, row in { hide = { TAVI, 2.4 }, hiccup = { BO, 0.35 }, doze = { BO, 4 } } do
	local f = seated("shark", row[1], 0, "fam_16")
	pass({ f }, 1)
	f:start(name)
	pass({ f }, row[2])
	moment(name, { f }, true)
	pass({ f }, 6)
	f:destroy()
end
-- everything a kid can be told, one after the other, and a minute of nothing: does anything fail?
for _, look in if process.args[3] == "pictures" then {} else { NIKA, TAVI, BO, LANA, -LANA } do
	-- LANA without her bowl, -LANA with it
	local lana = math.abs(look) == LANA
	local f, g =
		seated(if lana then "hare" else "shark", math.abs(look), -1.3, "fam_16"), seated("pufferfish", 1, 1.3, "fam_11")
	if look < 0 then
		f:bowl(true, nil, true)
	end
	local bits = {}
	pass({ f, g }, 60, function()
		if f.bit then
			bits[f.bit] = true
		end
	end)
	for _, wish in { "cold", "hot", "thirsty", "dry", "scared", "asleep", "aloft" } do
		f:want(wish)
		pass({ f, g }, 2)
		f:want(nil)
		pass({ f, g }, 1)
	end
	for level = 1, 3 do
		f:fill(level)
	end
	f:receive("cocoa", true)
	pass({ f, g }, 6)
	f:receive("water", false)
	pass({ f, g }, 2)
	f:clear()
	f:fight(g)
	pass({ f, g }, 2)
	f:fight(nil)
	f:frozen(1)
	pass({ f, g }, 2)
	f:frozen(0)
	pass({ f, g }, 3)
	f:up()
	f:walk({ v3(-1.3, 0, -4), v3(3, 0, -6) })
	pass({ f, g }, 4)
	f:wave(2)
	f:talk(1)
	pass({ f, g }, 3)
	f:carried(function()
		return cf(0, 3, 0)
	end, true)
	pass({ f, g }, 2)
	f:carried(nil)
	f:lead(function()
		return { foot = v3(3, 0, -6), right = v3(1, 0, 0), look = v3(0, 0, -1), hand = v3(2, 1.8, -6) }
	end)
	pass({ f, g }, 2)
	if look == TAVI then
		f:lead(nil)
		moment("led", { f })
	end
	if look < 0 then
		assert(f.airy.worn, "lost the bowl")
		f:lead(nil)
		f:become("alien", 1)
		pass({ f, g }, 2)
	end
	local names = {}
	for n in bits do
		table.insert(names, n)
	end
	table.sort(names)
	print("look", look, "a minute of nothing:", table.concat(names, " "))
	f:destroy()
	g:destroy()
end
-- somebody comes close to Tavi: he hides by himself
do
	local f = seated("shark", TAVI, 0, "fam_16")
	CAMERA.CFrame = cf(0, 4, -4)
	local hid = false
	pass({ f }, 4, function() -- a sneeze may come first
		hid = hid or f.bit == "hide"
	end)
	assert(hid, "Tavi is not shy")
	CAMERA.CFrame = cf(0, 3, -30)
	f:destroy()
end
-- in the costume it is a ghost like everybody, and at home the grown-ups wave
do
	local f = Folk.new(PARENT, "shark", NIKA, { home = "fam_16", costume = "ghost" })
	local mum = Folk.new(PARENT, "shark", 1, { grown = true, home = "fam_16" })
	local dad = Folk.new(PARENT, "shark", 2, { grown = true, home = "fam_16" })
	local kid = Folk.new(PARENT, "shark", BO, { home = "fam_16" })
	local lana = Folk.new(PARENT, "hare", LANA, { home = "fam_16", bowl = true })
	lana:bowl(true, nil, true)
	lana:place(cf(0, 0, -1.6))
	mum:place(cf(-1.6, 0, 0))
	dad:place(cf(1.6, 0, 0))
	kid:place(cf(-3.4, 0, -1.2))
	f:place(cf(4.4, 0, -1))
	pass({ f, mum, dad, kid, lana }, 2)
	mum:pat(kid, 3)
	dad:greet(3)
	pass({ f, mum, dad, kid, lana }, 1.6)
	moment("home", { f, mum, dad, kid, lana })
end
local names = {}
for n in heard do
	table.insert(names, n)
end
table.sort(names)
print("heard:", table.concat(names, " "))
fs.writeFile(OUT, "window.FIGURES=" .. serde.encode("json", result))
print(#result, "moments")
