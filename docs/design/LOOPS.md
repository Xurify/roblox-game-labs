# Loops: what makes someone play again

Read with your game's loop note in `games/<slug>/docs/feedback.md`. Written 2026-12-22 from the sources at the bottom.

## The idea in five lines

A **loop** is: I have a theory → I act → the game answers → my theory gets better → I want to test it again. It keeps its value because the *player* changes.
An **arc** is content you use once: a cutscene, a badge, a level-up popup. Arcs are fine, but they do not bring anyone back.
Loops nest: a second (dodge), a round (beat them), a session (finish the thing), a day (what happened while I was away).
The weakest moment is always the same: **just after the round ends**. In 133 million chess games, players were 20% more likely to stop for an hour or more straight after setting a personal best. The moment of triumph is the exit door.
So the end of a round must answer the last question and ask the next one, in that order, on one screen.

## The end-of-round screen: three beats, about 6 seconds

1. **The truth.** One thing you could not have known during play, shown rather than told (where you broke, who stood next to you, how close it came). This is what improves the player's theory.
2. **The number.** One real number about this player, big, in the game's own unit. If it is a best, stamp it, then *immediately* show the next mark above it.
3. **The next thing.** One big button that starts a specific next round ("Rematch Rustjaw", "Sail back for your cargo"), never "Continue". It works within 5 seconds and the next round is different from the last.

Everything else (XP, coins, chest, shop) is small, underneath, and never blocks the button.

## Coming back

- Opening the game after time away shows **what happened while you were gone**, in the world first (something is visibly there), then one short line with a number. Once per visit. It never covers Play and closes by itself.
- If nothing happened, say nothing.

## Rules

- **Honest closeness.** Show "0.9 m away" or "4 points short" only when it is true. Never fake a near miss, never tilt a match in secret.
- **No guilt.** Never show a broken streak, a missed day or a reward that expired. Days count up ("7th voyage"), they never reset.
- **No chores.** No "play 5 matches" list as the reason to come back. If a badge has no next action, cut it.
- **Bots are bots.** If a bot did it, name the character ("Captain Vey"); never say or hint that a real player did. Lines like "3 players" count real players only.
- **Nothing for sale here.** No loop sells a retry, a skip or a second chance.
- **Show the odds** next to anything random that costs coins.
- **Rivals keep a score, not a career.** A rival may remember you, wear the marks you gave them and come back. Never make a *different* character stronger, promoted or changed because of what happened with the first one, and no ranked hierarchy that reshuffles.
- **First session stays clean.** No best, rival or return message until the player has finished one round.
- It must work alone with bots, with 2-4 players, and with nothing saved.

## Done means

1. The loop's rules live in `src/shared/Sim/<Name>.luau` with a Lune spec: first time, new best, not a best, returning after time away, nothing happened.
2. The server owns it and saves it in the profile, with a default for old saves.
3. The screen or object is in your game's own art, not a generic panel.
4. The Tester Panel (F2) has a button that shows it at once, plus "time away" for the return moment.
5. A shot of it: `6-extra.jpg` (or `4-moment.jpg` if it is the better picture).
6. One paragraph in NOTES.md: trigger, question, truth, number, next thing, exit.

## Sources

- Loops and arcs, Daniel Cook: https://lostgarden.com/2012/04/30/loops-and-arcs/
- Personal bests and quitting, Anderson and Green, PNAS 2018: https://pmc.ncbi.nlm.nih.gov/articles/PMC5828569
- Broken streaks put people off, Silverman and Barasch, Journal of Consumer Research 2023: https://doi.org/10.1093/jcr/ucac029
- Autonomy, competence and relatedness each predict future play, Ryan, Rigby and Przybylski 2006: https://link.springer.com/article/10.1007/s11031-006-9051-8
- Roblox on core loops: https://create.roblox.com/docs/production/game-design/core-loops
- Roblox on retention: https://create.roblox.com/docs/production/analytics/retention
- What Roblox's home page rewards (day 1, days 2-7, days 8-28): https://create.roblox.com/docs/videos/recommended-for-you-algorithm-q-a
- Odds disclosure: https://create.roblox.com/docs/production/monetization/paid-random-items
- The rival rule is a cautious reading of US patent 10,926,179: https://patents.google.com/patent/US10926179B2/en
