--!nocheck
-- Nothing of a kid with a fish bowl may touch the glass or the cap: fins are small and stay in the water.
-- The models are client files, so they run here with stand-ins for the engine. Every kid made with Fins.kid is measured.
local fs, luau, R = require("@lune/fs"), require("@lune/luau"), require("@lune/roblox")
local SRC = "src"
local GLASS, MIDDLE, ROOM = 0.92, R.Vector3.new(0, 0.66, -0.02), 0.05 -- as in Folk/Fins
local CAP = 1.42

local any
any = setmetatable({}, {
	__index = function()
		return any
	end,
	__call = function()
		return any
	end,
})
local function node(path)
	return setmetatable({ path = path }, {
		__index = function(t, k)
			if k == "Parent" then
				return node(string.match(t.path, "^(.*)/[^/]+$"))
			elseif k == "WaitForChild" or k == "FindFirstChild" then
				return function(_, name)
					return node(t.path .. "/" .. name)
				end
			end
			return node(t.path .. "/" .. k)
		end,
	})
end
local loaded = {}
local function load(n)
	local path = n.path
	if loaded[path] then
		return loaded[path]
	end
	if string.find(path, "Kit/Pace$") then
		loaded[path] = { rest = function() end }
		return loaded[path]
	end
	local file = path .. ".luau"
	if not fs.isFile(file) then
		file = path .. "/init.luau"
	end
	local shared = node(SRC .. "/shared")
	loaded[path] = luau.load(fs.readFile(file), {
		debugName = path,
		environment = {
			script = node(path),
			require = load,
			game = {
				GetService = function(_, name)
					return if name == "ReplicatedStorage"
						then {
							Shared = shared,
							WaitForChild = function()
								return shared
							end,
						}
						else any
				end,
			},
			workspace = any,
			task = any,
			Content = any,
			Instance = any,
			Vector3 = R.Vector3,
			Vector2 = R.Vector2,
			CFrame = R.CFrame,
			Color3 = R.Color3,
			Enum = R.Enum,
			Random = {
				new = function()
					return any
				end,
			},
			NumberRange = R.NumberRange,
			NumberSequence = R.NumberSequence,
			NumberSequenceKeypoint = R.NumberSequenceKeypoint,
			ColorSequence = R.ColorSequence,
			ColorSequenceKeypoint = R.ColorSequenceKeypoint,
			tick = os.clock,
		},
	})()
	return loaded[path]
end

return function(t: any)
	for _, file in fs.readDir(SRC .. "/client/Folk/Kids") do
		local path = SRC .. "/client/Folk/Kids/" .. file
		if string.find(fs.readFile(path), "Fins.kid(", 1, true) then
			t.test(`{file}: fins stay inside the bowl and below the cap`, function()
				local kid = load(node((string.gsub(path, "%.luau$", ""))))
				local function inside(what, mesh, at)
					local far, top = 0, 0
					for _, p in mesh.p do
						local q = at * p
						far, top = math.max(far, (q - MIDDLE).Magnitude), math.max(top, q.Y)
					end
					local free = far <= GLASS - ROOM and top <= CAP - ROOM
					t.eq(if free then "" else string.format("%s reaches %.2f, top %.2f", what, far, top), "")
				end
				for look = 1, #kid.FUR do
					local colours = kid.coat(look)
					for _, extra in { "none", "glasses", "bow" } do
						inside("head with " .. extra, kid.head(colours, extra), R.CFrame.new())
					end
					for name, side in { finL = -1, finR = 1 } do
						for _, swing in { -0.3, 0, 0.3 } do
							inside(name, kid.fin(colours, side), kid.rig.dangle[name].at * R.CFrame.Angles(swing, 0, 0))
						end
					end
				end
			end)
		end
	end
	-- Lana, the only animal of the land with a bowl, full of air (Folk/Bowl). Only her whiskers may come near the glass
	t.test("Lana's folded ears stay inside her bowl and below the cap", function()
		local Hare = load(node(SRC .. "/client/Folk/Kids/Hare"))
		local far, top = {}, 0
		for _, side in { -1, 1 } do
			local mesh, most = Hare.lop(56 * 7 + 3, side), 0
			for _, p in mesh.p do
				most, top = math.max(most, (p - MIDDLE).Magnitude), math.max(top, p.Y)
			end
			table.insert(far, most)
		end
		local free = math.max(far[1], far[2]) <= GLASS - ROOM and top <= CAP - ROOM
		t.eq(if free then "" else string.format("ears reach %.3f and %.3f, top %.2f", far[1], far[2], top), "")
	end)
end
