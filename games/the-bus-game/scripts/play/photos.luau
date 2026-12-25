-- The photographer: up to three simulated friends play a real trip, and a camera of its own goes round and takes pictures.
-- Nothing is placed for the picture: only the moment and the camera are chosen. Started by scripts/photos.sh, which fills in this line:
local OPTIONS = {} --OPTIONS
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local ask = RS:WaitForChild("Remotes", 30):WaitForChild("Ask", 20)
	local v3 = Vector3.new
	while not Lab.player:GetAttribute("Ready") do
		task.wait(0.1)
	end
	local Ride = require(client.Ride)
	local gui = Lab.player.PlayerGui
	local view: { any }? = nil
	local filming, tidied = false, 0
	-- the picture has no buttons in it and not the arms of whoever holds the camera
	local function clean()
		local v = view
		if not v then
			return
		end
		local cam = workspace.CurrentCamera
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(v[1], v[2])
		cam.FieldOfView = v[3]
		for _, g in gui:GetChildren() do
			if g:IsA("ScreenGui") then
				g.Enabled = false
			end
		end
	end
	RunService:BindToRenderStep("PhotoBefore", Enum.RenderPriority.Camera.Value, clean)
	RunService:BindToRenderStep("PhotoAfter", Enum.RenderPriority.Last.Value + 5, function()
		clean()
		-- looking through everything takes longer than a frame of a film may
		if not view or filming and os.clock() - tidied < 0.7 then
			return
		end
		tidied = os.clock()
		for _, m in workspace:GetDescendants() do
			if m.Name == "MyPaws" then
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						p.LocalTransparencyModifier = 1
					end
				end
			elseif m:IsA("Highlight") then
				m.Enabled = false
			end
		end
	end)
	local function shoot(name: string, w: { any }?)
		if w then
			view = { w[1], w[2], w[3] or 50 }
			task.wait(w[4] or 0.35)
		end
		local id
		game:GetService("CaptureService"):CaptureScreenshot(function(c)
			id = c
		end)
		local since = os.clock()
		while not id and os.clock() - since < 8 do
			task.wait()
		end
		print(string.format("LAB_CMD shot %s %s", name, tostring(id)))
		task.wait(0.15)
	end
	task.wait(5)
	for _ = 1, 10 do
		if Ride.playing then
			break
		end
		local b = gui:FindFirstChild("Go", true)
		if b then
			Lab.click(b)
		end
		task.wait(0.8)
	end
	ask:FireServer("test", "trip", OPTIONS.trip or 2)
	task.wait(1)
	for _ = 1, OPTIONS.friends or 3 do
		ask:FireServer("test", "bot")
		task.wait(0.4)
	end
	for _, t in OPTIONS.tests or {} do
		ask:FireServer("test", t[1], t[2])
		task.wait(0.5)
	end
	local P: any = {
		ask = function(what: string, value: any)
			ask:FireServer("test", what, value)
		end,
		now = Ride.now,
		shoot = shoot,
		log = Lab.log,
	}
	function P.leg(): any
		local s = Ride.now()
		return s.plan and s.state and s.plan.legs[math.max(s.state.leg, 1)]
	end
	function P.phase(): string?
		return Ride.now().phase
	end
	function P.till(yes: () -> any, most: number?): boolean
		local since = os.clock()
		while os.clock() - since < (most or 30) do
			local ok, v = pcall(yes)
			if ok and v then
				return true
			end
			task.wait()
		end
		return false
	end
	-- the next word from the server about this
	function P.hear(topic: string, most: number?, fits: ((any) -> any)?): any
		local got = nil
		local c = RS.Remotes.Tell.OnClientEvent:Connect(function(what, d)
			if what == topic and (not fits or fits(d)) then
				got = d or true
			end
		end)
		P.till(function()
			return got
		end, most)
		c:Disconnect()
		return got
	end
	-- the view stays where it is after the last picture, so that nothing swings through the next one
	function P.set(name: string, list: { any })
		for i, w in list do
			local cam = if type(w) == "function" then w() else w
			if cam then
				shoot(name .. "-" .. string.char(96 + i), cam)
			end
		end
	end
	-- a film of `seconds`: path(k) gives eye, goal and field of view for k = 0 to 1. It goes on a little at both ends
	function P.film(name: string, seconds: number, path: (number) -> (Vector3, Vector3, number?))
		local function at(k: number)
			local eye, goal, fov = path(k)
			view = { eye, goal, fov or 50 }
		end
		at(0)
		task.wait(0.5)
		filming = true
		-- Roblox records it itself: smooth, and without anything of Studio in the picture
		local CS: any, ready = game:GetService("CaptureService"), false
		local ok, how = pcall(CS.StartVideoCaptureAsync, CS, function(v)
			print("LAB_CMD video " .. name .. " " .. tostring(v) .. " " .. tostring((pcall(function()
				return v.TimeLength
			end))))
			ready = true
		end, {})
		print("LAB film", name, ok, how)
		local since = os.clock()
		while os.clock() - since < seconds do
			at(math.clamp((os.clock() - since) / seconds, 0, 1))
			RunService.RenderStepped:Wait()
		end
		CS:StopVideoCapture()
		since = os.clock()
		while not ready and os.clock() - since < 6 do
			task.wait(0.1)
		end
		filming = false
	end
	function P.drive(most: number?): boolean
		return P.till(function()
			return Ride.now().phase == "road" and Ride.now().speed > 20
		end, most or 45)
	end
	function P.stop(most: number?): boolean
		return P.till(function()
			-- not at once: the next place is still being built
			local s = Ride.now()
			if s.phase == "road" and s.dist > 750 and os.clock() % 2 < 0.05 then
				ask:FireServer("test", "skip")
			end
			return Ride.now().phase == "stop"
		end, most or 45)
	end
	-- what the player sees, with the signs of the game but without the button for testers
	function P.eyes(name: string, look: Vector3?)
		view = nil
		for _, g in gui:GetChildren() do
			if g:IsA("ScreenGui") then
				g.Enabled = not string.find(string.lower(g.Name), "test")
			end
		end
		local cam = workspace.CurrentCamera
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Custom, 70
		if look then
			for _ = 1, 20 do
				cam.CFrame = CFrame.lookAt(cam.CFrame.Position, look)
				task.wait()
			end
		else
			task.wait(0.4)
		end
		shoot(name, nil)
	end
	-- the camera person takes the wheel, once
	function P.wheel(): boolean
		P.aboard(false)
		return P.till(function()
			local root = Lab.root()
			if root then
				root.CFrame = CFrame.new(-3.4, 3.2, -15.4)
			end
			if os.clock() % 0.6 < 0.05 then
				ask:FireServer("wheel", true)
			end
			return require(client.Hands).driving
		end, 25)
	end
	-- one of the friends, and a place to look at them from: `near` studs before them, turned by `turn`
	function P.friend(fits: (any) -> any): CFrame?
		for _, c in Ride.now().crew do
			local char = c.c and c.c.player and c.c.player.Character
			if char and char.PrimaryPart and fits(c) then
				return char.PrimaryPart.CFrame
			end
		end
		return nil
	end
	-- a kid that fits, where it is now
	function P.kid(fits: (any) -> any): CFrame?
		for _, f in Ride.now().figures do
			if f.f and f.f.model and fits(f) then
				return f.f.model:GetPivot()
			end
		end
		return nil
	end
	-- somebody who is no kid of this trip: "hound" Marge, "tortoise" Lou, "heron" the boss, "trainee"
	function P.who(kind: string): CFrame?
		for _, m in workspace:GetDescendants() do
			if m:IsA("Model") and m.Name == kind then
				return m:GetPivot()
			end
		end
		return nil
	end
	-- from in front of it, but never through a wall of the bus
	function P.front(at: CFrame, near: number, turn: number, up: number, fov: number?, wait_: number?): { any }
		local eye = (at * CFrame.Angles(0, math.rad(turn), 0) * CFrame.new(0, 0, -near)).Position
		if math.abs(at.X) < 8.6 and math.abs(at.Z) < 24 then
			eye = v3(math.clamp(eye.X, -6.5, 6.5), 0, math.clamp(eye.Z, -20, 20))
		end
		eye = v3(eye.X, at.Y + up + 0.8, eye.Z)
		return { eye, at.Position + v3(0, up, 0), fov or 50, wait_ or 0.25 }
	end
	task.spawn(function()
		while true do
			task.wait(3)
			local s, leg = Ride.now(), P.leg()
			local wants = {}
			for id, f in s.figures do
				table.insert(
					wants,
					id .. (f.rider and f.rider.kind or "?") .. "@" .. tostring(f.seat) .. (f.want or "")
				)
			end
			Lab.log(
				"NOW",
				s.phase,
				"leg",
				s.state and s.state.leg,
				leg and leg.land,
				leg and leg.stop.kind,
				string.format("dist %.0f speed %.0f", s.dist or 0, s.speed or 0),
				table.concat(wants, " ")
			)
		end
	end)
	-- the bus only leaves when everybody is on it: whoever holds the camera sits at the back, unseen, and helps nobody
	local aboard = OPTIONS.aboard ~= false
	function P.aboard(on: boolean)
		aboard = on
	end
	task.spawn(function()
		while true do
			local root = Lab.root()
			if aboard and root and (root.Position - v3(3.2, root.Position.Y, 21.6)).Magnitude > 1.5 then
				root.CFrame = CFrame.new(3.2, 3.2, 21.6)
			end
			task.wait(0.3)
		end
	end)
	OPTIONS.play(P)
	Lab.log("PHOTOS done")
	task.wait(1)
end
