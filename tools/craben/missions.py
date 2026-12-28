#!/usr/bin/env python3
"""The 20 missions of Craben Hospital, and the proof that they can be finished on the plan. Needs numpy, takes about 20 s on four cores.

    python3 tools/craben/missions.py        checks them and writes docs/story/craben_missions.md

It plays them in order on the walk map of check.py: every step has to be reached with what was found before, every key has to
open something that was shut until then, every thing has to be used, and no fight may need a bullet.
"""
import os, sys
from functools import lru_cache
from multiprocessing import get_context
from heapq import heappop, heappush
import numpy as np
from plan import *
import check

# ------------------------------------------------------------------------------------------------ what is shut, and what opens it
SHUT = {                                                    # all doors between these rooms and the rest
    'key_emergency': [('1F', {'114', '115', '116'})], 'key_pharmacy': [('1F', {'104'})], 'code_security': [('1F', {'103'})],
    'clara': [('1F', {'113'})], 'key_lab': [('1F', {'111', '112'})],
    'steam': [('B1', {'005', '006'})], 'key_cold': [('B1', {'011'})], 'key_lockers': [('B1', {'004'})],
    'badge_brian': [('2F', {'208', '209'})], 'key_nursery': [('2F', {'202'})], 'lullaby': [('2F', {'204'})], 'key_icu': [('2F', {'211', '212'})],
    'key_surgery': [('2F', {'213', '214', '215', '216', '217'})], 'key_director': [('3F', {'306', '307'})], 'key_chapel': [('3F', {'308'})],
}
KINDS_SHUT = {'hidden': 'wristband', 'bricked': 'wall', 'crawl': None}      # None: never for the player
STAIRS = {'A': (-13, -17), 'B': (-18, -37), 'C': (18, -3)}
FLIGHTS = {('A', 'B1'): 'steam', ('A', '1F'): 'steam', ('A', '2F'): 'key_upper', ('B', 'B1'): 'key_upper', ('B', '1F'): 'key_upper', ('B', '2F'): 'key_upper',
           ('C', 'B1'): 'key_stairs', ('C', '1F'): 'bar', ('C', '2F'): 'key_upper'}       # up from this floor

NAMES = {'lamp': 'flashlight', 'pipe': 'iron pipe', 'key_emergency': 'Emergency key', 'key_pharmacy': 'pharmacy key', 'code_security': 'code of the security room', 'revolver': "guard's revolver",
         'clara': 'Dr. Clara opens her door', 'key_stairs': 'basement stairs key', 'file': "Aliebel's file", 'axe': 'fire axe', 'fuse': 'generator fuse', 'power': 'power', 'steam': 'steam: stairs A and the kitchen are free',
         'badge_brian': "Brian's name tag", 'spirit': 'burning bottles', 'key_nursery': 'nursery key', 'lullaby': 'the lullaby', 'key_icu': 'intensive care key', 'paddles': 'shock paddles', 'key_surgery': 'surgery key',
         'bar': 'stairs C open up to 2F', 'bell': "Bella's bell", 'key_upper': 'key to all stairs', 'key_lab': 'laboratory key', 'sample': 'drop of the virus', 'serum': '3 syringes', 'key_director': "director's key",
         'shotgun': 'shotgun', 'key_cold': 'cold room key', 'key_chapel': 'chapel key', 'key_lockers': "Clara's locker key", 'wristband': "Aliebel's wristband", 'wall': 'hole in the wall'}
STARTS_WITH = set()
SHORTCUTS = {'bar'}                                         # not needed, but the way gets shorter
# Doors too narrow for Doc and no weak wall: here he rests, heals and saves.
SAFE = [('1F', '113', 5), ('B1', '040', 6), ('2F', '204', 12), ('3F', '301b', 16)]        # floor, room, from this mission on
WEAPONS = {'pipe', 'revolver', 'axe', 'spirit', 'paddles', 'shotgun'}

