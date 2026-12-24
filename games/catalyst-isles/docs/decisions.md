# Catalyst Isles: why it works this way

The labels (**Research**, **Guess** and so on) are explained in [docs/DECISIONS.md](../../../docs/DECISIONS.md). Older choices are in [NOTES.md](../NOTES.md).

## One Spark, from one court a day to a row of courts (2026-12-23)

| Choice | Why | Based on | Against it | Where it stands |
|---|---|---|---|---|
| No daily court any more. A run is a row of courts, one throw each, until you miss a goal | After three throws there was nothing left to do, and people come to Roblox to play for a while | **Owner**, 2026-12-23: a daily thing makes no sense on Roblox | A shared daily puzzle is easier to talk about the next day | Built |
| The goal is on the wall in one line, "Break 5", with one small urn drawn for each that has to break | You know what to do before you throw, and you see it fill up while the chain runs | **Owner** asked for one short line. The small urns are a **Guess** | None found | Built |
| A goal can always be reached | The game plays out all 24 throws before it shows a court | **Measured**: 40,000 courts from 2,000 rows, none impossible (`tests/spark.spec.luau`) | None | Built |
| Difficulty is the number of throws that reach the goal: all 24 in court 1, about 10 in court 3, 5 in court 8, 1 or 2 from court 17 | It is the honest measure of how hard a board is. The number on the wall alone says little | **Measured** with two simulated players: random throws reach court 3.6 on average, someone who counts the urns inside the ring and is off by one reaches 8.6 | They are models. No real person has been measured yet | Built |
| The first two courts have only three paints, close together | Any throw passes court 1, and at least 23 of 24 pass court 2, so the first thing that happens is a big chain | **Owner** asked for two courts that are nearly impossible to fail. How it is done is **Measured** | Court 3 is a clear step up: about half of all random throws fail there | Built |
| On a first visit one urn blinks with a full fire flask over it | It says "throw this here" without words | **Owner** asked for the blinking urn. The flask is a **Guess** | None found | Built |
| After a miss the best throw plays as a pale chain with pink lines, and stays while the card is up | You learn why you missed, and every court teaches something for the next run | **Research**: a loop is worth repeating when it teaches ([LOOPS.md](../../../docs/design/LOOPS.md) has the sources) | It takes about 2 seconds before "Again" shows | Built |
| The card says the court you reached, your best from the second run on, and "Again" | One truth, one number, one next step | **Owner** | The PNAS chess study in LOOPS.md says a new best is a moment people stop, and we do not show a next mark above it | Built |
| Everyone who starts gets the newest row. Only somebody who has already played that row opens a new one | Friends who start together get the same courts, and nobody gets the same row twice | **Owner** asked for both. This rule is our way to have both (**Guess**) | Friends drift apart as soon as one of them presses "Again" before the other is done | Built |
| After your own miss, the board shows a friend who is still playing | You have something to watch and cheer for while they go on | **Guess** | You can see good throws for a row you have not played yet, but never for your own | Built |
| 2 shards for each new court, never more than 24 in an hour | One Spark is for fun. A whole hour of it pays less than one lost duel (25) | **Measured** in `tests/economy.spec.luau`: 24 an hour, against 475 for an hour of lost duels and 2,089 for ordinary play | It may feel too small to notice | Built |
| The server hears about a new best only from court 10 | Good news should be rare | **Owner** | None found | Built |
| Old saves start without a best | The old number was urns broken in a day, not courts reached. Showing it would be wrong | **Owner** | Somebody loses an old record | Built |
| The two flasks are called Fire and Frost, not by the reaction they would make | "Superconduct" means nothing to a newcomer. The ring on the floor shows how far it reaches | **Guess** | You no longer learn the reaction names here, only in fights and the codex | Built |
| On a phone the first tap picks an urn, the second tap on it throws fire | A newcomer taps the blinking urn, and something has to happen | **Guess** | A double tap by accident costs a run | Built |

### Dropped

- The three tries, practice, yesterday's court on the wall, "Half a tile short" and the row of 24 bars. They all explained one single court. Now the next court is the point.
- One shared board that everyone throws at in turn. A stranger's bad throw would end your run (**Guess**, not tried).
