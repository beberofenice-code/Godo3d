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

Heavy grid lines are 1 m apart. The top left corner shows your position in sheet
coordinates and the distance to whatever is straight ahead.

Every wall and prop is a `CSGBox3D`: select one in `scenes/rooms/` and drag its handles to resize it.

## Test

Walks the opening from the ambulance doors to the red gate on the lobby stairs:

    godot --headless --path . --import
    godot --headless --path . --fixed-fps 60 -s tests/walk_opening.gd
