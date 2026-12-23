# sandsail-corsairs: slow code the repair helper saw (22:50, commit d688207)
Not measured. Line numbers may have moved.

- src/client/Ui/VoyageHud.luau:775 VoyageHud.step runs every frame: five GetTagged lists, a table and sort of all crates (818), a scan of all ships, then untangle (693) with more tables; 10 times a second would do.
- src/client/Helm.luau:184 the Helm step runs every frame: deck:GetChildren at 272, GetTagged for Crate, Flotsam and Figure at 292 and 307, and a scan of all ships.
- src/client/Helm.luau:447 makes a new RaycastParams every frame while steering; one shared object would do.
- src/client/Look/Desert.luau:744 lay() runs every 0.12 s and rebuilds string keys and distances for every tile within 1500 studs, plus a sort, even when nothing is missing; skip it until the camera changes tile.
- src/client/Look/Desert.luau fill() and clearFar(), called by dressSand every 0.12 s, build a string key for up to 81 cells and 49 landmark squares and split every stored key when nothing is left to build.
- src/client/Fx.luau:815 every 0.14 s looks through all ships for crawling raiders to burn; new with the walk-over feature, cheap with few ships.
- src/client/Fx.luau:238, 337, 392 and 694 each effect opens its own RenderStepped connection; I did not check how many are live at once in a fight.
- src/client/Fx.luau crunch() throws 26 planks, a burst and a dust ring in one frame, then 8 planks and a ring 0.75 s later.
- src/client/Ui/Caption.luau:266 Caption.duel builds a raider portrait in a viewport during play, at the moment the duel starts.
- Stalls in the final fixed-route run (busy PC): 6243 ms at 6.6 s and 2359 ms at 13.7 s while loading; in play 508 ms at 125.1 s (near the wreck page) and 432 ms at 159.9 s.
