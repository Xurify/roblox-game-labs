--!strict
--[[ The best fright of the round, shown twice at the same moment: left the one who did it, right the one who saw it. Two
small sets side by side in front of one camera, each in its own season, each with only what that family could see.

  local s = Stage.new(clip, people)   s:step(dt) -> finished?   s:destroy() ]]
local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Folk = require(script.Parent.Look.Folk)
local Lantern = require(script.Parent.Look.Lantern)
local Make = require(script.Parent.Look.Make)
local Paint = require(script.Parent.Look.Paint)
local Sound = require(script.Parent.Sound)
local Things = require(script.Parent.Look.Things)
local World = require(script.Parent.Look.World)

local Stage = {}
Stage.__index = Stage

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local WIDE = 17 -- studs of the room each half shows
local GAP = 0.6
local CENTRE = V(0, 600, 0)

type Half = {
	season: number,
	who: number, -- the person this half belongs to
	cell: string,
	x0: number,
	origin: Vector3,
	person: Folk.Person,
	lights: { [number]: Lantern.Lantern },
	props: { [string]: Things.Prop },
	last: { any }, -- the last place inside the house
	fled: number, -- seconds since this person ran out of the house
	away: number, -- which way: away from the thing
	fell: boolean, -- the lantern lies on the floor
	level: number, -- height of the floor the camera looks at, over the floor of the cell
}
export type Stage = typeof(setmetatable(
	{} :: {
		folder: Folder,
		clip: any,
		halves: { Half },
		t: number,
		last: number,
		used: number,
		speed: number,
		struck: boolean,
		finish: number,
		middle: Vector3,
	},
	Stage
))

