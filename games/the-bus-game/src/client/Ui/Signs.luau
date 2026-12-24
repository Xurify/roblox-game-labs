--!strict
--[[ Signs: everything that is drawn or written (docs/contract.md, part 7). Made of paper, enamel, felt, brass, chalk: docs/look.md.
  local s = Signs.new(kit)
In the world
  s:card(card) -> Model                1.6 x 1 studs. alive: the photograph waves
  s:route(plan, state)  s:lead(by)     the strip over the windscreen
  s:want(figure, want?, gave?)  s:doubt(figure, on)  s:paw(at, stripe)
  s:price(item, at) -> tag             tag:set(item), tag:remove(). item = { id, price, own, can }
On the screen
  s:read(card?)                        large while you look at somebody
  s:bubble(line, by, words?)  s:radio(line, words?)   ids from copy.md
  s:log(pages?)                        the log book, nil shuts it
  s:caught(left?, need, done)          nil: out of the storm, or over
  s:ticket(data, done)  s:over(data, done)            done() / done("stage" | "workshop")
  s:title(done, reached?)  s:stages(reached, done)  s:coat(now, taken, done)
  s:board(sheet?, o)                   "pause" "settings" "leave" "lost" "save": the clipboard of the driver
  s:pay(pay, at)  s:coins(n, show)
  s:job(job, item?) -> icon, word      for the badge of kit.use
  s:step(dt, drive?)                   drive = the newest { dist, speed, x, lead }
  s:clear()                            a new trip: nothing old hangs around ]]
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local Words = require(ReplicatedStorage.Shared.Words)
local Board = require(script.Parent.Board)
local Card = require(script.Parent.Card)
local Coat = require(script.Parent.Coat)
local Jobs = require(script.Parent.Jobs)
local Log = require(script.Parent.Log)
local Machine = require(script.Parent.Machine)
local Move = require(script.Parent.Move)
local Over = require(script.Parent.Over)
local Price = require(script.Parent.Price)
local Route = require(script.Parent.Route)
local Shelf = require(script.Parent.Shelf)
local Start = require(script.Parent.Start)
local Stock = require(script.Parent.Stock)
local Storm = require(script.Parent.Storm)
local Talk = require(script.Parent.Talk)
local Trip = require(script.Parent.Trip)

local Signs = {}
Signs.__index = Signs
Signs.PLAN = 2

export type Signs = typeof(setmetatable({} :: { kit: any, gui: ScreenGui, strip: any, trip: number }, Signs))

local layer: ScreenGui? = nil
local function gui(): ScreenGui
	local have = layer
	if have then
		return have
	end
	Stock.fill()
	Shelf.fill()
	local g = Instance.new("ScreenGui")
	g.Name = "Signs"
	g.IgnoreGuiInset = true
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.DisplayOrder = 3
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	layer = g
	Move.fit()
	-- the lowest first
	Talk.build(g)
	Card.build(g)
	Storm.build(g)
	Trip.build(g)
	Coat.build(g)
	Start.build(g)
	Log.build(g)
	Board.build(g)
	return g
end

function Signs.new(kit: any): Signs
	local s = setmetatable({ kit = kit, gui = gui(), strip = nil :: any, trip = 1 }, Signs)
	if kit.sound then
		-- the pieces ask for "ui_..." and "signs_..."
		Move.sound = function(name: string, volume: number?)
			kit.sound(name, nil, volume)
		end
	end
	s.strip = Route.new(kit.parent, BusPlan.ROUTE)
	return s
end

-- ---------------------------------------------------------------- in the world
function Signs.card(self: Signs, card: TripTypes.Card): Model
	return Card.model(card, self.trip)
end
function Signs.route(self: Signs, plan: TripTypes.Plan?, state: TripTypes.State)
	if plan then
		self.trip = plan.trip
	end
	self.strip.set(plan, state)
end
function Signs.lead(self: Signs, by: number)
	self.strip.lead(by)
end
function Signs.want(_: Signs, figure: any, want: string?, gave: boolean?)
	Over.want(figure, want, gave)
end
function Signs.doubt(_: Signs, figure: any, on: boolean)
	Over.doubt(figure, on)
end
function Signs.paw(_: Signs, at: Vector3, stripe: number)
	Over.paw(at, stripe)
end
function Signs.price(_: Signs, item: Price.Item, at: Vector3 | CFrame): Price.Tag
	return Price.new(item, at)
end

-- ---------------------------------------------------------------- on the screen
function Signs.read(self: Signs, card: TripTypes.Card?)
	Card.read(card, self.trip)
end
function Signs.bubble(self: Signs, line: string, by: any, words: { [string]: any }?)
	if by == "radio" then
		self:radio(line, words)
	else
		Talk.bubble(Words.get(line, words), by)
	end
end
function Signs.radio(_: Signs, line: string, words: { [string]: any }?)
	Talk.radio(Words.get(line, words))
end
function Signs.log(_: Signs, pages: { string }?)
	Log.show(pages)
end
function Signs.caught(_: Signs, left: number?, need: number?, done: number?)
	Storm.set(left, need or 0, done or 0)
end
function Signs.ticket(_: Signs, data: any, done: () -> ())
	Trip.ticket(data, done)
end
function Signs.over(_: Signs, data: any, done: (string) -> ())
	Trip.over(data, done)
end
function Signs.title(_: Signs, done: () -> (), reached: number?, stage: (() -> ())?)
	Start.title(done, reached or 1, stage)
end
function Signs.stages(_: Signs, reached: number, done: (number?) -> ())
	Start.stages(reached, done)
end
function Signs.coat(_: Signs, now: Coat.Now, taken: { string }?, done: (string, number) -> (), try: ((string, number) -> ())?)
	Coat.show(now, taken or {}, done, try)
end
function Signs.board(_: Signs, sheet: string?, o: Board.Hooks?)
	Board.show(sheet, o)
end
function Signs.pay(self: Signs, pay: number, at: Vector3)
	Trip.pay(self.gui, pay, at)
end
function Signs.coins(self: Signs, n: number, show: boolean)
	Trip.coins(self.gui, n, show)
end
function Signs.job(_: Signs, job: string, item: string?): (string, string)
	return Jobs.of(job, item)
end
-- something large is on the screen and the mouse belongs to it
function Signs.busy(_: Signs): boolean
	return Trip.isOpen() or Start.isOpen() or Coat.isOpen() or Board.isOpen() or Log.isOpen()
end
function Signs.hide(_: Signs, what: string)
	if what == "ticket" or what == "over" then
		Trip.hide()
	elseif what == "title" or what == "stages" then
		Start.hide()
	elseif what == "coat" then
		Coat.hide()
	elseif what == "log" then
		Log.show(nil)
	elseif what == "board" then
		Board.show(nil)
	end
end

function Signs.step(self: Signs, dt: number, drive: { dist: number?, lead: number? }?)
	Move.fit()
	dt = math.min(dt, 0.1) / Move.slow
	self.strip.step(dt, if drive then drive.dist else nil, if drive then drive.lead else nil)
	Over.step(dt)
	Card.step(dt)
	Talk.step(dt)
	Storm.step(dt)
end
function Signs.clear(_: Signs)
	Over.clear()
	Card.read(nil, 1)
	Storm.set(nil, 0, 0)
	Talk.clear()
end
function Signs.destroy(self: Signs)
	self:clear()
	self.strip.destroy()
end
Signs.machine = Machine
Signs.menu = GuiService

return Signs
