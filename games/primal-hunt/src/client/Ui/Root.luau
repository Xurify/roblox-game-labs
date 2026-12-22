--!strict
-- Which face of the interface is showing, and the wet-paint wipe between them.
local Client = script.Parent.Parent
local Art = require(script.Parent.Art)
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Cues = require(script.Parent.Cues)
local Den = require(script.Parent.Den)
local Hud = require(script.Parent.Hud)
local Look = require(Client.World.Look)
local Menu = require(script.Parent.Menu)
local Results = require(script.Parent.Results)
local Scene = require(Client.World.Scene)
local Sfx = require(Client.Kit.Sfx)
local Sound = require(Client.Sound)
local State = require(Client.State)
local Tester = require(script.Parent.Tester)
local Title = require(script.Parent.Title)
local View = require(Client.View.Camera)
local Yard = require(script.Parent.Yard)

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Root = {}
local busy = false
local moonUp = false

local function waitFor(place: string, limit: number)
	local t0 = os.clock()
	while State.place ~= place and os.clock() - t0 < limit do
		RunService.Heartbeat:Wait()
	end
end

local function dress()
	local hunt = State.place == "hunt"
	local red = State.snap ~= nil and State.snap.bloodMoon == true
	local p = State.profile
	if not hunt and p and p.events and p.events.BloodMoon then
		red = true
	end
	Look.setPlace(if hunt or State.place == "results" then "hunt" else "yard")
	moonUp = red
	Look.setBloodMoon(red)
	Sound.bloodMoon(red)
	Sound.at(if hunt then "hunt" else "yard")
	View.locked = hunt
	Yard.show(State.place == "yard" and not Title.showing and not View.menu)
	Hud.show(hunt)
end

local function faceBeast()
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 2.5 do
			local at: Vector3? = nil
			if State.side == "hunter" then
				local m = State.monster()
				if m then
					at = Scene.at(m.x, m.z, 0)
				end
			else
				at = Scene.at(0, 0, 0)
			end
			if at and Cast.feet.Z > 200 then
				local to = at - Cast.feet
				local yaw = math.atan2(-to.X, -to.Z)
				-- Nobody wants to open on bark: turn a little until there is a way ahead.
				local best, bestFar = yaw, -1
				for _, off in { 0, 14, -14, 28, -28, 42, -42, 56, -56 } do
					local way = CFrame.Angles(0, yaw + math.rad(off), 0).LookVector
					local far = 0
					while far < 60 and not Cast.solid(Cast.feet + way * (far + 2) + Vector3.new(0, 4, 0), 2.5) do
						far += 2
					end
					if far > bestFar + 6 then
						best, bestFar = yaw + math.rad(off), far
					end
				end
				View.face(best, -0.04)
				View.snap()
				return
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

-- Through the gate. The trees close behind you, then open on the hunt.
function Root.hunt(body: { [string]: any }?)
	if busy or State.place == "hunt" or Title.showing then
		return
	end
	busy = true
	Menu.close()
	Sfx.play("horn")
	Cues.curtain(function()
		State.send("deploy", body or {})
		waitFor("hunt", 4)
		dress()
		faceBeast()
		task.wait(0.25)
	end)
	busy = false
end

function Root.home()
	if busy then
		return
	end
	busy = true
	Cues.curtain(function()
		if State.place ~= "yard" then
			State.send("leaveMatch")
			waitFor("yard", 5)
		end
		Results.hide()
		View.menu = false
		task.wait(0.2)
		View.face(math.pi, -0.02)
		dress()
		View.snap()
	end)
	busy = false
end

-- Straight from the drawing back into the trees. With friends, the server waits until everybody has asked.
function Root.again(body: { [string]: any })
	if busy then
		return
	end
	Sfx.play("horn")
	if Results.pack > 1 then
		Results.waiting()
		State.send("deploy", body)
		return
	end
	busy = true
	Cues.curtain(function()
		State.send("deploy", body)
		waitFor("hunt", 4)
		Results.hide()
		View.menu = false
		dress()
		faceBeast()
		task.wait(0.25)
	end)
	busy = false
