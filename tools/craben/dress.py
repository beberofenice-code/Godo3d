"""What the floors of Craben Hospital look like beyond the plan: which surface each room has, its lamps, its signs, and the
small things that lie about. plan.py says where walls, doors and furniture are."""
from plan import ROOMS, DOORS

# Kind of room: walls, floor, ceiling.
STYLE = {'way': ('w_way', 'f_way', 'c_tiles'), 'public': ('w_staff', 'f_way', 'c_tiles'), 'emergency': ('w_emergency', 'f_emergency', 'c_tiles'), 'private': ('w_private', 'f_private', 'c_plain'),
         'staff': ('w_staff', 'f_staff', 'c_tiles'), 'service': ('w_service', 'f_service', 'c_plain'), 'yard': ('w_outside', 'f_outside', None)}
OWN = {'101': ('w_public', 'f_public', 'c_plain'), '107': ('w_staff', 'f_way', 'c_tiles'), '111': ('w_service', 'f_service', 'c_tiles'), '112': ('w_service', 'f_service', 'c_tiles'),
       '104': ('w_service', 'f_staff', 'c_tiles'), '117b': ('w_staff', 'f_staff', 'c_tiles')}

# Below the first floor the kinds look different.
STYLE_OF = {'B1': {'way': ('w_service', 'f_service', 'c_plain'), 'staff': ('w_staff', 'f_staff', 'c_plain'), 'service': ('w_service', 'f_service', 'c_plain'), 'dead': ('w_emergency', 'f_service', 'c_plain'), 'hidden': ('w_outside', 'f_service', 'c_plain')},
    '2F': {'mother': ('w_private', 'f_staff', 'c_plain'), 'surgery': ('w_emergency', 'f_emergency', 'c_tiles')},
    '3F': {'free': ('w_service', 'f_service', 'c_plain'), 'staff': ('w_staff', 'f_staff', 'c_plain')}}
OWN |= {'306': ('w_private', 'f_private', 'c_plain'), '307': ('w_private', 'f_private', 'c_plain'), '308': ('w_public', 'f_private', 'c_plain'), '312': ('w_staff', 'f_staff', 'c_plain'), '313': ('w_staff', 'f_private', 'c_plain'),
        '002': ('w_service', 'f_staff', 'c_plain'), '007': ('w_outside', 'f_staff', 'c_plain'), '008': ('w_outside', 'f_staff', 'c_plain'), '009': ('w_outside', 'f_service', 'c_plain'), '013': ('w_outside', 'f_staff', 'c_plain'), '010': ('w_private', 'f_private', 'c_plain'), '005': ('w_emergency', 'f_emergency', 'c_plain'),
        '040': ('w_service', 'f_service', 'c_plain'), '041': ('w_service', 'f_service', 'c_plain')}

WHITE, COLD, WARM, RED, GREEN, BLUE = (.86, 1.0, .88), (.70, .92, 1.0), (1.0, .70, .38), (1.0, .10, .05), (.15, 1.0, .5), (.35, .62, 1.0)

