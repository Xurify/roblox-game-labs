--!nonstrict
--[[ Measures whether arms go through bodies: every grown-up, kid and crew member in every pose, three seconds each.
python manual/camera/shoot.py ../../lab/out/arms arms_folk,arms_crew 200      then look for ARM in output.log
ARM who pose side | part of the arm inside the body in %, worst and mean | how deep in studs | how far outside the paw is ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Arms = require(ReplicatedStorage.Shared.Sim.Arms)
local v3, cf = Vector3.new, CFrame.new

return function(SHOW, S)
	local O = v3(0, 500, 0)
	local sum = {}
	local function sample(who, pose, points, trunk)
		for i, p in points do
			local key = who .. " " .. pose .. " " .. (if i == 1 then "L" else "R")
			local s = sum[key]
			if not s then
				s = { worst = 0, all = 0, n = 0, deep = 0, paw = 9 }
				sum[key] = s
				table.insert(sum, key)
			end
			local part, deep, paw = Arms.measure(trunk, p)
			s.worst, s.deep, s.paw = math.max(s.worst, part), math.max(s.deep, deep), math.min(s.paw, paw)
			s.all += part
			s.n += 1
		end
	end
	local function report()
		for _, key in sum do
			if type(key) == "string" then
				local s = sum[key]
				print(
					string.format(
						"ARM %s | %3d %3d | %.2f | %.2f",
						key,
						s.worst * 100,
						s.all / s.n * 100,
						s.deep,
						s.paw
					)
				)
			end
		end
		sum = {}
	end
	local function folk(f)
		local J, rig = f.J, f.rig
		local out = {}
		for i, n in { "L", "R" } do
			local a = J["arm" .. n]
			local list = { a.Position }
			if J["fore" .. n] and rig.foreLong then
				table.insert(list, J["fore" .. n].Position)
				table.insert(list, J["fore" .. n] * v3(0, -rig.foreLong * 0.85, 0))
			else
				table.insert(list, a * v3(0, -rig.arm * 0.8, 0))
			end
			for k, p in list do
				list[k] = J.body:PointToObjectSpace(p)
			end
			out[i] = list
		end
		return out
	end
	local FOLK = {
		stand = function() end,
		walk = function(f)
			f:walk({ O + v3(0, 0, -90) })
		end,
		run = function(f)
			f:walk({ O + v3(0, 0, -190) }, nil, 12)
		end,
		seated = function(f)
			f:sit(cf(O), true)
		end,
		wave = function(f)
			f:wave(9)
		end,
		cheer = function(f)
			f:cheer()
		end,
		sulk = function(f)
			f:sulk(true)
		end,
		sad = function(f)
			f:mood(0.1)
		end,
		blanket = function(f)
			f:receive("blanket", true)
		end,
		cocoa = function(f)
			f:receive("cocoa", true)
		end,
		candy = function(f)
			f:receive("candy", true)
		end,
		frozen = function(f)
			f:frozen(1)
		end,
		carried = function(f)
			f:asleep(true)
			f:carried(function()
				return cf(O + v3(0, 3, 0))
			end, true)
		end,
		led = function(f)
			f:lead(function()
				return { foot = O, right = v3(1, 0, 0), look = v3(0, 0, -1), hand = O + v3(1.5, 1.9, -0.4) }
			end)
		end,
	}
	for _, w in { "cold", "hot", "thirsty", "scared", "asleep", "angry" } do
		FOLK[w] = function(f)
			f:want(w)
			f.wish = w
		end
	end
	local KID =
		{ "stand", "walk", "run", "seated", "wave", "cheer", "sulk", "sad", "blanket", "cocoa", "candy", "frozen" }
	for _, w in { "carried", "led", "cold", "hot", "thirsty", "scared", "asleep" } do
		table.insert(KID, w)
	end
	local function try(who, kind, look, o, pose)
		local f = S.kid(kind, look, cf(O), o)
		local ok, why = pcall(function()
			FOLK[pose](f)
			for i = 1, 90 do
				f:step(1 / 30)
				if i > 25 and f.trunk then
					sample(who, pose, folk(f), f.trunk)
				end
			end
		end)
		if not ok then
			warn("[Arms] " .. who .. " " .. pose .. ": " .. tostring(why))
		end
	end
	function SHOW.arms_folk()
		for _, kind in { "hare", "fox", "hedgehog", "duckling" } do
			for _, pose in KID do
				try(kind, kind, 1, { home = S.homes[kind] }, pose)
				S.wipe()
			end
			local a = S.kid(kind, 1, cf(O + v3(0.9, 0, 0)), { home = S.homes[kind] })
			local b = S.kid(kind, 2, cf(O - v3(0.9, 0, 0)), { home = S.homes[kind] })
			a:fight(b)
			for i = 1, 90 do
				a:step(1 / 30)
				b:step(1 / 30)
				if i > 25 then
					sample(kind, "fight", folk(a), a.trunk)
					sample(kind, "fight", folk(b), b.trunk)
				end
			end
			S.wipe()
			task.wait()
		end
		for _, kind in { "hare", "fox", "hedgehog", "duckling" } do
			for look, name in { "mum", "dad" } do
				for _, pose in { "stand", "walk", "wave", "angry" } do
					try(kind .. name, kind, look, { grown = true, home = S.homes[kind] }, pose)
					S.wipe()
				end
			end
			task.wait()
		end
		for _, kind in { "marge", "tortoise", "mole", "teacher", "heron", "nikita", "alien" } do
			for _, pose in { "stand", "walk", "wave" } do
				try(kind, kind, 1, {}, pose)
				S.wipe()
			end
			task.wait()
		end
		report()
	end
	function SHOW.arms_crew()
		local CREW = {
			stand = function() end,
			point_left = function(c)
				c:point(O + v3(-8, 7, -7))
			end,
			point_right = function(c)
				c:point(O + v3(8, 7, -7))
			end,
			point_front = function(c)
				c:point(O + v3(0, 3, -9))
			end,
			point_behind = function(c)
				c:point(O + v3(3, 3, 9))
			end,
			arms = function(c)
				c:arms(true)
			end,
			afraid = function(c)
				c:courage(30, 100)
			end,
			sticky = function(c)
				c:sticky(9)
			end,
			sit = function(c)
				c:sit(cf(O))
			end,
		}
		for _, item in { "blanket", "cocoa", "candy", "mop", "extinguisher", "plank", "can", "kid", "alien" } do
			CREW["has_" .. item] = function(c)
				c:carry(item)
			end
		end
		CREW.carry = function(c)
			local m = Instance.new("Model")
			local p = Instance.new("Part")
			p.Size, p.Anchored, p.Transparency, p.Parent = v3(1.2, 2.5, 1.2), true, 1, m
			c:carry("kid", m)
		end
		for _, job in { "work", "lamp", "mess", "fire", "up", "drink", "sing", "kid", "leak", "other" } do
			CREW["job_" .. job] = function(c)
				c:work(job .. ":1")
			end
		end
		CREW.mop_mess = function(c)
			c:carry("mop")
			task.wait(0.3)
			c:work("mess:1")
		end
		CREW.drink_cocoa = function(c)
			c:carry("cocoa")
			task.wait(0.3)
			c:work("drink")
		end
		local names = {}
		for name in CREW do
			table.insert(names, name)
		end
		table.sort(names)
		for _, animal in { "bear", "goose", "toad", "badger", "goat" } do
			for _, name in names do
				local c = S.crew(animal, cf(O))
				CREW[name](c)
				task.wait(0.12)
				for i = 1, 70 do
					-- without a place for the job: the real lamps are far below this studio
					c.fig.job, c.fig.jobAt, c.fig.seat, c.fig.arms = c.job, nil, c.seat, c.open
					c.fig:step(1 / 30, cf(O))
					if i > 25 then
						local list = {}
						for k, q in c.fig.side do
							local B = c.fig.body
							list[k] = {
								B:PointToObjectSpace(q.U.Position),
								B:PointToObjectSpace(q.F.Position),
								B:PointToObjectSpace(q.F * v3(0, -0.95, 0)),
							}
						end
						sample(animal, name, list, c.fig.trunk)
					end
				end
				S.wipe()
			end
		end
		report()
	end
end
