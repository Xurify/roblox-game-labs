--!nocheck
--[[ Pictures of docs/kyuti-story.md without Studio: the real places, figures and things, built by the game's own code.
  lune run scripts/outside/kyuti "$PWD/src" out.js dock ship ...      (the names are at the bottom; without one: all)
  node scripts/outside/figures.mjs out.js scripts/outside/kyuti.json <folder of three.min.js> <folder for the pictures>
The stand-ins for the engine are those of live.luau: everything there up to its SCENES. ]]
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local SRC, OUT = process.args[1], process.args[2]
local here = SRC .. "/../scripts/outside/"
local head = string.match(fs.readFile(here .. "live.luau"), "^(.-)\n[^\n]*SCENES\n") :: string
local wants = {}
for i = 3, #process.args do
	wants[process.args[i]] = true
end
local scenes = [==[
local KIT = { folk = Folk, parent = PARENT, sound = function() end, ask = function() end }
local function push(list, part, frame, group)
	local g, pos, col, full = part.geo, {}, {}, part.full
	local k = part.Size / v3(math.max(full.X, 1e-4), math.max(full.Y, 1e-4), math.max(full.Z, 1e-4)) -- (water is flat)
	for i, q in g.p do
		local w = frame * ((q - part.mid) * k)
		for _, x in { w.X, w.Y, w.Z } do
			table.insert(pos, math.round(x * 1000))
		end
		for _, x in { g.c[i].R, g.c[i].G, g.c[i].B } do
			table.insert(col, math.clamp(math.round(x * 255), 0, 255))
		end
	end
	local glow = part.Material == R.Enum.Material.Neon
	table.insert(list, { group = if glow then "glow" else group, name = part.Name, smooth = part.smooth, t = part.Transparency or 0, p = pos, c = col, f = g.f })
end
-- models and figures together, seen from `eye`: the camera of the page stands where +Z of this frame is
function scene(id, eye, models, figures)
	local list, to = {}, eye:Inverse()
	local want = {}
	for _, m in models do
		want[m] = true
	end
	for _, p in parts do
		if p.geo and p.Parent and want[p.Parent] and not p.gone then
			push(list, p, to * p.CFrame, "place")
		end
	end
	for _, f in figures do
		for _, p in f.pieces do
			if p.on and p.part.geo and p.part.CFrame then
				push(list, p.part, to * p.part.CFrame, p.joint)
			end
		end
	end
	table.insert(result, { id = id, parts = list })
end
KYUTI = { pass = pass, KIT = KIT, PARENT = PARENT, Folk = Folk, req = req, node = node, SRC = SRC, scene = scene, R = R, result = result, OUT = OUT, WANTS = WANTS, serde = serde, fs = fs, task = task }
]==]
local env = { WANTS = wants }
luau.load(head .. "\n" .. scenes .. "\n" .. fs.readFile(here .. "kyuti_scenes.luau"), {
	debugName = "kyuti",
	environment = setmetatable(env, { __index = getfenv() }),
})()
