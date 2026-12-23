# doppel-agents: slow code the repair helper saw (22:50, commit 9a2f65d)
Not measured. Line numbers may have moved.

- src/client/Ui/Cut.luau:385 (glyph) and src/client/Ui/Play.luau:670 (band): headline letters are painted the first time they are needed, so the best moments read 'G OSTED', 'E POSED', 'RAN'; only Unmask.luau:135 calls Cut.ready, and calling it for the headline letters while loading should cure it.
- HUD papers (orders card, gadget cards, marker tag) are painted in the background and were still missing up to about 25 s into play in the busy baseline run, so dark text stood on a dark room (before/flag_lens_32.jpg).
- src/client/Cast.luau:671-692: Cast.step lists all children of Crowd and FX and calls track on every model every frame; ChildAdded would do.
- src/client/Cast.luau:740: while a guest fades, model:GetDescendants() runs every frame for that guest.
- src/client/Lens.luau:227: one Spherecast every frame; it was there before me.
- src/client/Lens.luau:108 and :168 (mine): 5 times a second 9 raycasts, up to about 110 casts more when a wall is near, plus one pass over all parts tagged Column; I replaced the old per-frame Column loop with this.
- src/client/Ui/Play.luau:1208 (mine): a new 0.14 s tween on the note with every server state message while a prompt is shown.
- src/client/Ui/Play.luau:1289: guard marks are built as new billboards during play, one each time a guard changes his mind.
