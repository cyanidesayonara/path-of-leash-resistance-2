# The game on its site

Santtu, 2026-12-25: "let's try to put out the first version on the site and
test it extensively. I can do the user testing." The game is played at
`/play/` on the project's page, and tested there.

## Putting it up

- `.github/workflows/pages.yml` builds the `Web (demo)` preset (`docs/specs/demo.md`) from `main` into
  `site/play/` and puts the whole site up. Nothing built is committed.
- It runs when something under `site/` changes on `main`. A new version goes
  up by changing `site/play.version`, a line of text the build's label opens
  with, so an ordinary merge publishes nothing. An edit to the page itself
  also puts up the game as `main` has it that day.
- Once this repository goes private (`docs/PROCESS.md`, When it is private),
  `pages.yml` skips itself and `python tools/public_site.py <dest> --url <url>`
  stages `site/` and `Web (demo)` into the small public site repository.
- When a new version goes up is Santtu's to say (decision 49).

## The address (`app/web_page.gd`)

What the command line takes on the desktop, a link takes here:

- `?mission=<name>`: a walk in `data/missions/`, by its file's name.
- `?playtest=<name>`: a card in `data/playtests/`, below.
- `?players=2`, `?lang=ca`, `?unlock=1`, `?light=golden`, `?leash=chain`,
  `?overlay=1`; joined with `&`.

Anyone can write an address, so only these keys count, a name has to be a file
the game came with, and any other value has to be one of those listed. An
address never names a path, a save or a drive.

## Testing it (`data/playtests/`)

`fourth`, `third` and `second` (what is new in each), `first` (a new player's start), `barris` (one item a barri) and `extras`
(bosses, two players, leashes). A card is played by the playtest inside the
game (`docs/specs/playtest.md`), with three differences in a browser:

- What was played on an earlier visit is kept by the browser and taken back,
  if the card's title and number of items are the same.
- There is no program to end: Q on the list downloads one zip with the
  verdicts, the notes, the replays and the flagged moments, and the list
  stays. The game sends nothing anywhere by itself.
- `verdicts.json` says what it was played on: the graphics card, the window
  and the browser, so that a frame rate means something.

## Checks

`tests/unit/test_web_page.gd`: what an address may and may not ask for, every
card is whole and its walks exist, the zip, and taking results back.
