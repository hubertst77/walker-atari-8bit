#!/usr/bin/env python3
"""Validate the six-enemy budget and the deferred wave queue in Atari800."""
from pathlib import Path
import re
import tempfile
from test_emu_renderer import INPUT_CALL, LISTING, change, initial_commands, run, sym


def entry(name):
    m = re.search(rf'^[ \t]*\d+ +([0-9A-F]{{4}})\s+\.local\s+{name}\b', LISTING, re.M)
    assert m, name
    return int(m[1], 16)


def get(data, name, size=1):
    start = sym(name) - 0x2000
    return data[start:start+size]


def active(data):
    result = set()
    for prefix, count, label in [('SOL',6,'soldier'), ('TANK',2,'tank'),
                                 ('SN',2,'sniper'), ('PARA',3,'para')]:
        for i, val in enumerate(get(data, f'adr.{prefix}ACT', count)):
            if val: result.add(f'{label}{i}')
    for name in ('HELI','CLIMBER','BOMBER','PLANE','TRUCK','TOWER'):
        if get(data, name+'ACT')[0]: result.add(name.lower())
    if get(data, 'BOMBTIMER')[0]: result.add('attached_bomb')
    return result


def clear_enemies():
    names = {'adr.SOLACT':6, 'adr.TANKACT':2, 'adr.SNACT':2, 'adr.PARAACT':3,
             'HELIACT':1, 'CLIMBERACT':1, 'BOMBTIMER':1, 'BOMBERACT':1,
             'PLANEACT':1, 'TRUCKACT':1, 'TOWERACT':1}
    return [change(name, [0]*n) for name, n in names.items()]


