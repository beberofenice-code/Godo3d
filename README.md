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

## Dr. Jose

The first floor stalker, sheet `docs/sketches/characters/03_char_jose.svg`: 2.05 m tall, `scenes/characters/jose.tscn`.
He walks a round through the lobby and the hallway, and pushes doors open unless they are chained or locked.

- He sees your light up to 15 m ahead, or you without it up to 8 m. Crouching makes both 40 percent shorter.
- He hears running at 12 m, walking at 5 m, crouching at 1.5 m, and doors at 16 m.
- He hunts at 3.4 m/s. You run at 4.2 and walk at 2.4.
- The turnstiles and the triage booth's doorway are too narrow for him. If he cannot reach you, he gives up after a while.
- If the saw hits you, you wake up at the ambulance doors. Doors and items stay as they were.

`python3 tools/build_jose.py` builds his model and `python3 tools/build_sounds.py` his placeholder sounds. Both overwrite their files.
After moving walls or furniture, bake where he can walk again:

    godot --headless --path . -s tools/bake_navigation.gd

## Tests

`walk_opening.gd` walks the opening from the ambulance doors to the red gate on the lobby stairs.
`lukas.gd` checks his size, animations, feet and views.
`jose.gd` checks Dr. Jose. Its parts are `body`, `round`, `hunt`, `hide` and `sneak`.

    godot --headless --path . --import
    godot --headless --path . --fixed-fps 60 -s tests/walk_opening.gd
    godot --headless --path . --fixed-fps 60 -s tests/lukas.gd
    godot --headless --path . --fixed-fps 60 -s tests/jose.gd -- hunt
