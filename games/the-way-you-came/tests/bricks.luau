--!nocheck
-- The real builders of the house (src/client/House), run without Studio: every part they make, as plain boxes.
--   Bricks.house(night) -> { Brick }     Build.new, Front.new, the wardrobes and the gate
--   Bricks.fights(list) -> { Fight }     faces of two boxes that lie in the same plane, look the same way, overlap and can be
--                                        seen. The picture card cannot decide which one is in front: they flicker
-- Carved furniture (meshes) is left out: only parts are looked at.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Night = require("../src/shared/Sim/Night")

local Bricks = {}
local V3, CF = roblox.Vector3, roblox.CFrame

-- ---------------------------------------------------------------- an Instance that only remembers
local all = {}
local Meta = {}
local methods = {}
local function new(class)
	local o = { kids = {}, ClassName = class, at = {} }
	if class == "Part" or class == "MeshPart" then
		o.Size, o.CFrame, o.Transparency = V3.new(1, 1, 1), CF.new(), 0
		o.Color = roblox.Color3.new(1, 1, 1)
		table.insert(all, o)
	end
	return setmetatable(o, Meta)
end
function Meta.__index(o, k)
	if k == "Position" then
		return o.CFrame.Position
	elseif k == "Parent" then
		return rawget(o, "up")
	end
	return methods[k]
end
function Meta.__newindex(o, k, v)
	if k == "Parent" then
		rawset(o, "up", v)
		if v and rawget(v, "kids") then
			table.insert(v.kids, o)
		end
	else
		rawset(o, k, v)
	end
end
function methods.Destroy(o)
	rawset(o, "dead", true)
	for _, k in o.kids do
		k:Destroy()
	end
end
function methods.ClearAllChildren(o)
	for _, k in o.kids do
		k:Destroy()
	end
end
function methods.IsA(o, c)
	return o.ClassName == c or (c == "BasePart" and rawget(o, "Size") ~= nil)
end
function methods.SetAttribute(o, k, v)
	o.at[k] = v
end
function methods.GetAttribute(o, k)
	return o.at[k] or (if k == "Offset" then V3.zero else nil)
end
function methods.FindFirstChildOfClass(o, c)
	for _, k in o.kids do
		if k.ClassName == c then
			return k
		end
	end
	return nil
end
function methods.FindFirstChild()
	return nil
end
function methods.PivotTo(o, to)
	local main = o.PrimaryPart
	local was = main.CFrame * main.PivotOffset
	for _, k in o.kids do
		k.CFrame = to * was:Inverse() * k.CFrame
	end
end

-- ---------------------------------------------------------------- the scripts, with stand-ins for what is carved or painted
local nothing
nothing = setmetatable({}, {
	__index = function()
		return function()
			return nil
		end
	end,
})
local function dummy()
	return new("Model")
end
local loaded = {}
local fake = {
	Patterns = nothing,
	Mesh = setmetatable({
		all = function()
			return {}
		end,
	}, { __index = nothing }),
	Person = nothing,
	Sewing = nothing,
	Doll = { paints = { pine = { wood = roblox.Color3.new() } } },
	Furniture = {
		place = function() end,
		fit = function() end,
		curtains = function() end,
		shade = function() end,
		lamp = function()
			return dummy(), { Position = V3.zero }, new("Model")
		end,
		frame = function()
			return setmetatable({ up = dummy() }, Meta)
		end,
	},
}
local load_
local function node(path)
	return setmetatable({ path = path }, {
		__index = function(_, k)
			if k == "Parent" then
				return node((path:gsub("/[^/]+$", "")))
			end
			return node(path .. "/" .. k)
		end,
	})
end
local env = {
	game = {
		GetService = function(_, name)
			if name == "ReplicatedStorage" then
				return {
					WaitForChild = function()
						return node("src/shared")
					end,
				}
			end
			return nothing
		end,
	},
	Instance = { new = new },
	task = { wait = function() end, spawn = function() end, delay = function() end },
	Vector3 = V3,
	Vector2 = roblox.Vector2,
	CFrame = CF,
	Color3 = roblox.Color3,
	Enum = roblox.Enum,
	UDim = roblox.UDim,
	UDim2 = roblox.UDim2,
	ColorSequence = roblox.ColorSequence,
	NumberSequence = roblox.NumberSequence,
	NumberRange = roblox.NumberRange,
	Random = {
		new = function()
			return {
				NextNumber = function(_, a, b)
					return ((a or 0) + (b or 1)) / 2
				end,
			}
		end,
	},
}
for _, k in
	{
		"math",
		"string",
		"table",
		"os",
		"setmetatable",
		"pcall",
		"tostring",
		"tonumber",
		"type",
		"typeof",
		"next",
		"error",
		"assert",
		"warn",
		"print",
		"ipairs",
		"pairs",
		"select",
		"rawget",
		"rawset",
		"bit32",
		"buffer",
		"utf8",
		"vector",
		"unpack",
	}
do
	env[k] = ({
		math = math,
		string = string,
		table = table,
		os = os,
		setmetatable = setmetatable,
		pcall = pcall,
		tostring = tostring,
		tonumber = tonumber,
		type = type,
		typeof = typeof,
		next = next,
		error = error,
		assert = assert,
		warn = warn,
		print = print,
		ipairs = ipairs,
		pairs = pairs,
		select = select,
		rawget = rawget,
		rawset = rawset,
		bit32 = bit32,
		buffer = buffer,
		utf8 = utf8,
		vector = vector,
		unpack = unpack,
	})[k]
