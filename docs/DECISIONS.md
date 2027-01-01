# Decisions

Settled. Newest last. Each entry gives the date, who decided, and why. To
change one, add a new entry that supersedes it; never edit an old one.

1. **Engine: Godot 4.7, typed GDScript, no C#.** Santtu, 2026-12-01. Windows
   and the Store come first, the 3D is heavier than the web walk carries, and
   PoLR 1's sim, tools, tests and release pipeline carry over. The walk's
   lessons and layout data carry over; its TypeScript is rewritten.
2. **Co-op belongs to PoLR 2.** Santtu (memory: coop-is-polr-2). So N pairs
   from day one.
3. **The game is 3D.** Santtu, 2026-12-06.
4. **World structure: barris.** Santtu, 2026-12-06. Each neighbourhood is a
   compact, seamless, free-walking area of a few blocks (about 250 x 250 m at
   game scale) with authored missions through it and a free walk in the same
   streets; barris link by metro and train. It keeps every mission focused,
   lets one barri reach full quality before the next, and leaves a stitched,
   seamless city open for later. Supersedes the corridor idea in PoLR 1's
   `docs/polr2.md`.
5. **First barri: Gràcia.** Santtu, 2026-12-06. The vertical slice (M3) is
   Gràcia: tight streets, small plazas, terraces and dense street furniture
   give the rope the most to wind round. It is built to full quality before
   any other barri starts.
6. **Tone: a mix.** Santtu, 2026-12-06. Set pieces are mostly everyday
   events grown big (a delivery rush, storm runoff, Gràcia's Festa Major with
   its decorated streets, correfoc and castells), with PoLR 1's cartoon statue
   bosses kept for rare, bigger moments.
7. **Look: toy-town diorama, with PoLR 1's Trencadis palette as the accent.**
   Santtu, 2026-12-06. Chunky, rounded shapes in soft, warm light (global
   illumination or baked, ambient occlusion, bloom) and stylized PBR
   materials: a clearly more polished 3D look than PoLR 1's vectors, not flat
   or unlit. Saffron, turquoise and magenta on navy stay for the rope, the UI
   and the signage, so the series reads as one. A tilt-shift lens is part of
   the look, to be proven in M2 (`docs/specs/tilt-shift.md`). Options page:
   https://claude.ai/artifact/J4Y4P1ySyh1uKkKJhL2k9D
8. **Co-op: local couch co-op only; no online netcode.** Santtu, 2026-12-06.
   Couch co-op for two pairs (more if it plays well) is enough for this game.
   On Steam, Remote Play Together streams couch co-op to a friend online on
   Valve's servers at no cost to us, so local co-op must work fully on
   controllers, with no shared keyboard assumptions. Real online play
   (rollback or lockstep over Steam networking) is left for an update or PoLR
   3. The deterministic, replayable sim (ARCHITECTURE.md rule 2) keeps that
   door open at no extra cost.
9. **Gràcia slice: the five-plaza loop.** Santtu, 2026-12-06. Pl. de la Vila,
   del Sol, del Diamant, de la Virreina and de la Revolució, joined by the
   narrow streets between (roughly lat 41.3995-41.4055, lon 2.1545-2.1605,
   about 665 x 415 m real, squeezed to a barri of about 250 x 400 m with
   streets kept at real width). Missions can make a circuit of plazas.
10. **A distinct, polished look is a goal, not a nice-to-have.** Santtu,
   2026-12-06. Players seeing footage should say "wow"; it must never read
   as generic AI-made filler. Ambition over shovelware even if shovelware
   sells. Art direction gets its own bible (`docs/ART_DIRECTION.md`), a
   golden-scene quality bar, and no AI-generated art players see.
11. **The camera is a first-class system.** Santtu, 2026-12-06. It must keep
   everything readable and make circling poles easy. It gets its own spec
   (`docs/specs/camera.md`), automated metrics and scenario tests, and is
   checked before any other movement change.
