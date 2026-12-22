--!strict
-- Bus: what every screen shares. Latest snapshot and profile, server intents, and which overlay is open.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bus = {
	snap = nil :: any,
	prof = nil :: any,
	at = 0, -- os.clock() of the last snapshot, for smooth countdowns
	open = nil :: string?,
	title = true, -- the title sequence still covers the screen
	overlays = {} :: { [string]: { show: () -> (), hide: () -> (), sticky: boolean? } },
	templates = {} :: { [string]: MeshPart },
	onOpen = {} :: { (string?) -> () },
}

local folder: Instance? = nil
local function fire(name: string, ...: any)
	folder = folder or ReplicatedStorage:FindFirstChild("Remotes")
	local r = if folder then folder:FindFirstChild(name) else nil
	if r and r:IsA("RemoteEvent") then
		r:FireServer(...)
	end
end
function Bus.act(...: any)
	fire("Action", ...)
end
function Bus.meta(...: any)
	fire("MetaAction", ...)
end
function Bus.tester(...: any)
	fire("Tester", ...)
end

function Bus.me(): any?
	local s = Bus.snap
	if s and s.crew and s.me then
		for _, c in s.crew do
			if c.id == s.me.id then
				return c
			end
		end
	end
	return nil
end
function Bus.crew(id: any): any?
	if Bus.snap then
		for _, c in Bus.snap.crew do
			if c.id == id then
				return c
			end
		end
	end
	return nil
end
-- Seconds since the last snapshot, so timers tick between them.
function Bus.age(): number
	return math.min(os.clock() - Bus.at, 2)
end

function Bus.close(name: string?)
	local now = Bus.open
	if now and (name == nil or name == now) then
		Bus.open = nil
		Bus.overlays[now].hide()
		for _, fn in Bus.onOpen do
			fn(nil)
		end
	end
end
function Bus.show(name: string)
	if Bus.open == name or not Bus.overlays[name] then
		return
	end
	if Bus.open then
		local old = Bus.open :: string
		Bus.open = nil
		Bus.overlays[old].hide()
	end
	Bus.open = name
	Bus.overlays[name].show()
	for _, fn in Bus.onOpen do
		fn(name)
	end
end
function Bus.toggle(name: string)
	if Bus.open == name then
		if not Bus.overlays[name].sticky then
			Bus.close(name)
		end
	elseif not (Bus.open and Bus.overlays[Bus.open :: string].sticky) then
		Bus.show(name)
	end
end

return Bus