def wave_four(tmp):
    spawn = entry('SPAWNWAVE')
    commands = initial_commands() + [change('PENDINGCNT', [0]),
        change('adr.SOLRESERVED', [0]*6), change('ZONELEG', [1]),
        change('WAVENUM', [4]), change('WAVETIMER', [20]),
        change('LEG', [1]), change('NUM', [4]),
        f'c {INPUT_CALL:04x} 20 {spawn & 255:02x} {spawn >> 8:02x}', 'cont']
    # Resume with no input. Force-clear visible enemies between frames to free
    # slots, allowing every queued unit to become active exactly once.
    commands += [f'c {INPUT_CALL:04x} ea ea ea']
    for i in range(12):
        commands += [f'write 2000 97ff {tmp}/wave-{i}.bin']
        commands += clear_enemies() + ['cont']
    output = run(commands)
    try:
        samples = [(tmp/f'wave-{i}.bin').read_bytes() for i in range(12)]
    except FileNotFoundError as e:
        raise AssertionError(output[-3000:]) from e
    expected = {*(f'soldier{i}' for i in range(6)), *(f'tank{i}' for i in range(2)),
                *(f'sniper{i}' for i in range(2)), 'plane', 'bomber', 'truck', 'climber'}
    first = {'soldier0', 'soldier1', 'tank0', 'sniper0', 'plane', 'truck'}
    assert active(samples[0]) == first, f'Unexpected initial mix: {active(samples[0])}'
    # Verify the full convoy including the reserve tank, even if a
    # player never shoots. Compare byte-aligned artwork, not hitboxes.
    convoy = commands[:commands.index(f'c {INPUT_CALL:04x} ea ea ea')+1]
    convoy += [change('adr.TANKACT',[1,1]),change('PENDINGCNT',[0])]
    for step in range(32):
        convoy += [f'write 2000 97ff {tmp}/road-{step}', 'cont']
    run(convoy)
    for step in range(32):
        snap=(tmp/f'road-{step}').read_bytes()
        left=get(snap,'TRUCKX')[0]//4
        a,b=[x//4 for x in get(snap,'adr.TANKX',2)]
        assert left+6<a and a+4<b,(step,left,a,b)
    print('[PASS] Atari800: convoy maintains gaps through arrival and parking')
    seen = set()
    pending = []
    for data in samples:
        actors = active(data)
        seen.update(actors)
        pending.append(get(data, 'PENDINGCNT')[0])
        assert len(actors) <= 6, f'Exceeded enemy budget: {actors}'
        assert get(data, 'WAVENUM')[0] == 4, 'Wave changed with enemies still queued'
        assert get(data, 'SCROLLX') == get(samples[0], 'SCROLLX'), 'Backdrop changed during wave'
    assert pending[:9] == list(range(8, -1, -1)), f'Unexpected deferred queue: {pending}'
    assert seen == expected, f'Wave lost or gained units: missing={expected-seen}, extra={seen-expected}'
    assert not any(get(samples[-1], 'adr.SOLRESERVED', 6)), 'Soldier slots left reserved'
    print('[PASS] Atari800 wave 2/4: at most 6 active; all 14 planned units deploy')


def reinforcement(tmp, kind):
    # Five regular enemies plus a plane or parked truck fill all six slots.
    commands = initial_commands() + [change('WAVETIMER',[20]), change('PENDINGCNT',[0]),
        change('adr.SOLRESERVED',[0]*6), change('adr.SOLACT',[1,1,1,0,0,0]),
        change('adr.SOLX',[8,24,40,0,0,0]), change('adr.SOLCD',[100]*6),
        change('adr.TANKACT',[1,1]), change('adr.TANKX',[8,28]),
        change('adr.TANKHP',[4,4]), change('adr.TANKCD',[100,100])]
    if kind == 'plane':
        values = {'PLANEACT':[1], 'PLANEX':[30], 'PLANEY':[24], 'PLANEHP':[3], 'PLANEDROP':[0]}
    else:
        values = {'TRUCKACT':[1], 'TRUCKX':[28], 'TRUCKHP':[3], 'TRUCKPARKED':[1], 'TRUCKCARGO':[3], 'TRUCKCD':[0]}
    commands += [change(k, v) for k,v in values.items()]
    commands += [f'c {INPUT_CALL:04x} ea ea ea', 'cont', f'write 2000 97ff {tmp}/full.bin',
                 change('adr.SOLACT',[0,1,1,0,0,0]), 'cont',
                 f'write 2000 97ff {tmp}/space.bin']
    output = run(commands)
    try:
        full = (tmp/'full.bin').read_bytes()
        space = (tmp/'space.bin').read_bytes()
    except FileNotFoundError as e:
        raise AssertionError(output[-3000:]) from e
    assert len(active(full)) <= 6 and len(active(space)) <= 6
    if kind == 'plane':
        assert not any(get(full, 'adr.PARAACT', 3)) and get(full, 'PENDINGCNT')[0] == 1
        assert any(get(full, 'adr.PARARESERVED', 3)), 'Full scene lost the parachutist'
        assert any(get(space, 'adr.PARAACT', 3)), 'Queued parachutist failed to deploy'
    else:
        assert get(full, 'TRUCKCARGO')[0] == 3
        assert get(space, 'TRUCKCARGO')[0] == 2, 'Truck failed to unload after a slot became free'
    print(f'[PASS] Atari800 reinforcements: {kind} respects the enemy budget')


def reserved_landing(tmp):
    commands = initial_commands() + [
        change('WAVETIMER',[20]), change('PENDINGCNT',[6]),
        change('adr.PENDINGENEMY',[0,1,2,3,4,5]), change('adr.SOLRESERVED',[1]*6),
        change('adr.PARAACT',[1,0,0]), change('adr.PARAX',[80,0,0]),
        change('adr.PARAY',[117,0,0]), f'c {INPUT_CALL:04x} ea ea ea',
        'cont', f'write 2000 97ff {tmp}/landing-wait.bin',
        change('adr.SOLACT',[0]*6), 'cont', f'write 2000 97ff {tmp}/landing-convert.bin']
    output = run(commands)
    try:
        waiting = (tmp/'landing-wait.bin').read_bytes()
        converted = (tmp/'landing-convert.bin').read_bytes()
    except FileNotFoundError as e:
        raise AssertionError(output[-3000:]) from e
    assert get(waiting, 'adr.PARAACT', 3)[0] == 1, 'Parachutist disappeared on landing'
    assert get(waiting, 'PENDINGCNT')[0] == 5
    assert get(converted, 'adr.PARAACT', 3)[0] == 0
    assert get(converted, 'adr.SOLACT', 6)[5] == 1, 'Parachutist did not become infantry'
    assert len(active(converted)) <= 6
    print('[PASS] Atari800: parachutist waits for an unreserved infantry slot')


def restart(tmp):
    spawn, reset = entry('SPAWNWAVE'), entry('RESETGAME')
    commands = initial_commands() + [change('PENDINGCNT',[0]), change('adr.SOLRESERVED',[0]*6),
        change('LEG',[1]), change('NUM',[4]),
        f'c {INPUT_CALL:04x} 20 {spawn & 255:02x} {spawn >> 8:02x}', 'cont',
        f'write 2000 97ff {tmp}/restart-before.bin',
        f'c {INPUT_CALL:04x} 20 {reset & 255:02x} {reset >> 8:02x}', 'cont',
        f'write 2000 97ff {tmp}/restart-after.bin']
    output = run(commands)
    try:
        before = (tmp/'restart-before.bin').read_bytes()
        after = (tmp/'restart-after.bin').read_bytes()
    except FileNotFoundError as e:
        raise AssertionError(output[-3000:]) from e
    assert get(before, 'PENDINGCNT')[0] > 0
    assert get(after, 'PENDINGCNT')[0] == 0
    assert not any(get(after, 'adr.SOLRESERVED',6))
    assert not any(get(after, 'adr.PARARESERVED',3))
    assert get(after, 'WAVENUM')[0] == 1 and len(active(after)) <= 6
    print('[PASS] Atari800: restart clears the pending queue and reservations')


def main():
    with tempfile.TemporaryDirectory(prefix='walker-wave-') as name:
        tmp = Path(name)
        wave_four(tmp)
        reinforcement(tmp, 'plane')
        reinforcement(tmp, 'truck')
        reserved_landing(tmp)
        restart(tmp)


if __name__ == '__main__':
    main()
