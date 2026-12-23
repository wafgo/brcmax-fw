#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Check the rate block of every TX retry in the assembled PSM.

SFBL tries on the first block, then one per block."""
from pathlib import Path
import sys

from test_ba import PSM, R, TX_BASE


class RatePSM(PSM):
    def __init__(self, source):
        super().__init__(source)
        self.rlm = {}

    def read(self, v, n=0):
        if v == 0x2c80 or 0x2c00 <= v < 0x2c40:
            return self.rlm[self.address(v) + n]
        return super().read(v, n)


def test_rates(p):
    m = p.mem
    chains = [(2, 3, 4, 2), (4, 2, 3), (2, 1, 3), (4, 3, 8), (3,), (2, 0), (4, 3, 2, 1)]
    m[0x222e] = TX_BASE
    m[TX_BASE + 36] = 3
    m[TX_BASE + 25] = 0x40
    m[0x1e98] = 7
    m[R + 54] = 1
    for chain in chains:
        p.rlm.clear()
        p.rlm[3 << 8] = 1
        for i, phy in enumerate(chain):
            base = (3 << 8) + 2 + 16 * i
            p.rlm[base] = 0x20 if i + 1 == len(chain) else 0
            p.rlm[base + 1] = i + 1
            p.rlm[base + 4] = phy
        for sfbl in range(5):
            for ac in range(4):
                m[0x1fec] = 32 + ac
                m[0x180 + ac] = sfbl << 4
                for fixed in (0, 2):
                    m[TX_BASE + 26] = fixed
                    for attempts in range(16):
                        m[0x1ff0] = attempts
                        rate = 0
                        while (rate + 1 < len(chain) and chain[rate + 1] in (2, 3, 4)
                               and not fixed and attempts >= rate + max(sfbl, 1)):
                            rate += 1
                        p.run('tx_legacy_rate')
                        assert m[0x1eab] == rate
                        assert m[R + 52] == chain[rate]
                        assert m[R + 51] == rate + 1
    print('TX retry rate selection passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    psm = RatePSM(source.read_text())
    test_rates(psm)
