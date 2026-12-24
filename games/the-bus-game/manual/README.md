# The Bus Game manual

Open `index.html` with a double-click. It needs no internet.

## Change the words

Every line is in `copy.json`. Each one has a `draft`, a `purpose` (where it stands and what it must say) and `max_words`.
Write the final line in a new field called `text`; it wins over the draft. `{lead}` and other names in curly brackets are numbers from `facts.json`: keep them.
Always say "fake". Then run:

    python build.py

It writes `index.html` again and says which lines are too long, unknown or not on the page, and how many still wait for the writer.

## Change the numbers

`python facts.py` looks up every number in the code of the game and says which ones have changed. `python facts.py --write` writes them to `facts.json`. Then run `python build.py`.

## Change the look

`page/page.html` is the page, `style.css` its look. Do not edit `index.html`, the build writes it.

## Take new pictures

All pictures come from the real game, in a hidden Studio (see `lab/`). From `games/the-bus-game`:

    python manual/camera/shoot.py ../../lab/out/sh-A crew,kids 240 2560x1440
    python manual/camera/cut.py ../../lab/out/sh-A ../../lab/out/cutA
    python manual/camera/pick.py

`camera/Manual/Demo.luau` and `Scenes.luau` say who stands where. Every figure is taken before a white and a black wall, so `cut.py` can take the wall away.
`pick.py` says which picture goes where on the page.

The fonts are Denk One and Nunito, both under the SIL Open Font License.
