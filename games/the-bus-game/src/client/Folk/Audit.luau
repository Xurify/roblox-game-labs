--!strict
--[[ Audit: one figure large in each picture, from all sides, in the middle of a blink, mouth open, hands with what they hold
(docs/model-check.md). Demo runs it as "audit". workspace attributes: FolkWho = "marge,lou" (nothing = everybody),
FolkViews = "front,blink" (nothing = all). It also measures gaps: loose pieces and mouths that leave the head. ]]
local Audit = {}
local v3, cf = Vector3.new, CFrame.new

type Who = {
	name: string,
	kind: string,
	look: number?,
	o: any?,
	say: ((any) -> ())?,
	hands: ((any) -> ())?,
	aim: Vector3?, -- where the hands are, when they are not in front of the belly
	also: any?,
	only: any?,
}
local PEOPLE: { Who } = {
	{
		name = "marge",
		kind = "marge",
		also = {
			drink = function(f)
				f:start("drink", 1e5)
				f.bitT = 5e4
			end,
		},
	},
	{ name = "lou", kind = "tortoise" },
	{ name = "albert-doyle", kind = "mole" },
	{ name = "mrs-park", kind = "teacher" },
	{ name = "alien", kind = "alien", o = { home = "lantern" }, aim = Vector3.new(0, -0.45, 0) },
	{ name = "hare-kid", kind = "hare", o = { home = "fam_01" } },
	{ name = "fox-kid", kind = "fox", o = { home = "fam_02" } },
	{ name = "hedgehog-kid", kind = "hedgehog", o = { home = "fam_09" } },
	{ name = "duckling-kid", kind = "duckling", o = { home = "lantern" } },
	{ name = "hare-father", kind = "hare", look = 2, o = { grown = true, home = "fam_01" } },
	{ name = "hare-mother", kind = "hare", look = 1, o = { grown = true, home = "fam_01" } },
	{ name = "hedgehog-father", kind = "hedgehog", look = 2, o = { grown = true, home = "fam_02" } },
	{ name = "hedgehog-mother", kind = "hedgehog", look = 1, o = { grown = true, home = "fam_02" } },
	{ name = "duck-father", kind = "duckling", look = 2, o = { grown = true, home = "fam_09" } },
	{ name = "duck-mother", kind = "duckling", look = 1, o = { grown = true, home = "fam_09" } },
	{ name = "cat-kid", kind = "cat", o = { home = "fam_03" } },
	{ name = "mouse-kid", kind = "mouse", o = { home = "fam_04" } },
	{ name = "owl-kid", kind = "owl", o = { home = "fam_05" } },
	{ name = "frog-kid", kind = "frog", o = { home = "fam_08" } },
	{ name = "cow-kid", kind = "cow", look = 402, o = { home = "fam_17" } },
	{ name = "cow-mother", kind = "cow", look = 1, o = { grown = true, home = "fam_17" } },
	{ name = "cow-father", kind = "cow", look = 2, o = { grown = true, home = "fam_17" } },
	{ name = "cat-mother", kind = "cat", look = 1, o = { grown = true, home = "fam_03" } },
	{ name = "cat-father", kind = "cat", look = 2, o = { grown = true, home = "fam_03" } },
	{ name = "mouse-mother", kind = "mouse", look = 1, o = { grown = true, home = "fam_04" } },
	{ name = "mouse-father", kind = "mouse", look = 2, o = { grown = true, home = "fam_04" } },
	{ name = "owl-mother", kind = "owl", look = 1, o = { grown = true, home = "fam_05" } },
	{ name = "owl-father", kind = "owl", look = 2, o = { grown = true, home = "fam_05" } },
	{ name = "frog-mother", kind = "frog", look = 1, o = { grown = true, home = "fam_08" } },
	{ name = "frog-father", kind = "frog", look = 2, o = { grown = true, home = "fam_08" } },
	{ name = "goldfish-kid", kind = "goldfish", o = { home = "fam_10" } },
	{ name = "pufferfish-kid", kind = "pufferfish", o = { home = "fam_11" } },
	{ name = "seahorse-kid", kind = "seahorse", o = { home = "fam_12" } },
	{ name = "shark-nika", kind = "shark", look = 374, o = { home = "fam_16" } },
	{ name = "shark-tavi", kind = "shark", look = 381, o = { home = "fam_16" } },
	{ name = "shark-bo", kind = "shark", look = 388, o = { home = "fam_16" } },
	{ name = "hare-lana", kind = "hare", look = 395, o = { home = "fam_16" } },
	{ name = "shark-mother", kind = "shark", look = 1, o = { grown = true, home = "fam_16" } },
	{ name = "shark-father", kind = "shark", look = 2, o = { grown = true, home = "fam_16" } },
	{ name = "goldfish-mother", kind = "goldfish", look = 1, o = { grown = true, home = "fam_10" } },
	{ name = "goldfish-father", kind = "goldfish", look = 2, o = { grown = true, home = "fam_10" } },
	{ name = "pufferfish-mother", kind = "pufferfish", look = 1, o = { grown = true, home = "fam_11" } },
	{ name = "pufferfish-father", kind = "pufferfish", look = 2, o = { grown = true, home = "fam_11" } },
	{ name = "seahorse-mother", kind = "seahorse", look = 1, o = { grown = true, home = "fam_12" } },
	{ name = "seahorse-father", kind = "seahorse", look = 2, o = { grown = true, home = "fam_12" } },
	{
		name = "ghost-kid",
		kind = "hare",
		o = { home = "fam_01", costume = "ghost" },
		hands = function(f)
			f:bag("lamp")
			task.wait(1.4)
		end,
		aim = Vector3.new(0.45, -0.25, -0.5),
	},
	{
		name = "ghost-duckling",
		kind = "duckling",
		o = { costume = "ghost" },
		only = { front = true, side = true, back = true },
	},
	{
		name = "boss",
		kind = "heron",
		also = {
			write = function(f)
				f:start("write", 6)
			end,
		},
	},
	{
		name = "trainee-assistant",
		kind = "trainee",
		look = 5,
		also = {
			salute = function(f)
				f:start("salute", 6)
			end,
		},
	},
	{ name = "trainee-driver", kind = "trainee", look = 2 },
	{ name = "trainee-boots", kind = "trainee", look = 1, only = { front = true, side = true, back = true } },
	{ name = "trainee-lunchboxes", kind = "trainee", look = 3, only = { front = true, side = true, back = true } },
	{ name = "trainee-raincoat", kind = "trainee", look = 4, only = { front = true, side = true, back = true } },
}
Audit.PEOPLE = PEOPLE

