#!/usr/bin/env python3
"""Check real 6502 projectile hit boundaries in Atari800, one isolated target at a time."""
from test_emu_renderer import INPUT_CALL, change, initial_commands, read_byte, run, sym

# X centers account for each entity's movement during UpdateGame. The one
# remaining active target has 1 HP where applicable. Cases test the strict
# distance boundary and its neighbours, including both sides of each target.
CASES = {
    'soldier': (55, 123, 8, 'adr.SOLACT', {'adr.SOLACT':[1], 'adr.SOLX':[50], 'adr.SOLCD':[100]}),
    'sniper': (48, 68, 8, 'adr.SNACT', {'adr.SNACT':[1], 'adr.SNX':[44], 'adr.SNY':[68], 'adr.SNCD':[100]}),
    'climber': (56, 95, 8, 'CLIMBERACT', {'CLIMBERACT':[1], 'CLIMBERPHASE':[0], 'CLIMBERX':[50], 'CLIMBERY':[90]}),
    'para': (54, 57, 8, 'adr.PARAACT', {'adr.PARAACT':[1], 'adr.PARAX':[50], 'adr.PARAY':[50]}),
    'plane': (52, 44, 12, 'PLANEACT', {'PLANEACT':[1], 'PLANEX':[40], 'PLANEY':[40], 'PLANEHP':[1], 'PLANEDROP':[100]}),
    'bomber': (56, 46, 16, 'BOMBERACT', {'BOMBERACT':[1], 'BOMBERX':[40], 'BOMBERY':[40], 'BOMBERHP':[1], 'BOMBERCD':[100]}),
    'heli': (49, 46, 10, 'HELIACT', {'HELIACT':[1], 'HELIX':[40], 'HELIY':[40], 'HELIHP':[1], 'HELICD':[100]}),
    'truck': (32, 122, 14, 'TRUCKACT', {'TRUCKACT':[1], 'TRUCKX':[20], 'TRUCKHP':[1], 'TRUCKPARKED':[1], 'TRUCKCARGO':[0]}),
    'tower': (28, 110, 10, 'TOWERACT', {'TOWERACT':[1], 'TOWERX':[20], 'TOWERHP':[1], 'TOWERCD':[100]}),
    'tank': (29, 122, 12, 'adr.TANKACT', {'adr.TANKACT':[1], 'adr.TANKX':[20], 'adr.TANKHP':[1], 'adr.TANKCD':[100]}),
    'mine': (44, 122, 8, 'adr.MINEACT', {'adr.MINEACT':[1], 'adr.MINEX':[40]}),
    'crate': (44, 35, 10, 'CRATEACT', {'CRATEACT':[1], 'CRATEX':[40], 'CRATEY':[40]}),
}
Y_RADII = {'soldier':10, 'sniper':9, 'climber':10, 'para':10, 'plane':8,
           'bomber':10, 'heli':10, 'truck':10, 'tank':10, 'crate':12}


def main():
    for name, (center, y, radius, target, fields) in CASES.items():
        points = [(center + offset, y, abs(offset) < radius)
                  for offset in (-radius, -radius + 1, radius - 1, radius)]
        if name in Y_RADII:
            yr = Y_RADII[name]
            points += [(center, y + offset, abs(offset) < yr)
                       for offset in (-yr, -yr + 1, yr - 1, yr)]
        for shot_x, shot_y, hit in points:
            commands = initial_commands()
            setup = {'WAVETIMER':[20], 'GAMESTATE':[0], 'WALKDIR':[0, 0],
                     'adr.PSHACT':[1, 0, 0], 'adr.PSHX':[shot_x, 0, 0],
                     'adr.PSHY':[shot_y, 0, 0], 'adr.PSHDX':[0]*6, 'adr.PSHDY':[0]*6,
                     'adr.PSHLIFE':[100, 0, 0], **fields}
            commands += [change(key, value) for key, value in setup.items()]
            # Skip input for this iteration, stop at the next iteration.
            commands += [f'c {INPUT_CALL:04x} ea ea ea', 'cont',
                         f'm {sym("adr.PSHACT"):04x} l1', f'm {sym(target):04x} l1']
            output = run(commands)
            shot_active = read_byte(output, sym('adr.PSHACT'))
            target_active = read_byte(output, sym(target))
            assert shot_active == int(not hit), f'{name} ({shot_x},{shot_y}): shot={shot_active}'
            assert target_active == int(not hit), f'{name} ({shot_x},{shot_y}): target={target_active}'
        print(f'[PASS] Atari800 combat: {name} hit boundaries')


if __name__ == '__main__':
    main()
