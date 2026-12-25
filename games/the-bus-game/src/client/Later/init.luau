--!strict
--[[ Later: what came to the game last, each in a file of its own, so that Ride stays as it is.
  Later.hear[topic](d)       Ride adds these to its own
  Later.start(deps)          deps = { kit, crew, bus, road, me, signs = () -> signs, friend = (user) -> figure?, state = () -> state }
  Later.set(state, plan)     a whole state came
  Later.step(dt)
  Later.offers(add, item) -> true: nothing else can be done now
  Later.who(by) -> model?    who says a line, when it is one of ours ]]
local Cockpit = require(script.Cockpit)
local Copycat = require(script.Copycat)

local Later = { hear = {} :: { [string]: (any) -> () } }
local deps: any = nil
local copycat: any = nil
local cockpit: any = nil

function Later.start(o: any)
	deps = o
	copycat, cockpit = Copycat.new(o), Cockpit.new(o)
end
function Later.set(state: any, _: any)
	if copycat then
		copycat:set(state.copycat)
		cockpit:set(state)
	end
end
-- the board itself is drawn by Panel, which hears the same message
function Later.panel(d: any)
	if cockpit then
		cockpit:panel(d)
	end
end
function Later.hear.dim(d)
	cockpit:dim(d.on)
end
function Later.hear.screen(d)
	cockpit:screen(d.k, d.splash)
end
function Later.hear.runner(d)
	cockpit:runner(d)
end
function Later.hear.copycat(d)
	if copycat then
		copycat:hear(d)
	end
end
function Later.step(dt: number)
	if copycat then
		copycat:step(dt)
		cockpit:step(dt)
	end
end
function Later.offers(add: any, item: string?): boolean
	return copycat ~= nil and copycat:offers(add, deps.state(), item)
end
function Later.who(by: any): any
	return if by == "copycat" and copycat then copycat:model() else nil
end

return Later
