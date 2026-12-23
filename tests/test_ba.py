#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Exercise the assembled Block ACK routines without a radio or vendor image.

The interpreter implements only instructions used by these routines. It models
MAC header reads, template writes and TX status words. It cannot verify timing,
DMA ownership or over-the-air behavior. Addresses below are in 16-bit words.
"""
from collections import defaultdict
from pathlib import Path
import random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import psmasm

R = 0x2f00
LOCAL = (0x2222, 0x4444, 0x6666)
PEER = (0x8888, 0xaaaa, 0xcccc)
TX_BASE = 0xc9c + 32 * 64
ACK_REGS = (21, 26, 27, 28)


class PSM:
    def __init__(self, source):
        self.code, self.labels = psmasm.assemble(source)
        self.mem = defaultdict(int)
        self.hdr = defaultdict(int)
        self.tpl = {}
        self.txs = []
        self.ext = None  # condition model: ext(number, latch) -> bool

    def address(self, v):
        if 0x2800 <= v < R:
            return self.mem[0x2220 + ((v >> 6) & 31)] + (v & 63)
        return v

    def read(self, v, n=0):
        if v >= 0x3000:
            return ((v & 4095) | (0xf000 if v & 2048 else 0)) if not n else 0
        if v == 0x2063:
            return self.hdr[self.mem[0x2062]]
        return self.mem[self.address(v) + n]

    def write(self, v, value, n=0):
        if v >= 0x3000:
            return
        if v == 0x2372 and value & 1:
            self.tpl[value - 1] = self.mem[0x2370]
            self.tpl[value + 1] = self.mem[0x2371]
            value &= ~1
        if v == 0x229a:
            self.txs.append(value & 65535)
        self.mem[self.address(v) + n] = value & 65535

    def phy(self, reg, write):
        pass

    def run(self, start, *stops):
        pc = self.labels[start]
        stop = {self.labels[name]: name for name in stops}
        stack = []
        for _ in range(2048):
            if pc in stop:
                return stop[pc]
            w = self.code[pc]
            pc += 1
            op, a, b, c = w >> 42, w >> 28 & 16383, w >> 14 & 16383, w & 16383
            x, y = self.read(a), self.read(b)
            shift = op & 15
            mask = (2 << ((op >> 4) & 15)) - 1
            field = ((x | y << 16) >> shift) & mask
            if op == 0x804:
                stack.append(pc)
                pc = c
            elif op == 0x805:
                if not stack:
                    return
                pc = stack.pop()
            elif op == 0xf5f:
                pc = c
            elif self.ext and op >> 8 & 7 in (6, 7):
                if self.ext(op & 255, bool(a & 0x2000)) == (op >> 8 & 7 == 6):
                    pc = c
            elif op in (0x788, 0xe1c):  # no TX grant or suspend request
                continue
            elif 0x840 <= op <= 0x8b1:
                take = {0x840: not x & y, 0x841: x & y, 0x890: x == y,
                        0x891: x != y, 0x892: (x ^ 32768) < (y ^ 32768),
                        0x89a: x < y, 0x89b: x >= y, 0x89c: x > y,
                        0x89d: x <= y, 0x8b1: x != y or self.read(a, 1) != self.read(b, 1)}
                if take[op]:
                    pc = c
            elif op >> 8 in (12, 13):
                if bool(field) == (op >> 8 == 13):
                    pc = c
            elif op >> 8 == 10:
                self.write(c, field)
            elif op >> 8 == 11:
                self.write(c, ((x & mask) << shift) | (y & ~(mask << shift)))
            elif op == 0x9a0:
                hi = self.read(a, 1) + self.read(b, 1) + ((x + y) >> 16)
                self.write(c, x + y)
                self.write(c, hi, 1)
            elif op in (0x910, 0x920):
                self.write(c, x << y if op == 0x910 else x >> y)
            elif 0x940 <= op <= 0x990:
                self.write(c, {0x940: x & y, 0x950: x & ~y, 0x960: x | y,
                               0x970: x ^ y, 0x980: x + y, 0x990: x - y}[op])
            elif op == 0x902:
                self.phy(x, y & 0x20)
            else:
                raise ValueError(hex(pc - 1), psmasm.dis(w))
        raise AssertionError('step limit in ' + start)


def test_rx(p):
    m = p.mem
    for i, v in enumerate(LOCAL):
        m[0x1c4 + i] = m[0x2047 + i] = v
    for i, v in enumerate(PEER):
        m[0x204a + i] = v

    def slot(index, tid, start, generation, local=LOCAL):
        base = 0x1d50 + index * 16
        m[base + 9] = 0
        for i, v in enumerate(PEER + local):
            m[base + 10 + i] = v
        m[0x1e60 + index] = start << 4
        if generation:
            m[base + 9] = tid << 12 | generation

    def rx(seq, tid=7, first=True, bar=False, error=0, policy=0, eof=False):
        if first:
            m[R] = 0
        m[R + 1] = int(eof)
        m[R + 16] = error & 16
        m[R + 45] = 24 if bar else 110
        m[R + 48] = error & 1
        m[R + 52] = int(not bar)
        m[0x2041] = 0x84 if bar else 0x88
        m[0x2043] = seq << 4
        m[0x2044] = tid | policy << 5
        p.hdr[8] = tid << 12 | 4
        p.hdr[9] = seq << 4
        m[0x2225] = 0  # force session restoration after receiving an MPDU
        p.run('rx_check_reply')
        return m[R]

    def reply(start, seen, tid=7):
        p.tpl.clear()
        p.run('rx_ba_template')
        words = [p.tpl[0x100 + i * 2] for i in range(14)]
        assert words[:10] == [0x94, 0, *PEER, *LOCAL, 4 | tid << 12, start << 4]
        expected = sum(1 << i for i in range(64) if (start + i) % 4096 in seen)
        assert sum(v << (16 * i) for i, v in enumerate(words[10:])) == expected

    # Active BSS, other BSS on the same slice and unpublished session.
    m[0x21c1] = 4
    m[0x187] = 2
    for i, v in enumerate(LOCAL):
        m[0x184 + i] = v
    m[0x186] &= 0xf0ff
    m[0x1b5] = 0x0505
    slot(0, 7, 10, 1, (*LOCAL[:2], 0x6266))
    m[0x2049] = 0x6266
    assert rx(10) == 2
    m[0x2049] = 0x6366
    assert rx(10) == 0
    slot(1, 7, 11, 1, (*LOCAL[:2], 0x6366))
    assert rx(11) == 2
    m[0x1b5] = 0x0005
    assert rx(11) == 0
    slot(0, 7, 10, 0)
    slot(1, 7, 11, 0)
    m[0x21c1] = 0
    m[0x2049] = LOCAL[2]
    assert rx(11) == 0
    assert rx(11, bar=True) == 0

    slot(15, 7, 4094, 1)
    assert rx(4093) == 0
    assert rx(4094, eof=True) == 1
    for policy in (1, 2, 3):
        assert rx(4094, policy=policy) == 0
    assert rx(4094) == 2
    for i, err in enumerate((1, 16, 0, 1, 0, 16)):
        assert rx((4095 + i) % 4096, first=False, error=err) == 2
    reply(4094, {4094, 1, 3})
    assert rx(1, bar=True) == 2
    reply(1, {1, 3})
    assert rx(4094, bar=True) == 2
    reply(1, {1, 3})
    slot(15, 7, 1, 2)
    assert rx(1, bar=True) == 2
    reply(1, set())
    slot(15, 7, 1, 0)
    rng = random.Random(15)
    for tid in range(16):
        start = 4078
        slot(tid, tid, start, 3)
        for _ in range(12):
            size = rng.randrange(1, 65)
            seen = set()
            for i in range(size):
                error = rng.choice((0, 0, 1, 16)) if i else 0
                seq = (start + i) % 4096
                assert rx(seq, tid, first=not i, error=error) == 2
                if not error:
                    seen.add(seq)
            reply(start, seen, tid)
            start = (start + size) % 4096
    print('RX negotiation, MBSS, generation, BAR and bitmap passed')


def test_tx(p):
    m = p.mem
    m.clear()
    m[0x1fec] = 32
    m[0x2041] = 0x94
    m[R + 45] = 32
    m[TX_BASE + 40] = 0x84
    m[TX_BASE + 48] = 0x3004
    for i, v in enumerate(PEER):
        m[TX_BASE + 42 + i] = m[0x204a + i] = v
    for i, v in enumerate(LOCAL):
        m[TX_BASE + 45 + i] = m[0x2047 + i] = v

    def receive(tid=3, fcs=0, peer=0):
        m[0x1fe8] = 1
        m[0x204a] = PEER[0] + peer
        m[R + 48] = fcs
        p.hdr[8] = tid << 12 | 5
        p.run('rxstatus', 'rxstatus_done')
        return m[0x1fe8]

    assert receive() == 2
    assert receive(tid=4) == 1
    assert receive(peer=2) == 1
    assert receive(fcs=1) == 1
    m[R + 23] = 1
    m[TX_BASE + 40] = 0x88
    m[TX_BASE + 35] = 0x3008
    rng = random.Random(44)
    for n in (1, 2, 8, 15, 16, 17, 31, 32, 33, 47, 48, 49, 63, 64):
        for offset in (-65, -63, -16, -1, 0, 1, 15, 16, 32, 63, 64, 2150):
            start = rng.randrange(4096)
            ssn = (start - offset) % 4096
            m[TX_BASE + 30] = start << 4
            p.hdr[9] = ssn << 4
            for bitmap in (0, 2**64 - 1, rng.getrandbits(64)):
                for i in range(4):
                    p.hdr[10 + i] = bitmap >> (16 * i) & 65535
                m[R + 20] = n
                assert receive() == 2
                # The AQM aligns the window, see test_aqm_ba.py.
                assert m[0x1ea6] == ssn
                assert sum(m[R + k] << (16 * j) for j, k in enumerate(ACK_REGS)) == bitmap
                expected = sum(1 << j for j in range(n) if bitmap >> ((start + j - ssn) % 4096) & 1)
                acked = expected.bit_count()
                for j, k in enumerate(ACK_REGS):
                    m[R + k] = expected >> (16 * j) & 65535
                m[R + 22] = acked
                p.txs.clear()
                m[R + 54] = 1
                m[R + 55] = start << 4
                m[R + 56] = 0x523
                m[R + 24] = n
                p.run('tx_legacy_report')
                assert p.txs == [0, 0, 0, acked << 8 | n, 0, start, 0x523, 0x8003 | n << 8,
                                 0, 0, expected >> 48, expected >> 32 & 65535,
                                 expected >> 16 & 65535, expected & 65535, 0, 1]
    print('TX BAR, BA window and host status passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    psm = PSM(source.read_text())
    test_rx(psm)
    test_tx(psm)
