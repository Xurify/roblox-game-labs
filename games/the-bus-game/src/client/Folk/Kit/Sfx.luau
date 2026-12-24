--!strict
-- One sound kit for all: the passengers play through the same mixing desk as the bus, with their own list of names.
local SoundKit = require(script.Parent.Parent.Parent.SoundKit)
export type Take = SoundKit.Take
export type Layer = SoundKit.Layer
export type Recipe = SoundKit.Recipe
return SoundKit.book("folk")