12. **The barris form a network from Sitges to Badalona.** Santtu,
   2026-12-06. Barris link by realistic means (metro, Rodalies, FGC, tram,
   bus, funiculars, cable cars, boats) and, where adjacent, on foot, so the
   whole feels like an open world while each area stays focused on
   missions. Extends decision 4. The network map is `docs/WORLD_MAP.md`.
13. **AI-generated art is judged by the result, not banned.** Santtu,
   2026-12-06. Supersedes "no AI-generated art players see" in decision 10;
   the polish goal stands. Whatever looks best wins, provided it passes the
   slop list, is re-authored into our style, is licensed for us and is
   recorded in `docs/ASSETS.md` (ART_DIRECTION.md). The characters start
   from hand-drawn designs by Santtu's partner, a painter.
14. **Test hardware: Santtu's laptop, both GPUs.** Santtu, 2026-12-06. There
   is no Steam Deck. The high target is the laptop's discrete GPU (RTX 3500
   Ada laptop, i7-14700HX, 32 GB). The low-end proxy is the same laptop's
   integrated Intel UHD Graphics at 1280 x 800, which is weaker than a Steam
   Deck: what holds there holds on a Deck. Budgets: 60 fps on the discrete
   GPU at 1440p High; 30 fps steady on the integrated GPU at 800p Low.
   Android phones and tablets are not targets.
15. **Steam later, when the game earns it.** Santtu, 2026-12-06. The Steam
   Direct fee (US$100 per game, recouped after US$1,000 of revenue [verify
   the current terms]) is paid once the vertical slice is something Santtu
   is proud of. Until then: private builds, itch.io restricted pages for
   friends if needed. The Steam page should go up 6-12 months before launch
   to gather wishlists, and a free demo is the main lever.
16. **A devlog from the start, and a stricter process.** Santtu, 2026-12-06.
   A development blog on the portfolio site from day one (drafts until
   approved). The PoLR 1 review's process lessons become `docs/PROCESS.md`:
   outside playtests as milestone gates, production paced by Santtu's play
   time, content capped up front with a kill rule, readability clips,
   golden-moment replays, adversarial review, no save wipes, weekly hygiene,
   and every process number in one file.
17. **Process rules are guides; content in quantity is a goal.** Santtu,
   2026-12-06. Amends decision 16. Development never stops waiting for a
   gate or limit; a skipped step becomes a backlog note. The WIP limit is
   about 8. Santtu is the main human tester, so outside playtests are
   optional. Many barris and missions are wanted ("more is more"); the
   answer to PoLR 1's sameness is levels built as data from shared, tested
   parts against one difficulty curve, not fewer levels. Numbers live in
   `docs/PROCESS.md`.
18. **Everything that worked in PoLR 1 comes over, then 3D adds more.**
   Santtu, 2026-12-06. Bosses, chases, set pieces, dogs, goals, gags and
   systems from PoLR 1 are all fair game to port: take what worked, rebuild
   it for 3D, and add new ideas that only work in 3D (height, stairs and
   ramps, real knock-over physics, the camera, co-op). The port audit
   (`docs/research/2026-12-06-port-audit.md`) covers mechanics; a content
   catalogue (backlog 3f) covers the rest.
19. **Calls on the PoLR 1 catalogue.** Santtu, 2026-12-06. Progress opens
   through the story and barris (stars are a score, not a gate); per-dog
   training stats are cut; "bolt" chases (your human drags you) are a chase
   type; dog business keeps separate buttons, with a prompt at spots where an
   action fits; missions have about 5-8 goals, not fixed, with main missions
   and side quests as separate tracks; walks outside the network become day
   trips by train. Details in `docs/research/2026-12-06-polr1-content-catalogue.md`.
20. **Playtest builds are Windows, one command; no browser build.** Santtu,
   2026-12-06. Every pull request that touches the game gets a Windows build
   from CI, played with `python tools/play.py <pr>`, and a proof comment
   with before and after shots of every drive. A browser build was
   considered and dropped: Godot 4.7 cannot run Forward+ in a browser (no
   WebGPU), so a web build would use the Compatibility renderer, look and
   perform differently, and tax every visual feature with a fallback. This
   keeps VISION's "no web build" and the Forward+ choice in ARCHITECTURE.md.
   Playtests are recorded per item and labelled (`docs/PROCESS.md`).
