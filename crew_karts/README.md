# Crew karts

Copy the whole `crew_karts` folder into the root of your Godot project (made and tested with 4.4.1).
Keep the folder name and place, because the scenes point to `res://crew_karts/...`.

Only want the models? Take the three `.glb` files from `models/`. They work on their own.

## Quick start

Drag `bird_kart.tscn`, `monkey_kart.tscn` or `banana_kart.tscn` under your own CharacterBody3D.
They hold looks, animation and effects. Driving physics and collision are yours.
The scene needs one DirectionalLight3D, since the toon shader ignores ambient light.

    @onready var kart: CrewKart = $BirdKart

    func _physics_process(delta):
        kart.drive(steer, speed / top_speed)   # steer: 1 = left, -1 = right

    kart.drift(true)         # trail from the rear wheels, false to stop
    kart.boost(1.2)          # seconds
    kart.special()           # emits special_hit when it lands
    kart.hit()               # spin out
    kart.win()
    other.freeze_photo(1.6)  # caught by the bird's selfie: frozen, black and white

The nose points along **+Z**. If your body drives along -Z, turn the kart by 180 degrees around Y.
Karts are about 5 to 6 units long and 3.5 to 4 wide. Scale the scene root to fit your world.

## Animations (same names on all three)

| Clip | Loops | Seconds |
|---|---|---|
| Idle, Drive, SteerL, SteerR | yes | 6 |
| Boost | yes | bird 4, others 1 |
| Special | no | bird 2.1, monkey 2.75, banana 2 |
| Hit | no | 1.5 |
| Win | yes | bird 4, others 6 |

`Special` lands at 1.0 s (bird, monkey) and 1.25 s (banana, the big punch).

## Parts you can move yourself

`WheelFL/FR/RL/RR` spin around X, `SteerFL/FR` turn the front wheels around Y, `Chassis` leans.
Monkey: `TankWater` scale.y is the fill level of the tear tank, 0 to 1, a ready-made boost meter.
The clips move these too, so delete those tracks if you want code to control a part.
