--!strict
local Panels = {}
function Panels.toggle(_page: string?) end
function Panels.close() end
function Panels.isOpen(): boolean
	return false
end
function Panels.setState(_state: any) end
function Panels.mount() end
return Panels