# Long tubes on the ceiling: x, z, along, state. on: burns. fails: goes on and off. off: dark. hang: dark, one end came down.
TUBES = {'1F': [
    # Corridors, east first: that is where he comes from.
    (18, -38, 'z', 'off'), (18, -33.5, 'z', 'on'), (18, -28, 'z', 'off'), (18, -23, 'z', 'fails'), (18, -18, 'z', 'off'), (18, -12.5, 'z', 'on'), (18, -8, 'z', 'off'),
    (13, -12, 'x', 'off'), (8.5, -12, 'x', 'on'), (4, -12, 'x', 'hang'), (-1, -12, 'x', 'off'), (-6, -12, 'x', 'fails'), (-12, -12, 'x', 'off'),
    (-18, -3, 'z', 'off'), (-18, -8, 'z', 'off'), (-18, -13, 'z', 'on'), (-18, -18.5, 'z', 'off'), (-18, -24, 'z', 'off'), (-18, -29, 'z', 'on'), (-18, -32.6, 'z', 'off'),
    (-11.5, -28, 'x', 'off'), (-6.5, -28, 'x', 'off'), (-1, -28, 'x', 'on'), (4.5, -28, 'x', 'off'), (10.5, -28, 'x', 'on'),
    # Emergency
    (23, -8, 'x', 'on'), (27.5, -8, 'x', 'off'), (23, -3.5, 'x', 'off'), (27.5, -3.5, 'x', 'off'),
    (22.5, -17.5, 'x', 'off'), (27.5, -17.5, 'x', 'hang'), (22.5, -12.6, 'x', 'on'), (27.5, -12.6, 'x', 'on'),
    (22, -23.4, 'z', 'off'), (28.2, -23.4, 'z', 'off'), (22.2, -28.6, 'x', 'off'), (27.4, -28.6, 'x', 'off'), (27.4, -32, 'x', 'off'), (23.4, -37.4, 'x', 'on'), (27.4, -37.4, 'x', 'off'),
    (9, -17, 'x', 'on'), (9, -23, 'x', 'off'),
    # Round the lobby
    (-12, -3, 'x', 'on'), (-12, -7.6, 'x', 'off'), (11.2, -7, 'x', 'off'), (13.6, -7, 'x', 'on'), (12, -2, 'x', 'off'),
    # West and north
    (-25, -23.6, 'x', 'off'), (-25, -27, 'x', 'on'), (-24.6, -33, 'x', 'off'), (-24.6, -37, 'x', 'off'),
    (-13, -33.4, 'x', 'on'), (-13, -37.4, 'x', 'off'), (-7, -33.4, 'x', 'off'), (-7, -37.4, 'x', 'off'),
    (-1.6, -33, 'x', 'off'), (3.6, -33, 'x', 'off'), (1, -37.6, 'x', 'on'), (8, -35.6, 'z', 'off'), (13, -36.8, 'x', 'off'), (13, -32.6, 'x', 'off'),
    (-13.4, -23, 'x', 'on'), (-8.6, -23, 'x', 'off'), (14, -24, 'z', 'on'), (14.2, -20.2, 'z', 'off')],
    'B1': [
    # From the south stairs up the east corridor, and round.
    (18, -10.5, 'z', 'on'), (18, -16, 'z', 'off'), (18, -20.6, 'z', 'on'), (18, -27, 'z', 'fails'), (18, -33, 'z', 'off'), (18, -37.6, 'z', 'on'),
    (13, -12, 'x', 'off'), (7.5, -12, 'x', 'on'), (2, -12, 'x', 'hang'), (-4, -12, 'x', 'fails'), (-9.6, -12, 'x', 'off'), (-14.2, -12, 'x', 'on'),
    (12.6, -28, 'x', 'off'), (6.4, -28, 'x', 'on'), (0, -28, 'x', 'off'), (-6, -28, 'x', 'on'), (-12.6, -28, 'x', 'off'),
    (-18, -4, 'z', 'off'), (-18, -9, 'z', 'on'), (-18, -16, 'z', 'off'), (-18, -22, 'z', 'on'), (-18, -29.5, 'z', 'off'),
    # The archive and the store
    (6.4, -3.1, 'x', 'on'), (12.9, -3.1, 'x', 'off'), (6.4, -6.7, 'x', 'off'), (12.9, -6.7, 'x', 'on'), (4, -9, 'x', 'off'), (1.6, -3.4, 'z', 'on'),
    (-12.7, -4.4, 'z', 'off'), (-10.1, -4.4, 'z', 'on'), (-7.5, -4.4, 'z', 'off'), (-3.4, -5.2, 'z', 'on'), (-12, -8.6, 'x', 'off'),
    # Machines
    (-12, -32.4, 'x', 'on'), (-7.4, -32.4, 'x', 'off'), (1.4, -32.2, 'x', 'on'), (-1.6, -38.5, 'x', 'off'), (3.6, -38.5, 'x', 'on'), (11, -32, 'x', 'on'), (11, -35.4, 'x', 'off'),
    # Kitchen, stores, lockers
    (-25, -22.6, 'x', 'on'), (-25, -27.6, 'x', 'off'), (-25, -32, 'x', 'off'), (-24, -35.4, 'x', 'on'), (-25, -12.4, 'x', 'on'), (-25, -17.6, 'x', 'off'),
    # The dead
    (25, -13, 'x', 'off'), (24, -16.6, 'x', 'on'), (23, -28.4, 'x', 'off'), (22, -23, 'z', 'on'), (23.6, -33.4, 'z', 'on'), (24, -38, 'x', 'off'),
    # Laundry, toilets
    (10, -20.6, 'x', 'on'), (13, -24, 'x', 'off'), (9, -16, 'x', 'on'), (-13.4, -23, 'x', 'on'), (-8.6, -23, 'x', 'off')],
    '2F': [
    # From the main stairs along the south corridor, and round.
    (-13, -12, 'x', 'fails'), (-7, -12, 'x', 'off'), (-1.5, -12, 'x', 'on'), (4, -12, 'x', 'off'), (9.5, -12, 'x', 'on'), (14, -12, 'x', 'off'),
    (18, -8.6, 'z', 'on'), (18, -14, 'z', 'off'), (18, -20, 'z', 'on'), (18, -26, 'z', 'off'), (18, -31.4, 'z', 'fails'), (18, -37.4, 'z', 'off'),
    (12.4, -28, 'x', 'off'), (6, -28, 'x', 'on'), (0, -28, 'x', 'off'), (-6, -28, 'x', 'hang'), (-12.6, -28, 'x', 'on'),
    (-18, -3.4, 'z', 'off'), (-18, -9, 'z', 'on'), (-18, -15, 'z', 'off'), (-18, -21, 'z', 'on'), (-18, -26.4, 'z', 'off'), (-18, -31.6, 'z', 'on'),
    # Nurses, milk, ward
    (12, -8.4, 'x', 'on'), (12, -3, 'x', 'on'), (-25, -13, 'x', 'on'), (-25, -17.4, 'x', 'off'), (-25, -7, 'x', 'off'), (-24, -2.6, 'x', 'on'),
    # Lounge, lockers, bunks, drugs
    (-24, -33, 'x', 'on'), (-26, -37.6, 'x', 'off'), (-13, -33, 'x', 'on'), (-13, -37.6, 'x', 'off'), (-7, -37, 'x', 'off'), (-2, -34, 'z', 'on'),
    # Intensive care
    (3.4, -36.4, 'x', 'off'), (8, -36.4, 'x', 'on'), (12.6, -36.4, 'x', 'off'), (3, -31.6, 'x', 'on'), (12.6, -31.6, 'x', 'on'),
    # Surgery
    (22.4, -2.4, 'x', 'off'), (27.6, -7.6, 'x', 'on'), (25, -13, 'x', 'on'), (22.6, -18.4, 'x', 'on'), (27.6, -23.6, 'x', 'off'), (25, -30, 'x', 'on'), (24.4, -37, 'x', 'on'), (9, -20, 'z', 'on'),
    (-13.4, -23, 'x', 'on'), (-8.6, -23, 'x', 'off'), (14, -24, 'z', 'on'), (14.2, -20.2, 'z', 'off')],
    '3F': [
    # From the main stairs along the south corridor, and round. Nobody has changed a tube up here for years.
    (-13, -12, 'x', 'on'), (-7, -12, 'x', 'off'), (-1.5, -12, 'x', 'hang'), (4, -12, 'x', 'on'), (9.5, -12, 'x', 'off'), (14, -12, 'x', 'fails'),
    (18, -8.6, 'z', 'off'), (18, -14, 'z', 'on'), (18, -20, 'z', 'off'), (18, -26, 'z', 'on'), (18, -31.4, 'z', 'off'), (18, -37.4, 'z', 'on'),
    (12.4, -28, 'x', 'off'), (6, -28, 'x', 'on'), (0, -28, 'x', 'hang'), (-6, -28, 'x', 'on'), (-12.6, -28, 'x', 'off'),
    (-18, -3.4, 'z', 'on'), (-18, -9, 'z', 'off'), (-18, -15, 'z', 'fails'), (-18, -21, 'z', 'off'), (-18, -26.4, 'z', 'on'), (-18, -31.6, 'z', 'off'),
    # The free wards
    (-12.8, -34.8, 'x', 'on'), (-8.2, -34.8, 'x', 'off'), (-3.6, -34.8, 'x', 'on'), (2.6, -34.8, 'x', 'on'), (8, -36.6, 'z', 'on'), (8, -32, 'z', 'off'), (11.6, -35, 'z', 'off'), (14.6, -34, 'z', 'on'),
    (25, -29, 'x', 'on'), (25, -33.4, 'x', 'off'), (25, -37.6, 'x', 'on'), (25, -23, 'x', 'on'),
    # The children, and the kitchen
    (25, -9, 'x', 'off'), (25, -3, 'x', 'off'), (9, -23, 'x', 'on'), (9, -17, 'x', 'off'),
    (-13.4, -23, 'x', 'on'), (-8.6, -23, 'x', 'off'), (14, -24, 'z', 'on'), (14.2, -20.2, 'z', 'off')]}
