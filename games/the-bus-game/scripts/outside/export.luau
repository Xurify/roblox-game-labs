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
local function fake(b, o)
	local at = {}
	local P = {
		geo = { p = b.p, c = b.c, f = b.f },
		Name = o and o.name or "x",
		smooth = o and o.smooth or 35,
		mat = o and tostring(o.material) or "",
	}
	function P:SetAttribute(k, v)
		at[k] = v
	end
	function P:GetAttribute(k)
		return at[k]
	end
	function P:IsA()
		return false
	end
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
		CFrame = R.CFrame,
		Color3 = R.Color3,
		Enum = R.Enum,
		Instance = R.Instance,
		UDim2 = R.UDim2,
		ColorSequence = R.ColorSequence,
		NumberSequence = R.NumberSequence,
		task = task,
		workspace = any,
		Content = any,
		tick = os.clock,
		NumberRange = R.NumberRange,
		Random = any,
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
				put(list, part, body * cf(rig.leg.x * s, 0, 0), "leg")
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
	local ok, part = pcall(Dress.cap, "fam_01", rig.capBall)
	if ok then
		put(list, part, head * rig.cap, "cap", rig.capSize or 1)
	else
		print("cap", part)
	end
	local tris = 0
	for _, x in list do
		tris += #x.f / 3
	end
	print(spec[1], #list, "parts", tris, "tris")
	result[string.lower(spec[1])] = { parts = list, head = { head.X, head.Y, head.Z } }
end
fs.writeFile(OUT, serde.encode("json", result))
