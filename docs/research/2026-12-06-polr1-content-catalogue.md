# PoLR 1 content catalogue (2026-12-06)

Everything in PoLR 1, what it becomes in 3D, and where it could live in the
barri network (`docs/WORLD_MAP.md`). Backlog item 3f, decision 18: what
worked comes over, then 3D adds more.

Compiled from three read-only passes over `../path-of-leash-resistance`
(code headers, constants, docs, CHANGELOG, tests). Nobody played the game for
this. Place numbers like "B12" refer to the barri table in WORLD_MAP.md.
"Excursion" means a day trip outside the Sitges-Badalona network, reached by
train (Montserrat, Girona, Vic, Tarragona, La Molina, Costa Brava).

## How to mark it

Each row has a **Proposal** and an empty **Call** column for Santtu:

- **Keep**: port the idea as it was, rebuilt in 3D.
- **Grow**: port it and make it bigger with what 3D adds.
- **Rework**: keep the idea, change its form (noted in the row).
- **Fold**: merge into another entry or a shared system.
- **?**: Santtu's call; there is no evidence either way.

Write K, G, R, F or X (cut) in Call, or a note. Anything left blank defaults
to the proposal.

## Santtu's calls (2026-12-06, decision 19)

Gone through in chat; blanks below take the proposal.

- **Unlocks:** the story and barris open things (finishing missions opens the
  next barri, dogs join through the story). Stars stay as a score, not a
  gate.
- **Training stats:** cut. Digs and skill goals pay bones.
- **Bolt chases:** yes, a chase type: your human panics and drags you.
- **Buttons:** separate buttons for dog business, as in PoLR 1, with an
  on-screen prompt at spots where an action fits.
- **Goals:** about 5-8 per mission, not fixed (more is fine). Main missions
  and side quests are separate tracks.
- **Excursions:** day trips by train, like Sitges.
- **New 3D ideas:** all four groups wanted (height, real bodies, camera,
  co-op).
- **New bosses and chases:** the Park Güell salamander, the Sagrada
  scaffolding and the runaway tram become candidates; the rooftop chase stays
  an idea.
- **Not discussed, so the proposal stands:** a 6-8 lesson tutorial taught by
  doing, a minimal HUD, and dares (how many givers is open).

## Evidence, briefly

- PoLR 1's playtesting was Santtu plus bots, so most rows have no outside
  signal. "Reworked" below means CHANGELOG records a change after play.
- The only recorded "this is out of place" verdict is the agility course
  (narrowed to El Barri, not cut).
- The best-evidenced fun in the repo: the human's telegraphed autopilot, the
  leash conversation (patience, HEY, correction), rope-on-rope tangles with
  other pairs, near-miss saves, and the boss and chase grammar.

---

## 1. Bosses (5)

Shared grammar (docs/BOSSES.md): a wake film; your human refuses to walk
past; three parts (two telegraphed attacks, an enraged big move below half,
a last stand where you tie three legs and boop the nose). Counters: dodge,
taut-leash trip, steer it into scenery, bowl it with your human, boop. Every
attack telegraphed about 0.8 s. Santtu's note after playing: "a boss walk
should feel like a stage built for its fight".