# ------------------------------------------------------------------------------------------------ who can be killed
# points: how much they take, on the scale of scripts/arms.gd (pipe 2.5, knife 2).
FOES = {'spill': 1, 'dragger': 4, 'sleepless': 5, 'kettle': 5, 'orderly': 12, 'BRIAN': 40, 'BELLA': 30, 'THE MOTHER': 48, 'DOC': 100}
MANY = {'spill': 'spills', 'dragger': 'draggers', 'sleepless': 'sleepless', 'kettle': 'kettles', 'orderly': 'orderlies'}
HURTS = {'pipe': 2.5, 'axe': 4, 'revolver': 5, 'shotgun': 10, 'spirit': 8, 'paddles': 6}


class Mission:
    def __init__(self, n, act, title, kind, goal, card, steps, foes=None, bullets=0, shells=0, bandages=0, way='', fight='', hint='', story=''):
        self.__dict__.update(n=n, act=act, title=title, kind=kind, goal=goal, card=card, steps=steps, foes=foes or {}, bullets=bullets, shells=shells, bandages=bandages, way=way, fight=fight, hint=hint, story=story)


ACTS = [('1F', 'NOBODY ANSWERS', 'missions 1 to 5, first floor'), ('B1', 'DOWN BELOW', 'missions 6 to 10, basement'), ('2F', 'PLEASE WAIT', 'missions 11 to 15, second floor, 15 on the first'), ('3F', 'THE MOTHER', 'missions 16 to 20, third floor and down')]
M = []
def mission(*a, **k): M.append(Mission(len(M) + 1, *a, **k))
# A step: floor, x, z, what to do, what it needs, what it gives.
S = lambda f, x, z, text, needs='', gives='': (f, x, z, text, set(needs.split()), gives.split())

# ---------------------------------------------------------------- 1F
mission(1, 'The empty waiting room', 'FIND', 'Find a light', ['Harry comes in, the doors lock behind him.', 'On the desk: the page of the day Aliebel', 'died. Behind his name stands "wait".'],
        [S('1F', 28.6, -4, 'Come in from the street'), S('1F', 27.6, -8.0, 'Take the flashlight and read the book', '', 'lamp'), S('1F', 22.5, -11.2, 'Open the doors to the Emergency hall', 'lamp')], bandages=1,
        way='The tips of the first minute: walk, look, take, light. The name of everybody else in the book has a time behind it.', hint='A flashlight lies on the desk, below the notice board.',
        story='The phone rang at Harry\'s house. A woman said: "He is asking for you. Come to Craben." Harry is the man who pulled Aliebel out of the sea.')
mission(1, 'The first one', 'FIGHT', 'Defend yourself', ['A doctor stands with his back to you and', 'drinks from an empty cup. Learn to hit, to', 'step back, and to aim at the light.'],
        [S('1F', 24.6, -16.6, 'Take the iron pipe from the bed', '', 'pipe'), S('1F', 26.6, -14.5, 'Kill the doctor, take his key', 'pipe', 'key_emergency')], {'sleepless': 1},
        fight='One sleepless. This first one takes twice as much as the others: four blows, or two into the light. It cannot kill Harry in this mission, only throw him down.', hint='The light in his chest is where it hurts him.')
mission(1, 'Three X-rays', 'PUZZLE', 'Put the X-rays in order', ['The films show one doctor: 1, 6 and 12', 'hours after his coffee. The light wanders', 'up. Then something climbs out of the sink.'],
        [S('1F', 22.4, -29.4, 'Find the three films', 'key_emergency'), S('1F', 21.6, -31.9, 'Hang them up in the order of their times'), S('1F', 28.5, -36.2, "Take the key from the plaster doctor's coat", '', 'key_pharmacy')], {'spill': 4}, bandages=1,
        way='The times stand on the edge of each film: 08:10, 13:40, 19:05. The light sits in the stomach, then in the chest, then in the head. From now on the weak spot of everybody you light with the lamp glows.',
        fight='Four spills out of the sink. One hit is enough, but they come together.', hint='Each film has a time in its corner.')
