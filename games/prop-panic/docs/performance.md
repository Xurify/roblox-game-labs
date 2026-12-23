# prop-panic: slow code the repair helper saw (22:50, commit bf1a276)
Not measured. Line numbers may have moved.

- src/client/House/ClearView.luau:180: calls GetTagged('PP_Wall') and loops over every wall each frame while the play camera is on; the list could be cached.
- src/client/House/ClearView.luau:248: loops over every registered prop, piece of furniture and wall 10 times a second; this pass added the walls, disguised friends and the toy cage to that list.
- src/client/Main.client.luau:679, 691, 742: builds new tables every frame for the shelf, the whole Hud view and the world pins, even when nothing changed.
- src/client/Main.client.luau:627, 660, 733: looks up the nearest Collector up to three times in one frame.
- src/client/Closeup.luau:209: re-frames the shot every frame while he sniffs (three raycasts plus a rebuilt exclude list).
- src/client/House/Critters.luau:444: every disguised toy animates each frame with a 1e9 reach, so none are skipped when far away or in another room.
- src/client/House/Critters.luau:355: prop templates are fetched, and probably sculpted on first use, while a round's map is dressed; most stalls in the cards fall between 6 and 14 s, around the title and the start of the hide phase.
- src/client/House/Critters.luau:470: new in this pass, 5 times a second and only as the Collector: GetTagged plus a loop over all toys to decide the half fade.
- src/client/UI/Hud.luau:845: calls heart:GetChildren() every frame to resize the badge's eyes.
- Already removed in this pass: the close-up called workspace:GetDescendants() each time it started.
