"""Craben Hospital, the second map: every room, door and thing in it, in meters.

Same axes as Waipu Hospital: 1 unit = 1 m, +X east, +Z south, the front doors at (0, 0). The house is 60 x 40 m and lies
north of them. The floors are 4 m apart. check.py proves that it can be built and played, draw.py makes the sheets.
"""

FLOORS = ['B1', '1F', '2F', '3F']
LEVEL = {'B1': -4.0, '1F': 0.0, '2F': 4.0, '3F': 8.0}
CLEAR = {'B1': 3.0, '1F': 3.4, '2F': 3.2, '3F': 3.2}
WEST, EAST, NORTH, SOUTH = -30, 30, -40, 0

# Kinds of rooms, for the colors.
KINDS = ['way', 'stairs', 'public', 'emergency', 'private', 'mother', 'surgery', 'free', 'staff', 'service', 'dead', 'hidden', 'yard']


class Room:
    def __init__(self, floor, number, name, kind, x0, z0, x1, z1, carved=False):
        self.floor, self.number, self.name, self.kind = floor, number, name, kind
        self.x0, self.z0, self.x1, self.z1, self.carved = x0, z0, x1, z1, carved
        self.key = floor + ' ' + number
        self.narrow, self.area = False, 0.0        # filled in by check.py


class Door:
    """On a wall along X ('x', at z) or along Z ('z', at x). (x, z) is its middle."""
    WIDTH = {'single': 1.2, 'double': 2.2, 'wide': 3.0, 'open': 4.0, 'hatch': 2.0, 'lift': 1.2, 'bedlift': 2.2, 'crawl': 0.9, 'hidden': 1.0, 'bricked': 2.2}

    def __init__(self, floor, along, x, z, kind, note=''):
        self.floor, self.along, self.x, self.z, self.kind, self.note = floor, along, x, z, kind, note
        self.width = self.WIDTH[kind]


ROOMS, DOORS, THINGS, HIDES, WEAK, STORY = [], [], [], [], [], []


def room(*a, **k): ROOMS.append(Room(*a, **k))
def door(*a, **k): DOORS.append(Door(*a, **k))
def thing(floor, kind, x, z, w, d, turn=0): THINGS.append((floor, kind, x, z, w, d, turn))
def hide(floor, x, z, what): HIDES.append((floor, x, z, what))
def weak(floor, along, x, z): WEAK.append((floor, along, x, z))


def bed(f, x, z, head, kind='bed'):
    """(x, z) is the middle of the head end, at the wall."""
    w, l = {'bed': (1.0, 2.1), 'cot': (.5, .9), 'crib': (.8, 1.4), 'gurney': (.8, 2.0), 'bunk': (1.0, 2.0), 'fine': (1.6, 2.2)}[kind]
    dx, dz = {'N': (0, 1), 'S': (0, -1), 'W': (1, 0), 'E': (-1, 0)}[head]
    thing(f, kind, x + dx * l / 2, z + dz * l / 2, w if dz else l, l if dz else w, 'NESW'.index(head))


# ------------------------------------------------------------------------------------------------ the same on every floor
for f in FLOORS:
    n = {'B1': '0', '1F': '1', '2F': '2', '3F': '3'}[f]
    room(f, 'W', 'West corridor', 'way', -20, -34, -16, 0)
    room(f, 'E', 'East corridor', 'way', 16, -40, 20, -6)
    room(f, 'S', 'South corridor', 'way', -16, -14, 16, -10)
    room(f, 'N', 'North corridor', 'way', -16, -30, 16, -26)
    room(f, 'A', 'Main stairs', 'stairs', -16, -20, -10, -14)
    room(f, 'B', 'North stairs', 'stairs', -20, -40, -16, -34)
    room(f, 'C', 'South stairs', 'stairs', 16, -6, 20, 0)
    room(f, 'L1', 'Lift 1', 'stairs', -10, -16, -8, -14)
    room(f, 'L2', 'Lift 2', 'stairs', -8, -16, -6, -14)
    room(f, 'D', 'Air shaft', 'service', -10, -20, -6, -16)
    room(f, 'L3', 'Bed lift', 'stairs', 12, -18, 16, -14)
    door(f, 'x', -13, -14, 'double'); door(f, 'x', -18, -34, 'double'); door(f, 'x', 18, -6, 'double')
    door(f, 'x', -9, -14, 'lift'); door(f, 'x', -7, -14, 'lift'); door(f, 'z', 16, -16, 'bedlift')
    door(f, 'z', -10, -18.6, 'crawl', 'vent')
    room(f, n + '40', 'Toilets', 'service', -16, -26, -11, -20)
    room(f, n + '41', 'Toilets', 'service', -11, -26, -6, -20)
    door(f, 'x', -12.2, -26, 'single'); door(f, 'x', -9.8, -26, 'single')
    for x in (-15.1, -14.0, -12.9):
        thing(f, 'wc', x, -20.65, .9, 1.1)
    for x in (-10.1, -9.0, -7.9):
        thing(f, 'wc', x, -20.65, .9, 1.1)
    thing(f, 'basin', -15.55, -24, .6, 2.4); thing(f, 'basin', -6.45, -24, .6, 2.4)
    hide(f, -12.9, -21.8, 'toilet stall')
    if f != 'B1':
        room(f, n + '42', 'Linen + chute', 'service', 12, -22, 16, -18)
        room(f, n + '43', 'Dirty utility', 'service', 12, -26, 16, -22)
        door(f, 'z', 16, -20, 'single'); door(f, 'z', 16, -24, 'single')
        thing(f, 'chute', 12.7, -18.7, 1.0, 1.0); thing(f, 'shelf', 13.6, -21.6, 2.6, .5); thing(f, 'shelf', 14.8, -18.45, 1.8, .5)
        thing(f, 'basin', 12.45, -24, .6, 2.4); thing(f, 'shelf', 14.2, -22.4, 2.4, .5)
        room(f, 'Y', 'Courtyard' if f == '1F' else 'Open to the courtyard', 'yard', -6, -26, 6, -14)

