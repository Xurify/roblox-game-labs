-- The list "Ready to be published" (docs/polish.md), what one player can check in a minute and a half: the switch for less
-- movement with real clicks and how much the picture still moves, saving with the store switched off, a silent server.
-- Started by scripts/ready.sh. Every line that begins with CHECK says ok or BAD.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local ask, tell = RS:WaitForChild("Remotes", 30).Ask, RS.Remotes.Tell
	while not Lab.player:GetAttribute("Ready") do
		task.wait(0.1)
	end
	local Ride, Hands = require(client.Ride), require(client.Hands)
	local Board, Move = require(client.Ui.Board), require(client.Ui.Move)
	local Rig = require(client.Moments.Rig)
	local gui = Lab.player.PlayerGui
	local bad = 0
	local function check(name, ok, ...)
		bad += if ok then 0 else 1
		Lab.log("CHECK", if ok then "ok " else "BAD", name, ...)
	end
	local saves = {}
	local coins
	tell.OnClientEvent:Connect(function(what, d)
		if what == "save" then
			table.insert(saves, d.ok)
		elseif what == "state" then
			coins = d.you.coins
		end
	end)
	local function till(seconds, f)
		local t = os.clock()
		while not f() and os.clock() - t < seconds do
			task.wait(0.1)
		end
		return f(), os.clock() - t
	end
	local function test(...)
		ask:FireServer("test", ...)
	end
	-- letters of 22 pixels and buttons of 44 at least: on a phone. Whatever is smaller is listed
	local phone = workspace.CurrentCamera.ViewportSize.Y < 560
	local function sizes(name)
		Lab.shot("menu-" .. name)
		local small = {}
		for _, l in gui.Signs:GetDescendants() do
			if l:IsA("GuiObject") and Lab.shown(l) then
				if l:IsA("TextLabel") and l.Text ~= "" and l.TextTransparency < 0.5 then
					local px = l.TextSize
					local limit = l:FindFirstChildOfClass("UITextSizeConstraint")
					if l.TextScaled then
						px = if limit then math.min(limit.MaxTextSize, l.Size.Y.Offset) else l.Size.Y.Offset
					end
					local n = l
					while n and n ~= gui do
						local s = n:FindFirstChildOfClass("UIScale")
						px *= if s then s.Scale else 1
						n = n.Parent
					end
					if l.TextScaled then
						px = math.min(px, l.TextBounds.Y)
					end
					if px < 21.5 then
						table.insert(small, string.format("%s %.0f px", l.Text, px))
					end
				elseif l:IsA("GuiButton") and l.Name ~= "Free" then
					local z = l.AbsoluteSize
					if math.min(z.X, z.Y) < 43.5 then
						table.insert(small, string.format("button %s %.0f x %.0f", l.Parent.Name, z.X, z.Y))
					end
				end
			end
		end
		check("letters and buttons: " .. name, not phone or #small == 0, table.concat(small, " | "))
	end
	task.wait(5)
	sizes("title")
	local signs = Ride.signs
	signs:stages(21, function() end)
	task.wait(6)
	sizes("stages")
	signs:hide("stages")
	task.wait(0.8)
	signs:coat({ animal = "bear", stripe = 1 }, nil, function() end)
	task.wait(1.6)
	sizes("coat")
	signs:hide("coat")
	require(client.Ui.Log).show({ "tapper", "hitchhiker", "fire" })
	task.wait(1.4)
	sizes("book")
	local Goods = require(client.Ui.Goods)
	local painted, took = till(20, function()
		return Goods.has("logbook")
	end)
	Lab.log("BOOK painted", painted, string.format("%.1f s after it was opened", took + 1.4))
	require(client.Ui.Log).show(nil)
	for _, page in { "pause", "audio", "leave", "settings" } do
		Board.show(page, { book = function() end })
		task.wait(1.4)
		sizes(page)
	end
	Board.show(nil)
	task.wait(1)
	if not gui:FindFirstChild("Go", true) then
		signs:title(Ride.play)
		task.wait(1.5)
	end
	for _ = 1, 10 do
		local b = gui:FindFirstChild("Go", true)
		if Ride.playing or not b then
			break
		end
		Lab.click(b)
		task.wait(0.8)
	end
	till(6, Hands.isFree)

	-- ------------------------------------------------ how much the picture moves by itself
	local function moves()
		local up, lean = 0, 0
		local hum = Lab.player.Character:FindFirstChildOfClass("Humanoid")
		local low, high = math.huge, -math.huge
		local till_ = os.clock() + 1.6
		print("LAB_CMD keydown A")
		Hands.shake = 1
		Rig.nod(0.5)
		while os.clock() < till_ do
			game:GetService("RunService").RenderStepped:Wait()
			low, high = math.min(low, hum.CameraOffset.Y), math.max(high, hum.CameraOffset.Y)
			lean = math.max(lean, math.deg(math.acos(math.clamp(Rig.shown.UpVector:Dot(Rig.head.UpVector), -1, 1))))
		end
		print("LAB_CMD keyup A")
		up = high - low
		task.wait(1.2)
		return up, lean
	end
	local function named(root, name)
		for _, b in root:GetDescendants() do
			if b:IsA("GuiObject") and b.Name == name and Lab.shown(b) then
				return b
			end
		end
	end
	local function word(text)
		for _, l in gui.Signs:GetDescendants() do
			if l:IsA("TextLabel") and l.Text == text and Lab.shown(l) then
				return l
			end
		end
	end
	local up0, lean0 = moves()
	Board.show("settings") -- P and the clicks on the way there are checked by the ordinary playtest
	task.wait(1)
	Lab.shot("settings-off")
	local row = word("Less camera movement")
	check("the switch is on the sheet", row ~= nil)
	if row then
		Lab.click(row)
	end
	task.wait(0.5)
	Lab.shot("settings-on")
	check("a click switches it on", Board.values.still == 1 and Move.still)
	Board.show(nil)
	task.wait(1)
	local up1, lean1 = moves()
	Lab.log(
		"MOTION",
		string.format("up and down %.3f -> %.3f studs, lean %.2f -> %.2f degrees", up0, up1, lean0, lean1)
	)
	check("the head stays level", up1 < 0.02 and up0 > 0.1)
	check("jolts are at least halved", lean1 < lean0 * 0.5)

	-- ------------------------------------------------ the settings come back from the save
	Board.values.still = 0
	Board.apply("still")
	test("late")
	check("leave and join: the switch is still on", (till(6, function()
		return Board.values.still == 1 and Move.still
	end)))

	-- ------------------------------------------------ the store is off
	local function says(text)
		return function()
			local l = gui.Signs.Keep.Text
			return gui.Signs.Keep.Visible and l.Text == text
		end
	end
	local before = coins or 0
	test("coins", 500)
	test("store", "off")
	local ok, took = till(20, says("Could not save yet. Still trying."))
	check("saving fails: one sentence", ok, string.format("after %.1f s", took))
	task.wait(0.6)
	Lab.shot("save-off")
	test("store", "on")
	ok, took = till(20, says("Saved."))
	check("and one when it works again", ok, string.format("after %.1f s", took))
	Lab.shot("save-on")
	till(6, function()
		return not gui.Signs.Keep.Visible
	end)
	check("said once each", #saves == 2, #saves)

	-- ------------------------------------------------ the save cannot be read when somebody joins
	test("store", "off")
	test("unread")
	task.wait(1)
	check("they play with nothing", coins == 0, coins)
	test("coins", 30)
	task.wait(1)
	test("store", "on")
	ok, took = till(20, function()
		return coins == before + 530
	end)
	check(
		"what they had and what they earned are both there",
		ok,
		coins,
		"of",
		before + 530,
		string.format("after %.1f s", took)
	)

	-- ------------------------------------------------ the server says nothing
	till(6, function()
		return not gui.Signs.Keep.Visible
	end)
	test("silence", 9)
	ok, took = till(9, says("Connection lost. Waiting for it to come back."))
	check("no connection: one sentence", ok, string.format("after %.1f s", took))
	task.wait(0.6)
	Lab.shot("no-connection")
	check("and it goes when the server is back", (till(8, function()
		return not gui.Signs.Keep.Visible
	end)))
	Lab.log("PLAYED checks", if bad == 0 then "all ok" else bad .. " BAD")
end
