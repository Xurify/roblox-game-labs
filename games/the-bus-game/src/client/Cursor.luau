--!strict
--[[ Cursor: the only one that shows and hides the arrow of the mouse. It is there as long as anybody needs it, so no menu can
forget it and none can take it away from another. (Esc opened a menu without an arrow: seen by the owner, 25 December 2026. The
hidden test Studio never notices, it always frees the mouse.)
  Cursor.need(who, on)     Cursor.shown() ]]
local UserInputService = game:GetService("UserInputService")

local Cursor = {}
local who: { [string]: boolean } = { start = true } -- until one walks for the first time

function Cursor.shown(): boolean
	return next(who) ~= nil
end
function Cursor.need(name: string, on: boolean)
	who[name] = if on then true else nil
	UserInputService.MouseIconEnabled = Cursor.shown()
end

return Cursor
