--!strict
--[[ Things in the landscape that can be heard say so here: Ears.hear(name, at). Whoever plays the sounds hangs on to `Ears.on`. ]]
local Ears = { on = nil :: ((name: string, at: Vector3?) -> ())? }

function Ears.hear(name: string, at: Vector3?)
	local on = Ears.on
	if on then
		on(name, at)
	end
end

return Ears
