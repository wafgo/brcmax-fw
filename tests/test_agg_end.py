#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Check when the A-MPDU loop declares the end of a PPDU.

Event 4 stays set while the PPDU is on air. Its latch is already set at the
first MPDU, so a delayed delimiter after a bad FCS must not end the PPDU.
"""
from pathlib import Path
import sys
from test_ba import PSM, R


def test_agg_end(p):
    def run(first, receiving, latch6, delay):
        """Poll until the delimiter shows up after delay polls."""
        polls = [0]

        def ext(cond, latch):
            if cond == 0x06 and not latch:
                polls[0] += 1
                return polls[0] <= delay
            if cond == 0x06:
                return latch6
            if cond == 0x84:        # inverted: false while event 4 is set
                return False if latch else not receiving
            # No new RX start and no suspend request.
            return cond == 0x83
        p.mem.clear()
        p.mem[R + 51] = 2500
        p.mem[R + 52] = 1
        p.mem[R + 53] = int(first)
        p.ext = ext
        stop = p.run('rxagg_wait', 'rxdelimiter', 'rxidle_next', 'rxdrop',
                     'rxabort')
        p.ext = None
        return stop, polls[0]

    # The next delimiter is ready, or comes late while the PPDU is on air.
    for first in (0, 1):
        for delay in (0, 1, 50):
            assert run(first, True, False, delay) == ('rxdelimiter', delay + 1)
    # The PPDU is over: answer it at once.
    assert run(1, False, False, 50) == ('rxidle_next', 1)
    # A pending event 6 or a PPDU without any MPDU keeps the loop alive.
    assert run(1, False, True, 5) == ('rxdelimiter', 6)
    assert run(0, False, False, 5) == ('rxdelimiter', 6)
    print('A-MPDU end: late delimiter, PPDU end and first MPDU passed')


class Clock(PSM):
    now = 0

    def read(self, v, n=0):
        if v == 0x2199 and not n:
            self.now += 1
        return self.now if v == 0x2199 and not n else super().read(v, n)


def test_cut(p):
    """Reception stops without an MPDU: exit via rxidle_next, no FIFO flush."""
    def run(stop, valid, mpdu, event=None, latch6=True):
        m = p.mem
        m.clear()
        p.now = 100
        m[R + 42] = m[R + 36] = 100
        m[R + 51], m[R + 52], m[R + 53] = 150, 1, mpdu

        def ext(cond, latch):
            m[0x2011] = 0x1000 * (p.now < valid)
            if cond == event:
                return False
            if cond == 0x06 and latch:
                return latch6
            if cond == 0x84:
                return False if latch else p.now >= stop
            return cond in (0x83, 0x06)
        p.ext = ext
        end = p.run('rxagg_wait', 'rxdrop', 'rxidle_next', 'rxdelimiter',
                    'rxabort')
        return end, p.now, m[0x1f59]

    for stop, valid in ((0, 0), (150, 0), (0, 150), (150, 160)):
        last = max(stop, valid, 100)
        for mpdu in (0, 1):
            end, now, cut = run(stop, valid, mpdu)
            assert (end, cut) == ('rxidle_next', 1)
            assert last + 2 <= now <= last + 12
    end, now, cut = run(0, 9999, 1, latch6=False)
    assert (end, cut) == ('rxidle_next', 0) and now <= 102
    assert run(0, 0, 1, event=0x06)[0] == 'rxdelimiter'
    assert run(0, 0, 0, event=0x06)[0] == 'rxdelimiter'
    end, now, cut = run(9999, 9999, 0)
    assert end == 'rxdrop' and now >= 250 and not cut
    print('A-MPDU end: no-flush stop when reception ends passed')


def test_hdr_cut(p):
    """Header wait exits on !0x84 & !spr011[12] for 4 us instead of 6.2 ms."""
    for stop, valid in ((0, 0), (150, 0), (0, 150), (150, 160)):
        m = p.mem
        m.clear()
        p.now = 100
        m[R + 42] = m[R + 36] = 100
        m[R + 51] = 200

        def ext(cond, latch):
            m[0x2011] = 0x1000 * (p.now < valid)
            if cond == 0x84:
                return False if latch else p.now >= stop
            return cond == 0x85
        p.ext = ext
        end = p.run('rxhdrwait', 'rxhdr', 'rxdrop', 'rxabort')
        last = max(stop, valid, 100)
        assert end == 'rxdrop' and m[0x1f5a] == 1 and last + 2 <= p.now <= last + 12
    print('A-MPDU end: rxhdrwait cut on reception end passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    test_agg_end(PSM(source.read_text()))
    test_cut(Clock(source.read_text()))
    test_hdr_cut(Clock(source.read_text()))
