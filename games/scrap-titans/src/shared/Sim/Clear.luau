--!strict
-- Where may a caption stand? Never on a face, never on the arm you are told to shoot.
-- Everything is in pixels: a box has its top left corner and its size.
local Clear = {}

export type Rect = { x: number, y: number, w: number, h: number }
export type Keep = { x: number, y: number, w: number, h: number, weight: number, live: string? }

Clear.Face = 10 -- a head, a driver, the arm to shoot, a button
Clear.Body = 1 -- the rest of your own machine
Clear.Fine = 0.1 -- less than this is a brush with a foot, not worth a move

-- How much this box hides: for each thing, the part of it that disappears times its weight.
function Clear.cost(box: Rect, keep: { Keep }): number
	local sum = 0
	for _, k in keep do
		local w = math.min(box.x + box.w, k.x + k.w) - math.max(box.x, k.x)
		local h = math.min(box.y + box.h, k.y + k.h) - math.max(box.y, k.y)
		if w > 0 and h > 0 then
			-- Covering a tenth of a face is already covering it.
			sum += k.weight * math.max(if k.weight >= Clear.Face then 0.1 else 0, w * h / math.max(1, k.w * k.h))
		end
	end
	return sum
end

-- The box around a centre (0 to 1 across the screen), pushed back inside the edges.
function Clear.box(cx: number, cy: number, w: number, h: number, sw: number, sh: number, edge: number): Rect
	return {
		x = math.max(edge, math.min(sw - edge - w, cx * sw - w / 2)),
		y = math.max(edge, math.min(sh - edge - h, cy * sh - h / 2)),
		w = w,
		h = h,
	}
end

-- The first free place in the list; if none is free, the one that hides least.
-- A caption that already stands somewhere stays there until it hides something and another place is clearly better.
function Clear.pick(boxes: { Rect }, keep: { Keep }, now: number?): (number, number)
	local best, least = 1, math.huge
	for i, b in boxes do
		local c = Clear.cost(b, keep)
		if c < Clear.Fine then
			best, least = i, c
			break
		elseif c < least - 1e-6 then
			best, least = i, c
		end
	end
	if now and boxes[now] then
		local here = Clear.cost(boxes[now], keep)
		if here < Clear.Fine or here * 0.6 < least then
			return now, here
		end
	end
	return best, least
end

-- Tracer width, lifetime and transparency: your own shots read bold, while other machines'
-- tracers stay thin and fade further when crossing close to the lens.
function Clear.tracerStyle(
	baseWidth: number,
	baseLife: number,
	mine: boolean,
	camDist: number
): (number, number, number)
	if mine then
		return baseWidth, baseLife, 0.05
	end
	local far = math.clamp((camDist - 12) / 40, 0, 1)
	local width = baseWidth * (0.12 + 0.34 * far)
	local life = baseLife * 0.65
	local transparency = 0.68 - 0.38 * far
	return width, life, transparency
end

function Clear.allowTracerSmoke(mine: boolean, camDist: number): boolean
	return mine or camDist > 36
end

return Clear
