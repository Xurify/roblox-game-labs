--!nocheck
--[[ The town of the five stage pictures, all of it from the code of the game: houses, lamps, trees, washing, the islands and clouds of
the sky, kelp, coral and fish of the deep. Grew out of ideas/town.luau.
  lune run scripts/outside/stages/town "$PWD/src" town.js ]]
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
				t.CFrame = if rawget(t, "CFrame") then R.CFrame.new(v) * t.CFrame.Rotation else R.CFrame.new(v)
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
		require = req,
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
	local text = fs.readFile(file)
	if string.find(p, "Water/Deep$") then
		text = string.gsub(text, "return Deep%s*$", "return { fish = fish, kelp = kelp, coral = coral }")
	end
	return luau.load(text, { debugName = p, environment = env })()
end
local cf, v3 = R.CFrame.new, R.Vector3.new


local function pack(q)
	local p, c = {}, {}
	for i, w in q.p do
		for _, x in { w.X, w.Y, w.Z } do table.insert(p, math.round(x * 1000)) end
		for _, x in { q.c[i].R, q.c[i].G, q.c[i].B } do table.insert(c, math.clamp(math.round(x * 255), 0, 255)) end
	end
	return { smooth = 40, p = p, c = c, f = q.f, t = 0, mat = "" }
end
local c = R.Color3.fromRGB
local Homes = req(node(SRC .. "/client/Road/Kit/Homes"))
local Green = req(node(SRC .. "/client/Road/Hill/Green"))
local Sky = req(node(SRC .. "/client/Road/Sky/Things"))
local Deep = req(node(SRC .. "/client/Water/Deep"))
local out, n = { houses = {} }, 0
local function piece(b, g, smooth)
	local q = if b.geo then b.geo else b
	n += #q.f // 3
	local e = { body = pack(q) }
	e.body.smooth = smooth or b.smooth or 40
	if g then
		e.glow = pack(g)
	end
	return e
end
for i, o in Homes.PLANS do
	local e = piece(Homes.house(o))
	e.w, e.d = o.w, o.d
	out.houses[i] = e
end
out.lamp = piece(Homes.lampPost())
-- the orange of the first pages: early autumn
out.trees = {
	piece(Green.tree(3, c(222, 142, 66), false), nil, 60),
	piece(Green.tree(8, c(206, 122, 62), false), nil, 60),
	piece(Green.tree(14, c(226, 166, 78), false), nil, 60),
}
out.bushes = { piece(Green.bush(4, c(196, 128, 72)), nil, 60), piece(Green.bush(7, c(150, 150, 84), c(240, 208, 140)), nil, 60) }
out.washing = { piece(Homes.washing(3)), piece(Homes.washing(8)) }
out.sea = piece(Sky.sea(1), nil, 180)
out.clouds = { piece(Sky.cloud(2), nil, 180), piece(Sky.cloud(5), nil, 180), piece(Sky.cloud(9), nil, 180) }
out.quarters = { piece(Sky.quarter(3, 3, 34)), piece(Sky.quarter(6, 3, 34)), piece(Sky.quarter(11, 2, 28)) }
out.kelp = {}
for i = 1, 4 do
	out.kelp[i] = piece(Deep.kelp(i * 3, 9 + i * 2, c(44, 124, 106), if i % 2 == 0 then c(176, 196, 104) else c(98, 190, 140)))
end
out.coral = { piece(Deep.coral(2, c(224, 124, 104))), piece(Deep.coral(5, c(236, 172, 110))) }
out.fish = {
	piece(Deep.fish(c(240, 150, 74), c(255, 226, 178), c(226, 108, 60))),
	piece(Deep.fish(c(92, 150, 190), c(222, 238, 236), c(64, 118, 164))),
	piece(Deep.fish(c(236, 196, 92), c(255, 240, 200), c(214, 150, 62))),
}
print("triangles", n)
fs.writeFile(OUT, "window.TOWN=" .. serde.encode("json", out))