# ------------------------------------------------------------------------------------------------ B1
f = 'B1'
room(f, '001', 'Records archive', 'staff', 0, -10, 16, 0)
room(f, '002', 'Medical store', 'service', -16, -10, 0, 0)
room(f, '003', 'Sealed room', 'hidden', -30, -10, -20, 0)
room(f, '004', 'Old changing room', 'staff', -30, -20, -20, -10)
room(f, '005', 'Kitchen', 'service', -30, -30, -20, -20)
room(f, '006', 'Food stores', 'service', -30, -40, -20, -30)
room(f, '007', 'Boiler room', 'service', -16, -40, -4, -30)
room(f, '008', 'Generator', 'service', -4, -40, 6, -30)
room(f, '009', 'Water pumps', 'service', 6, -40, 16, -30)
room(f, '010', 'Farewell room', 'dead', 20, -10, 30, 0)
room(f, '011', 'Cold room', 'dead', 20, -20, 30, -10)
room(f, '012', 'Autopsy', 'dead', 20, -30, 30, -20)
room(f, '013', 'Hearse store', 'dead', 20, -40, 30, -30)
room(f, '014', 'Old cistern', 'hidden', -6, -26, 6, -14)
room(f, '015', 'Laundry', 'service', 6, -26, 16, -18)
room(f, '016', 'Sorting', 'service', 6, -18, 12, -14)
door(f, 'x', 12, -10, 'double'); door(f, 'x', 3, -10, 'single'); door(f, 'x', -4, -10, 'double'); door(f, 'x', -13, -10, 'single')
door(f, 'z', 0, -2, 'single')
door(f, 'z', -20, -15, 'double'); door(f, 'x', -27.5, -10, 'hidden', 'behind the lockers'); door(f, 'z', -20, -5, 'bricked')
door(f, 'z', -20, -28, 'double'); door(f, 'x', -25, -30, 'double'); door(f, 'z', -20, -32, 'single'); door(f, 'x', -22.2, -20, 'single')
door(f, 'x', -10, -30, 'double'); door(f, 'x', 1, -30, 'double'); door(f, 'x', 11, -30, 'double')
door(f, 'z', -4, -36.5, 'single'); door(f, 'z', 6, -36.5, 'single')
door(f, 'z', 20, -8, 'double'); door(f, 'x', 25, -10, 'double'); door(f, 'z', 20, -15, 'double')
door(f, 'x', 28, -20, 'double'); door(f, 'z', 20, -25, 'double'); door(f, 'x', 25, -30, 'double'); door(f, 'z', 20, -36, 'double')
door(f, 'x', 18, -40, 'wide', 'hearse ramp')
door(f, 'x', 9, -26, 'double'); door(f, 'z', 16, -22, 'double'); door(f, 'x', 9, -18, 'double'); door(f, 'x', 9, -14, 'double')
door(f, 'x', 3.5, -26, 'crawl', 'grating'); door(f, 'x', -3.5, -14, 'crawl', 'grating')
for z in (-2.2, -4.0, -5.8, -7.6):
    thing(f, 'shelf', 6.4, z, 5.6, .6); thing(f, 'shelf', 12.9, z, 3.6, .6)