| Boss | Where in P1 | What it does | 3D version | Home | Proposal | Call |
|---|---|---|---|---|---|---|
| **El Mamut**, the stone mammoth | Ciutadella, walk 11 | trunk swipe, stomp ring, tusk charge you lure into the lake, a plane tree or a taut leash; arena: breaking jetty, deckchair hurdles, kiosk railing | real mass and water; a stomp you avoid by being in the air; the jetty and deckchairs as real bodies | B3 Born (Ciutadella) | Grow | |
| **El Drac**, the mosaic dragon | Park Güell, walk 21 | tail whip, fountain jet; slithers through the hall of columns shedding slippery tiles; wind him round a column; panics along the serpentine bench | the hypostyle as a real forest of columns to wrap; a slide down the actual steps; finish the unshipped fountain-spout and tile-slide ideas | B20 Park Güell | Grow | |
| **Els Lleons**, the twin bronze lions | Columbus Column, walk 31 | pincer, roar cone; double rush with crossing lanes for a head bump; bollards, crane cargo net, boat horn | two bodies made for co-op (one pair per lion); the crane net drops from real height | B6 Port Vell | Grow | |
| **La Lleona**, the stone lioness | Girona, walk 41 | fights by looking: a gaze beam from three perches turns the dog to stone; hide behind cover; kiss her tail | real line of sight and occlusion, high perches; the one genuinely new boss mechanic, best suited to 3D | Excursion (Girona) | Grow | |
| **El Gat**, the fat bronze cat | Rambla del Raval, walk 51, finale | paw swat; pounce that lands on a taut leash (tangled), a table or a palm; yarn stalls; awnings bounce him | the pounce is the best 3D boss move in the set: arc, shadow, landing on real furniture | B5 Raval | Grow | |

New bosses that 3D enables are in section 12.

## 2. Chases (10)

Shared system (`home_chase.gd`): always on the walk home; warning, a 3 s head
start, then the chase; two authored "respite" jams where the threat wedges on
something (the second is a checkpoint with continue); a rubber band keeps the
threat on screen; CLOSE SHAVE bonus. Two threat types: one big machine that
plows light props, or a line of bodies on foot. "No two chases share a
threat." Modelled on Crash Bandicoot boulder runs.

| Chase | Where in P1 | What happens | 3D version | Home | Proposal | Call |
|---|---|---|---|---|---|---|
| **La Neteja**, street sweeper | dawn alley, walk 5 | a runaway street sweeper eats the alley; stopping to pee costs ground | a run toward the camera down a real canyon street; plowed props fly | B4 Gòtic or B5 Raval | Keep | |
| **El Besòs**, flash flood | river channel, walk 10 | a wall of water; the shallow edge pushes but is survivable; get your human home mostly dry | a water volume with a depth gradient; climbable flood-wall stairs | B32 Badalona edge (Besòs mouth) | Grow | |
| **El Veterinari**, clinic staff | vet clinic, walk 15 | the dog bolts from the exam room; a line of staff with cone, syringe, net | an indoor run with counters and benches to hop | any barri (an interior) | Keep | |
| **Els Senglars**, wild boars | Collserola trail, walk 20 | a sounder charges abreast; they stop to feed at tipped bins | slopes and real trees; boars on a herd flow | B18 Collserola | Grow | |
| **La Cremada**, the Dimoni's float | Badalona, walk 25 | a lit papier-mâché devil float rolls after you firing rockets with landing rings | real fireworks light and ballistic arcs at night | B32 Badalona | Grow | |
| **L'Aeroport**, security squad | Terminal 1, walk 30 | five officers abreast with a taut queue belt; kicked suitcases slide at you | sliding suitcases as bodies; glass sightlines | B29 El Prat | Keep | |
| **La Molina**, runaway snowcat | ski slope, walk 35 | an empty groomer comes downhill rolling growing snowballs | a real downhill slope; the most natural 3D chase in the set | Excursion (La Molina) | Grow | |
| **Les Atraccions**, mascots | invented theme park, walk 40 | five foam mascots hand in glove, belly-flopping down lanes | the central "dog that is not a dog" as a mini-boss; rides overhead | Excursion (Costa Daurada) | Keep | |
| **Montserrat**, wild goats | mountain ledge, walk 45 | goats kick boulders down the path and leap low obstacles | a real ledge and drop; leaping goats in height | Excursion (Montserrat) | Grow | |
| **Festa de Gràcia**, correfoc devils | Gràcia at night, walk 50 | fire devils with sparklers and a fire dragon in the line | fire lighting a real decorated street; Gràcia is our first barri | B1 Gràcia | Grow | |
| "Bolt", inverted chase (dev hook) | any walk (dev flag) | your human runs from something and drags you | a cheap extra mode: the leash pulls the other way | anywhere | ? | G: a chase type |

