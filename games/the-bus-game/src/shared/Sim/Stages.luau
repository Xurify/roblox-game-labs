--!strict
--[[ Stages: the five stages of the game as the screen shows them. No Roblox globals.
  Stages.LIST[i] = { trip, last? }     the trip it begins with, and its last one. The fifth has no end
  Stages.furthest(reached) -> i        chosen when the screen opens
  Stages.isOpen(i, reached), Stages.need(i)     need = the trip that has to be finished first
  Stages.move(i, by, reached) -> i     arrow keys: the next open one, or the same
  Stages.best(i, best) -> number?      the best trip, when it lies in this stage
  Stages.row(open, across, gap, wide) -> { { x, w } }    open[i] = 0 to 1. Together they fill `across` exactly
  Stages.picture(w, h) -> string       which of our pictures fits into an open panel of this shape ]]
local Stages = {}

export type Stage = { trip: number, last: number? }
Stages.LIST = {
	{ trip = 1, last = 5 },
	{ trip = 6, last = 10 },
	{ trip = 11, last = 15 },
	{ trip = 16, last = 20 },
	{ trip = 21 },
} :: { Stage }

function Stages.isOpen(i: number, reached: number): boolean
	local s = Stages.LIST[i]
	return s ~= nil and s.trip <= math.max(1, reached)
end
function Stages.need(i: number): number
	return Stages.LIST[i].trip - 1
end
function Stages.furthest(reached: number): number
	for i = #Stages.LIST, 1, -1 do
		if Stages.isOpen(i, reached) then
			return i
		end
	end
	return 1
end
function Stages.move(i: number, by: number, reached: number): number
	local to = i + by
	return if Stages.isOpen(to, reached) then to else i
end
function Stages.best(i: number, best: number): number?
	local s = Stages.LIST[i]
	return if best >= s.trip and best <= (s.last or math.huge) then best else nil
end

function Stages.row(open: { number }, across: number, gap: number, wide: number): { { x: number, w: number } }
	local shares = 0
	for _, k in open do
		shares += 1 + (wide - 1) * k
	end
	local room = across - gap * (#open - 1)
	local out, x = {}, 0
	for i, k in open do
		local w = room * (1 + (wide - 1) * k) / shares
		out[i] = { x = x, w = w }
		x += w + gap
	end
	return out
end

-- "wide" is taller than wide, "phone" nearly square: made for a low screen, where the bus would lose its roof otherwise
function Stages.picture(w: number, h: number): string
	return if w / math.max(1, h) > 0.93 then "phone" else "wide"
end

return Stages
