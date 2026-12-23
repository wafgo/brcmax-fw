#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Recovery from a transmit fault.

Measured by starving one aggregate: conditions 0x8b (underflow) and 0x0b (PHY
error) come about 300 us after the last MPDU, spr349/34a hold the reason and
nothing changes until the status is cleared. The model keeps the PHY error
until the PHY was toggled."""
from pathlib import Path
import random
import sys

from test_aqm_ba import AQM
from test_ba import R, TX_BASE

FAULT, STEP, ACTIVE, RESYNC = 0x1f52, 0x1f53, 0x1f57, 0x1f58
STAGES = ('phy', 'ifs', 'sched', 'susp', 'dma', 'flush', 'progress', 'unstage')


class Fault(AQM):
    def arm(self, stuck=None, error=True):
        m = self.setup()
        self.stuck, self.now, self.phyreg = stuck, 0, {0x11c9: 0x40, 0x2b: 0x12}
        self.unflow, self.error, self.toggled = error, error, False
        self.unstaged = 0
        m[0x2349], m[0x234a] = int(error), 0x200 * error
        m[0x2280] = 0x481d
        m[0x2148] = 0x1d80 if stuck == 'ifs' else 0x1c80
        m[0x23ac] = int(stuck == 'sched')
        m[0x23cb] = int(stuck == 'dma')
        m[0x23bc] = 0x20 | (stuck == 'progress')
        m[0x1ee4], m[0x22bb], m[0x228a] = 1, 3, 3
        m[0x1fec] = 32
        self.ext = self.condition
        return m

    def condition(self, cond, latch):
        """True = event absent"""
        if cond == 0x8b:
            return not self.unflow
        if cond == 0x0b:
            return not self.error
        if cond == 0x20:
            flush = self.mem[0x2472] & 1
            return self.stuck == ('flush' if flush else 'susp') or not self.mem[0x2471] & 1
        return cond != 0x1c     # no suspend request

    def read(self, v, n=0):
        if v == 0x2199:
            self.now += 16
            return self.now & 65535
        return super().read(v, n)

    def write(self, v, value, n=0):
        m = self.mem
        if v == 0x2349:
            self.unflow, value = False, 0
        elif v == 0x234a:
            self.error, value = self.error and not self.toggled, 0
        elif v == 0x2443 and m[0x2442] == 0x11:
            assert m[0x2441] == 4 and m[0x2471] == m[0x2472] == 1
            assert not self.unflow and not self.error
            self.unstaged += 1
            m[0x2443] = int(self.stuck == 'unstage')
            return
        super().write(v, value, n)

    def phy(self, reg, write):
        if not write:
            self.mem[0x20c1] = self.phyreg[reg]
            return
        if reg not in self.phyreg:      # TX marker
            return
        if reg == 0x2b and self.phyreg[reg] >> 15 and not self.mem[0x20c1] >> 15:
            self.toggled = self.stuck != 'phy'
        self.phyreg[reg] = self.mem[0x20c1]


STOPS = 'tx_legacy_cleanup', 'tx_legacy_fault'


def clean(p):
    m = p.mem
    assert m[STEP] == 9 and m[FAULT] == 1 and p.unstaged == 1
    assert not p.unflow and not p.error and not m[ACTIVE] and m[RESYNC] == 1
    assert not m[0x2280] & 1 and not m[0x1fe8] and not m[0x1ee4]
    assert not m[0x228a] and not m[0x22bb] and not m[0x23ad]
    assert not m[0x2471] and not m[0x2472]
    assert m[0x2283] & 0x201 == 1
    assert p.phyreg == {0x11c9: 0x41, 0x2b: 0x12}


def test_aggregate(p):
    """One try without an answer: keep the head or give the window up."""
    for start in ('tx_ag_flow', 'tx_air_fault'):
        for attempts in (1, 5, 6):
            for sent in (1, 4, 20):
                m = p.arm()
                m[0x180] = 6
                m[0x1ff0], m[0x1ead], m[0x1eab] = attempts, 29, 1
                m[R + 23], m[R + 20], m[R + 24], m[R + 32] = 1, 30, sent, 2
                m[TX_BASE + 29], m[TX_BASE + 51] = 0x120, 0x450
                assert p.run(start, *STOPS) == 'tx_legacy_cleanup'
                clean(p)
                assert m[0x1e96] != 8       # the event, not the timeout
                if attempts < 6:
                    assert not p.txs and not p.pops and m[0x1ff0] == attempts
                    assert m[0x1e98] == 1 and m[0x1eb1] == 1
                    assert m[0x24a6] == 0x120
                else:
                    assert p.pops == 30 and not m[0x1ff0]
                    assert p.txs[7] >> 8 & 127 == 30 and not p.txs[7] >> 15
                    assert not any(p.txs[10:14])
    print('Aggregates after a transmit fault passed')


def test_single(p):
    for queue, attempts, kept in ((32, 1, True), (34, 6, True), (34, 7, False),
                                  (36, 1, False)):
        m = p.arm()
        m[0x1fec] = queue
        m[0x180 + queue - 32] = 7
        m[0x1ff0], m[R + 20], m[R + 54] = attempts, 1, 1
        m[TX_BASE + 29] = 0x120
        m[0x21c1] = 4
        m[0x187] = 3
        assert p.run('tx_air_fault', *STOPS) == 'tx_legacy_cleanup'
        clean(p)
        if kept:
            assert not p.txs and not p.pops and m[0x1ff0] == attempts
            assert not m[0x1e98]
        else:
            assert p.pops == 1 and not m[0x1ff0] and not p.txs[7] >> 15
    print('Single and group frames after a transmit fault passed')


def test_stuck(p):
    """Hardware that does not stop ends in the old permanent block."""
    for stuck in STAGES:
        m = p.arm(stuck)
        m[0x180], m[0x1ff0] = 6, 1
        m[R + 23], m[R + 20], m[R + 24] = 1, 30, 4
        assert p.run('tx_air_fault', *STOPS) == 'tx_legacy_fault', stuck
        assert m[STEP] < 9 and not m[ACTIVE] and not p.txs and not p.pops
        assert p.now < 8000
    print('Bounded recovery passed')


def test_wait(p):
    """No event: the feed loop goes on and gives up after the airtime."""
    m = p.arm(error=False)
    m[R + 62], m[R + 59], m[0x2397], m[R + 23] = 50, 0, 0x30, 1
    assert p.run('tx_ag_flow', 'tx_air_fault', 'tx_ag_fc_ready') == 'tx_air_fault'
    assert m[0x1e96] == 8 and p.now >= 50
    m[0x2397], m[0x2395], p.now = 0, 1, 0
    assert p.run('tx_ag_flow', 'tx_air_fault', 'tx_ag_fc_ready') == 'tx_ag_fc_ready'
    print('Feed wait without a fault passed')


def test_tail(p):
    """Only the first command after a reset may see an unknown tail."""
    def guard(resync, tail):
        m = p.arm(error=False)
        m[R + 24], m[R + 18], m[R + 19], m[RESYNC] = 0, 1554, 3, resync
        m[R + 47] = tail
        end = p.run('tx_ag_tail', 'tx_ag_length_ok', 'tx_ccmp_fault')
        return end == 'tx_ag_length_ok', m[RESYNC]
    assert guard(0, 0x8000 | 1554) == (True, 0)
    assert guard(1, 0x8000 | 1554) == (True, 0)
    assert guard(1, 0x8000 | 90) == (True, 0)
    assert guard(0, 0x8000 | 90) == (False, 0)
    assert guard(1, 90)[0] is False
    print('Cipher tail after a reset passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    psm = Fault(source.read_text())
    random.seed(1)
    test_aggregate(psm)
    test_single(psm)
    test_stuck(psm)
    test_wait(psm)
    test_tail(psm)
