--!strict
-- One quiet line telling a new captain what to do next. It follows what they have done, not a script:
-- do the thing before the line appears and it never shows.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: any
local Config = require(Shared.Config) :: any
local Hud = require(script.Parent.Hud)
local Notes = require(script.Parent.ui.Notes)
local Prompts = require(script.Parent.ui.Prompts)
local ShipCarry = require(script.Parent.ShipCarry)
local Shoals = require(script.Parent.Shoals)
local Swing = require(script.Parent.Swing)
local Things = require(script.Parent.Things)

local Guide = {}

local state: { [string]: any } = {}
local swung = false
local lastWant = ""
local wantSince = 0
local movedAt = 0

type Line = { text: string, key: string?, pad: string?, icon: string?, wait: number }

local function choose(): Line?
	local ship = ShipCarry.read()
	if not ship or not Hud.presented() or Hud.isOpen() or Swing.active then
		return nil
	end
	local held, room = tonumber(state.holdCount) or 0, tonumber(state.cargoMax) or 8
	local learning = (tonumber(state.tutorial) or 0) < 2
	if not ShipCarry.isPiloting() then
		return { text = "Take the helm", key = "E", pad = "Y", icon = "compass", wait = 5 }
	end
	if (tonumber(state.breaches) or 0) > 0 then
		return { text = "Hull holed! Hammer in a patch", key = "P", pad = "◀", icon = "hammer-code", wait = 0.6 }
	end
	local hunter = state.hunter
	if hunter and not state.canDock then
		if (tonumber(state.mounts) or 0) > 0 and hunter.near then
			return { text = "Shoot back at " .. hunter.name, key = "X", pad = "RT", icon = "flame", wait = 0.1 }
		end
		return { text = "Pirate on your tail! Follow the bell", icon = "bell", wait = 0.1 }
	end
	if held > 0 and state.canDock then
		return { text = "Ring the bell to sell your haul", key = "B", pad = "▲", icon = "bell", wait = 0.4 }
	end
	-- Until the first whole shoal is aboard, a captain is shown the dive every time one swims ahead.
	if (tonumber(state.shoals) or 0) < 1 and (tonumber(state.tutorial) or 0) >= 1 then
		local shoal = Shoals.near(ship.Position, 420)
		if shoal then
			if ship.Position.Y > Config.Ship.MinAltitude + 16 then
				return { text = "Dive to the silver shoal", key = "Z", pad = "B", icon = "fish", wait = 0.2 }
			end
			return { text = "Stay low and fast through the shoal", key = "W", icon = "fish", wait = 0.2 }
		end
	end
	if held >= room then
		return { text = "Hold full. Follow the bell on the compass", icon = "bell", wait = 0.4 }
	end
	if not learning then
		return nil
	end
	-- A strongbox in reach carries its own tag, so the bottom of the screen stays quiet.
	if Prompts.swingTarget and (Prompts.swingTarget :: any)() and not swung then
		return nil
	end
	local goal = state.goal
	local ready = type(goal) == "table" and (tonumber(goal.progress) or 0) >= 1
	if tonumber(state.tutorial) == 1 and state.canDock and ready then
		return { text = "Fit your new part at the shipyard", key = "H", pad = "▼", icon = "hammer-code", wait = 3 }
	end
	local crate = Things.nearest(ship.Position, 1400)
	local range = (tonumber(state.winchRange) or 70) + 14
	if crate and (crate.part.Position - ship.Position).Magnitude <= range then
		return { text = "Reel in the drifting crates", key = "F", pad = "X", icon = "gift-box", wait = 2.5 }
	end
	if held >= 4 then
		return { text = "Follow the bell on the compass to sell", key = "W", icon = "bell", wait = 1 }
	end
	if crate then
		return { text = "Sail for the crate on the compass", key = "W", icon = "gift-box", wait = 3 }
	end
	return nil
end

function Guide.update(s: { [string]: any })
	state = s
end

function Guide.start()
	local due = 0
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		if now < due then
			return
		end
		due = now + 0.2
		local line = choose()
		local text = if line then line.text else ""
		if text ~= lastWant then
			lastWant = text
			wantSince = now
			Notes.guide(nil)
		end
		if line and now - math.max(wantSince, movedAt) >= line.wait then
			local touch = UserInputService.TouchEnabled
			local pad = UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
			local key = if touch then nil elseif pad then line.pad else line.key
			Notes.guide(line.text, key, line.icon)
		end
	end)
	-- Worth offering beside a wreck: somewhere with a reason to come back.
	local near, nextLook = false, 0
	Prompts.offerLantern = function(): boolean
		local now = os.clock()
		if now > nextLook then
			nextLook = now + 0.5
			near = false
			local ship = ShipCarry.read()
			local world = workspace:FindFirstChild("World")
			local wrecks = world and world:FindFirstChild("Wrecks")
			if ship and wrecks then
				for _, w in wrecks:GetChildren() do
					if w:IsA("BasePart") and (w.Position - ship.Position).Magnitude < 190 then
						near = true
						break
					end
				end
			end
		end
		return near
	end
	Swing.onRide = function()
		swung = true
	end
	Hud.onPresent = function()
		movedAt = os.clock()
	end
end

return Guide
