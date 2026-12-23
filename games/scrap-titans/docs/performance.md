# scrap-titans: slow code the repair helper saw (22:50, commit 002757d)
Not measured. Line numbers may have moved.

- src/server/Mechs.luau:968 and :584: every shot and wreck also sends a 'snd' effect that no client handler reads, about 1,000 to 2,200 dead entries per match to every client.
- src/client/CameraDrive.luau:343: aimPoint runs every frame, before the 20 Hz send limit, and limbNear (line 162) loops over every part of every foe near the view.
- src/client/Mech/Rig.luau:515: one raycast per leg, per mech, per frame, for all ten mechs.
- src/client/Ui/Hud.luau:999: the slow tick runs at 20 Hz (it was 10 Hz before the unfinished edits), and nearestLimb (901) and inboundLimb (926) each scan all of workspace.Debris in it.
- src/client/Ui/Hud.luau:985: every name plate's CFrame and health bar size are written every frame, including hidden plates.
- src/client/Kit/Sfx.luau:390: each positioned cue creates a new Attachment, kept for 10 s, plus new sound layers; there is no pool.
- src/client/Fx.luau:1240: a Heartbeat loop goes through all mechs every frame only to remember the player's own id.
- src/client/Fx.luau:674 and :727: each mortar shell and each danger mark opens its own RenderStepped connection.
- src/client/Ui/Hud.luau plateFor: builds a Part, a BillboardGui and labels during play each time a foe respawns.