thing(f, 'desk', 1.8, -5.4, 1.6, .8); thing(f, 'shelf', 5.8, -.35, 6, .5)
hide(f, 15.3, -2.2, 'gap behind the shelves')
for x in (-14, -11.4, -8.8, -6.2): thing(f, 'shelf', x, -4.4, .7, 5.4)
for z in (-1.2, -2.4): thing(f, 'gas', -.8, z - 3.2, .5, .9)
thing(f, 'crate', -2.4, -.8, 1.4, 1.0); thing(f, 'crate', -10.1, -.6, 1.0, .8); thing(f, 'crate', -4.2, -.9, 1.2, 1.2)
hide(f, -3.3, -2.2, 'between the crates')
thing(f, 'ritual', -25, -4.6, 4.4, 4.4); thing(f, 'altar', -25, -.8, 2.4, .9); thing(f, 'shelf', -29.6, -4.6, .5, 4.4); thing(f, 'crate', -21.0, -1.0, 1.2, 1.2)
thing(f, 'swing', -27.5, -10.4, 1.0, .5); thing(f, 'locker', -29.05, -10.4, 1.9, .5); thing(f, 'locker', -24.6, -10.4, 4.4, .5)
thing(f, 'bench', -26, -13.6, 4.4, .45); thing(f, 'bench', -26, -16.2, 4.4, .45); thing(f, 'locker', -26.6, -19.65, 6.2, .5); thing(f, 'basin', -29.6, -14.8, .6, 3)
hide(f, -23.0, -11.4, 'empty locker')
thing(f, 'counter', -25.6, -25, 4.8, 1.2); thing(f, 'stove', -29.5, -25, .9, 5.0); thing(f, 'basin', -26.4, -20.5, 4.4, .7); thing(f, 'counter', -28.2, -29.5, 3.0, .8)
thing(f, 'hoist', -29.4, -21.1, 1.0, 1.4)
hide(f, -23.0, -23.6, 'under the counter')
for x in (-29.5, -27.4): thing(f, 'shelf', x, -34.6, .6, 6.2)
thing(f, 'cold', -23.4, -38.2, 5.6, 3.0); thing(f, 'shelf', -24.6, -34.0, 2.6, .6)
hide(f, -26.0, -36.0, 'behind the flour sacks')
for x in (-13.6, -10.2, -6.8): thing(f, 'boiler', x, -36.6, 2.4, 2.4)
thing(f, 'pipe', -10.2, -39.3, 10.4, .7); thing(f, 'crate', -14.9, -31.2, 1.6, 1.4)
hide(f, -14.9, -33.0, 'behind the coal box')
thing(f, 'engine', 1.0, -36.2, 5.2, 2.2); thing(f, 'panel', 1.2, -39.6, 6.6, .6); thing(f, 'tank', -2.7, -32.0, 1.6, 1.6)
hide(f, -3.1, -34.2, 'behind the fuel tank')
thing(f, 'tank', 9.1, -37.4, 3.0, 3.0); thing(f, 'tank', 13.2, -37.4, 3.2, 3.2); thing(f, 'pipe', 11.0, -34.4, 6.0, .7); thing(f, 'panel', 15.6, -32.6, .5, 2.4)
hide(f, 11.1, -39.3, 'between the tanks')
thing(f, 'bier', 25, -4.6, .9, 2.1)
for z in (-6.9,): thing(f, 'bench', 25, z, 3.2, .45)
thing(f, 'curtain', 25, -2.2, 4.4, .15); thing(f, 'sofa', 29.4, -4.6, .8, 2.4); thing(f, 'cross', 25, -.35, 1.2, .3)
hide(f, 25, -1.3, 'behind the curtain')
for i in range(5): thing(f, 'drawer', 29.0, -16.5 + i * 1.15, 1.7, 1.0)
thing(f, 'gurney', 23.4, -12.6, 2.0, .8, 1); thing(f, 'gurney', 23.4, -18.4, 2.0, .8, 1); thing(f, 'desk', 21.0, -11.0, 1.2, .8)
hide(f, 26.6, -11.1, 'empty drawer')
thing(f, 'slab', 25, -25.6, 1.0, 2.4); thing(f, 'slab', 28, -25.6, 1.0, 2.4); thing(f, 'basin', 29.6, -28.6, .6, 2.0); thing(f, 'shelf', 22.4, -29.6, 2.4, .5); thing(f, 'scale', 22.0, -21.0, .8, .8)
hide(f, 21.0, -28.4, 'behind the autopsy screen')
thing(f, 'hearse', 26.6, -35.6, 2.2, 5.2); thing(f, 'coffin', 21.4, -31.2, 2.0, .7, 1); thing(f, 'coffin', 21.4, -32.4, 2.0, .7, 1); thing(f, 'coffin', 22.6, -39.4, 2.0, .7, 1)
hide(f, 21.4, -33.4, 'empty coffin')
thing(f, 'nest', 0, -20, 6.4, 6.4)
for x in (7.2, 11.4): thing(f, 'washer', x, -18.75, 1.3, 1.1)
thing(f, 'washer', 6.8, -20.6, 1.1, 1.3); thing(f, 'washer', 6.8, -22.4, 1.1, 1.3); thing(f, 'linen', 13.6, -19.6, 1.8, 1.8) ; thing(f, 'counter', 11.6, -22.6, 3.0, 1.0); thing(f, 'shelf', 13.2, -25.6, 4.4, .5)
hide(f, 14.9, -18.9, 'in the sheets under the chute')
thing(f, 'shelf', 6.4, -16, .5, 2.6); thing(f, 'crate', 11.3, -16.0, 1.0, 1.6)

# ------------------------------------------------------------------------------------------------ 1F
f = '1F'
room(f, '101', 'Main lobby', 'public', -8, -10, 8, 0)
room(f, '102', 'Admissions + cashier', 'public', -16, -10, -8, 0)
room(f, '103', 'Security', 'staff', 8, -4, 16, 0)
room(f, '104', 'Pharmacy', 'public', 8, -10, 16, -4)
room(f, '105', 'Private reception', 'private', -30, -10, -20, 0)
room(f, '106', 'Private treatment', 'private', -30, -20, -20, -10)
room(f, '107', 'Canteen', 'public', -30, -30, -20, -20)
room(f, '108', 'Administration', 'staff', -30, -40, -20, -30)
room(f, '109', 'Clinic 1', 'public', -16, -40, -10, -30)
room(f, '110', 'Clinic 2', 'public', -10, -40, -4, -30)
room(f, '111', 'Laboratory', 'staff', -4, -40, 6, -30)
room(f, '112', 'Blood bank', 'staff', 6, -40, 10, -30)
room(f, '113', 'Doctor on duty', 'staff', 10, -40, 16, -30)
room(f, '114', 'Emergency waiting', 'emergency', 20, -10, 30, 0)
room(f, '115', 'Emergency hall', 'emergency', 20, -20, 30, -10)
room(f, '116', 'Resuscitation', 'emergency', 20, -26, 30, -20)
room(f, '117', 'X-ray', 'emergency', 20, -34, 30, -26)
room(f, '117b', 'Booth', 'staff', 20, -34, 23, -31, carved=True)
room(f, '118', 'Plaster room', 'emergency', 20, -40, 30, -34)
room(f, '119', 'Triage', 'emergency', 6, -26, 12, -14)
door(f, 'x', 0, 0, 'wide', 'front doors'); door(f, 'x', 0, -10, 'open'); door(f, 'x', -13.5, -10, 'single'); door(f, 'z', -8, -2, 'single'); door(f, 'z', -8, -6.5, 'hatch', 'cashier')
door(f, 'z', 8, -2, 'single'); door(f, 'x', 14.5, -10, 'single'); door(f, 'z', 8, -7, 'hatch', 'counter')
door(f, 'x', -18, 0, 'double', 'private entrance'); door(f, 'z', -20, -5, 'double'); door(f, 'x', -27, -10, 'double'); door(f, 'z', -20, -15, 'double')
door(f, 'z', -20, -28, 'double'); door(f, 'z', -20, -22, 'double'); door(f, 'z', -20, -32, 'single'); door(f, 'x', -28, -30, 'single')
door(f, 'x', -13, -30, 'single'); door(f, 'x', -7, -30, 'single'); door(f, 'z', -10, -35.8, 'single')
door(f, 'x', 1, -30, 'double'); door(f, 'x', 8, -30, 'single'); door(f, 'z', 6, -37.5, 'single'); door(f, 'x', 13, -30, 'single'); door(f, 'z', 16, -37, 'single')
door(f, 'z', 20, -8, 'double'); door(f, 'z', 30, -4, 'double', 'walk-in'); door(f, 'x', 22.5, -10, 'double')
door(f, 'z', 30, -15, 'wide', 'ambulance'); door(f, 'z', 20, -15, 'double'); door(f, 'x', 28.0, -20, 'double'); door(f, 'z', 20, -23, 'double')
door(f, 'z', 20, -28.5, 'double'); door(f, 'z', 23, -32.5, 'single'); door(f, 'x', 27.5, -34, 'single'); door(f, 'z', 20, -37, 'double')
door(f, 'x', 9, -14, 'double'); door(f, 'x', 9, -26, 'double')
door(f, 'x', 3, -14, 'double', 'garden door'); door(f, 'x', -3, -26, 'double', 'garden door')
door(f, 'x', -18, -40, 'double', 'fire exit'); door(f, 'x', 18, 0, 'double', 'fire exit')
thing(f, 'reception', 0, -6.4, 4.4, 1.2)
for x in (-4.4, 4.4):
    for z in (-1.9, -3.4): thing(f, 'bench', x, z, 2.8, .5)
