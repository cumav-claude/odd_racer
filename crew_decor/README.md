# Crew decor

Copy the `crew_decor` folder into the root of your Godot project (made and tested with 4.4.1). Works alone.
Open `gallery.tscn` and press F6 to see everything. Plain models are in `models/`.

Drag any scene in. Loops start by themselves, each at a different moment, and sleep while off screen.
The scene needs one DirectionalLight3D. These are looks only: add a StaticBody3D where karts should bump.
Fronts point along +Z.

## Fill a landscape quickly

1. Add a **CrewScatter** node above your ground (Add Node, search the name). The ground needs a collision shape.
2. Drop scenes into `Scenes`, set `Count` and `Area`, and pick your track's Path3D as `Road` so it stays clear.
3. Press **Scatter**. Everything becomes normal nodes to move or delete. Change `Random Seed` for another layout.

**CrewMeadow** does the same with thousands of light grass and flower tufts. Leave `Scenes` empty there.
`Patchy` leaves open ground between the patches.

Tip: use a different mix of scenes for each part of the track, with free space between groups.

## What is inside

- **ground**: flower_patch, grass_tuft, pebbles, onion_patch, sleepy_rock (+ moss), mushroom_gang (+ blue), peeking_bush (+ pink)
- **plants**: beanie_tree (+ red, gold), lollipop_tree (+ blue, lemon, mint), sock_tree (+ autumn), boxing_cactus (+ purple), snail_shell_tree, fried_egg_flower, cloud_pine
- **trackside**: grandstand (+ blue), billboard_wow, billboard_cry_more, billboard_peel_out, tube_man (+ blue), loud_speaker, eye_lamp, sock_bunting, balloon_bunch, pillow_bale, rope_fence (10 units long)
- **landmarks**: crying_hill, sneaker_house (+ red, mint), burping_volcano (+ ice), shoebox_tunnel (22 units wide inside), tear_pond, sneaker_snail, beanie_balloon (+ red, pink), crying_cloud, floating_island, sleepy_sun

`pillow_bale` has a one-shot clip: `play("Squish")`.
