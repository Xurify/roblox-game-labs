--!nocheck
-- something has worked loose on the roof: from behind, at the window, through the hatch, and back beside the door
return function(e)
	local v3, cf = e.v3, e.cf
	local Roof = e.client("Later/Roof")
	local function scene(what, step, left, k, still)
		local at = #e.kit.parts
		local self = Roof.new({ kit = { parent = e.WORLD, sound = function() end } })
		self:build()
		self.x, self.t, self.knock, self.open = { what = what, step = step, side = 1, left = left }, 10.05, if still then 0 else 10, k
		self:draw()
		return function()
			for i = at + 1, #e.kit.parts do
				e.kit.parts[i].gone = true
			end
		end
	end
	local clear = scene("case", "loose", 14, 1)
	e.shot("roof-behind", v3(25, 19, 30), v3(4, 11, 12), 48)
	e.shot("roof-window", v3(-4.5, 5.6, 14.5), v3(9, 7.2, 10), 62)
	e.shot("roof-hatch", v3(-3.5, 5.2, 13), v3(0.2, 11, 17.7), 62)
	clear()
	clear = scene("parcel", "loose", 5, 1, true)
	e.shot("roof-parcel", v3(25, 19, 30), v3(4, 11, 12), 48)
	clear()
	clear = scene("ladder", "loose", 9, 1, true)
	e.shot("roof-ladder", v3(25, 19, 30), v3(4, 11, 12), 48)
	clear()
	clear = scene("case", "back", 0, 0)
	e.shot("roof-back", v3(0.5, 5.4, -7), v3(6.6, 1.2, -13), 62)
	clear()
end
