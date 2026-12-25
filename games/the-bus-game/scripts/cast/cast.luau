--!nocheck
-- Our models without Studio: see README.md beside this file
local fs, process, luau, R, serde, task =
	require("@lune/fs"),
	require("@lune/process"),
	require("@lune/luau"),
	require("@lune/roblox"),
	require("@lune/serde"),
	require("@lune/task")
local STAND = process.args[3] == "stand"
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
	function P:SetAttribute(k, v) at[k] = v end
	function P:GetAttribute(k) return at[k] end
	function P:IsA(c) return c == class or (c == "BasePart" and (class == "Part" or class == "MeshPart")) end
	function P:Destroy() self.Parent = nil; self.gone = true end
	function P:FindFirstChild() return nil end
	function P:FindFirstChildOfClass() return nil end
	function P:FindFirstChildWhichIsA() return nil end
	function P:GetChildren() return {} end
	function P:GetDescendants() return {} end
	function P:Emit() end
	function P:PivotTo(c) self.pivot = c end
	function P:Clone()
		local q = obj(class)
		for k, v in self do
			if type(v) ~= "function" and k ~= "Parent" then q[k] = v end
		end
		for k, v in at do q:SetAttribute(k, v) end
		return q
	end
	if class == "Part" or class == "MeshPart" then table.insert(parts, P) end
	return setmetatable(P, { __index = function(t, k)
		if k == "Position" and rawget(t, "CFrame") then return t.CFrame.Position end
		return nil
	end, __newindex = function(t, k, v)
		if k == "Position" then t.CFrame = R.CFrame.new(v) * t.CFrame.Rotation else rawset(t, k, v) end
	end })
end
local function fake(b, o)
	if #b.f == 0 then return nil end
	local lo, hi = R.Vector3.one * math.huge, R.Vector3.one * -math.huge
	for _, v in b.p do lo, hi = lo:Min(v), hi:Max(v) end
	local P = obj("MeshPart")
	local mid = (lo + hi) / 2
	P.geo = { p = b.p, c = b.c, f = b.f, u = b.u }
	P.uvk = o and o.uv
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
		r.dress = function(q) return q end
		r.decal = function() return nil end
	end
	if string.find(p, "Inside/Art$") or string.find(p, "Bus/Paints$") then
		for _, k in { "weave", "curtain", "runner", "night", "glow", "beam" } do
			if r[k] then r[k] = function() return nil end end
		end
	end
	if string.find(p, "Folk/Shape$") then
		r.cloth = function(what)
			return what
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
		CFrame = setmetatable({ lookAlong = function(p, d, u) return R.CFrame.lookAt(p, p + d, u or (if math.abs(d.Unit.Y) > 0.99 then R.Vector3.xAxis else R.Vector3.yAxis)) end }, { __index = R.CFrame }),
		warn = print,
		Rect = R.Rect, UDim = R.UDim, NumberSequenceKeypoint = R.NumberSequenceKeypoint, ColorSequenceKeypoint = R.ColorSequenceKeypoint, BrickColor = R.BrickColor, Font = R.Font,
		Color3 = R.Color3,
		Enum = R.Enum,
		Instance = { new = function(c, p) local o = obj(c); o.Parent = p; return o end },
		UDim2 = R.UDim2,
		ColorSequence = R.ColorSequence,
		NumberSequence = R.NumberSequence,
		task = task,
		workspace = setmetatable({ BulkMoveTo = function(_, ps, fs_)
			for i, p in ps do p.CFrame = fs_[i] end
		end }, { __index = any }),
		Content = any,
		tick = os.clock,
		NumberRange = R.NumberRange,
		Random = { new = function(seed)
			local s = seed or 1
			local r = {}
			function r:NextNumber(a, b) s = (s * 16807 + 11) % 2147483647; local k = s / 2147483647; return if a then a + (b - a) * k else k end
			function r:NextInteger(a, b) return math.floor(self:NextNumber(a, b + 0.999)) end
			return r
		end },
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
	local uv, any_ = {}, false
	for i in g.p do
		local q = g.u and g.u[i]
		if q then any_ = true end
		table.insert(uv, if q then math.round(q.X * 1000) else -99999)
		table.insert(uv, if q then math.round(q.Y * 1000) else 0)
	end
	local base = {}
	for _, p in g.p do table.insert(base, math.round(p.X * 1000)); table.insert(base, math.round(p.Y * 1000)); table.insert(base, math.round(p.Z * 1000)) end
	table.insert(list, { t = if part.Transparency and part.Transparency > 0 then part.Transparency elseif part.Name == "Glass" or part.Name == "Bowl" then 0.72 else nil, group = group, name = part.Name, smooth = part.smooth, p = pos, c = col, f = g.f, u = if part.TextureContent then uv else nil, b = if part.TextureContent then base else nil, uvk = part.uvk, cloth = if type(part.TextureContent) == "string" then part.TextureContent else nil })
end
local Dress = req(node(SRC .. "/client/Folk/Dress"))
local Town, Words = req(node(SRC .. "/shared/Town")), req(node(SRC .. "/shared/Words"))
local info = {}
local ids = {}
for id in Town.KIDS do table.insert(ids, id) end
table.sort(ids)
if string.find(SRC, "fixed") then -- NIKA
	local h = table.clone(Town.HOMES.fam_12); h.colour = "E0655F"; h.number = 66; Town.HOMES.fam_16 = h
	for i, n in { "shark", "shark", "shark", "hare" } do local id = "kid_" .. 52 + i; Town.KIDS[id] = { kind = n, home = "fam_16" }; table.insert(ids, id) end
end
if process.args[4] then ids = string.split(process.args[4], ",") end
-- LANA
for _, id in ids do
	local kid = Town.KIDS[id]
	local kindName = string.upper(string.sub(kid.kind, 1, 1)) .. string.sub(kid.kind, 2)
	local spec = { kindName, tonumber(string.sub(id, 5)) * 7 + 3 }
	local home = Town.HOMES[kid.home]
	table.insert(info, { id = id, name = Words[id] or (Words.TEXT and Words.TEXT[id]) or "?", kind = kid.kind, home = kid.home, family = Words[kid.home] or (Words.TEXT and Words.TEXT[kid.home]), number = home.number, colour = home.colour, place = Words[home.place] or (Words.TEXT and Words.TEXT[home.place]), wet = home.wet })
	if not fs.isFile(SRC .. "/client/Folk/Kids/" .. spec[1] .. ".luau") then
		continue
	end
	local K = req(node(SRC .. "/client/Folk/Kids/" .. spec[1]))
	local look = spec[2]
	local jobs, rig, list = K.jobs(look), K.rig, {}
	local LEG = R.CFrame.Angles(if STAND then 0 else 1.18, 0, 0)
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
				put(list, part, body * cf(rig.leg.x * s, 0, if STAND then 0 else -(rig.sitOut or 0.3)) * LEG * R.CFrame.Angles(0, -s * (if STAND then 0.04 else 0.16), s * 0.1), "leg")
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
	local okc, cap = pcall(Dress.cap, kid.home, rig.capBall)
	if okc then put(list, cap, head * rig.cap, "cap", rig.capSize or 1) end
	result[id] = { hip = rig.hip, parts = list }
end


fs.writeFile(OUT, "window.CAST=" .. serde.encode("json", { kids = result, info = info }))
print(#info, "kids")
