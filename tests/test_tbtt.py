#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Check beacon dispatch and writes to persistent retry state in assembled PSM."""
from itertools import product
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import psmasm
from test_ba import PSM, R


def split(code, pc):
    insn = code[pc]
    return (insn >> 42) | 0x800, (insn >> 28) & 16383, (insn >> 14) & 16383, insn & 16383


def writes(code, labels):
    # Follow the full beacon subgraph, including both arms of every branch.
    # A call adds both its callee and its continuation. Stop at ret or main.
    seen = set()
    todo = [labels['beacon_tick'], labels['beacon_due']]
    written = set()
    while todo:
        pc = todo.pop()
        if pc in seen or pc in (labels['main'], labels['rx'], labels['tx_beacon_idle']):
            continue
        seen.add(pc)
        op, _, _, dst = split(code, pc)
        if op == 0x805:
            continue
        if op == 0xf5f:
            todo.append(dst)
            continue
        todo.append(pc + 1)
        if op == 0x804 or op >= 0xc00 or 0x820 <= op < 0x900:
            todo.append(dst)
            continue
        assert 0x900 <= op < 0xc00, psmasm.dis(code[pc])
        if dst >= 0x3000:
            continue
        assert not 0x2800 <= dst < 0x2f00, 'Indirect write at ' + hex(pc)
        written.add(dst)
        if op in (0x9a0, 0x9a4, 0x9b0, 0x9b4):
            written.add(dst + 1)
    # SHM offsets here are words. The beacon grant also clears the RF wait.
    shm = {0x191, 0x1f40, *range(0x1f4a, 0x1f52), *range(0x1fc4, 0x1fd0), 0x1fe0, 0x1ff3, 0x1ff5, 0x1ff9}
    assert {v for v in written if v < 0x2000} <= shm, sorted(hex(v) for v in written if v < 0x2000)
    # No AQM consume, rate selection or TX status report.
    # The beacon may clear the aggregate pointer, set again before retry.
    assert {v for v in written if 0x2400 <= v < 0x2500} == {0x2424}
    assert not written.intersection({0x2299, 0x229a, 0x222e, 0x2230, 0x2232, 0x223a})
    assert not written.intersection(range(0x2f10, 0x2f21))
    print(len(seen), 'reachable beacon instructions')


def due(psm):
    """RX and TX go on during the lead. An RX start keeps the beacon."""
    m = psm.mem
    cond = {}
    psm.ext = lambda n, latch: cond.get(n, False)
    lead, T0, STATE, COUNT, LEFT, NEXT, MAP = 5000, 0x1f4b, 0x1f4a, 0x1f4c, 0x1f4d, 0x1f4e, 0x1f4f

    def reset(state=1, dtim=0, fifo=0, group=0xffff):
        m.clear()
        cond.clear()
        m[0x18d], m[0x187], m[COUNT], m[STATE] = lead, 2, 2, state
        m[0x1f50], m[0x2452], m[0x191] = dtim, fifo << 4, group
        m[T0] = 0xf000

    for at, stop in ((0, 'tx_beacon_idle'), (lead - 1, 'tx_beacon_idle'), (lead, 'bcn_find'),
                     (30000, 'bcn_find'), (30001, 'main')):
        reset()
        m[0x2199] = (0xf000 + at) & 65535
        got = psm.run('beacon_due', 'tx_beacon_idle', 'bcn_find', 'main')
        assert got == stop, (at, got)
        assert m[STATE] == {'tx_beacon_idle': 1, 'bcn_find': 2, 'main': 0}[stop]
    for dtim, fifo, group, late in ((0, 1, 5, 0), (1, 0, 0xffff, 0), (1, 1, 0xffff, 1), (1, 1, 5, 0)):
        reset(1, dtim, fifo, group)
        m[0x2199] = (0xf000 + lead) & 65535
        assert psm.run('beacon_due', 'bcn_find') == 'bcn_find'
        assert m[R + 54] == int(dtim and fifo and group != 0xffff) and m[0x1ff9] == late
        assert (m[R + 62], m[R + 63], m[R + 56], m[R + 37]) == (2, 2, 0, 0)
    # The second template lost the medium: only that one is left.
    reset(2)
    m[LEFT], m[NEXT] = 2, 0
    m[R + 62], m[R + 56], m[R + 37], m[0x2280] = 1, 5, 9, 0x481d
    cond[0x88] = True               # no grant. RX start: 0x83 is false
    assert psm.run('bcn_tx_request', 'bcn_tx_feed', 'bcn_stop', 'rx') == 'rx'
    assert not m[0x2280] & 1 and (m[STATE], m[LEFT], m[NEXT], m[MAP]) == (3, 1, 5, 9)
    m[0x2199] = (0xf000 + lead + 700) & 65535
    assert psm.run('beacon_due', 'bcn_find') == 'bcn_find'
    assert (m[R + 62], m[R + 56], m[R + 37]) == (1, 5, 9)
    assert m[STATE] == 3
    # The TBTT start works once per TBTT.
    for state, left, ctl in ((2, 2, 0x4993), (2, 1, 0x481d), (3, 2, 0x481d), (3, 1, 0x481d)):
        m[STATE], m[R + 62], m[R + 63], m[0x2280] = state, left, 2, 0
        psm.run('bcn_arm', 'bcn_tx_request')
        assert m[0x2280] == ctl
    # The host changed the number of BSSes.
    m[0x187] = 1
    assert psm.run('beacon_due', 'main') == 'main' and not m[STATE]
    print('Beacon lead, group map, RX preemption and resume passed')


def dispatch(code, labels):
    stops = ('main', 'rx', 'sentry', 'tx_legacy_rx_wait', 'beacon_tick', 'beacon_due', 'tx_legacy_selected')
    stop = {labels[name]: name for name in stops}
    count = 0
    for suspend, rx, ack, attempts, held, tbtt, state in product(
            (False, True), (False, True), (0, 1, 2), range(16), (0, 1, 17, 64), (False, True), (0, 1, 2)):
        # Empty FIFO pending mask. A held retry must still select the old head.
        mem = {0x1fe8: ack, 0x1ff0: attempts, 0x1e98: held, 0x2491: 0, 0x1f4a: state}
        cond = {0x1c: suspend, 0x83: not rx, 0x95: not tbtt}
        pc = labels['m3']
        sampled = False
        for _ in range(16):
            if pc in stop:
                break
            op, a, b, target = split(code, pc)
            if op >= 0xe00:
                if op & 255 == 0x95:
                    assert not sampled and a == 0x2000
                    sampled = True
                branch = cond[op & 255] == (op < 0xf00)
            else:
                x, y = mem[a], b & 0xfff
                branch = {0x890: x == y, 0x891: x != y, 0x840: not x & y}[op]
            pc = target if branch else pc + 1
        eligible = not (suspend or rx or ack) and (not attempts or bool(held))
        assert sampled == eligible
        if suspend:
            expected = 'sentry'
        elif rx:
            expected = 'rx'
        elif ack:
            expected = 'tx_legacy_rx_wait'
        elif tbtt and (not attempts or held):
            expected = 'beacon_tick'
        elif state and eligible:
            expected = 'beacon_due'
        elif attempts:
            expected = 'tx_legacy_selected'
        else:
            expected = 'main'
        assert stop[pc] == expected, (expected, stop[pc], mem, cond)
        count += 1
    print(count, 'dispatch combinations passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    words, labels = psmasm.assemble(source.read_text())
    writes(words, labels)
    dispatch(words, labels)
    due(PSM(source.read_text()))
