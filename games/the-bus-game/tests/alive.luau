--!nocheck
--[[ The real figures of the game, alive in a test: Folk and Pose run here second by second, with stand-ins for the engine from
scripts/outside/live.luau (everything there up to its SCENES).
  local alive = require("./alive")("src")
  alive.Folk, alive.new(kind, look, { home, grown, bowl })   alive.pass({ figure }, seconds, each?)   alive.sit(figure, seat)
  alive.points(figure, fn, only?)     fn(point in the world, joint, name of the part) for every corner of every mesh that shows
  alive.req("client/Bus/Belts")       any module of the game ]]
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
return function(src: string): any
	local text = fs.readFile("scripts/outside/live.luau")
	local head = string.match(text, "^(.-)\n[^\n]*SCENES\n")
	return luau.load(head .. "\n" .. [==[
local A = { Folk = Folk, R = R, camera = CAMERA, parts = parts, pass = pass, obj = obj }
function A.req(path) return req(node(SRC .. "/" .. path)) end
function A.new(kind, look, o) return Folk.new(PARENT, kind, look, o) end
function A.sit(f, seat) f:sit(seat, true) end
function A.points(f, fn, only)
	for _, p in f.pieces do
		local part = p.part
		if p.on and part.geo and part.CFrame and (not only or only[p.joint]) then
			local k = part.Size / part.full
			for _, q in part.geo.p do fn(part.CFrame * ((q - part.mid) * k), p.joint, part.Name) end
		end
	end
end
return A]==], {
		debugName = "alive",
		environment = setmetatable({
			require = function(n)
				return if n == "@lune/process" then { args = { src, "" }, env = process.env } else require(n)
			end,
		}, { __index = getfenv() }),
	})()
end
