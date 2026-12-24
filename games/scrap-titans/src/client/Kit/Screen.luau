--!strict
-- Screen: safe areas, compact breakpoint, layers and Roblox's own UI. No visuals of its own.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local Screen = {}

export type Topbar = { x: number, y: number, w: number, h: number }

local changed = Instance.new("BindableEvent")
-- Fires when the viewport, safe area or free top-bar area changes. Re-run your layout from it.
Screen.Changed = changed.Event

function Screen.viewport(): Vector2
	local cam = workspace.CurrentCamera
	return if cam and cam.ViewportSize.X > 1 then cam.ViewportSize else Vector2.new(1280, 720)
end

-- Phones in landscape: about 660-930 by 320-430 points.
function Screen.compact(): boolean
	return Screen.viewport().Y < 520
end

-- Multiplier for desktop layouts so a 1440p or 4K window doesn't get a tiny HUD. Phones return 1.
function Screen.scale(): number
	local v = Screen.viewport()
	if v.Y < 520 then
		return 1
	end
	return math.clamp(v.Y / 860, 0.8, 1.7)
end

-- The free strip beside Roblox's own top-left buttons, in points from the top-left of the window.
-- Keep HUD out of x < topbar().x while y < topbar().h.
function Screen.topbar(): Topbar
	local r = GuiService.TopbarInset
	if r.Width < 1 then
		return { x = 164, y = 0, w = Screen.viewport().X - 164, h = 58 }
	end
	return { x = r.Min.X, y = r.Min.Y, w = r.Width, h = r.Height }
end

-- Puts a cluster of small buttons in that strip, just clear of Roblox's own, and keeps it there: they come and go.
function Screen.besideTopbar(f: GuiObject)
	Screen.onLayout(function()
		local bar = Screen.topbar()
		-- the corner belongs to Roblox even while its chat button is still on its way
		f.Position = UDim2.fromOffset(math.max(bar.x, 112) + 10, bar.y + 4)
	end)
end

-- HUD layer. Covers the top-bar strip but stays out of the notch and rounded corners.
-- fullBleed = true reaches every pixel: use it for dimmers, vignettes and backdrops only.
function Screen.layer(name: string, order: number, fullBleed: boolean?): ScreenGui
	local player = Players.LocalPlayer
	local gui = player:WaitForChild("PlayerGui", 15)
	assert(gui, "PlayerGui missing")
	local s = Instance.new("ScreenGui")
	s.Name = name
	s.DisplayOrder = order
	s.ResetOnSpawn = false
	s.IgnoreGuiInset = true
	s.ScreenInsets = if fullBleed then Enum.ScreenInsets.None else Enum.ScreenInsets.DeviceSafeInsets
	s.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	s.Parent = gui
	return s
end

-- Turns off Roblox's player list, backpack, health bar and emote wheel, which sit on top of a custom HUD.
function Screen.hideCore(keep: { Enum.CoreGuiType }?)
	local keepList: { Enum.CoreGuiType } = keep or {}
	task.spawn(function()
		for _, kind in
			{
				Enum.CoreGuiType.PlayerList,
				Enum.CoreGuiType.Backpack,
				Enum.CoreGuiType.Health,
				Enum.CoreGuiType.EmotesMenu,
			}
		do
			if not table.find(keepList, kind) then
				for _ = 1, 10 do
					local ok = pcall(function()
						StarterGui:SetCoreGuiEnabled(kind, false)
					end)
					if ok then
						break
					end
					task.wait(0.3)
				end
			end
		end
	end)
end

-- Roblox's own list of who is here, for places where people meet.
function Screen.players(on: boolean)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, on)
	end)
end

-- Roblox's chat window lies over the top left corner and takes clicks there even when it has faded out.
-- Turn it off while a title, a menu or a fight needs that corner; it comes back closed.
-- (Moving the window does not work: the engine ignores ChatWindowConfiguration alignment at runtime.)
local chatOn = true
local bootAt = os.clock()
local function setChat(on: boolean)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, on)
	end)
end
function Screen.chat(on: boolean)
	if on == chatOn then
		return
	end
	chatOn = on
	setChat(on)
	if on then
		Screen.closeChat()
	end
end

-- Starts with the chat window closed. Its own button still opens it.
-- In a real session Roblox can show the window again a moment after the start, so chat stays off for 8 seconds.
function Screen.closeChat()
	task.spawn(function()
		local left = 8 - (os.clock() - bootAt)
		if left > 0 and chatOn then
			setChat(false)
			task.wait(left)
			setChat(chatOn)
		end
		for _ = 1, 20 do
			local ok = pcall(function()
				StarterGui:SetCore("ChatActive", false)
			end)
			if ok then
				return
			end
			task.wait(0.25)
		end
	end)
end

-- Runs fn now and again whenever the layout should change. Returns a disconnect function.
function Screen.onLayout(fn: () -> ()): () -> ()
	fn()
	local c = changed.Event:Connect(fn)
	return function()
		c:Disconnect()
	end
end

-- Keeps a UIScale on `target` equal to Screen.scale() * k. Set k below 1 for phones if a panel must shrink.
function Screen.autoScale(target: GuiObject, compactK: number?): UIScale
	local s = Instance.new("UIScale")
	s.Name = "AutoScale"
	Screen.onLayout(function()
		s.Scale = Screen.scale() * (if Screen.compact() then compactK or 1 else 1)
	end)
	s.Parent = target
	return s
end

local queued = false
local function ping()
	if queued then
		return
	end
	queued = true
	task.defer(function()
		queued = false
		changed:Fire()
	end)
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(ping)
local camConn: RBXScriptConnection? = nil
local function hookCam()
	if camConn then
		camConn:Disconnect()
	end
	local cam = workspace.CurrentCamera
	if cam then
		camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(ping)
	end
	ping()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(hookCam)
hookCam()

return Screen
