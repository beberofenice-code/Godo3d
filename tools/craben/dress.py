"""What the floors of Craben Hospital look like beyond the plan: which surface each room has, its lamps, its signs, and the
small things that lie about. plan.py says where walls, doors and furniture are."""
from plan import ROOMS, DOORS

# Kind of room: walls, floor, ceiling.
STYLE = {'way': ('w_way', 'f_way', 'c_tiles'), 'public': ('w_staff', 'f_way', 'c_tiles'), 'emergency': ('w_emergency', 'f_emergency', 'c_tiles'), 'private': ('w_private', 'f_private', 'c_plain'),
         'staff': ('w_staff', 'f_staff', 'c_tiles'), 'service': ('w_service', 'f_service', 'c_plain'), 'yard': ('w_outside', 'f_outside', None)}
OWN = {'101': ('w_public', 'f_public', 'c_plain'), '107': ('w_staff', 'f_way', 'c_tiles'), '111': ('w_service', 'f_service', 'c_tiles'), '112': ('w_service', 'f_service', 'c_tiles'),
       '104': ('w_service', 'f_staff', 'c_tiles'), '117b': ('w_staff', 'f_staff', 'c_tiles')}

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
    (-13.4, -23, 'x', 'on'), (-8.6, -23, 'x', 'off'), (14, -24, 'z', 'on'), (14.2, -20.2, 'z', 'off')]}
# Round shades in the lobby and in the private rooms: x, z, on.
SHADES = {'1F': [(-4.5, -3, True), (0, -3, False), (4.5, -3, False), (-4.5, -7.4, False), (4.5, -7.4, True), (-25, -5, True), (-25, -15.2, False)]}
# Light without a fixture of its own: x, y, z, size, color, strength. Mostly of things that glow.
GLOWS = {'1F': [(23.5, 1.5, -11.9, .10, WARM, 5), (22.4, 1.35, -36.4, .1, WARM, 0)]}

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
}

SHORT = {'Admissions + cashier': 'Admissions', 'Doctor on duty': 'Doctor on duty', 'Emergency waiting': 'Emergency', 'Emergency hall': 'Treatment hall', 'Linen + chute': 'Linen', 'Main stairs': 'Stairs A', 'North stairs': 'Stairs B', 'South stairs': 'Stairs C',
         'Private reception': 'Private patients', 'Lift 1': 'Lift 1', 'Lift 2': 'Lift 2', 'Bed lift': 'Bed lift'}
SIGN_STYLE = {'emergency': 'red', 'private': 'brass', 'stairs': 'white', 'service': 'white'}
# Hanging from the ceiling, read from both sides: x, z, across, text of one side, text of the other.
HANGING = {'1F': [(18, -10.6, 'x', '< Emergency', 'Emergency >'), (13.2, -12, 'z', 'Lobby', 'Emergency'), (-14.4, -12, 'z', 'Private patients', 'Lobby'), (18, -26.6, 'x', 'X-ray', 'Triage'), (-18, -30.6, 'x', 'Administration', 'Canteen'), (13.4, -28, 'z', 'Clinics', 'X-ray')]}


def sign_of(r): return SHORT.get(r.name, r.name)


SIGNS = []
for r in ROOMS:
    if r.floor == '1F' and r.kind not in ('way', 'yard') and r.name != 'Air shaft' and (sign_of(r), SIGN_STYLE.get(r.kind, 'green')) not in SIGNS: SIGNS.append((sign_of(r), SIGN_STYLE.get(r.kind, 'green')))
for x, z, a, one, two in HANGING['1F']:
    for t in (one, two):
        if (t, 'arrow') not in SIGNS and not any(t == s for s, _ in SIGNS): SIGNS.append((t, 'arrow'))
SIGNS += [('Cashier', 'white'), ('Dispensary', 'white'), ('Staff only', 'red'), ('Hot coffee', 'red')]

# Which way a thing looks when the nearest wall does not say it.
FRONT = {('1F', 'bench', '114'): 'N', ('1F', 'cart', '115'): 'W', ('1F', 'desk', '108'): 'S', ('1F', 'desk', '102'): 'E'}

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
    ('phone_off', .6, 1.12, -6.6, 0)]}
