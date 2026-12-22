# The dog's body (and the cat's)

Backlog 55. Millie as Santtu's photos and clips of the real one show her,
built and posed by code; the other four breeds on the same frame; and Tofu,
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
  a red collar with a grey lining and a yellow tag. A second player's
  collar is turquoise.
- **PoLR 1's others**, in its colors and collars (decision 39): Pipa, a
  brindled galgo with a deep chest and a drawn-up belly; Duna, a rust and
  white podenco; Mochi, a chocolate French bulldog, all chest and bat ears;
  Bruna, a slate gos d'atura, the shaggiest; Tito, a sand chihuahua, 0.6 of
  Millie's size; Perla, a white ratonero in a black saddle with tan cheeks.
- **Pep and Lola**, shared with Leash Party: a corgi with a white ruff,
  belly and socks, and a curly bichon.
- **The leash ends at the collar as drawn** (`DogBody.collar_at`), at any
  size and in any pose. The sim's clip is the same for every dog.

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
on springs. Poses: stand, trot, gallop, brace, pull, sniff, dig, mark, a
leap (`air`), low under furniture or herding (`low`), and a sit after 5 s
of nothing.

## Tofu

`CatBody` (`view/cat_body.gd`) sculpts her sitting: white with ginger and
grey over the top, a ringed tail, green-yellow eyes, a pink harness.
`Tofu` (`view/tofu.gd`) puts her on one bench in each barri that has any,
the same one every time. She watches a dog within 9 m, flattens her ears
within 2.2 m, and washes when nobody is about.