21. **Steam waits for money and players found elsewhere.** Santtu,
   2026-12-06. Amends decision 15: the Steam Direct fee is paid only once
   PoLR 2 has earned some money and found a player base somewhere else, not
   when the slice is ready. Where else is open (VISION.md, questions):
   PoLR 2 itself has no browser build (decision 20), so CrazyGames carries
   PoLR 1 as the free funnel; candidates for PoLR 2 are itch.io and the
   Microsoft Store (decision 1 already puts Windows and the Store first),
   and a Roblox spin-off is an idea (IDEAS.md). Remote Play Together
   (decision 8) waits with Steam; couch co-op does not.
22. **Testing comes first now.** Santtu, 2026-12-07. A solid base before
   the project takes off: a playtest that starts in one click and runs
   through the feel card without fuss, and rugged automated tests behind
   it. The testing foundation (BACKLOG.md, T1-T9) goes ahead of the rest of
   M2. Decision 20 stands: the one click is a `polr2://` link on Santtu's
   laptop that plays the Windows build, not a browser build.
23. **The diorama look is for zooming out; play stays sharp.** Santtu,
   2026-12-10, after the look test (backlog 20, PR 29). Amends decision 7:
   the tilt-shifted diorama look is for cutscenes and zoomed-out views of
   the barri; gameplay has the normal, sharper third-person look. Zooming
   out from play gives the "wow" diorama look once the levels are designed
   and dressed, a bit like GTA V's character switch but not as zoomed out.
   Which gameplay camera (stationary cameras, or a traditional third-person
   view like the follow camera) is open: VISION.md, Questions for Santtu.
24. **The Roblox version is a separate project, after M2.** Santtu,
   2026-12-11. Amends decision 21's "a Roblox spin-off is an idea": it is
   its own game and project (Luau, Roblox Studio), not part of PoLR 2 and
   not a PoLR 2 milestone. Its build work starts only after PoLR 2's M2
   check (the toy is fun, PROCESS.md, Milestone checks) passes: if the rope
   is not fun here, a laggier networked copy will not be. Account admin
   (age check, ID, 2FA, a title search) may happen before. It may read this
   repo, so it builds from the 3D specs and sim rather than PoLR 1's 2D
   leash; nothing flows the other way except design notes. It uses no
   special or commissioned art, so none of the character designs from
   decision 13. Its play sessions come out of the same play time as
   PoLR 2's (PROCESS.md, The numbers).
25. **Day light for play; golden hour stays on K.** Santtu, 2026-12-12,
   after the golden-scene preview's playtest (backlog 22, PR 37): of the
   two lights on the grey-box plaza he prefers the plain day light, so it
   stays the default; the golden-hour light stays switchable (K,
   `--light=golden`) for a later look, a time of day or a cutscene.
26. **The gameplay camera is B, with A built to compare.** Santtu,
   2026-12-12, answering VISION.md question 8: play uses the GTA-style
   follow camera (`docs/specs/camera.md`), and the surveillance cameras
   (option A) are built as one more camera mode on C and
   `--camera=surveillance`, so the two are compared by playing. A becomes
   more than a mode only if playing says so.
27. **The look comes before more barris.** Santtu, 2026-12-14, after
   seeing seven barris built in two days that all looked alike: the same
   pavement, trees and facades everywhere, and landmarks made of stacked
   primitives that read as cheesy. No new barri starts until two barris
   look authentic and distinct, grimy and lived in, each with its own vibe:
   Vila de Gracia (Placa del Sol) and the Barri Gotic (Placa Reial) are the
   pair. Each barri's look is data (`docs/specs/barri-style.md`), never
   per-barri code. The other five barris are brought up to the bar after
   the pair passes, and landmarks are not built from primitives on the
   playfield again.