thing(f, 'plant', -7.4, -9.3, .8, .8); thing(f, 'plant', 7.4, -9.3, .8, .8)
hide(f, 0, -8.0, 'behind the reception')
thing(f, 'counter', -9.0, -6.5, .8, 3.6); thing(f, 'desk', -12.6, -2.0, 1.8, .9); thing(f, 'desk', -12.6, -4.6, 1.8, .9); thing(f, 'shelf', -15.6, -4, .5, 5.0); thing(f, 'safe', -15.3, -8.6, .9, .9)
hide(f, -14.4, -.8, 'under the desk')
thing(f, 'desk', 13.2, -.7, 2.4, .8); thing(f, 'panel', 15.6, -2.2, .5, 2.4); thing(f, 'locker', 10.6, -3.65, 2.6, .5)
for x in (9.8, 11.7, 13.6): thing(f, 'shelf', x, -6.5, .6, 2.6)
thing(f, 'counter', 15.5, -6.2, .7, 2.6)
hide(f, 12.6, -4.6, 'behind the medicine shelves')
thing(f, 'sofa', -29.3, -5, .9, 2.8); thing(f, 'sofa', -25.6, -.75, 2.8, .9); thing(f, 'round', -26.4, -4.0, 1.2, 1.2); thing(f, 'reception', -23.2, -8.2, 2.6, .9); thing(f, 'plant', -20.8, -.8, .8, .8); thing(f, 'plant', -29.2, -.8, .8, .8)
hide(f, -28.0, -7.9, 'behind the curtains')
bed(f, -29.7, -13.2, 'W', 'fine'); bed(f, -29.7, -17.2, 'W', 'fine'); thing(f, 'cabinet', -22.6, -19.6, 3.4, .5); thing(f, 'desk', -23.4, -11.9, 1.8, .9); thing(f, 'monitor', -29.4, -15.2, .7, .8)
hide(f, -26.6, -19.2, 'under the bed')
for x in (-27.6, -24.0):
    for z in (-22.6, -25.2): thing(f, 'round', x, z, 1.3, 1.3)
thing(f, 'counter', -26.0, -28.0, 4.6, .9); thing(f, 'hoist', -29.4, -21.1, 1.0, 1.4)
hide(f, -25.0, -29.2, 'behind the food counter')
for z in (-32.6, -35.2, -37.8): thing(f, 'desk', -26.4, z, 1.8, .9)
thing(f, 'shelf', -29.6, -35.2, .5, 6.4); thing(f, 'shelf', -23.6, -39.6, 4.6, .5); thing(f, 'desk', -22.4, -36.4, 1.8, .9)
hide(f, -28.4, -37.6, 'under the desk')
for x in (-15.4, -9.4):
    thing(f, 'exam', x + .25, -38.0, .9, 2.0); thing(f, 'desk', x + 2.6, -33.8, 1.7, .9); thing(f, 'basin', x, -33.6, .6, 1.2); thing(f, 'curtain', x + 1.6, -38.0, .15, 2.6)
