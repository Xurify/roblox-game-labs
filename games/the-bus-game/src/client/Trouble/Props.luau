--!strict
--!native
--[[ Props: the loose pieces of a repair. Each has a place beside the standing bus; when the bus drives off, everything that stands
on the ground stays behind with the road, everything that hangs on the bus comes along.
  local p = props:add(template, at)   p.at, p.size (a Vector3 or nil), p.on (hangs on the bus)
  props:fly(p, to, seconds, high, turns, done)   an arc through the air, with a stretch on the way and a squash at the end ]]
local Fx = require(script.Parent.Fx)

local Props = {}
Props.__index = Props
local cf = CFrame.new

export type Prop = {
	part: BasePart,
	off: Vector3,
	whole: Vector3,
	at: CFrame,
	size: Vector3?,
	was: Vector3?,
	on: boolean?,
	hidden: boolean?,
	fly: any?,
	squash: number?,
}

function Props.new(box: Instance): any
	return setmetatable({ box = box, list = {} :: { Prop }, base = CFrame.identity }, Props)
end
function Props.add(self: any, template: BasePart?, at: CFrame, on: boolean?): Prop
	local part: BasePart
	if template then
		part = template:Clone()
		part.Parent = self.box
	else
		-- the engine refused a mesh: nothing to see, but nothing breaks
		part = Fx.part(self.box, Vector3.one * 0.05, at, Color3.new(1, 1, 1))
		part.Transparency = 1
	end
	local off = part:GetAttribute("Offset") :: Vector3?
	local p: Prop = { part = part, off = off or Vector3.zero, whole = part.Size, at = at, on = on }
	table.insert(self.list, p)
	return p
end
function Props.fly(
	_: any,
	p: Prop,
	to: CFrame,
	seconds: number,
	high: number,
	turns: number?,
	done: (() -> ())?,
	soft: number?
)
	p.fly = {
		from = p.at,
		to = to,
		t = 0,
		long = seconds,
		high = high,
		turns = turns or 0,
		done = done,
		soft = soft or 0.24,
	}
end
function Props.step(self: any, dt: number, frame: CFrame)
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for _, p: Prop in self.list do
		local at = p.at
		local size = p.size or Vector3.one
		local f = p.fly
		if f then
			f.t += dt
			local k = math.min(1, f.t / f.long)
			local e = k * k * (3 - 2 * k)
			at = f.from:Lerp(f.to, e) * CFrame.Angles(k * f.turns * math.pi * 2, 0, 0)
			at += Vector3.new(0, 4 * k * (1 - k) * f.high, 0)
			p.at = at
			if k >= 1 then
				p.fly, p.at, at = nil, f.to, f.to
				p.squash = f.soft
				if f.done then
					f.done()
				end
			end
		end
		local s = p.squash
		if s then
			-- lands, gives way, comes back, twice
			s -= dt * 0.55
			p.squash = if s > 0 then s else nil
			local w = math.sin((0.24 - s) * 46) * math.max(s, 0)
			size *= Vector3.new(1 + w * 0.5, 1 - w, 1 + w * 0.5)
		end
		if size ~= p.was then
			p.was = size
			p.part.Size = p.whole * size
		end
		table.insert(parts, p.part)
		table.insert(frames, if p.hidden then cf(0, -900, 0) else (if p.on then at else frame * at) * cf(p.off * size))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Props
