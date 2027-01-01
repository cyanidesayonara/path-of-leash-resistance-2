# The dog's body (and the cat's)

Backlog 55. Millie as Santtu's photos and clips of the real one show her,
built and posed by code; the other eight on the same frame; and Tofu,
who is a cat and has a body of her own. Drawing only: nothing here is read
by the sim. The photos show a home, so they are not in this repository.

## Shape

- `SkinMesh` (`view/skin_mesh.gd`) lofts a closed skin through oval rings
  and colors each vertex by a function of its place and normal. Everything
  alive is made with it; `shell` is its coarse form, for the crowd.
- `DogShapes` (`view/dog_shapes.gd`) holds the rings, and `DogBreeds`
  (`view/dog_breeds.gd`) the dogs: a name, a frame (`size`, leg, girth,
  length, tuck, neck), a head (skull, dome, muzzle, snout, ears) and a coat
  (colors, `pattern`, `socks`, how `shaggy`). A new dog is a new row.
- **Millie**: black with silver hairs behind the shoulders and on the
  haunches; a silver crown; black round the eyes, back to the ears, down the
  sides of the muzzle and in streaks (`_mask`); a tan chin and beard; a
  white bib and toes; amber eyes under black lids; high ears folded forward;
  a red collar with a gray lining and a yellow tag. A second player's
  collar is turquoise.
- **PoLR 1's others**, in its colors and collars (decision 39): Pipa, a
  brindled galgo with a deep chest and a drawn-up belly; Duna, a rust and
  white podenco; Mochi, a chocolate French bulldog, all chest and bat ears;
  Bruna, a slate gos d'atura, the shaggiest; Tito, a sand chihuahua, 0.6 of
  Millie's size; Perla, a white ratonero in a black saddle with tan cheeks.
- **Pep and Lola**, shared with Leash Party: a corgi with a white ruff,
  belly and socks, and a curly bichon.
- **The leash ends at a ring on the collar** (`DogBody.clip_leash`), at any
  size and in any pose. The sim's clip is the same for every dog.

## The collar

`DogCollar` (`view/dog_collar.gd`). It was a stiff hoop on the neck, and its back was
4 cm inside Millie's shoulders as she stood and 13 cm as she looked up. Now it lies on
them: `DogBack` measures how far her trunk reaches, fur and all, and whatever part of the
hoop would be in there is pushed up the neck, so it leans as a real one does. The ring
runs round it to the side the leash pulls from, and the drawn leash lies over her back,
never through it (`DogBody.wear_leash`). `tests/unit/test_dog_collar.gd` turns every dog's
neck every way.

## Eyes

`DogEye` (`view/dog_eye.gd`). Millie's are amber under black lids. The
others' are mostly iris, wet (the human's and Tofu's eye shader), turned out
to the sides, with lids in their own coat and a dark rim. They blink, narrow
and widen with a feeling, and get to a look before the head does.

## Fur

`loft` takes how long the hair is at each point and which way it is combed.
It lays up to 18 thin shells over the skin in the same mesh, so fur costs
triangles (about 180,000 on Millie) and no draw calls, and
`view/shaders/fur.gdshader` cuts them into strands that thin toward the tip.
Far off, where hairs are smaller than a pixel, only locks are drawn, so a
coat does not shimmer. Fur is kept out of the shadow passes: a bare skin
casts for it. As a dog gets smaller on screen her mesh drops to every other
shell, then every fourth on a coarser skin, then none.

- No hair within reach of an eye, and the collar is sized to go over the
  fur: both are tests (`tests/unit/test_character_animation.gd`).
- The web renderer takes colors as they are; the shader checks
  `OUTPUT_IS_SRGB` before converting them.

## Movement

`DogBody` (`view/dog_body.gd`) is given a speed, a leash pull, a turn and an
act each frame and blends toward the pose they ask for. Paws are placed on
the ground and the legs bent to reach them; the stride advances with the
distance drawn, so paws do not slide at any frame rate. Tail and ears follow
on springs. A stride eases in and out, and her head turns on a spring that
gathers speed and slows down (`EaseSpring`): nothing jumps. Poses: stand, trot, gallop, brace, pull, sniff, dig, mark, a
leap (`air`), low under furniture or herding (`low`), and a sit after 5 s
of nothing.

## Tofu

`CatBody` (`view/cat_body.gd`), from Santtu's photos and videos, which stay
out of the repo. Sculpted by `tools/sculpt/cat.py` into
`view/models/tofu.glb`; each furry piece says in its UVs how long its hair is
and which way it lies, and `SkinMesh.fleece` grows it.

- **Face.** A short muzzle and wide cheeks (a long wedge is a dog). Eyes sunk
  four fifths into the face, their lids cut to an almond with a dark rim
  drawn toward the ears, and pupils that point ahead even though the eyes
  turn out. A line down from the nose to a shallow w whose ends turn up.
- **Coat.** White below. Charcoal crown and ears, ginger round the eyes, a
  thin blaze that opens over the muzzle; ginger back with charcoal down the
  spine and a ragged edge; a gray smudge on each thigh; a bushy ringed tail,
  nearly black at the tip. A pink harness with black piping, and a tag.
- **Poses** (0 to 1, mixed): `wary` (ears flat, pupils wide, tail lashing),
  `wash`, `reach` (a paw at something breakable) and `asleep`: curled up, a
  second sculpt that takes over halfway, where both are low.
- Her eyes go first, then her head, then the rest of her.

`Tofu` (`view/tofu.gd`) puts her on one bench in each barri that has any,
the same one every time, asleep. A dog within 6 m wakes her. She watches it
for as long as it is within 9 m, turning no further than her backrest lets
her, flattens her ears under 2.2 m, washes once it has gone, and goes back to
sleep. She never leaves and nothing in the sim knows her. Tests:
`tests/unit/test_ambient_life.gd`.
