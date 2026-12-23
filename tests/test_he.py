#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Model brcmax RLM updates, SU rate selection and pin lifetimes.

The input SIG words and PHY fields follow the brcmax rate.c layout.
The model supplies the TDC output, without emulating the radio.
"""
from pathlib import Path
import sys
from test_ba import PSM, R, TX_BASE


class Rates(PSM):
    def __init__(self, src):
        super().__init__(src)
        self.rlm = {}
        self.bme = {}
        self.active = None
        self.fault = False

    def write(self, v, value, n=0):
        if v == 0x223a:
            idx = value & 0xff
            if value & 0x8000:
                assert self.active is None
                self.active = idx
                self.rlm = self.bme[idx].copy()
            if value & 0x4000:
                assert self.active == idx
                self.active = None
        if v == 0x2443:
            assert self.mem[0x2442] == 0x11 and self.mem[0x2441] == 4
            if not self.fault:
                value = 0
        super().write(v, value, n)

    def read(self, v, n=0):
        if 0x2c00 <= v < 0x2c40 or 0x2c80 <= v < 0x2cc0:
            addr = self.address(v) + n
            assert self.active == addr >> 8
            return self.rlm[addr & 255]
        if v == 0x2199:
            self.mem[v] += 10
        return super().read(v, n)


def verify(p):
    m = p.mem
    m[0x1fec] = 33
    m[0x222e] = TX_BASE
    m[TX_BASE + 26] = 4
    m[R + 54] = 1
    m[0x181] = 0x73
    count = 0
    for ridx in [*range(1, 32), *range(65, 96)]:
        m[TX_BASE + 36] = ridx
        for seq, bw in enumerate([0, 1, 2, 2, 0, 2, 1, 0] * 3):
            block = [0x0b21, 0x4003, 0xfcc0 | bw << 3,
                     0x0103 if bw else 0x0101, 0x1044, bw, 3, 0x0202, 0x1010]
            p.bme[ridx] = [seq & 15, 0] + block
            m[0x1ff0] = 0
            p.run('tx_legacy_rate')
            assert p.active == ridx and m[R + 52] == 4
            # A host update cannot alter the pinned copy.
            p.bme[ridx] = [0] * (2 + len(block))
            m[R + 46] = 0x8000
            m[R + 47] = 0x1528
            assert p.run('tx_tdc_setup', 'tx_tdc_go') == 'tx_tdc_go'
            assert [m[a] for a in range(0x2506, 0x2509)] == block[1:4]
            m[0x2508] |= 0x60 if bw else 0x20
            m[0x2518] = (229, 151, 108)[bw]
            m[0x2519] = (154, 94, 61)[bw]
            assert p.run('tx_legacy_plcp', 'tx_plcp_valid') == 'tx_plcp_valid'
            assert [m[a] for a in range(0x2321, 0x2324)] == block[4:7]
            assert [m[0x2327], m[0x2328]] == block[7:9]
            assert [m[a] for a in range(0x232e, 0x2331)] == block[1:3] + [m[0x2508]]
            assert p.active == ridx
            if seq % 4 == 0:
                assert p.run('tx_legacy_disarm', 'main') == 'main'
            elif seq % 4 == 1:
                assert p.run('tx_rx_plcp', 'rx') == 'rx'
            elif seq % 4 == 2:
                m[0x1ff0] = 1
                assert p.run('tx_legacy_retry_limit', 'tx_legacy_selected') == 'tx_legacy_selected'
            else:
                m[R + 20] = 1
                assert p.run('tx_release_consume', 'tx_phase_two') == 'tx_phase_two'
            assert p.active is None
            count += 1
    # On a MEND timeout, DMA may still reference the entry.
    p.fault = True
    p.bme[ridx] = [seq & 15, 0] + block
    p.run('tx_legacy_rate')
    assert p.run('tx_release_consume', 'tx_legacy_fault') == 'tx_legacy_fault'
    assert p.active == ridx
    print(count, 'HE-SU width transitions, rate pins and releases passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    verify(Rates(source.read_text()))
