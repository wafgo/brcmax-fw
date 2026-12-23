#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Check D11 CCMP descriptor decisions in the assembled lab PSM.

Uses synthetic metadata, slot numbers and control-register responses only.
This does not model encryption, packet data, DMA timing or RF behavior.
"""
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import psmasm
from test_ba import PSM, R, TX_BASE


class Engine(PSM):
    def read(self, v, n=0):
        if not n and v == 0x2d02:  # link entry metadata
            return self.link
        if not n and v == 0x2d46:  # negotiated BA limits
            return 0x707
        if not n and v == 0x2250 and self.states is not None:
            return self.states.pop(0)
        return super().read(v, n)

    def descriptor(self, sid=1, group=None, qos=True):
        self.mem.clear()
        self.states = None
        m = self.mem
        slot = sid + 4 if group is None else group
        hdr = 26 if qos else 24
        m[0x222e] = TX_BASE
        m[0x18] = 0xbac
        self.link = m[0xbac + slot] = slot << 5 | 5
        m[0x5f5] = 0x808
        m[TX_BASE + 25] = 0x20
        m[TX_BASE + 31] = 136
        m[TX_BASE + 32] = hdr
        m[TX_BASE + 35] = sid if group is None else 63
        m[TX_BASE + 40] = 0x4008 | qos << 7
        m[TX_BASE + 42] = int(group is not None)
        m[TX_BASE + 53 + qos] = (group or 0) << 14 | 0x2000
        m[0x24b2] = 124
        return m

    def validate(self):
        return self.run('tx_mpdu_flags', 'tx_validated', 'tx_ccmp_stop', 'main')

    def queued(self, index, count=64):
        m = self.descriptor()
        m[TX_BASE + 25] = 0xe0
        assert self.validate() == 'tx_validated'
        m[0x1e5d] = 0x101
        m[R + 20] = count
        m[R + 23] = 1
        m[R + 24] = index
        m[R + 30] = max(0, index - 8)
        m[R + 18] = 191
        m[0x23a6] = 6
        m[0x22bb] = index % 6
        m[0x2424] = 0x8000 | (index + 1 == count) << 14
        m[0x2427] = 136 + index * 20
        m[0x2415] = 0x1a10
        m[0x2250] = 0x15
        m[0x2252] = 26
        m[0x2258] = 20
        m[0x2253] = 0x8000 | 191
        for k in range(max(0, index - 8), index):
            m[0x2253] = m[0x1ed0 + k % 8] = 0x8000 | (136 + k * 20)
        return m

    def submit(self, expected):
        stop = self.run('tx_aggregate_feed', 'tx_ag_issued',
                        'tx_ccmp_fault', 'tx_legacy_fault')
        assert (stop == 'tx_ag_issued') == expected
        assert self.mem[0x239b] == (0x8060 if expected else 0)
        assert self.mem[0x1ee2] == self.mem[0x1ee4] == expected


def check_descriptors(p):
    for qos in (True, False):
        for sid, group in ([(i, None) for i in range(1, 32)] +
                           [(0, i) for i in range(4)]):
            p.descriptor(sid, group, qos)
            assert p.validate() == 'tx_validated'
            for offset, mask in ((31, 8), (32, 2), (40, 0x4000), (40, 8),
                                 (42, 1), (53 + qos, 0x4000)):
                m = p.descriptor(sid, group, qos)
                m[TX_BASE + offset] ^= mask
                assert p.validate() == 'tx_ccmp_stop'
            m = p.descriptor(sid, group, qos)
            m[0xbac + (4 + sid if group is None else group)] ^= 1
            assert p.validate() == 'tx_ccmp_stop'
    for old in range(4):
        for new in range(4):
            if old == new:
                continue
            m = p.descriptor(group=new)
            m[0xbac + old] = old << 5 | 5
            m[TX_BASE + 54] = old << 14 | 0x2000
            assert p.validate() == 'tx_ccmp_stop'
    print('Pairwise and group metadata, including GTK changes, passed')


def check_epoch(p):
    # Begin just after the selected PHY rate has been read.
    p.labels['eligible'] = next(pc + 1 for pc in
        range(p.labels['tx_validated'], p.labels['tx_aqm_init'])
        if psmasm.dis(p.code[pc]) == 'call ' + hex(p.labels['tx_legacy_rate']))
    for token in (0x101, 0x4550, 0):
        for hw in (False, True):
            m = p.queued(0)
            m[R + 17] = hw
            m[R + 52] = 2
            m[0x1e5d] = token
            if not hw:
                m[TX_BASE + 25] &= ~0x20
            assert p.run('eligible', 'tx_aqm_init', 'tx_ccmp_stop') == 'tx_aqm_init'
            assert m[R + 23] == (token == 0x101)
    print('Driver epoch handshake passed')


def check_aggregate(p):
    for i in range(64):
        m = p.queued(i)
        p.submit(True)
        assert m[0x239c] == (0x1a40 | i % 6 | (i == 63) << 15)
        assert m[0x239f] == m[0x2427]
        assert m[0x1ed0 + i % 8] == (0x8000 | m[0x2427])
        for delay in range(1, min(i, 8) + 1):
            m = p.queued(i)
            m[0x2253] = 0x8000 | (136 + (i - delay) * 20)
            p.submit(True)
            assert m[R + 30] == i - delay
        if i >= 2:
            m = p.queued(i)
            m[R + 30] = i - 1
            m[0x2253] = 0x8000 | (136 + (i - 2) * 20)
            p.submit(False)
        for addr, mask in ((0x2252, 1), (0x2253, 0x8000), (0x2253, 2),
                           (0x2254, 0x1000), (0x2258, 4), (0x2415, 8),
                           (0x2424, 0x4000), (TX_BASE + 40, 0x4000),
                           (TX_BASE + 25, 0x20), (R + 17, 1), (0x1e5d, 1)):
            m = p.queued(i)
            m[addr] ^= mask
            p.submit(False)
    print('BMC and AQM lengths, mixed sizes, engine selection and wrap passed')


def check_engine(p):
    for delay in range(8):
        for state in (0x15, 0x10, 5, 0x55, 0x155, 0x95, 0x815, 0x4015, 0x8015):
            m = p.queued(6)
            p.states = [0x115] * delay + [state]
            p.submit(state == 0x15)
            assert not p.states and m[0x1eda] == delay
    m = p.queued(6)
    p.states = [0x115] * 8 + [0x15]
    p.submit(False)
    assert p.states == [0x15] and m[0x1eda] == 8
    for ctl, fcs, status in ((0x55, 0, 8), (0x8055, 0, 24), (0x4055, 0, 24),
                             (0x50, 0, 24), (0x55, 1, 25)):
        m = p.descriptor()
        m[R + 16] = 8
        m[R + 48] = fcs
        m[0x2250] = ctl
        m[0x2227] = 0x712
        p.run('rxstatus_done', 'rxpublish')
        assert m[0x712] == status
        assert m[0x1ede] == fcs
        assert m[0x1edf] == (not fcs and ctl != 0x55)
    print('Bounded exact-ready checks and RX error reporting passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    psm = Engine(source.read_text())
    check_descriptors(psm)
    check_epoch(psm)
    check_aggregate(psm)
    check_engine(psm)
