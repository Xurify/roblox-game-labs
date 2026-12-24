--!strict
-- What the play-test routes in lab may look at. The game itself never reads it.
local Watch = {
	state = "boot", -- title, play, town, over
	beats = {} :: { { what: string, detail: any, t: number } },
	body = nil :: any,
	round = nil :: any,
	prompt = nil :: any,
	eye = nil :: any,
}
function Watch.beat(what: string, detail: any?)
	table.insert(Watch.beats, { what = what, detail = detail, t = os.clock() })
end
-- until the world is painted and sculpted
function Watch.wait()
	local Make = require(script.Parent.Kit.Make)
	local t = os.clock()
	while Make.progress < 1 and os.clock() - t < 150 do
		task.wait(0.1)
	end
end

return Watch
