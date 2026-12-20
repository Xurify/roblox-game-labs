--!strict
-- Late-bound registry so server modules can call each other without require cycles.
-- Main fills it in before any system starts.

local Ctx: { [string]: any } = {}

return Ctx