28. **Play by risk, not every pull request.** Santtu, 2026-12-14, after
   the count in `docs/research/2026-12-14-automated-testing.md` (62 of 77
   played pull requests found nothing; most findings were of kinds a check
   can catch). Amends decision 20: every pull request that touches the game
   still gets a Windows build and a proof, but only feel and choice changes
   are played one by one. Look changes merge on green checks and the proof
   sheet and are played together in a weekly look round; tools, tests and
   docs are not played. The machine plays each card first: an Expect line
   a number can say is a check, and the card keeps feel, fun and choices
   (`docs/PROCESS.md`, Playtesting by risk).
29. **The game is played like a skateboarding game of old, a barri at a
   time.** Santtu, 2026-12-15. A barri is a level you learn by heart, as in
   the Tony Hawk games of the early 2000s: a compact open area to roam,
   with goals to meet, things to find and tricks to do, and meeting its
   core goals opens the next. Inside decision 4's barris that is: a mission
   is a timed run, its clock the human's errand; the free walk is the free
   roam; the Llista is the goal list, hidden finds included (a ball on a
   roof, a shortcut through a market); the leash's verbs (wraps, whirls,
   flings, a scattered flock, and new ones item 53's spec defines) chain
   into scored combos; clearing a barri's core stamps the transit card
   and opens its next line (`docs/WORLD_MAP.md`), and stars stay a score,
   not a gate (decision 19). Each barri also holds its chases, bosses and
   minigames (decision 18). The menus and the flow between them (title,
   the metro map, a walk, its results, an unlock) are built as one loop.
   Ideas put to Santtu the same day and not taken for now: the human's day
   as the campaign, rival dogs and walkers as bosses, a barri that
   remembers what you did. New ideas are welcome later (`docs/IDEAS.md`).
30. **Cutscenes are in-engine 3D, and Millie is PoLR 1's Millie.** Santtu,
   2026-12-15. Cutscenes are played in the game's own 3D, with the
   animated characters, the diorama lens (decision 23) and real camera
   moves, not flat films. The dog is Millie, and anyone who played PoLR 1
   must see it is her: a black mutt with high-set ears folded over at the
   tips, a wiry beard and brows, silver grizzle on the crown, a white
   blaze, dark feet with white toes and her red collar with its yellow tag
   (`docs/specs/character-brief.md`). The leash keeps the player's colour
   (`docs/ART_DIRECTION.md`, pillar 2). Her look is nailed down before other
   dogs.
31. **The landmarks are hero assets.** Santtu, 2026-12-15. Barcelona's
   sights (the Sagrada Família, Torre Glòries, Montjuïc, Tibidabo, Park
   Güell and the rest) get the biggest modelling effort in the game:
   detailed, imposing and polished enough to stand under in their own
   barri. Each is built once as a hero model, and the skyline backdrops
   seen from other barris are drawn from it. Builds on decision 27: a
   landmark is modelled to its real shape, never stacked from primitives.
32. **The music: Santtu's recordings, licensed tracks, and street music in
   the world.** Santtu, 2026-12-16. A rolling soundtrack of short, catchy,
   guitar and bass driven songs in the turn-of-the-century skate
   soundtrack spirit (punk, funk, ska, pop punk, alternative), layered so
   it rises with the tension. Santtu records what he plays, from original
   pieces written for the game with AI help (`docs/music/recording-pack.md`;
   under decision 13, recorded in `docs/ASSETS.md` and in Steam's AI
   disclosure); licensed tracks fill the rest. A track is used only on a
   licence that allows commercial use in a game we sell: CC0, CC-BY or a
   paid licence that names games, never non-commercial, no-derivatives,
   share-alike or "free for videos" licences. For music, CC-BY is the one
   exception to ART_DIRECTION's rule against attribution-only free tiers:
   the credits name the artist, the licence with its link and what we
   changed. Nothing in the game, Santtu's own recordings included, is ever
   registered with a content-ID system that would flag streamers. Each
   track's source, licence and changes go in `docs/ASSETS.md`. Street
   music is placed in the barri as spatial sources (a busker, skaters with
   a speaker, dancers filming to a phone, a festival band), and the
   soundtrack ducks under it nearby.
