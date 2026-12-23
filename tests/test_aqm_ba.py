#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Aggregate release against a model of the AQM block ack window.

The model follows the values measured on the hardware: a BA
marks MPDUs of the window, the next aggregate skips them, and a release takes
the requested number plus every acknowledged MPDU right behind it. Status words are
compared with the history of each single MPDU. No timing, no DMA."""
from pathlib import Path
import random
import sys

from test_ba import ACK_REGS, LOCAL, PEER, PSM, R, TX_BASE


class AQM(PSM):
    def setup(self, sent=0):
        self.mem.clear()
        self.txs.clear()
        self.acked = set()      # positions behind the head
        self.pops = 0
        self.newly = 0
        m = self.mem
        m[0x222e] = TX_BASE
        m[0x1fec] = m[0x2409] = 32
        m[R + 32] = 0
        return m

    def write(self, v, value, n=0):
        m = self.mem
        if v == 0x243a and value & 1:       # load the received window
            assert m[0x2439] == 1
            bits = sum(m[0x2432 + i] << (16 * i) for i in range(4))
            span = m[0x2438] & 0xff
            self.loaded = {i for i in range(span + 1)
                           if (m[0x2437] + i - m[0x2436]) % 4096 < 64
                           and bits >> ((m[0x2437] + i - m[0x2436]) % 4096) & 1}
            value = 0
        elif v == 0x243b and value == 1:
            if self.loaded is not None:
                new = self.loaded - self.acked
                self.acked |= new
                m[0x2440] = len(new)
                bits = sum(1 << i for i in self.acked)
                for i in range(4):
                    m[0x243c + i] = bits >> (16 * i) & 65535
                self.loaded = None
            value = 0
        elif v == 0x2443 and value == 1:
            assert m[0x2442] == 1 and m[0x2441] & 255 == 2
            count = 1 + (m[0x2441] >> 8)
            while count in self.acked and count < 64:
                count += 1
            self.pops += count
            self.acked = {i - count for i in self.acked if i >= count}
            m[0x2444] = count
            value = 0
        super().write(v, value, n)

    loaded = None


def receive(p, start, ssn, bitmap, tid=3, badtid=False):
    """the BA passes the receive path, which must keep the raw window"""
    m = p.mem
    for i, v in enumerate(PEER):
        m[TX_BASE + 42 + i] = m[0x204a + i] = v
    for i, v in enumerate(LOCAL):
        m[TX_BASE + 45 + i] = m[0x2047 + i] = v
    m[TX_BASE + 40] = 0x88
    m[TX_BASE + 35] = tid << 12 | 8
    m[TX_BASE + 30] = m[TX_BASE + 51] = start << 4 & 65535
    p.hdr[8] = (tid ^ badtid) << 12 | 4
    p.hdr[9] = ssn << 4
    for i in range(4):
        p.hdr[10 + i] = bitmap >> (16 * i) & 65535
    m[0x1fe8] = 1
    m[0x2041] = 0x94
    m[R + 45] = 32
    m[R + 48] = 0
    m[R + 23] = 1
    p.run('rxstatus', 'rxstatus_done')
    return m[0x1fe8] == 2


def scenario(p, rng, limit, loss, noack):
    m = p.setup()
    m[0x180] = limit
    total = 400
    head = rng.randrange(4096)
    first = head
    hist = {}                   # sequence index -> rates tried
    done, status, attempts, fails = 0, [], 0, 0
    acc = [[0, 0] for _ in range(4)]
    span = -1
    while done < total:
        limit_n = rng.choice((1, 2, 7, 16, 33, 64, 64, 64))
        # gaps first, new MPDUs only behind a moving head
        todo = [i for i in range(min(64, total - done)) if i not in p.acked][:limit_n]
        assert todo[0] == 0
        attempts += 1
        rate = min(3, attempts // 3)
        span = max(span, todo[-1])
        m[0x1ead] = span        # AG_SPAN, set when the AQM picked the MPDUs
        m[0x1eab] = rate
        m[0x1ff0] = attempts
        for i in todo:
            hist.setdefault(done + i, []).append(rate)
        start = (first + done) % 4096
        answer = rng.random() >= noack
        got = set()
        if answer:
            got = {i for i in todo if rng.random() >= loss}
            have = got | p.acked
            ssn = (start - rng.choice((0, 0, 1, 5, 16))) % 4096
            bits = sum(1 << ((start + i - ssn) % 4096) for i in have
                       if (start + i - ssn) % 4096 < 64)
            got = {i for i in got if (start + i - ssn) % 4096 < 64}
            assert receive(p, start, ssn, bits)
        else:
            receive(p, start, start, 0, badtid=True)
            assert m[0x1fe8] == 1
        fails = 0 if answer else fails + 1
        n = len(todo)
        acc[rate][0] = min(255, acc[rate][0] + n)
        acc[rate][1] = min(255, acc[rate][1] + len(got))
        m[R + 20] = m[R + 24] = n
        m[R + 54] = int(answer)
        m[R + 55] = start << 4 & 65535
        m[R + 56] = 0x520
        live = p.acked | got
        p.txs.clear()
        stop = p.run('tx_ag_peak', 'tx_legacy_cleanup', 'tx_legacy_fault')
        assert stop == 'tx_legacy_cleanup'
        if 0 not in live and attempts < limit:
            assert not p.txs and p.pops == done
            assert m[0x1e98] and m[0x1eb1] == fails and m[0x1ff0] == attempts
            assert m[0x24a6] == 0x120
            continue
        # without any answer to the last try the whole window goes
        flush = 0 not in live and not answer
        count = span + 1 if flush else 1
        while count in live:
            count += 1
        assert p.pops == done + count
        assert p.txs[7] >> 8 & 127 == count
        want = ((1 << count) - 1) ^ (0 not in live)
        if flush:
            want = sum(1 << i for i in live)
        assert sum(p.txs[13 - i] << (16 * i) for i in range(4)) == want
        assert p.txs[7] >> 15 == int(want != 0) and p.txs[7] & 0xf0 == 0
        assert p.txs[3::-1] == [a << 8 | t for t, a in acc]
        assert not m[0x1e98] and not m[0x1ff0] and not m[0x1eb1]
        assert m[0x1eb0] if p.acked else span >= count or not m[0x1eb0]
        done += count
        span = max(-1, span - count)
        assert m[0x1ead] == max(span, 0)
        attempts = fails = 0
        acc = [[0, 0] for _ in range(4)]
        status.append(count)
    assert done == total == sum(status) and not p.acked


def test_window(p):
    rng = random.Random(6755)
    for limit in (2, 6, 15):
        for loss in (0, 0.02, 0.2, 0.7, 1):
            for noack in (0, 0.3):
                for _ in range(3):
                    scenario(p, rng, limit, loss, noack)
    print('AQM window, gaps with new MPDUs, limits, SSN offsets and rates passed')


def test_expired(p):
    """An expired head takes the ACKs behind it along in one status."""
    for ack in ((), (1,), (1, 2, 3), (2,), range(1, 64), (1, 17, 40)):
        for attempts in (0, 3):
            m = p.setup()
            p.acked = set(ack)
            m[0x1eb0] = 1
            m[0x1ead] = 63
            m[0x1e98] = int(attempts > 0)
            m[0x1ff0] = attempts
            m[0x1ea7] = attempts * 64
            m[TX_BASE + 29] = 0x120
            count = 1
            while count in p.acked:
                count += 1
            assert p.run('tx_expired', 'main') == 'main'
            assert p.pops == count and p.txs[7] >> 8 & 127 == count
            supr = p.txs[7] >> 4 & 7
            assert supr == (5 if count == 1 else 0)
            bits = sum(p.txs[13 - i] << (16 * i) for i in range(4))
            assert bits == (1 << count) - 2
            assert p.txs[3] == attempts * 64 or not attempts
            assert not m[0x1ff0] and not m[0x1e98] and not m[0x1fe1]
            assert m[0x1f41] == 1
    # nothing is acknowledged behind the head: one descriptor only
    m = p.setup()
    p.acked = {1}
    p.run('tx_expired', 'main')
    assert m[0x1fe1] == 1 and not p.txs
    print('Expired heads with acknowledged followers passed')


def test_contention(p):
    """Only unanswered tries of an aggregate grow the window."""
    m = p.setup()
    for left, attempts, fails, tries in ((0, 3, 0, 3), (1, 3, 0, 0), (1, 3, 2, 2)):
        m[0x120 + 1] = 15       # CWmin
        m[0x120 + 2] = 1023
        m[0x120 + 3] = 15
        m[0x21a3] = 0xffff
        m[0x120 + 4] = 3
        m[0x1e98], m[0x1ff0], m[0x1eb1] = left, attempts, fails
        m[0x1f49] = 0
        p.run('tx_legacy_backoff')
        assert m[0x2145] == min(1023, (16 << tries) - 1) + 3
    print('Contention window after partial and missing BA passed')


def test_backoff_rest(p):
    """An RX interruption leaves the rest of the slots, no new draw."""
    m = p.setup()
    for q in range(4):
        for i, v in enumerate((15, 1023, 15, (3, 7, 2, 2)[q], 20, (3, 7, 2, 2)[q] + 20)):
            m[0x120 + 16 * q + 1 + i] = v
    def rec(q):
        return m[0x120 + 16 * q + 5], m[0x120 + 16 * q + 6]
    def age(left, sel, pending):
        m[0x1fec], m[0x1f60], m[R + 50] = 32 + sel, pending, left
        m[R + 46], m[R + 49] = 0x1234, 2
        p.run('tx_ac_age')
        assert (m[R + 46], m[R + 49]) == (0x1234, 2)
    age(13, 0, 0b0011)              # 10 idle slots after arming with 23
    assert rec(0) == (13, 16) and rec(1) == (17, 24) and rec(2) == (20, 22)
    age(14, 0, 0b0011)              # only the AIFS: nothing consumed
    assert rec(0) == (13, 16) and rec(1) == (17, 24)
    age(0, 0, 0b0011)
    assert rec(0) == (0, 3) and rec(1) == (8, 15)
    age(0, 1, 0b0001)               # retry: selected AC is not pending
    assert rec(1) == (0, 7) and rec(0) == (0, 3)
    m[0x1fec] = 36
    p.run('tx_ac_age')
    assert rec(2) == (20, 22)
    # A retry draws once. The next arm uses what is left.
    m[0x1fec], m[0x1ff0], m[0x1e98], m[0x1f49], m[0x21a3] = 32, 1, 0, 0, 0xffff
    p.run('tx_legacy_backoff')
    assert m[0x2145] == 34 and rec(0) == (31, 34) and m[0x1f49] == 1
    age(24, 0, 1)
    p.run('tx_legacy_backoff')
    assert m[0x2145] == 27 and rec(0) == (24, 27)
    m[0x1f49] = 0                   # granted, next attempt draws again
    p.run('tx_legacy_backoff')
    assert m[0x2145] == 34
    print('Backoff rest over an RX interruption passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    psm = AQM(source.read_text())
    test_window(psm)
    test_expired(psm)
    test_contention(psm)
    test_backoff_rest(psm)
