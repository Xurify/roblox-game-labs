--!strict
-- A guard who has noticed you. He points, he walks after you, he searches the last place he saw you.
-- Change your look while he cannot see you and he strolls straight past: the perfect vanish.

export type Tuning = {
	SpotSeconds: number, -- the telegraph before he moves
	LoseSeconds: number, -- out of sight this long and he gives up
	CatchRange: number,
	BlindSeconds: number, -- out of sight at least this long for a change to count
	MaxSeconds: number,
}
export type State = { stage: "spot" | "chase" | "search", clock: number, unseen: number, blind: number }
export type Inputs = { seen: boolean, distance: number, changed: boolean }
export type Outcome = "start" | "vanished" | "sawchange" | "lost" | "caught"

local Chase = {}

function Chase.new(): State
	return { stage = "spot", clock = 0, unseen = 0, blind = 0 }
end

function Chase.step(s: State, i: Inputs, dt: number, t: Tuning): Outcome?
	s.clock += dt
	if i.seen then
		s.unseen = 0
	else
		s.unseen += dt
	end
	if s.stage == "spot" then
		if s.clock >= t.SpotSeconds then
			s.stage = "chase"
			return "start"
		end
		return nil
	end
	s.stage = if i.seen then "chase" else "search"
	if i.changed then
		if s.unseen >= t.BlindSeconds then
			return "vanished"
		end
		return "sawchange"
	end
	if i.seen and i.distance <= t.CatchRange then
		return "caught"
	end
	if s.unseen >= t.LoseSeconds or s.clock >= t.MaxSeconds then
		return "lost"
	end
	return nil
end

return Chase