33. **One identity across the series.** Santtu, 2026-12-16. PoLR 1, this
    game and the Roblox spinoff Leash Party share one identity: the logo,
    Millie with her red collar and yellow tag (as decision 30), your human
    and PoLR 1's default look for them, the Trencadis palette, the fonts and
    the voice. How it is rendered stays this game's own
    (`docs/ART_DIRECTION.md`). It is written down in `SERIES.md` in
    `polr-series`, and a change goes there first.

34. **No sight is modeled before a legal opinion.** Santtu, 2026-12-16.
   Before any of Barcelona's sights is modeled as a hero model (decision
   31), a Spanish intellectual property lawyer gives a definitive written
   opinion on showing them in a game we sell: as faithful models, as
   stylized ones, and as altered or satirical versions, and on the names.
   The questions are in `docs/research/2026-12-16-hero-models.md`. What
   the opinion allows decides how the sights are built; until then item
   49's backdrops stay.
35. **Barcelona as real as we can make it.** Santtu, 2026-12-16. The game
   strives for the real city, not a generic Mediterranean one: its streets,
   plazas, facades and sights as close to the real thing as the miniature
   look allows, and parody only for businesses. Where a legal issue
   arises, that one thing is dialed back a little (stylized, altered or
   renamed), not the whole city. Decision 34 still holds for the sights.
36. **A stamp takes the barri's first walk and its Llista core.** Santtu,
   2026-12-21. Past Gràcia, a barri is stamped, and its lines open, when
   its core walks are finished and every core item on its Llista is met,
   in any of its walks or the free walk. Gràcia, the tutorial barri,
   stamps on its first walk alone (`"llista_core": false` in
   `data/network.json`), so the tutorial opens the map. A stamp lands at
   the end of a walk, on the results card with the validator film, never
   mid-walk; one earned in the free walk lands when the map opens. The
   save keeps the stamps shown (version 5). The bots showed why it needs
   saying: no core walk meets its barri's core alone.
37. **Second walks are harder: the phone takes two cracks.** Santtu,
   2026-12-21. A barri's second walk (backlog 59) breaks the phone at two
   cracks, not three, so it reads as the harder variant. The bots play
   each to three stars at two cracks. Third walks (backlog 61) take two
   cracks too, by the same reading.
38. **First players on itch.io and CrazyGames, as with PoLR 1.** Santtu,
   2026-12-21 (VISION.md question 7). The game reaches its first players
   where PoLR 1 did, on itch.io and CrazyGames, before a full Steam
   release. CrazyGames plays in the browser, so this asks for a web build;
   what that costs the look and the budgets is backlog 60.
39. **Nine dogs, the same nine as Leash Party.** Santtu, 2026-12-22.
   PoLR 1's seven all return (Millie, Pipa, Mochi, Bruna, Tito, Perla and
   Duna), with Pep the corgi and Lola the bichon, and that is the cast for
   now. PoLR 2 keeps in step with PoLR 1 and the Roblox spinoff: the same
   dogs, names, breeds and coats, by `docs/SERIES.md`. Dogs are met through
   the story and the barris, not bought with stars (his call in
   `docs/research/2026-12-06-polr1-content-catalogue.md`, section 6).
40. **The bosses come back, with new ones among them.** Santtu, 2026-12-22.
   At least some of PoLR 1's statue bosses return, and new ones are added.
   Who, where and in what order is proposed in `docs/specs/bosses.md`.
   Decision 34 still holds: a boss that is a Barcelona statue is not
   modeled before the lawyer's opinion, so the first one is new.
41. **Feel plays come as a package.** Santtu, 2026-12-22: "I'd rather test
   later when we have a somewhat finished package of features". Feel and
   choice changes may queue past the WIP limit until he asks for the
   package. Each still brings its feel card, its checks and a bot that has
   played it. Until he has played one it stays grey box, or off the map.
