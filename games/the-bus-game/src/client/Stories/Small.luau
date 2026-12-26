--!strict
--[[ Small: what you see of the three stories after trip 20 (the rules: Shared/Sim/Small), of Marge when she rides along (Shared/Sim/Turns)
and of whoever holds something out to you in Lou's hall (Shared/Sim/Hand). A part of client/Stories; `self` is its tale and U what it lends.
  Small(U) -> { BEGIN, DID, sync, stops, ends, who, offers, hall, handed, marge, step } ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Hand = require(ReplicatedStorage.Shared.Sim.Hand)
local Rules = require(ReplicatedStorage.Shared.Sim.Stories)
local Things = require(script.Parent.Things)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin = math.pi, math.sin
local SPOTS: { [string]: any } = Rules.spots(BusPlan)
local OUTWARD = ang(0, pi / 2, 0) -- somebody outside who looks at the bus
local DESK, COUNTER = v3(33, 8.4, -46), v3(36.4, 4, -31.6) -- Marge behind her window, Lou behind his counter
local ABOARD = CFrame.lookAt(v3(4.2, 0, -19.6), v3(1, 0, -8)) -- where Marge stands in the bus (Sim/Turns)
local HAND = CFrame.lookAt(BusPlan.HAND, v3(16, BusPlan.HAND.Y, -4.5)) -- looks at where everybody begins
local AWAY = v3(24.5, BusPlan.HAND.Y, -30)
local WHO: { [string]: { any } } = {
	marge = { "hound", 37 },
	lou = { "tortoise", 31 },
	june = { "beaver", 1 },
	albert = { "mole", 1 },
	park = { "teacher", 1 },
	boss = { "heron", 1 },
	fish = { "shark", 1, "fam_16" }, -- Nika's mother
}
-- what they always have in a paw. It is put away while they hold something out
local OWN: { [string]: { [string]: boolean } } = {
	marge = { own = true },
	lou = { wrench = true },
	albert = { lantern = true },
	park = { book = true },
	boss = { board = true, pencil = true },
}
-- how far in front of the paws a thing is held, so that it does not go into anybody
local BELLY: { [string]: CFrame } = {
	lou = cf(0, -0.1, -0.42),
	june = cf(0, -0.05, -0.34),
	albert = cf(0, 0, -0.34),
	marge = cf(0, -0.2, -0.12) * ang(0.12, 0, 0),
}
-- in the hall, from its middle: the name on the side of Lou's boat, and the small shelf under Marge's window
local STAYS: { [string]: CFrame } = {
	board = cf(-19.2, 5.05, 17) * ang(0, -pi / 2, 0) * ang(-0.42, 0, 0),
	nest = cf(30.5, 4.7, -46.4) * ang(0, -pi / 2, 0),
}

local function puts(name: string, f: any, away: boolean): ()
	local own = OWN[name]
	local show: ((any, any, boolean) -> ())? = f.show
	if own and f.pieces and show then
		for _, piece in f.pieces do
			if own[piece.joint] then
				show(f, piece, not away)
			end
		end
	end
end

return function(U: any): any
	local Small = { BELLY = BELLY, puts = puts, BEGIN = {} :: { [string]: any }, DID = {} :: { [string]: any } }
	local call = U.call

	local function shop(self: any): any
		local o: any = self.o
		return o.shop()
	end
	-- Lou and Marge are only there once: while one of them stands somewhere else, the place in the hall is empty
	local function out(self: any, name: string, gone: boolean)
		local hall: any = shop(self)
		local f: any = if hall then hall[name] else nil
		if f and f.model then
			f.model.Parent = if gone then nil else hall.model
		end
	end
	local function holds(name: string, f: any, what: string?)
		f.giftId = what
		if not what then
			call(f, "card", nil)
			puts(name, f, false)
			return
		end
		task.spawn(function()
			local m = Things.get(what, BELLY[name] or cf(0, 0, -0.12))
			if m and f.giftId == what and f.model and f.model.Parent then
				call(f, "card", m)
				puts(name, f, true)
			elseif m then
				m:Destroy()
			end
		end)
	end
	local function thing(self: any, s: any, what: string, at: CFrame, ready: ((any) -> ())?)
		task.spawn(function()
			local m = Things.get(what)
			if m and self.scene == s then
				m:PivotTo(at)
				m.Parent = self.kit.parent
				table.insert(s.things, m)
				if ready then
					ready(m)
				end
			elseif m then
				m:Destroy()
			end
		end)
	end
	local function albert(self: any, what: string?)
		U.enter(self, "albert", "mole", 1, { grown = true }, cf(SPOTS.porch) * OUTWARD, true, function(f)
			call(f, "wave", 2)
			if what then
				holds("albert", f, what)
			end
		end)
	end
	-- Mrs. Park comes from her gate to the door, as in her own story
	local function park(self: any, now: boolean, what: string?)
		U.BEGIN.park(self, 9, now)
		local f = self.scene and self.scene.park
		if f and what then
			holds("park", f, what)
		end
	end

	-- ------------------------------------------------------------ Lou's boat
	function Small.BEGIN.boat(self: any, n: number, now: boolean)
		if n == 2 then
			park(self, now, "plank")
		elseif n == 3 then
			U.scene(self).home = true
			albert(self, "board")
		end
	end
	function Small.DID.plank(self: any)
		local f = self.scene and self.scene.park
		if f then
			holds("park", f, nil)
			call(f, "nod")
		end
		self.kit.sound("take_plank", SPOTS.door)
	end
	function Small.DID.board(self: any)
		local p = self.people.albert
		if p then
			holds("albert", p.f, nil)
			call(p.f, "proud")
		end
		self.kit.sound("take_plank", SPOTS.porch)
	end
	-- ------------------------------------------------------------ Marge's pigeon
	function Small.BEGIN.pigeon(self: any, n: number, now: boolean)
		if n == 2 then
			local s = U.scene(self)
			thing(self, s, "pigeon", cf(SPOTS.pigeon) * ang(0, 0.3, 0), function(m)
				s.bird = m
			end)
		elseif n == 3 then
			park(self, now, "yarn")
		end
	end
	function Small.DID.crumbs(self: any)
		local s = self.scene
		if s then
			s.eats = self.t
			thing(self, s, "crumbs", cf(SPOTS.pigeon + v3(0.25, 0, 0.75)))
		end
		self.kit.sound("take_bread", SPOTS.pigeon)
	end
	-- ------------------------------------------------------------ Arthur Cole's ticket
	function Small.BEGIN.ticket(self: any, n: number, now: boolean)
		local s = U.scene(self)
		if n == 1 then
			local at = SPOTS.door + v3(2.6, 0, 2.6)
			U.enter(self, "boss", "heron", 1, { grown = true }, cf(at) * OUTWARD, true, function(f)
				call(f, "start", "write", 2.4)
			end)
		elseif n == 3 then
			local at = SPOTS.aboard
			local look = ang(0, -pi / 2, 0)
			U.enter(
				self,
				"boss",
				"heron",
				1,
				{ grown = true },
				if now then cf(at) * look else cf(BusPlan.IN),
				false,
				function(f)
					holds("boss", f, "ticket")
					if not now then
						U.walk(f, { v3(0, 0, BusPlan.IN.Z + 2), v3(0, 0, at.Z), at }, look, 8)
					end
				end
			)
		else
			s.home = true
			albert(self)
			if n == 4 then
				local at = SPOTS.porch + v3(-1.2, 0, 3)
				U.enter(
					self,
					"boss",
					"heron",
					1,
					{ grown = true },
					if now then cf(at) * OUTWARD else BusPlan.STEP_OUT,
					true,
					function(f)
						if not now then
							U.walk(f, { at }, OUTWARD, 7)
						end
					end
				)
			end
		end
	end
	function Small.DID.punch(self: any)
		self.kit.sound("ticket_tear", SPOTS.aboard)
		local p = self.people.boss
		if p then
			holds("boss", p.f, nil)
			call(p.f, "nod")
		end
	end

	-- ------------------------------------------------------------ Marge on the bus
	local function margeRides(self: any)
		local on = self.state.marge ~= nil
		out(self, "marge", on)
		if on and not self.people.marge then
			U.enter(self, "marge", "hound", 37, { grown = true }, ABOARD, false)
		elseif not on and self.people.marge then
			U.remove(self, "marge")
		end
	end
	function Small.marge(self: any, d: any)
		local p = self.people.marge
		if d.step == "count" then
			call(p and p.f, "start", "note", 2.2)
			self.kit.sound("signs_pen", ABOARD.Position)
		elseif d.step == "cocoa" then
			call(p and p.f, "pleased")
			self.kit.sound("kid_care", ABOARD.Position)
		elseif d.step == "off" then
			margeRides(self)
		end
	end

	-- ------------------------------------------------------------ somebody holds something out
	local function away(self: any)
		local g = self.giver
		self.giver = nil
		if not g then
			return
		end
		if not g.f then
			out(self, g.who, false)
			return
		end
		holds(g.who, g.f, nil)
		call(g.f, "nod")
		g.left = 5
		self.gone = self.gone or {}
		table.insert(self.gone, g)
		U.walk(g.f, { AWAY }, nil, 8, function()
			g.left = 0
		end)
	end
	-- id: what is held out to you from now on. nil: nobody stands there any more
	function Small.handed(self: any, id: string?, took: string?)
		local now = self.giver
		if now and now.id == id then
			return
		end
		if took then
			-- a badge is sewn on right there
			self.kit.sound(if string.sub(took, 1, 6) == "badge_" then "patch_sew" else "take_can", BusPlan.HAND)
		end
		if now then
			away(self)
		end
		local g = Hand.find(id)
		if not g or not self.state or self.state.phase ~= "workshop" then
			return
		end
		local new: any = { id = g.id, who = g.who, line = g.line, since = self.t }
		self.giver = new
		task.spawn(function()
			local q = WHO[g.who]
			local ok, f = pcall(self.kit.folk.new, self.kit.parent, q[1], q[2], { grown = true, home = q[3] })
			if not ok or not f then
				warn("[Stories] " .. g.who .. ": " .. tostring(f))
				return
			elseif self.giver ~= new then
				f:destroy()
				return
			end
			call(f, "place", HAND)
			holds(g.who, f, g.id)
			new.f, new.at = f, self.t
			out(self, g.who, true)
		end)
	end
	-- the bus has left: whoever stood there stays behind with the hall
	local function sweep(self: any)
		local list = self.gone or {}
		if self.giver then
			table.insert(list, self.giver)
		end
		for _, g in list do
			if g.f then
				g.f:destroy()
			end
			out(self, g.who, false)
		end
		self.gone, self.giver = nil, nil
	end

	-- ------------------------------------------------------------ what stays in the hall
	function Small.hall(self: any)
		local hall, state = shop(self), self.state
		if not hall or not state then
			return
		end
		local steps, tale = state.stories or {}, state.tale
		local pigeon = steps.pigeon or 0
		-- it is missing until the end of its story
		local missing = pigeon >= 1 and pigeon < 4 or tale ~= nil and tale.id == "pigeon" and tale.n == 1
		for _, name in { "pigeon", "head" } do
			local p = hall[name]
			if p then
				p.Transparency = if missing then 1 else 0
			end
		end
		self.stays = self.stays or {}
		for name, on in { board = (steps.boat or 0) >= 4, nest = pigeon >= 4 } :: { [string]: boolean } do
			local m: any = self.stays[name]
			if on and not m and hall.model.WorldPivot == CFrame.identity then
				self.stays[name] = true
				task.spawn(function()
					local new = Things.get(name)
					if not new or hall.model.WorldPivot ~= CFrame.identity then
						self.stays[name] = nil
						if new then
							new:Destroy()
						end
						return
					end
					new:PivotTo(STAYS[name])
					for _, p: any in new:GetDescendants() do
						if p:IsA("BasePart") and hall.home then
							hall.home[p] = p.CFrame
						end
					end
					new.Parent = hall.model
					self.stays[name] = new
				end)
			elseif not on and m and m ~= true then
				self.stays[name] = nil
				m:Destroy()
			end
		end
	end

	function Small.sync(self: any)
		margeRides(self)
		Small.hall(self)
		if self.state.phase ~= "workshop" then
			sweep(self)
		end
	end
	function Small.ends(self: any)
		local p = self.people.boss
		if p then
			if p.out then
				U.leaves(self, "boss")
			else
				p.leaves = true -- he gets off at the next stop
			end
		end
	end
	function Small.who(self: any, by: string): any
		local p = self.people[by]
		if p then
			return p.f
		end
		local story = self.state and self.state.story
		local hall = shop(self)
		if by == "marge" then
			return if self.state and self.state.marge
				then ABOARD.Position + v3(0, 5, 0)
				else hall and hall.marge or DESK
		elseif by == "lou" and story and story.id == "boat" then
			return hall and hall.lou or COUNTER
		elseif by == "boss" and story and story.id == "ticket" then
			return (if story.n == 3 then SPOTS.aboard elseif story.n == 4 then SPOTS.porch else SPOTS.door)
				+ v3(0, 6.5, 0)
		end
		return nil
	end
	function Small.offers(self: any, add: (string, any, string, any?) -> (), item: string?)
		local state = self.state
		local g = self.giver
		if state.phase == "workshop" and g and g.f then
			add("hand:take", BusPlan.HAND + v3(0, 2.8, 0), "gift_take", { range = 9, near = 0.16, rim = g.f.model })
		end
		if state.marge and not state.marge.cocoa and item == "cocoa" then
			local p = self.people.marge
			add("marge", ABOARD.Position + v3(0, 3, 0), "cocoa_give", { range = 8, near = 0.12, rim = p and p.f.model })
		end
		local ask = state.story and state.story.ask
		if item then
			return
		elseif ask == "plank" then
			add("story:plank", SPOTS.door + v3(0, 2.4, 0), "gift_take", { range = 12, near = 0.12 })
		elseif ask == "board" then
			local p = self.people.albert
			add(
				"story:board",
				SPOTS.porch + v3(0, 2.4, 0),
				"gift_take",
				{ range = 12, near = 0.12, rim = p and p.f.model }
			)
		elseif ask == "crumbs" then
			add("story:crumbs", SPOTS.pigeon + v3(0, 0.9, 0), "story_crumbs", { range = 10, near = 0.1 })
		elseif ask == "punch" then
			local p = self.people.boss
			add(
				"story:punch",
				SPOTS.aboard + v3(0, 3, 0),
				"story_punch",
				{ range = 10, near = 0.12, rim = p and p.f.model }
			)
		end
	end

	function Small.step(self: any, dt: number)
		local state, s = self.state, self.scene
		local g = self.giver
		if g and g.f then
			call(g.f, "step", dt)
			-- not while Lou or Marge says hello
			if g.line and self.t - g.at > 1.6 then
				self.kit.say(g.line, g.f)
				call(g.f, "talk", 3)
				g.line = nil
			end
		end
		for i = #(self.gone or {}), 1, -1 do
			local o = self.gone[i]
			call(o.f, "step", dt)
			o.left -= dt
			if o.left <= 0 then
				table.remove(self.gone, i)
				o.f:destroy()
				if not (self.giver and self.giver.who == o.who) then
					out(self, o.who, false)
				end
			end
		end
		if state.phase ~= "workshop" and (self.giver or self.gone and #self.gone > 0) then
			sweep(self)
		end
		-- the two of the hall are carved after the hall itself
		if self.t > (self.lookAgain or 0) then
			self.lookAgain = self.t + 1
			if state.marge then
				out(self, "marge", true)
			end
			if self.giver and self.giver.f then
				out(self, self.giver.who, true)
			end
		end
		-- the pigeon looks about, and pecks when there is something to peck
		if s and s.bird then
			local t = self.t
			local peck = if s.eats then math.max(0, sin((t - s.eats) * 7)) * 0.55 else 0
			s.bird:PivotTo(cf(SPOTS.pigeon) * ang(0, 0.3 + sin(t * 0.9) * 0.35, 0) * ang(peck, 0, 0))
		end
	end
	return Small
end
