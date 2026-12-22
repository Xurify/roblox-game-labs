--!strict
local Panels = {}
function Panels.init(_remote: RemoteEvent) end
function Panels.open(_tab: string?, _sub: string?) end
function Panels.toggle(_tab: string?) end
function Panels.isOpen(): boolean
	return false
end
function Panels.setState(_s: any) end
return Panels