local function list(name: string): { [string]: boolean }?
	local s = workspace:GetAttribute(name) :: string?
	if not s or s == "" then
		return nil
	end
	local out = {}
	for _, w in string.split(s, ",") do
		out[w] = true
	end
	return out
end

-- how far a mouth stands off the head, and whether it leaves the outline seen from the front
local function measure(f: any, name: string)
	local head: BasePart? = nil
	for _, p in f.pieces do
		if p.joint == "head" and p.part.Name == "Head" then
			head = p.part
		end
	end
	local mouth = f.lit[f.mouth]
	if head and mouth then
		local a: CFrame, b: CFrame = head.CFrame, mouth.part.CFrame
		local d = (a :: any):PointToObjectSpace(b.Position)
		local low = d.Y - mouth.part.Size.Y / 2 + head.Size.Y / 2
		print(
			string.format(
				"AUDIT %s: chin under the mouth %.2f, mouth in front of the head box %.2f",
				name,
				low,
				-d.Z - head.Size.Z / 2
			)
		)
	end
end

function Audit.play(k: any, put: any, wipe: any, studio: any)
	local who, views = list("FolkWho"), list("FolkViews")
	local cam = workspace.CurrentCamera :: Camera
	local old = cam.FieldOfView
	pcall(function()
		game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
	for _, w in PEOPLE do
		if who and not who[w.name] then
			continue
		end
		studio("7C9A98")
		local f = put(w.kind, w.look or 1, cf(0, 40, 0), w.o, true)
		task.wait(0.8)
		local box, size = f.model:GetBoundingBox()
		local mid: Vector3 = box.Position
		-- the figure turns, the camera and the light stay: angle 90 shows its left side
		local function from(angle: number, high: number, at: Vector3, tall: number)
			cam.FieldOfView = 24
			f:place(cf(0, 40, 0) * CFrame.Angles(0, math.rad(angle), 0))
			k.look(at + v3(0, high, -1).Unit * (tall * 0.56 / math.tan(math.rad(12))), at)
		end
		local function take(name: string, set: (() -> ())?, seconds: number?)
			if (views and not views[name]) or (w.only and not w.only[name]) then
				return
			end
			if not set then
				f.bit, f.waving = nil, 0
			end
			if set then
				set()
			end
			task.wait(seconds or 0.25)
			k.shot(w.name .. "-" .. name)
			measure(f, w.name .. "-" .. name)
		end
		local tris, parts = 0, 0
		for _, p in f.pieces do
			if p.on then
				tris += (p.part:GetAttribute("Tris") :: number?) or 0
				parts += 1
			end
		end
		print(string.format("AUDITED %s: %d triangles in %d parts, %.1f studs high", w.name, tris, parts, size.Y))
		-- where they are: the biggest first
		local big: { { name: string, n: number } } = {}
		for _, p in f.pieces do
			if p.on then
				table.insert(
					big,
					{ name = p.joint .. "/" .. p.part.Name, n = (p.part:GetAttribute("Tris") :: number?) or 0 }
				)
			end
		end
		table.sort(big, function(x: any, y: any): boolean
			return x.n > y.n
		end)
		local line: { string } = {}
		for i = 1, math.min(9, #big) do
			line[i] = big[i].name .. " " .. big[i].n
		end
		print("AUDITPARTS " .. w.name .. ": " .. table.concat(line, ", "))
		local tall = math.max(size.Y, 2.2)
		f.nextBlink = 1e9
		from(0, 0.06, mid, tall)
		take("front")
		f.gaze = { yaw = 0, pitch = 0 }
		from(38, 0.12, mid, tall)
		take("quarter")
		from(90, 0.04, mid, tall)
		take("side", nil, 0.5)
		from(-90, 0.04, mid, tall)
		take("side2")
		from(180, 0.1, mid, tall)
		take("back")
		-- close: the face
		f.gaze = { cam = true }
		local face: CFrame = f:head() * cf(0, if f.rig.tall then 0.42 else 0.34, 0)
		local h = if f.rig.tall then 2.5 else 2
		from(12, 0.05, face.Position, h)
		take("face", nil, 0.7)
		take("blink", function()
			f.holdShut = 0.5
		end)
		take("closed", function()
			f.holdShut = 1
		end)
		f.holdShut = nil
		take("mouth", function()
			f.force = function(P)
				P.mouth, P.open = "shout", 1
			end
		end, 0.4)
		from(-60, 0.02, face.Position, h)
		take("mouth-side", nil, 0.3)
		from(12, 0.05, face.Position, h)
		take("laugh", function()
			f.force = function(P)
				P.mouth, P.open, P.joy = "laugh", 1, true
			end
		end, 0.4)
		f.force = nil
		-- the hands
		if w.hands then
			w.hands(f)
		end
		local arms = if f.rig.tall then 2.6 else 1.5
		from(
			-34,
			0.16,
			v3(0, mid.Y - (if f.rig.tall then 0.2 else 0.35), 0)
				+ CFrame.Angles(0, math.rad(-34), 0) * (w.aim or Vector3.zero),
			arms
		)
		take("hands", nil, 0.5)
		from(
			34,
			0.16,
			v3(0, mid.Y - (if f.rig.tall then 0.2 else 0.35), 0)
				+ CFrame.Angles(0, math.rad(34), 0) * (w.aim or Vector3.zero),
			arms
		)
		take("hands2", nil, 0.2)
		for name, set in w.also or {} do
			from(-40, 0.05, v3(0, mid.Y + (if f.rig.tall then 0.6 else 0.1), 0), if f.rig.tall then 3.2 else 2.6)
			take(name, function()
				set(f)
			end, 1.2)
		end
		wipe()
	end
	cam.FieldOfView = old
end

return Audit
