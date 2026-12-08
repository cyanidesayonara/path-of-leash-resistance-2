## 2026-12-08 - The whirl ends untangled

- Fixed: a whirl ended with the human tangled in the leash against the
  post (PR 13 playtest). In the whirl and the fling the human keeps the
  leash hand towards the post, so the leash never wraps the body. The
  fling leaves 35 degrees outward of the orbit and clears the post. In
  the cooldown a human with the leash round them turns out of it.
- Changed: a leash lying on the pavement slides under a person's shoes
  (the bottom 0.25 m of the body lets it through), so slack cannot ring
  the human's feet. The dog's body still pushes it at any height.
- Added: a scenario test for a whirl either way round a lamppost, pulled
  out or east, that ends with the human clear of the post and the leash,
  and a unit test for the feet.