hide(f, -14.4, -36.6, 'behind the curtain')
thing(f, 'counter', 1, -39.5, 7.6, .8); thing(f, 'counter', 1, -35.2, 5.2, 1.2); thing(f, 'cabinet', -3.6, -34.6, .5, 4.4)
hide(f, 1.0, -36.6, 'under the bench')
thing(f, 'cold', 8.0, -39.3, 3.2, 1.0); thing(f, 'cold', 6.6, -34.0, .8, 3.4)
bed(f, 15.6, -39.2, 'E'); thing(f, 'desk', 11.0, -36.6, .9, 1.8); thing(f, 'locker', 10.4, -32.6, .5, 2.4)
hide(f, 11.4, -39.2, 'wardrobe')
for z in (-1.4, -3.0, -4.6, -6.2): thing(f, 'bench', 25.2, z, 4.0, .5)
thing(f, 'cold', 20.7, -4.0, .9, 1.2); thing(f, 'phone', 29.7, -8.6, .4, .9); thing(f, 'counter', 27.3, -9.4, 2.4, .7); thing(f, 'plant', 21.0, -.8, .8, .8)
hide(f, 21.0, -2.6, 'behind the vending machine')
for x in (21.7, 25.0): bed(f, x, -19.7, 'N')
thing(f, 'curtain', 23.3, -18.6, .15, 2.2); thing(f, 'curtain', 26.4, -18.6, .15, 2.2)
for x in (25.6,): bed(f, x, -10.3, 'S')
bed(f, 28.8, -10.3, 'S'); thing(f, 'curtain', 27.2, -11.4, .15, 2.2); thing(f, 'cart', 23.8, -14.6, .7, 1.0)
hide(f, 24.4, -11.1, 'behind the curtain')
thing(f, 'optable', 25, -22.8, .9, 2.1); thing(f, 'monitor', 26.6, -23.6, .7, .8); thing(f, 'cabinet', 24.0, -25.65, 5.4, .5); thing(f, 'cart', 23.0, -21.6, .7, 1.0)
hide(f, 29.0, -25.2, 'behind the oxygen')
thing(f, 'xray', 26.4, -30.0, 2.4, 1.2); thing(f, 'stand', 29.6, -30, .5, 1.4); thing(f, 'cabinet', 24.4, -26.4, 3.6, .5); thing(f, 'panel', 21.5, -33.6, 2.2, .6)
hide(f, 29.2, -27.0, 'lead screen')
thing(f, 'exam', 24.4, -37.4, .9, 2.0); thing(f, 'basin', 28.0, -39.6, 2.6, .6); thing(f, 'shelf', 22.2, -39.65, 3.2, .5); thing(f, 'shelf', 29.65, -36.6, .5, 2.6)
thing(f, 'desk', 7.0, -17.6, .9, 1.8); thing(f, 'desk', 7.0, -22.4, .9, 1.8); thing(f, 'curtain', 11.0, -17.6, 1.8, .15); thing(f, 'curtain', 11.0, -22.4, 1.8, .15); thing(f, 'exam', 11.4, -20, .9, 2.0)
hide(f, 11.3, -23.4, 'behind the curtain')
thing(f, 'tree', 0, -20, 2.4, 2.4); thing(f, 'grate', -3.6, -16.8, 1.8, 1.8); thing(f, 'bench', 3.6, -22.6, 2.4, .5); thing(f, 'bench', -3.6, -21.4, .5, 2.4)
hide(f, 4.9, -24.9, 'behind the bushes')
thing(f, 'bench', -4.5, -13.55, 3.0, .5); thing(f, 'bench', 11.5, -26.45, 2.4, .5); thing(f, 'gurney', 19.5, -32.6, .8, 2.0)

# ------------------------------------------------------------------------------------------------ 2F
f = '2F'
room(f, '201', 'Maternity ward', 'mother', -16, -10, -2, 0)
room(f, '202', 'Newborn nursery', 'mother', -2, -10, 8, 0)
room(f, '203', "Nurses' station", 'staff', 8, -10, 16, -5)
room(f, '204', 'Milk + bath', 'mother', 8, -5, 16, 0)
room(f, '205', 'Delivery room 1', 'mother', -30, -10, -20, 0)
room(f, '206', 'Labor room', 'mother', -30, -20, -20, -10)
room(f, '207', 'Family waiting', 'public', -30, -30, -20, -20)
room(f, '208', "Doctors' lounge", 'staff', -30, -40, -20, -30)
room(f, '209', 'Staff lockers', 'staff', -16, -40, -10, -30)
room(f, '210', 'On-call beds', 'staff', -10, -40, -4, -30)
room(f, '211', 'Drug store', 'staff', -4, -40, 0, -30)
room(f, '212', 'Intensive care', 'surgery', 0, -40, 16, -30)
room(f, '213', 'Operating room 1', 'surgery', 20, -10, 30, 0)
room(f, '214', 'Scrub + prep', 'surgery', 20, -16, 30, -10)
room(f, '215', 'Operating room 2', 'surgery', 20, -26, 30, -16)
room(f, '216', 'Recovery', 'surgery', 20, -34, 30, -26)
room(f, '217', 'Sterile supply', 'surgery', 20, -40, 30, -34)
room(f, '218', "Surgeons' changing", 'staff', 6, -26, 12, -14)
door(f, 'x', -9, -10, 'double'); door(f, 'x', 6.5, -10, 'single'); door(f, 'x', 1.5, -10, 'hatch', 'baby window'); door(f, 'z', -2, -8, 'single')
door(f, 'x', 12, -10, 'double'); door(f, 'z', 8, -7.5, 'single'); door(f, 'z', 8, -2.5, 'single'); door(f, 'x', 14.5, -5, 'single')
door(f, 'z', -20, -5, 'double'); door(f, 'z', -20, -15, 'double'); door(f, 'x', -25, -10, 'double')
door(f, 'z', -20, -28, 'double'); door(f, 'z', -20, -22, 'double'); door(f, 'z', -20, -32, 'double'); door(f, 'x', -22.4, -30, 'single')
door(f, 'x', -13, -30, 'single'); door(f, 'x', -7, -30, 'single'); door(f, 'z', -10, -37.5, 'single'); door(f, 'x', -2, -30, 'single'); door(f, 'z', 0, -37.5, 'single')
door(f, 'x', 4, -30, 'double'); door(f, 'x', 12, -30, 'double'); door(f, 'z', 16, -35, 'double')
door(f, 'z', 20, -8, 'double'); door(f, 'x', 24, -10, 'double'); door(f, 'z', 20, -13, 'double'); door(f, 'x', 24, -16, 'double'); door(f, 'z', 20, -21, 'double')
door(f, 'x', 28, -26, 'double'); door(f, 'z', 20, -30, 'double'); door(f, 'x', 26, -34, 'single'); door(f, 'z', 20, -37, 'double')
door(f, 'x', 9, -14, 'double'); door(f, 'x', 9, -26, 'double')
for x in (-14.6, -11.8, -9.0, -6.2): bed(f, x, -.3, 'S'); thing(f, 'cot', x + 1.2, -.8, .5, .9)
for x in (-14.6, -12.0): bed(f, x, -9.7, 'N')
bed(f, -5.0, -9.7, 'N')
hide(f, -13.3, -8.7, 'under the bed')
for z in (-1.6, -3.7, -5.8):
    for x in (0.0, 1.5, 3.0, 4.5): thing(f, 'cot', x, z, .5, .9)
