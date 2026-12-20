--!strict
-- Keyboard, mouse and gamepad bindings (touch uses the thumb buttons in Hud).

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Forge = require(script.Parent.Forge)
local Hud = require(script.Parent.Hud)
local Menus = require(script.Parent.Menus)
local TesterPanel = require(script.Parent.TesterPanel)

local Input = {}

local function modalOpen(): boolean
	return Forge.isOpen() or Menus.isOpen() or TesterPanel.isOpen()
end

function Input.start()
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if UserInputService:GetFocusedTextBox() ~= nil then
			return
		end
		local code = input.KeyCode
		if code == Enum.KeyCode.F2 and RunService:IsStudio() then
			TesterPanel.toggle()
			return
		end
		if code == Enum.KeyCode.Escape then
			if TesterPanel.isOpen() then
				TesterPanel.close()
			elseif Forge.isOpen() then
				Forge.close()
			elseif Menus.isOpen() then
				Menus.close()
			end
			return
		end
		if processed then
			return
		end

		if code == Enum.KeyCode.B then
			if Forge.isOpen() then
				Forge.close()
			else
				Menus.close()
				Forge.open()
			end
			return
		elseif code == Enum.KeyCode.M then
			if Menus.isOpen() then
				Menus.close()
			else
				Forge.close()
				Menus.open("fight")
			end
			return
		end

		if modalOpen() then
			return
		end

		-- Combat actions: mouse, keyboard and gamepad.
		if
			input.UserInputType == Enum.UserInputType.MouseButton1
			or code == Enum.KeyCode.F
			or code == Enum.KeyCode.ButtonR2
			or code == Enum.KeyCode.ButtonX
		then
			Hud.act("swing")
		elseif
			code == Enum.KeyCode.Q
			or code == Enum.KeyCode.LeftShift
			or code == Enum.KeyCode.ButtonL2
			or code == Enum.KeyCode.ButtonB
		then
			Hud.act("boost")
		elseif
			code == Enum.KeyCode.R
			or code == Enum.KeyCode.G
			or input.UserInputType == Enum.UserInputType.MouseButton2
			or code == Enum.KeyCode.ButtonY
		then
			Hud.act("special")
		end
	end)
end

return Input