mission(1, 'Six bullets', 'FIGHT', "Get the guard's revolver", ['The code is the day the guards carried', 'Fiona out. It stands in their book. The', 'alarm goes off, and four come for you.'],
        [S('1F', 12.6, -7.6, 'Get bandages in the pharmacy', 'key_pharmacy'), S('1F', -11.0, -3.9, "Read the guards' book at the cashier", '', 'code_security'), S('1F', 9.6, -1.4, 'Open the security room, take the revolver', 'code_security', 'revolver'), S('1F', 0, -4.6, 'Get out of the lobby alive', 'revolver', 'clara')], {'sleepless': 4}, bullets=12, bandages=2,
        way='The book says: "09/08, 21:30. Woman carried out. Would not leave her son." The code is 0908.', fight='Four sleepless, two and two. The benches in the lobby keep them off, and there are six more bullets in the desk.', hint='When was she carried out? They write everything down.')
mission(1, 'The kind doctor', 'STORY + CHASE', 'Talk to Dr. Clara', ['She hides in the duty room and bandages', 'you. Do you see the mirror behind her?', 'Then the lights go out: Brian is here.'],
        [S('1F', 12.6, -34.0, 'Talk to Dr. Clara, take the key', 'clara', 'key_stairs'), S('1F', 18, -7.2, 'Run to stairs C and shut the door', 'key_stairs')], bullets=6,
        way='She says that the basement has a generator, and that the stairs up are full of hair. In the mirror stands Fiona. Who looks can see it, nobody says it.', fight='Brian cannot be killed yet. He is blind on the side of his feet, and one shut door stops him for a while.', hint='Doors can be shut. Behind him he sees nothing.',
        story='She helps Harry because he is the only one who ever helped her. She called him here. He has to see it.')
# ---------------------------------------------------------------- B1
mission(2, 'He waited three hours', 'FIND + FIGHT', "Find Aliebel's file", ['His file: "Waited 3 hours 40 minutes."', 'It names his drawer in the cold room.', 'They crawl under the shelves here.'],
        [S('B1', 17.2, -9.4, 'Break the glass, take the fire axe', '', 'axe'), S('B1', 9.7, -4.9, "Find Aliebel's file", 'axe', 'file')], {'dragger': 3}, bullets=6, bandages=1,
        way='The shelves are sorted by the first letter of the name. The file says: drawer 9.', fight='Three draggers. They hold you by the leg: hit down, or jump over them. The axe does not break, so nobody is ever without a weapon.', hint='A as in Aliebel. The first row.')
mission(2, 'Ninety seconds', 'HOLD OUT', 'Start the generator', ['Fuse from the store, fuel from the pumps,', 'then the crank. The whole floor hears it.', 'Hold out until the lights come on.'],
        [S('B1', -10.2, -7.6, 'Find the fuse', '', 'fuse'), S('B1', 14.2, -35.2, 'Open the fuel tap in the pump room'), S('B1', 1, -34.3, 'Put the fuse in, turn the crank', 'fuse', 'power')], {'sleepless': 5, 'dragger': 3}, bullets=12, bandages=2,
        fight='90 seconds, eight monsters, from three doors. Two of the doors are narrow and can be shut. Doc bangs on the wall once and goes away.', hint='Shut the two small doors first, then turn the crank.')
mission(2, 'Steam', 'PUZZLE + FIGHT', 'Burn the hair off the stairs', ['Three valves, one pipe to the stairs. A', 'wrong valve blows steam into the room.', 'That also kills whoever stands in it.'],
        [S('B1', -10, -34.3, 'Send the steam to stairs A', 'power', 'steam')], {'kettle': 3, 'spill': 4}, bullets=6, bandages=1,
        way='The pipes are painted: follow the red one from the boiler to the plate that says STAIRS A. Open 2, shut 1 and 3. The hair on the stairs and at the kitchen shrinks and lets go.', fight='Three kettles spit hot coffee from 7 m. Lead them in front of valve 1 or 3 and open it.', hint='Only one pipe is red all the way.')