# Round shades in the lobby and in the private rooms: x, z, on.
SHADES = {'1F': [(-4.5, -3, True), (0, -3, False), (4.5, -3, False), (-4.5, -7.4, False), (4.5, -7.4, True), (-25, -5, True), (-25, -15.2, False)],
    'B1': [(22.6, -5, True), (27.4, -5, False)],
    '2F': [(-13, -5, False), (-9, -5, True), (-5, -5, False), (.6, -4.8, True), (4.6, -4.8, False), (-27.4, -25, True), (-22.8, -25, False), (-7.4, -32.4, True)],
    '3F': [(-10.4, -5, True), (-2.4, -5, False), (5.6, -5, True), (13.6, -5, False), (-27.4, -5, False), (-22.8, -5, True), (-25, -15, True), (-25, -22.6, False), (-25, -27.4, True), (-25, -36, False), (22.6, -3, True), (27.4, -7.6, True), (25, -16, True)]}
# Light without a fixture of its own: x, y, z, size, color, strength. Mostly of things that glow.
GLOWS = {'1F': [(23.5, 1.5, -11.9, .10, WARM, 5), (22.4, 1.35, -36.4, .1, WARM, 0)],
    'B1': [], '2F': [], '3F': []}

# Doors: which way it cannot be opened yet, and what he reads. By floor, along, x, z.
SHUT = {
    ('1F', 'z', 30, -4): 'It fell shut behind you. No handle on this side.',
    ('1F', 'x', 0, 0): 'A chain runs through both handles.',
    ('1F', 'x', -18, 0): 'Locked. A brass plate says: PRIVATE PATIENTS ONLY.',
    ('1F', 'z', 30, -15): 'The ambulance doors do not move. No power.',
    ('1F', 'x', -18, -40): 'The bar of the fire exit is chained.',
    ('1F', 'x', 18, 0): 'The fire exit is behind the stairs.',
    ('1F', 'x', -13, -14): 'Something like wet hair grows through the gap. It holds the doors.',
    ('1F', 'x', -18, -34): 'The north stairs are locked.',
    ('1F', 'x', 18, -6): 'The south stairs are locked. The sign says: BASEMENT.',
    ('1F', 'x', -9, -14): 'The lift does not come.',
    ('1F', 'x', -7, -14): 'The lift does not come.',
    ('1F', 'z', 16, -16): 'The bed lift does not come.',
    ('B1', 'x', -13, -14): 'Wet hair, down here too. It holds the doors.',
    ('B1', 'x', -18, -34): 'The north stairs are locked.',
    ('B1', 'x', -9, -14): 'The elevator does not come.',
    ('B1', 'x', -7, -14): 'The elevator does not come.',
    ('B1', 'z', 16, -16): 'The bed elevator does not come.',
    ('B1', 'z', -20, -15): 'Locked. STAFF LOCKERS.',
    ('B1', 'x', -22.2, -20): 'Locked. STAFF LOCKERS.',
    ('B1', 'x', -27.5, -10): 'It does not move. A cold draft comes through the gap.',
    ('B1', 'z', -20, -28): 'Hair holds the kitchen doors. Something heavy walks behind them.',
    ('B1', 'z', -20, -32): 'Hair has grown over the door.',
    ('B1', 'z', 20, -15): 'COLD ROOM. Locked, and the handle is ice.',
    ('B1', 'x', 25, -10): 'COLD ROOM. Locked, and the handle is ice.',
    ('B1', 'x', 28, -20): 'COLD ROOM. Locked, and the handle is ice.',
    ('B1', 'x', 18, -40): 'The ramp for the hearse. A chain runs through both handles.',
    ('2F', 'x', -18, -34): 'The north stairs are locked.',
    ('2F', 'x', 18, -6): 'Something bars the doors from the other side.',
    ('2F', 'x', -9, -14): 'The elevator does not come.',
    ('2F', 'x', -7, -14): 'The elevator does not come.',
    ('2F', 'z', 16, -16): 'The bed elevator does not come.',
    ('3F', 'x', -18, -34): 'The north stairs are locked.',
    ('3F', 'x', -9, -14): 'The elevator does not come.',
    ('3F', 'x', -7, -14): 'The elevator does not come.',
    ('3F', 'z', 16, -16): 'The bed elevator does not come.',
}

# Doors that hair has grown over, and on which side it hangs.
HAIR = {('1F', 'x', -13, -14): 1, ('B1', 'x', -13, -14): 1, ('B1', 'z', -20, -28): 1, ('B1', 'z', -20, -32): 1}

