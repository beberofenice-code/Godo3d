# BetterToBeOut

3D survival-horror game set in an abandoned hospital, made with Godot 4.8.
The design sheets are in `docs/sketches/`. All of them share one origin: the front doors.

## Menus

Open the project in Godot 4.8 and press F5. The main menu leads to the map select, the character select, the loading screen and the hospital.
They follow the sheets `docs/sketches/ui/00` to `04_pause_menu` and are in `scenes/ui/`, with colors and fonts in `assets/menu/menu_theme.tres`.

- Main menu: the corridor on the right is live 3D, `scenes/ui/menu_corridor.tscn`.
- Map select: one card for each `.tres` in `maps/` that is listed in `maps` on `scenes/ui/map_select.tscn`. A locked map shows nothing of itself.
  The second map is planned for an update after the release, and its card says so.
  Waipu Hospital opens the grey-box, until its own first scene is built. Change `entry_scene_path` in `maps/waipu_hospital.tres` then.
- Character select: one card for each `.tres` in `characters/` that is listed in `characters` on `scenes/ui/character_select.tscn`.
  In the solo game Pedro and Jose are locked until it is finished as Lukas, and until they have a story: give them a `model_scene` then.
- Erol and Kent belong to no story. The player chooses the color of their hair, shirt, pants and shoes, and whether they wear a cap and glasses: `scripts/looks.gd` keeps it, `scripts/ui/look_panel.gd` changes it, on the character screen and in the co-op lobby (LOOK), and teammates see it. `python3 tools/build_friends.py` builds both; `assets/characters/dyed.gdshader` colors them.
  Their stories are planned for an update after the release. Until then their cards say "Coming in a future update" once the game is finished.
  The ending calls `Progress.finish()` before its clip begins. That is kept in `user://progress.cfg`, which NEW GAME does not touch.
  The meters and the faster repair are words only so far. Who was picked is in `GameSession.selected_character`.
- Loading: the bar is the loader's real progress. `tools/build_sounds.py` mixes Pedro's call from his recording, see Pedro below.
  When a line moves in it, change `line_times` on `scenes/ui/loading_screen.tscn` as well. Its import needs Compress Mode set to PCM, or the sound wave stays flat.
- Pause: the button in the top left corner, Escape, the phone's back button, a call or leaving the app. `scenes/ui/pause_menu.tscn` is part of the player.
  What it says about carried things is in `scripts/items.gd`; add a line there for each new item.
- Map: MAP in the pause menu, `scenes/ui/map_screen.tscn`. Four floors, an arrow where he is, green dots for teammates, a red ring at the next goal. On HARD the goal is not marked.
  The places of the goals are in `scripts/goal_places.gd`; add one there for each new step of `scripts/goals.gd`.
  After moving walls or furniture, run `godot --headless --path . -s tools/build_map.gd` again: it draws `assets/menu/map_*.png` out of what is solid in the level.
- Saving: coming within 2 m of a lit lantern saves by itself, nothing else does. A dark lantern saves nothing. To make another lantern save,
  give it a `save_name` and `save_floor`. The save holds who is played, the place, the items, the open doors and the taken things, by their path in the level,
  so moving or renaming a door in the scene tree makes old saves forget it. There is one save, `user://save.json`.
  With a save, CONTINUE takes the place of PLAY, and NEW GAME asks before it erases the save.
- Settings: opens from the main menu and the pause menu. Read a value with `Settings.value("haptics")`; the list is in `scripts/ui/settings.gd`.
  A node in the group `settings` gets `apply_settings()` after each change. Only APPLY & SAVE writes `user://settings.cfg`.
- Put every sound on the `SFX`, `Ambience` or `Music` bus, so a volume slider reaches it.
- Every button of a menu clicks (`Sounds.wire()` in `scripts/ui/menu_screen.gd`, the pause menu and the settings).

Escape or the phone's back button goes one screen back.

    godot --headless --path . --fixed-fps 60 -s tests/menus.gd
    godot --headless --path . --fixed-fps 60 -s tests/settings.gd
    godot --headless --path . --fixed-fps 60 -s tests/saving.gd

## Co-op

Up to three phones, on the same Wi-Fi or hotspot or over the internet, sheet `docs/sketches/ui/05_multiplayer_lobby_screen.svg`. CO-OP in the main menu opens the lobby and with it a room on this Wi-Fi. ONLINE moves the room to the internet, see below.

**The squad shares one hospital: doors, items, puzzles, machines, everything that hunts, and the ending are the same on every phone.** A match in Waipu is never saved, one in Craben is kept on the host's phone, see there. Neither touches the save of the solo game or what is unlocked.

- `scripts/net/network.gd` is the autoload `NetworkManager`: who is in, who plays whom, who is ready, and where everybody is. The host is peer 1 and decides. On the Wi-Fi it uses UDP port 8841.
  All calls go through this one node, because it is there on every phone while the hospital still loads. So there is no MultiplayerSpawner or MultiplayerSynchronizer as on the sheet.
- `scripts/net/room_code.gd`: the six characters are the host's local address, mixed up. No server is needed, and such a code only works on the same network. The numbers that are no address, 500 million of them, are rooms on the internet, so JOIN knows by the code alone where to go.
- `scripts/net/room_finder.gd`: the host calls out his room once a second on UDP port 8840, and JOIN lists what it hears. Some routers keep devices apart ("AP isolation"); then neither works, and a hotspot does.
- `scripts/net/team.gd` in the hospital sends the player's place 20 times a second and has a `Teammate` for each friend. He is shown 0.12 s late, so that he walks smoothly, and up to 0.5 s where the line is uneven (`scripts/net/track.gd`, for the monsters too). Nobody bumps into a teammate.
- `scripts/net/shared_world.gd` keeps the hospital the same everywhere. Ten times a second it looks at every door, gate, item and node with `shared_state()` or `save_state()`, and tells the others only what has changed. They take it over with `take_state()` or `take_open()`. Everything goes through the host, so all phones hear it in the same order, and two hands on one dial end up with the same answer.
  Things that happen, such as an elevator that starts, go out with `SharedWorld.order(node, method, args)`; the node lists what may be called in `ORDERS`.
- The bag belongs to the squad, except spare batteries. All have the same answers to the puzzles, because the host rolls the number of the night.
- The last lever in the boiler room, the first bite of the saw, and the ambulance wait until everybody who can walk is there.
- `scripts/net/shared_hunters.gd`: Dr. Jose, the night nurse and the stalker each run on one phone at a time, that of the player they are after. There the code of the solo game sees, thinks and strikes, so nobody is caught by something his own screen shows elsewhere. The other phones show it as a `puppet`. When one of them finds its own player before its eyes, it asks for it, and gets it unless it is busy with somebody else.
  The morgue visitor only comes for whoever took the key; the others hear the feet.
- `scripts/net/rescue.gd`: whoever is caught goes down and bleeds for 45 s. A teammate within 1.8 m holds INTERACT for 3.5 s (Jose 2 s) and helps him up. The clock stands still meanwhile, and letting go starts over. Out of time he watches the others until one of them comes to a lit lantern. With everybody down, all wake at the last lantern the squad has reached, and what they have done stays done.
- `scripts/net/pings.gd` and `scripts/ui/squad_hud.gd`, sheet `docs/sketches/ui/06_multiplayer_coop_hud_overlay.svg`: PING (Q) marks what is straight ahead for 6 s, twice at once means THREAT. The overlay has a row for each teammate, names over their heads, a cross over whoever is down, and the ring while somebody is helped up.
- **Nothing in the game reaches the internet by itself.** Only ONLINE in the co-op lobby does, and typing the code of an online room. The story needs no connection at all. Android wants the internet permission either way, because it covers the local network too.
- `scripts/survivor_body.gd` is the body of a survivor, for the player himself and for teammates. In co-op all three can be picked: `body_scene` in `characters/*.tres`. `tools/build_surgeon.py` builds Jose as a survivor, `tools/human.py` is what the bodies share.
- Phones need the same version of the game, test build number included.
- The menu does not stop a match. When the host leaves, it ends for everybody; when a guest leaves, the others go on.

## Talking to each other

In co-op the MIC button, under PAUSE and on the own picture in the lobby, switches the microphone of this phone on and off. Nobody has to hold anything: with it on, whatever he says goes to the others. It is off in every new room, outside a room, and while the game is in the background. Android asks for the permission at the first tap, not before. A sign beside a teammate's row, and on his picture in the lobby, shows that his microphone is on, with waves while he speaks. The music gets quieter then.

- `scripts/net/voice.gd` cuts what the microphone hears into blocks of 60 ms and sends them only while somebody speaks. A block that gets lost is not sent again. Where they come unevenly, the next sentences get a longer head start.
- `scripts/net/microphone.gd`: on Android the game asks the phone itself (`AudioRecord` with the source for talks), because a phone that knows it is a talk takes out what its own speaker plays. If no sound comes that way, it takes the engine's, which cannot do that. The start diary says which one it was.
- `scripts/net/speech_gate.gd` says when somebody speaks. It learns how much the room hums, and how much of what the phone plays comes back into its microphone and after what time. So a friend does not hear himself, even on a phone that does not take out its own sounds. There, whoever wants to talk over a loud speaker has to be louder than it. Earphones are better.
- `scripts/net/voice_code.gd` packs 12000 samples a second with the sound code the engine has anyway (QOA): 5 kB a second while somebody speaks, and next to nothing while he is silent. When two talk in turns for an hour that is some 20 MB for each phone.
- Voices go the way everything else goes: on the Wi-Fi between the phones, online through the server, which keeps nothing. In the tests they arrive 0.25 s after they were spoken on the Wi-Fi and 0.5 s over a mobile line. Real phones add what their microphone and speaker need.
- Before the release: the privacy policy has to name the microphone, and for players who do not know each other Google wants a way to block and report somebody.

`tests/voice.gd` checks all that on one phone, its parts are `packing`, `gate`, `knocks`, `mic`, `silent`, `away`, `hud` and `lobby`. `tests/coop.gd -- voice` lets three copies of the game talk and compares what they hear with what was said.

## Co-op over the internet

Phones cannot reach each other over the internet, so each of them calls a small server, which passes on what they say. It is in `relay/`, a small Cloudflare Worker with one Durable Object for each room. It knows nothing of the game, stores nothing, and the phones never learn each other's address. Its address is `application/config/online_server` in `project.godot`.

- `scripts/net/online_peer.gd` is the line to it, for Godot a `MultiplayerPeer` like the one on the Wi-Fi. So everything above works the same way. How the two talk is written at the top of `relay/src/index.js`.
- **Whatever is said goes out at the end of the same frame**, all of it as one message, because the server is paid by the message. The monsters a phone keeps go out together with the place of its player, and while he talks, both go out with the blocks of his voice. In the tests, with 28 frames a second and a line like a good mobile one, the ping is 100 ms.
- **A line that is cut or hangs comes back by itself**, and whatever has to arrive is sent once more, each thing once and in order. Without an answer for 0.8 s the phone calls the server a second time, while the old line stays open, and goes on with whichever answers. So a change from Wi-Fi to mobile data stops the others for about a second, and nobody is told. If the phone has no network at all in between, it tries four times a second and is back 0.3 s after the network. After 3 s without any line he reads that his connection is gone, and the others read it 1.5 s after they have heard the last of him, or after 6 s if his phone did not close the line. The test builds count the new lines beside the ping.
- The host may leave the game to send the code to his friend; his room waits 5 minutes for him, as long as his phone keeps the line open. If the phone closes it and nobody else is in the room, Cloudflare forgets the room after about a minute, and a friend who types the code then finds nothing. As soon as the host is back, it is there again under the same code. During a match a phone may be gone for 30 s, while the hospital loads for 60 s (`Network.comes_back`). The others read who is missing, and the host takes over the monsters of that phone.
- The room lives in the memory of the server only. Now and then Cloudflare starts its machines anew: then a match that is on ends, as if the host had left. The upload of a new version waits until the open rooms are over, for 4 hours at most (`code_update_strategy` in `relay/wrangler.jsonc`), but Cloudflare does not promise that.
- Where a line is jammed, places and steps are left out, so that nobody is shown where he was seconds ago.
- The ping is measured from phone to phone, and in the test builds it stands beside the FPS during a match.
- A match sends about 20 small messages a second from each phone, some 27 MB an hour. Voices come on top of that, but cost no messages of their own.
- What it costs: on Cloudflare's free plan 100,000 requests a day, and 20 messages count as one. That is some 13 hours of play a day for two. The time that rooms are open counts as well, 28 hours a day for all of them together. So an empty room ends itself after 20 s, even if a phone fell asleep and never hung up. Beyond the limits nobody gets in until the next day, and nothing is charged. Before the release: a paid plan if many play, and a privacy policy that names the server.

The server is online since December 2026 as the Worker `bettertobeout-rooms`. To bring a change online: `cd relay && npx wrangler deploy`. If the address it prints is another one, write that into `project.godot`, with `wss://` in front. To run it on this computer for the tests: `cd relay && npx wrangler dev --port 8787`.

`tests/online.sh` runs `tests/online.gd` against it, each part over a bad line of its own (`relay/bad_line.py`: slow, uneven, lost pieces, held up, dead, cut). Its parts are the line alone: `line`, `refused`, `order`, `dead`, `cut`, `slow`, `asleep`, `forgotten` and `jam`; then the game: `room`, `touch`, `typed`, `moves`, `away`, `takes_over`, `too_long`, `host_dies` and `traffic`. The parts of `tests/coop.gd` from `host` on also run this way with `ROOMS=ws://127.0.0.1:8787`, and `SLOW=0.7` gives them more time on a very bad line. With `ROOMS=wss://` and the address they try the real server.

    godot --headless --path . --fixed-fps 60 -s tests/coop.gd

The test starts more copies of the game by itself (`tests/coop_friend.gd`) and lets them join, load, walk and leave. To try it by hand, start the game on two computers; two on one computer cannot both open a room, so tap JOIN on the second.

## Craben Hospital, the second map

All four floors stand and can be walked through: its card among the maps, CRABEN HOSPITAL in the main menu, or Harry's card when a survivor is picked. Alone only Harry goes there, in co-op Harry, Erol and Kent. All 20 missions can be played, with Harry, the sleepless, the spills, the draggers, Dr. Clara and Brian. It is where the monsters of Waipu come from. The story is in `docs/story/craben_hospital.md`, the sheets are in `docs/sketches/craben/`: `00_overview`, one for each floor, `05_monsters` with Doc, Brian and Doctor Bella, `06_dr_clara` with the last boss, `07_missions` with the 20 missions, and `08_fighting` with Harry, the small monsters and the weapons.

