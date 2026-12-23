# primal-hunt: slow code the repair helper saw (22:50, commit 0cb1ed9)
Not measured. Line numbers may have moved.

- src/client/Fx/Effects.luau:627: the cage sets Size and CFrame on a large neon mesh every frame for its whole 12 s, although it stops growing after 0.55 s.
- src/client/Fx/Spark.luau:258: every ring is a cloned MeshPart that is resized each frame and then destroyed; rings are not pooled, although the file header says everything is.
- src/client/View/Camera.luau:178: builds a new table of all player characters every frame just to see whether the list changed.
- src/client/View/Camera.luau:117: crowding loops over every track, wildlife included, each frame to find the nearest beast.
- src/client/Actors/Cast.luau:107: unveil makes a new table each frame and walks up to four grid cells of trunks.
- src/client/Fx/Effects.luau:57: each damage number builds a new BillboardGui, TextLabel and UIStroke, up to about four a second while firing, and destroys them after 0.95 s.
- src/client/Fx/Spark.luau: the ring hoops used to be built at the first ring of a hunt; Spark.warm now builds them at start with the other effect meshes.
