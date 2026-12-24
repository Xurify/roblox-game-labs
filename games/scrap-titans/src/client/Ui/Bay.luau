--!strict
-- What the screen shows in the garage: one big button to climb in, the parts on your wall, and the way to the yard.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Defs = require(ReplicatedStorage.Shared.Defs)
local Graft = require(ReplicatedStorage.Shared.Sim.Graft)

local Art = require(script.Parent.Parent.Art)
local Board = require(script.Parent.Parent.Mech.Board)
local Box = require(script.Parent.Box)
local CameraDrive = require(script.Parent.Parent.CameraDrive)
local Doll = require(script.Parent.Doll)
local Look = require(script.Parent.Parent.Mech.Look)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Rig = require(script.Parent.Parent.Mech.Rig)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Bay = {}
local C = Enum.TextXAlignment.Center
local SHOWN = 3
local gui: ScreenGui
local wall: Frame
local send: (string, { [string]: any }?) -> ()
local on = false

-- The machine you stand next to: your own, or one that is parked and anybody may try.
local NEXT = 24 -- studs over the floor
local beside: Rig.Rig? = nil
local function look(): Rig.Rig?
	local char = Players.LocalPlayer.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not (root and root:IsA("BasePart")) then
		return nil
	end
	local best: Rig.Rig?, gap = nil, NEXT
	for _, rig in Rig.All do
		if rig.side == "own" or rig.model:GetAttribute("Parked") then
			local off = (rig.root.Position - root.Position) * Vector3.new(1, 0, 1)
			if off.Magnitude < gap then
				best, gap = rig, off.Magnitude
			end
		end
	end
	return best
end

local function board(goal: string, into: Rig.Rig?)
	if not on or Board.Busy then
		return
	end
	local m = CameraDrive.myMech()
	local id = if m then m:GetAttribute("Id") :: number? else nil
	local rig = into or Rig.get(id)
	local bay = if into then into.model:GetAttribute("Parked") else nil
	gui.Enabled = false
	if rig then
		Board.run(rig)
	end
	if on then
		send(goal, if bay then { bay = bay } else nil)
	end
end
local function climb()
	local rig = look()
	if rig then
		board(if rig.side == "own" then "climb" else "test", rig)
	end
end

local function toYard()
	if on and not Board.Busy then
		Board.freeze()
		send("hub")
	end
end

-- You walked through a gate in the square.
function Bay.gate(goal: string)
	if goal == "hub" then
		toYard()
	elseif on and not Board.Busy then
		Board.freeze()
		send(goal)
	end
end

-- The parts you brought home. The first one is on your Mecha; press another and it takes its place.
function Bay.update(p: { [string]: any })
	for _, c in wall:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local shelf: { any } = if type(p.shelf) == "table" then p.shelf :: { any } else {}
	local scheme = Look.scheme("Climber", "own")
	local count = math.min(SHOWN, #shelf)
	wall.Visible = count > 0
	if count == 0 then
		return
	end
	Box.text(wall, {
		text = "YOUR PARTS",
		px = 30,
		font = Art.Display,
		color = Art.White,
		stroke = 3,
		x = C,
		pos = UDim2.fromOffset(0, 0),
		size = UDim2.fromOffset(200, 38),
		z = 3,
	})
	for i = 1, count do
		local part = Graft.read(shelf[i])
		if part then
			local b = Box.button(wall, {
				text = "",
				color = if i == 1 then "yellow" else "cream",
				pos = UDim2.fromOffset(0, 44 + (i - 1) * 142),
				size = UDim2.fromOffset(200, 132),
				name = "Part" .. i,
				click = function()
					if i > 1 and not Board.Busy then
						Sfx.play("snap")
						send("wear", { i = i })
					end
				end,
			})
			local list = Graft.part("armR", part)
			table.remove(list, 1)
			local paint = Defs.paint(part.paint)
			local tint = if paint then Defs.color(paint.color) else Art.Yellow
			local band = Box.frame(
				b.face,
				{ pos = UDim2.fromOffset(8, 8), size = UDim2.new(1, -16, 1, -48), z = 3 },
				tint:Lerp(Color3.fromRGB(28, 28, 36), 0.72)
			)
			Doll.portrait(band, Doll.drawable(list), scheme, { yaw = 128, pitch = 10, zoom = 1.3, z = 4, pose = 0 })
			Box.text(b.face, {
				text = if i == 1 then "ON" else `+{string.format("%.1f m", part.size)}`,
				px = 26,
				font = Art.Display,
				x = C,
				pos = UDim2.new(0, 8, 1, -40),
				size = UDim2.new(1, -16, 0, 34),
				z = 4,
			})
		end
	end
end

function Bay.show(v: boolean)
	on = v
	gui.Enabled = v
	if v then
		Board.thaw()
	end
end

function Bay.init(action: (string, { [string]: any }?) -> ())
	send = action
	Board.OnBody = function()
		send("walk")
	end
	gui = Screen.layer("Bay", 11)
	gui.Enabled = false
	local foot =
		Box.cluster(gui, Vector2.new(0.5, 1), UDim2.new(0.77, 0, 1, -30), 460, 112, 0.7, UDim2.new(0.5, 0, 1, -30))
	local go = Box.button(foot, {
		text = "CLIMB IN",
		px = 56,
		color = "yellow",
		key = "E",
		pos = UDim2.fromScale(0.5, 0.5),
		size = UDim2.fromOffset(430, 104),
		anchor = Vector2.new(0.5, 0.5),
		name = "ClimbIn",
		sound = "stamp",
		click = climb,
	})
	go.root.Visible = false
	local since = 0
	RunService.Heartbeat:Connect(function(dt: number)
		since += dt
		if since < 0.15 or not on then
			return
		end
		since = 0
		local now = look()
		if (now ~= nil) ~= (beside ~= nil) then
			go.root.Visible = now ~= nil
			if now then
				Motion.enter(go.root, 0, 4, 0.3)
			end
		end
		beside = now
	end)
	-- The top right belongs to Roblox's player list.
	local ways = Box.topLeft(gui, 370)
	Box.button(ways, {
		text = "YARD",
		px = 22,
		color = "cream",
		key = "H",
		pos = UDim2.fromOffset(0, 0),
		size = UDim2.fromOffset(150, 46),
		name = "GoYard",
		click = function()
			toYard()
		end,
	})
	Box.button(ways, {
		text = "TEST AREA",
		px = 22,
		color = "cream",
		key = "T",
		pos = UDim2.fromOffset(160, 0),
		size = UDim2.fromOffset(200, 46),
		name = "GoTest",
		click = function()
			board("test")
		end,
	})
	-- Your parts: low on a big screen (the player list hangs above), high on a phone (the jump button sits below).
	local touch = UserInputService.TouchEnabled
	local side = Box.cluster(
		gui,
		Vector2.new(1, if touch then 0 else 1),
		if touch then UDim2.new(1, -24, 0, 20) else UDim2.new(1, -24, 1, -30),
		200,
		476,
		0.56
	)
	wall = Box.frame(side, { size = UDim2.fromOffset(200, 476) })
	wall.Visible = false
	UserInputService.InputBegan:Connect(function(io: InputObject, typed: boolean)
		if typed or not on then
			return
		end
		if io.KeyCode == Enum.KeyCode.E or io.KeyCode == Enum.KeyCode.ButtonX then
			climb()
		elseif io.KeyCode == Enum.KeyCode.T then
			board("test")
		elseif io.KeyCode == Enum.KeyCode.H then
			toYard()
		end
	end)
end

return Bay
