# frostline-express: slow code the repair helper saw (22:50, commit da19e46)
Not measured. Line numbers may have moved.

- src/client/Scenery.luau:189-200: Lighting.FogEnd, FogStart, Ambient, Brightness and OutdoorAmbient are written on every Heartbeat, even when nothing changed.
- src/client/World/Crew.luau:586 and 601: all 8 figures are posed and bulk-moved every frame, also the ones that are hidden, fully faded or several cars away.
- src/client/World/Crew.luau:574: inView does a raycast every frame for each passenger who is showing a habit.
- src/client/World/Train.luau:664: every sconce and watch clock gets a distance check and a LocalTransparencyModifier write every frame.
- src/client/UI/Hud.luau:1013: the marker's way to the goal is worked out every frame while the marker shows (it came with the leftover edits, cheap maths only).
- src/client/UI/Prompts.luau:235: a loop checks every ProximityPrompt each 0.15 s; it could run only when the player crosses the carriage wall (it came with the leftover edits).
- src/client/UI/Scenes.luau:201, 465, 496 and 739: the glimpse, the chase and the left-behind scene clone whole figures during play; the chase clones two and builds about 10 parts at its first frame.
