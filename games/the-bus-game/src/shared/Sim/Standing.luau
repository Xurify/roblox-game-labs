--!strict
--[[ Standing: the place where the broken bus stands, until it drives again. In the air a street comes up under it (SkyWay.raise),
and that needs a road to lay it into. Who joins a friend hears of the breakdown before their road is there, and on a slow
device the old landscape may still be on the screen: so the road asks here again whenever a new landscape opens.
  Standing.new()
  s:ask(dist?, open) -> dist?   the bus broke down there, nil = it drives. Gives dist back when it can be done at once
  s:opened() -> dist?           a new landscape is there and still empty: lay it with the street already in it
  s:left()                      a new leg begins: what was on the old one does not count any more ]]
local Standing = {}
Standing.__index = Standing
export type Standing = typeof(setmetatable({} :: { dist: number? }, Standing))

function Standing.new(): Standing
	return setmetatable({ dist = nil :: number? }, Standing)
end
function Standing.ask(self: Standing, dist: number?, open: boolean): number?
	self.dist = dist
	return if open then dist else nil
end
function Standing.opened(self: Standing): number?
	return self.dist
end
function Standing.left(self: Standing)
	self.dist = nil
end

return Standing
