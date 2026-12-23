--!strict
--[[ StopKit: hosts the client part of a stop. Builds it before the bus arrives, rolls it in and out with the road.
Everything a stop may use is explained in docs/stop-interface.md. ]]
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local StopTypes = require(ReplicatedStorage.Shared.StopTypes)
local Hands = require(script.Parent.Hands)

local StopKit = {}
StopKit.wait = false -- true while the passengers are still being carved (Main)

export type Deps = {
	parent: Instance,
	folk: any, -- the Folk module
	ask: (string, any?, any?) -> (),
	sound: (string, Vector3?, number?) -> (),
}
export type Stand = {
	id: string,
	place: Model,
	part: StopTypes.ClientPart?,
	figures: { [number]: any },
	paces: { [number]: number },
	moving: { BasePart },
	rest: { CFrame },
	goals: { CFrame },
	uses: { StopTypes.Usable },
	opened: number?,
	seconds: number,
	built: boolean,
	took: number, -- seconds it took to build
	shown: boolean,
	offset: number,
	gone: boolean,
	light: { [string]: any }?,
	early: { any }, -- words that came before it was built
}

local function guard(id: string, what: string, f: () -> ())
	local ok, err = pcall(f)
	if not ok then
		warn(string.format("stop %s, %s: %s", id, what, tostring(err)))
	end
end

-- The real passengers put every new walk behind the one before. In a stop the newest one counts, so a figure can follow
-- somebody: the stop may call walk as often as it likes.
local function obey(f: any)
	local walk = f.walk
	f.walk = function(self: any, points: { Vector3 }, done: (() -> ())?)
		StopKit.halt(self)
		walk(self, points, done)
	end
end
-- forgets what it was about to do, but lets it finish getting up
function StopKit.halt(f: any)
	local todo = f.todo
	if todo then
		local first = todo[1]
		if first and first.kind == "stand" then
			f.todo = { first }
		else
			f.todo, f.at, f.index = {}, 0, 1
		end
	end
end
-- one frame of a figure that should walk about so many studs a second instead of its own pace
function StopKit.hurry(f: any, dt: number, pace: number)
	local rig = f.rig
	local k = pace / (if rig then rig.speed else 8.5)
	local n = math.clamp(math.ceil(k), 1, 4)
	for _ = 1, n do
		f:step(dt * k / n)
	end
end

local function view(which: string)
	local p = Players.LocalPlayer
	if which == "third" then
		p.CameraMode = Enum.CameraMode.Classic
		p.CameraMaxZoomDistance = 16
		p.CameraMinZoomDistance = 16
	else
		p.CameraMinZoomDistance = 0.5
		p.CameraMaxZoomDistance = 0.5
		p.CameraMode = Enum.CameraMode.LockFirstPerson
	end
end

function StopKit.prepare(deps: Deps, card: any): Stand?
	local rules = ReplicatedStorage.Shared.Sim.Stops
	local seen = script.Parent.Stops
	local ruleModule, partModule = rules:FindFirstChild(card.id), seen:FindFirstChild(card.id)
	if not ruleModule or not partModule then
		warn("stop not found: " .. tostring(card.id))
		return nil
	end
	local rule = (require :: any)(ruleModule) :: StopTypes.Rule
	local place = Instance.new("Model")
	place.Name = "Stop_" .. card.id
	local s: Stand = {
		id = card.id,
		place = place,
		part = nil,
		figures = {},
		paces = {},
		moving = {},
		rest = {},
		goals = {},
		uses = {},
		opened = nil,
		seconds = rule.seconds,
		built = false,
		took = 0,
		shown = false,
		offset = -1e4,
		gone = false,
		light = nil,
		early = {},
	}
	local function now(): number
		return if s.opened then workspace:GetServerTimeNow() - s.opened else 0
	end
	local kit: StopTypes.Kit = {
		place = place,
		order = card.order,
		guests = card.guests,
		me = Players.LocalPlayer,
		now = now,
		left = function()
			return s.seconds - now()
		end,
		ask = function(what, data)
			deps.ask("stop", what, data)
		end,
		figure = function(i, at)
			local g = card.guests[i]
			local f = deps.folk.new(place, g.kind, g.seed, g.version)
			f:sit(at, true)
			-- whoever is not looked at skips steps; without the first one it stands nowhere and rides through the bus
			f.debt = 0.1
			f:step(0)
			obey(f)
			s.figures[i] = f
			return f
		end,
		pace = function(i, studs)
			s.paces[i] = studs
		end,
		use = function(at, range, icon, act)
			local u = Hands.add({
				at = at,
				range = range,
				icon = icon,
				act = act,
				ok = function()
					return s.opened ~= nil and not s.gone
				end,
			})
			table.insert(s.uses, u)
			return u
		end,
		light = function(goal, seconds)
			if goal then
				if not s.light then
					s.light = {}
				end
				local was = s.light :: { [string]: any }
				for k in goal do
					if was[k] == nil then
						was[k] = (Lighting :: any)[k]
					end
				end
				TweenService:Create(Lighting, TweenInfo.new(seconds), goal):Play()
			elseif s.light then
				TweenService:Create(Lighting, TweenInfo.new(seconds), s.light):Play()
				s.light = nil
			end
		end,
		sound = deps.sound,
		view = view,
		hold = Hands.hold,
	}
	local began = os.clock()
	task.spawn(function()
		while StopKit.wait and os.clock() - began < 6 do
			task.wait()
		end
		guard(card.id, "new", function()
			local part = (require :: any)(partModule).new(kit, rule.plan(card.order))
			if s.gone then
				pcall(part.destroy)
				return
			end
			s.part = part
		end)
		for _, d in place:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(s.moving, d)
				table.insert(s.rest, d.CFrame)
			end
		end
		s.goals = table.clone(s.rest)
		s.took = os.clock() - began
		s.built = true
	end)
	return s