thing(f, 'desk', 7.0, -5.0, .8, 1.6); thing(f, 'cabinet', -1.65, -3.4, .5, 4.4)
hide(f, 6.9, -.8, 'behind the incubators')
thing(f, 'reception', 12, -7.0, 4.4, .9); thing(f, 'cabinet', 15.6, -7.4, .5, 2.6)
hide(f, 9.8, -5.7, 'under the desk')
thing(f, 'counter', 11.6, -.5, 5.4, .8); thing(f, 'cold', 15.5, -1.4, .8, 1.6); thing(f, 'basin', 11.0, -4.6, 3.0, .6)
thing(f, 'optable', -25.4, -4.4, .9, 2.1); thing(f, 'crib', -28.4, -2.0, 1.4, .8, 3); thing(f, 'cabinet', -29.65, -6.4, .5, 4.0); thing(f, 'cart', -23.6, -3.4, .7, 1.0); thing(f, 'basin', -23.0, -.45, 3.0, .6)
hide(f, -28.4, -9.2, 'behind the screen')
for z in (-12.4, -15.2, -18.2): bed(f, -29.7, z, 'W')
bed(f, -22.4, -19.7, 'N'); thing(f, 'curtain', -28.6, -13.8, 2.4, .15); thing(f, 'curtain', -28.6, -16.7, 2.4, .15)
hide(f, -26.0, -18.6, 'behind the curtain')
for x in (-28.4, -25.2): thing(f, 'sofa', x, -20.75, 2.2, .9)
thing(f, 'round', -26.8, -23.6, 1.1, 1.1); thing(f, 'sofa', -29.3, -26.4, .9, 2.4); thing(f, 'plant', -29.2, -29.2, .8, .8); thing(f, 'bench', -26.0, -29.5, 3.0, .5)
hide(f, -23.0, -20.9, 'behind the plants')
thing(f, 'coffee', -26.8, -39.5, 4.6, .8); thing(f, 'sofa', -29.3, -34.4, .9, 2.8); thing(f, 'round', -26.4, -35.4, 1.5, 1.5); thing(f, 'sofa', -23.8, -36.6, .9, 2.2); thing(f, 'sofa', -27.0, -30.8, 2.6, .9)
hide(f, -21.0, -39.2, 'in the wardrobe')
thing(f, 'locker', -15.65, -35, .5, 7.6); thing(f, 'locker', -10.4, -33.6, .5, 4.6); thing(f, 'bench', -13.1, -36.0, .45, 4.0)
hide(f, -14.6, -39.2, 'empty locker')
for z in (-34.0, -39.0): thing(f, 'bunk', -5.3, z, 2.0, 1.0, 1)
thing(f, 'bunk', -8.7, -34.6, 2.0, 1.0, 3); thing(f, 'desk', -4.7, -36.6, .8, 1.4)
hide(f, -8.7, -33.4, 'under the bunk')
thing(f, 'shelf', -3.65, -35.2, .5, 8.0); thing(f, 'shelf', -.35, -33.8, .5, 4.6); thing(f, 'safe', -1.6, -39.4, .9, .9)
for x in (2.2, 5.4, 8.6, 11.8, 14.6): bed(f, x, -39.7, 'N'); thing(f, 'monitor', x - 1.1, -39.3, .7, .8)
thing(f, 'reception', 8, -32.6, 3.6, .9); bed(f, 15.7, -31.9, 'E')
hide(f, 7.0, -38.6, 'between the machines')
thing(f, 'optable', 25, -4.6, .9, 2.1); thing(f, 'lamp', 25, -4.6, 1.6, 1.6); thing(f, 'monitor', 26.9, -5.6, .7, .8); thing(f, 'cart', 23.0, -4.0, .7, 1.0); thing(f, 'cabinet', 27.0, -.4, 4.0, .5); thing(f, 'cabinet', 29.65, -5, .5, 4)
hide(f, 21.0, -1.6, 'behind the gas bottles')
thing(f, 'basin', 28.2, -15.6, 3.0, .6); thing(f, 'basin', 28.2, -10.4, 3.0, .6); thing(f, 'cart', 27.4, -13, 1.0, .7)
thing(f, 'optable', 25, -21.2, .9, 2.1); thing(f, 'lamp', 25, -21.2, 1.6, 1.6); thing(f, 'monitor', 26.9, -22.2, .7, .8); thing(f, 'cart', 23.0, -20.6, .7, 1.0); thing(f, 'cabinet', 29.65, -20.4, .5, 4.4); thing(f, 'cabinet', 23.0, -25.65, 4.0, .5)
hide(f, 21.0, -17.4, 'behind the drapes')
for x in (21.8, 24.0): bed(f, x, -33.7, 'N')
for z in (-28.6, -31.8): bed(f, 29.7, z, 'E')
bed(f, 22.4, -26.3, 'S')
hide(f, 28.6, -33.2, 'under the bed')
thing(f, 'boiler', 28.4, -38.2, 1.8, 1.8); thing(f, 'shelf', 22.6, -34.4, 3.6, .5); thing(f, 'counter', 23.8, -39.5, 4.4, .8)
thing(f, 'locker', 6.4, -20, .5, 7.0); thing(f, 'bench', 11.4, -20.6, .45, 3.6); thing(f, 'basin', 11.6, -16.6, .6, 2.0)
hide(f, 11.3, -23.8, 'in the laundry bin')
thing(f, 'gurney', 5.4, -26.5, 2.0, .8, 1); thing(f, 'gurney', 19.5, -18.2, .8, 2.0); thing(f, 'bench', -4.0, -13.55, 2.4, .5)

