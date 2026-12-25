--!strict
--[[ TitlePlan: where the name of the game and its buttons stand. The first picture (src/first) and the real title (Ui/Start) both
ask here, so nothing moves when one takes over from the other. No Roblox globals.
  TitlePlan.of(width, height) -> plan      of the window, in pixels. Everything in the plan is in units, `k` pixels each ]]
local TitlePlan = {}

export type Line = { text: string, k: number, y: number, first: boolean } -- k: how much larger than letters of 100
export type Plan = {
	phone: boolean,
	w: number,
	h: number,
	least: number,
	k: number,
	x: number, -- the middle of the block, pixels from the left edge
	y: number, -- and as a share of the height
	drive: { number }, -- x, y, w, h: middle and size
	others: { number },
	row: { w: number, h: number },
}

function TitlePlan.of(width: number, height: number): Plan
	local phone = math.min(width, height) < 560
	-- on a phone the quiet buttons lie side by side, so that all of them are large enough for a thumb
	local w, h, least = 620, 800, 0.46
	if phone then
		w, h, least = 720, 500, 0.78
	end
	local fit = math.clamp(math.min(height / 900, width / 1250), 0.42, 2.4)
	local k = math.min(math.max(fit, least), width * 0.96 / w, height * 0.96 / h)
	return {
		phone = phone,
		w = w,
		h = h,
		least = least,
		k = k,
		-- always the same distance from the left edge, however wide the screen is
		x = (w * 0.5 + math.min(96, width * 0.05)) * k,
		y = if phone then 0.5 else 0.52,
		drive = if phone then { 170, 268, 340, 98 } else { 170, 392, 340, 112 },
		others = if phone then { 170, 366, 340, 80 } else { 170, 504, 340, 84 },
		row = { w = if phone then 232 else 340, h = if phone then 78 else 68 },
	}
end

-- the middle of the n-th quiet button below the two large ones
function TitlePlan.at(plan: Plan, n: number): (number, number)
	if plan.phone then
		return 116 + (n - 1) * 243, 457
	end
	return 170, 598 + (n - 1) * 78
end

return TitlePlan
