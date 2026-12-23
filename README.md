# Godo3d

3D survival-horror game set in an abandoned hospital, made with Godot 4.8.
The design sheets are in `docs/sketches/`. All of them share one origin: the front doors.

## Grey-box

Open the project in Godot 4.8 and press F5. Built so far: Emergency (03), the hallway (04) and the lobby (01).
Purple doors lead to rooms that are not built yet.

| | Keyboard | Touch |
|---|---|---|
| Move, look | WASD or arrows, mouse | left side, right side |
| Use | E | USE |
| Run (hold) | Shift | RUN |
| Crouch | C or Ctrl | CROUCH |
| Flashlight | F | LIGHT |
| Flat light for checking sizes | L | WORK |
| See Lukas: from behind, from the front, back to his eyes | V | VIEW |

Heavy grid lines are 1 m apart. The top left corner shows your position in sheet
coordinates and the distance to whatever is straight ahead.

Every wall and prop is a `CSGBox3D`: select one in `scenes/rooms/` and drag its handles to resize it.

## Lukas

The player is Lukas, sheet `docs/sketches/characters/01_char_lukas.svg`: 1.78 m tall, 0.76 m wide, eyes at 1.66 m.
His model is `assets/characters/lukas/lukas.glb` (bones have Godot's humanoid names) with the animations
Idle, Walk, Run, CrouchIdle and CrouchWalk. It is built from the sheet's sizes by a script:

    python3 tools/build_lukas.py

That overwrites the `.glb`, so stop running it once you edit the model by hand, for example in Blender.

## Tests

`walk_opening.gd` walks the opening from the ambulance doors to the red gate on the lobby stairs.
`lukas.gd` checks his size, animations, feet and views.

    godot --headless --path . --import
    godot --headless --path . --fixed-fps 60 -s tests/walk_opening.gd
    godot --headless --path . --fixed-fps 60 -s tests/lukas.gd