mission(2, 'Brian', 'BOSS', 'Kill Brian', ['He sees only on the side of his head. Lure', 'him into the freezer and shut it: he comes', 'out slow and stiff. Three times.'],
        [S('B1', -22.6, -26.0, 'Go into the kitchen', 'steam axe'), S('B1', -22.6, -34.2, 'Kill Brian between the stores', 'steam', 'badge_brian')], {'BRIAN': 1}, bullets=6, bandages=2,
        fight='40 points. Outside the freezer he dodges nearly everything. After each time in the cold he takes double for 12 seconds. A bottle thrown into the freezer lures him in.', hint='What falls in the freezer, he goes to look at.', story='On his name tag stands: "Here to help."')
mission(2, 'Doc knocks', 'CHASE', 'Run to the second floor', ['The wall breaks, and there he is. Bullets', 'do not stop him. He follows your heart.', 'Narrow doors hold him, walls do not.'],
        [S('B1', -18, -27.6, 'Go back to the corridor', 'badge_brian'), S('B1', -13, -15.2, 'Run round to stairs A', 'steam'), S('2F', -13, -12.2, 'Get up to the second floor')],
        fight='Doc cannot be killed yet. The first toilets are safe, the second are not: there he comes through the wall. From here on he walks through every floor.', hint='Do not run all the time. He hears your heart.')
# ---------------------------------------------------------------- 2F
mission(3, 'Coffee break', 'PUZZLE + FIGHT', 'Find who did not drink', ["Five cups in the doctors' lounge, one is", 'still full. The name on it leads to a', 'locker. The other four are still here.'],
        [S('2F', -26.2, -33.0, 'Find the full cup', 'badge_brian'), S('2F', -11.8, -34.6, "Open that doctor's locker", 'badge_brian', 'spirit key_nursery')], {'sleepless': 5, 'kettle': 1}, bullets=6, bandages=1,
        way='The full cup belongs to Dr. Reyes, who drinks tea. The list by the door says locker 7. In it: alcohol, bandages, a lighter, the nursery key and a note: "The new one watched us drink. She smiled."',
        fight='Five sleepless on the sofas, they wake one after another. Burning bottles hurt everything within 2 m, and kettles explode.', hint='Four of them drank. Look into the cups.')
mission(3, 'Twelve cots', 'QUIET + PUZZLE', 'Play the lullaby', ['One cot is empty, its card is gone. The', 'music box plays what Dr. Clara hums. A', 'nurse hides next door and hears it.'],
        [S('2F', 0.2, -8.6, 'Look for the empty cot', 'key_nursery'), S('2F', 5.6, -3.2, 'Play the lullaby on the music box', '', 'lullaby'), S('2F', 11.6, -3.0, 'Talk to the nurse', 'lullaby', 'key_icu')], {'dragger': 2}, bullets=6, bandages=2,
        way='The mobile shows moon, star, star, bird. The music box has the same pictures on its keys. No fight is needed: walk slowly and the two draggers under the beds in the ward sleep on. There are no monsters among the children, nowhere in the game.', hint='Look up at what hangs above the cots.',
        story='The nurse saved eleven babies: they left with their mothers on the fire stairs. The twelfth was taken by "somebody in a white coat, who sang".')
mission(3, 'The strong ones', 'FIGHT', 'Get the surgery key', ['Two orderlies, grown into their beds. From', 'the front nothing gets through. Shock them', 'with the paddles, then go round.'],
        [S('2F', 9.0, -34.6, 'Charge the shock paddles', 'power key_icu', 'paddles'), S('2F', 13.4, -36.2, 'Kill the orderlies, take the key', 'paddles', 'key_surgery'), S('2F', 18, -7.2, 'Lift the bar at stairs C', '', 'bar')], {'orderly': 2, 'sleepless': 2}, bullets=12, bandages=2,
        fight='The paddles stop everything within 2 m for 4 seconds, then they load for 15. The light of an orderly sits in the back.', hint='Their backs are soft.')
