--!strict
-- Screen: safe areas, compact breakpoint, layers and Roblox's own UI. No visuals of its own.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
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

-- Roblox's chat window swallows every click in the top-left third of the screen, even while it is closed and
-- invisible. So it is switched off entirely: while a counter is open, and on a keyboard until "/" is pressed.
-- Touch players keep Roblox's own chat button during play.
local chatBlocked, chatWanted = false, false
local chatToken = 0
local function applyChat()
	chatToken += 1
	local my = chatToken
	local on = not chatBlocked and (chatWanted or not UserInputService.KeyboardEnabled)
	task.spawn(function()
		for _ = 1, 20 do
			if my ~= chatToken then
				return
			end
			local ok = pcall(function()
				StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, on)
				StarterGui:SetCore("ChatActive", on and chatWanted)
			end)
			if ok then
				return
			end
			task.wait(0.25)
		end
	end)
end
function Screen.blockChat(on: boolean)
	if chatBlocked ~= on then
		chatBlocked = on
		applyChat()
	end
end
function Screen.closeChat()
	applyChat()
	local typed = 0
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Slash and not chatBlocked and not UserInputService:GetFocusedTextBox() then
			chatWanted = true
			typed += 1
			applyChat()
		end
	end)
	UserInputService.TextBoxFocusReleased:Connect(function()
		typed += 1
		local my = typed
		task.wait(8)
		if my == typed and chatWanted and not UserInputService:GetFocusedTextBox() then
			chatWanted = false
			applyChat()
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
