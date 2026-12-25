--!strict
--[[ Wears: what a kid looks like, in words instead of meshes: the same tables its model is cut from (Folk/Kids). Portraits on cards
are painted from this (Ui/Faces), so a card can never show another fur, coat or ear than the kid who holds it.
  Wears.of(kind, look) -> { fur, coat, extra, bent, scarf }?      nil: nobody of that kind ]]
local Wears = {}
export type Wear = {
	fur: { [string]: any }, -- fur pale inner eye, and what that kind has of its own: quill beak patch tip ...
	coat: any, -- Dress.Outfit
	extra: string, -- "" glasses bow plaster
	frame: Color3?, -- of its glasses
	bow: Color3?,
	bent: number?, -- the ear of a hare that hangs: -1 its right one, 1 its left one, 0 none
	scarf: Color3?, -- the one that closes a bowl
}

local NAMES: { [string]: string } = {}
for _, name in
	{
		"Hare",
		"Fox",
		"Hedgehog",
		"Duckling",
		"Cat",
		"Mouse",
		"Owl",
		"Frog",
		"Cow",
		"Goldfish",
		"Pufferfish",
		"Seahorse",
		"Shark",
	}
do
	NAMES[string.lower(name)] = name
end

function Wears.of(kind: string, look: number): Wear?
	local name = NAMES[kind]
	if not name then
		return nil
	end
	local kid = (require :: any)((script.Parent :: any).Kids[name])
	return kid.wears(look)
end

return Wears