mission(3, 'Doctor Bella', 'BOSS', 'Find the one who rings', ['Three voices cry for help behind curtains.', 'Two are speakers, one is Bella. Six mouths,', 'and each closes for good when it is hit.'],
        [S('2F', 21.4, -28.4, 'Follow the voices', 'key_surgery'), S('2F', 24.0, -12.6, 'Go on through the scrub room'), S('2F', 24.6, -7.4, 'Kill Doctor Bella', '', 'bell key_upper key_lab sample')], {'BELLA': 1, 'sleepless': 4}, bullets=12, bandages=3,
        fight='30 points, 5 for each mouth. She opens them to scream: that is the moment. When she rings, two sleepless come, twice. Bullets, knives, the axe: everything works, no bullet is needed.', hint='A patient does not have a bell.')
mission(3, 'What stops a heart', 'PUZZLE + HOLD OUT', 'Mix the serum', ['Silver from the X-ray bath, blood from the', 'blood bank, a drop of the virus. The', 'machine spins two minutes. It is loud.'],
        [S('1F', 21.6, -31.9, 'Take silver from the X-ray booth'), S('1F', 8.6, -34.0, 'Take a bag of blood, group 0', 'key_lab'), S('1F', 1, -33.0, 'Mix it, wait for the machine', 'sample key_lab power', 'serum')], {'kettle': 2, 'dragger': 4}, bullets=12, bandages=2,
        way='The poster in the laboratory shows the order: blood, silver, virus. In the wrong order it foams over and you start again with new bags. It cures nobody. It stops a big heart for a few seconds.',
        fight='Two minutes. Two kettles at the door, four draggers under the benches. In the middle Doc comes through the wall from clinic 2: leave by the blood bank, he stays only for 20 seconds.', hint='Group 0 is for everybody.')
# ---------------------------------------------------------------- 3F
mission(4, 'The free ward', 'BIG FIGHT', 'Clear the free wards', ['The biggest fight. Eleven of them, and', 'three patients who are still alive behind', 'the beds. Push the beds to block doors.'],
        [S('3F', -5.0, -33.6, 'Clear the ward of the men', 'key_upper'), S('3F', 7.0, -36.4, "Take the key from the ward nurse's room", '', 'key_director'), S('3F', 24.4, -31.8, 'Bring the patients to the women'"'"'s ward')], {'sleepless': 8, 'dragger': 2, 'orderly': 1}, bullets=18, bandages=3,
        fight='Three waves: four, four, then the orderly with the draggers. Each patient who lives gives you something: bullets, a bandage, a knife.', hint='Beds have wheels.')
mission(4, "The director's safe", 'PUZZLE', "Open the director's safe", ['Four portraits in the board room, four', 'years. In the safe: a shotgun, two keys', "and Fiona's letter. You know this writing."],
        [S('3F', -23.0, -24.0, 'Look at the portraits', 'key_director'), S('3F', -23.4, -15.0, 'Open the safe', '', 'shotgun key_cold key_chapel')], {'orderly': 1}, shells=8, bandages=1,
        way='The portraits hang in the wrong order. Their years are 1921, 1938, 1956 and 1974. The safe wants the last digit of each, oldest first: 1 8 6 4. Then an orderly stands in the door.',
        hint='Oldest first.', story='The letter: "You let my son die because I had no money." On the back stands NO ANSWER NEEDED. The writing is the same as on the coffee list: Clara is Fiona.')
mission(4, 'Seven names', 'STORY', 'Light the seven candles', ['Seven children from Luneta Park, seven', 'days. Light a candle for each in the right', 'order. Then she stands behind you.'],
        [S('3F', 25.0, -15.0, 'Read the newspaper in the playroom'), S('3F', -24.0, -31.4, 'Light the candles in the chapel', 'key_chapel', 'key_lockers')], bandages=2,
        way='The newspaper lists the children by day, Monday to Sunday. The names stand at the candles. In the light of all seven the glass of the door is a mirror: Dr. Clara comes in, and Fiona stands there.',
        hint='From Monday to Sunday.', story='She says: "You pulled him out. They let him go. Bring him to me, and I let you go." She leaves her locker key. In the crib by the altar lies the twelfth baby, asleep and well. The nurse takes it out by the fire stairs.')
