--!strict
-- Keyboard, mouse and gamepad bindings (touch uses the thumb buttons in Hud).
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Forge = require(script.Parent.Forge)
local Hud = require(script.Parent.Hud)
local Menus = require(script.Parent.Menus)
local Net = require(script.Parent.Net)
local Result = require(script.Parent.Result)
local TesterPanel = require(script.Parent.TesterPanel)
local Title = require(script.Parent.Title)

local Input = {}
local K = Enum.KeyCode

local swing = { [K.F] = true, [K.ButtonR2] = true, [K.ButtonX] = true }
local launch = { [K.Q] = true, [K.LeftShift] = true, [K.ButtonL2] = true, [K.ButtonB] = true }
local special = { [K.R] = true, [K.G] = true, [K.ButtonY] = true }

local function closeTop(): boolean
	if TesterPanel.isOpen() then
		TesterPanel.close()
	elseif Forge.isOpen() then
		Forge.close()
	elseif Menus.isOpen() then
		Menus.close()
	else
		return false
	end
	return true
end

function Input.start()
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if UserInputService:GetFocusedTextBox() ~= nil or Title.isOpen() then
			return
		end
		local code = input.KeyCode
		if code == K.F2 and RunService:IsStudio() then
			TesterPanel.toggle()
			return
		end
		if code == K.Escape or (code == K.ButtonB and (Forge.isOpen() or Menus.isOpen())) then
			closeTop()
			return
		end
		if Result.key(code) then
			return
		end
		if processed then
			return
		end
		if code == K.B or code == K.DPadUp then
			if Forge.isOpen() then
				Forge.close()
			else
				Hud.openPanel("forge")
			end
			return
		elseif code == K.M or code == K.ButtonSelect then
			local arena = Net.state and Net.state.arena
			if Menus.isOpen() then
				Menus.close()
			elseif Result.isOpen() and arena and arena.ctx ~= "hub" then
				return -- after a duel the plaque's two answers are the only way on
			else
				Hud.openPanel("fight")
			end
			return
		end
		if Forge.isOpen() or Menus.isOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or swing[code] then
			Hud.act("swing")
		elseif launch[code] then
			Hud.launchDown()
		elseif special[code] then
			Hud.act("special")
		elseif code == K.C or code == K.DPadDown then
			local s = Net.state
			if s and s.arena and s.arena.ctx ~= "hub" then
				Net.send("leave")
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if launch[input.KeyCode] then
			Hud.launchUp()
		end
	end)
end

return Input
