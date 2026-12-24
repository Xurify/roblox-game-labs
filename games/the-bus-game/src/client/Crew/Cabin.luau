--!strict
--[[ Cabin: once a frame it tells the inside of the bus how the bus moves (dials, wheel, everything that hangs), and the mirror who
is on board. It reads what the glue already knows and asks for nothing. ]]
local client = script.Parent.Parent
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Hands = require(client.Hands)

local Cabin = {}
local ride: any = nil
local since = 0
local looked = false
local steer, lean, speed, shook = 0, 0, 0, 0
Cabin.thud = 0
local jolt = 0
local chair: BasePart? = nil
local CHAIR = Vector3.new(BusPlan.DRIVER.Position.X, 5, BusPlan.DRIVER.Position.Z + 1.3)

function Cabin.inside(p: Vector3): boolean
	return math.abs(p.X) < BusPlan.INNER_X and math.abs(p.Z) < 24 and p.Y > -1 and p.Y < 12
end

local function board(model: Instance?): boolean
	if not model or not model:IsA("Model") or not model.Parent then
		return false
	end
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return false
	end
	return Cabin.inside(part.Position)
end

-- Lou's workshop left a place for our coats, eight studs wide on its right wall (Nook.COATS). They hang there as long as the bus
-- stands in it; they are part of the hall, so they roll away with it
local COATS = CFrame.fromMatrix(Vector3.new(40.7, 4.9, 38.5), Vector3.zAxis, Vector3.yAxis, -Vector3.xAxis)
local hooks: any = nil
local hanging = false
local known: any = nil -- what the glue said last
local function coats(kit: any, w: any, camera: Camera, dt: number)
	local here = w.phase == "workshop"
	if hooks and not here and not hooks.left then
		hooks.left = true
		hooks:off()
	end
	-- the hall has gone, or it is another day and it stands here anew
	if hooks and hooks.left and (here or not hooks.model:IsDescendantOf(workspace)) then
		hooks:destroy()
		hooks = nil
	end
	if hooks and here then
		hooks:step(dt, camera)
	elseif here and not hanging and math.abs(speed) < 0.5 then
		local hall = kit.parent:FindFirstChild("Place_workshop", true)
		if not hall or not hall:IsA("Model") then
			return
		end
		hanging = true
		task.spawn(function()
			local ok, made = pcall(
				(Cabin :: any).rack,
				kit,
				COATS,
				(Cabin :: any).mine,
				function(animal: string, stripe: number)
					kit.ask("crew", animal, stripe)
				end,
				hall
			)
			hanging = false
			if ok then
				hooks = made
			else
				warn("[Crew] " .. tostring(made))
				hanging = true -- once is enough
			end
		end)
	end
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
	-- the bus has hit something: the glue shakes the camera, and here everything that hangs jumps. Friends who stand in the
	-- aisle sit down on it (Crew.step looks at `thud`)
	local shake = Hands.shake
	if shake > shook + 0.3 and speed > 5 then
		Cabin.jolt(1)
		if os.clock() - Cabin.thud > 4 then
			Cabin.thud = os.clock()
		end
	end
	shook = shake
	speed += (now - speed) * (1 - math.exp(-dt * 5))
	steer = tonumber(bus.steer) or 0
	lean += (pull - lean) * (1 - math.exp(-dt * 8))
	local tilt = lean + steer * 0.35 * math.clamp(speed / 46, 0, 1)
	-- the bus runs its room itself and only wants to know how it leans; the stand-in of the demo has nobody who does it
	local own = type(bus.lean) == "function"
	if own then
		bus:lean(tilt)
	else
		inside:drive(speed, steer, tilt)
	end
	if jolt > 0 then
		inside:hop(jolt)
		jolt = 0
	end
	if not own then
		inside:step(dt)
	end
	-- the back of the driver's chair stands right behind my eyes: whoever gets up and turns round must not look into red cloth
	if not chair or not chair.Parent then
		chair = inside.model:FindFirstChild("DriverSeat") :: BasePart?
	end
	if chair then
		local far = (camera.CFrame.Position - CHAIR).Magnitude
		chair.LocalTransparencyModifier = 1 - math.clamp((far - 2.6) / 1.1, 0, 1)
	end
	if known then
		coats(kit, known, camera, dt)
	end
	-- nobody pays for a picture nobody sees; whoever looks up finds everybody in it at once
	local glass = bus.mirror
	local sees = glass ~= nil and (camera.CFrame.Position - glass.glass.Position).Magnitude < 17 and glass:seen(camera)
	local fresh = sees and not looked
	looked = sees
	since += dt
	if since < 0.12 and not fresh then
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
	known = w
	inside:burn(if w.danger and w.danger.id == "fire" and w.danger.step ~= "sign" then 1 else 0)
	if not sees then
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
