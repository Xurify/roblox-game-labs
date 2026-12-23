--!strict
--[[ What server and client say to each other. Remotes (folder Remotes in ReplicatedStorage):
Ask (client to server), Tell (server to client). Times are workspace:GetServerTimeNow(). Places are studs from `origin`.

Ask(topic, value)
  "turn", seconds    the hand of the clock (one clock for the room)
  "sleep"            lies down; again = gets up. While friends dream already: down to them
  "skip"             any key on the way: the rest of it goes by quickly
  "use", what        "pull", "take" or "put", as the button said. The one button in the dream: pull a friend out, take, swap, put down
  "test", what, v    Studio only: layer, ring, hold id, caught, fold, come, guest bool, give id, all, rejoin, forget, best n, odds

Tell(topic, data)
  "hello"    { origin, slot, profile, alarm, tester }
  "people"   { alarm, till: number?, list = { { id, name, slot, phase, ready, nights, things, guest } } }
             whenever something changes; till = when everybody falls asleep (friends)
  "phase"    { id, phase: "fall" | "dream" | "wake" | "home", from, till, first: boolean?, result: Profile.Result? }
             fall: on the way down until `till`.  wake: on the way up until `till`; result and profile only to yourself
  "skip"     { id, till }     the way down or up of this person is over at `till` already
  "dream"    { seed, began, alarm, guests }     the dream everybody lies in; again after a tester skip
  "layer"    { layer, things = { Thing }, folds = { { x, z, yaw, flat } } }
  "thing"    Thing = { iid, id, x, z, by = { userId }, tucker: number?, till: number? }      taken, put down, carried off
  "early"    Thing     something of the next layer, up until `till` (seconds of the dream)      "gone" { iid }   under again
  "tuckers"  { t, { x, z, yaw, mode, who } * n }     flat list, ten times a second; mode 0 drift, 1 comes, 2 tucks, 3 dazed
  "heard"    { tucker, id }                     it has just heard this person
  "hide"     { id, fold }    "flat" { fold }    under a fold; a fold is used up
  "ring"     {}                                 the last ten seconds
  "caught"   { id, tucker, till }   "free" { id, by }    in its arms; pulled out by a friend
  "back"     { x, z }                           you moved faster than you can: stand here
  "profile"  Data                               tester only
]]
return {}