SHORT = {'Records archive': 'Archive', 'Old changing room': 'Staff lockers', 'Water pumps': 'Pumps', 'Admissions + cashier': 'Admissions', 'Doctor on duty': 'Doctor on duty', 'Emergency waiting': 'Emergency', 'Emergency hall': 'Treatment hall', 'Linen + chute': 'Linen', 'Main stairs': 'Stairs A', 'North stairs': 'Stairs B', 'South stairs': 'Stairs C',
         'Private reception': 'Private patients', 'Lift 1': 'Lift 1', 'Lift 2': 'Lift 2', 'Bed lift': 'Bed lift',
         'Maternity ward': 'Maternity', 'Newborn nursery': 'Newborns', "Nurses' station": 'Nurses', 'Milk + bath': 'Milk and bath', 'Delivery room 1': 'Delivery', 'Labor room': 'Labor', 'Family waiting': 'Family room', "Doctors' lounge": 'Doctors only', 'On-call beds': 'On call',
         'Free ward, men': 'Men, free ward', 'Free ward, women': 'Women, free ward', "Children's ward": 'Children', 'Medical director': 'Director', 'Private lounge': 'Lounge',
         'Operating room 1': 'Operating 1', 'Operating room 2': 'Operating 2', 'Scrub + prep': 'Scrub room', "Surgeons' changing": 'Surgeons'}
SIGN_STYLE = {'emergency': 'red', 'private': 'brass', 'stairs': 'white', 'service': 'white', 'surgery': 'red', 'mother': 'brass', 'free': 'white'}
# Hanging from the ceiling, read from both sides: x, z, across, text of one side, text of the other.
HANGING = {'1F': [(18, -10.6, 'x', '< Emergency', 'Emergency >'), (13.2, -12, 'z', 'Lobby', 'Emergency'), (-14.4, -12, 'z', 'Private patients', 'Lobby'), (18, -26.6, 'x', 'X-ray', 'Triage'), (-18, -30.6, 'x', 'Administration', 'Canteen'), (13.4, -28, 'z', 'Clinics', 'X-ray')],
    'B1': [(18, -10.8, 'x', '< Archive', 'Stairs C'), (13.6, -12, 'z', 'Medical store', 'Archive >'), (18, -26.6, 'x', '< Generator', 'Laundry'), (13.4, -28, 'z', 'Generator >', 'Stairs C'), (-14.2, -12, 'z', 'Kitchen', 'Medical store')],
    '2F': [(18, -10.8, 'x', '< Newborns', 'Surgery >'), (13.6, -12, 'z', 'Newborns >', 'Surgery'), (-14.4, -12, 'z', 'Delivery', 'Newborns'), (18, -26.6, 'x', 'Intensive care', 'Surgery'), (-18, -27.4, 'x', 'Doctors only', 'Delivery'), (13.4, -28, 'z', 'Doctors only', 'Surgery')],
    '3F': [(18, -10.8, 'x', '< Children', 'Free wards >'), (13.6, -12, 'z', 'Private suites', 'Children'), (-14.4, -12, 'z', 'Director', 'Private suites'), (18, -26.6, 'x', 'Children', 'Women'), (-18, -27.4, 'x', 'Chapel', 'Director'), (13.4, -28, 'z', 'Men', 'Women')]}


def sign_of(r): return SHORT.get(r.name, r.name)


def signs(f):
    """What is written on this floor, and how."""
    out = []
    for r in ROOMS:
        if r.floor == f and r.kind not in ('way', 'yard', 'hidden') and r.name != 'Air shaft' and (sign_of(r), SIGN_STYLE.get(r.kind, 'green')) not in out: out.append((sign_of(r), SIGN_STYLE.get(r.kind, 'green')))
    for x, z, a, one, two in HANGING[f]:
        for t in (one, two):
            if (t, 'arrow') not in out and not any(t == s for s, _ in out): out.append((t, 'arrow'))
    return out


SIGNS = signs('1F') + [('Cashier', 'white'), ('Dispensary', 'white'), ('Staff only', 'red'), ('Hot coffee', 'red')]
# The rows of the archive, and what else is written in the basement.
LETTERS = ['A - B', 'C - E', 'F - H', 'I - L', 'M - O', 'P - R', 'S - T', 'U - Z']
BELOW = [q for q in signs('B1') if not any(q[0] == s for s, _ in SIGNS)] + [(t, 'white') for t in LETTERS] + [('Fire axe', 'red'), ('Fuel', 'red')]
ABOVE = [q for q in signs('2F') if not any(q[0] == s for s, _ in SIGNS + BELOW)]
TOP = [q for q in signs('3F') if not any(q[0] == s for s, _ in SIGNS + BELOW + ABOVE)]

# Which way a thing looks when the nearest wall does not say it.
FRONT = {('1F', 'bench', '114'): 'N', ('1F', 'cart', '115'): 'W', ('1F', 'desk', '108'): 'S', ('1F', 'desk', '102'): 'E',
    ('B1', 'altar', '003'): 'N', ('B1', 'hearse', '013'): 'N', ('B1', 'curtain', '010'): 'S', ('B1', 'boiler', '007'): 'S', ('B1', 'tank', '009'): 'S', ('B1', 'tank', '008'): 'S', ('B1', 'pipe', '009'): 'S', ('B1', 'drawer', '011'): 'W', ('B1', 'crate', '007'): 'S', ('B1', 'engine', '008'): 'S',
    ('2F', 'reception', '203'): 'N', ('2F', 'reception', '212'): 'N', ('2F', 'boiler', '217'): 'W', ('2F', 'sofa', '208'): 'E',
    ('3F', 'pew', '308'): 'N', ('3F', 'altar', '308'): 'S', ('3F', 'desk', '306'): 'E', ('3F', 'desk', '310'): 'N', ('3F', 'table', '307'): 'S', ('3F', 'round', '305'): 'S', ('3F', 'house', '313'): 'S', ('3F', 'horse', '313'): 'S', ('3F', 'piano', '305'): 'E', ('3F', 'glass', '311'): 'E'}

