--!strict
-- The unmasking: who stood beside you, the longest cover, and the file on your rival.
local Dossier = require("../src/shared/Sim/Dossier")
local Economy = require("../src/shared/Sim/Economy")
local Looks = require("../src/shared/Sim/Looks")
local Maps = require("../src/shared/Sim/Maps")
local Rng = require("../src/shared/Sim/Rng")
local SpyBrain = require("../src/shared/Sim/SpyBrain")
local Config = require("../src/shared/Config")

return function(t: any, _ctx: any)
	local function rival(name: string, dist: number)
		return { id = name, name = name, look = "x", dist = dist }
	end
	local function guest(id: string, dist: number)
		return { id = id, look = "x", dist = dist }
	end
	local function stand(n: any, seconds: number, seen: { any }, hidden: boolean?)
		for _ = 1, seconds do
			Dossier.tick(n, seen, hidden ~= false, 1)
		end
	end
	local lost = { won = false, thief = "Magpie" }

	t.test("nobody near: nobody to unmask, no cover", function()
		local n = Dossier.night()
		stand(n, 30, { rival("Magpie", 14) })
		t.eq(#Dossier.unmask(n, 3), 0)
		t.eq(n.cover, 0)
	end)

	t.test("one near: the seconds are the real ones", function()
		local n = Dossier.night()
		stand(n, 14, { rival("Magpie", 6) })
		local list = Dossier.unmask(n, 3)
		t.eq(#list, 1)
		t.eq(list[1].name, "Magpie")
		t.eq(list[1].seconds, 14)
	end)

	t.test("many near: three at most, one of them innocent, the closest rival last", function()
		local n = Dossier.night()
		stand(n, 20, { rival("Magpie", 6), rival("Rook", 9), guest("g1", 3), guest("g2", 5) })
		stand(n, 9, { rival("Magpie", 6), rival("Wren", 6), guest("g2", 5) })
		local list = Dossier.unmask(n, 3)
		t.eq(#list, 3)
		t.eq(list[1].name, nil)
		t.eq(list[3].name, "Magpie")
		t.eq(list[3].seconds, 29)
		t.eq((n.near["g2"] :: any).seconds, 9, "only the nearest guest counts")
	end)

	t.test("cover: a rival leaving pauses it, being noticed ends it", function()
		local n = Dossier.night()
		stand(n, 10, { rival("Rook", 5) })
		stand(n, 20, {})
		stand(n, 5, { rival("Rook", 5) })
		t.eq(n.cover, 15)
		stand(n, 1, { rival("Rook", 5) }, false)
		stand(n, 8, { rival("Rook", 5) })
		t.eq(n.cover, 15)
		t.eq(n.run, 8)
	end)

	t.test("first night, new best, not a best", function()
		local b = Dossier.book(nil)
		local n = Dossier.night()
		stand(n, 12, { rival("Magpie", 5) })
		local a = Dossier.close(b, n, lost)
		t.ok(a.first and a.newBest)
		t.eq(a.mark, 20)
		local m = Dossier.night()
		stand(m, 22, { rival("Magpie", 5) })
		local c = Dossier.close(b, m, lost)
		t.ok(c.newBest and not c.first)
		t.eq(c.mark, 30, "the mark moves straight past the new best")
		local d = Dossier.close(b, Dossier.night(), lost)
		t.ok(not d.newBest)
		t.eq(d.best, 22)
	end)

	t.test("the file: one habit first, more each meeting, an honest score", function()
		local b = Dossier.book(nil)
		local r = Dossier.close(b, Dossier.night(), lost)
		t.eq(r.name, "Magpie")
		t.eq(r.you .. "-" .. r.them .. "-" .. r.known, "0-1-1")
		r = Dossier.close(b, Dossier.night(), { won = true })
		t.eq(r.you .. "-" .. r.them .. "-" .. r.known, "1-1-2")
		r = Dossier.close(b, Dossier.night(), { won = false, downedBy = "Rook" })
		t.eq(r.name, "Rook")
		t.eq(b.open, "Rook")
		r = Dossier.close(b, Dossier.night(), { won = false, thief = "Magpie", downedBy = "Rook" })
		t.eq(r.name, "Magpie", "the thief goes before the one who knocked you out")
		t.eq(r.them, 2)
		r = Dossier.close(b, Dossier.night(), { won = false })
		t.eq(r.how, "nobody")
		t.eq(r.them, 2, "nobody won, nobody scores")
	end)

	t.test("coming back: only after time away and only with an open file", function()
		local b = Dossier.book(nil)
		t.eq(Dossier.telegram(b, 90000, 600), nil)
		Dossier.close(b, Dossier.night(), lost)
		t.eq(Dossier.telegram(b, 60, 600), nil)
		local note = Dossier.telegram(b, 90000, 600) :: any
		t.eq(note.name, "Magpie")
		t.eq(note.them, 1)
	end)

	t.test("old saves load, broken ones are cleaned", function()
		local p = Economy.migrate({ cred = 5, heists = 3 }, 100, Config.Economy)
		t.eq(Dossier.book(p.dossier).nights, 0)
		local b = Dossier.book({
			open = "Nobody",
			cover = -4,
			files = { Magpie = { them = 2 }, Nobody = { them = 9 }, Rook = "x" },
		})
		t.eq(b.open, "")
		t.eq(b.cover, 0)
		t.eq((b.files.Magpie :: any).known, 1)
		t.eq(b.files.Nobody, nil)
		t.eq(b.files.Rook, nil)
	end)

	t.test("ten regulars, no two alike, every haunt has a desk", function()
		t.eq(#Dossier.Agents, 10)
		for _, id in { "glasshouse", "observatory" } do
			local def = Maps.get(id)
			local desks: { [string]: boolean } = {}
			for _, term in def.terminals do
				desks[term.room] = true
			end
			local seen: { [string]: boolean } = {}
			for _, a in Dossier.Agents do
				local room = a.haunts[id]
				t.ok(desks[room], a.name .. " needs a desk in " .. room)
				t.ok(not seen[room], room .. " belongs to two agents")
				seen[room] = true
				t.ok(#Dossier.habits(a.name, id, tostring) == 3)
			end
		end
		local wears: { [string]: boolean } = {}
		for _, a in Dossier.Agents do
			t.ok(not wears[a.wears])
			wears[a.wears] = true
		end
	end)

	t.test("what the file says is what they do, in at least 70% of heists", function()
		local random = Rng.new(11)
		local function rand(): number
			return random:float()
		end
		local def = Maps.get("glasshouse")
		for _, a in Dossier.Agents do
			local room, nerve = 0, 0
			for _ = 1, 200 do
				local terminals = {}
				for i, term in def.terminals do
					-- A new agent's desk is off limits, so now and then the haunt is taken.
					table.insert(terminals, {
						x = rand() * 200,
						y = 0,
						z = rand() * 200,
						room = term.room,
						index = i,
						ready = rand() > 0.1,
					})
				end
				local function view(heat: number, exposed: boolean): any
					return {
						phase = "infiltrate",
						me = {
							x = 0,
							y = 0,
							z = 0,
							room = "lobby",
							intel = 0,
							heat = heat,
							package = false,
							tranqReady = true,
							decoyReady = true,
							empReady = true,
						},
						terminals = terminals,
						vault = { x = 0, y = 0, z = 0, room = "vault" },
						vaultOpen = false,
						extracts = {},
						others = if exposed
							then {
								{
									x = 5,
									y = 0,
									z = 0,
									room = "lobby",
									id = "p",
									exposed = true,
									rookie = false,
									carrier = false,
									dist = 5,
								},
							}
							else {},
						turretsNear = false,
						crackIntel = 3,
						interactRange = 8,
						tranqRange = 30,
						aggro = 0.35,
						haunt = a.haunts.glasshouse,
						nerve = a.nerve,
					}
				end
				local go = SpyBrain.decide(view(0, false), rand, 30)
				if go.target and (go.target :: any).room == a.haunts.glasshouse then
					room += 1
				end
				local press = SpyBrain.decide(view(60, a.nerve == "dart"), rand, 30)
				if press.kind == ({ decoy = "decoy", dart = "tranq", still = "still" } :: any)[a.nerve] then
					nerve += 1
				end
			end
			t.ok(room / 200 >= 0.7, a.name .. " room " .. room / 2 .. "%")
			t.ok(nerve / 200 >= 0.7, a.name .. " nerve " .. nerve / 2 .. "%")
		end
	end)

	t.test("the open file is always on the guest list, once", function()
		local list = Dossier.guestList({ "", "Wren", "Wren" }, function()
			return 0.5
		end)
		t.eq(list[1], "Wren")
		t.eq(#list, 10)
	end)

	t.test("a witness can describe anybody", function()
		local r = Rng.new(3)
		for _, role in { "guest", "vip", "staff", "security" } do
			for _ = 1, 20 do
				local l = Looks.random(role :: any, function()
					return r:float()
				end)
				t.ok(string.sub(Looks.describe(l), 1, 4) == "The ")
			end
		end
	end)
end
