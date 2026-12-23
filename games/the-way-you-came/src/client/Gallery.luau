--!strict
-- Studio only: every screen with made-up data, to look at and to photograph.
--   Gallery.names                 what there is
--   Gallery.show(name)            puts that screen up; the running game steps aside
--   Gallery.hide()                takes it away again
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Above = require(script.Parent.Above)
local Caught = require(script.Parent.Caught)
local Ending = require(script.Parent.Ending)
local Figure = require(script.Parent.Figure)
local Hud = require(script.Parent.Hud)
local Night = require(script.Parent.Night)
local Result = require(script.Parent.Result)
local Settings = require(script.Parent.Settings)
local Title = require(script.Parent.Title)
local Words = require(script.Parent.Words)

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local NightSim = require(Shared.Sim.Night)
local HouseSim = require(Shared.Sim.House)
local Build = require(script.Parent.House.Build)
local Furniture = require(script.Parent.House.Furniture)

local Gallery = {}
Gallery.ready = false -- the screen that was asked for is really up
Gallery.names = {
	"title",
	"porch",
	"porch1",
	"saved",
	"settings",
	"pause",
	"find",
	"hud",
	"many",
	"crash",
	"result",
	"result1",
	"result5",
	"caught",
	"ending",
}

local me = Players.LocalPlayer
local acts = { play = function() end, paint = function() end }
local function info(wins: number, newest: boolean?): Title.Info
	local saved, stars = {}, {}
	for i = 1, wins do
		saved[i] = (Words.person(i))
		stars[i] = { true, i % 2 == 1, i ~= 1 }
	end
	return {
		night = wins + 1,
		most = wins + 1,
		stars = stars,
		saved = saved,
		newest = if newest then saved[wins] else nil,
		buttons = wins * 38,
		paint = if wins > 2 then "gold" else "wood",
		paints = if wins > 1 then { "wood", "china", "gold" } else { "wood" },
		gifts = ({ {}, { "scarf" }, { "scarf", "hat" }, { "scarf", "hat", "lantern" } } :: { { string } })[wins + 1],
	}
end

-- Somebody who walks in, picks the person up and walks out again, always on the right hand side.
local function pretend(night: number): (any, any)
	local plan = NightSim.make(night)
	local path: { { number } } = { { 0, plan.start.x, 0 } }
	local t = 0
	local function go(list: { { x: number, z: number } }, speed: number, side: number)
		for i = 2, #list do
			local a, b = list[i - 1], list[i]
			local dx, dz = b.x - a.x, b.z - a.z
			local long = math.sqrt(dx * dx + dz * dz)
			local n = math.max(1, math.ceil(long / 1))
			for k = 1, n do
				t += long / n / speed
				local f = k / n
				table.insert(path, { t, a.x + dx * f - dz / long * side, a.z + dz * f + dx / long * side })
			end
		end
	end
	go(plan.route, 12, 1.2)
	local picked = t
	local back = {}
	for i = #plan.route, 1, -1 do
		table.insert(back, plan.route[i])
	end
	go(back, 10.5, 1.2)
	local function at(time: number): (number, number)
		for _, r in path do
			if r[1] >= time then
				return r[2], r[3]
			end
		end
		return plan.start.x, 0
	end
	local events = { { t = picked, what = "pickup", x = plan.person.x, z = plan.person.z } }
	for i, e in { { 0.35, "close" }, { 0.5, "crash" }, { 0.62, "close" }, { 0.8, "snap" } } :: { { any } } do
		local when = picked + (t - picked) * e[1]
		local x, z = at(when)
		table.insert(events, { t = when, what = e[2], x = x, z = z })
		local _ = i
	end
	local result = {
		night = night,
		name = plan.name,
		stars = { true, true, night ~= 4 and night ~= 2 },
		goal = plan.goal,
		goalHave = 2,
		goalNeed = NightSim.need(plan.goal),
		buttons = 38,
		seconds = t,
		best = true,
		gift = nil,
		routes = { { owner = me.UserId, began = 0, path = path } },
		events = events,
	}
	return plan, result
end