# Small things: kind, x, y, z, turn in degrees. On the floor where y is 0.
SMALL = {'1F': [
    ('wheelchair', 21.5, 0, -6.3, 200), ('wheelchair', 17.0, 0, -21.4, 75), ('wheelchair_over', 11.6, 0, -12.9, 30), ('wheelchair', -17.0, 0, -31.6, 160), ('wheelchair', -4.9, 0, -7.6, 310),
    ('drip', 28.3, 0, -12.7, 0), ('drip', 23.9, 0, -17.4, 0), ('drip', 24.1, 0, -23.6, 40), ('drip_over', 18.6, 0, -25.2, 65), ('drip', -28.6, 0, -14.6, 0), ('drip', 14.6, 0, -37.9, 0),
    ('cup', 27.0, .95, -9.35, 20), ('cup', 27.4, .95, -9.5, 200), ('cup_over', 22.4, 0, -13.7, 60), ('cup_over', 1.4, 1.12, -6.4, 10), ('cup', -.8, 1.12, -6.3, 0), ('cup_over', 18.9, 0, -29.4, 120), ('cup_over', -12.2, .76, -2.1, 70),
    ('cup', -26.1, .76, -35.1, 30), ('cup_over', -17.2, 0, -21.0, 0), ('cup', 7.1, .76, -17.3, 80), ('cup_over', 6.9, .76, -22.0, 0), ('cup', 1.4, .92, -35.2, 0), ('cup_over', 13.4, .76, -.8, 40), ('cup', 11.0, .76, -36.3, 0),
    ('cup_over', -27.3, .76, -22.4, 0), ('cup', -24.2, .76, -25.0, 0), ('cup_over', -2.2, 0, -28.6, 30), ('cup', -23.2, .92, -8.2, 0),
    ('chair_over', 22.8, 0, -3.9, 24), ('chair_over', -25.6, 0, -23.9, 140), ('chair', -22.7, 0, -22.4, 60), ('chair', -28.8, 0, -25.6, 250), ('chair_over', 8.2, 0, -18.6, 200), ('chair', -11.0, 0, -2.3, 250),
    ('bin', 20.45, 0, -9.4, 0), ('bin', 16.35, 0, -27.0, 0), ('bin_over', -16.6, 0, -6.4, 100), ('bin', 7.55, 0, -.5, 0), ('bin', -15.6, 0, -29.6, 0),
    ('blanket', 23.6, 0, -15.8, 30), ('blanket', 17.2, 0, -14.7, 110), ('blanket', -1.8, 0, -10.8, 200), ('pillow', 22.8, 0, -17.1, 20), ('pillow', 19.2, 0, -31.0, 60),
    ('box', -28.9, 0, -39.3, 10), ('box', -29.0, .42, -39.2, 24), ('box', 9.4, 0, -30.8, 5), ('box', 14.0, 0, -4.5, 12), ('box', 15.2, 0, -25.4, 0),
    ('extinguisher', 16.12, 1.0, -30.6, 90), ('extinguisher', -16.12, 1.0, -24.4, 270), ('extinguisher', 7.88, 1.0, -9.2, 270), ('extinguisher', 20.12, 1.0, -13.2, 90),
    ('phone_off', .6, 1.12, -6.6, 0)],
    'B1': [
    ('wheelchair_over', 19.0, 0, -17.4, 60), ('wheelchair', -17.1, 0, -19.4, 200), ('drip_over', 5.4, 0, -11.2, 20), ('drip', -8.4, 0, -29.3, 0),
    ('cup_over', 18.6, 0, -13.2, 0), ('cup_over', 1.4, .76, -5.5, 30), ('cup', 2.3, .76, -5.3, 0), ('cup_over', -3.4, 0, -27.0, 80), ('cup_over', -16.9, 0, -26.6, 0), ('cup', 3.8, 0, -33.1, 0), ('cup_over', 13.0, 0, -28.8, 40),
    ('box', .6, 0, -8.9, 10), ('box', 15.4, 0, -9.4, 30), ('box', 15.3, .42, -9.45, 12), ('box', 9.9, 0, -.5, 0), ('box', -1.0, 0, -8.4, 20), ('box', -1.3, .4, -8.5, 0), ('box', -15.4, 0, -.6, 10), ('box', 6.6, 0, -39.4, 0),
    ('chair_over', 3.4, 0, -9.2, 40), ('chair', 22.0, 0, -27.0, 200), ('chair_over', 7.6, 0, -24.6, 100), ('blanket', 12.8, 0, -21.4, 0), ('blanket', 17.0, 0, -22.0, 40), ('blanket', 9.8, 0, -16.6, 20), ('blanket', 9.4, 0, -27.3, 90),
    ('bin', 16.35, 0, -27.0, 0), ('bin_over', -11.4, 0, -10.8, 40), ('bin', 7.4, 0, -17.6, 0), ('extinguisher', -16.12, 1.0, -6.6, 270), ('extinguisher', 5.86, 1.0, -33.4, 270)],
    '2F': [
    ('wheelchair', -17.0, 0, -8.0, 160), ('wheelchair_over', 5.0, 0, -11.0, 40), ('wheelchair', 17.0, 0, -26.2, 80), ('drip', -13.2, 0, -7.6, 0), ('drip', -8.0, 0, -1.6, 0), ('drip_over', -4.0, 0, -5.6, 70), ('drip', 20.8, 0, -32.2, 0), ('drip', 3.6, 0, -39.2, 0), ('drip_over', 9.4, 0, -36.0, 20),
    ('cup_over', -17.2, 0, -30.8, 0), ('cup_over', -18.8, 0, -24.0, 60), ('cup_over', -2.6, 0, -27.0, 100), ('cup', 12.6, 1.11, -7.35, 0), ('cup_over', 1.8, 0, -13.2, 30), ('cup_over', 18.8, 0, -12.2, 0), ('cup', -27.2, .76, -23.8, 0),
    ('chair', -22.6, 0, -22.2, 40), ('chair_over', -23.4, 0, -33.6, 100), ('chair', -11.6, 0, -6.6, 200), ('chair_over', 5.8, 0, -33.6, 30), ('chair', 6.2, 0, -8.6, 120), ('chair_over', -22.4, 0, -13.0, 60),
    ('blanket', -10.2, 0, -5.4, 20), ('blanket', 18.8, 0, -29.6, 100), ('blanket', -24.8, 0, -8.2, 60), ('pillow', -13.0, 0, -5.8, 30), ('pillow', -27.2, 0, -16.4, 80), ('pillow', 7.0, 0, -35.0, 10),
    ('box', -.8, 0, -31.2, 10), ('box', 21.0, 0, -35.2, 20), ('box', 29.2, 0, -35.0, 0), ('box', 15.3, 0, -22.4, 15),
    ('bin', -20.4, 0, -39.4, 0), ('bin', 8.6, 0, -.6, 0), ('bin_over', 15.4, 0, -29.2, 40), ('bin', 20.5, 0, -10.6, 0), ('extinguisher', -16.12, 1.0, -8.4, 270), ('extinguisher', 16.12, 1.0, -29.4, 90)],
    '3F': [
    ('wheelchair', 17.0, 0, -24.4, 80), ('wheelchair_over', -17.2, 0, -23.0, 50), ('wheelchair', -11.6, 0, -34.2, 200), ('drip', -12.0, 0, -38.8, 0), ('drip', -4.8, 0, -38.6, 0), ('drip_over', 1.4, 0, -33.4, 30), ('drip', 28.2, 0, -31.2, 0), ('drip', -11.2, 0, -.9, 0),
    ('cup_over', -14.4, 0, -11.2, 0), ('cup_over', -2.4, 0, -35.6, 60), ('cup', 8.9, .76, -36.3, 0), ('cup_over', 17.2, 0, -20.4, 100), ('cup', -25.0, .755, -26.4, 0), ('cup_over', -25.7, .755, -23.8, 40), ('cup', -26.2, .76, -14.4, 0), ('cup', 7.0, .92, -19.0, 0), ('cup_over', 6.4, .92, -21.2, 30),
    ('chair', -27.8, 0, -16.6, 90), ('chair_over', 22.6, 0, -34.0, 40), ('chair', 2.8, 0, -36.8, 160), ('chair_over', -6.4, 0, -33.4, 80), ('chair', 22.2, 0, -8.6, 260), ('chair', 8.0, 0, -35.4, 0),
    ('blanket', -12.2, 0, -36.8, 20), ('blanket', -.4, 0, -36.6, 100), ('blanket', 3.2, 0, -33.2, 60), ('blanket', 23.4, 0, -30.6, 0), ('blanket', 18.8, 0, -36.0, 70), ('pillow', -8.6, 0, -36.4, 30), ('pillow', 27.0, 0, -36.0, 80), ('pillow', 24.4, 0, -28.2, 10),
    ('box', 15.4, 0, -29.3, 15), ('box', 10.4, 0, -15.0, 10), ('box', -20.6, 0, -37.8, 20), ('bin', -15.5, 0, -30.6, 0), ('bin', 20.5, 0, -27.4, 0), ('bin_over', 6.6, 0, -13.2, 30), ('extinguisher', -16.12, 1.0, -8.4, 270), ('extinguisher', 16.12, 1.0, -29.4, 90)]}