end

local drawing = 0 -- which results screen is up, so an old timer never closes a new one

function Root.start()
	Art.want({ "stroke", "daub", "tile", "mouse", "scrap", "long" })
	Cues.start()
	Yard.hunt = function()
		Root.hunt()
	end
	Yard.open = function(page: string?)
		Menu.open(page)
	end
	Results.again = Root.again
	Results.leave = Root.home
	Menu.hunt = Root.hunt
	Menu.home = Root.home
	Menu.changed = dress
	Yard.start()
	Hud.start()
	Results.start()
	Menu.start()
	Tester.start()

	Den.start()

	-- What the lodge has to tell you, once the title is out of the way and you can read it.
	local said = false
	RunService.Heartbeat:Connect(function()
		local msg = State.welcome
		if not msg or said or Title.showing or busy or State.place ~= "yard" or View.menu then
			return
		end
		said = true
		State.welcome = nil
		task.delay(1.4, function()
			said = false
			if msg.beast then
				Cues.say(msg.beast, { icon = "paw", tone = "soot", hold = 5 })
				Sfx.play("farRoar")
			end
			if msg.day then
				Cues.toast(msg.day, "bone", Brush.Blood)
			end
		end)
	end)

	-- The first snapshot lands after the curtain opens, and the moon can rise mid-hunt.
	State.on("snapshot", function(snap: any)
		if State.place == "hunt" and not busy and (snap.bloodMoon == true) ~= moonUp then
			dress()
		end
	end)
	State.on("joinedMatch", function()
		Results.hide()
		-- Painted while the hunt runs, so the drawing is dry when the results need it.
		Art.want({ "rug", "rugWing", "sheet", "pelt", "claw", "slash", "chalk" })
		View.menu = false
		if not busy then
			dress()
			faceBeast()
		end
	end)
	State.on("results", function(msg: any)
		Menu.close()
		Cues.frame(false)
		Hud.show(false)
		View.locked = false
		View.menu = true
		Results.show(msg)
		drawing += 1
		local mine = drawing
		-- Wipe the glass just before the server walks everybody home.
		task.delay(math.max(1, (msg.secondsLeft or 9) - 0.7), function()
			if State.place == "results" and mine == drawing then
				Root.home()
			end
		end)
	end)
	State.on("returnedToLodge", function()
		if not busy then
			Results.hide()
			View.menu = false
			View.face(math.pi, -0.02)
			dress()
			View.snap()
		end
	end)
	State.on("menuKey", function()
		if Title.showing or busy or State.place == "results" then
			return
		end
		if Menu.showing then
			Menu.close()
		else
			Menu.open(nil)
		end
	end)
	State.on("backKey", function()
		Menu.close()
	end)
	State.on("profile", function()
		if not busy and not Title.showing then
			dress()
		end
	end)
	State.on("toast", function(msg: any)
		Cues.toast(msg.text, nil, State.color3(msg.color):Lerp(Color3.fromHex("5A2B1C"), 0.35))
	end)
	State.on("announce", function(msg: any)
		Cues.say(msg.text, { icon = "skull", tone = "soot" })
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject, taken: boolean)
		local go = input.KeyCode == Enum.KeyCode.H
			or input.KeyCode == Enum.KeyCode.Return
			or input.KeyCode == Enum.KeyCode.ButtonY
		if taken or not go then
			return
		end
		if State.place == "results" then
			Results.press()
		elseif State.place == "yard" and not View.menu then
			Root.hunt()
		end
	end)
	RunService.Heartbeat:Connect(function()
		-- Walking under the skull is the same as pressing Hunt.
		if State.place == "yard" and not busy and Cast.feet.Z > 112 and Cast.feet.Z < 170 and not Title.showing then
			task.spawn(Root.hunt, nil)
		end
	end)

	Title.start(function()
		dress()
		task.delay(1.1, function()
			Cast.warm()
		end)
	end)
end

return Root