mission(4, 'Give her her son', 'BOSS', "Bring Aliebel's wristband", ['Drawer 9, then her old locker, then the', 'sealed room. Cut the braids, follow the', 'lights, lay the wristband in the blanket.'],
        [S('B1', 25.4, -14.4, "Take the wristband from drawer 9", 'key_cold file', 'wristband'), S('B1', -27.5, -11.8, 'Open the door behind the lockers', 'key_lockers wristband'), S('B1', -23.0, -7.4, 'Stop the Mother', 'wristband', 'wall')], {'dragger': 4, 'THE MOTHER': 1}, bullets=12, shells=4, bandages=4,
        way='Everything about the fight is on sheet 06.', fight='Four draggers in the cold room. The Mother: four braids of 12 points each, three blows with the axe. She is not killed. She sits down with the blanket, and the seven lights go home.', hint='She does not want to fight. She wants him back.')
mission(4, 'Doc, and the road to Waipu', 'LAST BOSS', 'Kill Doc and get out', ["Ring Bella's bell at the weak wall, step", 'aside: he breaks into the old cistern and', 'is stuck. Three syringes, then the axe.'],
        [S('B1', -18, -5, 'Get out through the hole', 'wall'), S('B1', 9.0, -16.2, "Ring Bella's bell in the sorting room", 'bell'), S('B1', 7.4, -16.0, 'Give him the serum, kill him', 'serum axe'), S('1F', 27.6, -15.0, 'Drive the ambulance out')], {'DOC': 1, 'spill': 6}, bullets=12, shells=6, bandages=3,
        fight='100 points. On his feet he takes only a quarter. In the water of the cistern each syringe stops him for 10 seconds, and he takes everything. After that the house falls in: 90 seconds to the ambulance doors.', hint='He runs straight ahead. Walls have two sides.',
        story='On a stretcher in the Emergency hall lies a man, unconscious, without a name. He breathes. Harry does not leave anybody behind again. He takes him along and lays him at the doors of the next hospital, because police are on the road: Waipu, Friday, October 14, 1988. There they call him case 14. Harry never knew what he brought.')

# ------------------------------------------------------------------------------------------------ the proof
GRID, BASE = {}, {}


def setup():
    check.main()
    if check.wrong: raise SystemExit('\n'.join(check.wrong))
    for f in FLOORS: GRID[f], BASE[f] = check.owners(f), check.solid(f, check.owners(f), hidden=True)


def key_of(d):
    """What opens this door, '' for open, None for never."""
    a, b = check.sides(GRID[d.floor], d)
    if -1 in (a, b): return None
    if d.kind in ('lift', 'bedlift', 'hatch'): return None
    if d.kind in KINDS_SHUT: return KINDS_SHUT[d.kind]
    for key, places in SHUT.items():
        for f, numbers in places:
            if f == d.floor and (ROOMS[a].number in numbers) != (ROOMS[b].number in numbers): return key
    return ''


@lru_cache(None)
def free(f, shut):
    m = BASE[f].copy()
    for i in shut:
        d = DOORS[i]; w = d.width / 2 + .1
        m[check.rect(f, *((d.x - w, d.z - .3, d.x + w, d.z + .3) if d.along == 'x' else (d.x - .3, d.z - w, d.x + .3, d.z + w)))] = True
    return ~check.grown(m, check.PLAYER)


def shut_doors(f, have): return tuple(i for i, d in enumerate(DOORS) if d.floor == f and (k := KEY[i]) != '' and (k is None or k not in have))


@lru_cache(None)
def far(f, shut, x, z): return check.flood(free(f, shut), [check.cell(x, z)])


