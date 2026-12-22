--!strict
local Forge = {}
Forge.onOpen = function() end :: () -> ()
Forge.onClose = function() end :: () -> ()
Forge.onEditSlot = function(_: number) end :: (number) -> ()
function Forge.open(_: any?) end
function Forge.close() end
function Forge.isOpen(): boolean
	return false
end
function Forge.start() end
return Forge
