--!strict
-- Keeps captions off what matters: every head, every driver, the arm you are told to shoot, your own Mecha.
-- A few times a second it looks where those are on the screen and moves the words to a free place.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Motion = require(script.Parent.Parent.Kit.Motion)
local Rig = require(script.Parent.Parent.Mech.Rig)
local Rules = require(ReplicatedStorage.Shared.Sim.Clear)
local Screen = require(script.Parent.Parent.Kit.Screen)

local Clear = {}
Clear.Fixed = {} :: { GuiObject } -- cards and buttons that have a place of their own

type Reach = { x0: number, y0: number, x1: number, y1: number }

-- The box on the screen around one drawn part.
local function add(r: Reach?, cam: Camera, p: BasePart): Reach?
	local s = p.Size / 2
	local out = r
	for i = 0, 7 do
		local corner =
			Vector3.new(if i % 2 == 0 then -s.X else s.X, if i % 4 < 2 then -s.Y else s.Y, if i < 4 then -s.Z else s.Z)
		local v = cam:WorldToViewportPoint((p.CFrame * CFrame.new(corner)).Position)
		if v.Z > 0.5 then
			local o: Reach = out or { x0 = v.X, y0 = v.Y, x1 = v.X, y1 = v.Y }
			o.x0, o.y0 = math.min(o.x0, v.X), math.min(o.y0, v.Y)
			o.x1, o.y1 = math.max(o.x1, v.X), math.max(o.y1, v.Y)
			out = o
		end
	end
	return out
end

local cache: { Rules.Keep } = {}
local cachedAt = -1
function Clear.keep(): { Rules.Keep }
	if os.clock() - cachedAt < 0.08 then
		return cache
	end
	cachedAt = os.clock()
	local out: { Rules.Keep } = {}
	local cam = workspace.CurrentCamera
	if cam == nil then
		return out
	end
	local view = cam.ViewportSize
	local function push(r: Reach?, weight: number, live: string?)
		if r then
			-- a little room around faces and arms, because they move
			local room = if weight >= Rules.Face then view.Y * 0.02 else 0
			local x0, y0 = math.max(0, r.x0 - room), math.max(0, r.y0 - room)
			local x1, y1 = math.min(view.X, r.x1 + room), math.min(view.Y, r.y1 + room)
			if x1 - x0 > 2 and y1 - y0 > 2 then
				table.insert(out, { x = x0, y = y0, w = x1 - x0, h = y1 - y0, weight = weight, live = live })
			end
		end
	end
	for _, rig in Rig.All do
		if rig.still or rig.inside or rig.model.Parent == nil then
			continue
		end
		local face: Reach?, arm: Reach?, body: Reach? = nil, nil, nil
		for _, s in rig.shells do
			if s.free or s.hollow then
				continue
			end
			local g = s.piece.group
			if g == "head" or string.sub(s.piece.name, 1, 6) == "canopy" then
				face = add(face, cam, s.mesh)
			elseif g == "armR" and rig.side ~= "own" then
				arm = add(arm, cam, s.mesh)
			end
			if rig.side == "own" then
				body = add(body, cam, s.mesh)
			end
		end
		push(face, Rules.Face, if rig.side == "own" then "driver" else "head")
		push(arm, Rules.Face, "arm")
		push(body, Rules.Body)
	end
	local inset = GuiService:GetGuiInset() -- AbsolutePosition starts below Roblox's own bar, the view above it
	for _, g in Clear.Fixed do
		if g.Visible and g.Parent and g.AbsoluteSize.X > 4 then
			local at, size = g.AbsolutePosition + inset, g.AbsoluteSize
			table.insert(out, { x = at.X, y = at.Y, w = size.X, h = size.Y, weight = Rules.Face })
		end
	end
	cache = out
	return out
end

export type Words = {
	host: GuiObject, -- what moves
	size: () -> Vector2?, -- how large the words are now, nil while there are none
	spots: () -> { Vector2 }, -- centres, best first
	now: number?,
	at: Rules.Rect?,
	fresh: boolean?,
}

-- Call it often. `other` is the second line of words, which this one may not cover either.
function Clear.step(w: Words, other: Words?)
	local size = w.size()
	if size == nil then
		w.now, w.at = nil, nil
		return
	end
	local view = Screen.viewport()
	local keep = Clear.keep()
	if other and other.at then
		keep = table.clone(keep)
		local o = other.at
		table.insert(keep, { x = o.x, y = o.y, w = o.w, h = o.h, weight = Rules.Face })
	end
	local boxes: { Rules.Rect } = {}
	for i, c in w.spots() do
		boxes[i] = Rules.box(c.X, c.Y, size.X, size.Y, view.X, view.Y, if Screen.compact() then 8 else 20)
	end
	local before = w.now
	local pick = Rules.pick(boxes, keep, before)
	local b = boxes[pick]
	w.now, w.at = pick, b
	local anchor = w.host.AnchorPoint
	local layer = w.host:FindFirstAncestorOfClass("ScreenGui")
	local from = if layer then layer.AbsolutePosition + GuiService:GetGuiInset() else Vector2.zero
	local goal = UDim2.fromOffset(b.x + b.w * anchor.X - from.X, b.y + b.h * anchor.Y - from.Y)
	if before == nil then
		w.host.Position = goal
	elseif before ~= pick then
		Motion.tween(w.host, 0.18, { Position = goal })
	end
end

return Clear