end

-- z = how far it still is: negative = ahead of the bus, positive = behind it. pose = where it stands on the winding road
function StopKit.roll(s: Stand, z: number, parent: Instance, pose: CFrame?)
	if not s.built then
		return
	end
	if not s.shown then
		if z < -430 then
			return
		end
		s.shown = true
		s.place.Parent = parent
		s.place:SetAttribute("ShownAt", z)
		if z > -390 and z < -1 then
			-- a slow computer: it was not ready in time. It comes out of the night instead of popping up
			task.spawn(function()
				local k = 0
				while k < 1 and not s.gone do
					k = math.min(1, k + RunService.PreRender:Wait() / 0.9)
					for _, p in s.moving do
						p.LocalTransparencyModifier = 1 - k * k
					end
				end
			end)
		end
	end
	if math.abs(z - s.offset) < 0.01 then
		return
	end
	s.offset = z
	local by = pose or CFrame.new(0, 0, z)
	if z == 0 then
		by = CFrame.identity
	end
	for i, c in s.rest do
		s.goals[i] = by * c
	end
	workspace:BulkMoveTo(s.moving, s.goals, Enum.BulkMoveMode.FireCFrameChanged)
end

function StopKit.hear(s: Stand, what: string, data: any)
	if not s.built then
		table.insert(s.early, { what, data })
		return
	end
	local p = s.part
	if p and p.hear then
		guard(s.id, "hear " .. what, function()
			(p.hear :: any)(what, data)
		end)
	end
end

function StopKit.arrived(s: Stand, parent: Instance, at: number)
	-- a slow computer: the place has to be there now
	local t = os.clock()
	while not s.built and os.clock() - t < 6 do
		task.wait()
	end
	StopKit.roll(s, 0, parent)
	s.opened = at
	local p = s.part
	if p and p.arrived then
		guard(s.id, "arrived", p.arrived)
	end
	for _, e in s.early do
		StopKit.hear(s, e[1], e[2])
	end
	s.early = {}
end

function StopKit.leaving(s: Stand)
	s.gone = true
	view("first")
	Hands.hold(false)
	for _, u in s.uses do
		u.remove()
	end
	local p = s.part
	if p and p.leaving then
		guard(s.id, "leaving", p.leaving)
	end
	if s.light then
		TweenService:Create(Lighting, TweenInfo.new(2), s.light):Play()
		s.light = nil
	end
	-- where everything stands now is where it starts to roll away
	s.moving, s.rest = {}, {}
	for _, d in s.place:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(s.moving, d)
			table.insert(s.rest, d.CFrame)
		end
	end
	s.goals = table.clone(s.rest)
	s.offset = 0
end

function StopKit.step(s: Stand, dt: number)
	if not s.built then
		return
	end
	local p = s.part
	if p and p.step then
		local ok, err = pcall(p.step, dt)
		if not ok then
			warn(string.format("stop %s, step: %s", s.id, tostring(err)))
			p.step = nil
		end
	end
	if s.opened and not s.gone then
		for i, f in s.figures do
			local pace = s.paces[i]
			if pace then
				StopKit.hurry(f, dt, pace)
			else
				f:step(dt)
			end
		end
	end
end

function StopKit.destroy(s: Stand)
	s.gone = true
	local p = s.part
	if p and p.destroy then
		guard(s.id, "destroy", p.destroy)
	end
	for _, u in s.uses do
		u.remove()
	end
	s.place:Destroy()
end

-- the place around the depot or any other: what the road has to leave free
function StopKit.area(id: string): any
	local a = BusPlan.STOP
	return { id = id, x0 = a.x0, x1 = a.x1, z0 = a.z0, z1 = a.z1 }
end

return StopKit
