--!strict
--[[ HudEnd: a night is over. The long ticket itself is Ui/Ticket.
  HudEnd.show(result, again)      result = "end" from the server, docs/messages.md, riders with row and side
  HudEnd.hide() ]]
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")

local Hud = require(script.Parent.Hud)
local Ticket = require(script.Parent.Ui.Ticket)

local HudEnd = {}

function HudEnd.hide()
	Ticket.hide()
	ContextActionService:UnbindAction("Again")
end

function HudEnd.show(result: any, again: () -> ())
	UserInputService.MouseIconEnabled = true
	Ticket.show(Hud.gui, result, function()
		ContextActionService:UnbindAction("Again")
		UserInputService.MouseIconEnabled = false
		again()
	end)
	ContextActionService:BindActionAtPriority(
		"Again",
		function(_, state)
			if state == Enum.UserInputState.Begin then
				Ticket.press()
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		3000,
		Enum.KeyCode.E,
		Enum.KeyCode.Return,
		Enum.KeyCode.Space,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonX
	)
end

function HudEnd.isOpen(): boolean
	return Ticket.isOpen()
end

return HudEnd
