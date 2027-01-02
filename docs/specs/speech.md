# What is said in the street

Santtu, 2027-01-01: "should we give the characters speech bubbles of some kind? Now the
speech text is just floating in the air."

A word in the street is a `Speech` (`view/speech.gd`): a place just over whoever says it, a
text and one of four kinds. It draws nothing. `SpeechBubbles` (`ui/speech_bubbles.gd`) draws
them all on the screen, and `SessionSpeech` (`app/session_speech.gd`) tells it each frame
what there is, as the camera sees it.

| Kind | Looks | For | Heard from |
|---|---|---|---|
| SAY | round, with a tail to whoever speaks | sellers, neighbors, your human out loud | 16 m |
| SHOUT | jagged | "Hey! No!", "Ei!", the whistle, PINYA! | 34 m |
| THINK | a cloud with two puffs | your human and the phone: "Typing..." | 40 m |
| SOUND | a burst in saffron | AWOOGA!, FSSSSH!, GRRRNK! | 40 m |

- **Yours first.** Your own human's is always shown, at the edge of the screen if they are
  off it. After that, whoever is nearest. Four at most.
- **Nothing on top of anything.** A bubble goes over its speaker, or to a side, or higher or
  lower, wherever it covers neither another one nor a panel of the HUD (the group
  `HudSpots.PANELS`, which whatever sits in a HUD spot joins). With no room it waits.
- **A tint means something**: trouble ahead is saffron, a good dog or a catch is
  turquoise, a broken phone is red.
- It opens in 0.16 s and follows its speaker softly. Letters are 15 px far off and 21 near.
- In a split screen each half has its own, on its own side of the cut.
- Hidden in menus, in photo mode and zoomed out (V).
- Your human's lines are in the player's language (`docs/specs/languages.md`); what the
  street calls out is in the street's own.
- No dashes in what people say: a comma does it.

In films `FilmBubble` (`docs/specs/cutscenes.md`) does the same, a little slower.

Tests: `tests/unit/test_speech.gd`.
