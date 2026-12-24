--!strict
-- The cat has it: a paw comes down over the picture, dark fur and purring, then light falls in between the toes.
-- Painted pieces right in front of the lens: a paw of real parts looked like plastic so near.
--   local p = Paw.new()    p.play()    p.step(dt)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Paper = require(script.Parent.Parent.Ui.Paper)
local Spring = require(script.Parent.Parent.Ui.Spring)

return {
	new = function()
		local gui = Instance.new("ScreenGui")
		gui.Name = "Paw"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 40
		gui.Enabled = false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
		local function piece(name: string, z: number): ImageLabel
			return Paper.image(gui, name, { AnchorPoint = Vector2.new(0.5, 1), ZIndex = z, Active = false })
		end
		local back = piece("pawPalm", 1)
		local toes = { piece("pawToe", 2), piece("pawToe", 3), piece("pawToe", 3), piece("pawToe", 2) }
		local palm = piece("pawPalm", 5)
		local t = math.huge
		local come = Spring.new(0, 1.9, 0.72)
		local open = Spring.new(0, 1.3, 0.85)
		local function put(g: GuiObject, x: number, bottom: number, wide: number, tall: number, angle: number)
			g.Position, g.Size = UDim2.fromOffset(x, bottom), UDim2.fromOffset(wide, tall)
			g.Rotation = angle
		end
		return {
			busy = function(): boolean
				return t < 1.9
			end,
			play = function()
				t = 0
				come.x, come.v, open.x, open.v = 0, 0, 0, 0
				gui.Enabled = true
			end,
			step = function(dt: number)
				if t == math.huge then
					return
				end
				t += dt
				local away = t > 1.3
				come.goal = if away then 0 else 1
				come.z = if away then 1 else 0.72
				open.goal = if t > 0.7 then 1 else 0
				local c, o = come:step(dt), open:step(dt)
				if away and c < 0.02 then
					t = math.huge
					gui.Enabled = false
					return
				end
				local all = Workspace.CurrentCamera.ViewportSize
				local W, H = all.X, all.Y
				local u = math.max(W, H * 1.5)
				-- purring: you feel it in the paw
				local purr = math.sin(t * 52) * 0.0022 * u * math.clamp((t - 0.25) * 5, 0, 1)
				-- the more it covers, the less light reaches it
				local k = 1 - 0.62 * math.clamp(c * 1.6 - 0.6, 0, 1) * (1 - math.clamp(o, 0, 1) * 0.75)
				local shade = Color3.new(k, k * 0.97, k * 0.95)
				back.ImageColor3 = Color3.new(k * 0.34, k * 0.3, k * 0.28)
				palm.ImageColor3 = shade
				for _, toe in toes do
					toe.ImageColor3 = shade
				end
				local lift = (1 - c) * -1.35 * u + purr
				local mid = W / 2 + math.sin(t * 5) * 0.004 * u
				-- the dark behind everything goes first, then the light comes in between the toes
				put(back, mid, H * 0.5 + 0.92 * u + lift - o * 1.5 * u, 2.4 * u, 1.95 * u, 0)
				for i, toe in toes do
					local s = i - 2.5
					put(
						toe,
						mid + s * (0.245 + 0.085 * o) * u,
						H * 1.04 - (0.016 * s * s - 0.03 * o) * u + lift,
						0.36 * u,
						0.576 * u,
						s * (-3 - 5 * o)
					)
				end
				put(palm, mid, H * 0.66 - 0.05 * o * u + lift, 1.02 * u, 0.83 * u, 0)
			end,
		}
	end,
}
