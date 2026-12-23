# Odd Racer

A silly kart racer made with Godot 4.4: a selfie bird, a crying monkey, a boxing banana and four odd tracks.

Open `project.godot` in Godot 4.4.1 or newer and press F5.

## Playing

| | Keyboard | Gamepad |
|---|---|---|
| Drive and steer | WASD or arrows | A or RT, left stick |
| Brake, reverse | S or down | B or LT |
| Hop and drift, stunt in the air | Space or Shift | RB |
| Use item | E or Enter | X |
| Special | Q or Ctrl | Y |
| Look back (hold while throwing a balloon to throw it backwards) | R | LB |
| Pause | Esc or P | Start |

On a phone the kart accelerates by itself. Slide your left thumb to steer, use the buttons on the right for the rest.
It works upright and sideways, with lighter graphics (`Game.lite`). Touching the screen or pressing a key switches the controls.

- **Drift**: hold through a corner. Sparks turn blue, orange, pink. Let go for a bigger boost each time.
- **Flying start**: press gas on the last beat of the countdown.
- **Slipstream**: stay right behind another kart for a second.
- **Stunts**: press drift in the air, again for more. Steer for a roll. Hoops behind ramps give a boost.
- **Golden trophies**: three on every track. Find all twelve for a golden kart.
- **Special**: fill the meter with coins, drifts and boxes. Photobomb, Meltdown or Knockout.

Modes: Sock Cup (four races for points), Quick race, Time trial (your best run drives along as a ghost). Three levels of rivals.

## Where things are

- `game/`: scripts. `racer.gd` is the driving, `brain.gd` the computer drivers, `thing.gd` the items on the road,
  `race.gd` the rules and camera, `track.gd` builds a track from its path, `hud.gd` and `menu.gd` the screens.
- `tracks/`: one scene per track. Move the points of the `Road` path to change the layout, or change the colours,
  plants, pads and ramps in the Inspector. The road, landscape and walls are rebuilt when the race starts.
- `crew_karts/`, `crew_decor/`, `crew_items/`: the artwork, unchanged.
- `tools/`: Python scripts that made the tracks, sounds, songs and rival paint jobs. `make_tracks.py` overwrites `tracks/`.
- `tests/`: `simulate.gd` drives a whole race without a window, `play_cup.gd` plays a cup with simulated keys,
  `pickups.gd` checks that you get items behind the pack, `extras.gd` checks trophies, hoops, cones and the ghost, `check_export.sh` checks that an export kept every track setting.

New track: copy a scene in `tracks/`, edit it, and add it to `TRACKS` in `game/game.gd`.
On slow machines the game lowers its own graphics (see `_go_easy` in `race.gd`).
Balance: speeds at the top of `racer.gd`, item odds at the top of `race.gd`.

Looks: every track has its own sky, far hills, weather, glow, road and rainbow or big wheel in the Inspector.
`weather.gd` is the snow and petals, `wildlife.gd` the birds, `ribbon.gd` the drift trails.

## Exporting

Presets for Web, Windows and Linux are ready under Project > Export.
`tools/pack_web.py` turns the web export into smaller pieces for hosts with a file size limit.
