# chaos-channel: slow code the repair helper saw (22:50, commit ceb6308)
Not measured. Line numbers may have moved.

- src/client/NextTime.luau:388: the trailer builds six dressed puppets in one loop without a pause, right after ROLL IT! is pressed; one play had a 2975 ms stall there, though the PC was shared and other plays showed 45 to 290 ms.
- src/client/Main.client.luau:132: a Heartbeat calls Mood.set and Sound.scene every frame, though the set only changes when the camera moves between stages.
- src/client/Cast/Cast.luau:514: ghosts() walks all descendants of a contestant each time they turn to glass or back, and has no margin at the edge, so someone standing on the limit can flip repeatedly.
- src/client/Results.luau:339: every podium puppet is posed on each RenderStepped while the wrap is open.
- src/client/Camera2.luau:121: camera 2 loops over the whole cast every frame to find the nearest rival; only its see-through check is limited, to once per 0.12 s.
