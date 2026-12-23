--!strict
-- One mesh kit for the whole game: every copy has its own queue, and the engine only allows eight open meshes.
local Mesh = require(script.Parent.Parent.Parent.Kit.Mesh)
export type Shade = Mesh.Shade
export type BuildOptions = Mesh.BuildOptions
export type Builder = Mesh.Builder
return Mesh
