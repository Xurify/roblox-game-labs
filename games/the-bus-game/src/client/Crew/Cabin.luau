--!strict
--[[ Cabin: once a frame it tells the inside of the bus how the bus moves (dials, wheel, everything that hangs), and the mirror who
is on board. It reads what the glue already knows and asks for nothing. ]]
local client = script.Parent.Parent
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)

local Cabin = {}
local ride: any = nil
local since = 0
local steer, lean, speed = 0, 0, 0
local jolt = 0
local chair: BasePart? = nil
local CHAIR = Vector3.new(BusPlan.DRIVER.Position.X, 5, BusPlan.DRIVER.Position.Z + 1.3)

local function board(model: Instance?): boolean
	if not model or not model:IsA("Model") or not model.Parent then
		return false
	end
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return false
	end
	local p = part.Position
	return math.abs(p.X) < BusPlan.INNER_X and math.abs(p.Z) < 24 and p.Y > -1 and p.Y < 12
end

-- a bump in the road, a brake: called from the shell around it when there is one
function Cabin.jolt(k: number)
	jolt = math.max(jolt, k)
end

function Cabin.step(kit: any, camera: Camera, dt: number)
	local bus = kit.bus
	local inside = bus and bus.inside
	if not inside or not inside.drive or not inside.cabin then
		return
	end
	local now = tonumber(bus.speed) or 0
	local pull = math.clamp((now - speed) / math.max(dt, 1e-3) / 60, -1, 1)
	speed += (now - speed) * (1 - math.exp(-dt * 5))
	steer = tonumber(bus.steer) or 0
	lean += (pull - lean) * (1 - math.exp(-dt * 8))
	inside:drive(speed, steer, lean + steer * 0.35 * math.clamp(speed / 46, 0, 1))
	if jolt > 0 then
		inside:hop(jolt)
		jolt = 0
	end
	inside:step(dt)
	-- the back of the driver's chair stands right behind my eyes: whoever gets up and turns round must not look into red cloth
	if not chair or not chair.Parent then
		chair = inside.model:FindFirstChild("DriverSeat") :: BasePart?
	end
	if chair then
		local far = (camera.CFrame.Position - CHAIR).Magnitude
		chair.LocalTransparencyModifier = 1 - math.clamp((far - 2.6) / 1.1, 0, 1)
	end
	since += dt
	if since < 0.12 then
		return
	end
	since = 0
	if ride == nil then
		local m = client:FindFirstChild("Ride")
		local ok, r = pcall(function()
			return m and (require :: any)(m)
		end)
		ride = if ok and r then r else false
	end
	local mirror = bus.mirror
	if not ride or not ride.begun or not mirror then
		return
	end
	local w = ride.now()
	inside:burn(if w.danger and w.danger.id == "fire" and w.danger.step ~= "sign" then 1 else 0)
	-- nobody pays for a picture nobody sees
	if (camera.CFrame.Position - mirror.glass.Position).Magnitude > 17 or not mirror:seen(camera) then
		return
	end
	local list = {}
	for _, fig in w.figures do
		local m = fig.f and fig.f.model
		if board(m) then
			table.insert(list, m)
		end
	end
	for _, c in w.crew do
		local m = c.c and c.c.model
		if board(m) then
			table.insert(list, m)
		end
	end
	if inside.washing then
		table.insert(list, inside.washing.hung)
	end
	mirror:show(list)
	local lamps = w.state and w.state.lamps
	for row = 1, 5 do
		mirror:lamp(row, (inside:glow(row * 2 - 1) + inside:glow(row * 2)) / 2 + (if lamps then 0 else 1))
	end
end

return Cabin
