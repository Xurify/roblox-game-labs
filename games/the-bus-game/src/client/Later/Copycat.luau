--!strict
--[[ Copycat: the fake in the coat of one of the crew (the rules: Shared/Sim/Copycat). It is drawn as one of the crew, from the same
figure, so nothing in the drawing gives it away: what gives it away is that it is late, and the card.
  Copycat.new(o) -> self     o = { kit, crew = Crew, me = user, looks = () -> which card I look at, friend = (user) -> figure? }
  self:set(state.copycat?)   a whole state: there it stands, or it is gone
  self:hear(d)               the message "copycat"
  self:step(dt)
  self:offers(add, state)    "Check card" on it and on every friend: the prompt must not know better than you. true: it holds up its
                             card for me, and there is nothing else to do now
  self:model() -> Model? ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)

local Copycat = {}
Copycat.__index = Copycat
local v3 = Vector3.new
local WALK = 17 -- studs a second, as in the rules
local HIGH = 3 -- its middle over its feet, like a stand-in of the tester panel

local function call(part: any, name: string, ...: any)
	local f = part and part[name]
	if type(f) == "function" then
		local ok, why = pcall(f, part, ...)
		if not ok then
			warn("[Copycat] " .. name .. ": " .. tostring(why))
		end
	end
end

function Copycat.new(o: any): any
	return setmetatable({ o = o, asked = 0 }, Copycat)
end
function Copycat.model(self: any): Model?
	return self.fig and self.fig.model or self.body
end

local function gone(self: any)
	if self.fig then
		call(self.fig, "destroy")
	end
	if self.body then
		self.body:Destroy()
	end
	self.fig, self.body, self.root, self.d, self.looks = nil, nil, nil, nil, {}
	self.item, self.job, self.seat = nil, nil, nil
end
local function comes(self: any, d: any)
	gone(self)
	local body = Instance.new("Model")
	body.Name = "Copycat"
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = v3(2, 2, 1)
	root.Transparency = 1
	-- nobody ever runs into it
	root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch = true, false, false, false
	root.CFrame = CFrame.new(d.at + v3(0, HIGH, 0))
	root.Parent = body
	body.PrimaryPart = root
	body.Parent = self.o.kit.parent
	self.body, self.root = body, root
	self.at, self.to, self.face = d.at, d.at, -Vector3.zAxis
	self.d, self.looks = { id = d.id, who = d.who }, {}
	local ok, made = pcall(self.o.crew.new, self.o.kit, { UserId = d.id, Character = body }, d.animal, d.stripe)
	if ok then
		self.fig = made
	else
		warn("[Copycat] " .. tostring(made))
	end
end

-- it holds the mop as it has seen it: with the wrong end up
local function carry(self: any, item: string?)
	if self.item == item then
		return
	end
	self.item = item
	local fig = self.fig
	if item ~= "mop" and item ~= "broom" then
		call(fig, "carry", item)
		return
	end
	task.spawn(function()
		local ok, m: any = pcall(self.o.crew.thingFor, self.o.kit, item)
		if not ok or not m then
			return
		elseif self.fig ~= fig or self.item ~= item then
			m:Destroy()
			return
		end
		-- its foot is where the top was
		local _, size = m:GetBoundingBox()
		local turn = CFrame.new(0, size.Y, 0) * CFrame.Angles(math.pi, 0, 0)
		local main = m.PrimaryPart
		if main then
			main.PivotOffset *= turn
		else
			m.WorldPivot *= turn
		end
		call(fig, "carry", item, m)
	end)
end
-- where the thing is that it pretends to use
local function place(job: string): Vector3?
	local kind, rest = string.match(job, "^(%a+):?(.*)$")
	local n = tonumber(rest)
	if (kind == "window" or kind == "curtain" or kind == "pane") and n and BusPlan.WINDOWS[n] then
		return BusPlan.WINDOWS[n].at.Position
	elseif kind == "mug" and n and BusPlan.MUGS[n] then
		return BusPlan.MUGS[n]
	elseif kind == "lamp" and n and BusPlan.LAMPS[n] then
		return BusPlan.LAMPS[n]
	elseif kind == "wheel" or kind == "row" or kind == "shut" or kind == "lock" or kind == "red" or kind == "lean" then
		return BusPlan.PANEL.Position
	end
	return nil
end
local HELD: { [string]: boolean } = {
	mess = true,
	lamp = true,
	leak = true,
	work = true,
	fuse = true,
	sing = true,
	drink = true,
	fire = true,
	kid = true,
	up = true,
	burner = true,
	sew = true,
	sack = true,
	strap = true,
	pane = true,
	wipe = true,
}
local function does(self: any, job: string?)
	if self.job == job then
		return
	end
	self.job = job
	local kind = job and string.match(job, "^%a+")
	local at = if job then place(job) else nil
	self.look = at
	if job == "wheel" then
		call(self.fig, "work", "panel") -- both paws go round and round in front of it
	elseif job and kind and HELD[kind] then
		call(self.fig, "work", if kind == "pane" or kind == "wipe" then "mess:1" else job)
	else
		call(self.fig, "work", nil)
		if kind == "mug" then
			call(self.fig, "action", "pour", at)
		elseif kind == "curtain" then
			call(self.fig, "action", "blind_shut", at)
		elseif kind == "grab" or kind == "check" then
			call(self.fig, "action", "grab", at)
		elseif kind then
			call(self.fig, "action", "reach", at)
		end
	end
end
local function moves(self: any, d: any)
	if d.at then
		self.to = d.at
	end
	if next(self.looks) == nil then
		carry(self, d.item)
	end
	does(self, d.job)
	if self.seat ~= d.seat then
		self.seat = d.seat
		local s = d.seat and BusPlan.SEATS[d.seat]
		call(self.fig, "sit", if s then s.at else nil)
	end
	if d.sorry and not self.sorry then
		call(self.fig, "sticky", Tune.STICKY) -- both paws up, for something that has never happened
	end
	self.sorry = d.sorry
	if d.wave and self.at then
		call(self.fig, "point", self.at + self.face * 6 + v3(0, 7, 0))
	end
end
local function shows(self: any, by: number, on: boolean, card: any)
	self.looks[by] = if on then true else nil
	if on and by == self.o.me then
		self.asked = os.clock()
	end
	if next(self.looks) == nil then
		self.paper = nil
		local item = self.item
		self.item = "" -- anything but what it had
		carry(self, item)
	elseif card and not self.paper then
		local paper = nil
		pcall(function()
			paper = self.o.signs():card(card)
		end)
		if paper then
			self.paper = paper
			call(self.fig, "work", nil)
			call(self.fig, "carry", "card", paper)
		end
	end
end

function Copycat.set(self: any, d: any)
	if not d then
		gone(self)
		return
	end
	comes(self, d)
	moves(self, d)
	for _, user in d.looks or {} do
		shows(self, user, true, d.card)
	end
end
function Copycat.hear(self: any, d: any)
	local kit = self.o.kit
	if d.step == "on" then
		comes(self, d)
		kit.sound("step_in", d.at)
	elseif d.step == "at" and self.body then
		moves(self, d)
	elseif d.step == "check" and self.body then
		shows(self, d.by, d.on == true, d.card)
		if d.on then
			kit.sound("signs_card", self.at)
		end
	elseif d.step == "none" then
		-- a real one turns its empty paws up
		call(self.o.friend(d.user), "sticky", 1.2)
	elseif d.step == "off" then
		if not d.found and self.fig then
			call(self.fig, "point", self.at + v3(0, 8, 0))
			local fig = self.fig
			task.delay(1.2, function()
				if self.fig == fig then
					gone(self)
				end
			end)
		else
			gone(self) -- hear.plop draws what it really is, in the same place
		end
	end
end

function Copycat.step(self: any, dt: number)
	local root = self.root
	if not root then
		return
	end
	local way = v3(self.to.X - self.at.X, 0, self.to.Z - self.at.Z)
	local far = way.Magnitude
	if far > 12 then
		self.at = self.to
	elseif far > 0.02 then
		self.at += way * math.min(1, WALK * dt / far)
	end
	local look = if far > 0.3
		then way
		elseif next(self.looks) then workspace.CurrentCamera.CFrame.Position - self.at
		elseif self.look then self.look - self.at
		else self.face
	look = v3(look.X, 0, look.Z)
	if look.Magnitude > 0.05 then
		-- it turns, it does not flip
		local new = self.face:Lerp(look.Unit, 1 - math.exp(-dt * 9))
		self.face = if new.Magnitude > 0.05 then new.Unit else look.Unit
	end
	local foot = v3(self.at.X, HIGH, self.at.Z)
	root.CFrame = CFrame.lookAt(foot, foot + self.face)
	call(self.fig, "step", dt)
end

function Copycat.offers(self: any, add: any, state: any, item: string?): boolean
	local d = self.d
	if not d then
		return false
	end
	local ask = self.o.kit.ask
	local function head(): Vector3?
		return if self.root then self.at + v3(0, 3.4, 0) else nil
	end
	if self.looks[self.o.me] then
		add("grab:" .. d.id, head, "grab_kid", {
			range = 11,
			near = 0.5,
			rim = Copycat.model(self),
			act = function()
				if os.clock() - self.asked > Tune.CHECK_LOOK then
					ask("use", "grab:" .. d.id)
				end
			end,
			alt = {
				icon = "leave",
				act = function()
					ask("use", "leave:" .. d.id)
				end,
			},
		})
		return true
	end
	if item then
		return false
	end
	-- behind everything else one could mean there
	local quiet = { near = -0.12, idle = true, range = 8, rim = Copycat.model(self) }
	add("check:" .. d.id, head, "check_card", quiet)
	for _, m in state.crew do
		local fig = if m.user ~= self.o.me and m.inside and not m.curled then self.o.friend(m.user) else nil
		if fig then
			add("check:m" .. m.user, function(): Vector3?
				local c = fig.player and fig.player.Character
				local root = c and c:FindFirstChild("HumanoidRootPart")
				return if root then root.Position + v3(0, 0.4, 0) else nil
			end, "check_card", { near = -0.12, idle = true, range = 8, rim = fig.model })
		end
	end
	return false
end

return Copycat