42. **The bosses get their final bodies and their places on the map.**
   Santtu, 2026-12-22: "keep going with the bosses' final models and map
   places". La Gavina and El Gegant are past decision 41's grey box and off
   the map, ahead of their feel play, which they still need: a part he does
   not find fun is still cut.
43. **New barris start again, with Tibidabo first, copying PoLR 1.** Santtu,
   2026-12-24: "start on Tibidabo", and "we should start just mostly copy
   ideas from PoLR 1". This lifts decision 27's freeze on new barris
   (backlog 51 goes on beside them). After it he wants Badalona, Santa
   Coloma, perhaps the Three Chimneys in Sant Adria, and a lot more from
   PoLR 1: Sitges, Tarragona and the rest. The game stays one version on
   every store: an area is some tens of kilobytes, so the web's download
   has room for them.
44. **Mochi stays on Tibidabo, and Badalona is the ninth barri.** Santtu,
   2026-12-24: "yes, keep Mochi on Tibidabo and start on Badalona".
45. **Santa Coloma is the tenth barri.** Santtu, 2026-12-24: "start on Santa
   Coloma next".
46. **New barris pause; the ones there are get their own buildings.**
   Santtu, 2026-12-24: "Yeah pause new barris and polish the existing ones."
   The ten that are built stay, and each is made to look like nowhere else
   (backlog 74), Santa Coloma first. This pauses decision 43's list: the
   Three Chimneys, Sitges, Tarragona and the rest wait.
47. **Nine dogs stay nine, and are spread over the game.** Santtu,
   2026-12-24: "I think we can stick with 9 dogs for now. It could be like
   every 3rd level that unlocks a new one". So a barri without a dog to meet
   is not a gap to fill, and with some 25 levels one comes every third or so.
   Which of the eight move, and when, is backlog 75.
48. **New barris again, each with its own real buildings.** Santtu,
   2026-12-24, on the rebuilt Park Güell, Montjuïc and Sagrada Família:
   "starting to look much much better, finally recognizable. keep polishing
   and cranking out more levels and realistic buildings". This ends the pause of
   decision 46; its rule stays: a barri is recognizable without its name.
   Decision 43's list goes on, the Three Chimneys first.
49. **The campaign merges before it is played, and is played on the live
   site.** Santtu, 2026-12-25: "feel free to merge PR132. We can test the
   game when we have something actually finished. I'd rather test it on the
   live site." So its feel card waits for a build he can open in a browser.
   The same day, on that build: "let's try to put out the first version on
   the site and test it extensively. I can do the user testing." Later
   versions go up when he says (`docs/specs/web-release.md`).
50. **The next barris, in this order.** Santtu, 2026-12-25, on the list below:
   "All the new level ideas sound good. And the order sounds fine too."
   Collserola, the forest beside Tibidabo; the Raval; Poblenou with the
   Encants; Horta and its hedge maze; then Montserrat or Girona as a day
   trip. And the Fòrum, "basically between Poblenou and Sant Adrià. It could
   be part of either of those, or [...] its own thing": which, is settled when
   Poblenou is drawn.
51. **Chases, with a mechanic of their own.** Santtu, 2026-12-25: "I don't
   know if we can do the chases exactly like we did in the first game. Maybe
   we need some kind of fresh mechanic for it." The street sweeper first, to
   "see how that goes, what it looks like, is it fun, challenging". It "could
   be in any [barri], pretty much", early in the morning, on narrow streets and
   not a square ("why is it chasing them on a plaza also?"). Then the Dimoni's
   float, wild boars in Collserola and the mad goats. The Besòs flood he
   doubts, so it waits. Ours: the human slides (`docs/specs/chases.md`).
52. **Night, other times of day and weather.** Santtu, 2026-12-25: "of course
   we should have night and some other times of day too [...]. As well as
   various kinds of weather, like strong wind that blows the leash around,
   and as well as people's clothing and umbrellas". Dawn is the first, for
   the sweeper; the rest is backlog 79.
