--!strict
-- The ways to the little door, shown as lines of little lights. A line with a gap is not a way yet; the last thing you
-- prepare closes the gap and light runs along it to the door. No words needed.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Look = require(script.Parent.Look)
local Room = require(ReplicatedStorage:WaitForChild("Shared", 10).Sim.Room)

local Trail = {}
Trail.__index = Trail
local v3 = Vector3.new
local GOLD, DIM = Color3.fromRGB(255, 206, 110), Color3.fromRGB(150, 150, 190)

type Dot = { part: Part, at: Vector3, s: number, piece: string? }
type Line = { id: string, need: { string }, dots: { Dot }, whole: boolean, since: number }
export type Trail = typeof(setmetatable({} :: { lines: { Line }, size: number, clock: number, folder: Folder }, Trail))

function Trail.new(parent: Instance): Trail
	local folder = Instance.new("Folder")
	folder.Name = "Trail"
	folder.Parent = parent
	local lines: { Line } = {}
	for _, way in Room.Ways do
		local dots: { Dot } = {}
		local s, rest = 0, 0
		for i = 1, #way.line - 1 do
			local a = v3(way.line[i][1], way.line[i][2], way.line[i][3])
			local b = v3(way.line[i + 1][1], way.line[i + 1][2], way.line[i + 1][3])
			local piece: string? = nil
			for id, br in Room.Broken :: { [string]: { way: string, a: number, b: number } } do
				if br.way == way.id and i >= br.a and i < br.b then
					piece = id
				end
			end
			local len = (b - a).Magnitude
			local at = rest
			while at < len do
				local p =
					Look.part(folder, "ball", v3(1, 1, 1), CFrame.new(a:Lerp(b, at / len)), GOLD, Enum.Material.Neon, 1)
				table.insert(dots, { part = p, at = p.Position, s = s + at, piece = piece })
				at += 5
			end
			rest = at - len
			s += len
		end
		table.insert(lines, { id = way.id, need = way.need, dots = dots, whole = false, since = 0 })
	end
	return setmetatable({ lines = lines, size = 0, clock = 0, folder = folder }, Trail)
end

-- done = what is prepared; show = 0..1; h = your size; gone = a tool that is not there tonight. Returns the way that has just become whole, if any.
function Trail.step(
	self: Trail,
	dt: number,
	done: { [string]: boolean },
	h: number,
	show: number,
	me: Vector3,
	gone: string?
): string?
	self.clock += dt
	local new: string? = nil
	local size = math.clamp(h * 0.022, 0.16, 0.9)
	local resize = math.abs(size - self.size) > size * 0.06
	if resize then
		self.size = size
	end
	for _, l in self.lines do
		local whole = true
		for _, n in l.need do
			whole = whole and done[n] == true
		end
		if whole and not l.whole then
			new = l.id
			l.since = self.clock
		end
		l.whole = whole
		local shut = gone ~= nil and not whole and table.find(l.need, gone) ~= nil
		local run = (self.clock - l.since) * 220
		for i, d in l.dots do
			if resize then
				d.part.Size = v3(size, size, size)
			end
			-- a third of the dots each frame is plenty
			if (i + math.floor(self.clock * 60)) % 3 == 0 or resize then
				local clear: number
				local broken = d.piece ~= nil and not done[d.piece]
				if show <= 0 or broken or shut then
					clear = 1
				elseif whole then
					local wave = (d.s - self.clock * 40) % 60
					clear = if d.s > run and l.since > 0 then 0.75 elseif wave < 14 then 0 else 0.35
				else
					clear = 0.72
				end
				-- not in your face when you stand in it
				if (d.at - me).Magnitude < h * 0.9 then
					clear = math.max(clear, 0.8)
				end
				d.part.Transparency = 1 - (1 - clear) * show
				d.part.Color = if whole then GOLD else DIM
			end
		end
	end
	return new
end

return Trail