# ------------------------------------------------------------------------------------------------ 3F
f = '3F'
for i, x in enumerate((-16, -8, 0, 8)):
    room(f, '30%d' % (i + 1), 'Private suite %d' % (i + 1), 'private', x, -10, x + 8, 0)
    room(f, '30%db' % (i + 1), 'Bath', 'service', x, -10, x + 3, -7, carved=True)
    door(f, 'x', x + 5.5, -10, 'double' if i % 2 == 0 else 'single'); door(f, 'z', x + 3, -8.5, 'single')
    bed(f, x + 4.0, -.3, 'S', 'fine'); thing(f, 'sofa', x + .7, -2.2, .9, 2.4); thing(f, 'cabinet', x + 6.6, -.4, 1.8, .5)
    thing(f, 'wc', x + .7, -9.3, .9, 1.0); thing(f, 'bathtub', x + 1.0, -7.45, 1.7, .7)
door(f, 'z', 0, -5.0, 'single')
hide(f, -10.5, -1.3, 'under the bed'); hide(f, 5.6, -1.3, 'behind the drapes'); hide(f, 13.6, -1.3, 'wardrobe')
room(f, '305', 'Private lounge', 'private', -30, -10, -20, 0)
room(f, '306', 'Medical director', 'staff', -30, -20, -20, -10)
room(f, '307', 'Board room', 'staff', -30, -30, -20, -20)
room(f, '308', 'Chapel', 'public', -30, -40, -20, -30)
room(f, '309', 'Free ward, men', 'free', -16, -40, 6, -30)
room(f, '310', 'Ward nurse', 'staff', 6, -40, 10, -30)
room(f, '311', 'Isolation', 'free', 10, -40, 16, -30)
room(f, '312', "Children's ward", 'free', 20, -12, 30, 0)
room(f, '313', 'Playroom', 'free', 20, -20, 30, -12)
room(f, '314', 'Treatment', 'free', 20, -26, 30, -20)
room(f, '315', 'Free ward, women', 'free', 20, -40, 30, -26)
room(f, '316', 'Ward kitchen', 'service', 6, -26, 12, -14)
door(f, 'z', -20, -5, 'double'); door(f, 'z', -20, -15, 'double'); door(f, 'x', -28, -20, 'single'); door(f, 'z', -20, -25, 'double'); door(f, 'z', -20, -32, 'double')
door(f, 'x', -13, -30, 'double'); door(f, 'x', 2, -30, 'double'); door(f, 'x', 8, -30, 'single'); door(f, 'z', 6, -35, 'single'); door(f, 'x', 13, -30, 'single'); door(f, 'z', 16, -36, 'single')
door(f, 'z', 20, -9.2, 'double'); door(f, 'x', 25, -12, 'double'); door(f, 'z', 20, -16, 'double'); door(f, 'x', 27, -20, 'single'); door(f, 'z', 20, -23, 'single')
door(f, 'z', 20, -29, 'double'); door(f, 'z', 20, -37, 'double'); door(f, 'x', 25, -26, 'single')
door(f, 'x', 9, -14, 'double'); door(f, 'x', 9, -26, 'double')
thing(f, 'piano', -28.2, -2.2, 2.0, 1.6); thing(f, 'sofa', -23.6, -.75, 3.0, .9); thing(f, 'round', -25.4, -5.0, 1.3, 1.3); thing(f, 'sofa', -29.3, -7.0, .9, 2.4); thing(f, 'counter', -24.4, -9.4, 3.6, .8)
hide(f, -29.2, -.7, 'behind the piano')
thing(f, 'desk', -26.4, -15.0, 1.2, 2.6); thing(f, 'shelf', -29.6, -14.8, .5, 6.0); thing(f, 'sofa', -23.0, -11.0, 2.8, .9); thing(f, 'safe', -29.3, -10.8, .9, .9)
hide(f, -27.5, -11.0, 'under the desk')
thing(f, 'table', -25.4, -25, 2.0, 5.6); thing(f, 'cabinet', -29.65, -25, .5, 4.4)
hide(f, -23.2, -29.2, 'behind the flags')
for z in (-34.8, -36.2, -37.6): thing(f, 'pew', -24.2, z, 3.4, .5)
thing(f, 'altar', -25.0, -39.2, 2.4, .9); thing(f, 'confess', -29.2, -33.0, 1.2, 2.2)
hide(f, -27.8, -31.2, 'confessional')
for x in (-14.8, -12.4, -10.0, -7.6, -5.2, -2.8, -.4, 2.0, 4.4): bed(f, x, -39.7, 'N')
for x in (-9.6, -7.2, -4.8, -2.4): bed(f, x, -30.3, 'S')
thing(f, 'basin', -15.55, -33.6, .6, 2.0); thing(f, 'cart', -5.4, -35.4, 1.0, .7); thing(f, 'mattress', -13.2, -35.0, 2.0, .9); thing(f, 'mattress', .8, -35.2, 2.0, .9)
hide(f, -6.4, -38.6, 'under the bed')
thing(f, 'desk', 8.6, -36.6, 1.8, .9); thing(f, 'cabinet', 8, -39.6, 3.2, .5); thing(f, 'cabinet', 9.65, -33.0, .5, 2.6)
hide(f, 6.9, -38.2, 'under the desk')
bed(f, 11.0, -39.7, 'N'); bed(f, 14.8, -39.7, 'N'); thing(f, 'glass', 13.0, -38.4, .15, 2.8); thing(f, 'basin', 10.45, -33.0, .6, 1.6)
for z in (-1.4, -3.8, -6.2, -8.6): bed(f, 29.7, z, 'E', 'crib')
for z in (-1.4, -3.8, -6.2): bed(f, 20.3, z, 'W', 'crib')
thing(f, 'toys', 25, -4.0, 2.4, 1.6)
hide(f, 22.6, -.8, 'under the crib')
thing(f, 'house', 28.0, -18.2, 2.4, 1.8); thing(f, 'round', 24.6, -16.6, 1.3, 1.3); thing(f, 'toys', 22.0, -19.0, 1.8, 1.2); thing(f, 'horse', 28.6, -14.2, .6, 1.3); thing(f, 'shelf', 22.0, -12.4, 2.8, .5)
hide(f, 28.0, -16.7, 'toy house')
thing(f, 'exam', 24.0, -22.6, .9, 2.0); thing(f, 'cabinet', 29.65, -23, .5, 4.0); thing(f, 'basin', 22.0, -25.6, 2.4, .6)
for z in (-27.4, -29.8, -32.2, -34.6, -37.0, -39.2): bed(f, 29.7, z, 'E')
for z in (-31.6, -34.0, -39.2): bed(f, 20.3, z, 'W')
hide(f, 28.6, -38.1, 'under the bed')
thing(f, 'counter', 6.5, -20, .8, 6.0); thing(f, 'stove', 11.5, -18.2, .8, 2.0); thing(f, 'cold', 11.5, -22.6, .8, 2.0)
hide(f, 11.3, -24.6, 'behind the food trolley')
for x in (-4.6, -1.4): thing(f, 'gurney', x, -26.5, 2.0, .8, 1)
thing(f, 'gurney', 19.5, -33.2, .8, 2.0); thing(f, 'plant', 1.0, -13.4, .8, .8); thing(f, 'plant', -4.4, -13.4, .8, .8)