## 3. Set pieces (9)

| Set piece | Where in P1 | What happens | 3D version | Home | Proposal | Call |
|---|---|---|---|---|---|---|
| **Dia de Partit**, match day | Les Corts, walk 44 | a river of fans (a taut leash gets dragged along, slack is stepped over), the away march with mounted police, kick-off empties the streets, the final whistle floods them | thousands of instanced fans on a flow field; Santtu approved the spec in P1 | B14 Les Corts | Grow | |
| **El Diluvi**, downpour | shopping street, walk 9 | a wet meter; drag your human awning to awning; splash puddles for zoomies | real rain, covered spaces, wet fur | any barri, as weather | Fold (into weather) | |
| **Castellers**, human towers | Gòtic and Gràcia | an 8 s climb, crown and descent; stand still for "equilibri", bark at the crown | a real tiered tower; the camera lifts; co-op could be the climbing child | B4 Gòtic, B1 Gràcia | Grow | |
| **El Gegant**, festival giant | Gràcia | a giant twirls across the street; dodge, snatch a rosette, bark for a pirouette | a tall swinging puppet that needs height to read | B1 Gràcia | Keep | |
| **Traca**, firecracker string | Badalona | firecrackers hung from a balcony go off as your human passes | visibly hanging from real height | B32 Badalona | Keep | |
| **Montjuïc trenet and telefèric** | Montjuïc | the road train crosses; find a ticket, ride the cable car past the switchbacks | the cable car is a free scenic camera moment | B12 Montjuïc | Grow | |
| **Montserrat funicular crossing** | Montserrat | the funicular crosses the path on the level | real rail with height | Excursion | Keep | |
| **Gate rush** | airport | last call; travellers with cases sprint across; travelator | crowd and luggage physics | B29 El Prat | Keep | |
| **Boss arenas** (jetty, crane net, horn, awnings, yarn, bench) | boss walks | things in the arena that change the fight | real bodies; all of them | with each boss | Grow | |

## 4. Walks (55) and where they live

In PoLR 2 a walk becomes a **mission** in a barri: a start, a route your
human wants, its signature event and gags, an end. Several missions share a
barri. The P1 walk order becomes a suggestion for mission order, not a
carousel.