# On the floor: which mark, x, z, size, turn. Coffee has run through the whole house.
FLOOR_MARKS = {'1F': [
    ('coffee 1', 22.9, -14.2, 2.1, 0), ('coffee 3', 18.5, -20.2, 2.6, 80), ('coffee 2', 18.6, -29.8, 1.7, 30), ('coffee 1', 10.4, -11.4, 2.2, 140), ('coffee 4', 1.5, -12.4, 2.6, 10), ('coffee 2', 1.9, -7.8, 1.5, 0), ('coffee 1', -13.4, -12.6, 2.0, 45),
    ('coffee 3', -17.6, -20.4, 2.4, 0), ('coffee 2', -2.6, -28.2, 2.2, 90), ('coffee 1', 28.0, -38.9, 1.9, 20), ('coffee 4', 25.2, -21.3, 2.0, 0), ('coffee 2', -26.0, -24.4, 1.8, 200), ('coffee 3', -14.2, -24.6, 1.6, 0), ('coffee 1', 14.6, -24.4, 1.7, 60),
    ('coffee 4', -24.0, -6.0, 1.6, 0), ('coffee 2', 2.6, -33.4, 1.7, 0), ('coffee 3', 8.6, -21.0, 1.8, 120), ('coffee 4', 24.6, -31.6, 1.8, 0),
    ('form', 21.6, -8.6, .3, 20), ('form old', 22.3, -7.2, .3, 130), ('form', 23.0, -9.0, .3, 250), ('form', 18.6, -11.2, .3, 70), ('form old', 17.3, -13.4, .3, 10), ('form', 12.2, -12.6, .3, 160), ('form', .8, -5.1, .3, 30), ('form old', -1.2, -4.6, .3, 200),
    ('form', -14.2, -3.4, .3, 15), ('form old', -13.6, -5.4, .3, 80), ('form', -11.8, -3.4, .3, 220), ('form', -25.6, -34.0, .3, 0), ('form old', -24.9, -36.6, .3, 100), ('form', -27.2, -36.2, .3, 40), ('form', -17.0, -27.0, .3, 60), ('form', 6.0, -27.4, .3, 0), ('form old', 9.6, -20.2, .3, 70)],
    'B1': [
    ('coffee 1', 18.2, -9.6, 1.9, 20), ('coffee 3', 17.6, -18.4, 2.6, 80), ('coffee 2', 18.4, -25.0, 1.8, 0), ('coffee 1', 10.0, -12.2, 2.4, 140), ('coffee 4', 4.2, -9.0, 1.6, 0), ('coffee 2', 9.9, -5.0, 1.6, 40), ('coffee 1', -4.0, -11.6, 2.1, 0), ('coffee 3', -12.2, -12.4, 2.2, 90),
    ('coffee 4', 8.0, -28.2, 2.4, 0), ('coffee 1', -8.6, -27.6, 2.2, 45), ('coffee 2', -18.2, -14.2, 1.7, 0), ('coffee 1', -18.4, -27.6, 2.6, 30), ('coffee 3', 1.8, -33.0, 1.8, 0), ('coffee 1', 10.6, -21.2, 1.8, 0), ('coffee 2', 11.2, -32.6, 1.7, 0), ('coffee 1', 25.4, -27.6, 1.6, 0), ('coffee 4', -10.2, -32.4, 2.0, 0),
    ('form', 2.8, -6.6, .3, 20), ('form old', 1.0, -7.3, .3, 130), ('form', 5.2, -9.2, .3, 250), ('form', 10.1, -3.0, .3, 70), ('form old', 9.9, -7.4, .3, 10), ('form', 7.4, -3.3, .3, 160), ('form old', 12.6, -5.0, .3, 30), ('form', 11.6, -8.8, .3, 200), ('form old', 3.6, -4.8, .3, 15), ('form', 12.2, -11.0, .3, 80)],
    '2F': [
    ('coffee 1', -13.2, -12.2, 2.4, 0), ('coffee 3', -7.0, -12.6, 1.8, 40), ('coffee 2', 2.4, -11.6, 2.0, 90), ('coffee 1', 18.2, -10.4, 2.0, 0), ('coffee 4', 17.8, -21.2, 2.4, 60), ('coffee 2', 18.4, -33.6, 2.0, 0), ('coffee 3', 5.0, -28.2, 2.2, 0), ('coffee 1', -10.4, -27.8, 2.4, 20),
    ('coffee 1', -18.2, -31.6, 2.6, 80), ('coffee 2', -17.8, -18.0, 1.9, 0), ('coffee 4', -26.8, -36.6, 2.6, 0), ('coffee 1', -24.0, -33.2, 1.8, 30), ('coffee 2', -26.8, -38.6, 1.7, 0), ('coffee 3', -13.0, -33.4, 1.6, 0), ('coffee 1', 8.6, -36.6, 2.4, 0), ('coffee 2', 3.0, -34.4, 1.6, 70), ('coffee 4', 25.4, -30.0, 2.2, 0),
    ('coffee 1', 25.0, -7.2, 2.4, 0), ('coffee 3', 23.4, -2.6, 1.7, 40), ('coffee 2', 25.2, -18.4, 1.9, 0), ('coffee 4', -25.4, -6.8, 1.8, 0), ('coffee 2', -7.4, -5.2, 1.8, 0),
    ('form', 11.0, -8.8, .3, 20), ('form old', 9.9, -9.2, .3, 100), ('form', 17.4, -13.0, .3, 60), ('form', -17.0, -13.0, .3, 0), ('form old', -23.0, -35.0, .3, 40), ('form', -12.6, -31.4, .3, 200), ('form', 6.8, -31.2, .3, 10), ('form old', 9.6, -30.8, .3, 80), ('form', -4.0, -27.2, .3, 0)],
    '3F': [
    ('coffee 1', -13.4, -12.4, 2.2, 0), ('coffee 4', -5.0, -11.8, 1.9, 40), ('coffee 2', 6.0, -12.4, 1.8, 0), ('coffee 1', 18.2, -12.8, 2.0, 0), ('coffee 3', 17.8, -23.0, 2.4, 60), ('coffee 1', 18.0, -30.4, 2.4, 20), ('coffee 2', 9.0, -28.2, 2.0, 0), ('coffee 1', -3.0, -27.8, 2.4, 80), ('coffee 4', -14.0, -28.2, 2.6, 0), ('coffee 2', -18.2, -20.0, 1.9, 0),
    ('coffee 1', -11.0, -35.2, 2.6, 0), ('coffee 3', -7.0, -36.2, 2.0, 40), ('coffee 2', -1.0, -34.0, 2.2, 0), ('coffee 1', 3.4, -36.0, 2.2, 90), ('coffee 4', 8.4, -34.6, 1.6, 0), ('coffee 2', 13.0, -33.0, 1.8, 0), ('coffee 4', 25.6, -33.0, 2.2, 0), ('coffee 3', 24.0, -37.4, 1.8, 0), ('coffee 4', -24.0, -16.4, 1.8, 0), ('coffee 2', -23.2, -25.0, 1.7, 0), ('coffee 4', 9.0, -20.0, 1.9, 0),
    ('form', -12.8, -31.4, .3, 20), ('form old', -9.4, -33.0, .3, 100), ('form', 1.6, -31.6, .3, 60), ('form', 7.6, -34.0, .3, 0), ('form old', 9.0, -34.2, .3, 40), ('form', -23.6, -14.0, .3, 200), ('form', -24.0, -17.8, .3, 10), ('form old', -22.8, -16.8, .3, 80), ('form', -27.0, -28.4, .3, 0), ('form', 17.2, -28.0, .3, 120), ('form old', 22.8, -32.2, .3, 30)]}
