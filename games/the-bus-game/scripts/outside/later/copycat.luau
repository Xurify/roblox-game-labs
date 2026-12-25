--!nocheck
-- a friend mops, and ten seconds later somebody in the same coat mops where nothing is, with the wrong end down
return function(e)
	local v3, cf = e.v3, e.cf
	local Figure = e.client("Crew/Figure")
	local Goods = e.client("Folk/Goods")
	local HOLD = { mop = { "pole", 1 }, cocoa = { "mug", 1.75 }, card = { "hug", 0.9 } }
	local function stand(user, at)
		return { UserId = user, at = at }
	end
	-- Crew without its cabin and its remotes: the figure itself, moved by whoever has it
	local Crew = {}
	Crew.__index = Crew
	function Crew.new(_, player, animal, stripe)
		local self = setmetatable({ player = player, fig = Figure.new(e.WORLD, animal, stripe) }, Crew)
		self.model = self.fig.model
		return self
	end
	function Crew.thingFor(_, item)
		local m = Goods.thing(item)
		-- the pivot of a stand-in is a field of the model, not of its first part
		m.PrimaryPart, m.WorldPivot, m.pivot = nil, cf(), nil
		return setmetatable(m, {
			__newindex = function(t, k, v)
				rawset(t, k, v)
			end,
		})
	end
	function Crew:carry(item, model)
		self.fig.item = item
		self.fig:hold(nil)
		if item then
			local m = model or Goods.thing(item)
			if model and rawget(m, "WorldPivot") then
				m.pivot = m.WorldPivot
			end
			self.fig:hold(m, HOLD[item][1], if model then 1 else HOLD[item][2])
		end
	end
	function Crew:work(job)
		self.fig.job = job
	end
	function Crew:sit(at)
		self.fig.seat = at
	end
	function Crew:sticky(s)
		self.fig:sticky(s)
	end
	function Crew:point(at)
		self.fig:point(at)
	end
	function Crew:action(k, at)
		self.fig:action(k, at)
	end
	function Crew:step(dt)
		local root = self.player.root and self.player.root() or self.player.Character
		self.fig:step(dt, root)
	end
	local function run(list, seconds)
		for _ = 1, math.round(seconds * 60) do
			for _, f in list do
				f(1 / 60)
			end
		end
	end
	local friend = Crew.new(nil, stand(2), "badger", 3)
	local where = cf(0.2, 0, -5.5) * e.R.CFrame.Angles(0, 0.5, 0)
	friend.player.root = function()
		return where
	end
	friend:carry("mop")
	friend:work("mess:1")

	local Copycat = e.client("Later/Copycat")
	local mimic = Copycat.new({
		kit = { parent = e.WORLD, sound = function() end, ask = function() end },
		crew = setmetatable({
			new = function(k, player, animal, stripe)
				player.root = function()
					local r = player.Character.PrimaryPart
					return r.CFrame * cf(0, -3, 0)
				end
				return Crew.new(k, player, animal, stripe)
			end,
		}, { __index = Crew }),
		me = 1,
		signs = function()
			return nil
		end,
		friend = function()
			return friend
		end,
	})
	mimic:hear({ step = "on", id = 900, who = 2, animal = "badger", stripe = 3, at = v3(0, 0, -12) })
	mimic:hear({ step = "at", at = v3(-0.6, 0, 3.5), item = "mop", job = "mess:1" })
	local all = {
		function(dt)
			friend:step(dt)
		end,
		function(dt)
			mimic:step(dt)
		end,
	}
	run(all, 2.4)
	e.shot("copycat-mops", v3(-1.6, 5.2, -14.6), v3(0.2, 2.6, 0), 60)
	e.shot("copycat-close", v3(2.6, 4.6, -1.6), v3(-0.6, 2.7, 3.5), 50)
	-- both paws up, sorry for something that has never happened
	mimic:hear({ step = "at", at = v3(-0.6, 0, 3.5), sorry = true })
	run(all, 0.6)
	e.shot("copycat-sorry", v3(1.6, 4.8, -4), v3(-0.6, 2.7, 3.5), 50)
	-- its card
	local card = e.kit.obj("Model")
	local paper = e.kit.obj("Part")
	paper.Size, paper.Color, paper.CFrame, paper.Parent = v3(1.6, 1, 0.05), e.R.Color3.fromRGB(246, 235, 210), cf(), card
	card.PrimaryPart = paper
	e.kit.camera.CFrame = cf(0, 5, -4)
	mimic.o.signs = function()
		return {
			card = function()
				return card
			end,
		}
	end
	mimic:hear({ step = "check", by = 1, on = true, card = {} })
	run(all, 3.2)
	e.shot("copycat-card", v3(0.4, 4.8, -3.2), v3(-0.6, 2.9, 3.5), 50)
end
