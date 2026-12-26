--!nocheck
--[[ Kids and grown-ups side by side, without Studio. Grew out of `export.luau` on docs/bus-checklist; new here: any look, any
house, grown-ups, faces (laughing, asleep, scared), how much water is in a bowl, and the mesh of a door sign.
  lune run scripts/outside/figures "$PWD/src" out.js shark:374:fam_16 shark:1:fam_16:grown goldfish:1:fam_10::nap:2
  = kind : look : house : grown? : face (smile, joy, nap, laugh, wavy ...) : water (3 full)
Then `node scripts/outside/figures.mjs out.js shots.json` takes the pictures. Missing: knit, light and movement of the game. ]]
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
		Size = R.Vector3.one, -- only what somebody multiplies it with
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
local cf, v3, ang = R.CFrame.new, R.Vector3.new, R.CFrame.Angles
local FACE = { joy = "laugh", nap = "small" }
local result = {}
local function put(list, part, at, group, k)
	if not part or not part.geo then
		return
	end
	local g, pos, col = part.geo, {}, {}
	for i, p in g.p do
		local q = at * (p * part.Size.X * (k or 1))
		for _, x in { q.X, q.Y, q.Z } do
			table.insert(pos, math.round(x * 1000))
		end
		local c = g.c[i]
		for _, x in { c.R, c.G, c.B } do
			table.insert(col, math.clamp(math.round(x * 255), 0, 255))
		end
	end
	table.insert(
		list,
		{ group = group, name = part.Name, smooth = part.smooth, t = part.Transparency or 0, p = pos, c = col, f = g.f }
	)
end
local Dress = req(node(SRC .. "/client/Folk/Dress"))
local KIDS, GROWN = {}, {}
for _, name in fs.readDir(SRC .. "/client/Folk/Kids") do
	local k = req(node(SRC .. "/client/Folk/Kids/" .. string.gsub(name, "%.luau$", "")))
	KIDS[k.kind] = k
end
for _, k in req(node(SRC .. "/client/Folk/Grown/Parents")) do
	GROWN[k.kind] = k
end
-- Benno in disguise: trainee:1 to trainee:5. Arthur Cole: heron:1, the false one heron:2 to heron:4
for _, file in { "Trainee", "Boss" } do
	for _, k in req(node(SRC .. "/client/Folk/Grown/" .. file)) do
		KIDS[k.kind] = k
	end
end
for n = 3, #process.args do
	local a = string.split(process.args[n], ":")
	local kind, look, home = a[1], tonumber(a[2]) or 1, a[3] or ""
	local grown, face, water = a[4] == "grown", a[5] or "smile", tonumber(a[6]) or 3
	local K = if grown then GROWN[kind] else KIDS[kind]
	look = (look - 1) % K.looks + 1
	home = if home == "" then nil else home
	local before = kind == "trainee" and (look == 2 or look == 5) -- both paws in front, with something in them
	local jobs, rig, list = K.jobs(look, { home = home, grown = grown }), K.rig, {}
	local body = cf(0, rig.hip, 0)
	local head = body * cf(rig.neck)
	local e = rig.eyes
	local shut = face == "joy" or face == "nap"
	local J = {}
	if kind == "heron" then
		-- both arms in front: a neck of many pieces, a board and a pencil go where the game puts them
		local function arm(s)
			local a = body * cf(rig.shoulder.X * s, rig.shoulder.Y, rig.shoulder.Z) * ang(0.35, 0, s * 0.12)
			return a, a * cf(0, -rig.arm, 0) * ang(1.1, 0, -s * 0.2)
		end
		J.body, J.head = body, head
		J.armL, J.foreL = arm(-1)
		J.armR, J.foreR = arm(1)
		K.after({ J = J })
	end
	for name, job in jobs do
		local j = string.split(name, "_")[1]
		if string.find(name, "%d$") and tonumber(string.sub(name, -1)) ~= water and string.find(name, "^head_") then
			continue
		end
		local ok, part = pcall(job.make)
		if not ok then
			print("  !", kind, name, part)
			continue
		end
		if J[j] and j ~= "head" and j ~= "body" then
			put(list, part, J[j], j)
		elseif J.armL and (j == "arm" or j == "fore") then
			put(list, part, J[j .. "L"], j)
			put(list, part, J[j .. "R"], j)
		elseif j == "jaw" then
			put(list, part, head * rig.jaw, j)
		elseif j == "head" then
			put(list, part, head, name)
		elseif j == "body" then
			put(list, part, body, name)
		elseif j == "eyes" or j == "iris" then
			put(list, if shut then nil else part, head * cf(0, e.y, e.z), j)
		elseif j == "joy" or j == "nap" then
			put(list, if j == face then part else nil, head * cf(0, e.y, e.z), j)
		elseif j == "brow" then
			for s = -1, 1, 2 do
				put(list, part, head * cf(rig.brow.X * s, rig.brow.Y, rig.brow.Z) * ang(0, -s * e.turn, -s * 0.14), j)
			end
		elseif j == "arm" or j == "fore" then
			for s = -1, 1, 2 do
				local at = body * cf(rig.shoulder.X * s, rig.shoulder.Y, rig.shoulder.Z)
					* (if before then ang(0.75, 0, s * 0.12) else ang(0.12, 0, s * 0.42))
				put(
					list,
					part,
					if j == "arm" then at else at * cf(0, -rig.arm, 0) * ang(if before then 0.95 else 0.5, 0, -s * 0.15),
					j
				)
			end
		elseif j == "wheel" then
			put(list, part, body * cf(0, 0.42, -0.8) * ang(-0.25, 0, 0), j)
		elseif j == "board" then
			put(list, part, body * cf(-0.32, 0.42, -0.66) * ang(-0.6, -0.15, 0) * ang(0, math.pi, 0), j)
		elseif j == "crayon" then
			put(list, part, body * cf(0.34, 0.4, -0.66) * ang(0.7, 0, 0.4), j)
		elseif j == "leg" or j == "shin" then
			for s = -1, 1, 2 do
				put(list, part, body * cf(rig.leg.x * s, if j == "shin" then -rig.leg.long else 0, 0), j)
			end
		elseif j == "tooth" then
			put(list, part, head * K.toothAt(FACE[face] or face), j)
		elseif j == "bag" then
			put(list, part, body * rig.bag, j)
		elseif rig.dangle and rig.dangle[j] then
			local d = rig.dangle[j]
			put(list, part, (if d.parent == "head" then head else body) * d.at, j)
		end
	end
	local make = K.mouths and K.mouths[FACE[face] or face]
	if make then
		put(list, make(), head * cf(rig.mouth), "mouth")
	end
	if rig.cap then
		put(list, Dress.cap(home, rig.capBall), head * rig.cap, "cap", rig.capSize or 1)
	end
	local tris = 0
	for _, x in list do
		tris += #x.f / 3
	end
	print(process.args[n], #list, "parts", tris, "tris")
	table.insert(result, { id = process.args[n], parts = list, head = head.Position.Y })
end
fs.writeFile(OUT, "window.FIGURES=" .. serde.encode("json", result))