53. **The statues may be built.** Santtu, 2026-12-25: "my lawyer has informed
   me that the statues are fine. We can build them as we like. If there are
   issues, we can always change them later." This lifts the wait in decisions
   34 and 40: PoLR 1's statue bosses and the city's sights may be modeled.
   Real businesses, brands and clubs stay made up (decision 35).
54. **A barri is the painted piece of a plaster city, with its name before
   it.** Santtu, 2026-12-26. The far sights are out of the city: "they're all
   just floating in the air". Round a barri the city goes on, faded, "somewhat
   realistic to the neighborhood", and the river and the boulevards go on with
   it. Its name stands there in raised letters "sort of like the Barcelona
   sign". The map lies as Barcelonians look at it: "on the bottom you have the
   sea, on top you have Collserola", the Llobregat to the left, the Besòs to
   the right. Montjuïc, Tarragona and Collserola stand up on their hills, the
   first two over "a very steep drop" to the sea. The tilt-shift blur is weaker and leaves the whole barri sharp:
   it was "a little bit too blurry" (`docs/specs/skyline.md`).
55. **The barris are about one size.** Santtu, 2026-12-26, asked for levels
   one and a half to two times as big, "a little bit more of an open world
   feel", and then: "should the levels be pretty much the same size each?" So
   about 240 x 240 m, near Gràcia's, grown one barri at a time, the Gòtic
   first because it was the smallest. A barri grows round what it has: its
   walks stay where they are. It grows as far as its own sights go and no
   farther; what is past them is the next barri's.
56. **Our part of the web download may be 20 MB.** It was 10, our own number,
   picked so that the build fit CrazyGames' 50 MB before anything squeezed it.
   Santtu, 2026-12-26: "10 way too limiting". The build they get is squeezed
   (`tools/pack_web.py`), so a full 20 MB still comes to about 30 in all. What
   it costs is the first load on a phone; 20 is a ceiling, not a target.
57. **One barri made excellent before any other grows, and it is Gràcia.**
   Santtu, 2026-12-27, on a review that said so: "I agree with it. You can
   definitely start from Gracia. All your points are valid. Including the
   camera angle." The bar is his: better than PoLR 1 "in terms of how it
   looks, how it plays, how buggy it is". The follow camera comes down so the
   street is in the picture, and noon is a warm sun over a small blue fill,
   as in the portfolio walk. Numbers stay tuning.
58. **The code goes private, and the page gets a demo.** Santtu, 2026-12-28.
   The game is meant to be sold, so its repository does not stay public, and
   the browser version on the public page is three barris, Gràcia, the
   Gòtic and Barceloneta ("we could throw in a third level too"), instead of
   the whole game (`docs/specs/demo.md`). Private once the demo is up and the work no longer needs GitHub's free minutes
   (`docs/PROCESS.md`, When it is private). No hurry: "let's get the repos and
   the game prepped properly".
59. **Catalan is spice, never something to understand.** Santtu, 2026-12-28:
   "only use Catalan for, I don't know, place names, shop fronts, things like
   that. Only use it for spice." The game is to be sold, and the average player
   "is not going to know what that means". So the walks, the goals and the
   screens are in plain English (and plain Spanish); the Catalan names of the
   walks are for whoever plays in Catalan (`docs/specs/languages.md`).
60. **The world has no signs a real street lacks; the HUD says where you are.**
   Santtu, 2027-01-01: the street signs "should probably be more subtle, more
   blended in, more like it looks in real life", "not the same in every area", and
   the names painted on the ground should go: "the HUD should do most of the work in
   terms of telling you where you are and where to go", with "a mini map and some
   kind of arrows and lines". The names stay on the zoomed-out map
   (`docs/specs/skyline.md`, Names of places).
61. **Streets faithful to the area, used and full of life.** Santtu, 2027-01-01:
   the patterns on the ground in Gràcia "wouldn't be there in real life"; "more
   dirt and grime, make it look not so polished, but lived in", street art "where
   appropriate"; "more people and vehicles and bikes and scooters and skaters",
   "without making the game more choppy". Ideas go back and forth with the
   portfolio walk, where such changes are tried first. This ends Gràcia's drawn
   floors (2026-12-27).
