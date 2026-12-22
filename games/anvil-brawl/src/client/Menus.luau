--!strict
local Menus = {}
Menus.onOpen = function() end :: () -> ()
Menus.onClose = function() end :: () -> ()
Menus.onEditSlot = function(_: number) end :: (number) -> ()
function Menus.open(_: any?) end
function Menus.close() end
function Menus.isOpen(): boolean
	return false
end
function Menus.start() end
return Menus