| # | P1 walk | Signature event | Home in PoLR 2 | Proposal | Call |
|---|---|---|---|---|---|
| 0 | First Walk (tutorial, 19 lessons) | lessons at stations | B1 Gràcia, as a first mission | Rework: 6-8 lessons taught by doing | |
| 1 | El Barri | petanca boule | B1 Gràcia (a plaza) | Keep | |
| 2 | La Rambla | the florist; pickpockets | B4 Gòtic edge (La Rambla) | Keep | |
| 3 | El Parc | sprinkler, slackline, ducklings | B3 Born (Ciutadella) | Keep | |
| 4 | Passeig Marítim | volleyball, stunt kite | B32 Badalona | Keep | |
| 5 | La Neteja (chase) | the bin cart | B4 Gòtic or B5 Raval | Keep | |
| 6 | El Gòtic | Vespa courier, rising bollards, castellers, wall cats | B4 Gòtic | Keep | |
| 7 | Montjuïc | hill gusts, telefèric, Font Màgica, escalators | B12 Montjuïc | Grow | |
| 8 | El Mercat | porter's cart, slippery fish counter | B7 Sant Antoni (the market) | Keep | |
| 9 | El Diluvi | awning dump | any barri, in rain | Fold into weather | |
| 10 | El Besòs (chase) | birdwatcher, the weir | B32 Badalona edge | Keep | |
| 11 | La Ciutadella (boss) | parakeets mob the croissant | B3 Born | Keep | |
| 12 | Platja de Llevant | surfer, dog beach, wave game | B27 Fòrum | Keep | |
| 13 | L'Eixample | tour group, chamfered corners, delivery van | B8 Dreta de l'Eixample | Keep | |
| 14 | Rambla del Poblenou | horchata tray | B26 Poblenou | Keep | |
| 15 | El Tibidabo | unicyclist, funicular | B17 Tibidabo | Keep | |
| 16 | El Veterinari (chase) | cone-of-shame dog | an interior in any barri | Keep | |
| 17 | Sarrià | church bells, pigeons, bakeries | B15 Sarrià | Keep | |
| 18 | El Bosc | mushroom forager, squirrel game | B18 Collserola | Keep | |
| 19 | Els Àngels | skater bail, ledges | B5 Raval (MACBA) | Keep | |
| 20 | La Castanyada | chestnut seller at night | any barri, seasonal (October) | Keep | |
| 21 | Els Senglars (chase) | sow and piglets | B18 Collserola | Keep | |
| 22 | El Mosaic (boss) | gardener's wheelbarrow | B20 Park Güell | Keep | |
| 23 | La Superilla | cargo trike, ping-pong, chess | B7 Sant Antoni or B26 Poblenou | Keep | |
| 24 | El Metro | doors close on the leash, surge | transit between barris | Grow (it is how you travel) | |
| 25 | Les Tres Xemeneies | muralist | B11 Poble-sec | Keep | |
| 26 | Els Bunquers | rumba guitarist, sunset | B21 El Carmel | Keep | |
| 27 | La Cremada (chase) | traca, churro cart | B32 Badalona | Keep | |
| 28 | L'Estació | runaway luggage trolley | B13 Sants | Keep | |
| 29 | Plaça Reial | waiter's tapas tray | B4 Gòtic | Keep | |
| 30 | El Fòrum | skater, pergola | B27 Fòrum | Keep | |
| 31 | Carretera de les Aigües | trail runner, bikes | B18 Collserola | Keep | |
| 32 | L'Aeroport (chase) | gate rush | B29 El Prat | Keep | |
| 33 | El Port (boss) | fisherman | B6 Port Vell | Keep | |
| 34 | La Diagonal | the tram | between B8, B14 and B27 (tram lines) | Keep | |
| 35 | Carrer de Blai | pintxos fly; "leave it" | B11 Poble-sec | Keep | |
| 36 | Fira de Santa Llúcia | Caga Tió | B4 Gòtic, seasonal (December) | Keep | |
| 37 | Laberint d'Horta | lost tourist in the maze | B22 Horta | Grow (real hedge walls) | |
| 38 | La Molina (chase) | snow cannons | Excursion | Keep | |
| 39 | Plaça d'Espanya | bubble artist | B12 Montjuïc foot | Keep | |
| 40 | Sant Pau | chimes, school group | B10 Sant Pau | Keep | |
| 41 | El Poble Espanyol | balcony watering can | B12 Montjuïc | Keep | |
| 42 | Sitges | wave over the seawall | B31 Sitges | Keep | |
| 43 | Les Atraccions (chase) | log-flume splash | Excursion | Keep | |
| 44 | Girona (boss) | gargoyle rain spout | Excursion | Keep | |
| 45 | Les Obres | jackhammer, wet cement | any barri (roadworks move) | Keep | |
| 46 | Camí de Ronda | tramuntana gust on the cliff | Excursion (Costa Brava) | Keep | |
| 47 | Santa Coloma | domino "Capicua!" | near B32 (Santa Coloma) | Keep | |
| 48 | Dia de Partit | kick-off, crowd river | B14 Les Corts | Grow | |
| 49 | Montserrat (chase) | funicular crossing | Excursion | Keep | |
| 50 | Els Encants | chair tower wobbles | B25 Glòries | Keep | |
| 51 | Tarragona | castell crowd | Excursion | Keep | |
| 52 | Vic | loose fuet, fog | Excursion | Keep | |
| 53 | La Ferralla | sleeping guard dog, forklift | B24 Sant Andreu (inferred fit) | Keep | |
| 54 | Festa de Gràcia (chase) | gegant, castellers, correfoc | B1 Gràcia (August) | Grow | |
| 55 | Rambla del Raval (boss) | yarn baskets | B5 Raval | Keep | |

