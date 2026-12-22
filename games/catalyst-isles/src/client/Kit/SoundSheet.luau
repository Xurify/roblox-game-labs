--!strict
-- Recorded sounds for this game. Upload assets/audio/sounds.ogg and assets/audio/music.ogg to Roblox, then put
-- their numbers in `id` and `musicId`. While they are 0, every sound uses its built-in recipe instead.
local slices: { [string]: { number } } = {} -- name = { start, length, volume }
local tracks: { [string]: { number } } = {} -- name = { start, length }
return { id = 0, musicId = 0, slices = slices, tracks = tracks }
