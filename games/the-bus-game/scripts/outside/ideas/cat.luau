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
	return luau.load(fs.readFile(file), { debugName = p, environment = env })()
end
local cf, v3 = R.CFrame.new, R.Vector3.new

local list = {}
local function add(q, at, neon)
	local p, c = {}, {}
	for i, w in q.p do
		local v = at * w
		for _, x in { v.X, v.Y, v.Z } do table.insert(p, math.round(x * 1000)) end
		for _, x in { q.c[i].R, q.c[i].G, q.c[i].B } do table.insert(c, math.clamp(math.round(x * 255), 0, 255)) end
	end
	table.insert(list, { name = "x", smooth = 60, p = p, c = c, f = q.f, t = 0, mat = "", col = neon })
end
local Homes = req(node(SRC .. "/client/Road/Kit/Homes"))
for i = 1, 3 do
	for turn = 0, 1 do
		local b, g = Homes.cat(i)
		local at = cf(((i - 1) * 2 + turn) * 3.3 - 8.25, 0, 0) * R.CFrame.Angles(0, if turn == 0 then 0 else -1.35, 0)
		add(b, at)
		add(g, at, { 0.75, 0.7, 0.4 })
		print(i, #b.f // 3)
	end
end
fs.writeFile(OUT, "window.BUS=" .. serde.encode("json", { parts = list, kids = {}, seats = {} }))
