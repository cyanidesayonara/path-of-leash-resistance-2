## 2026-12-06 - Playtest kit

- Every pull request that touches the game gets a Windows build from CI and
  a comment with before and after shots of every drive.
- `python tools/play.py <pr>` downloads that build and walks the feel card:
  each item starts the game where it matters and shows the item on screen;
  pass, fail and notes go back on the pull request with a label.
- Feel card items say what to do and what to look for, one check each, with
  the controls on screen; checks outside the game no longer start it.
- `--regression` deals random items from merged pull requests to replay.
- Drive shots now settle the camera and fades first, so they match however
  fast frames were drawn.
- The arrow keys move the dog too, alongside WASD.