end
function load_(at)
	local path = at.path
	local name = path:match("[^/]+$")
	if fake[name] then
		return fake[name]
	end
	if loaded[path] == nil then
		local mine = table.clone(env)
		mine.script, mine.require = node(path), load_
		-- shared modules require each other by strings: those are the real ones
		if path:find("^src/shared") then
			loaded[path] = require("../" .. path)
		else
			loaded[path] = luau.load(fs.readFile(path .. ".luau"), { debugName = path, environment = mine })()
		end
	end
	return loaded[path]
end

function Bricks.module(path)
	return load_(node(path))
end

function Bricks.house(night)
	all = {}
	local plan = if type(night) == "number" then Night.make(night) else night
	local into = new("Folder")
	local built = Bricks.module("src/client/House/Build").new({ house = plan, origin = V3.zero }, into)
	Bricks.module("src/client/House/Front").new(into, V3.zero, plan.start.x, { mood = built.mood, rooms = plan.rooms })
	for _, w in plan.wardrobes do
		Bricks.module("src/client/House/Wardrobe").new(into, V3.zero, w, roblox.Color3.new(), 0)
	end
	Bricks.module("src/client/House/Things").gate(into, V3.zero, plan, function()
		return 0
	end)
	local out = {}
	for _, p in all do
		local shape = rawget(p, "Shape")
		if p.Size == V3.one then
			continue -- stands in for something carved
		end
		if
			not rawget(p, "dead") and p.up and (not shape or shape == roblox.Enum.PartType.Block) and #p.kids == 0
			or (p.up and p.kids[1] and p.kids[1].ClassName ~= "SpecialMesh")
		then
			table.insert(out, p)
		end
	end
	return out, plan
end

local function axis(c, i)
	return if i == 1 then c.RightVector elseif i == 2 then c.UpVector else -c.LookVector
end
local function key(n, d)
	return `{math.round(n.X * 200)}:{math.round(n.Y * 200)}:{math.round(n.Z * 200)}:{d}`
end

function Bricks.fights(list, least)
	local cells, planes = {}, {}
	local faces = {}
	for id, p in list do
		if p.Transparency >= 0.99 then
			continue
		end
		local size = { p.Size.X, p.Size.Y, p.Size.Z }
		local at = p.CFrame.Position
		local r = p.Size.Magnitude / 2
		-- where it is, to find what covers a face
		for x = (at.X - r) // 12, (at.X + r) // 12 do
			for z = (at.Z - r) // 12, (at.Z + r) // 12 do
				local k = x * 10000 + z
				cells[k] = cells[k] or {}
				table.insert(cells[k], p)
			end
		end
		for i = 1, 3 do
			local n = axis(p.CFrame, i)
			for s = -1, 1, 2 do
				local m = n * s
				local mid = at + m * (size[i] / 2)
				local d = mid:Dot(m)
				local a, b = i % 3 + 1, (i + 1) % 3 + 1
				local f = {
					p = p,
					id = id,
					n = m,
					mid = mid,
					d = d,
					u = axis(p.CFrame, a),
					v = axis(p.CFrame, b),
					a = size[a] / 2,
					b = size[b] / 2,
				}
				table.insert(faces, f)
				local k = key(m, math.round(d * 50))
				planes[k] = planes[k] or {}
				table.insert(planes[k], f)
			end
		end
	end
	local function covered(at, one, two)
		for _, p in cells[(at.X // 12) * 10000 + at.Z // 12] or {} do
			if p ~= one and p ~= two then
				local q = p.CFrame:PointToObjectSpace(at)
				if math.abs(q.X) < p.Size.X / 2 and math.abs(q.Y) < p.Size.Y / 2 and math.abs(q.Z) < p.Size.Z / 2 then
					return true
				end
			end
		end
		return false
	end
	local out = {}
	for _, f in faces do
		for step = -1, 1 do
			for _, g in planes[key(f.n, math.round(f.d * 50) + step)] or {} do
				if g.id <= f.id or math.abs(g.d - f.d) > 0.01 then
					continue
				end
				local c = g.mid - f.mid
				local cu, cv = c:Dot(f.u), c:Dot(f.v)
				local gu = math.abs(g.u:Dot(f.u)) * g.a + math.abs(g.v:Dot(f.u)) * g.b
				local gv = math.abs(g.u:Dot(f.v)) * g.a + math.abs(g.v:Dot(f.v)) * g.b
				local u0, u1 = math.max(-f.a, cu - gu), math.min(f.a, cu + gu)
				local v0, v1 = math.max(-f.b, cv - gv), math.min(f.b, cv + gv)
				if u1 - u0 < 0.03 or v1 - v0 < 0.03 or (u1 - u0) * (v1 - v0) < (least or 0.004) then
					continue
				end
				local open = nil
				for i = 1, 5 do
					for j = 1, 5 do
						local q = f.mid
							+ f.u * (u0 + (u1 - u0) * (i - 0.5) / 5)
							+ f.v * (v0 + (v1 - v0) * (j - 0.5) / 5)
						if not open and not covered(q + f.n * 0.015, f.p, g.p) then
							open = q
						end
					end
				end
				if open then
					table.insert(out, { a = f.p, b = g.p, n = f.n, at = open, w = u1 - u0, h = v1 - v0 })
				end
			end
		end
	end
	return out
end

return Bricks
