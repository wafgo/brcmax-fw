#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Verify hardware NAV loading on intact foreign frames and clearing on CF-End."""
from pathlib import Path
import sys

from test_ba import PSM


def run_nav(p, fc, dur):
    m = p.mem
    m.clear()
    m[0x2041] = fc
    m[0x2042] = dur
    m[0x2122] = 0x55
    m[0x2123] = 0x66
    p.run('rx_nav_foreign')
    return m[0x2126], m[0x2120], m[0x2122], m[0x2123], m[0x1f5c]


def test_nav(p):
    # Foreign data frame with duration 200 us -> spr126 = 200, spr120[13:11] = 2 (0x1000).
    assert run_nav(p, 0x0088, 200) == (200, 0x1000, 0x55, 0x66, 1)
    # Foreign RTS (0xb4) -> also sets spr120 bit 13 (0x3000).
    assert run_nav(p, 0x00b4, 300) == (300, 0x3000, 0x55, 0x66, 1)
    # Bit 15 set (AID / PS-Poll) -> ignored.
    assert run_nav(p, 0x00a4, 0xc001) == (0, 0, 0x55, 0x66, 0)
    # CF-End (0xe4) with duration 0 -> clears spr122/spr123.
    assert run_nav(p, 0x00e4, 0) == (0, 0, 0, 0, 0)
    # Ordinary frame with duration 0 -> does not clear NAV.
    assert run_nav(p, 0x0088, 0) == (0, 0, 0x55, 0x66, 0)
    print('Hardware NAV update and CF-End clear passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    test_nav(PSM(source.read_text()))
