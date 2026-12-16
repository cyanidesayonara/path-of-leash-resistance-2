# Modeling the sights as hero models (research, 2026-12-16)

Backlog 57, decision 31: Barcelona's sights get the biggest modeling
effort in the game, are built once as hero models, and the skyline
backdrops seen from other barris are drawn from them. This note weighs how
to build them and recommends an order. The first two are the Sagrada
Família and Torre Glòries. [verify] marks figures from secondary sources.

## What a hero model has to do

- Stand over the player in its own barri: detailed and imposing from a
  dog's height, close to the walls, and from the overview camera.
- Be drawn from far away as the skyline backdrop in every other barri, in
  place of item 49's painted silhouettes (`docs/specs/skyline.md`), and
  stay readable there (T14's check).
- Look like the rest of the game: toy materials, chunky bevels, the
  palette-locked master shader, the diorama lens (`docs/ART_DIRECTION.md`).
  Never used raw, whatever made it.
- Be checked by machine where a number can say it: footprint and heights
  against the real ones, triangle counts, frame time on both GPUs, and the
  readable check from every barri.
- Pass Santtu's eye on a capture sheet beside reference photos.

## The two first sights

**Sagrada Família.** The Tower of Jesus Christ topped out at 172.5 m in
February 2026, when the upper arm of its 17 m cross went up; it is the
tallest of 18 planned spires and the basilica the tallest church in the
world ([NBC News](https://www.nbcnews.com/world/spain/barcelonas-sagrada-familia-reaches-maximum-height-140-years-rcna259915),
[Domus](https://www.domusweb.it/en/news/gallery/2026/03/02/sagrada-familia-completed-world-tallest-church.html),
[the basilica's blog](https://blog.sagradafamilia.org/en/phases-construction-jesus-tower/)).
The main façade, the Glory, is still to be built, and work goes on for
years [verify]. Until Santtu says otherwise (question below), the model
shows what stands now, with cranes and works on the Glory side.

Gaudí's late geometry is the point that decides the method: the towers,
vaults, windows and columns are ruled surfaces (hyperboloids, hyperbolic
paraboloids, helicoids, conoids) and branching columns, chosen so masons
could build them from straight lines. That geometry is mathematical, so
code can generate it exactly. The Nativity façade's sculpture cannot be
generated this way: it is organic carving.

**Torre Glòries.** Two non-concentric cylinders with oval floors and a
domed top
([Permasteelisa](https://www.permasteelisagroup.com/historic-project/glories-tower/)),
144.4 m to the roof
([Skyscraper Center](https://www.skyscrapercenter.com/building/torre-agbar/4193)),
clad in glass louvres that can be set at angles over a concrete wall
pierced by about 4,400-4,500 windows [verify], with colored panels behind
([Barcelona.de](https://www.barcelona.de/en/barcelona-torre-glories.html)).
Floor counts differ between sources (33-38) [verify]. The color gradient
of the panels has no published spec: it is sampled from reference
photos. It is the simplest sight in the city to generate, which makes it
the right first one.

## The ways to build them

| Way | Good | Bad |
|---|---|---|
| Procedural meshes in GDScript (what `view/skyline_shapes.gd` does now) | No new tool; text in git, reviewed as code; deterministic and testable (heights, footprint, triangle counts as unit tests); dimensions are named constants; the same code makes every LOD; Gaudí's ruled surfaces are exactly what code is good at | Organic sculpture is out of reach; slow to iterate by eye without a viewer; generation cost at load (cacheable) |
| Blender Python scripts run headless, exporting glTF | Blender's modifiers (bevel, boolean, array, curve) and its UV tools; a person can open the result and sculpt on top | A new tool on every machine and in CI (`tools/doctor.py`); binary `.glb` output in git or a build step; Godot's direct `.blend` import needs Blender on every machine, is slower and cannot set export options ([Godot docs](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html), [Blender-Godot Pipeline notes](https://michaeljared.itch.io/blender-to-godot-4-pipeline-addon/devlog/992262/documentation)) |
| A freelance modeler | A skilled hand for the organic parts | Advertised game-ready landmark gigs run about $200-1,000 for low-poly work ([Fiverr listings](https://fiverr.com/creativemahbub/create-a-existingbuilding-in-cg-for-maps-and-games)) [verify]; a hero-level Sagrada is a different order of work, quoted case by case; still has to be re-authored into the master shader and palette; rights must transfer to us in writing |
| Bought or scanned models | Fast to a first look | Licenses vary per listing ([CGTrader](https://www.cgtrader.com/3d-models/architectural/street/barcelona-road-network-and-streets)); scans carry the legal question below in full; never usable raw (ART_DIRECTION.md) |
| Image-to-3D AI tools | Fast | Weak on architecture's straight lines and symmetry; license limits (ART_DIRECTION.md excludes EU-excluding licenses); the result would mostly be rebuilt anyway |
| Open city data | Real footprints and heights | The council's geoportal has 3D built volumes, flat or sloped roofs ([geoportal](https://www.barcelona.cat/geoportal/en)); the ICGC's topographic base is CC BY 4.0 ([ICGC](https://www.icgc.cat/en/Geoinformation-and-Maps/Data-and-products/Cartographic-geoinformation/Local-Topographic-Reference)). Good for checks and placement, not for the look |

## Reference material

- Photos: Santtu's own first; Wikimedia Commons and similar under their
  licenses, for reference only, never as textures. Kept outside git ("no
  pictures in git"): a list of links and what each shows goes in
  `docs/reference/`, and the capture sheet tool takes a local folder of
  them to set beside the shots. That option does not exist yet:
  `tools/contact_sheet.py` only pairs a shot with the same shot from
  another run (`--before`), so the first hero's PR adds it.
- Dimensions: published heights and plans (the basilica's own pages, the
  Skyscraper Center), and the open city data's footprints for placement.
  Each number used becomes a named constant with its source in a comment,
  and a unit test holds the model to it.

## The legal question

Decision rule: "Real places, parody businesses." The sights are real
places, but the buildings are works, and some are not old:

- Gaudí died in 1926. In Spain, authors who died before December 1987 get
  life plus 80 years, so his own work has been public domain since 2007
  [verify].
- Much of what stands now is newer: Subirachs' Passion façade sculpture
  (he died in 2014) and the towers designed after Gaudí, by the
  basilica's architects, finished in the 2020s. Jean Nouvel, Torre
  Glòries' architect, is alive.
- `docs/WORLD_MAP.md` already says: landmarks are stylized; Gaudí's
  works are out of copyright, but some of the names are enforced
  trademarks, so signage avoids them or uses descriptive ones; Torre
  Glòries is a living architect's work, so it is stylized; and a legal
  check comes before release. This note agrees and adds the 3D question.
- Spain's freedom of panorama (article 35.2 of the copyright law) lists
  photography, drawing, painting and audiovisual means. Commentators read
  it as not covering 3D reproductions or interiors, and a court has read
  it narrowly; whether a commercial game's 3D model is covered is unsettled
  ([Commons: freedom of panorama](https://commons.wikimedia.org/wiki/Commons:Freedom_of_panorama#Spain),
  [Commons: Spain](https://commons.wikimedia.org/wiki/Commons:Copyright_rules_by_territory/Spain)).
- The basilica's foundation requires written permission for commercial
  use of its images and recordings and says it will enforce it
  ([legal notice](https://sagradafamilia.org/en/avis-legal),
  [rules](https://sagradafamilia.org/en/normativa-sagrada-familia)). That
  covers its own photos and recordings made inside, not a model built
  from public views, but it shows the foundation acts.

This is not legal advice, and no source here settles it. What lowers the
risk regardless:
a stylized miniature interpretation in our own look, never a scan or a
traced photo; no interiors; the names as place names on the map, never as
branding on store art (trademarks on the names are a risk of their own,
beside copyright in the buildings). Before a store page shows them (key art, capsule images), a
Spanish IP lawyer's opinion or a written permission is worth its cost.
That is Santtu's decision, so it is listed below.

## Recommendation

1. **Procedural meshes in code for both first sights**: a hero mesh kit
   that starts from `SkylineShapes`' shapes but is mostly new.
   `SkylineShapes` writes unindexed flat quads with no bevels and a fixed
   segment count (`LATHE_SEGMENTS`), its vertex colors tagging parts for an
   unshaded backdrop shader. The kit needs: ruled surfaces (hyperboloid,
   hyperbolic paraboloid, helicoid, conoid), lathes, sweeps along a curve,
   extrusions and branching columns; indexed output through `SurfaceTool`
   with smooth normals where a surface is smooth; a segment count per LOD;
   bevels on every edge at the art direction's one bevel scale; and UVs at
   the one texel density for the master shader. If building at load is
   slow, a tool builds each mesh once into a `.res` under `assets/` and a
   test fails when the generator's code no longer matches what was built
   (a version constant or a hash of the inputs). No cache in `user://`: it
   would go stale when the code changes.
2. **The backdrop from the same mesh.** Each sight builds at three levels:
   hero (its own barri), mid and far, each a LOD the same code makes by
   dropping parts below a size and dropping segments, never a second
   hand-made model. Each level has its own material and vertex data: the
   hero and mid levels use the master shader, and the far level keeps
   `skyline_backdrop.gdshader`'s haze and sun-facing shade (or the master
   shader gains the haze). Switching between levels uses
   `GeometryInstance3D.visibility_range_*`, as `world/barcelona_dressing.gd`
   already does; Godot's automatic LODs (`ImporterMesh.generate_lods()`)
   are worth a measurement against the code's own levels [verify at
   runtime].

   The far level changes how backdrops are placed. `SkylineLandmarks` now
   turns each landmark to face the barri's center, and pulls landmarks
   closer and scales them down on small plazas. That works for flat
   silhouettes; a real model turned that way would show its front from
   every barri. The far level stands at its real bearing from each barri
   with its real orientation (`docs/WORLD_MAP.md`), and the pull-closer
   trick is reworked or dropped. T14's readable check must still hold
   every sight from every barri afterwards. Measure before deciding on
   impostors (a sprite rendered at load from the mesh): the far level may
   be cheap enough as geometry.
3. **Torre Glòries first**, to prove the kit, the LODs, the cache, the
   budget and the capture-beside-photos sheet on the simplest shape.
4. **Then the Sagrada Família in stages**, each its own pull request and
   capture sheet: the plan and nave walls; the Nativity and Passion spire
   groups; the Evangelists, the Virgin Mary and Jesus towers; the cranes
   and the unbuilt Glory side. The Nativity façade's sculpture is the one
   part code cannot carve: a stylized relief from code at first, and a
   Blender-sculpted insert later if the look round asks for it.

   Neither sight has its barri yet: the Sagrada Família and Glòries barris
   (`docs/WORLD_MAP.md` 9 and 25) wait on decision 27, which starts no new
   barri until the Gràcia and Gòtic pair passes. Until then a test layout
   holds each hero: a drive with the dog at its walls, a street camera
   looking up and the overview, with a budget sample. The barri itself
   comes after decision 27 allows it.
5. **Blender stays the escape hatch, not the pipeline.** If a part needs
   sculpture, a headless Blender script exports it as `.glb` to
   `assets/`, and the `.glb` is committed, so CI and players need no
   Blender; only whoever edits the part does (an optional check in
   `tools/doctor.py`). The part is recorded in `docs/ASSETS.md`. A freelancer is the same escape hatch for
   a hand-made part, with the rights in writing.

Budgets to hold, measured as item 49 was, on both GPUs: the hero in its
test layout (and later its barri) within the frame budget, and the far
level costing no more than item 49's silhouettes do now over Gràcia
(GPU mean 2.65 ms on the RTX 3500 at 1600x900, 18.06 ms on the
integrated GPU at 1280x800).

## Questions for the lawyer

Decision 34: nothing is modeled before a definitive written opinion. The
brief for a Spanish intellectual property lawyer:

1. May a game sold worldwide show 3D models of the Sagrada Família
   (Gaudí's parts and the parts built since, Subirachs' sculpture
   included) and Torre Glòries, seen from the street, with no interiors?
   Does article 35.2's freedom of panorama cover a game's 3D model, and
   does the answer change for store art and trailers?
2. Does it change if the model is stylized (a toy miniature, proportions
   simplified), or altered on purpose (details changed, a dog-themed or
   satirical version)? Does article 39's parody exception apply, and what
   would a version need to qualify?
3. May the in-game map and signs name them, given that some names are
   registered trademarks? May the store page?
4. Does the basilica's foundation hold rights that reach beyond copyright
   and trademark (image rights it enforces), and is asking it for
   permission worth it?
5. The same questions for the city's other sights the game plans
   (`docs/WORLD_MAP.md`): Park Güell, Casa Batlló, La Pedrera, Montjuïc's
   buildings, Tibidabo, the W hotel, Torre de Collserola.

How other games do it, for context, not as an answer:

- The GTA games build fictional cities (Los Santos, Liberty City) that
  echo real ones, with landmarks altered and every business a parody.
- Games set in real cities (Watch Dogs, Spider-Man's New York, the
  Assassin's Creed cities) rely on the country's law and on licenses:
  US law lets anyone picture a building visible from a public place
  (17 U.S.C. 120(a)), but a building's design can also be a trademark,
  and its owner may license it or demand changes [verify per game].
  Historic buildings, long out of copyright, are free in most countries.
- Spain's exception is narrower than the US one, which is why this game
  asks a Spanish lawyer rather than following those games.

## Questions for Santtu

- The legal opinion: settled by decision 34, one before any modeling.
- Reference photos: does he have his own of both sights to start from, and
  where should the local folder live?
- Is the Glory façade, unbuilt today, shown as building works (the
  default above), or left out?
