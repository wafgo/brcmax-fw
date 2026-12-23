#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Exercise the error exit before RX header DMA and Block ACK processing."""
from pathlib import Path
import sys
from test_ba import PSM


def test_rx_fifo(p):
    for bits in range(16):
        m = p.mem
        m.clear()
        m[0x200b] = 0x400 | bits
        m[0x206c] = 0x100  # Force the separate RCF-full exit for a good payload.
        m[0x21f4] = 0x100
        m[0x21d8] = 0xff03
        m[0x2001] = 0x20c2
        stop = p.run('rxcomplete', 'rxdrop', 'rxunlock_drop')
        assert stop == ('rxdrop' if bits else 'rxunlock_drop')
        assert m[0x21f4] == (0x100 if bits else 0)
        p.run(stop, 'main')
        # The model records writes to the write-one-to-clear register.
        assert m[0x200b] == 0xffff
        assert m[0x2003] & 0x8000 and m[0x2001] & 0x800
        assert m[0x2001] & 0x1f == 0x14
        assert m[0x21f4] == 0x100 and m[0x21d8] == 0xff03
        assert m[0x1f86] == 1 and not m[0x1fa5]
        assert not m[0x201e] and not m[0x206a]
    print('RX FIFO error, RCF-full and flush paths passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    test_rx_fifo(PSM(source.read_text()))
