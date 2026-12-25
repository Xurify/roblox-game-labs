--!strict
--!native
--[[ June: June Patel, the old beaver who runs Hillside Gas. Broad and unhurried, a headscarf with a knot, a mustard work shirt under
blue overalls, a rag in the pocket. Her flat tail hangs behind her. ]]
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local Big = require(Folk.Big)
local hex, v3, cf, ang = Shape.hex, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local WHITE = Shape.WHITE

local FUR, PALE, PAD, SCARF = hex("8A5A3E"), hex("D9B48C"), hex("5A3B2E"), hex("C4553F")
local E: Shape.Eyes = {
	x = 0.46,
	y = 1.02,
	z = -0.93,
	size = v3(0.35, 0.4, 0.23),
	turn = 0.34,
	iris = 0.86,
	tip = 0.02,
	plain = true,
}
local SKULL = Shape.skull(v3(1.98, 1.62, 1.74), cf(0, 0.88, 0), {
	Shape.bump(0, -0.26, -1, 0.3, 0.11), -- a broad short snout
	Shape.bump(0.66, -0.5, -0.5, 0.2, 0.14),
	Shape.bump(-0.66, -0.5, -0.5, 0.2, 0.14),
})
E.skull = SKULL
local function paint(d: Vector3): Color3
	local m = Shape.near(d, v3(0, -0.42, -0.9).Unit, 0.14) * 1.25
	for s = -1, 1, 2 do
		m += Shape.near(d, v3(s * 0.62, -0.42, -0.66).Unit, 0.09) * 0.7
		m += Shape.near(d, v3(s * 0.45, 0.14, -0.88).Unit, 0.04) * 0.6
	end
	return FUR:Lerp(PALE, clamp((m - 0.3) * 1.5, 0, 0.92))
end
local overall: Dress.Outfit = {
	cloth = "cord",
	base = hex("D9A441"),
	second = hex("3F6486"),
	trim = hex("F1E2BD"),
	collar = "none",
	front = "bib",
	trousers = hex("3F6486"),
	boot = hex("6E4A33"),
}

return {
	{
		kind = "beaver",
		voice = "mole",
		looks = 1,
		rig = Big.rig({
			eyes = E,
			mouth = v3(0, 0.44, -1.03),
			mouthTip = 0.24,
			nose = v3(0, 0.76, -1.24),
			brow = v3(0.44, 1.36, Shape.front(SKULL, 0.44, 1.36) - 0.05),
			face = 0.9,
			shoulder = v3(0.9, 1.5, -0.04),
		}),
		jobs = function()
			return Big.join(
				Big.dressed("june", overall, false, FUR, PAD, function(b, s)
					-- the tail: flat, broad, with a crossed pattern pressed into it, not scales
					local from = #b.p
					b:tube(Mesh.curve({ v3(0, 0.1, 0.7), v3(0, -0.1, 1.12), v3(0, -0.5, 1.32) }, 4), function(t)
						return 0.3 - t * 0.06
					end, 12, FUR)
					local flat = cf(0, -1.06, 1.4) * ang(-0.1, 0, 0)
					b:blob(v3(0.98, 1.5, 0.24), 3, flat, PAD)
					for k = -1, 1 do
						for side = -1, 1, 2 do
							b:tube({
								flat * v3(-0.3, k * 0.3 - side * 0.14, side * 0.1),
								flat * v3(0.3, k * 0.3 + side * 0.14, side * 0.1),
							}, 0.02, 5, PAD:Lerp(WHITE, 0.12))
						end
					end
					-- a rag hangs out of the pocket
					local p = Dress.on(s, 0.42, 0.72, 0.05)
					b:box(v3(0.32, 0.46, 0.06), 0.03, p * ang(0, 0, 0.12), hex("F1E2BD"))
					b:box(v3(0.32, 0.07, 0.065), 0.01, p * ang(0, 0, 0.12) * cf(0, -0.12, 0), SCARF)
					Shape.plain(b, from)
				end),
				Big.face(E, "june", hex("4A2E22"), FUR:Lerp(WHITE, 0.1), hex("E6D3BC"), 0.06, paint),
				{
					head = {
						key = "junehead",
						make = function()
							local b = Mesh.new()
							Shape.sculpt(b, SKULL.size, 4, SKULL.at, SKULL.bumps, paint)
							b:shade({ low = 0.92, high = 1.06, grain = 0.03, under = 0.12 })
							local from = #b.p
							b:blob(v3(0.5, 0.34, 0.26), 3, cf(0, 0.78, -1.2), hex("3E2A26"))
							Shape.gloss(b, from, v3(0, 0.78, -1.2), v3(0.5, 0.34, 0.26), 0.3)
							for s = -1, 1, 2 do
								-- small round ears in front of the scarf
								b:blob(
									v3(0.44, 0.44, 0.2),
									3,
									cf(s * 0.86, 1.42, -0.08) * ang(0, s * 0.35, s * -0.3),
									FUR
								)
								b:blob(
									v3(0.26, 0.26, 0.1),
									2,
									cf(s * 0.88, 1.42, -0.18) * ang(0, s * 0.35, s * -0.3),
									PALE
								)
								for k = 0, 1 do
									local q = v3(s * 0.34, 0.62 + k * 0.08, -1.06)
									b:tube({
										q,
										q + v3(s * 0.34, 0.04 + k * 0.06, 0.06),
										q + v3(s * 0.56, 0.02 + k * 0.1, 0.18),
									}, 0.01, 4, hex("EFE0CC"))
								end
							end
							-- the scarf: a cap of cloth over the back of the head, a rolled edge, a knot with two ends behind
							Shape.sculpt(b, v3(2.02, 1.72, 1.7), 4, cf(0, 0.98, 0.2), {}, function()
								return SCARF
							end)
							local rim = {}
							for i = 0, 18 do
								local a = i / 18 * pi
								rim[i + 1] = v3(cos(a) * 1.0, 0.92 + sin(a) * 0.86, -0.2 - sin(a) * 0.16)
							end
							b:tube(rim, 0.075, 7, hex("F6E7C6"))
							b:blob(v3(0.36, 0.3, 0.26), 2, cf(0, 0.62, 1.02), SCARF)
							for s = -1, 1, 2 do
								b:blob(v3(0.24, 0.56, 0.12), 2, cf(s * 0.16, 0.34, 1.06) * ang(0.12, 0, s * 0.4), SCARF)
							end
							return Shape.felt(b, "Head")
						end,
					},
				}
			)
		end,
		mouths = Shape.mouths(
			0.44,
			false,
			nil,
			nil,
			{ skull = SKULL, at = v3(0, 0.44, -1.03), tip = 0.24, high = 0.7 }
		),
	},
}