# ------------------------------------------------------------------------------------------------ walls it can break
for f, along, x, z in [('B1', 'z', -20, -5), ('B1', 'z', -6, -23), ('B1', 'z', 6, -16), ('B1', 'z', 0, -7), ('B1', 'x', 23, -20),
                       ('1F', 'z', -16, -7), ('1F', 'z', 16, -7), ('1F', 'x', 24, -26), ('1F', 'z', -20, -18), ('1F', 'z', -4, -33),
                       ('2F', 'x', -28, -20), ('2F', 'z', -2, -5), ('2F', 'z', -10, -33.5), ('2F', 'z', 16, -32), ('2F', 'x', 24, -26),
                       ('3F', 'z', -8, -5), ('3F', 'z', 8, -5), ('3F', 'z', 10, -35.4), ('3F', 'x', -24, -30), ('3F', 'x', 22, -26)]:
    weak(f, along, x, z)

# ------------------------------------------------------------------------------------------------ the story, in its order
# number, floor, x, z, room, what happens, from the story of the maker (True) or proposed for the plan (False)
STORY = [
    (1, '1F', 28.4, -7.6, 'Emergency waiting', 'Fiona calls for help. Nobody comes.', True),
    (2, '1F', -25.2, -13.8, 'Private treatment', 'Doc, Brian, Bella: the rich first.', True),
    (3, '1F', 21.4, -24.9, 'Resuscitation', 'Too late. Aliebel dies.', True),
    (4, '1F', 11.6, -1.9, 'Security', 'The guards take Fiona home.', True),
    (5, 'B1', 26.0, -14.8, 'Cold room', 'Her son stays behind.', True),
    (6, 'B1', -22.2, -7.8, 'Sealed room', 'The ritual, and the virus.', False),
    (7, '2F', -14.4, -31.2, 'Staff lockers', '"Dr. Clara" starts work.', True),
    (8, '2F', 5.8, -7.5, 'Newborn nursery', 'A baby is gone.', True),
    (9, '2F', -28.6, -37.6, "Doctors' lounge", 'She serves the coffee.', True),
    (10, 'B1', 4.6, -15.4, 'Old cistern', 'The monster makes its nest.', False),
    (11, '1F', 28.9, -13.0, 'Ambulance doors', 'One infected is driven to Waipu.', False),
]

NO_WINDOW = {'117', '117b', '213', '215', '217', '104', '112', '211'}


def windows(f):
    """Middle of each window, 1.4 m wide: one in every other meter of the outer walls, and onto the courtyard."""
    out = []
    if f == 'B1': return out
    def free(along, x, z):
        return all(d.floor != f or d.along != along or (d.z != z if along == 'x' else d.x != x) or abs(d.x - x) + abs(d.z - z) > d.width / 2 + .85 for d in DOORS)
    for r in ROOMS:
        if r.floor != f or r.kind == 'stairs' or r.number in NO_WINDOW or r.carved or r.name in ('Air shaft', 'Toilets'): continue
        if r.kind == 'yard':
            out += [('x', x, z) for z in (r.z0, r.z1) for x in range(r.x0 + 1, r.x1, 2) if free('x', x, z)]
            continue
        for along, edge, lo, hi in (('x', NORTH, r.x0, r.x1), ('x', SOUTH, r.x0, r.x1), ('z', WEST, r.z0, r.z1), ('z', EAST, r.z0, r.z1)):
            if edge != {(NORTH, 'x'): r.z0, (SOUTH, 'x'): r.z1, (WEST, 'z'): r.x0, (EAST, 'z'): r.x1}[(edge, along)]: continue
            n = max(1, int((hi - lo) // 2.5))
            for i in range(n):
                p = lo + (hi - lo) * (i + .5) / n
                q = (p, edge) if along == 'x' else (edge, p)
                if free(along, *q): out.append((along, *q))
    return out
