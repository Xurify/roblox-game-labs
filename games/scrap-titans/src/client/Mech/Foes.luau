--!strict
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local S: { [string]: (Mesh.Builder) -> () } = {}
return { Draw = S, Mirror = {} :: { string } }
