--!strict
--!native
--[[ Best: a small painted number on the bus for every ten trips: 10, 20, 30 ... below the windows on the side of the door, one beside the
other. It is the best trip of whoever on board got furthest (Sim/Run). Nothing else on the outside changes.
  Best.paint(skin, model, best)      again and again; only what is new is painted ]]
local Client = script.Parent.Parent
local Carve = require(Client.Road.Kit.Carve)
local Digits = require(Client.Kit.Digits)
local Mesh = require(Client.Kit.Mesh)
local Skin = require(script.Parent.Skin)

local Best = {}
local v2 = Vector2.new
Best.MOST = 5 -- of them, then comes the wheel arch: the oldest makes room
Best.FROM, Best.STEP, Best.HIGH = -0.22, 1.24, 2.72 -- z of the first one, studs to the next, height of their middle
Best.CHIP = 0.13 -- the fifth one stands behind a chip in the paint
Best.SIZE = 0.62
local CREAM = Color3.fromRGB(255, 246, 222)

function Best.list(best: number): { number }
	local list = {}
	local last = best // 10
	for n = math.max(1, last - Best.MOST + 1), last do
		table.insert(list, n * 10)
	end
	return list
end

function Best.paint(s: Skin.Skin, model: Instance, best: number)
	local list = Best.list(best)
	local key = table.concat(list, " ")
	local old = model:FindFirstChild("Best")
	if (old and old:GetAttribute("Key") or "") == key then
		return
	end
	if old then
		old:Destroy()
	end
	if #list == 0 then
		return
	end
	local b = Mesh.new()
	for i, n in list do
		local tilt = (n // 10 % 3 - 1) * 0.07 -- by hand, one evening after the other
		-- seen from outside the front of the bus is on the right
		local function on(x: Vector2): Vector2
			return v2(
				s:R(Best.FROM - (i - 1) * Best.STEP - (if i == 5 then Best.CHIP else 0) - x.X),
				Best.HIGH + x.Y + x.X * tilt
			)
		end
		for _, l in Digits.lines(tostring(n), Best.SIZE) do
			for _, p in l do
				-- a round brush: the bends of a number have no corners
				local dot = {}
				for j = 0, 9 do
					local a = j / 10 * 2 * math.pi
					dot[j + 1] = on(p + v2(math.cos(a), math.sin(a)) * 0.058)
				end
				s:shape(b, dot, 0.052, CREAM)
			end
			for k = 2, #l do
				local p, q = l[k - 1], l[k]
				local d = q - p
				if d.Magnitude > 1e-4 then
					local side = v2(-d.Y, d.X).Unit * 0.058
					local outline = { on(p + side), on(q + side), on(q - side), on(p - side) }
					s:shape(b, outline, 0.052, CREAM)
				end
			end
		end
	end
	local part = Carve.set(b, model, CFrame.identity, { smooth = 60, name = "Best" })
	if part then
		part.CastShadow = false
		part:SetAttribute("Key", key)
	end
end

return Best
