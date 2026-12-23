#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""RF wait timing, disarm races and exact-one TX statuses in the PSMLAB VM."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import psmasm
from test_ba import PSM, R, TX_BASE


class Lifetime(PSM):
    def reset(self, tick=0, queue=32, grant=0, preload=True, rx=False):
        self.mem.clear()
        self.txs.clear()
        self.commands = []
        self.consumed = 1
        self.ctx = TX_BASE + (queue - 32) * 64
        m = self.mem
        m[0x222e] = self.ctx
        m[0x1fec] = m[0x2409] = queue
        m[self.ctx + 29] = 0x100 | queue
        m[self.ctx + 30] = m[self.ctx + 51] = 0xfff0
        m[0x246c] = 2
        m[0x24a0] = int(preload)
        m[0x2280] = 0x481d
        m[0x3c] = 0x60
        m[0x3e] = 800
        m[0x2199], m[0x219a] = (tick << 8) & 65535, tick >> 8
        m[R + 47] = 2500
        m[R + 59] = m[0x2199]
        # Script RX start and the three grant checks around CCA withdrawal.
        pc, dest = self.rx_start
        self.code[pc] = psmasm.enc(0xf5f, 0x2000, 0, dest if rx else pc + 1)
        first, end = self.labels['tx_legacy_cca'], self.labels['tx_rx_plcp']
        for n, pc in enumerate(self.grants, 1):
            assert first <= pc < end
            target = self.labels['tx_legacy_start'] if n == grant else pc + 1
            self.code[pc] = psmasm.enc(0xf5f, 0x2000, 0, target)
        return m

    def write(self, v, value, n=0):
        if v == 0x2443 and value == 1:
            self.commands.append((self.mem[0x2442], self.mem[0x2441]))
            self.mem[0x2444] = self.consumed
            value = 0
        if v in (0x244d, 0x2288, 0x2295):
            raise AssertionError('unexpected DMA or TX command')
        super().write(v, value, n)


def test_lifetime(p):
    p.grants = [i for i in range(p.labels['tx_legacy_cca'], p.labels['tx_rx_plcp'])
                if p.code[i] >> 42 == 0x788]
    assert len(p.grants) == 3
    p.rx_start, = [(i, p.code[i] & 0x3fff) for i in
                   range(p.labels['tx_legacy_cca'], p.labels['tx_rx_plcp'])
                   if p.code[i] >> 42 == 0xf83]
    for grant in (0, 1, 2, 3):
        m = p.reset(grant=grant, rx=True)
        m[0x1ff0], m[0x1e98] = 4, 7
        m[p.ctx + 36] = 0x1234
        stop = p.run('tx_legacy_cca', 'tx_legacy_start', 'rx', 'main')
        assert stop == ('tx_legacy_start' if grant else 'rx')
        assert m[0x223a] == (0 if grant else 0x4034)
        assert m[0x1ff0] == 4 and m[0x1e98] == 7
        assert not p.txs and not p.commands and not m[0x1f48]
    print('RX start, simultaneous grants and pending retries passed')
    for tick in (0, 255, 256, 0xff00, 0xffff, 0x1ffff):
        for limit in (0, 1, 800):
            m = p.reset(tick)
            m[0x3e] = limit
            p.run('tx_legacy_cca', 'tx_cca_check')
            assert m[0x1f40] and m[0xa0f] == (tick + limit) & 65535
            for delta in (-1, 0, 1, 32767, 32768):
                m[R + 48] = (tick + limit + delta) & 65535
                stop = p.run('tx_cca_check', 'tx_cca_poll', 'tx_cca_stop')
                assert (stop == 'tx_cca_stop') == (0 <= delta < 32768)
    for grant in (0, 1, 2, 3):
        m = p.reset(grant=grant)
        m[0x3e] = 0
        stop = p.run('tx_legacy_cca', 'tx_legacy_selected', 'tx_legacy_start')
        assert stop == ('tx_legacy_start' if grant else 'tx_legacy_selected')
        assert m[0x1f48] == int(not grant)
        assert not p.txs and not p.commands
    m = p.reset()
    m[0x3c] = 0x40
    assert p.run('tx_legacy_cca', 'tx_cca_poll') == 'tx_cca_poll'
    assert not m[0x1f40]
    print('RF lifetime, wrapping 256 us tick and grant priority passed')

    for queue in range(32, 37):
        for preload in (False, True):
            for attempts in (0, 1, 4):
                m = p.reset(queue=queue, preload=preload)
                fid = m[p.ctx + 29]
                m[0x1ff0] = attempts
                m[0x1f48] = 1
                m[0x1f43] = fid
                m[0x1ff3] = 1
                m[0x1a4] = fid
                assert p.run('tx_lifetime', 'main') == 'main'
                assert p.commands == ([(17, 4)] if preload else []) + [(1, 2)]
                assert p.txs[:8] == [0, 0, 0, attempts, 0, 4095, fid, 0x153]
                assert p.txs[8:] == [0] * 7 + [1]
                assert m[0x1f41] == 1 and not m[0x1f48] and not m[0x1ff0]
                assert not m[0x1ff6]
                if queue == 36:
                    assert not m[0x1ff3] and m[0x1a4] == 0xffff
    m = p.reset()
    m[0x1f48] = 1
    m[0x1f43] = m[p.ctx + 29] + 128
    p.run('tx_lifetime', 'tx_lifetime_ok')
    assert not p.commands and not p.txs and not m[0x1f48]
    for wrong in (0, 2):
        m = p.reset()
        p.consumed = wrong
        assert p.run('tx_expired', 'main') == 'main'
        assert not p.txs and not m[0x1f41] and m[0x1fe1] == 1
    print('Queue/FID checks, preload, no attempt, retry count and DTIM passed')


def test_ack_wait(p):
    pc, = [i for i in range(p.labels['tx_legacy_rx_wait'], p.labels['tx_legacy_rx_ack'])
           if p.code[i] >> 42 == 0x609]
    dest = p.code[pc] & 0x3fff
    for done in (False, True):
        p.code[pc] = psmasm.enc(0xf5f, 0x2000, 0, pc + 1 if done else dest)
        for channel in (0x1006, 0xe02a):
            for state in (1, 2):
                for delay in (0, 127, 128, 1599, 1600):
                    m = p.mem
                    m[0x1fe8], m[0x46] = state, channel
                    m[0x1fe9] = 0xffeb
                    m[0x2199] = (m[0x1fe9] + delay) & 65535
                    stop = p.run('tx_legacy_rx_wait', 'main', 'tx_legacy_rx_finish')
                    if state == 1 and delay < (128 if done and channel == 0xe02a else 1600):
                        assert stop == 'main'
                    else:
                        assert stop == 'tx_legacy_rx_finish'
                        assert m[R + 54] == int(state == 2)
    print('ACK deadline, TSF wrap and TX completion passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    test_lifetime(Lifetime(source.read_text()))
    test_ack_wait(PSM(source.read_text()))
