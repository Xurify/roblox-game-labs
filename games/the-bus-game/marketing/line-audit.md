# Line audit for new copy

Source: `git -C E:/t3-worktrees/roblox-game-labs/view-b diff origin/test/bus-all-together HEAD -- games/the-bus-game/docs/copy.md`.
Audited 112 new or rewritten lines (122 added table rows total; 10 had unchanged text). Listed below are the 23 lines that should change.

| id | present line | new line | why |
|---|---|---|---|
| act_caller_yes | Okay | Do it | Prompts use plain action verbs, not generic `Okay`. |
| urg_prints | Wipe the wet prints | Mop wet prints | Over 3-word urgent cap; matches the mop action (`act_mop`, `dng_ftp_log`). |
| urg_blink | Steer to the blinking light | Follow blinking light | Over 3-word urgent cap (5 words). |
| urg_strap | Something's loose on the roof | Loose on roof | Over 3-word urgent cap (5 words). |
| roof_kid_3 | That's my stuff dancing up there. | That's my stuff bouncing up there. | Cuts personification (`dancing`); `bouncing` is plain and literal. |
| roof_ok_1 | Stay. Good luggage. | Stay put this time. | Cuts personified object; kids say `bag` or plain speech, not `luggage`. |
| roof_fell_1 | Something just waved at us from the road. | Hey, something flew off our roof! | Cuts personified object (`waved at us`); states what happened clearly. |
| roof_back_3 | Somebody found your luggage. It wants an apology. | Somebody found a bag from your roof. | Cuts personified object (`wants an apology`) and clever two-sentence gag. |
| roof_back_1 | This fell on our step. It isn't talking to you. | This fell on our step. Yours? | Over 8-word bubble cap (10 words) and personifies the fallen item. |
| roof_back_2 | Is this yours? It's wet, and a bit hurt. | Is this yours? It's soaked through. | Over 8-word bubble cap (9 words) and personifies the item (`a bit hurt`). |
| boss_false_1 | Hello, I am the boss checking your boat wheels. | I am the boss checking your boat wheels. | Over 8-word bubble cap (9 words); keeps uncontracted false-boss tell. |
| boss_false_4 | I am the real boss, look at my clipboard. | I am the boss. Look at my clipboard. | Over 8-word bubble cap (9 words); keeps uncontracted false-boss tell. |
| boss_false_5 | No need to open that box in the back. | No need to open that back box. | Over 8-word bubble cap (9 words); keeps uncontracted false-boss tell. |
| bear_kid_3 | That car is very big. | That car's really big. | Real kids contract (`car's`); uncontracted speech belongs to fakes. |
| dng_eye_k2 | It's looking in here! Shut the curtain! | It's looking in here! Shut the curtains! | Plural `curtains` matches `urg_curtains`, `dng_eye_log`, and `open them` in `dng_eye_e1`. |
| st1_02 | I am sitting very still like a normal kid. | I am sitting still like a normal kid. | Over 8-word bubble cap (9 words); keeps uncontracted Benno tell. |
| st1_07 | I am just three normal lunchboxes getting on the bus. | I am three normal lunchboxes getting on. | Over 8-word bubble cap (10 words); keeps uncontracted Benno tell. |
| st1_08 | Don't open this lunchbox, it's only apples. | Do not open me. Only apples inside. | Benno in disguise must never contract (`Don't`, `it's` break his tell). |
| st1_12 | Fine, I'll add one more driver to my list. | Fine, I'll add one driver to my list. | Over 8-word bubble cap (9 words); keeps Arthur Cole's contraction. |
| st1_13 | Thank you for hiding me. I will help now. | Thanks for hiding me. I will help. | Over 8-word bubble cap (9 words); keeps uncontracted Benno tell. |
| st1_14 | You're not on my list, so come with me. | You're not on my list. Come with me. | Over 8-word bubble cap (9 words); crisper strict-boss rhythm. |
| st1_18 | Good job at that stop, everyone is on board. | Good job. Everyone is on board. | Over 8-word bubble cap (9 words); keeps uncontracted Benno tell. |
| hnd_badge_100 | A hundred. The storm looks like that, hon. | A hundred. The storm looks like that. | Marge's voice rule bans pet names (`hon`). |
