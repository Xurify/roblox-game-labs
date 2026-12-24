--!strict
--!native
--[[ The sheet of your bed, and the same sheet when you are as small as a crumb: ropes that go over and under each other.
Seen from Net.CLOSE studs above the sheet and from Net.FAR studs above the ropes both give the same picture, so one can take
the place of the other without anybody seeing it.
  Net.build(bed)         (yields)       Net.sheet(shown 0..1)     Net.ropes(on)
  Net.y                  height of the ropes above the floor of the room ]]
local Client = script.Parent.Parent
local Mesh = require(Client.Kit.Mesh)
local Skin = require(script.Parent.Skin)

local Net = {}
Net.CLOSE = 1.36
Net.SHEET = 3.06 -- height of the sheet above the floor: just over whatever lies on the bed
local PITCH = 1 -- from rope to rope
local TILE = 1.66 -- studs of one tile of the sheet
Net.FAR = Net.CLOSE * PITCH / (TILE / Skin.THREADS)
Net.y = Net.SHEET - Net.FAR + Net.CLOSE
local N = 12 -- ropes in one piece
local ropes = Instance.new("Folder")
ropes.Name = "Ropes"
local sheet: MeshPart? = nil

local function sew(): MeshPart?
	local b = Mesh.new()
	local R = 0.36
	local pale, dark = Color3.fromRGB(246, 228, 194), Color3.fromRGB(176, 146, 116)
	for way = 1, 2 do
		for i = 0, N - 1 do
			local path: { Vector3 } = {}
			local tint = pale:Lerp(dark, 0.18 + 0.3 * ((i * 7 + way * 3) % 5) / 5)
			for k = 0, N * 4 do
				local along = k / 4 - 0.5
				local up = 0.2 * math.cos((along - i + (if way == 1 then 0 else 1)) * math.pi)
				local x, z = i, along
				path[k + 1] = if way == 1 then Vector3.new(x, up, z) else Vector3.new(z, up, x)
			end
			local from = #b.p
			b:tube(path, R, 7, tint)
			-- twisted strands: light and dark run round the rope
			for v = from + 1, #b.p do
				local p = b.p[v]
				local a, l = if way == 1 then p.X - i else p.Z - i, if way == 1 then p.Z else p.X
				local turn = math.sin(math.atan2(p.Y, a) * 1 + l * 5.2)
				b.c[v] = tint:Lerp(dark, 0.42 - 0.42 * turn):Lerp(Color3.new(1, 1, 1), math.max(0, turn) * 0.18)
			end
		end
	end
	return b:build({ smooth = 80, name = "Rope" })
end

function Net.build(bed: CFrame)
	if sheet then
		return
	end
	-- the sheet
	local b = Mesh.new()
	b:sheet(6.1, 9.9, 5, 9, function(): (number, Color3?)
		return 0, nil
	end)
	local s = b:build({ smooth = 60, uv = TILE, name = "Sheet" })
	if s then
		local skin = Skin.linen()
		if skin then
			skin.Parent = s
		end
		s.CastShadow = false
		s.CFrame = bed * CFrame.new(0, Net.SHEET, 0.1)
		sheet = s
	end
	local r = sew()
	if r then
		r.CastShadow = false
		local mid = r:GetAttribute("Offset") :: Vector3
		for i = -3, 2 do
			for j = -2, 1 do
				local c = r:Clone()
				-- half a rope aside: the camera goes through the middle of a gap
				c.CFrame = bed * CFrame.new(i * N + 0.5, Net.y, Net.GAP.Y + j * N + 0.5) * CFrame.new(mid)
				c.Parent = ropes
			end
		end
	end
end
Net.GAP = Vector2.new(0, 4.15) -- x, z of the gap the camera falls through, from the middle of the bed

function Net.sheet(shown: number, parent: Instance?)
	local s = sheet
	if s then
		s.Transparency = 1 - shown
		s.Parent = if shown > 0 then parent else nil
	end
end
function Net.ropes(on: boolean)
	ropes.Parent = if on then workspace else nil
end

return Net
