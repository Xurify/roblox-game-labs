--!strict
-- Studio only: every screen with made-up data, to look at and to photograph.
--   Gallery.names                 what there is
--   Gallery.show(name)            puts that screen up; the running game steps aside
--   Gallery.hide()                takes it away again
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Hud = require(script.Parent.Hud)
local Settings = require(script.Parent.Settings)
local Title = require(script.Parent.Title)
local Words = require(script.Parent.Words)

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)

local Gallery = {}
Gallery.names = { "title", "porch", "porch1", "saved", "settings", "pause", "find", "hud", "many", "crash" }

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
		paint = if wins > 2 then "gold" else "",
		paints = if wins > 1 then { "china", "gold" } else {},
	}
end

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

function Gallery.hide()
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
	if f then
		f()
	end
end

local _ = { Shared, me }
return Gallery