Plus the four art detours (El Somni, L'Estel, El Colom, the Drac gallery):
pocket rooms with a door in and out and their own bone. Proposal: Keep, as
interiors off the street. Call: (proposal stands)

**Gràcia gets a lot:** El Barri, the Festa (gegant, castellers, correfoc
chase) and the tutorial all land in B1, which suits the slice.

**Excursions:** nine walks sit outside the city network. Proposal: keep them
as day-trip missions by train, like Sitges (decision 12 allows it). Call: K,
day trips by train.

## 5. Gags and street events (79)

About 30 P1 gags share one template: a character with a prop crosses your
path (telegraphed 0.8 s), you dodge or bump, and a snatchable item drops.
Proposal for all of them: **Keep, as data on one shared crossing system**
(the "consistent quality" point in PROCESS.md: one tested system, many
characters). The rows below say what 3D adds; mark any you would drop.

### Crossing characters (template)

| Gag | P1 walk | 3D adds | Call |
|---|---|---|---|
| Florist with roses | La Rambla | a real tray you can topple | |
| Plaça Reial waiter, tapas tray | Plaça Reial | a stacked tray, weaving between columns | |
| Vespa courier | Gòtic | it can clip the leash; laundry overhead | |
| Escombriaire with bin cart | La Neteja | wet streaks you slip on | |
| Porter's fruit cart | Mercat | oranges roll for real | |
| Birdwatcher | Besòs | | |
| Mushroom forager | Bosc | steps out from real trees | |
| Chestnut seller | Castanyada | steam and night light | |
| Trail runner | Aigües | slopes | |
| Juggling unicyclist | Tibidabo | juggling pins as bodies | |
| Gardener's wheelbarrow | Park Güell | it tips | |
| Lost tourist with a map | Horta | real blind corners in the hedges | |
| Surfer with longboard | Llevant | the board as a sweep volume | |
| Sow and piglets | Senglars | herd with mass | |
| Gardener with cactus pot | Montjuïc | | |
| Rumba guitarist | Carmel | positional music | |
| Flag bearer | Partit | the flag catches the leash | |
| Family cargo trike | Superilla | | |
| Skater ollie | Fòrum | a real ollie arc | |
| Skater bail, board shoots off | Àngels | the board rolls | |
| Muralist spraying a drop zone | Xemeneies | paint stays on the wall | |
| Horchata tray spill | Poblenou | a liquid slick | |
| Caga Tió showers torró | Santa Llúcia | | |
| Domino slam "Capicua!" | Santa Coloma | | |
| Bubble artist | Espanya | bubbles you can pop | |
| Churro cart bell | Cremada | a crowd round the cart | |
| Cone-of-shame dog | Veterinari | the cone width in doorways | |
| Forklift "el torito" | Ferralla | the leash catches the forks | |
| Fisherman reels a sea bass | Port | the fishing line as a second rope | |
| Runaway luggage trolley | Estació | real rolling mass | |
| Jackhammer crew | Obres | ground shake | |
| Awning water dump | Diluvi | water from real height | |

### Events and systems

| Gag | P1 walk | What it is | 3D adds | Proposal | Call |
|---|---|---|---|---|---|
| Beach volleyball | Passeig | boop the spiked ball | a real arc; co-op setter | Keep | |
| Stunt kite | Passeig | the kite dives at the promenade | kite line meets leash | Keep | |
| Petanca boule | El Barri | boop the rolling boule | real rolling ball | Keep | |
| Lawn sprinkler | Parc | splash; the phone at risk | | Keep | |
| Slackline | Parc | a soft rope the leash catches | at height; your human could walk it | Grow | |
| Retractable bollards | Gòtic | they rise after an amber strobe | | Keep | |
| Tour group behind an umbrella | Eixample, Sant Pau | bark and they photograph the guide | crowd flow | Keep | |
| Church bells and pigeons | Sarrià | the human looks up | pigeons in volume | Keep | |
| Balcony watering can | Poble Espanyol | wet patch telegraph | real balcony height | Keep | |
| Wave over the seawall | Sitges | spray plume, then wash | water volume | Keep | |
| Tramuntana gust | Camí de Ronda | pines bow, then the gust | a cliff edge that matters | Keep | |
| Funiculars (Montserrat, Tibidabo) | | crossings on the walk clock | rail with height | Keep | |
| Metro doors and surge | Metro | doors close on a leash across them | platform edge, real crowd flow | Grow | |
| Log-flume splash | Atraccions | wave across the path | | Keep | |
| Snow cannons | Molina | a blown cone knocks you | | Keep | |
| Gargoyle rain spout | Girona | water down the steps | water on real steps | Keep | |
| Chair tower at the flea market | Encants | wobbles, spills; plant to hold | stack physics | Grow | |
| Loose fuet | Vic | carry it back or wolf it | | Keep | |
| Blai pintxos and "leave it" | Blai | food on the floor costs patience if eaten | | Keep | |
| The tram | Diagonal | rings early, bumps dogs off the rails | a heavy rail vehicle | Keep | |
| Hill wind, sunhat, litter | Montjuïc | gusts take your human's hat | wind on the rope | Keep | |
| Kids' kickabout, lost scarf | Partit | score between the jackets | ball physics | Keep | |
| Crowd river | Partit, Diluvi | a taut leash across the flow drags you | the model for all dense crowds | Grow | |
| Wind gusts (any windy sky) | | telegraphed shove | wind force on the rope | Keep | |
| Rails, grinds, teeter, lamppost vault | many | named tricks on authored rails | rails at real height | Keep | |
| Pickpockets | La Rambla | tell, stalk, lift, getaway; stop them by tangle, bump, slip | co-op could be the victim | Keep | |
| Fur-goneta, the dog-shaped groomer van | several | honk pays once per walk | a van you can climb | Keep (an original design; drop the film homage) | |
| Wall cats | Gòtic | arch and hiss on ledges; bark to shoo | real ledges; cats jump | Grow | |
| Pigeons and parakeets | many | flocks burst at the dog | flocks in the sky | Keep | |
| Ducklings | Parc | a moving no-go line | | Keep | |
| Squirrels, Tofu the cat | many | temptations; herd Tofu home | trees to climb | Keep | |
| Other pairs and loose dogs | all | their leash tangles with yours | the flagship gag; N pairs from day one | Grow | |
| Bikes, rollerbladers, couriers | all | knock your human flat | | Keep | |
| Sleeping guard dog | Ferralla | wakes to noise or the phone ringing | stealth by line of sight and noise | Keep | |
| A-frames, cones, loose junk | all | scatter, nobody tidies | physics props | Grow | |
| Miró pavement mosaic | La Rambla | flagged in P1 as copying one specific Miró work | an original pavement design instead | Rework | |

## 6. Dogs

| Item | What it is | 3D version | Proposal | Call |
|---|---|---|---|---|
| **Millie** (mongrel) | balanced, best nose | the lead dog | Keep | |
| **Pipa** (galgo) | fast, weak plant | | Keep | |
| **Mochi** (French bulldog) | slow, huge plant | plant is physical | Keep | |
| **Bruna** (gos d'atura) | herds your human sideways | herding reads better in 3D | Keep | |
| **Tito** (chihuahua) | tiny mass, squeezes through gaps, easily reeled | gap width is real | Keep | |
| **Perla** (ratonero) | digs | | Keep | |
| **Duna** (podenco) | leaps benches | a real jump | Keep | |
| Unlock by stars | 0-65 of 165 stars | | Rework: unlock through the story or barris | R: story and barris |
| Skill goals, one per dog | e.g. "trip your human twice" | | Keep | |
| Training stats and points | 5 stats, 5 levels | | ? (grind weight) | X |
| Cosmetics: collars, bandanas, coats | bought with bones | materials and attachments | Keep | |
| Idle quirks | each dog's pose when still | part of the animation set | Keep | |
| Brutus, the rival thief dog | steals balls and bones; bark makes him drop | | Keep | |
| Free dogs in parks | wander, mark, offer tug | | Keep | |

Dogs mostly differ by multipliers; only Mochi, Tito and Duna change what you
physically do. 3D could give each dog one physical difference.

## 7. The human

| Item | What it is | 3D version | Proposal | Call |
|---|---|---|---|---|
| Autopilot events | 16 states: ring-ring stop, typing drift, "ooh" dash, selfie, filming, no signal, tired dash to a bench, the long phone call | the core comedy, now in body language | Keep | |
| Leash conversation | patience drains on hard pulling; "oi..."; a telegraphed HEY and a correction; walk nicely, get a longer leash | a human who leans, glances, turns to scold; still no HUD bar | Grow | |
| Stumbles and falls | yank while planted, bumps, falls crack the phone (3 lives) | physical animation, the top character priority | Grow | |
| Losses | soft fail with a joke and a hint; progress kept | | Keep | |
| Look | him/her, skin, hair, clothes, randomizer | a rigged human with the same options | Keep | |

## 8. Player moves

Plant, tug, wrap, whirl and fling, pole swing and vault, zoomies, teeter,
grind; plus dog business: bark, sniff, mark, poop and bag, pick up, drink.
Proposal: **Keep all** (the rope moves are the spine). Open question for M2:
whether every dog-business verb earns its own button, or some share one
context button (poop-and-bag was the heaviest chore). Call: separate
buttons, with a prompt at spots where an action fits.

## 9. Systems and meta

| Item | What it is | 3D version | Proposal | Call |
|---|---|---|---|---|
| Goals | 15 rows per walk, about 163 kinds | | Rework: fewer per mission, drawn from the world's own events | R: about 5-8, flexible; main missions and side quests |
| Stars | 3 per walk, gate walks and dogs | | ? | R: a score, not a gate |
| Bones | score and currency | | Keep | |
| Moods | happy, scared, barky, zoomies, tired; "weather, not a menu"; tired soothed by shade | grade plus handling | Keep | |
| Combo and 17 tricks | trick chains in a 4 s window | | Keep | |
| Dares | trick-count dares from 54 costumed givers | | Keep (fewer givers, more variety per giver) | |
| LEASH letters, hidden pernil, par time | three quests on every walk | collectibles placed by height | Keep | |
| Near-miss and saves | credit only for real close calls | | Keep | |
| Tips | 7 first-time banners | | Keep | |
| Surfaces | one table of what ground feels like | | Keep | |
| Weather and time of day | 9 skies, 6 times, fixed per walk | real lighting; LightmapGI per time | Grow | |
| Buried finds | 3 per walk, dig by standing still | | Keep | |
| Agility course | El Barri only after Santtu found it out of place | | Keep (one park) | |
| Achievements | 25 | | Keep | |
| Free walk, free play | replay any sky; demo mode | free walking in any barri | Grow | |
| Walk select carousel | | replaced by the barri network and transit | Rework | |
| Arrival at a home door | every walk ends at a door | | Keep | |

## 10. Off-leash games

| Game | What it is | Proposal | Call |
|---|---|---|---|
| Tug-of-war with a free dog | dig in through the heave | Keep | |
| Fetch and frisbee | throw, return, air catch | Keep | |
| Pigeon game | creep and bark to burst flocks | Keep | |
| Squirrel game | tree them | Keep | |
| Wave game | dog beach, outrun the surge | Keep | |

## 11. Presentation

| Item | What it is | 3D version | Proposal | Call |
|---|---|---|---|---|
| HUD | vitals card, goals card, event feed, LEASH strip | shrink to the essentials; the rest diegetic or on pause | Rework | |
| Intro film "Walkies?" | 14 s title film | rebuilt in 3D | Keep | |
| 20 story films | threat and boss telegraphs | in-engine cutscenes | Keep | |
| Procedural music, one tune in many styles | 106 baked tracks | carry the idea and the tune | Keep | |
| Synth sound effects | | recorded CC0 with spatial sound (decided) | Rework | |
| Three languages | en, ca, es, keyed | keyed from day one | Keep | |

## 12. New ideas that only work in 3D

Santtu wants all four groups; they are copied to IDEAS.md for barris to
claim.

### Height
| Idea | Call |
|---|---|
| **Pulley over a railing.** Loop the leash over a balcony or footbridge railing; your weight hoists your human off the ground. | |
| **Footbridge yo-yo.** You on the footbridge, your human on the road below, traffic passing under the rope. | |
| **Escalators going opposite ways.** Vallcarca and Carmel have outdoor street escalators: you ride up, your human rides down. | |
| **Stairs and banisters.** A taut leash over a stair rail turns the descent into a banister slide. | |
| **Wrap height matters.** Wrap at the ankles and your human topples like a tree; at the waist they spin. Clothesline a cyclist high, trip them low. | |
| **Hop onto low things.** Benches, planters and steps put the dog above the human, changing every rope angle. | |

### Real bodies
| Idea | Call |
|---|---|
| **Terrace dominoes.** One snag clears a café terrace, chair by chair. | |
| **Rolling downhill.** Oranges, a skateboard, a wheelie bin roll down sloping streets, sometimes with your human aboard. | |
| **Laundry lines and awnings.** Cloth that catches, hangs and tears; awnings that bounce. | |
| **The human's own collisions.** Eyes on the phone, they walk into a lamppost unless you steer them. | |

### The camera
| Idea | Call |
|---|---|
| **Selfie photobombs.** Get into tourists' selfies (or keep your human out); the photos make an end-of-walk gallery. | |
| **CCTV cutaways.** A security camera's view when you do something outrageous. | |
| **The tilt-shift reveal.** Each barri opens on an overhead pan in full diorama look. | |

### Co-op
| Idea | Call |
|---|---|
| **The maypole.** Two pairs' leashes tangle round each other and a lamppost; untangling is a dance. | |
| **Texting humans.** The two humans text each other and walk toward each other without looking up. | |
| **Distract and wrap.** One dog holds a threat's attention while the other wraps it. | |
| **One lion each.** Els Lleons as the co-op boss template: one pair per body. | |

### Place and time
| Idea | Call |
|---|---|
| **Festa Major de Gràcia decorations.** Each street hung with its own theme in August: an overhead layer for the leash to snag, and the Gràcia slice's signature set piece alongside the correfoc chase. | |
| **Shade on a hot day.** Your human drifts toward shade, which is real in 3D; P1's tired-in-shade mood already wants this. | |
| **Night light.** Shopfront spill and streetlamps as real light; a dark stretch lit by the phone screen on your human's face. | |

### New bosses and chases 3D enables (candidates)
| Idea | Call |
|---|---|
| **The Park Güell salamander** (already in IDEAS.md) as a sixth boss, or folded into El Drac. | candidate |
| **Sagrada Família scaffolding**: a vertical boss stage, belaying your human up a crane. | candidate |
| **A runaway tram** down a sloping street, a chase toward the camera. | candidate |
| **Rooftop terrats chase** across Raval roofs through laundry lines. | idea |

## 13. Notes and risks

- **Copied works and homages:** P1 flagged the Rambla Miró mosaic as copying
  one work; the Fur-goneta was described as a film homage. PoLR 2 uses
  original designs (WORLD_MAP.md "Names and brands").
- **Statue bosses are real public artworks** (the mammoth, the lions, the
  lioness): P1 used public-domain art only; keep that rule.
- **Stale numbering in P1 docs:** some headers and LEVEL_DESIGN carry old walk
  numbers; P1's `docs/ROADMAP.md` order is current.
- **docs/polr2.md in P1** suggested turning bosses into everyday events;
  decision 18 supersedes that: bosses come over.