Gallery.only = nil :: any -- for the lab: { title = true, house = true, above = true } photographs only those
local shows: { [string]: () -> () } = {
	title = function()
		Title.open(info(0), acts)
	end,
	porch = function()
		Title.open(info(3), acts)
	end,
	porch1 = function()
		Title.open(info(1), acts)
	end,
	saved = function()
		Title.open(info(2, true), acts)
	end,
	settings = function()
		Title.open(info(0), acts)
		Settings.open("title")
	end,
	pause = function()
		Hud.show(false)
		Settings.open("pause", true)
	end,
	find = function()
		Hud.reset()
		Hud.show(true)
		Hud.goal("Nell", Words.find("Nell"))
		Hud.beads({}, 0.4)
	end,
	hud = function()
		Hud.reset()
		Hud.show(true)
		Hud.goal("Nell", Words.find("Nell"))
		Hud.beads({ 1, 2, 3 }, 0.45)
		Hud.treasure({
			{ what = "ring", got = true },
			{ what = "thimble", got = true },
			{ what = "locket", got = false },
		})
		Hud.buttons(24)
		Hud.use("trap")
		local cam = workspace.CurrentCamera
		Hud.marker((cam.CFrame * CFrame.new(-2.5, 1, -12)).Position, "lever")
		task.delay(0.6, function()
			Hud.goal("Nell", Words.carry("Nell"))
			Hud.close(3, 1)
		end)
		Hud.edge(math.pi * 0.5, 1)
	end,
	many = function()
		Hud.reset()
		Hud.show(true)
		Hud.goal("", Words.find(""))
		Hud.beads({ 1, 2, 3, 4, 5, 6, 7, 8 }, 0.8)
		Hud.treasure({
			{ what = "ring", got = false },
			{ what = "thimble", got = false },
			{ what = "locket", got = false },
		})
		Hud.captions = true
		Hud.caption("[footsteps] left")
		Hud.caption("[knock] behind")
		Hud.edge(math.pi, 1)
	end,
	crash = function()
		Hud.reset()
		Hud.show(true)
		Hud.goal("Pip", Words.carry("Pip"))
		Hud.beads({ 1, 2, 3 }, 0.2)
		Hud.buttons(31)
		Hud.crash(5)
		Hud.split(1)
		Hud.split(2)
	end,
}

-- A room of the old generator to hold the HUD against.
local room: any = nil
function Gallery.backdrop()
	if not room then
		local origin = Vector3.new(0, 0, 1200)
		room = Build.new(
			{
				house = HouseSim.generate({ seed = 7, floor = 1, speed = 12, delay = 15, touch = 2.2 } :: any),
				origin = origin,
				finds = { 1, 2, 3, 4, 5, 6, 7, 8 },
			} :: any,
			workspace
		)
		for id in room.lamps do
			room:setLamp(id, true)
		end
	end
	Night.mood(room.mood, 2)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local s = room.house.start
	local eye = room.origin + Vector3.new(s.x, 5, s.z)
	cam.CFrame = CFrame.lookAt(eye, eye + Vector3.new(0, -0.5, 10))
	cam.FieldOfView = 66
end

local function result(n: number)
	return function()
		local plan, r = pretend(n)
		Result.open(r, plan, { next = function() end, again = function() end })
	end
end
shows.result = result(4)
shows.result1 = result(1)
shows.result5 = result(5)
shows.caught = function()
	local plan, r = pretend(2)
	Above.prepare(plan)
	local path = r.routes[1].path
	local n = math.floor(#path * 0.7)
	local cut = table.move(path, 1, n, 1, {})
	local last = cut[n]
	local cam = workspace.CurrentCamera
	local ahead = cam.CFrame * CFrame.new(1.2, 0, -5)
	local floor = Vector3.new(ahead.X, (if me.Character then me.Character:GetPivot().Y - 3 else ahead.Y - 4.6), ahead.Z)
	local doll = Figure.new(workspace, me.UserId, true)
	if doll then
		doll:walk(CFrame.lookAt(floor, Vector3.new(cam.CFrame.X, floor.Y, cam.CFrame.Z)), 1, 0.6)
	end
	Gallery.ready = true
	Caught.play({
		plan = plan,
		path = cut,
		at = last[1],
		k = 1,
		x = last[2],
		z = last[3],
		face = if doll then doll.model:FindFirstChild("Head") :: BasePart else ahead.Position,
	})
	if doll then
		doll:destroy()
	end
end
shows.ending = function()
	Hud.cut(1)
	Title.load()
	Title.stage()
	Night.title()
	Gallery.ready = true
	Ending.play()
	Hud.fade(0, 0.3)
end
-- for the lab: name, seconds until the picture, its name, more pictures, seconds between them
Gallery.above = {
	{ "caught", 0.35, "caught", 2, 0.65 },
	{ "result1", 9, "result1" },
	{ "result", 4.5, "result", 1, 4.4 },
	{ "result5", 9, "result5" },
	{ "ending", 2.2, "ending", 2, 1.7 },
} :: { { any } }

function Gallery.hide()
	Caught.stop()
	Result.close()
	Settings.close()
	Title.close()
	Hud.edge(0, 0)
	Hud.marker(nil)
	Hud.show(false)
end

function Gallery.show(name: string)
	if not RunService:IsStudio() then
		return
	end
	Gallery.hide()
	Hud.cut(0)
	local f = shows[name]
	local inside = table.find({ "find", "hud", "many", "crash", "pause", "caught" }, name) ~= nil
	Gallery.ready = false
	if f then
		task.spawn(function()
			if inside then
				while not Furniture.loaded do
					task.wait()
				end
				Gallery.backdrop()
			else
				Night.title()
			end
			f()
			Gallery.ready = true
		end)
	end
end

return Gallery
