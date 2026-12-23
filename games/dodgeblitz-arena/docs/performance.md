# dodgeblitz-arena: slow code the repair helper saw (22:50, commit 6a8968c)
Not measured. Line numbers may have moved.

- src/client/Athlete.luau:236: team kits are built piece by piece when the first match starts, so all six fighters mesh-build during play and wear yellow for 1.9 to 3.0 s (busy PC).
- src/client/Athlete.luau:940: Athlete.preload() would build team kits early but nothing calls it, and it only covers head 1 and three skins, so it needs each fighter's real head, hair and skin.
- src/client/Athlete.luau:780-790: every frame, for every fighter, a new closure is made and a 'look' string is joined from ToHex() colours just to see whether the kit changed.
- src/client/Athlete.luau:867: while the hit flash runs, Material is set again on every body piece each frame; it only needs setting when it turns on and off.
- src/client/Athlete.luau:881: the name tag's text and colour are written every frame for every fighter.
- src/client/Hud/Reticle.luau:212: nearestBall() goes through every tagged ball, reading attributes, each frame while you hold no ball.
- src/client/Fx.luau:342: Fx.confetti makes a new part and one emitter per colour each call, and your own knockout calls it twice (lines 617 and 638); a pool would avoid that.
- src/client/Fx.luau:158 and 210: every burst creates and destroys an Attachment, a BillboardGui and its images during play, about 90 to 170 bursts per 95 to 105 s of play.
