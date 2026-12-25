# Finish (the owner, 25 December 2026)

"Keep going with all of this and then once all the features we've been planning are ready test it out it Roblox and find issues ... clean up the UI and the graphics and get things really looking like the amazing mockups that you made. Things should look really really good and the whole game should be and feel very playable. Once you tested and did 2 rounds of decent review you can mark the MR as ready".

1. [ ] **The storm bear** (`decisions-storm.md`), branch `feat/bus-storm-bear`
   - `Client/Storm/Bear.luau`, driven by `Storm` (lead, wave, caught) and by `Sim/Bear` (pure: trip, phase, lead -> what is seen: lights, blink, wait, reveal, over the road, dip, face, inside).
   - Look: the cloud of the mock-ups, rendered outside Studio (`scripts/outside/bear`) into two layers, shade and light, kept as text in modules and drawn on EditableImages. Both are tinted by the light of the land. Eyes and paws are layers of their own: blink, rise, reach.
   - Behind the bus and in the mirror; in the wave of a big trip it walks round and looks over the roofs ahead, so that the driver sees it.
   - Ears on the storm sign of the board after the reveal.
2. [ ] Planned and not built: quiet trip, a fake that copies one of the crew, Substitute, Other Bus, footprints, false petrol station, Big Eye, false lighthouse, lights/wipers/door/radio on the panel, roof jobs for two, false boss, badges. One after the other, each with its picture and its spec.
3. [ ] Story clean-up: the worst disguise is Benno; one thread at a time.
4. [ ] Look: every scene in Studio beside its mock-up, the difference written down and closed. Interface too, desktop and phone.
5. [ ] Two review rounds: Gemini looks blind at pictures and plays through the logs, we check and repair. Then PR #66 is marked ready. Not merged.
6. [ ] **Video and pictures to show the game** (the owner, 25 December: "Feel free to also record a video as well, or even you can record a trailer for the Roblox showcase and you can make multiple other marketing creatives (this UI work should be delegated to Claude Opus 5.6 btw)"). After point 4, so that it shows the finished look. Only the real game, recorded in Studio, no invented scenes:
   - a plain gameplay video for the owner's review; a trailer of about 30 s with our own sound; three to five thumbnails (1920 x 1080); the game icon (512 x 512); one wide picture for posts
   - designed by one Claude Opus 5.6 delegate with the mock-ups, `look.md` and the recordings. Uploading stays with the owner.
7. After the owner's own review only: Robux, publishing, uploads.

## What is tested (the owner, 25 December: "Okay yeah, sounds good")
- **A whole run in Roblox:** trips 1 to 20 and some after, every vehicle and the change between them, losing, Again, leaving and coming back.
- **Every feature, one by one:** kids, fakes (a real kid never looks fake by accident), panel, fuse, repairs, cleaning, shelves, upgrades, story with both ends of 20, the bear on every kind of trip, everything of point 2.
- **Fun and clear:** the first minute without reading, dull stretches, too much at once, fair for 1, 2, 3 and 4.
- **Look:** each mock-up beside the same scene in the game; hands, faces, floating or crossing things, light, flicker; every screen on a computer and a phone.
- **Runs well:** loading, frames a second, stutter, errors, sounds too loud or missing, joining in the middle.
- **Left to the owner, said openly:** the feel of the mouse, how sounds come across, real friends on real servers.