# On the floor: which mark, x, z, size, turn. Coffee has run through the whole house.
FLOOR_MARKS = {'1F': [
    ('coffee 1', 22.9, -14.2, 2.1, 0), ('coffee 3', 18.5, -20.2, 2.6, 80), ('coffee 2', 18.6, -29.8, 1.7, 30), ('coffee 1', 10.4, -11.4, 2.2, 140), ('coffee 4', 1.5, -12.4, 2.6, 10), ('coffee 2', 1.9, -7.8, 1.5, 0), ('coffee 1', -13.4, -12.6, 2.0, 45),
    ('coffee 3', -17.6, -20.4, 2.4, 0), ('coffee 2', -2.6, -28.2, 2.2, 90), ('coffee 1', 28.0, -38.9, 1.9, 20), ('coffee 4', 25.2, -21.3, 2.0, 0), ('coffee 2', -26.0, -24.4, 1.8, 200), ('coffee 3', -14.2, -24.6, 1.6, 0), ('coffee 1', 14.6, -24.4, 1.7, 60),
    ('coffee 4', -24.0, -6.0, 1.6, 0), ('coffee 2', 2.6, -33.4, 1.7, 0), ('coffee 3', 8.6, -21.0, 1.8, 120), ('coffee 4', 24.6, -31.6, 1.8, 0),
    ('form', 21.6, -8.6, .3, 20), ('form old', 22.3, -7.2, .3, 130), ('form', 23.0, -9.0, .3, 250), ('form', 18.6, -11.2, .3, 70), ('form old', 17.3, -13.4, .3, 10), ('form', 12.2, -12.6, .3, 160), ('form', .8, -5.1, .3, 30), ('form old', -1.2, -4.6, .3, 200),
    ('form', -14.2, -3.4, .3, 15), ('form old', -13.6, -5.4, .3, 80), ('form', -11.8, -3.4, .3, 220), ('form', -25.6, -34.0, .3, 0), ('form old', -24.9, -36.6, .3, 100), ('form', -27.2, -36.2, .3, 40), ('form', -17.0, -27.0, .3, 60), ('form', 6.0, -27.4, .3, 0), ('form old', 9.6, -20.2, .3, 70)]}
# On a wall: mark, along, wall, middle, height of its middle, width, which side of the wall: +1 looks to +z or +x.
WALL_MARKS = {'1F': [
    ('board', 'x', -10, 25.9, 1.7, 1.5, 1), ('poster wait', 'z', 20, -5.6, 1.75, .62, 1), ('poster fees', 'z', 20, -2.6, 1.75, .62, 1), ('clock', 'x', -10, 27.9, 2.55, .42, 1), ('poster hands', 'x', -10, 21.0, 1.7, .55, -1), ('hand', 'z', 20, -12.6, 1.35, .34, 1), ('drips', 'x', -20, 23.2, 2.5, 1.5, 1),
    ('chart', 'x', -10, 24.3, 1.7, .8, -1), ('scratch 1', 'z', 20, -17.6, 1.3, .9, -1), ('hand', 'z', 16, -21.9, 1.4, .34, 1), ('hand', 'x', -10, 10.6, 1.4, .34, -1), ('poster cross', 'z', 16, -28.6, 1.7, .62, 1), ('poster coffee', 'z', 20, -26.2, 1.7, .62, -1),
    ('poster coffee', 'x', -10, -5.0, 1.7, .62, -1), ('poster fees', 'x', -10, 5.4, 1.7, .62, -1), ('clock', 'x', -14, 5.0, 2.75, .42, 1), ('poster cross', 'x', -10, -6.4, 1.6, .7, 1), ('clock', 'x', -10, -4.0, 2.75, .5, 1), ('board', 'x', -26, -14.0, 1.7, 1.5, 1), ('poster hands', 'x', -26, 4.0, 1.7, .62, -1),
    ('drips', 'x', -30, 4.2, 2.55, 1.6, 1), ('drips', 'z', -16, -28.0, 2.6, 0, 1), ('scratch 2', 'x', -30, -4.6, 1.2, 1.0, 1), ('hand', 'x', -30, -9.6, 1.4, .34, 1), ('poster wait', 'z', -16, -8.6, 1.7, .62, -1), ('scratch 3', 'z', -20, -25.0, 1.2, 1.0, 1), ('board', 'z', -20, -34.6, 1.7, 1.5, -1),
    ('drips', 'x', -40, 27.4, 2.55, 1.6, 1), ('chart', 'x', -40, 14.0, 1.7, .8, 1), ('chart', 'x', 0, 11.0, 1.7, .8, -1), ('poster hands', 'x', -30, -14.4, 1.7, .55, -1), ('poster cross', 'x', -30, -8.4, 1.7, .55, -1), ('drips', 'z', 16, -11.0, 2.6, 0, -1), ('scratch 1', 'x', -20, -25.0, 1.4, 1.1, -1)]}
