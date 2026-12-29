# Five-person demo playtest

Backlog 95. Five people who do not know the game play the three-barri browser
demo (Gràcia, the Gòtic, Barceloneta) while Santtu watches and says nothing.
The goal is to see where a first-time player laughs, gets stuck, ignores a
prompt, or stops caring.

## Before the session

- **Same starting point for everyone:** open the public demo page (or
  `/play/` directly) in a fresh private browser window so there is no existing
  save, sound on, on a computer with a keyboard (or a gamepad if they prefer).
- **Do not pre-explain the controls or the rules.** The only prompt is:
  > "This is an unfinished demo of a game I'm making. Play as much or as little
  > as you want for about 15-20 minutes. Think out loud if you feel like it.
  > I'm going to stay quiet and take notes so I can see what the game itself
  > teaches."
- **Record if they agree:** a screen recording (OBS / Windows Game Bar) plus
  a timestamped notepad is worth ten times memory.

## Rules for watching

1. **Say nothing while they play.** Do not tell them which key plants, how to
   whirl, what a button means, or that they missed a goal. Every silence is
   data.
2. **Only step in if the game hard-locks or crashes** (or they are visibly
   about to quit in frustration after 2+ minutes on the same hurdle — note the
   exact moment before giving the smallest nudge).
3. **Never defend a design choice.** If they say "I didn't notice the goals" or
   "why did the phone break?", write it down verbatim and say "good to know".

## What to watch for (tick and timestamp)

- **First 2 minutes (Title -> Walkies? -> First Walk):**
  - Do they understand the premise (dog, phone-glued human, physical leash)
    without being told?
  - Do they finish the First Walk lessons, and which lesson stalls them?
- **The leash:**
  - Do they discover planting (`Space`) and wrapping a pole on purpose?
  - Do they trigger a whirl/fling, and do they laugh when it happens?
  - Any moment the leash snags, glitches, or feels unfair?
- **Goals and pacing:**
  - Do they look at the Goals list (`L`) or the HUD goals?
  - Which goals feel fun vs chore-like (especially sniff / mark / dig /
    scatter)?
  - Do they understand why the phone cracked or broke?
- **Navigation and UI:**
  - Do they understand the metro map and how the next barri unlocks?
  - Do they get lost in a street or fight the camera?
  - Do they try a second barri (Gòtic or Barceloneta) or a boss?
- **Performance / browser:**
  - Load time, browser + GPU, any stutter or audio glitch.

## Five questions after (5 minutes max)

Ask these after they close the tab, before explaining anything:

1. "In one sentence, what is this game about?"
2. "What was the best moment?"
3. "When were you confused or annoyed?"
4. "Did the walks feel different from each other, or mostly the same?"
5. "If this were a finished game with ~25 Barcelona neighborhoods, would you
   want to keep playing — and why or why not?"

## Session log

Copy this block for each tester (keep testers anonymous: P1-P5).

```markdown
### P1 — YYYY-MM-DD (browser, keyboard/pad, minutes played)
- Reached: (e.g. First Walk -> El Barri -> Gòtic)
- Laughed at:
- Stuck / confused at (with timestamps):
- Glitches / missing checks:
- Answers (1-5):
```

## After all five

Group repeated findings: anything 2+ testers hit is a real problem, not a
quirk. Every bug becomes a `missing-check` issue + test first; every confusion
or flat spot goes onto the top of `docs/BACKLOG.md`.