function Stage.new(clip: any): Stage
	local folder = Instance.new("Folder")
	folder.Name = "Stage"
	folder.Parent = workspace
	local scare = clip.scare
	-- where the two stood at the fright itself decides what is shown
	local thing = House.thing[scare.thing]
	local tx = if thing.kind == "carry" then clip.spots[1][1] else thing.x
	local self = setmetatable({
		folder = folder,
		clip = clip,
		halves = {},
		t = clip.from,
		last = clip.from,
		used = 0,
		speed = 0.85,
		struck = false,
		finish = clip.frames[#clip.frames].t,
		middle = CENTRE,
	}, Stage) :: Stage
	for i, id in { scare.by, scare.victim } do
		local p = clip.spots[i]
		local cell: string = p[8]
		local k = House.cells[cell]
		local season = if i == 1 then scare.family else 3 - scare.family
		local mid = (p[1] + math.clamp(tx, p[1] - 9, p[1] + 9)) / 2
		local x0 = math.clamp(mid - WIDE / 2, k.x0, math.max(k.x0, k.x1 - WIDE))
		-- the camera looks to the back of the house, so larger x is on the left of the screen
		local left = (if i == 1 then GAP / 2 else -WIDE - GAP / 2)
		-- high up on the stairs the picture goes up too
		local level = math.max(0, p[2] - k.y - 3)
		local origin = CENTRE + V(left - x0, -k.y - level, 0)
		World.set(cell, folder, origin, x0, x0 + WIDE)
		local half: Half = {
			season = season,
			who = id,
			cell = cell,
			x0 = x0,
			origin = origin,
			person = Folk.new(clip.names[id], season, folder),
			lights = {},
			props = {},
			last = p,
			fled = 0,
			away = if p[1] < tx then -1 else 1,
			fell = false,
			level = level,
		}
		for _, t in House.things do
			if clip.before[t.id] ~= nil then
				local inside = t.cell == cell or t.kind == "door" or t.kind == "carry"
				if inside then
					local prop = Things.build(t, folder, World.foot(t, t.x, t.z, t.y, t.yaw, origin), season)
					local near = t.x > x0 - 1.2 and t.x < x0 + WIDE + 1.2
					local same = House.cells[t.cell].y == k.y
					if t.kind == "door" and (t.id == "door5" and cell ~= "landing") then
						near = false
					end
					if t.kind ~= "carry" and not (near and same) then
						prop.model:Destroy()
					else
						prop.set(clip.before[t.id], true)
						if t.kind == "carry" then
							prop.place(C(0, -900, 0))
						end
						half.props[t.id] = prop
					end
				end
			end
		end
		self.halves[i] = half
	end
	-- a dark room round both, so that nothing else is in the picture
	Make.part(folder, V(160, 90, 1), C(CENTRE + V(0, 6, 40)), Paint.Ink)
	Make.part(folder, V(GAP, 16, 24), C(CENTRE + V(0, 6, 11)), Paint.Ink)
	return self
end

local function at(frames: { any }, t: number): (any, any, number)
	for i = #frames, 1, -1 do
		if frames[i].t <= t then
			local b = frames[i + 1] or frames[i]
			local a = frames[i]
			return a, b, if b.t > a.t then math.clamp((t - a.t) / (b.t - a.t), 0, 1) else 0
		end
	end
	return frames[1], frames[1], 0
end

local function mix(a: number, b: number, w: number): number
	return a + (b - a) * w
end
local function turn(a: number, b: number, w: number): number
	return a + ((b - a + math.pi) % (2 * math.pi) - math.pi) * w
end

function Stage.step(self: Stage, dt: number): boolean
	local clip = self.clip
	local scare = clip.scare
	-- slow down for the moment itself
	local slow = if math.abs(self.t - scare.t) < 0.35 then 0.45 else 1
	self.t = math.min(self.t + dt * self.speed * slow, self.finish)
	local a, b, w = at(clip.frames, self.t)
	for i, h in self.halves do
		local pa, pb = a.people[h.who], b.people[h.who]
		local function spot(p: any, q: any): Vector3
			return h.origin + V(mix(p[1], q[1], w), mix(p[2], q[2], w), mix(p[3], q[3], w))
		end
		local speed = math.sqrt((pb[1] - pa[1]) ^ 2 + (pb[3] - pa[3]) ^ 2) / math.max(b.t - a.t, 0.05)
		local lit = pa[6] == 1
		if h.person.lantern.lit and not lit and i == 2 and self.t >= scare.t and not h.fell then
			-- it falls out of the hand
			h.fell = true
			local l = Lantern.new(h.season, self.folder)
			l:place(h.person.lantern.cf)
			l:fall(h.origin.Y + h.last[2], function() end)
		end
		if h.person.lantern.lit ~= lit then
			h.person:light(lit)
		end
		local where, yaw = spot(pa, pb), turn(pa[4], pb[4], w)
		if pa[8] == "porch" then
			-- a jump, and then out of the picture as fast as the legs go
			h.fled += dt * slow
			local run = math.max(0, h.fled - 0.35) * 15
			where, speed = h.origin + V(h.last[1] + h.away * run, h.last[2], h.last[3]), if run > 0 then 15 else 0
			yaw = if run > 0 then -h.away * math.pi / 2 else h.last[4]
		elseif pb[8] == "porch" then
			where, yaw, speed = spot(pa, pa), pa[4], 0
			h.last = pa
		else
			h.last = pa
		end
		-- whoever runs out of the picture is gone, and does not walk on in the other half
		local across = where.X - h.origin.X
		if across < h.x0 + 0.4 or across > h.x0 + WIDE - 0.4 or math.abs(where.Y - CENTRE.Y) > 6 then
			where = V(0, -900, 0)
		end
		h.person:place(where, yaw, speed, dt)
		-- the others: only their lanterns
		for id, qa in a.people do
			if (id > 4) ~= (h.who > 4) then
				local qb = b.people[id]
				local inside = qa[6] == 1
					and math.abs(qa[2] - House.cells[h.cell].y - h.level) < 6
					and qa[1] > h.x0 + 0.3
					and qa[1] < h.x0 + WIDE - 0.3
					and qa[8] == h.cell
				local l = h.lights[id]
				if inside then
					if not l then
						l = Lantern.new(3 - h.season, self.folder)
						h.lights[id] = l
					end
					local face = turn(qa[4], qb[4], w)
					l:place(C(spot(qa, qb)) * A(0, face, 0) * C(0.7, 3.3, -1.2))
				end
				if l and l.lit ~= inside then
					if not inside and id == scare.victim and self.t >= scare.t then
						-- the one thing you see of a frightened person: the light falls
						l.lit = false
						l:fall(h.origin.Y + clip.spots[2][2], function() end)
					else
						l:on(inside)
						if not inside then
							l:place(C(0, -900, 0))
						end
					end
				end
			end
		end
		-- carried and flying things
		for id, prop in h.props do
			if prop.kind == "carry" then
				local t = House.thing[id]
				local place: CFrame? = nil
				for pid, qa in a.people do
					if qa[7] == id and qa[8] == h.cell then
						local qb = b.people[pid]
						place = C(spot(qa, qb) + V(0, 3 - t.y, 0)) * A(0, turn(qa[4], qb[4], w), 0) * C(0, 0, -1.6)
					end
				end
				local m = a.moved[id]
				if m and math.abs(m[2] - House.cells[h.cell].y) < 8 then
					place = C(h.origin + V(m[1], m[2] - t.y, m[3])) * A(0, m[4], 0)
				end
				if place then
					local x = (place :: CFrame).X - h.origin.X
					if x > h.x0 + 0.5 and x < h.x0 + WIDE - 0.5 then
						prop.place(place :: CFrame)
					else
						prop.place(C(0, -900, 0))
					end
				end
			end
			prop.step(dt)
		end
		for _, u in clip.uses do
			if u.t > self.last and u.t <= self.t then
				local prop = h.props[u.id]
				if prop then
					if Things.isPulse(prop.kind) then
						prop.pulse()
					else
						prop.set(u.on)
					end
					if u.family ~= h.season then
						prop.shed(u.family)
					end
				end
			end
		end
		if i == 2 and not self.struck and self.t >= scare.t then
			self.struck = true
			h.person:jump()
			Sound.play("boo", 0.8)
			Sound.play("gasp", 0.8)
		end
	end
	self.last = self.t
	local cam = workspace.CurrentCamera
	local aspect = cam.ViewportSize.X / math.max(cam.ViewportSize.Y, 1)
	local full = WIDE * 2 + GAP + 1.5
	local fov = 34
	-- far enough that both sets fit in the width
	local back = full / 2 / (math.tan(math.rad(fov / 2)) * aspect)
	local push = math.clamp((self.t - clip.from) / math.max(self.finish - clip.from, 1), 0, 1)
	cam.FieldOfView = fov
	cam.CFrame = CFrame.lookAt(CENTRE + V(0, 7.6 - push * 0.6, -back - 1 + push * 1.5), CENTRE + V(0, 5.4, 8))
	return self.t >= self.finish - 0.001
end

function Stage.destroy(self: Stage)
	self.folder:Destroy()
end

return Stage
