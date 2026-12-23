#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Unit tests for the standalone PSMx ucode (own/psmx.S)."""
from pathlib import Path
import sys

from test_ba import PSM, R


class LinkPSM(PSM):
    def __init__(self, text):
        super().__init__(text)
        self.rlm = {}

    def address(self, v):
        if v & 0x3800 == 0x2800 and (v >> 6 & 31) == 20:
            return self.mem[0x2234] + (v & 63)
        return super().address(v)

    def read(self, v, n=0):
        if v & 0x3800 == 0x2800 and (v >> 6 & 31) == 20:
            return self.rlm.get(self.address(v) + n, 0)
        return super().read(v, n)

    def write(self, v, x, n=0):
        if v & 0x3800 == 0x2800 and (v >> 6 & 31) == 20:
            self.rlm[self.address(v) + n] = x & 0xffff
            return
        super().write(v, x, n)


def test_cold_and_suspend(p):
    m = p.mem
    m.clear()
    # Cold start (spr1e9 bit 15 clear), warm-clear skip bit 5 set so test is fast.
    m[0x21c6] = 0x20
    p.ext = lambda cond, latch: cond == 0x1c  # EN_MAC clear -> stays in susp_loop
    stop = p.run('vec', 'susp_loop')
    assert stop == 'susp_loop'
    assert m[0x006] == 3                    # DBGST_X == 3 (suspended)
    assert m[0x21c2] == 1                   # MI_MACSSPNDD signaled
    assert m[0x1f07] == 0x5058              # PSMX_MAGIC
    assert m[0x21f4] & 0x120 == 0x120       # bits 8 and 5 set
    assert m[0x1f01] == 1                   # PSMX_SUSP_CNT
    # Now enable MAC (cond 0x1c false) -> resumes into main.
    p.ext = lambda cond, latch: cond != 0x1c
    stop = p.run('susp_loop', 'main')
    assert stop == 'main'
    assert m[0x006] == 2                    # DBGST_X == 2 (active)
    assert m[0x1f02] == 1                   # PSMX_RESUME_CNT
    print('PSMx cold start, suspend and resume passed')


def test_macreq(p):
    m = p.mem
    m.clear()
    p.rlm.clear()
    # ADD (type 7) with 2 station IDs: clears bit 15 of link word 20 for both.
    p.rlm[(3 << 8) + 20] = 0x8123
    p.rlm[(5 << 8) + 20] = 0xc456
    m[0x0e0] = 9                            # M_MACREQ_CMD = ADD (bit 0 + bit 3)
    m[0x0e1] = 7                            # M_MACREQ_TYPE = ADD
    m[0x0e3] = 2                            # NPARAM = 2
    m[0x0e4] = 3                            # sid 3
    m[0x0e5] = 5                            # sid 5
    m[0x21c6] = 0x100                       # MACREQ_BUSY
    p.run('handle_macreq')
    assert m[0x0e0] == 2                    # DONE set, bits 0/2/3 cleared
    assert m[0x21c6] == 0x100               # W1C written to bit 8
    assert m[0x21c3] == 0x800               # host irq bit 11
    assert m[0x073] == 1 and m[0x1f03] == 1 # ack & diag counter
    assert m[0x07b] == 2                    # M_LINK_UPD = 2
    assert p.rlm[(3 << 8) + 20] == 0x0123
    assert p.rlm[(5 << 8) + 20] == 0x4456

    # UPD (type 0) while suspended: served directly from susp_loop.
    m[0x0e0] = 1
    m[0x0e1] = 0
    m[0x0e3] = 1
    m[0x0e4] = 3
    m[0x21c6] = 0x100
    p.run('handle_macreq')
    assert m[0x0e0] == 2 and m[0x1f03] == 2
    print('PSMx host MACREQ (ADD/UPD) passed')


def test_mailbox_irq(p):
    m = p.mem
    m.clear()
    m[0x21e9] = 0x8000
    p.ext = lambda cond, latch: False if cond == 0x92 else True
    assert p.run('vec', 'vec_ret') == 'vec_ret'
    assert m[0x21d0] == 0xff and m[0x1f05] == 1 and m[0x1f06] == 0
    m.clear()
    m[0x21e9] = 0x8000
    p.ext = lambda cond, latch: True
    assert p.run('vec', 'vec_ret') == 'vec_ret'
    assert m[0x21d0] == 0 and m[0x1f05] == 0 and m[0x1f06] == 1
    print('PSMx mailbox IRQ acknowledgement passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psmx.S'
    psm = LinkPSM(source.read_text())
    test_cold_and_suspend(psm)
    test_macreq(psm)
    test_mailbox_irq(psm)
