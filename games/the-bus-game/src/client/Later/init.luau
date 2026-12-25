--!strict
--[[ Later: what came to the game last, each in a file of its own, so that Ride stays as it is.
  Later.hear[topic](d)       Ride adds these to its own
  Later.start(deps)          deps = { kit, crew, bus, road, me, laugh, signs = () -> signs, friend = (user) -> figure?, state = () -> state }
  Later.set(state, plan)     a whole state came
  Later.road(leg)            the road has got a new leg
  Later.step(dt)
  Later.offers(add, item) -> true: nothing else can be done now
  Later.who(by) -> model?    who says a line, when it is one of ours ]]
local Cockpit = require(script.Cockpit)
local Copycat = require(script.Copycat)
local Roof = require(script.Roof)
local Sun = require(script.Sun)

local Later = { hear = {} :: { [string]: (any) -> () } }
local deps: any = nil
local copycat: any = nil
local cockpit: any = nil
local sun: any = nil
local roof: any = nil

function Later.start(o: any)
	deps = o
	copycat, cockpit, sun, roof = Copycat.new(o), Cockpit.new(o), Sun.new(o), Roof.new(o)
end
function Later.set(state: any, plan: any)
	if copycat then
		copycat:set(state.copycat)
		cockpit:set(state)
		roof:set(state, plan)
	end
end
-- the board itself is drawn by Panel, which hears the same message
function Later.panel(d: any)
	if cockpit then
		cockpit:panel(d)
	end
end
-- the road of this leg lies there: what is on it
function Later.road(leg: any)
	if sun then
		sun:lay(leg)
		roof:road()
	end
end
function Later.hear.splash(d)
	sun:splash(d)
end
function Later.hear.clouds(_)
	-- Ride dims the light and Storm comes back by itself (state.sunny)
	deps.kit.sound("thunder_far", Vector3.new(30, 40, 70))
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
function Later.hear.roof(d)
	roof:hear(d)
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
		roof:step(dt)
	end
end
function Later.offers(add: any, item: string?): boolean
	return copycat ~= nil and copycat:offers(add, deps.state(), item)
end
function Later.who(by: any): any
	return if by == "copycat" and copycat then copycat:model() else nil
end

return Later
