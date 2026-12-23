#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Verify that vec_mailbox acknowledges every PSMx mailbox message type."""
from pathlib import Path
import sys

from test_ba import PSM


def run_irq(p, mbox_irq, msg_type):
    m = p.mem
    m.clear()
    m[0x21e9] = 0x8000          # bit 15 set -> warm IRQ, not cold start
    m[0x21ce] = msg_type
    p.ext = lambda cond, latch: not mbox_irq if cond == 0x92 else True
    stop = p.run('vec', 'vec_return', 'cold')
    p.ext = None
    assert stop == 'vec_return', stop
    return m[0x21d0], m[0x1fe3], m[0x1f84]


def test_mailbox(p):
    # Type 3 mailbox: acknowledged and counted in 0x3fc6 (word 0x1fe3).
    assert run_irq(p, True, 3) == (0xff, 1, 0)
    # Any other mailbox type (1, 2, 0, 7): still acknowledged via spr1d0 = 0xff,
    # counted in vec_other (0x3f08 = word 0x1f84) so IRQ never sticks.
    for msg in (0, 1, 2, 7):
        assert run_irq(p, True, msg) == (0xff, 0, 1), msg
    # Non-mailbox IRQ: does not touch spr1d0, counted in vec_other.
    assert run_irq(p, False, 3) == (0, 0, 1)
    print('Mailbox IRQ acknowledgement for all message types passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    test_mailbox(PSM(source.read_text()))
