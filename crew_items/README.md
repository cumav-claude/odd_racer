# Crew items

Copy the `crew_items` folder into the root of your Godot project (made and tested with 4.4.1).
It works next to `crew_karts` or alone. Keep the name and place, the scenes point to `res://crew_items/...`.

Open `gallery.tscn` and press F6 to see everything in motion.
Only want the models? They are in `models/` as plain `.glb` files.

## Use

    var box: CrewProp = preload("res://crew_items/items/item_box.tscn").instantiate()
    add_child(box)                 # the looping clip starts by itself
    await box.play("Open")
    box.queue_free()

These scenes are looks and animation only. Add your own Area3D or body for collisions.
The scene needs one DirectionalLight3D, since the toon shader ignores ambient light.
Fronts point along **+Z**, like the karts.

## Items (with ideas for what they do)

| Scene | Idea | Loop | One-shot |
|---|---|---|---|
| item_box | gives a random item | Idle | Open |
| daisy_coin | collect for a little speed | Spin | Collect |
| banana_peel | drop it, others slip | Idle | Slip |
| tear_balloon | throw it, leaves a slippery puddle | Idle | Burst |
| boomerang_phone | flies out and back, photo-freezes rivals | Idle, Fly | Flash |
| homing_glove | hunts the kart in front | Fly | Punch |
| stinky_sock | sticks to a rival's screen | Idle, Throw | |
| party_horn | shockwave around you | Idle | Blow |
| rocket_sneaker | long boost | Idle, Burn | |
| beanie_shield | drops over your kart, blocks one hit | Idle | PopOn, Hit |
| angry_duck | waddles to first place and explodes | Waddle | Quack |
| onion_bomb | everyone nearby cries and sees blurry | Idle | Burst |

`beanie_shield` is about 1.8 units wide. Scale it by about 3.5 to cover a kart.

## Track pieces

| Scene | Loop | One-shot |
|---|---|---|
| start_lights | Sleep | Countdown: eyes open at 0, 1 and 2 s, start the race at 3 s |
| start_arch | | START on the front, FINISH on the back. Fits a 16 unit road |
| tongue_boost_pad | Lick | Boost. Drive over it from the mouth to the tip, along +Z |
| flipflop_ramp | | Wobble. Drive up from the heel, along +Z |
| grumpy_cone | Idle | Hit |
| tyre_stack | | Bump |
| pointing_sign, pointing_sign_left | Point | |
| finish_flag | Wave | |
| trophy | Dance | |
| podium | | |

## Scenery

daisy, banana_palm, bush_purple, bush_mint, bush_pink, giant_shoebox, sleepy_beanie_hill, cloud

## Pictures

- `icons/`: 256 px stickers of all twelve items, plus round portraits of the three drivers.
- `hud/`: item slot, boost meter (put `meter_fill` over `meter_frame`, same size, and use a TextureProgressBar),
  countdown, places 1st to 3rd, FINISH, FINAL LAP and WRONG WAY.
- `hud/LilitaOne.ttf` is the lettering font, free to use under the licence beside it.
