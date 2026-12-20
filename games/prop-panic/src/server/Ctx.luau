--!strict
-- Late-bound registry so server services can call each other without require
-- cycles. Main fills it at boot: Ctx.Actors, Ctx.Round, Ctx.Bots, ...

local Ctx: { [string]: any } = {}

return Ctx