# On a wall: mark, along, wall, middle, height of its middle, width, which side of the wall: +1 looks to +z or +x.
WALL_MARKS = {'1F': [
    ('board', 'x', -10, 25.9, 1.7, 1.5, 1), ('poster wait', 'z', 20, -5.6, 1.75, .62, 1), ('poster fees', 'z', 20, -2.6, 1.75, .62, 1), ('clock', 'x', -10, 27.9, 2.55, .42, 1), ('poster hands', 'x', -10, 21.0, 1.7, .55, -1), ('hand', 'z', 20, -12.6, 1.35, .34, 1), ('drips', 'x', -20, 23.2, 2.5, 1.5, 1),
    ('chart', 'x', -10, 24.3, 1.7, .8, -1), ('scratch 1', 'z', 20, -17.6, 1.3, .9, -1), ('hand', 'z', 16, -21.9, 1.4, .34, 1), ('hand', 'x', -10, 10.6, 1.4, .34, -1), ('poster cross', 'z', 16, -28.6, 1.7, .62, 1), ('poster coffee', 'z', 20, -26.2, 1.7, .62, -1),
    ('poster coffee', 'x', -10, -5.0, 1.7, .62, -1), ('poster fees', 'x', -10, 5.4, 1.7, .62, -1), ('clock', 'x', -14, 5.0, 2.75, .42, 1), ('poster cross', 'x', -10, -6.4, 1.6, .7, 1), ('clock', 'x', -10, -4.0, 2.75, .5, 1), ('board', 'x', -26, -14.0, 1.7, 1.5, 1), ('poster hands', 'x', -26, 4.0, 1.7, .62, -1),
    ('drips', 'x', -30, 4.2, 2.55, 1.6, 1), ('drips', 'z', -16, -28.0, 2.6, 0, 1), ('scratch 2', 'x', -30, -4.6, 1.2, 1.0, 1), ('hand', 'x', -30, -9.6, 1.4, .34, 1), ('poster wait', 'z', -16, -8.6, 1.7, .62, -1), ('scratch 3', 'z', -20, -25.0, 1.2, 1.0, 1), ('board', 'z', -20, -34.6, 1.7, 1.5, -1),
    ('drips', 'x', -40, 27.4, 2.55, 1.6, 1), ('chart', 'x', -40, 14.0, 1.7, .8, 1), ('chart', 'x', 0, 11.0, 1.7, .8, -1), ('poster hands', 'x', -30, -14.4, 1.7, .55, -1), ('poster cross', 'x', -30, -8.4, 1.7, .55, -1), ('drips', 'z', 16, -11.0, 2.6, 0, -1), ('scratch 1', 'x', -20, -25.0, 1.4, 1.1, -1)],
    'B1': [
    ('hand', 'z', 16, -13.2, 1.4, .34, 1), ('scratch 1', 'z', 20, -19.0, 1.2, 1.0, -1), ('drips', 'z', 16, -28.0, 2.5, 0, 1), ('poster hands', 'z', 20, -21.6, 1.6, .55, -1), ('hand', 'z', 20, -27.4, 1.4, .34, -1), ('scratch 2', 'x', -10, 6.6, .6, 1.0, -1), ('poster coffee', 'x', -10, 8.6, 1.6, .55, -1),
    ('hand', 'x', -14, 1.8, 1.35, .34, 1), ('drips', 'x', -26, 0.6, 2.5, 1.5, -1), ('scratch 3', 'x', -30, 3.6, .6, 1.1, 1), ('hand', 'x', -30, -7.4, 1.4, .34, 1), ('chart', 'x', -10, 1.4, 1.6, .8, 1), ('board', 'z', 0, -7.4, 1.6, 1.3, 1), ('clock', 'x', -10, 5.6, 2.5, .42, 1),
    ('scratch 1', 'z', -20, -3, 1.2, 1.5, 1), ('hand', 'z', -20, -7.0, 1.4, .34, 1), ('drips', 'z', -20, -28, 2.6, 2.4, 1), ('drips', 'x', -30, 1.0, 2.6, 2.0, -1), ('poster cross', 'z', -16, -8.0, 1.6, .55, -1),
    ('sign Fire axe', 'z', 16, -8.0, 1.98, .5, 1), ('sign Fuel', 'x', -30, 13.2, 1.7, .5, -1)],
    '2F': [
    ('hand', 'x', -14, -10.0, 1.4, .34, 1), ('scratch 1', 'x', -10, -4.6, 1.2, 1.0, -1), ('poster hands', 'x', -10, 4.0, 1.7, .62, -1), ('board', 'x', -14, 3.4, 1.7, 1.5, 1), ('clock', 'x', -14, -1.0, 2.6, .42, 1), ('poster coffee', 'x', -26, 1.0, 1.7, .62, -1), ('drips', 'x', -30, 0.6, 2.6, 1.6, 1), ('hand', 'x', -30, -4.6, 1.4, .34, 1),
    ('hand', 'z', 16, -14, 1.4, .34, 1), ('poster cross', 'z', 20, -25.2, 1.7, .62, -1), ('scratch 2', 'z', 20, -33.6, 1.2, 1.1, -1), ('drips', 'z', 16, -32.6, 2.6, 1.5, 1), ('poster wait', 'z', -20, -18.0, 1.7, .62, 1), ('scratch 3', 'z', -16, -23.4, 1.2, 1.0, -1), ('hand', 'z', -20, -25.0, 1.4, .34, 1),
    ('chart', 'x', 0, -10.0, 1.7, .8, -1), ('poster hands', 'z', 8, -5.6, 1.7, .55, 1), ('clock', 'x', -30, 8.0, 2.6, .42, -1), ('chart', 'x', -30, 9.6, 1.7, .8, -1), ('poster coffee', 'z', -20, -34.4, 1.7, .62, -1), ('board', 'x', -30, -14.8, 1.7, 1.0, -1), ('drips', 'x', -40, -7.0, 2.5, 1.5, 1), ('drips', 'x', -10, 27.4, 2.6, 1.4, 1), ('hand', 'z', 20, -5.4, 1.4, .34, 1)],
    '3F': [
    ('hand', 'x', -14, -11.2, 1.4, .34, 1), ('scratch 1', 'x', -30, -15.0, 1.2, 1.0, 1), ('poster fees', 'x', -30, -10.6, 1.7, .62, 1), ('poster fees', 'z', 20, -31.6, 1.7, .62, -1), ('clock', 'x', -14, -1.0, 2.6, .42, 1), ('drips', 'x', -30, -.4, 2.6, 1.6, 1), ('hand', 'x', -30, 5.0, 1.4, .34, 1), ('poster wait', 'z', 20, -18.6, 1.7, .62, -1),
    ('drips', 'x', -40, -8.8, 2.5, 1.6, 1), ('drips', 'x', -40, .8, 2.5, 1.5, 1), ('scratch 2', 'z', -16, -35.8, 1.1, 1.1, 1), ('hand', 'x', -30, -11.6, 1.4, .34, -1), ('scratch 3', 'x', -30, 4.6, 1.1, 1.0, -1), ('chart', 'x', -30, .4, 1.7, .8, -1), ('board', 'z', 6, -38.0, 1.7, 1.3, 1), ('poster hands', 'z', 10, -31.2, 1.7, .55, 1),
    ('drips', 'x', -40, 25.0, 2.5, 1.6, 1), ('chart', 'z', 20, -35.4, 1.7, .8, 1), ('hand', 'z', 20, -27.0, 1.4, .34, 1), ('poster cross', 'z', -20, -12.0, 1.7, .62, 1), ('scratch 1', 'z', 16, -24.0, 1.2, 1.0, 1), ('clock', 'x', -10, 5.6, 2.6, .42, -1), ('poster cross', 'x', -10, -4.4, 1.7, .62, -1), ('clock', 'x', -40, -3.4, 2.6, .42, 1)]}