def walk(a, b, have):
    """Meters from a to b with what he has, or None. Also the stairs he took."""
    dist = lambda f, p, q: (lambda v: None if v < 0 else v * check.STEP)(far(f, shut_doors(f, have), *p)[check.cell(*q)])
    q, seen = [(0, a[0], a[1:], '', ())], set()
    while q:
        d, f, p, via, ways = heappop(q)
        if (f, p) in seen: continue
        seen.add((f, p))
        if (f, *p) == tuple(b): return d, via, ways
        if f == b[0] and (l := dist(f, p, b[1:])) is not None: heappush(q, (d + l, f, tuple(b[1:]), via, ways + ((f, p, tuple(b[1:])),)))
        for n, c in STAIRS.items():
            if p == c:
                i = FLOORS.index(f)
                if i < 3 and FLIGHTS[n, f] in have: heappush(q, (d + 9, FLOORS[i + 1], c, via + n, ways))
                if i and FLIGHTS[n, FLOORS[i - 1]] in have: heappush(q, (d + 9, FLOORS[i - 1], c, via + n, ways))
            elif (l := dist(f, p, c)) is not None: heappush(q, (d + l, f, c, via, ways + ((f, p, c),)))
    return None


def line(f, p, q, have):
    """The way from p to q on one floor, as points in m."""
    steps = far(f, shut_doors(f, have), *p); z, x = check.cell(*q); out = [q]
    while steps[z, x] > 0:
        z, x = min(((a, b) for a in (z - 1, z, z + 1) for b in (x - 1, x, x + 1) if steps[a, b] >= 0), key=lambda c: (steps[c], abs(c[0] - z) + abs(c[1] - x)))
        out.append((round(x * check.STEP + WEST, 1), round(z * check.STEP + NORTH, 1)))
    return out[::-3][:-1] + [q] if len(out) > 3 else [p, q]


def room_at(f, x, z): return ROOMS[check.at(GRID[f], x, z)]


def leg(job):
    """One step of a mission, in a process of its own: meters, the lines on the floors, the keys it cannot do without, what is wrong."""
    n, at, to, have, ask = job; f, x, z, text = to
    where = f'{n} "{text}" at {f} {x}, {z}'
    if not free(f, shut_doors(f, have))[check.cell(x, z)]: return n, 0, [], set(), [f'{where}: there he cannot stand, {room_at(f, x, z).name}']
    if not at: return n, 0, [], set(), []
    w = walk(at, (f, x, z), have)
    if not w: return n, 0, [], set(), [f'{where}: no way from {at}']
    must = {k for k in ask & have if not (v := walk(at, (f, x, z), have - {k})) or k in SHORTCUTS and v[0] > w[0] + 5}
    return n, w[0], [(g, line(g, p, q, have)) for g, p, q in w[2]], must, []


def play():
    """Plays all of it. Returns for each mission (meters, lines, points of its monsters), what is wrong, and the bullets."""
    global KEY
    setup(); KEY = [key_of(d) for d in DOORS]
    opens = set(KEY) | set(FLIGHTS.values())
    wrong, have, jobs, at, bullets = [], set(STARTS_WITH), [], None, 0
    asked = {i for m in M for s in m.steps for i in s[4]}
    for key in SHUT:
        if key not in opens: wrong.append(f'{key} opens no door')
    for m in M:
        for f, x, z, text, needs, gives in m.steps:
            for i in needs - have: wrong.append(f'{m.n} "{text}": {i} was not found yet')
            jobs.append((m.n, at, (f, x, z, text), frozenset(have), frozenset((opens - {None, ''}) - asked | SHORTCUTS))); at = (f, x, z)
            for g in gives:
                if g in have: wrong.append(f'{m.n} "{text}": {g} is found twice')
                if g not in NAMES: wrong.append(f'{m.n} "{text}": {g} has no name')
                have.add(g)
        if m.foes and not have & {'pipe', 'axe'}: wrong.append(f'{m.n}: nothing to fight with')
        bullets += m.bullets
    walks, used = {m.n: [0, [], sum(FOES[k] * n for k, n in m.foes.items())] for m in M}, set(asked)
    with get_context('fork').Pool(4) as pool:
        for n, meters, lines, must, bad in pool.imap(leg, jobs, 4): walks[n][0] += meters; walks[n][1] += lines; used |= must; wrong += bad
    for i in have - used - WEAPONS: wrong.append(f'{i} is never used')
    for k in opens - {None, ''}:
        if k not in have: wrong.append(f'{k} is never found')
    shot = sum(FOES[k] * n for m in M for k, n in m.foes.items() if k.islower()) / HURTS['revolver'] / .7
    if bullets < shot / 2: wrong.append(f'only {bullets} bullets, {shot:.0f} would kill all the small ones')
    for f, number, _ in SAFE:
        i, r = next((i, r) for i, r in enumerate(ROOMS) if r.floor == f and r.number == number)
        if not r.narrow: wrong.append(f'{r.name}, {f}: Doc fits through its door')
        for g, along, x, z in WEAK:
            if g == f and i in check.sides(GRID[f], Door(f, along, x, z, 'double')): wrong.append(f'{r.name}, {f}: Doc breaks through its wall')
    return [walks[m.n] for m in M], wrong, bullets


