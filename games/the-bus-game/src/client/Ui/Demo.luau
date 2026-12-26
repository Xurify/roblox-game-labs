--!strict
--[[ Demo: every piece of the interface, one after the other (scripts/demo.sh Ui 170). workspace.UiDemo = "report" shows one. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Goods = require(script.Parent.Goods)
local Pins = require(script.Parent.Pins)
local Portrait = require(script.Parent.Portrait)
local Signs = require(script.Parent.Signs) :: any

local Demo = {}
local v3 = Vector3.new

function Demo.play(kit: any)
	local only = workspace:GetAttribute("UiDemo") :: string?
	local began = os.clock()
	local s = Signs.new(kit)
	local state, plan = kit.state(), kit.plan()
	state.reached = 11
	local target: any = nil
	local figures: { any } = {}
	game:GetService("RunService").PreRender:Connect(function(dt)
		if target then
			s:badge(target, "E", "Q")
		else
			s:badge(nil, "E", "Q")
		end
		for _, f in figures do
			f:step(dt)
		end
		s:step(dt)
	end)
	local function scene(name: string, fn: () -> ())
		if not only or only == name then
			fn()
		end
	end
	for _, x in state.riders do
		local f = kit.folk.new(kit.parent, x.rider.kind, x.rider.look, { home = x.rider.home })
		f:sit(BusPlan.SEATS[x.seat].at, true)
		table.insert(figures, f)
	end
	s:route(plan, state)
	kit.look(v3(0, 6, 9), v3(0, 5.2, -20))

	scene("title", function()
		s:title(function() end)
		task.wait(1.1)
		kit.shot("title-a")
		task.wait(3.4)
		kit.shot("title")
		s:hide("title")
		task.wait(0.8)
	end)
	scene("stages", function()
		s:stages(11, function() end)
		task.wait(2)
		kit.shot("stages")
		s:hide("stages")
		task.wait(0.6)
	end)
	scene("coat", function()
		s:coat({ animal = "bear", stripe = 2 }, { "goat" }, function() end)
		task.wait(if Portrait.crew then 6 else 2)
		kit.shot("coat")
		s:hide("coat")
		task.wait(0.6)
	end)
	scene("card", function()
		local cards = {
			{ id = 1, kid = "kid_01" },
			{ id = 2, kid = "kid_03", line = "a_crd_02", alive = 1.6 },
			{ id = 3, kid = "kid_05", line = "a_crd_04" },
		}
		for i, c in cards do
			local m = s:card(c)
			m:PivotTo(CFrame.lookAt(v3(i * 2.1 - 4.2, 5.4, 3), v3(i * 1.2 - 2.4, 5.6, 9)))
			m.Parent = kit.parent
		end
		s:read(cards[2])
		task.wait(2.1)
		kit.shot("card")
		s:read(cards[1])
		target = { icon = "card_stop", alt = "card_accept", at = v3(0, 5, 3) }
		task.wait(1.4)
		kit.shot("card2")
		s:read(nil)
	end)
	scene("act", function()
		target = { icon = "card_stop", alt = "card_accept", at = v3(0, 6, 3) }
		task.wait(1.2)
		kit.shot("act-card")
		target = { icon = "relight", at = v3(0, 6, 2) }
		for i = 1, 12 do
			s:work("lamp:1", i / 18, {})
			task.wait(0.08)
		end
		kit.shot("act-hold")
		-- one that hangs before your eyes while you walk
		for i = 1, 40 do
			target = { icon = "sing", at = v3(math.sin(i / 6) * 4, 6 + i / 30, 3 - i / 8) }
			task.wait()
		end
		kit.shot("act-walk")
		target = nil
	end)
	scene("wants", function()
		for i, w in { "cold", "hot", "thirsty", "scared", "fight", "asleep" } do
			if figures[i] then
				s:want(figures[i], w)
				if i <= 2 then
					s:clock(figures[i], 1 - i * 0.3)
				end
			end
		end
		if figures[1] then
			s:doubt(figures[1], true)
			s:bubble("thx_blankets_1", figures[1])
		end
		s:paw(v3(1, 1, -4), 2)
		s:radio("rad_t1_01")
		task.wait(1.5)
		kit.shot("wants")
		kit.look(v3(-1, 5.6, -2), v3(-6, 4.6, -10))
		task.wait(0.6)
		kit.shot("wants-near")
		s:clear()
	end)
	scene("radio", function()
		s:radio("rad_t1_01", nil, "radio")
		task.wait(3)
		s:why(-1, "dark")
		task.wait(0.8)
		kit.shot("radio")
		s:clear()
		s:radio("mch_hi_01", nil, "lou")
		task.wait(3.4)
		kit.shot("radio-lou")
		s:clear()
	end)
	scene("route", function()
		s:jump(5, "rescue")
		kit.look(v3(0, 7.6, -9), v3(1.6, 10.4, -21))
		task.wait(1)
		kit.shot("route")
		kit.look(v3(0, 6, 9), v3(0, 5.2, -20))
	end)
	scene("report", function()
		local me = kit.me.UserId
		local home = {}
		for i, k in { "kid_01", "kid_02", "kid_03", "kid_05" } do
			home[i] = { id = i, kid = k, happy = true }
		end
		s:ticket({
			trip = 4,
			home = home,
			missed = {},
			lead = 40,
			coins = 64,
			photos = { { what = "boxed" }, { what = "boxed" } },
			best = 4,
			star = { user = me, what = "cocoa" },
			thanks = {},
			remark = { by = "marge", id = "rep_marge_all_home_1" },
		}, function() end)
		task.wait(1.9)
		kit.shot("report-a")
		task.wait(5.6)
		kit.shot("report")
		s:hide("ticket")
		task.wait(0.6)
	end)
	scene("many", function()
		local home = {}
		for i = 1, 11 do
			home[i] = { id = i, kid = string.format("kid_%02d", i), happy = true }
		end
		s:ticket({
			trip = 9,
			home = home,
			missed = { "kid_12" },
			coins = 164,
			photos = {},
			star = { user = kit.me.UserId, what = "driver" },
			remark = { by = "boss", id = "rep_boss_late_1" },
		}, function() end)
		task.wait(8)
		kit.shot("report-many")
		s:hide("ticket")
		task.wait(0.6)
	end)
	scene("over", function()
		s:over({ why = "storm", trip = 4, kids = 23, coins = 96, best = 4, isBest = true, photos = {} }, function() end)
		task.wait(2.6)
		kit.shot("over")
		s:hide("over")
		task.wait(0.6)
		s:over({ why = "storm", trip = 1, kids = 0, coins = 0, best = 0, isBest = false, photos = {} }, function() end)
		task.wait(2.6)
		kit.shot("over-first")
		s:hide("over")
		task.wait(0.6)
	end)
	scene("board", function()
		for _, name in { "pause", "keys", "settings", "leave", "lost" } do
			s:board(name, {
				book = function()
					s:book()
				end,
			})
			task.wait(1.5)
			kit.shot("board-" .. name)
		end
		s:board(nil)
		task.wait(0.6)
	end)
	scene("log", function()
		s:log({ "hitchhiker" })
		task.wait(1.4)
		kit.shot("log-new")
		s:log({ "hitchhiker", "tapper", "fire" })
		s:book()
		task.wait(1.6)
		kit.shot("log")
		s:hide("log")
	end)
	scene("price", function()
		for i, id in { "seats", "rackfan", "door" } do
			s:price({ id = id, price = 40 * i, own = i == 3, can = i ~= 2 }, v3(i * 3.4 - 6.8, 7, 2))
		end
		s:caught(22, 3, 1)
		task.wait(1.5)
		kit.shot("price-storm")
		s:caught(nil)
	end)
	scene("drawings", function()
		for i, what in
			{ "driver", "blankets", "catcher", "comfort", "fixer", "rescuer", "lamps", "friend", "song", "passenger" }
		do
			local animals = { "bear", "goose", "toad", "badger", "goat" }
			local m = s:drawing(animals[(i - 1) % 5 + 1], i % 6 + 1, what)
			m:PivotTo(CFrame.new(((i - 1) % 5) * 1.7 - 3.4, 7 - (i - 1) // 5 * 2, 4) * CFrame.Angles(0, math.pi, 0))
			m.Parent = kit.parent
		end
		kit.look(v3(0, 6, 9), v3(0, 6, 0))
		task.wait(6)
		kit.shot("drawings")
	end)
	scene("thumbs", function()
		-- the bare buttons as Hands makes them
		local gui = Instance.new("ScreenGui")
		gui.Name = "Thumbs"
		for _, p in
			{
				{ "use", -118, 190, 84 },
				{ "alt", -214, 150, 64 },
				{ "point", -44, 250, 60 },
				{ "left", 66, 90, 84 },
				{ "right", 170, 90, 84 },
				{ "slow", -80, 100, 96 },
				{ "horn", -190, 90, 72 },
				{ "sing", -44, 320, 60 },
			} :: { { any } }
		do
			local b = Instance.new("TextButton")
			b.Name = p[1]
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.Size = UDim2.fromOffset(p[4], p[4])
			b.Position = UDim2.new(if p[2] < 0 then 1 else 0, p[2], 1, -p[3])
			b.Parent = gui
		end
		gui.Parent = s.gui.Parent
		target = { icon = "card_stop", alt = "card_accept", at = v3(0, 5, -6) }
		task.wait(2.5)
		kit.shot("thumbs")
		target = nil
		gui:Destroy()
	end)
	scene("pins", function()
		for i, spot in Pins.NOTES do
			local at = Pins.find(spot)
			print("UI note", spot.id, at)
			if at then
				kit.look(at.Position + at.LookVector * 4 + v3(0.8, 0.8, 0), at.Position)
				task.wait(0.7)
				kit.shot("pin" .. i)
			end
		end
		for i, spot in Pins.DRAWINGS do
			print("UI drawing", spot.id, Pins.find(spot))
			Pins.drawing(kit.parent, s:drawing(({ "goose", "toad", "bear", "goat" })[i], i, "blankets"))
		end
		kit.look(v3(1, 5.4, -11), v3(4, 2.4, -21))
		task.wait(3)
		kit.shot("gallery")
	end)
	for kind, why in Portrait.failed do
		print("UI no portrait", kind, why)
	end
	local slow: { string } = {}
	for name in Goods.took do
		table.insert(slow, name)
	end
	table.sort(slow, function(a, b)
		return Goods.took[a] > Goods.took[b]
	end)
	for i = 1, math.min(16, #slow) do
		slow[i] = string.format("%s %.1f", slow[i], Goods.took[slow[i]])
	end
	print("UI slowest", table.concat(slow, " ", 1, math.min(16, #slow)))
	local took = 0
	for _, t in Goods.took do
		took += t
	end
	print(
		"UI pictures",
		(function()
			local n = 0
			for _ in Goods.took do
				n += 1
			end
			return n
		end)(),
		"left",
		Goods.left(),
		"seconds of painting",
		took,
		"after",
		os.clock() - began
	)
end

return Demo
