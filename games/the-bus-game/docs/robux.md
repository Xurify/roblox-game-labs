# Robux: the plan

Asked for by the owner on 2026-12-25: "We don't have to implement Robux now, but I think we should create a plan for the integration at least", and learn from Animal Hospital. Also: "I'm sure this can tie into there in some way" (the endless trips). **Nothing here is built, and it waits until after the first test.**

## Decided by the owner
- The rule "nobody can pay to get up again" is gone. It was our own rule, and the game we learn most from does sell this.
- Four ideas go on the list for after the first test: coats and caps; bus looks; a private yard for friends; a supporter pass.

## What Animal Hospital sells
Read from Roblox's public list of its one-time purchases on 2026-12-25 ([list](https://apis.roblox.com/developer-products/v2/universes/10148749921/developerproducts?limit=100)). The list has no descriptions and also holds old holiday offers, so it shows prices, not what is on sale today. That day the game had about 16,800 players at once and 2.6 billion visits. **What it earns, and which of these people buy, is not public.**

| When it is offered | What, in Robux |
|---|---|
| Somebody is down | Revive 45, second time 70, a friend 49, everybody 130 |
| In trouble, small | Find the fake 9, coffee now 25, chocolate 39, one more taser 29, gun 99 |
| For fun | Scare everybody 59, two emote packs 99 each |
| Looks | Rent a skin until you leave 7, skin packs 440 to 895 |
| Coins | 99, 380, 890, 1,590 |
| Jobs | Head Nurse 190, Secret Agent 890, levels 59 to 199 |
| Shop | New goods in the shop 19 |

What we can learn from it (our reading, not proven):
1. **Small prices at the moment they matter.** Most are below 100.
2. **Paying for others is an offer of its own.** Somebody who revives the whole crew is a hero for a moment.
3. **The second time costs more,** so nobody buys their way through a whole run by habit.
4. **Trying is cheaper than owning:** a skin for this evening for 7.
5. It also sells power (guns, jobs, levels). We leave that out.

## Our plan
Prices are first guesses near theirs. None is tested.

### 1. Getting back up (first, because the owner asked for it)
Today: somebody without courage curls up. A friend gets them up, and if nobody comes, a happy kid does. That stays free, always.

| Offer | Robux | When |
|---|---|---|
| Up again | 39 | You are curled up. You get up at once |
| Help a friend up | 39 | A friend is curled up and you are too far away |
| Everybody up | 99 | Two or more are curled up |

### 2. Endless trips
| Offer | Robux | When |
|---|---|---|
| **Keep going** | 99 for the whole crew, second time 149, no third | The storm has caught the bus. The trip goes on from the last stop with a small lead. Without it, "Again" stays free and begins at the first trip of the stage, at most four trips back |

This is where Robux and endless trips fit best: on trip 38 a crew has something it wants to keep. Any one player can pay, everybody on the bus gets it and sees who it was.

**The record stays honest.** Best trip counts trips without "Keep going". A run with it still counts for coins, stories and the painted number on the bus. Otherwise the longest trip only shows who paid most.

### 3. Looks (safe, and seen by everybody)
| Offer | Robux | |
|---|---|---|
| A coat or cap for this evening | 9 | to try it |
| A coat or cap for good | 79 to 149 | |
| Bus look: paint, horn, dashboard toys | 149 to 299 | the whole crew sees it; the player's bus wears it whenever they drive |
| Supporter pass | 399 once | one coat, one paint, a name plate at the wheel |
| Private yard | Roblox's own private servers, free or cheap | friends who play together stay together |

Some looks can only be earned: one every ten trips. If everything nice can be bought, reaching trip 40 is worth less.

### Not sold
- Checking cards for you (their "find the fake" for 9). Finding fakes is the game itself.
- More time, better tools, weaker fakes, upgrades for coins.
- Coins, at least at first. Coins buy upgrades, so they would be power by a side door.
- Random boxes, daily offers, fake countdowns.

## Fair to kids
- One offer at a time, small, at the side. It never covers the friend who is coming to help and never stops the game.
- Nothing about money during the first three trips.
- The price is on the button. No sad kids, no "only 10 seconds left".
- "Keep going" is asked once, beside "Again", and both buttons are the same size.
- Shown again only when it happens again, never twice in one trip.

## How it would be built
- Things that are used up are [developer products](https://create.roblox.com/docs/production/monetization/developer-products), things for good are passes. The server gives them out in `ProcessReceipt`, once for each receipt, also when somebody leaves at that moment.
- In Studio every purchase is pretended, with a tester button for each: bought, refused, left while paying.
- If the bus has gone on or the friend is up before the payment is through, the player keeps the purchase for next time.
- Roblox also pays for play itself: [5 Robux a day](https://create.roblox.com/docs/creator-rewards) for an active spender who plays 10 minutes and opens us among their first three games that day. So a game people come back to earns without a single offer.

## Order
1. First test without any of it. Is the game fun?
2. Looks and the private yard.
3. "Up again" and "Keep going", for some of the players only. Compare: runs for each visit, who comes back the next day, how many leave at the offer. If the free way is used less or more people leave, it goes.

Making products and publishing need the owner's yes.