def foes(m): return ', '.join(k if k.isupper() else f'{n} {k if n == 1 else MANY[k]}' for k, n in m.foes.items())
def gets(m): return [NAMES[g] for s in m.steps for g in s[5]]


def write(walks, bullets):
    o = ['# Craben Hospital: the 20 missions', '', 'Written by `tools/craben/missions.py`, which also walks them on the floor plan and proves that every place can be reached and every key is found before its door. The fights have to be tried in the game. Change them there. Missions 1 and 2 are in the game, in test builds. All of it is a proposal, made from the story in `craben_hospital.md`.', '',
         'The player is **Harry**, the man who pulled Aliebel out of the sea. It is Friday, October 14, 1988, seven in the evening.', '',
         f'{sum(n for m in M for n in m.foes.values())} monsters, {bullets} bullets, {sum(w[0] for w in walks):.0f} m to walk at least.', '',
         'Safe rooms, where Doc does not fit in and no wall is weak: ' + ', '.join(f'{next(r.name for r in ROOMS if r.floor == f and r.number == q)} ({f}, from mission {n})' for f, q, n in SAFE) + '. Before every boss it saves, too.', '']
    for act, (f, name, where) in enumerate(ACTS, 1):
        o += [f'## Part {act}: {name.capitalize()}', '', where[0].upper() + where[1:] + '.', '']
        for m in (m for m in M if m.act == act):
            o += [f'### {m.n}. {m.title}', '', f'**{m.kind.capitalize()}.** Goal on the screen: *{m.goal}*. ' + ' '.join(m.card), '']
            o += [f'{i}. {s[3]} ({room_at(*s[:3]).name}, {s[0]})' for i, s in enumerate(m.steps, 1)] + ['']
            for head, t in (('Story', m.story), ('How it goes', m.way), ('Fight', m.fight), ('Hint', m.hint)):
                if t: o.append(f'- {head}: {t}')
            if m.foes: o.append(f'- Monsters: {foes(m)}')
            found = gets(m) + [f'{n} {w}' for n, w in ((m.bullets, 'bullets'), (m.shells, 'shells'), (m.bandages, 'bandages' if m.bandages != 1 else 'bandage')) if n]
            o += [f'- Found: {", ".join(found)}', '']
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../docs/story/craben_missions.md'), 'w') as out: out.write('\n'.join(o))


if __name__ == '__main__':
    walks, wrong, bullets = play()
    if not wrong: write(walks, bullets)
    for m, w in zip(M, walks): print(f'{m.n:2} {m.title:28} {w[0]:5.0f} m   {foes(m)}')
    print('\n'.join(wrong) or f'All 20 can be finished: {sum(w[0] for w in walks):.0f} m, {sum(n for m in M for n in m.foes.values())} monsters, {bullets} bullets.')
    sys.exit(bool(wrong))