- `tools/craben/plan.py` holds every room, door, thing, hiding place and weak wall in meters, with the axes of Waipu and the front doors at (0, 0). Change the hospital there, not on the sheets.
- `python3 tools/craben/check.py` proves that it can be built and played: no gaps, no blocked doors, every hiding place within reach, a way round on every floor for the player and for a monster up to 1.9 m wide.
- `python3 tools/craben/draw.py` runs the check and draws the five sheets. Both need numpy.
- `python3 tools/craben/monsters.py` `clara.py` and `foes.py` draw the sheets of the monsters.
- `tools/craben/missions.py` holds the 20 missions. `python3 tools/craben/missions.py` walks them on the plan with what the player has at that moment, checks that every key is found before its door, that everything is used and that Doc cannot get into the safe rooms, and writes `docs/story/craben_missions.md`. `draw_missions.py` does the same and draws the sheet. Each takes about 20 s.

The building in the game, `scenes/craben/craben.tscn`, is made straight from the plan:

- `tools/craben/dress.py` says how each room looks: walls, floors, which lamps burn, what lies about, and why a door does not open.
- `python3 tools/craben/textures.py` makes the pictures in `assets/craben` (about 40 s), `python3 tools/craben/map.py 1F` the map for the pause menu.
- `python3 tools/craben/floor.py 1F 64` (or `B1`, for the basement) builds the floor and works out its lamplight with `light.c` (needs gcc; about 3 minutes on 4 cores, 30 s with 10 in place of 64 for a try). All lamps but the failing tubes are worked out beforehand, so they cost a phone next to nothing.
- `godot --headless --path . --import`, then `godot --headless --path . -s tools/craben/build_floor.gd -- 1F` makes `scenes/craben/1F.scn` of it.
- `scripts/craben/craben.gd` is the level. It tells the HUD, the pause menu and the map about its own rooms (`GameSession.building`) and never touches the save of Waipu. It saves by itself after each step, as soon as nobody is after Harry, into a file of its own: `SaveGame.keep_apart()`. The menus ask whether to go on from there.
- `scripts/craben/sleepless.gd` (`scenes/characters/sleepless.tscn`) is the doctor who drank. He is a `Hunter`, but he throws Harry down in place of catching him, and he can be killed: a blow into the light in his chest counts twice. `life` says how much he takes. His body comes from `tools/build_sleepless.py`, Harry's from `tools/build_harry.py`.
- `scripts/craben/wounds.gd` counts Harry's wounds, draws the red edges and puts on bandages. The first doctor cannot kill him. After that the last wound does, and he starts again from the last save.
- `scripts/craben/films.gd` is mission 3: the three X-rays, `light_box_screen.gd` where they are put in order, the doctor in plaster and the four spills, `spill.gd` and `scenes/characters/spill.tscn`. `tools/build_spill.py` builds their model.
- `scripts/craben/guard_room.gd` is mission 4: the pharmacy, the guards' book, the lock (`keypad_screen.gd`), the revolver (`revolver.gd`), the alarm and the four who come.
- `scripts/craben/duty_room.gd` is mission 5: Dr. Clara (`clara.gd`) talks, heals and gives the key, the mirror (`mirror.gd`) shows who she is, the lights go out, and Brian (`brian.gd`, `scenes/characters/brian.tscn`) chases Harry to the south stairs. He is blind behind him, a shut door holds him 4.6 s, and shots only daze him. `tools/build_clara.py` builds her and Fiona, `tools/build_brian.py` him.
- `scripts/craben/archive.gd` is mission 6: the fire axe behind glass, the archive that only the axe opens, the file, and the three draggers under the shelves. `dragger.gd` (`scenes/characters/dragger.tscn`) is the patient without legs. He feels steps, crawls under shelves, and holds Harry by the leg until he is hit or it has cost a wound. Who is in the air is not caught. `tools/build_dragger.py` builds him.
- `scripts/craben/generator_room.gd` is mission 7: the fuse, the fuel tap and the crank (`crank.gd`, turned with INTERACT held), then ninety seconds with eight of them. The two small doors have a bolt on Harry's side (`DoubleDoor.holds_them`). After that the lamps burn on both floors.
- From mission 8 on each mission is a `CrabenPart` (`craben_part.gd`: its guests, where they come from, what can be used) and a node of its own in `craben.tscn`: `steam_room.gd` (8: three valves, the hair that holds doors, `hair.gd`), `brian_fight.gd` (9: `brian_boss.gd` only bleeds after `freezer.gd` has made him cold), `doc_chase.gd` (10: `doc.gd` comes through the wall, `wall_hole.gd`, and walks by later on), `lounge.gd` (11: the cups, locker 7, burning bottles, `flames.gd`), `nursery.gd` (12: the music box and the nurse; no monster comes in there), `icu.gd` (13: two strong ones, `orderly.gd`, and the paddles), `recovery.gd` (14: Bella, `bella.gd`, with six mouths) and `laboratory.gd` (15: the serum, two minutes at the machine).
- `scripts/craben/kettle.gd` is the cook who spits hot coffee (`hot_coffee.gd`) and bursts. `tools/build_craben_foes.py` makes the bodies of the kettle, the strong one, Doc and Bella, `tools/craben/build_late_props.gd` the things of missions 8 to 15.
- The last missions: `free_ward.gd` (16: the two gates, three waves in the men's ward, the beds that hold doors, `ward_patient.gd`), `director.gd` (17: the portraits, the safe with `keypad_screen.gd`, the shotgun), `chapel.gd` (18: the newspaper, the seven candles, the last of Dr. Clara), `sealed_room.gd` with `mother.gd` (19: the wristband, the last locker, the Mother in three parts) and `last_run.gd` (20: Doc through the bricks (`bricks.gd`), the bell, the pool with the serum, 95 seconds out of the building, the ambulance), then `closing.gd`.
- Two clips tell the rest, both with `scripts/craben/craben_clip.gd`, which shares `scripts/film_clip.gd` with October 1988: `opening_clip.gd` before a new game (the loading screen asks for it, so tests that start the hospital do not see it) and `ending_clip.gd` after the escape, three years later. `python3 tools/build_craben_clip.py` builds their people, `godot --headless --path . -s tools/build_craben_sets.gd` their places. Their voices are from ElevenLabs, the recordings are in `tools/voices/clips`, and `python3 tools/build_clip_voices.py` makes the sounds. Test: `tests/craben_clips.gd`.
- The shotgun is part of `revolver.gd`: the same button takes it as soon as somebody is near.
- `tools/craben/build_last_props.gd` makes the things of missions 16 to 20, `tools/build_mother.py` and `tools/build_clara.py` the bodies.
- Harry can hide in steel lockers and under beds, on all four floors: `scripts/craben/hiding.gd`. The places are in `hiding_places.gd`, which `python3 tools/craben/hiding.py` writes: it looks for free wall near each wish, away from doors, windows and furniture. Afterwards bake where the monsters walk and draw the maps (`map.py`, green marks).
- He can hide once nobody is chasing him, not from a boss and not while he has to hold out for a time (`CrabenPart.lets_hide`). One of them may come and listen. Who stands before it for more than 7.5 s goes elsewhere, so he can always get out again.
- `tests/craben_hide.gd` tries every place: room, way, hand, eyes, and that nobody finds him in there.
- **Co-op in Craben.** CHANGE MAP in the lobby opens the chooser (`scripts/ui/map_panel.gd`). A new map goes into `maps` of `map_select.tscn` and of `squad_lobby.tscn`; `tests/coop.gd -- screen` compares them. Every phone runs all the missions by itself, and `SharedWorld` is `scripted`:
  - What a player does goes to all with `SharedWorld.order(node, "method", args)`. What happens by itself, such as a timer or the last of them falling, only the host says, with `SharedWorld.agree(...)`. Both call it on every phone in the same order, so each such method begins with a look at the stage. What it changes in the bag counts once, so nothing in the bag may change after an `await`.
  - `CrabenPart.use()` and `spot()` do that by themselves: the host decides whether it can be used just now, then `by` says whose hand it was. What concerns only him, like a lock on the screen, is `alone`.
  - `scripts/net/shared_hunters.gd`, `scripted`: each of them runs on the phone of whoever he is after. `Craben.bring()` sends one after somebody, `hand()` gives one to somebody within an order, `act()` shows on the other phones what he does. Shots at somebody whom another phone has are passed on to it.
  - The places where the game saves are where the squad wakes when all are down (`LevelSave.of_squad`). The host's phone also writes it into `user://save_craben_hospital_squad.json`, with the belt, the gun and the lamp of each survivor (`Craben.keep_own`), so in the lobby CONTINUE goes on from there another day. `Network.start_match()` sends it to the friends. Whoever is new gets a gun like the host's, and if whoever had the axe stays away, the host has it. The ending deletes it.
  - The doors that shut out Brian and Doc, the sealed room and the ambulance wait for everybody who can walk.
  - `tests/coop_craben.gd` plays each mission with two copies of the game, `m6` to `m20` from a level where the ones before are done (`tests/craben_until.gd`).
- `tests/craben_late.gd` plays missions 8 to 15, each from a level where the ones before are done, and saves and loads after each.
- `tests/craben_end.gd` does the same for missions 16 to 20.
- `scripts/craben/power.gd` switches the power off and on, on both floors. The lamplight is painted into the building, so the shaders ask the global `craben_power`. It is dark from mission 5 to the end of mission 7.
- `tools/craben/build_stairs.gd` makes the two stairs that are open, `scenes/craben/stairs_a.scn` and `stairs_c.scn`. Run it after `build_floor.gd` and before `bake_navigation.gd`.
- `scripts/craben/craben_goals.gd` is the goal line with its hints, `craben_steps.gd` the tips of the first minutes. `scripts/goal_keeper.gd` is what they share with Waipu.
- `godot --headless --path . -s tools/craben/build_props.gd` makes the flashlight, the book, the bandage, the key, the films, the light box, the lock, the revolver, the bullets and what the basement needs, `tools/craben/bake_navigation.gd -- 1F` where the monsters can walk. Run that one again after `build_floor.gd`.
- `tests/craben.gd` walks into every room, uses every door from both sides and runs against the walls, on all four floors, and plays missions 1 to 7 on foot, with saving and dying. Run it again after each change of the plan.

## Bagakay, the third map

The town where Nicole lives, several years after Waipu: `docs/story/bagakay.md` has the story, the missions and what in them is only a proposal. A card among the maps and TOWN OF BAGAKAY in the main menu. It is played alone, as Harry, and saves in a file of its own.

- `python3 tools/bagakay/textures.py` paints the surfaces and the signs. `godot --headless --path . -s tools/bagakay/build_town.gd` builds the whole town, `scenes/bagakay/town.scn`, with the light worked out beforehand (about 20 s). The lamps of Main Street are not part of that: `lamplight()` in `daylight.gdshaderinc`, switched with `bagakay_lamps`. `masonry.gd` holds the walls, roofs, doors and the light.
- `tools/bagakay/bake_navigation.gd` after that: one map of ways for the infected, and one for Nicole, who is too tall for the doors of houses. `python3 tools/bagakay/map.py` draws the map for the pause menu.
- `tools/bagakay/build_props.gd` makes the things, `sounds.py` the sounds, `tools/build_bagakay_foes.py` and `tools/build_bagakay_people.py` the bodies. After the carpenter: `tools/bagakay/build_arm_lines.gd`, the black lines on his arm.
- `scripts/bagakay/bagakay.gd` is the level. Every mission is a `TownPart` with a node of its own: `streets.gd`, `store.gd`, `hardware.gd`, `school.gd`, `town_power.gd` (the generator, with `wires_screen.gd`), `eatery.gd`, `carpenter_arm.gd`, `houses.gd`, `park.gd`, `church.gd`, and `bagakay_hiding.gd` for the hiding places. Each says itself what comes next (`next_step()`), `bagakay_goals.gd` shows the first that has something to say.
- Missions 13 to 15: `health_center.gd` (the pots, the key, the torn page in `page_screen.gd`) and `nest.gd` (the trail, the knots that shut in the light, the strands, and the way back with the nurse: `Survivor.follow()`).
- Missions 16 to 18: `vaccine.gd`, with the ice box in `ice_screen.gd` and the large one in `overgrown.gd` (`tools/build_bagakay_foes.py brute`).
- Missions 19 to 21: `cure.gd`, with the glasses and the flame in `mix_screen.gd`. 23 and 24: `taken.gd`, with `night_driver.gd`. The driver's jeepney is a model of its own, `tools/bagakay/build_jeepney.gd`, because it drives away in the end. 28: `sick.gd`, between the barred doors and Nicole in `church.gd`. 30: `ride.gd`.
- The tower in the park: `tower.gd` with the ten minutes, `giant.gd` with the one that comes at the end. The tower itself is `_tower()` in `tools/bagakay/build_town.gd`, its rails stop only the player (layer 4), and `bake_navigation.gd` keeps ways above the ground only there. The giant is `python3 tools/build_bagakay_foes.py giant`. It walks on no navigation map, only round the tower, so nothing may stand 3.9 to 7 m from the middle of it. Tests: `tower`, `tower_waves`, `tower_breath`, `tower_save`, `giant`, `giant_falls`.
- `infected.gd` and `nicole.gd` are both a `Sleepless` of Craben. `doorbell.gd` rings behind him every 34 to 72 seconds, and the infected go there. Never more than four of them come at once.
- With a gun the touch buttons change (`TouchControls.WITH_GUN`, by a sketch of the maker of the game): FIRE, SCOPE, RELOAD, and three boxes for gun, blade and throwing. HIDE GUN on the left side (H on a keyboard) puts the weapon and all of these away until the next tap, `Fight.hide_or_show()`. `Fight.weapon` says what FIRE does. `Revolver._aim()` holds the scope and what helps the thumbs: it finds the nearest one when raised, follows, and turns slower over them.
- `stormglass.gd` is the lightning carbine of mission 1, a `Revolver` with a cell of thirty. `storm_effects.gd` holds its bolts, rings and splinters, made once and used again; `Infected.struck()` and `Nicole.struck()` say what it does to them. `tools/bagakay/build_stormglass.gd` builds the gun, its cell and its case.
- `story_clip.gd` is the story in two clips. Nicole's house as it was that evening comes from `tools/bagakay/build_clip_sets.gd`.
- **Co-op in Bagakay** works as in Craben. What both maps share is `scripts/net/squad_level.gd`: the squad's save, all down, who stands where, and who is hunted next.
  - `TownPart.spot()` and `use()` ask the host first, and then it is used on every phone. Decisions such as "all of them are broken" come from the host with `SharedWorld.agree()`. Clocks run on every phone, and the host says twice a second or so how they stand (`even()`, `be_even()`).
  - The people of the town (`survivor.gd`) stand on every phone by themselves. Only the nurse, who follows somebody, is put right by the host.
  - The Stormglass hits with `zapped()`: whoever has the monster takes the blow, and `how_it_falls()` tells the others that it turns to glass. `StormEffects` is one node of the level, and friends see each other's bolts.
  - The large one, the driver in the hood and the giant tell which animation they play (`Overgrown.POSES`). The giant always belongs to the host's phone: it goes for one after the other, and each phone looks whether its own player stands under an arm.
  - In the jeepney the match is over, and every phone goes on to the end by itself.
  - `tests/coop_bagakay.gd` plays the missions, the tower and the ride with two copies of the game, from a town where the parts before are done (`tests/bagakay_until.gd`).
- `tests/bagakay.gd` checks the things, the ways, the hiding places and the doorbell, and plays all the missions to the end.

## The quarantine shift

Sheet `docs/sketches/systems/07_acoustic_chute_shift_director.svg`, folder `scripts/shift/`. In the co-op lobby the host chooses between STORY and QUARANTINE SHIFT. A shift is a separate way to play: the locks of the story stand open, its things are gone, its puzzles are done, and nothing is saved. The story, alone or in co-op, does not change.

- `shift_roll.gd` holds the rules, without a scene. The host rolls a number of six digits, and every phone makes the same shift from it. The number is shown at the start and in the report.
- A: two of six fire doors are chained, one on each loop (`LOOPS`), so every room can still be reached. `chained_doors.gd` also takes the doorway out of the walk map, and Dr. Jose goes the other way round.
- B: two 30A fuses, a keycard and a code lie in four places: a morgue drawer (circuit B1 has to be off, magnets), the wire cage of the pharmacy, a nightstand in the ward and a tear in the padded cell (`shift_spot.gd`). The squad shares them.
- C: one of three ways out can be used. Beside each hangs a lock box for the four things (`shift_lock.gd`), and it needs its circuit.
  - `exit_ambulance.gd`, circuit 1F: a car battery from the third floor and a fuel can from the second. The lever in Emergency opens the bay gate, and Dr. Jose comes to Emergency.
  - `exit_drain.gd`, circuit B1: the pump drains the boiler room in 60 s and is heard at 24 m, and the veins creep over the platform. The corner by the tunnel stays free.
  - `exit_radio.gd`, circuit 3F: a call of 90 s from the viewing gallery. Three times the signal is lost, and somebody has to push the aerial plug back in, in the hall of the third floor. The loudspeaker there brings the stalker.
- D: `dice` rolls the places of the heavy things and the moments the signal is lost.
- Battery and fuel can are `haul.gd`: carried, he walks a quarter slower and cannot run. The chute takes them: they fall 1.8 s, land in the laundry room and are heard at 18 m, through the floors (`noise_director.gd`).
- Whoever is on his feet has to be there to leave. Who lies on the floor is left behind, see `scripts/ui/shift_report.gd`.
- Different from the sheet: the number has 6 digits instead of 64 bits, so it can be read out. The radio stands in the gallery, but the loudspeaker is in the hall, since the stalker does not fit into the gallery. Crouching is still heard at 1.5 m, not 2.5 m.

## Android test app

`tools/build_android.sh BetterToBeOut.apk` builds it with the `Android` preset in `export_presets.cfg`; what it needs is at its top. It runs on 64-bit phones with Android 7 or newer.

- A phone only installs an update signed with the same key, so keep the keystore the script makes. It is not in the project. For a store, make another key.
- Raise `version/code` in the preset for each app you hand out.
- Leave `editor/export/convert_text_resources_to_binary` off in the project settings. Switched on, the exported scenes lost their lists of texts and places in Godot 4.8, such as the choices on the settings screen.
- Icon and logo: sheet `docs/sketches/branding/app_icon_bettertobeout.svg`, drawn in `tools/brand_art.py`. After a change run `python3 tools/build_branding.py`: it makes the sheet, the wide logo beside it, `icon.svg` and all pictures in `assets/branding/`. The preset uses the adaptive layers, `splash.png` is shown while the game starts.

## Light on the phone

Phones draw with OpenGL, which Godot calls the Compatibility renderer. Judge light only there, with `--rendering-method gl_compatibility`: on a computer the project uses the Mobile renderer, and there lamps with shadows are darker.

- The flashlight (`scenes/player.tscn`) has a strength of 2.6 and fades slowly with distance (`spot_attenuation` 0.5), so that it reaches the end of a corridor without burning out a sheet of paper nearby. `scripts/lamp.gd` sets the strength each frame from that number, so change it in the scene.
- The mist (`scenes/props/mist.tscn`) has a strength of 0.04. More than that hides what is behind it.
- A `StandardMaterial3D` with alpha scissor gets no light from lamps in the Mobile renderer unless its `specular_mode` is Disabled. `tests/scenes.gd` checks that.

## Grey-box

To skip the menus, open `scenes/greybox.tscn` and press F6. Built so far: Emergency (03), the hallway (04), the X-ray booth and MRI (06), the lobby (01), the waiting room (02), the pharmacy (05) with its corridor, the second floor landing (01b), the patient ward (08b) with its corridor, room 204 (08), the third floor arrival (01c), the west wing corridors with their stair, the children's room (09), the isolation suite (10), the padded cell (11), the surgery suite (12), the chapel (13), the laundry room (15), the morgue (14) with the chute and the basement stair, and the boiler room (16) with the west elevator.

| | Keyboard | Touch |
|---|---|---|
| Move, look | WASD or arrows, mouse | left side, right side |
| Use | E | INTERACT, red when there is something |
| Mark something for the squad, in co-op | Q | PING, twice for a threat |
| Run (hold) | Shift | SPRINT |
| Crouch | C or Ctrl | CROUCH |
| Jump | Space | JUMP |
| Stab, swing or throw what is in his hand | left mouse button | ATTACK, only there while he has something |
| Aim, and throw when let go | hold the left mouse button | hold ATTACK, drag to turn |
| Throw at once | G | none |
| Flashlight | F | LIGHT / GEAR, tap |
| Change the lamp's battery | R | tap the battery's tile |
| Flat light for checking sizes | L | LIGHT / GEAR, hold |
| See Lukas: from behind, from the front, back to his eyes | V | none |

The HUD is `scenes/ui/mobile_hud.tscn`, from the sheet `docs/sketches/ui/04_hud_touch_controls.svg`. `scripts/touch_controls.gd` gives each finger one job.
The four tiles show what Lukas carries. A red bar marks the thing that fits what he looks at. It is used by itself. Tap a tile to read what it does.
Lukas can run for 8 s. Then he is out of breath: he only walks for 4 s, and Dr. Jose hears him at 7 m, even standing still or crouched.
Walking or resting brings it all back in 10 s. A thin line at the top left shows how much is left, and is red while he is out of breath.
The heart line shows danger, not health (`scripts/heart.gd`): 62 beats a minute when Lukas is alone, faster from 16 m to Dr. Jose on, faster still
when he listens or searches, and 148 in red when he hunts. It can be heard too. Other enemies only need the group `threats` and a `threat()` from 0 to 1.

The music follows that line too (`scripts/music.gd`, the autoload MusicManager with `scenes/music.tscn`):

| Song | When | From |
| --- | --- | --- |
| `menu` | all menus, but not while Pedro calls | Derelict Wards |
| `calm` | nothing is near | Deserted Wards |
| `near` | something is near or looks for him | Shrouded Breath |
| `chase` | it hunts him | Terrifying Pursuit |
| `ending` | in the morning after the clip, silent in the last picture, and again from the end card on into the main menu | Dawn After |

- How loud each one is, and how fast it comes and goes, stands at the top of `scripts/music.gd`. The AMBIENCE slider sets them all.
- The music goes down while a voice speaks (group `voices`), and further down at a puzzle. Outside there is only the wind.
- `calm` and `chase` do not go back to their beginning when they go round, see `loop_offset` in their `.import` files.
- The songs are made with Google Gemini. The originals are in `tools/music`. After a change there run `python3 tools/build_music.py`.
- **Before the game earns money:** check that songs from the Gemini app may be used in a game that is sold.

The lamp's battery lasts 10 minutes of light and is saved (`scripts/lamp.gd`). Off, it uses nothing. In the last minute the light fades and flickers.
Empty, it stays at a faint glow. Spares lie at six places, the `Batteries` in `scenes/greybox.tscn`: move or copy them in the editor.
They share one tile. Tap it, or press R, to change the battery. While the lamp is still good he keeps the spare.

Heavy grid lines are 1 m apart. The top left corner shows your position in sheet
coordinates and the distance to whatever is straight ahead.

Every wall and prop is a `CSGBox3D`: select one in `scenes/rooms/` and drag its handles to resize it.

### Lamps with shadows

Each lamp with shadows draws everything around it again, through floors and walls. So `scripts/lamp_keeper.gd` switches a lamp off while the player is where its light cannot be seen. Pedro's lantern stays on in the lobby, because it shines down the stairs.
A new lamp with shadows needs a line in `SEEN_FROM`, and a `shadow_caster_mask` with only the layers of its own room. `tests/lamps.gd` fails when the line is missing.

## Emergency

Sheet 03, `scenes/rooms/03_emergency.tscn`. The game begins here.

- `python3 tools/build_emergency_textures.py` makes the wall tiles, plaster, flooring, curtains and hazard stripes, `assets/textures/ed_*.png`.
- All curtains are one node with `assets/shaders/torn_curtain.gdshader`. They hide him from no one: they are not solid.
- Gurneys, carts and drip stands are drawn together, one node for each paint (`Props/AllSteel` and so on). Their solid parts are `Props/Gurney` and so on, so moving one of those does not move its picture.
- The broken vials before the second bay are loud (`scripts/noisy_floor.gd`): a step carries 15 m, crouched 6 m.
- The occluders in the walls, floor and ceiling keep the rooms behind them from being drawn. Without them the view to the west drew four times as many things.
- The left leaf of the quarantine doors swings into Emergency (`left_swings_back` in `scripts/double_door.gd`). In the hallway it would stand right before the door of the basement stair.

## Lobby

Sheet 01, `scenes/rooms/01_lobby.tscn`.

- `python3 tools/build_lobby_textures.py` makes the checkered floor, laminate, terrazzo, the shutter grille and the hospital map, `assets/textures/lb_*.png`. The rooms on the map are where they are in the game: when one moves, change the tool.
- What scripts move stays its own node: boards, front doors, card gates, `Reception/Shutter` with its `ShutterBar`, the three monitors.
- Like Emergency it has occluders, and so has the second floor landing, which is seen up the stairs.
- Pedro's lantern reaches down here. Its shadow has to stay the cube kind: the cheaper dual paraboloid lets the light through the ceiling.

## Main hallway

Sheet 04, `scenes/rooms/04_hallway.tscn`, from the lobby to Emergency.

- `python3 tools/build_hallway_textures.py` makes the worn stripe paint, the burst plaster and the wired glass, `assets/textures/hw_*.png`. Tiles, plaster and floor are those of Emergency.
- The gurneys and file boxes are solid as skins of faces (`ConcavePolygonShape3D`), like the stair rail in the lobby: Dr. Jose squeezes past here, and he hangs on the edges of a `BoxShape3D`.
- The middle lamp stutters now and then (`scripts/failing_tube.gd`). It is only a picture: nobody sees or hears better by it.

## Lukas

The player is Lukas, sheet `docs/sketches/characters/01_char_lukas.svg`: 1.78 m tall, 0.76 m wide, eyes at 1.66 m.
His model is `assets/characters/lukas/lukas.glb` (bones have Godot's humanoid names) with the animations
Idle, Walk, Run, CrouchIdle and CrouchWalk. It is built from the sheet's sizes by a script:

    python3 tools/build_lukas.py

That overwrites the `.glb`, so stop running it once you edit the model by hand, for example in Blender.

### His hands

He sees his own two hands (`scripts/hands.gd`, the node `Player/Head/Camera/Hands`): they swing with his steps, reach for what he uses, and hold what he fights with. Teammates see his whole body instead. The sleeves have the color of the survivor he plays.

- `godot --headless --path . -s tools/build_hands.gd` builds the hands, the watch, the knife, the pipe, the bottle and the dish. `POSES` and `MOVES` in the script are where the hands are and what they do.
- `assets/hands.gdshader` draws them without lamps of their own, so they cost a phone little: they are as bright as his flashlight. They are pressed flat toward the eye, so they never stick into a wall.
- They are gone while he is caught, hides or works at a puzzle.

### Jumping

A jump is 0.52 m high and costs a tenth of his breath. His landing is heard at 9 m. Out of breath, with his arms full, or held by a snare he stays down, and crouched he only stands up.

From furniture he gets only 0.14 m higher, so nothing in the hospital can be climbed and no gate can be passed. After 4 m on top of something, or on a stair, he jumps as from the floor.

## Fighting back

`scripts/arms.gd` has what he can fight with, and `scripts/fight.gd` how. Nothing kills them.

| | Near | Thrown | Breaks after |
| --- | --- | --- | --- |
| Iron pipe | 2.5 | 2.0 | 8 hits |
| Kitchen knife | 2.0 | 3.0 | 5 hits |
| Glass bottle | no | 2.0 | the first throw |
| Steel dish | no | 1.0 | never |

- Every hit staggers it for 1 to 2 s and knocks it back. Together they have to reach 5: then it runs off, and stays away 1.6 times as long as after a visit. On EASY it takes 3.5, on HARD 7.5. It gets over a tenth of a point each second.
- Where the story needs it, it does not run off. It is dazed for 4 s instead.
- What is thrown nearly at one of them hits it (9 degrees). A stab or a blow reaches everything before him.
- It makes noise. A bottle that breaks or a dish that falls carries 17 m, and whatever hears it goes there: that also leads them away.
- What does not break lies where it fell and can be taken again. He carries four things at most.
- `scripts/loose_things.gd` has the 28 places in `PLACES`. `godot --headless --path . --fixed-fps 60 -s tools/place_arms.gd` lists good places in every room, and with `-- check` it says whether the ones there are can be reached.
- In co-op a thing is gone for everybody once somebody has it, and every hit counts on the phone that keeps the monster.

### Doors that shut again

Every pair of doors he opens by hand can be shut again (`scripts/double_door.gd`), and so can the swing doors in the ward. Nobody sees through them, and what hunts him has to push them open first. With one of them nearer than 2 m it is too late. A door that was unlocked stays unlocked. What only a script opens, only a script shuts.

The same goes for the card gates on the lobby stairs, the pharmacy cage, the stair gate in the basement and the steel door of the boiler room (`scripts/gate.gd`), and for the glass door to the yard (`scripts/ambulance_doors.gd`). They never shut on him: in their swing he is told to step out of it. The gate to the third floor locks, as before. What stays open is what a scene needs open: the barricade of the west wing, the surgery and the morgue, and the bars on the third floor. When the veins come in mission 10, the steel door stands open.

`fight.gd` checks all of it. Its parts are `stab`, `swing`, `misses`, `enough`, `cornered`, `guard`, `thrown`, `bottle`, `belt`, `places`, `jump`, `perch`, `tired`, `touch`, `shut`, `keeps_out`, `late`, `gates`, `gates_kept`, `glass`, `trapped`, `swing_door`, `hands`, `saved`, `nurse` and `stalker`. In co-op it is `tests/coop.gd -- fight`.

### What is heard of it all

`scripts/sounds.gd` plays the short sounds of doors, locks, gates, card readers, levers, his boots, his jacket, the lamp and what he takes. `Sounds.at()` plays one at a place in the building, `Sounds.on()` one on himself. No scene needs a node for them. A door or gate that a save opens stays silent.

- His boots: about 1 step a second crouched, 2 walking, 3 running, in time with his head. They stay quieter than what hunts him. Teammates' boots are heard, too.
- A thing that only says something (`scripts/notice.gd`) and a note (`scripts/case_note.gd`) have a `sound` of their own.
- Most of them are mixed from free recordings by Kenney (CC0, also for a game that is sold): `tools/recordings/kenney`, mixed by `tools/build_sounds.py`.

`sounds.gd` checks them. Its parts are `steps`, `doors`, `locks`, `gates`, `hands`, `silent`, `mate` and `menus`.

## When they are there

Dr. Jose and the night nurse are away most of the time (`scripts/visit_director.gd`, the node `Visits` in both). The clock runs only while the player is on the first floor, or in the ward.

- AWAY: gone, unheard, nothing to bump into, and no work for the phone. 55 to 95 s for Dr. Jose, 40 to 70 s for the nurse. Running makes the time pass three times as fast, a loud door saves 10 s, but never under 20 s. A wrong answer in a puzzle brings Dr. Jose within 3 s.
- FRIGHT: the first visit, and 4 of 10 after that, never two in a row. It stands in the dark 2 to 4 m behind the player, where there is room for its body (`_fits`). When they turn round, there is a sting (`assets/sounds/fright.wav`), it lunges, the heart jumps, the lamp fails for a blink, and it is gone. It does no harm.
- SURVEY: it comes in where nobody looks, 9 m off or more, searches two places near the player and walks on. After 22 to 34 s it goes as soon as nobody sees it. This one hunts and catches. The nurse goes to bed 7 instead of searching.
- One fright in two, but never the first, is the other kind: the lamp flickers, somebody stands 7 to 13 m ahead, the lamp flickers again, and nobody is there.
- The story makes them worse: the times away go from 1.3 times as long in mission 1 to 0.65 in mission 10, the surveys from 0.75 to 1.3 times (`AWAY_GROWS`, `STAYS_GROWS`). The difficulty comes on top, see Goals and hints.
- When the player is in a hiding place, two surveys out of three lead right up to it. There they stop for 5 s, turn to it, breathe and listen, and go on. They do not find anybody (`Hunter.listen_at()`).
- Nobody comes during the tips of the first minute.
- The story still calls them at once: the generator, the lever in Emergency, the clang, the pager, the alarm in room 204, the third floor gate and the ending. They stay until that is over.
- In co-op whoever is on its floor gets it, and after a visit it is the next one's turn.
- In a test, `jose.visits.stay()` keeps him there. `tests/visits.gd` checks the visits, its parts are `away`, `fright`, `walks_off`, `survey`, `ward`, `noise`, `alarm`, `called`, `caught` and `often`, and `tests/coop.gd -- visits` checks them in co-op.

### Signs and small frights

While they are away, something small happens every 40 to 70 s (`scripts/haunts.gd`, the node `Haunts`), on the first floor and in the ward. In co-op it is each phone's own.

- Signs: a shadow walks past behind the glass of a door, wet footprints lead up to the player's back, a door that was shut creaks open. The door of room 204 opens before his eyes.
- Frights: a face at a door window, or a hand from under a bed. Never two in a row.
- Nothing happens while a monster is there, while his heart races, at a puzzle, in a hiding place or in the first minute.
- `godot --headless --path . -s tools/build_ghosts.gd` draws the pictures and the hand. All of it is flat pictures and one hand of 342 triangles, without a lamp or shadow, and the warm-up draws each once so that none of it stutters.
- `WINDOWS`, `BEDS` and `DOORS` in the script are the places. After moving one of them, change its line there.

### Caught

Who catches him is seen before it goes black (`scripts/catch_scene.gd`): Dr. Jose lifts him to his head lamp, the nurse lays her hands over his eyes, the stalker pulls him up to the ceiling. Something in the morgue has cold hands, and the veins grow over the picture. 1 to 1.5 s each. LESS HEAD BOB takes the shaking out. In co-op he falls down as before.

With a knife or a pipe on him he can tear himself loose from Dr. Jose, the nurse and the stalker, not in co-op. The scene stands still for up to 4.5 s, a ring fills with each tap anywhere on the screen (or E), and runs out again by itself. Three taps a second are enough on NORMAL. The weapon stays in the monster, which runs off or is dazed. It works once, and again after the next lantern (`Fight.may_break_free`). `tests/fight.gd` has the parts `break_free`, `too_slow` and `break_once`.

`tests/dread.gd` checks the scenes, the frights, the signs, the listening and the lockers. Its parts are `catch`, `cornered`, `black`, `far`, `listen`, `lockers`, `face`, `shadow`, `hand`, `prints`, `doors`, `quiet` and `turns`. The other tests run without signs and tips.

### Hiding places

`scripts/hiding_place.gd`: beds 3 and 9 in the ward, the console of the MRI, the gurney in bay 4 of Emergency, and three steel lockers (`scenes/props/locker.tscn`) in Emergency, the lobby and the hallway. He stands in a locker and looks out through the slits.
`godot --headless --path . -s tools/build_locker.gd` builds its meshes. After placing another one, bake where Dr. Jose can walk, and merge the rooms again.

## Dr. Jose

The first floor stalker, sheet `docs/sketches/characters/03_char_jose.svg`: 2.05 m tall, `scenes/characters/jose.tscn`.
He walks a round through the lobby and the hallway, and pushes doors open unless they are chained or locked.

- He sees your light up to 15 m ahead, or you without it up to 8 m. Crouching makes both 40 percent shorter.
- He hears running at 12 m, walking at 5 m, crouching at 1.5 m, and doors at 16 m.
- He walks at 2.7 m/s and hunts at 4.4. You run at 5.4, for 8 s at most, walk at 3.4 and crouch at 1.8, as on the sheet of the creature, `characters/04`. While he raises the saw he keeps up with somebody who walks, so only running, a door or a hiding place helps. The night nurse grabs the same way. Out of breath, you are heard at 7 m.
- The turnstiles and the triage booth's doorway are too narrow for him. If he cannot reach you, he gives up after a while.
- If the saw hits you, you go back to the last lantern that saved, and the level is again as it was then.
  Before the first save you wake up at the ambulance doors, and doors and items stay as they were.

`python3 tools/build_jose.py` builds his model and `python3 tools/build_sounds.py` the sounds for him, Pedro and the radio call. Both overwrite their files.
After moving walls or furniture, bake where he can walk again:

    godot --headless --path . -s tools/bake_navigation.gd

## Second floor landing and Pedro

The red gates on the lobby stairs open with the upper floors keycard. It lies in the cage in the pharmacy (05).
The card readers are dead until the generator in the boiler room (16) runs. From above, both gates open with a push (`scripts/gate.gd`).
Dr. Jose never goes past the gates, and neither sees nor hears you on the second floor.

Pedro is the night guard, sheet `docs/sketches/characters/02_char_pedro.svg`: 1.74 m tall, `scenes/characters/pedro.tscn`.
He stands at his desk with the lantern. Use him to talk. His lines are the `lines` list on his scene, with one recording each in `voices`.
His voice is Callum from ElevenLabs (model `eleven_v4`). The recordings are in `tools/voices/pedro`: lines 1 and 2, lines 4 and 3 in one take, and the radio call. After a change there run `python3 tools/build_sounds.py`.
The jaw follows the volume, so the import needs Compress Mode set to PCM.
**Before the game earns money:** these recordings were made on the free plan, which allows no commercial use and asks for credit (it is in CREDITS). Make them again on a paid plan first.
The same goes for the two tapes (`tools/voices/tapes`, the voices Lily and George) and for six sounds of the stalker (`tools/voices/stalker`).
His cap is its own part: turn `cap_on` off to hide it.

Once you have the third floor key the landing is dark: the lantern is out, Pedro is gone, and only his radio blinks on the desk.
That is the `dark` switch on `scenes/rooms/01b_landing.tscn`, which you can also tick in the editor and run.
The key hangs in the ward. The nurse is not built yet.

`python3 tools/build_pedro.py` builds his model and overwrites the `.glb`.

The look of the landing uses the tiles, plaster and floor of Emergency and the steps of the lobby.
What blocks the west wing doors (`Doors/Bookcase`, `BedFrame`, `Crate` and the planks) are solid bodies with their pictures as children, so that `scripts/landing.gd` can shove them aside whole.

## The ward and room 204

Sheet `docs/sketches/08b_patient_ward.svg`, `scenes/rooms/08b_ward.tscn`, floor at 4.0 m. A corridor leads from the landing to its doors, and on round its south side to room 204.

- The third floor key hangs in the nurses' station at the far end, in a glass case that mission 06 opens. Taking it puts out the light on the landing (`scripts/ward.gd`).
- Bed 7 is freshly made, and its call lamp blinks together with number 7 on the panel in the station.
- Beds 3 and 9 are hiding places. The lockers are cover for whoever crouches, the screens for whoever stands.
- The hatch of the laundry chute is jammed until the fall from the third floor clears it. Then it is another way down.
- The night nurse walks here and sees better in the moonlight, see below.

Room 204 is sheet `docs/sketches/08_standard_patient_room.svg`, `scenes/rooms/08_patient_room.tscn`. It is built around its own north-west corner, so more rooms are copies of it.

- The red light is the neon sign outside. Loose tiles by the windows creak and carry 15 m.
- With the generator running (see "The fuse box and the power of the ward") the heart monitor over bed A shows a flat line. The one over bed B shows a beating heart, though nobody lies there.
- Give the room a `ward` only where the mission is, as in `scenes/greybox.tscn`. In a copy without it both monitors are dark.
- The look of room 204 follows sheet 08: round bed frames, soft mattresses and pillows, a curtain in folds, steel cabinets, a wooden door with its number and a tiled bathroom with a cracked mirror. Added beyond the sheet: a wall bumper, reading lamps, call cords, oxygen hoses, blankets, slippers, dead flowers in a vase, a towel shelf and a medicine box, a dead ceiling light and loose papers.
- The look of the ward follows sheet 08b: a tiled lower wall under plaster, round iron beds with soft stained mattresses, wheeled screens in folds, lockers with vents and cards, a glazed nurses' station with a wooden counter and framed barred windows. Bed 7 stays the only clean one. Added beyond the sheet: number plates, bed cards, a wall bumper, a telephone and a desk lamp in the station, hand rails and a notice board in the corridor, dead ceiling lights, sagging tiles and loose papers.

### The night nurse

`scenes/characters/nurse.tscn` and `scripts/night_nurse.gd`, from sheets 08b, 01b and 01d. What it shares with Dr. Jose is in `scripts/hunter.gd`.

- When it comes, it hums and walks round the lockers at 0.8 m/s. At bed 7 it stops for 6 s with its back turned. Before the player has been in the ward it never comes.
- It sees 13 m in moonlight or by the player's own lamp, 2 m in the dark, and through the station's glass. The lockers cover a crouched player.
- It hears running and loud floors, not walking. When the humming stops, it has noticed something.
- It hunts at 3.8 m/s: faster than walking, slower than running. It stops at the ward doors.
- The alarm of mission 06 calls it to room 204 at 2 m/s, through closed doors. The bathroom there, with the lamp off, is out of its sight. Then it goes back to the ward.
- With the landing dark, the squeal of the third floor gate calls it too (`scripts/stair_gate.gd`, sheet 01b). It starts beside the ward doors, unseen, and is at the gate about 8 s later.
- From the stairs, hold USE for 1 s to lock the gate. The nurse stands at the bars, and its head follows the player up. Left open, it comes up as far as the half landing. The key opens the gate from both sides.
- Once the west doors are open and the lantern burns again, it stays in the ward.
- It has a walk map of its own, on navigation layer 2.

`python3 tools/build_nurse.py` builds the model. After moving walls or furniture, run `tools/bake_navigation.gd` again: it bakes both floors.

### Mission 06, the heart monitor

`scripts/heart_monitor.gd`, on `Bedside/MonitorB`. Its alarm keeps the key case in the nurses' station shut (`scripts/key_case.gd`).

- The order at the foot of bed B says how to read the pulse: 300 divided by the squares from one beat to the next.
- The IV chart in the nurses' station has the drops for each pulse. Pulse, trace and chart differ in every new game.
- Set pulse and drip, then END ALARM. Keys: 1 and 2 choose, A and D change, E ends the alarm, and Escape steps back.
- Wrong, and the alarm sounds and clears both. Dr. Jose does not hear it. The night nurse does, and comes.
- The trace is drawn by `assets/shaders/heart_trace.gdshaderinc`, the same in the room and in the puzzle.

From in here the camera skips the areas that cannot be seen (`NOT_FROM_THERE` in `scripts/lamp_keeper.gd`).
`python3 tools/build_ward_textures.py` draws the light of the windows and the ticking of the mattresses.

## Third floor arrival

Sheet `docs/sketches/01c_third_floor_arrival.svg`, `scenes/rooms/01c_third_floor.tscn`, floor at 8.0 m. The key gate on the landing leads up to it.

- The lever in the observation booth opens the sliding gate in the bars, and unlocks the surgery doors.
- Something then pushes at the surgery doors. The chair under the handles holds for 20 s (`HOLDS` in `scripts/third_floor.gd`), then they stand open. Nothing comes through.
- Pulled shut from the west side, the gate locks and the lever comes back up.
- The lantern past the bars saves the game.

The look uses the tiles, plaster and floor of Emergency, like the landing below it. The bars, the gate and the booth glass let light and sight through, so they hide nothing for the renderer; the walls and floors do (`Occluders`).
The chairs of the circle and the wedged chair are one scene, `scenes/props/therapy_chair.tscn`.

Surgery (12) is a purple wall for now.

## West wing and its stair

`scenes/rooms/04c_west_wing.tscn`, from the corridor kit on sheet 04 and the maps on sheets 01c, 09, 10, 11 and 13.

- Third floor: 10 m straight west from the open doors, then round the corner to the chapel. The padded cell is the first door on the left.
- The west stair, 3 x 5.4 m, runs from the third floor to the second only.
- Second floor: the stair comes out facing the isolation suite and its turning beacon. The children's room is on the left, the red doors to Pedro's floor on the right.
- The red doors can only be shoved open from the west side. That pushes the barricade away, and the lantern on Pedro's desk burns and saves again.

### The stalker

`scenes/characters/stalker.tscn`, `scripts/stalker.gd`, `scripts/menace_director.gd`, sheet `docs/sketches/characters/04_monster_symbiote_stalker.svg`.

When it is out, part C of the sheet (`MenaceDirector`):

- Retreat, 35 to 45 s: it is gone, and something moves in the pipes. The time runs out only while he is in the west wing, and he always has 12 s on the way in.
- Warning, 8 s: black drops fall in front of him, then along the way to the hole it will come out of. After 4 s his radio hisses. The first time a message says what that means, later only `[146.52 MHz · STATIC]`. These 8 s come before the 15 to 25 s of the sheet, not out of them.
- Stalk, 15 to 25 s: it comes out of a hole in the ceiling, 7 m or more from him and where he does not look. The nearer it is, the louder the radio. Half the times it stays on the ceiling. Or it does not come out at all, but lies on a wall, see below.
- Hunt: it has seen him. It ends after 8 s without seeing him (not while it hacks at the pews), or 25 s at the most. Then it goes to the nearest hole and is gone.
- A wrong answer at the rose in the chapel calls it. In the first 30 s of its retreat it only marks the spot, after that it comes at once.

How it hunts (`Stalker`):

- It sees a lamp at 15 m and somebody without one at 8 m, less if he crouches (4.8 m). It hears like Dr. Jose: running at 12 m, walking at 5 m.
- It hisses first, for 0.8 s. From the ceiling it then drops, in 0.5 s. It runs at 4.85 m/s: faster than a walk, slower than a run.
- Safe from it are the chapel as long as its pews hold, the padded cell (`REFUGES`, it waits at the door), the stairs down, and the far side of the sliding gate if it is shut. Through the open gate it follows, up to the surgery doors (`GateLink` in `scenes/greybox.tscn`).
- Caught, he wakes at the last lantern.
- From the sheet it does not yank doors open: no shut door stands on its ground, except the cell and the gate, and those are to keep it out.

The snares (`Snares` in `scripts/stalker.gd`):

- In a hunt it throws the three snares of its right arm at somebody who runs 3.5 to 7 m ahead, in its sight. They are up to 9 m long.
- The first come 1.5 s after the hunt began at the earliest, the next 6 s after the last.
- Its arm goes up for 0.45 s, with a creak, and it slows down for that. The snares fly to where he will be if he runs on the same way. Who turns, dodges, stops or gets round a corner is missed.
- Whoever they hit is held for 0.7 s at half his speed (`Player.snag()`), and his view jerks. That costs him about 1.3 m of his lead, so one hit alone never gets him caught.
- `tools/build_tar_patch.gd` makes them, `assets/characters/stalker/snares.gdshader` gives them their length and lets them wave.

The pews in the chapel (`State.SMASH`, `scripts/pew_barricade.gd`):

- If it has seen him run to the chapel and he is behind the pews, it hacks at them with its blade: three blows each time, one every 1.6 s. A noise in there does not make it do that.
- With each blow they shake, tilt and splinter, and he feels it. After the third and the sixth blow a message says how long they will hold.
- The ninth blow bursts them. That once it only screams at him and goes, because he has no other way out.
- From then on both can walk in and out, and the chapel is no refuge any more (`ChapelLink`, `AltarLinkWest` and `AltarLinkEast` in `scenes/greybox.tscn`). The blows are saved.

The ambush from the ceiling (`State.AMBUSH`):

- On the ceiling it does not hiss as long as he has not seen it. It creeps after him at 3 m/s, slower than he walks, so it only gets over him when he stops or crouches.
- Its head hangs above his, and for 3.6 s black drops fall in front of him. Then it drops, and lands 2.4 m in front of him.
- If he looks up (about 25 degrees), it hisses, and he has 1.3 s before it is down. The same if he runs. If he walks on out of sight, it gives up.

The camouflage (`On.FLAT`):

- Of its visits, 45 in 100 it lies flat on a wall for 40 to 60 s (`LIES`): never the first one, never two in a row, never with the third floor's circuit on. The warning comes as always, then the radio is silent, and only crackles from 6 m on.
- It comes and goes only where he does not look. `walls` in `scenes/greybox.tscn` are its seven places: flat, solid walls with nothing on them or before them.
- Flat, it is matte: the lamp finds no shine on it. Walking past is safe.
- It wakes when he runs past within 3 m, stands within 2 m for 1.2 s, keeps his lamp on it for 1.5 s within 4 m, or touches it.
- Then it swells for 0.8 s: it shines, its ribs and eyes light up, it hisses. Whoever is within 2 m after that is held for 0.7 s, at half his speed, and then the hunt begins.
- `tools/build_tar_patch.gd` makes the patch and the tendrils, `assets/characters/stalker/patch.gdshader` lets it swell.

Body and movement:

- `python3 tools/build_stalker.py` builds the model: 9,000 triangles, 66 bones, and seven takes, `Idle`, `Walk`, `Cling`, `Crawl`, `Chase`, `Strike` and `Lash`.
- Its head differs from the sheet, to stay clear of known comic characters: a torn bandage with a dim eye behind it, three slits on the other side, and staples.
- Its round (`patrol` in `scenes/greybox.tscn`) goes through the west corridors. `over_ceiling` says which places it goes to along the ceiling, `upright` where it walks standing, and `stops` where it waits 4 s. It crawls at 3 m/s and walks at 1.3 m/s.
- `holes` are the missing ceiling tiles, as points on the floor below. The first six are over the west wing (`west_holes`), and it comes out of those only.
- It climbs a flat, solid wall, no more than 2.6 m away and at least 1.1 m wide, under a ceiling of 2.7 m or more.
- The body stays on the floor, where the walk map is (`scenes/third_floor_navigation.res`, layer 3, `tools/bake_navigation.gd`). Up there only the model hangs, and nobody bumps into it.
- Tongue, snares and wisps swing (`SpringBoneSimulator3D`) while he is within 14 m. With nobody on the third floor it is gone.
- `assets/characters/stalker/flesh.gdshader` is the wet skin, `glow.gdshader` the ribs and eyes, which beat faster in a hunt. The sounds are placeholders from `tools/build_sounds.py`.

Both corridors and the stair have their finished look, from the tiles, plaster and floor of Emergency and the steps of the lobby. The green stripes lead to the stair only.
On the second floor the walls of the isolation suite and the children's room are covered with thin panels on the corridor side (in `SecondFloor`), so those rooms keep their own scenes unchanged.

## The children's room

Sheet `docs/sketches/09_pediatric_ward_room.svg`, `scenes/rooms/09_childrens_room.tscn`, at the west end of the second floor corridor.

- The door swings in and shuts by itself (`scripts/swing_door.gd`, which the airlock doors also use). Its glass is 0.35 to 1.05 m high: crouch to look through.
- The night lamp throws the shadow of the nursery mobile on the ceiling. Only the mobile and Lukas block that lamp. Nudge the crib and the shadow walks (`scripts/crib.gd`).
- The tray fills the gap between crib and bed. Rolling it aside is loud and is saved (`scripts/rolling_tray.gd`). A spare battery stands on the floor behind it. Afterwards a pair of shoes stands outside the door, seen only through the low glass, once.
- The chair rocks while you look elsewhere.
- The mural, `assets/textures/forest_mural.png`, is the one drawn on the sheet. The wall shows an aged copy, `mural_aged.png`. `tools/build_mural.py` makes it and the pinboard, `child_drawings.png`. The puzzle takes its animals from the clean one.
- The low glass has its own darker tint, or the shoes behind it cannot be seen.

### Mission 07, the lullaby

`scripts/cassette_player.gd`, on `Tray/Cassette`. It works with the tray in its place and rolled aside.

- The tape runs at the wrong speed. Turn the dial until the dots of the strobe stand still. Only then do the four notes stand on their lines, so it can be solved without sound.
- The chalk dots on the mural, 1 to 5, give each animal its note (`scripts/mural_marks.gd`). Press the four animals of the song in order.
- Speed, dots and song differ in every new game. Keys: A and D turn the dial, 1 to 5 press an animal, and Escape steps back.
- Wrong, and the tape screams and the shoes come back outside the door. They do no harm. Dr. Jose and the night nurse do not hear it.
- Right, and the sealed glass in the mural slides down (`scripts/mural_niche.gd`). The drawing behind it, from `tools/build_drawing.py`, puts the clue "count the rings" for mission 08 in the notebook.
- The red doors to the landing do not wait for this mission.

## The laundry room and the chute

Sheet `docs/sketches/15_laundry_chute_room.svg`, `scenes/rooms/15_laundry_room.tscn`, in the basement under the hallway, floor at -4 m.

- The chute really runs from the third floor to the basement, 12 m. The hatch in the first floor hallway takes him down once and snaps shut behind him. The fall from the third floor takes the jammed sheets along, and from then on all three hatches stay open (`scripts/laundry_room.gd`).
  The hallway hatch is stuck until the clang in the MRI (06) shakes it loose.
- On the first visit the west door, to the boilers, is the only way on.
- The lantern by the carts saves. Steps cross the hallway above for 20 s.
- Way out: east door, corridor, locked stair gate, up to the hallway by a door that only opens from the stair side. The gate's key is in the morgue, whose doors only open after the fall from the third floor. Before it, he could pass the boiler room by.
- The stair gate is at X 23.2 instead of 21, so that two flights fit and the stair ends at the hallway door of sheet 04.
- The loose cart rolls in front of the east door and back. Nothing down here hunts him yet.
- `assets/models/growth_west_door.res` on the west door comes from `tools/build_growth.gd`.
- The look follows sheet 15: board-marked concrete, one caged bulb, low steam pipes with valves, three washers, a riveted aluminum chute with sheets hanging into a stained pile, and full canvas carts. The shelf of folded linen, mop and bucket, breaker box, chute notice and stair handrails are not on the sheet. None of these additions is solid. Textures and cloth are `la_*` in `assets/textures` and `assets/models`.

## The morgue

Sheet `docs/sketches/14_basement_morgue.svg`, `scenes/rooms/14_morgue.tscn`, 14 x 10 m, at the end of the basement corridor.

- The doors are frozen shut until the fall down the chute from the third floor.
- The case log on the east wall says where the stair key is: on the toe tag in drawer 14 (`scripts/morgue.gd`).
- Taking the key kills the tubes, and somebody comes down the corridor (`scripts/morgue_visitor.gd`). Nobody sees it. There are bare feet on the tiles, the mist parts round them (`assets/shaders/morgue_mist.gdshader`), and the lamp goes weak within 5 m.
- Drawer 04, right below, hides him (`scripts/morgue_drawer.gd`). It searches for 15 s. The cold drives him out at 20 s. Out too early, it stops and listens, then comes back.
- Caught, he is back at the last lantern, without the key. If he reaches the laundry or the stair he has got away.
- Afterwards drawer 14 is empty, and prints of bare feet lead to the doors. One weak tube burns.
- The bone saw on the tray can be taken. It is the first step of mission 10.
- The look follows the sheet: cold green tiles, a stone floor, steel drawer fronts with brass numbers, frost and icicles, two porcelain tables that drain into the floor, the organ scale, and a trolley with instruments. The textures are `assets/textures/mo_*.png`, the shaped pieces `assets/models/mo_*.res`. The tubes and the lamp of drawer 10 stay CSG boxes, because the scripts change their material.

Mission 10, step 1, the west door (`scripts/west_door.gd`, `tests/saw.gd`):

- With the saw, holding USE for 6 s cuts the growth off the laundry's west door. Letting go keeps what is cut, and so does the save.
- Then the growth in the corridor withers in 4 s, and the way to the boiler room is open for good (`cut` in `scripts/boiler_room.gd`).
- The saw is empty after that (`bone_saw_empty`).
- The sounds `saw_loop` and `saw_dies` come from `tools/build_sounds.py`.

Mission 10, step 2, the breaker board (`scripts/saw_charger.gd`, `scripts/breaker_lever.gd`):

- The charger is on the shelf left of the board. The empty saw is full again after 20 s, and he need not wait there.
- With the full saw, holding USE for 3 s cuts lever 1F or 3F free. This takes nothing from the battery: the 40 s for the lobby stay whole.
- When both are free the veins beat harder. 1F does not hold as long as 3F is overgrown.
- `scenes/props/saw_cut.tscn` is the cut itself, on the west door and on both levers. `scenes/props/bone_saw.tscn` is the saw.
- `growth_lever_1f.res` and `growth_lever_3f.res` come from `tools/build_growth.gd`.

Mission 10, step 3, the run (`scripts/vein_crawl.gd`):

- With both levers free, B1 and 1F together wake the central boiler. The veins crawl out of the furnace and over all catwalks.
- After about 6 s they cut off the straight way, and only the north loop is left. After about 10 s they are at the bulkhead door.
- Standing in them for 0.4 s, he is caught and wakes up at the last lantern, which is the one in the laundry.
- Once he is through, the door slams and the boiler room stays shut for good. Nothing in it is needed after that.
- The ways the veins take are `WAYS` in the script. `growth_crawl.res` is made from them, so run `tools/build_growth.gd` again after changing them.

Mission 10, step 4, the ride (`scripts/elevator.gd`, `scripts/circuit_lights.gd`):

- Once he is out of the boiler room, the lantern in the car burns. It saves when he comes near, and once more in the lobby before the doors open. A game continued from there starts in the car.
- With B1 and 1F on, the car goes to the lobby and back down as often as he likes.
- Circuit 1F lights the ceiling tubes in the lobby. They catch one after the other when he arrives by car. The last one never stops flickering.
-

Mission 10, step 5, the tone (`scripts/mri_tuner.gd`, `scripts/front_doors.gd`, `tests/tone.gd`). The sheet gives the dials and the frequency. What the tone does is our own.

- Once he is out of the boiler room, the growth holds the boards of the front doors too.
- The console of the MRI hangs on circuit 1F. FREQUENCY and AMPLITUDE bring his wave onto the dashed one. The note in drawer 10 names the frequency. The way back to it is shut by then, so the wave and MATCH are enough to solve it.
- MATCH follows the sheet: a whole Hz off costs 14 percent. SEND needs 96. The amplitude is 0.30 to 0.85, and night 2196 gives 0.82.
- Wrong, and the magnet howls. Dr. Jose hears it.
- Right, and for 60 s the growth lets go of the boards, and Dr. Jose and the night nurse sleep where they stand (`Hunter.sleep`). He can squeeze past them. The last 10 s the tone sinks and wavers. After it they need 3 s to come round.
- It can be sent as often as he likes. A save keeps the dials, not the tone.
- Keys: A and D turn the frequency, W and S the amplitude, E sends, Escape steps back.

Mission 10, step 6, the ending (sheet 01d, `scripts/way_out.gd`, `scripts/front_doors.gd`, `tests/way_out.gd`). One clock drives it: the seconds the saw has run, 40 on a full battery.

- Hold USE at the front doors. Five boards, 6 s each. Every start costs 0.4 s of battery on top. Let go, and the cut stays.
- First bite: both side doors slam for good, and the tone no longer runs out. On the sheet they lock when he leaves the car, but he has to reach the MRI first.
- 6 s: the monitors show CASE 14. 12 s: the elevator falls, with its lantern. 18 s: the east card gate opens and the night nurse comes down. 24 s: the shutter of the desk falls.
- The saw drowns the tone, so the nurse walks only while it runs, 0.8 m/s, and then needs 3 s in the turnstile. With an empty battery it walks on. If he leaves the doors it follows him.
- Caught: back to the lantern in the car, with a full saw and five boards. Nothing of the ending is saved.
- The doors need three patients, see below. With the third board an engine and a horn are heard outside.
- Outside (`scripts/exterior.gd`, `scenes/rooms/00_exterior.tscn`, sheet 00) Pedro stands beside the ambulance (`scripts/rescue_ambulance.gd`), its back to the doors. If somebody of a squad plays Pedro, only the voice of a driver is there. The south gate is open, but nobody walks out of it.
- He fetches the patients from the west wall of the lobby, one at a time. They walk exactly where he has walked, so they need no navigation of their own, and climb in by themselves from under the porch. Every one of them lights three windows.
- Once the first one is in and he is back in the lobby, Dr. Jose breaks through the side door from the hallway (`Jose.break_in`). The tone slows him: 1.9 m/s on his round about the desk, 28 s long, and 3.1 m/s when he hunts, slower than he walks. The turnstiles stop him, and he neither sees nor strikes anybody beyond them.
- Caught there, he wakes outside. Whoever is in the ambulance stays there, the one behind him has run back, and Dr. Jose comes again when he goes in again. In co-op that happens when all are down.
- With everybody in, the ambulance drives off with him in the back. Dr. Jose stands in the front doors and looks after them, and all the windows light. One of the patients begins to tell what happened to him.
- Then `scripts/ui/ending_screen.gd` goes on: the clip "October 1988", see below, the ambulance on the road in the morning, the log of the ambulance with the names of the patients and of whoever was played, one last picture, black, and the main menu. The save stays.

`way_out.gd` checks the ending and the patients. Its parts are `way`, `three`, `free`, `grabbed`, `turnstiles`, `fetch_touch`, `old_save`, `touch`, `slips`, `empty`, `caught`, `away`, `short` and `saved`. In co-op they are `tests/coop.gd -- exit` and `evacuate`.

### The clip "October 1988"

Not on the sheets: who Dr. Jose, the night nurse and the thing in the pipes were (`scripts/october_clip.gd`, `scenes/clip/october_1988.tscn`). 67 seconds, played with models of the game, so it weighs little.

- Dr. Jose and the night nurse look after a patient, September 1988. Friday, October 14: a survivor of Craben asks for Dr. Jose. For three years something has slept inside him, and now it takes over his body. He gives no name, so he is case 14. Dr. Jose operates, it comes out and runs into the drain. He stays with his patient, and it takes him, then the nurse, who does not leave her ward. In the pipes it grows into the stalker. The body of case 14 still lies in the morgue.
- L. Cruz tells it, or R. Santos if Cruz is not in the ambulance. With three of the four, one of them is always there. Each of them says it in their own voice, made like those of the Craben clips, and the subtitles always show, whatever the settings say.
- SKIP, Escape or the back button of the phone lead to the morning. The button goes away after 3.5 s and comes back at any touch.
- In the last picture whoever told it sleeps on the bench of the ambulance, and a black vein comes out from under the bandage.
- The game counts as finished before the clip begins. In co-op everybody leaves the match then, and each phone plays and skips its own clip.
- Nothing in it moves by itself. `_show(t)` puts everything where it belongs at second `t`. The lists at the top of the script hold the shots, the lines, the sounds and the light. The sounds are copies that end (`_get_sound`), because the rooms let `tube_hum` and `veins_slither` go round and round. After a change run `tests/october.gd`: it also checks that every line can be read in its time.
- It stands 300 m above the hospital, with its own lamps and camera. The ambulance goes there for the morning, stands still, and the road runs under it. At most 8 lamps and 75,000 triangles at a time, and one lamp with shadows.
- `python3 tools/build_october.py` builds the people with their takes (`assets/characters/october`), `python3 tools/build_october_textures.py` the tiles and the floor, and `godot --headless --path . -s tools/build_october_sets.gd` the ward, the hallway, the theatre, the cellar and the road, and the sheets over case 14. The last one needs the first two.

`october.gd` checks it. Its parts are `cruz`, `santos`, `times`, `poses`, `light`, `sizes`, and in the game `whole`, `skip`, `seats` and `kept`.

### The patients

Not on the sheets: the four of the midnight run, from the ambulance log of mission 1 (`scripts/patients.gd`, `scripts/patient.gd`). Hold INTERACT for 2.5 s to free one. Once nobody looks, he goes down to the lobby and waits there.

- R. Santos on bed A in room 204, E. Vidal in the padded cell, L. Cruz in the corner of the chapel. The goal line sends him to each of them.
- T. Ocampo, case 13 on hold, knocks from inside drawer 13 in the morgue. No goal says so, only the case log and Pedro. Four can be saved.
- With three of them safe, Pedro calls on the radio of the lobby desk.
- Who is free is saved. In a save from before them, whoever he has walked past counts as free (`Patients.catch_up`). They are not there in a quarantine shift.
- `python3 tools/build_patient.py` builds the four models: 2,000 to 2,200 triangles each, and four takes, `Idle`, `Walk`, `Cower` and `Sit`.

### Mission 09, the autopsy report

`scripts/autopsy_report.gd`, on the wall beside the drawers. The brief gives only its title, so the rules are our own.

- Three gaps: the room is on the case log, the time of death on the toe tag, the weight of the heart on the organ scale. The notebook collects them.
- Tap a gap, type on the keypad, then FILE. Keys: 0 to 9, Backspace, W and S choose a gap, E files, and Escape steps back. A report with gaps does not count as wrong.
- Wrong, and the gaps empty, the buzzer howls, the tubes go out and the visitor comes, with or without the key taken. Drawer 04 hides him. Drawer 14 only empties once the key is gone.
- Right, and sealed drawer 10 slides open (`scripts/sealed_drawer.gd`). The note in it is the first clue for mission 10: the frequency at which it lies still.
- The frequency follows the rule on the sheet: night 2196 gives 19.0 Hz, night 2197 gives 21.2 Hz.

## The waiting room and the pharmacy

Sheets `docs/sketches/02_main_waiting_room.svg` and `docs/sketches/05_pharmacy_dispensary.svg`, scenes `scenes/rooms/02_waiting_room.tscn` and `scenes/rooms/05_pharmacy.tscn`. The corridor between them is part of the pharmacy scene.

- The way: lobby, waiting room, corridor, under the bent shutter (`scripts/crawl_gap.gd`). The staff door is bolted from the inside and is the way out.
- The key from the MRI opens the cage and stays in the padlock. The upper floors keycard lies on the cabinet in it.
- Pill bottles on the floor (`scripts/noisy_floor.gd`): a step on them carries 15 m, crouched 6 m.
- Once the doors of the waiting room stand open, Dr. Jose looks in on his round. The corridor door stops him until you unlock it. Then he comes in too, but he does not fit under the shutter and cannot open the bolt. After you leave by the staff door he can get in.
- The spotlight in the cage has real shadows, thrown by hidden wires thicker than the mesh.
- The corridor door is locked until you have the key from the television puzzle.
- The cafeteria doors are chained from the other side, see below.
- `python3 tools/build_waiting_textures.py` makes the mold and the peeled paint.
- The look of the waiting room follows sheet 02: padded and torn vinyl chairs on round legs, a worn tile floor, framed windows behind the boards, sagging ceiling tiles, a television with an aerial, and vending machines with trims and buttons. Added beyond the sheet: arm rests, a notice board, a QUIET sign, dead ceiling lights, colored leaflets and loose papers. The old puddle spheres stay hidden because the drip sound uses their places.
- The look of the pharmacy follows sheet 05: steel racks with lips and price tags, labels on the amber bottles, a keyboard and vents on the terminal, desk drawers, round cage posts, a safe with two dials and a rolled shutter housing. Added beyond the sheet: a wall cabinet with old bottles, a stopped clock, a rule plate, a CLOSED note, a bench and hand rails in the corridor, dead ceiling lights and loose papers.

## The rear corridor and the cafeteria

Sheets `docs/sketches/04b_rear_corridor_loop.svg` and `docs/sketches/07_hospital_cafeteria.svg`, scenes `scenes/rooms/04b_rear_corridor.tscn` and `scenes/rooms/07_cafeteria.tscn`. The short corridor to the waiting room is part of the cafeteria scene.

- The way: the service door in the hallway, the rear corridor, the fire doors, the cafeteria. The chain on the waiting room doors comes off from the cafeteria side. Then the ground floor is a loop.
- The service door is 1.2 m wide instead of the 1.0 m on the sheet, so that Dr. Jose fits through.
- The fire doors in the corridor can be shut again like all the others, see Doors that shut again. Dr. Jose pushes them open.
- The puddle carries 15 m, crouched 6 m. There is room to walk round it.
- Crouched behind a table or a linen cart nobody sees him. The tables have an extra shape on collision layer 5 that only stops eyes.
- The freezer door stands ajar, too narrow to get in. Pull it wider. The generator fuse lies on the shelf. It belongs in the fuse box in Emergency, see below.
- Once the cafeteria doors have been opened, Dr. Jose looks in there on his round. While the chain is on he comes and goes by the rear corridor. After that a `NavigationLink3D` lets him take the shorter way.
- The moonlight on the floor is painted on with flat shapes, not with the light projector on the sheet, so that it also shows in the Compatibility renderer.
- Both rooms use the render layer of surgery (4096), which is two floors up.
- The look of the cafeteria follows sheet 07: a checkered floor, rounded plastic chairs on thin legs, worn table tops, a steel serving line with a round tray rail, a tiled kitchen wall and a riveted freezer with a sealed door. Added beyond the sheet: trays, cups and a till, posters on the columns, dead ceiling lights, taps, a pot rack, a gas pipe, a hood pipe, tins and a cooling unit in the freezer.
- The look of the rear corridor follows sheet 04b: a dull service passage with two paint colors, pipes with rings, a hung ceiling with holes, red fire doors with wired glass, a leaking ceiling over a real puddle and three linen carts on wheels. Added beyond the sheet: a time clock with its cards, a fire hose cabinet, a staff notice, hand rails, conduits and a red valve.

### The fuse box and the power of the ward

`scenes/props/fuse_box.tscn` and `scripts/fuse_box.gd`, on the wall beside the ambulance doors. The generator it starts is out in the yard, see below.

- Until the generator runs the ward has no power: the corridor tubes, the call lamp of bed 7, the lamps on the key case and both heart monitors in room 204 are dark. Mission 06 cannot be started. Moonlight, neon and the red light at the end of the corridor stay.
- The note in the box says where the spare fuse is. It and the dark monitor both write a line for mission 06 in the notebook.
- Putting the fuse in is loud, and Dr. Jose hears it. It uses the fuse up. The box stays red until the generator in the yard has been cranked. After that the power stays on.
- In a save from before the fuse box the power is on if mission 06 is solved or the key is taken. In one from before the crank, the fuse is enough.

### The yard

Sheet `docs/sketches/00_exterior_compound.svg`, scene `scenes/rooms/00b_yard.tscn`, script `scripts/yard.gd`. The front of the building, the fence and the south gate are those of the ending, `00_exterior.tscn`.

- The way: push the west leaf of the ambulance doors into the wall (`scripts/ambulance_doors.gd`). It is loud, Dr. Jose hears it. He can pull it shut again. Then about 90 m along the front to the generator at the west end (`scripts/yard_generator.gd`).
- The generator is dead until the fuse is in the box. Then hold USE for 5 s to crank it, as in the boiler room (`scripts/generator.gd`). Letting go loses it all. Once it has caught it runs, smokes and roars, and the windows of room 204 glow green.
- The engine is heard everywhere. Dr. Jose comes to Emergency and walks round it until you have been back inside for 25 s, or for 150 s at most. He does not fit behind the triage booth.
- The lantern beside the generator lights when the engine catches, and saves. Before that it is dark. In a game continued from there Dr. Jose comes to Emergency again, until mission 06 is solved. From other saves nobody comes.
- Nobody hunts out here. Dr. Jose sees out through the open doors and comes as far as them.
- The south gate is chained until the ending, when it stands open. Behind the fallen fence in the east the hill drops.
- A spare battery lies in the back of the ambulance.
- The fog gets thin and the light brighter in the ambulance bay, and both go back indoors. The rooms behind the walls are not drawn while he is out in the open.
- Everything is on render layer 2048, lit by lamps with the mask 2052.

`tests/yard.gd` checks it. Its parts are `way`, `east`, `light`, `jose`, `heard`, `lantern`, `glass` and `saved`.

`tests/fuse.gd` checks the fuse box. Its parts are `way`, `saved` and `old`.

`tests/scenes.gd` checks that no scene file loses a node when it is loaded.
- The look of the outside follows sheet 00: stained stucco with bricks showing through, broken panes behind rusted bars, boarded windows, dead vines on the round columns of the portico, bare trees with fine twigs, cracked asphalt, dead grass, a leaning fence and a rusted generator. The pictures come from `assets/textures/ex_*.png`. Added beyond the sheet: the name of the hospital over the front doors and on the gate, drain pipes, a water tank and an aerial on the roof, painted lines and the word AMBULANCE on the road, striped posts, a ladder, valves and a warning plate at the oxygen tank, fuel cans, and a bench, a drip bag and a blanket in the ambulance.

## The television puzzle and the puzzle frame

Mission 02 of `docs/sketches/systems/08_ten_puzzle_missions_blueprint.svg`. The code is in `scripts/television.gd`.

- Two notes in the waiting room, on the leaflet rack and on the lit vending machine, name the tape and the frequency. Both go into the case notebook when they are read.
- Put the tape in, turn the dial until the picture is clear, press PLAY. Keys: 1 to 3, A and D, E, and Escape to step back.
- The message says where the key to the pharmacy corridor is: in the coin return of the smashed soda machine. It is not there before.
- A wrong PLAY howls, throws the tape out, and Dr. Jose hears it from 24 m. Stepping back is silent and leaves everything as it is.
- The answer comes from the night's number, which the boiler room makes and saves. The same save always has the same answer.
- `python3 tools/build_tapes.py` draws the pictures on the tapes.

`scenes/ui/puzzle_frame.tscn` is for all ten puzzles. The game goes on behind it: Dr. Jose can see, hear and catch the player there. A new puzzle extends `scripts/puzzle.gd` and goes into the list `_puzzles` in `scripts/greybox.gd`, which gives it the night's number and lets Dr. Jose hear its alarm.

## The scale puzzle

Mission 03 of the same sheet, on the pharmacy counter. The code is in `scripts/compound.gd`.

- The prescription in the ledger gives a weight in letters. The terminal shows the word behind the code: its ten letters stand for 1 to 9 and 0.
- Put weights on the left pan and powder on the right until the pans are level, then put it in the drawer. Keys: 1 to 8, D and A, E, and Escape to step back.
- The right weight opens the drawer. In it is the key to the Diagnostics doors in the hallway, which are locked until then.
- A level scale with the wrong weight rings the bell of the drawer and costs the powder. Dr. Jose hears it from 24 m, but he only gets into the pharmacy once the staff door is open.

## The X-ray booth and the MRI

Sheet `docs/sketches/06_radiology_mri_suite.svg`, `scenes/rooms/06_radiology.tscn`, north of the hallway behind the Diagnostics doors.

- The Diagnostics doors are locked. Their key comes from the scale puzzle in the pharmacy.
- The key of the pharmacy cage hangs on the magnet, among surgical tools. Taking it makes the tools slip and slam back (`scripts/radiology.gd`). The clang shakes the laundry hatch in the hallway loose.
- Dr. Jose hears it wherever he is. He goes to the Diagnostics doors, then searches both ends of the booth (`Jose.lure()`), and walks his round again.
- The lead door of the scanner chamber shuts by itself, and he cannot open it. He does not see through the lead glass either.
- Under the console there is a hiding place (`scripts/hiding_place.gd`): USE to crawl in, look about, USE to crawl out. In there he is neither seen nor heard, and the lamp is off. It does not work while Dr. Jose hunts, and there is no way out while he stands before it.
- The cage itself is in the pharmacy (05), see the section before this one.
- The lead door is locked until the film puzzle on the last lightbox is solved.

### The clock puzzle

Mission 01 of `docs/sketches/systems/08_ten_puzzle_missions_blueprint.svg`, in Emergency. The code is in `scripts/time_lock.gd`.

- The bolt cutters are behind glass in a cabinet in the triage booth. Its lock is a clock.
- The ambulance log in the booth names a color. The tag of that color gives the hour. The green and yellow tags are on curtains, the red and black ones on gurneys.
- The ward clock on the west wall has lost its hour hand. Its minute hand gives the minute.
- Choose a hand and turn it with a finger. Keys: 1 and 2 choose a hand, A and D turn it, E tries the lock, and Escape steps back.
- A wrong time rings a bell that Dr. Jose hears from 24 m, and the hands spring back to 12:00. The chain keeps him out until it is cut.
- A save made before this puzzle, with the cutters taken, loads with the cabinet open.

### The film puzzle

Mission 04 of `docs/sketches/systems/08_ten_puzzle_missions_blueprint.svg`. The code is in `scripts/xray_films.gd`.

- Film 1 is clipped on, films 2 and 3 have slipped, and film 4 is in the pocket of a lead apron. Each has a part of one chest and some strokes of a patient number.
- Drag a film near its place and it clips on. All four together show the number. Keys: 1 to 4 choose a film, WASD moves it, then the number keys type the number, E calls it, and Escape steps back.
- The right number unlocks the lead door to the magnet, where the key of the pharmacy cage hangs.
- A wrong number sounds a buzzer that Dr. Jose hears from 24 m, and film 4 slips again. He can come into the booth.
- `python3 tools/build_xrays.py` draws the films.

### More about both rooms

- The table of the scanner is 0.35 m shorter than on the sheet. Otherwise he does not fit between it and the window.
- `tools/build_films.gd` cuts the films and the cracks in the glass out of the sheet.
- The look follows sheet 06: a dark green booth, metal-edged light boxes, a console with switch plates, round needles and vents, a riveted lead door in a copper frame, and a bolted beige magnet in a blue tiled chamber with copper strips. Added beyond the sheet: a shelf of film folders, a notice board, a DANGER plate, a microphone, the pipe that lets the cooling gas out, a back panel, and a few iron things that the magnet never let go of.

## The boiler room and the west elevator

Sheet `docs/sketches/16_boiler_generator_room.svg`, `scenes/rooms/16_boiler_room.tscn`, under the west wing: catwalks at -4 m, black water at -4.4 m. A corridor leads to it from the laundry, under the lobby.

- Mission 5, in order (`scripts/boiler_room.gd`): hold USE for 5 s to crank the generator, which wakes the card readers in the lobby. USE any of the three chains and turn the valves until the gauge stands at 200 PSI. Switch on 2F and B1 on the board. Then call the elevator.
- The valves are mission 05 of sheet SYS 08 (`scripts/boiler_valves.gd`), in the puzzle screen with the notebook. A tap on A, B or C is one more turn, up to three, and then it falls shut. Keys: 1, 2 and 3, and Escape steps back. The screen and the notebook show what a valve adds once it has been turned.
- Above 220 PSI the whistle blows and all three valves fall shut. Dr. Jose hears it upstairs from 24 m, but he cannot come down. Each new game has its own amounts, with exactly one answer. Pulling the chains in a row over and over, from either end, never reaches it.
- The board feeds two circuits at most, and a third trips the oldest (`scripts/power_grid.gd`). Growth holds the levers of 1F and 3F, until the bone saw cuts them free in mission 10.
- With 2F and B1 on, growth shuts the corridor back to the laundry, but never while he is on its far side.
- The car hangs 1.35 m above the lobby floor until it is called (`scripts/elevator.gd`). Once he has walked away from it on the second floor, B1 trips and it sinks back.
- The wheels of the valves sit out over the rail, not on the boiler as on the sheet: from the catwalk their chains would be out of reach.
- There are rails all the way round, so he cannot get into the water. Nothing hunts him down here yet, and the lantern in the car belongs to mission 10.
- Marks, grating and gauge come from `tools/build_boiler_textures.py`, the growth from `tools/build_growth.gd`. The water works out its own reflections of the fires and the board (`assets/shaders/water.gdshader`).
- The look follows the sheet: riveted boilers with maker plates and small gauges, a worn yellow generator with dials and a hazard stripe, lagged pipes with round valves, a concrete switchboard corner and panels in the elevator car. Added beyond the sheet: ceiling beams, dead cage lamps, conduit and boxes, wall pipes, a battery, puddles and a painted band in the corridor.

### The security desk

Sheet `docs/sketches/ui/06_cctv_power_console.svg`, on the north side of the reception desk in the lobby: `scenes/props/security_desk.tscn` with `scripts/security_desk.gd`, and the console close up in `scenes/ui/console_screen.tscn` with `scripts/ui/console_screen.gd`. The game goes on behind it, and Dr. Jose can catch him there. When somebody is within 10 m or looks for him, STEP BACK turns red.

- It runs on its own battery. Before the boiler room generator runs the rows are dark and all cameras show static, but the pager works.
- The four cameras hang in Emergency, the ward, the scrub corridor of the surgery suite and the morgue. Each needs the circuit of its floor. Once, for 4.5 s, somebody stands at the sinks on the third floor.
- The switches are the levers of the boiler room, by the same rules (`BoilerRoom.switch_from_desk()`): overgrown levers and missing steam make them snap back, a third circuit trips the oldest, and B1 with 2F wakes the growth in the corridor. The first time, 1F has to be thrown by hand down there, so the run of mission 10 never starts from here.
- After the run he may switch as he likes. The car in the lobby does not go down when neither 1F nor 2F is on, because down there he could not get out again. Once he saws at the front doors the console is dead.
- The pager rings a bell in the cafeteria, every 15 s at most. Dr. Jose goes there if he is within 24 m of it, and is back in the lobby about half a minute later. It does not stop a hunt.
- BRIGHT changes the picture. HOLD makes it roll unless it stands in the middle.
- Keys: A and D change the camera, 1 to 4 are the switches, E rings, Escape steps back.
- The console covers the whole screen, so the main picture is switched off meanwhile. Only the camera is drawn, 160 x 120 dots, ten times a second. `RoomKeeper.watched` and `LampKeeper.watched` switch on the room it hangs in.
- Different from the sheet: the texts in the rows say what the circuits do in this game. The airlock, the cell doors and the drawers do not hang on them, or the story could lock him out. The line about teammates on the radio waits for co-op.

## The surgery suite

Sheet `docs/sketches/12_operating_room_suite.svg`, `scenes/rooms/12_surgery_suite.tscn`, behind the steel doors of the third floor.

- The growth sleeps round the table. Coming within 1.9 m of the table wakes it, and so does walking over the instruments on the floor. Crouched, he steps over them in silence (`scripts/surgery_suite.gd`).
- Awake, it slams the door of the scrub alcove, grows for 6 s and holds the door shut. It does not hurt him.
- The way out is the laundry chute, down to 15. When he has gone the growth lets go of the door.
- The corridor turns north to a stair up to the viewing gallery. The ceiling there is 1.6 m high: crouch. The tape in the recorder tells what wakes the growth, once (`scripts/reel_recorder.gd`).
- The stair is 3.6 m long instead of the 2 m on the sheet, which would be too steep to walk.
- The look: glazed green tiles with missing and mismatched ones, a checkered floor, three lamp heads on jointed arms with one lit, the padded table over the burst drain, the anesthesia cart, pleated screens, real instruments (`or_*.png`, `assets/models/or_screen.res`). The solids are the same as in the grey-box.
- `tools/build_growth.gd` makes `assets/models/growth.res`. `assets/shaders/growth.gdshader` shows it from the drain up to `grown`, 0 to 1.

## Isolation suite

Sheet `docs/sketches/10_bio_isolation_suite.svg`, `scenes/rooms/10_isolation_suite.tscn`, facing the foot of the west stair on the second floor.

- The two sealed doors take turns (`scripts/airlock.gd`): one opens only while the other is shut, 4 s after it has shut. For those 4 s he is locked in, in red light.
- They shut by themselves (`scripts/airlock_door.gd`). You can see through their portholes.
- A fan runs behind the wall and pulls the curtains in. When the inner door opens it stops, and the curtains hang still.
- Each time you look away from the window there is one more set of scratches on the inside, from 5 up to 14 (`scripts/isolation_suite.gd`). They are saved.
- A spare battery lies on the bed.
- The scratches are one picture, `assets/textures/scratches.png`, made by `tools/build_scratches.py`.

The look uses the same tiles, plaster and floor as the corridor outside. `scripts/airlock.gd` needs the bulbs as `CSGBox3D` nodes, and the doors need their `WheelFront` and `WheelBack`, so those stay separate parts.

## Padded cell

Sheet `docs/sketches/11_psychiatric_padded_cell.svg`, `scenes/rooms/11_padded_cell.tscn`, the first door on the left in the third floor corridor.

- The door opens from the corridor and shuts by itself (`scripts/cell_door.gd`). Its slit is a real hole: you can look in, and the light falls out.
- Inside there is no handle. Aim at the tray slot, low in the door, and hold USE for 3 s to draw the bolt. Letting go drops it.
- On the first visit the back wall is whole. Once you are out and the door has shut, it tears (`scripts/padded_cell.gd`).
  From then on the rings behind it turn 10 degrees each time you look away. Both are saved.
- Padding, tear, tally marks and rings are drawn by `assets/shaders/padding.gdshader` and `cell_back_wall.gdshader`. The cushions are in `assets/textures/cell_padding.png` and `cell_floor.png` (red and green: their slope, blue: how dark the seams are).
  `cell_marks.png` holds what is behind the padding: red the rings, green the small tally marks, blue the shape of the tear.

The look has its own textures, `assets/textures/cell_*.png`, and three soft shapes in `assets/models`: `cell_mattress.res`, `cell_straps.res` and `cell_flaps.res`. Everything that appears with the tear is under `Flaps`.

## Chapel

Sheet `docs/sketches/13_hospital_chapel.svg`, `scenes/rooms/13_chapel.tscn`, off the third floor corridor.

- The oak doors swing out, and pews are stacked behind them. Use the pews to crawl through the gap at the bottom: 2 s, in and out.
  Any other gap works the same way with `scripts/crawl_gap.gd` and a marker on each side.
- The stalker can break the pews, see there.
- The lantern on the altar saves the game.
- The window glows violet, then amber, then nearly dark (`scripts/chapel.gd`), and leaks under the doors.

### Mission 08, the rose

`scripts/rose_window.gd`, on `Window/Rose`: the middle window, in reach over the altar and from behind it.

- The clue is in the padded cell, where the padding tears once he has been in and out again. Large marks beside the chalked rings say how many stops the outer, middle and inner ring turn (`scripts/cell_marks.gd`).
- Tap a ring for one stop clockwise, or drag it round. Then SHINE LANTERN. Keys: 1 to 3 choose a ring, A and D turn it, E shines the lantern, and Escape steps back.
- Wrong, and the shadow on the back wall is broken, the glass shrieks, the chapel goes dark for 2 s and the rings fall back. The stalker hears it.
- Right, and the shadow reads 14. It stays, and is the first clue for mission 09 in the notebook.
- The three numbers follow the rule on the sheet: night 2196 gives 4, 4, 3.
- `assets/shaders/rose.gdshaderinc` draws glass and shadow, the same in the room and in the puzzle. `tools/build_drawing.py` makes the 14.
- The ceiling is flat, at 3.6 m. The high arches are painted on by `assets/shaders/chapel_vault.gdshader`, seen from the middle of the aisle.
  Off the aisle they bend, and the pews' shadows lean toward you. No real shadows are used for them, so they cost little on a phone.
- The oak doors are `scenes/props/chapel_doors.tscn`. All pews are drawn as one mesh in the room's own scene, and only their solids are separate nodes.

## Goals and hints

One line at the top of the screen says what to do next, through all ten missions. `scripts/goals.gd` has every step with its goal, its hint and, at puzzles with a number to find, the answer. `scripts/ui/goal_line.gd` shows it on the HUD, `scripts/ui/puzzle_frame.gd` at the top right of the puzzle screens.

- After 2 minutes on one step the hint comes, after 5 minutes the answer. On EASY it is 45 s and 2 minutes, on HARD there is no help at all. The time stands still while he is hunted or the game is paused, and goes on after he was caught.
- Where there is no time to lose, such as the run in mission 10, the hint is there at once.
- It saves nothing. Four times a second it works out the step from the state of the level, the last mission first. So it is right after loading any save, and when somebody does things in another order.
- Neither line is on the sheets.
- In the first minute of a new game the lower line shows five tips instead: look, walk, lamp, crouch, hide (`scripts/first_steps.gd`). Each stays until the player did it, or for 18 s at most, and the button it is about lights up. None on HARD, in co-op or after loading a save.

EASY, NORMAL and HARD are chosen on the map select, and can be changed at any time under SETTINGS, ACCESSIBILITY. `scripts/difficulty.gd` has all the numbers: how fast they hunt, how far they see, how long they are away and stay, how long Lukas can run, and when help comes. In co-op the host's choice counts.
`tests/difficulty.gd` checks it. Its parts are `levels`, `monsters`, `hints`, `growth`, `tips`, `tips_off` and `menu`.
- After changing a mission, a door or an item, look at the step for it, and run `tests/goals.gd`. It plays the whole story in steps and checks that every text fits on a phone and on a 16:9 screen.

## Tests

`goals.gd` checks the goal line and the hints. Its parts are `mission_1`, `first_floor`, `second_floor`, `third_floor`, `morgue`, `ending`, `hints`, `puzzles`, `other_order`, `saved`, `basement` and `places`.
`walk_opening.gd` walks the opening from the ambulance doors to the red gate on the lobby stairs.
`lukas.gd` checks his size, animations, feet and views.
`coop.gd` checks co-op. Its parts are `codes`, `bodies`, `lobby`, `refused`, `gone`, `screen`, `join`, `sizes`, `host`, `guest` and `three`, then what the phones share: `doors`, `puzzles`, `machines`, `exit`, `hunters`, `stalker`, `rescue`, `lantern`, `overlay`, `descent`, `morgue` and `trio`, and the quarantine shift on two phones: `shift`, `ambulance`, `drain` and `radio`. `fight` checks fighting and shutting doors.

`shift.gd` checks the shift on one phone. `rolls` makes 30,000 of them, and `reach` walks the whole hospital on a grid and says what cannot be reached on foot.

`jose.gd` checks Dr. Jose. Its parts are `body`, `round`, `hunt`, `hide` and `sneak`.
`landing.gd` checks the way up and the landing. Its parts are `climb`, `pedro`, `dark` and `safe`.
`third_floor.gd` checks the third floor arrival and the west wing. Its parts are `climb`, `lever`, `west` and `saved`.
`childrens_room.gd` checks the children's room. Its parts are `door`, `tray`, `shoes`, `toys` and `saved`.
`surgery.gd` checks the surgery suite. Its parts are `table`, `tools`, `gallery`, `walls` and `saved`.
`nurse.gd` checks the night nurse. Its parts are `body`, `round`, `senses`, `hunt`, `out`, `hide`, `alarm`, `puzzle`, `reset`, `gate`, `unlocked`, `again` and `landing`.
`stalker.gd` checks the stalker of the third floor. Its parts are `body`, `feet`, `climb`, `round`, `tendrils`, `holes`, `senses`, `fall`, `strike`, `escape`, `refuge`, `gate`, `ends`, `windows`, `drops`, `alarm`, `away`, `caught`, `over_him`, `look_up`, `walls`, `passes`, `wakes`, `lies`, `snares`, `snares_miss`, `snares_run`, `smash` and `breaks_in`.
`vitals.gd` checks mission 6, the heart monitor. Its parts are `way`, `touch`, `wrong`, `answers` and `saved`.
`lullaby.gd` checks mission 7, the cassette player. Its parts are `way`, `touch`, `wrong`, `answers` and `saved`.
`rose.gd` checks mission 8, the chapel window. Its parts are `way`, `touch`, `wrong`, `answers` and `saved`.
`tone.gd` checks mission 10 at the MRI. Its parts are `way`, `touch`, `wrong`, `sleep`, `hunted`, `answers` and `saved`.

`autopsy.gd` checks mission 9, the autopsy report. Its parts are `way`, `touch`, `wrong`, `answers` and `saved`.
`morgue.gd` checks the morgue. Its parts are `way`, `caught`, `flee`, `cold`, `walls` and `saved`.
`ward.gd` checks the ward, its corridor and room 204. Its parts are `way`, `key`, `hide`, `hatch`, `room`, `walls`, `seen` and `saved`.
`laundry.gd` checks the chute and the basement. Its parts are `fall`, `out`, `hallway`, `cart`, `walls` and `saved`.
`console.gd` checks the security desk. Its parts are `battery`, `switches`, `growth`, `after`, `cameras`, `figure`, `pager`, `touch`, `sizes`, `danger` and `ending`.
`boiler.gd` checks mission 5, the boiler room and the elevator. Its parts are `trip`, `order`, `valves`, `valves_touch`, `whistle`, `amounts`, `ride`, `gates`, `walls`, `saved` and `old`.
`lamps.gd` checks which lamps with shadows are on in which room.
`clock.gd` checks the clock puzzle. Its parts are `way`, `touch`, `wrong`, `answers` and `saved`.

`xray.gd` checks the film puzzle. Its parts are `way`, `touch`, `wrong`, `answers` and `saved`.

`compound.gd` checks the scale puzzle. Its parts are `way`, `touch`, `wrong`, `answers` and `saved`.

`television.gd` checks the television puzzle and the puzzle frame. Its parts are `way`, `touch`, `wrong`, `caught`, `answers` and `saved`.

`pharmacy.gd` checks the waiting room and the pharmacy. Its parts are `way`, `noise`, `round`, `chase`, `waiting_walls`, `walls` and `saved`.
`radiology.gd` checks the X-ray booth and the MRI. Its parts are `way`, `clang`, `hide`, `walls` and `saved`.
`isolation.gd` checks the isolation suite. Its parts are `enter`, `turns`, `window` and `saved`.
`cell.gd` checks the padded cell. Its parts are `enter`, `close`, `bolt`, `change` and `saved`.
`hud.gd` checks the HUD and the touch buttons. Its parts are `fingers`, `buttons`, `sprint`, `aim`, `satchel` and `sizes`.
`stamina.gd` checks running out of breath. Its parts are `run`, `heard` and `screen`.
`lamp.gd` checks the lamp's battery. Its parts are `drain`, `change`, `places` and `saved`.
`heart.gd` checks the heart line. Its parts are `near`, `hunt` and `screen`.
`music.gd` checks which song plays when. Its parts are `menus`, `game`, `tapes` and `ending`.
`chapel.gd` checks the chapel. Its parts are `crawl`, `room` and `saved`.

    godot --headless --path . --import
    godot --headless --path . --fixed-fps 60 -s tests/walk_opening.gd
    godot --headless --path . --fixed-fps 60 -s tests/october.gd
    godot --headless --path . --fixed-fps 60 -s tests/lukas.gd
    godot --headless --path . --fixed-fps 60 -s tests/jose.gd -- hunt
    godot --headless --path . --fixed-fps 60 -s tests/landing.gd -- climb
    godot --headless --path . --fixed-fps 60 -s tests/third_floor.gd -- climb
    godot --headless --path . --fixed-fps 60 -s tests/chapel.gd -- crawl
    godot --headless --path . --fixed-fps 60 -s tests/cell.gd -- bolt

## The public version and the test builds

`config/test_build` in `project.godot` decides. With 0 it is the version for players. Above 0 it is a test build: with a button to the third floor, the numbers in the top left corner (place, FPS, ping) and the start notes. `tests/public.gd` checks both.

| | Public version | Test build |
|---|---|---|
| `project.godot`: `config/test_build` | 0 | its number |
| `project.godot`: `config/version` | a new one each time, because only phones with the same version play together | stays |
| `project.godot`: `file_logging/enable_file_logging.android` | `false` | `true`, for the start notes |
| `export_presets.cfg`: `version/code` | one more than the last app, public or test | the same as `config/test_build` |
| `export_presets.cfg`: `architectures/armeabi-v7a` | `true`, for phones with a 32-bit Android. 25 MB more | `false` |

- Both are signed with the same key. So each installs over the other, and the save stays. Without this key no phone takes an update.
- The key is not in this repository. The maker of the game keeps it. `tools/build_android.sh` takes it from `KEYSTORE`, `KEYSTORE_USER` and `KEYSTORE_PASSWORD`, and builds no public version without them.
- The credits have the licenses of the engine and of all its parts (`main_menu.gd`). They have to come with every public version. Anything new from somebody else goes in there too.
- `docs/store` has the pictures for the page of the game: the cover, 630 x 500, and five screenshots. `tools/take_store_pictures.gd` takes them in the game itself, one at a time; the command is at its top. The stalker and the ending are left out, so that they stay a surprise.

`TEST: THIRD FLOOR` in the corner of the main menu starts at the lantern on the third floor, as after mission 6, to try the stalker.

- It saves in a file of its own until he is back in the main menu (`SaveGame.try_out()`). His real save stays as it is, and finishing the game this way unlocks nobody.
- It starts from `maps/third_floor_start.json`. After changing what the level saves, run the tool that plays missions 1 to 6 and writes it: `godot --headless --path . --fixed-fps 60 -s tools/build_third_floor_start.gd`
- The parts `try_out` and `try_out_hunt` of `tests/saving.gd` check it.

The start notes, `scripts/start_diary.gd` (autoload `StartDiary`, Android only), say how far the start of the hospital gets. After a failed start the main menu shows a report, and each new try leaves something out: a way that worked is kept. It also keeps a trail of the whole game with the lobby and co-op, a line every 5 s. If that breaks off, the report has its end.

`scripts/sound_guard.gd` works around a bug of the engine that closes the game. It has to stay in the public version until the engine is fixed.

Phones draw with OpenGL (`rendering_method.mobile="gl_compatibility"`): in Vulkan the start takes more than twice the memory. Take pictures for the look with `--rendering-method gl_compatibility --rendering-driver opengl3`.

Check every built app with `tools/check_apk.sh game.apk` before it goes to a phone: it starts the hospital with nothing but the app in reach.

## Smooth on a phone

- `rendering/reflections/reflection_atlas/reflection_count` is 1, for the wet floor in the main menu. The engine's own 64 took 267 MB of video memory from the first screen on. Raise it with every `ReflectionProbe` that is seen at the same time.
- `scenes/baked/look.scn`: the pieces that never move or change, merged into a few large meshes. The pieces stay in their rooms for their solids and scripts, only the camera no longer sees them. **After any change to a room run** `godot --headless --path . -s tools/bake_static.gd`; `tests/smooth.gd` fails until then. Anything new that moves, hides or changes color goes into `tools/moving_parts.txt`, unless a script holds it in a variable.
- `scripts/room_keeper.gd`: switches off the rooms that cannot be seen from the player's floor, or from the ward.
- `scripts/yard.gd`: outside only Emergency is drawn, and only near the ambulance doors or when Dr. Jose is there. From further off a picture hangs in the doorway, `assets/textures/ex_doorway.png`. After changing Emergency, take a new one with `tools/doorway_picture.gd`.
- Weak phones, such as the Realme C21Y with its Mali-G52: `Settings.advice_for()` knows them by the name of the graphics chip, or by 3 GB of memory. They start with LOW and 30 FPS, also after RESET DEFAULTS. A saved setting counts more.
- Shadows cost the most, up to half the time of a picture: everything around such a lamp is drawn three times. With SHADOWS off no lamp throws any (`scripts/lamp_keeper.gd`), only the toy in the children's room does. The lantern on the landing then stays dark until the player is on the stairs, or it would shine through the floor. A new lamp with shadows needs nothing, the keeper finds it.
- `scripts/smooth_frames.gd`: when the phone is too slow, first fewer dots, down to 50 %. Then no shadows and no haze, for as long as it takes. Then down to 40 %. If that still makes fewer than 44 FPS, it settles for an even 30. It never goes above the settings, and leaves them as they are. The top left corner shows how many percent.
- Dr. Jose and the night nurse cost nothing while they are away.
- `scripts/warm_up.gd`: draws the hospital once from all over before the game starts, so that it does not stand still later. Only the first start takes long.
