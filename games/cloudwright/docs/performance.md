# cloudwright: slow code the repair helper saw (22:50, commit d4e13d4)
Not measured. Line numbers may have moved.

- src/client/ui/Flight.luau:867: stepCompass runs every frame; it scans all crates, docks and beasts, rewrites every distance label, compares all pins with each other and sorts them. Ten times a second would do for the text and the search.
- src/client/Lanterns.luau:225: fill(l) runs every frame for each lantern within 1800 studs; it reads attributes and builds the sign's text again although nothing changed.
- src/client/Env.luau:911: every frame moves a third of the cloud towers, a third of the sea tiles plus all near ones, and calls every scenery mover.
- src/client/Fleet.luau:182: gauze scans all crates for the nearest one every frame while piloting; ui/Prompts.luau now does the same search ten times a second and could share it.
- src/client/Shoals.luau:155: 14 fish meshes, an emitter and an attachment are created in one frame when a shoal appears during flight; a pool built behind the title would avoid that.
- src/client/ui/Prompts.luau, survey(): mine, new; ten times a second it projects six points per balloon part and scans the crates. It replaces a crate scan that ran every frame.
