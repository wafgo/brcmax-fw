#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Check CTS and ACK response fields with the psmlab test_ba interpreter."""
from itertools import product
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import psmasm
from test_ba import PSM, R


def test_cts(p):
    def feed(ap, idx=0, fc=0xb4, fmt=0, sig=10, duration=500, band=0):
        m = p.mem
        m.clear()
        local = (0x2202, 0x4444, 0x6066)
        peer = (0x2202, 0x4444, 0x4977)
        for i, v in enumerate(local):
            m[0x1c4 + i] = m[0x184 + i] = m[0x2047 + i] = v
        for i, v in enumerate(peer):
            m[0x22b + i] = m[0x204a + i] = v
        if ap:
            m[0x2049] |= idx << 8
        m[0x187] = int(ap)
        m[0x1b4 + idx // 2] = 4 << (8 * (idx & 1))
        m[0x21c1] = 4 * int(ap)
        m[0x2041] = fc
        m[0x2042] = duration
        m[0x205d] = sig
        m[0x46] = 0xe02a if band else 0x1808
        m[R + 41] = fmt
        m[R + 45] = 20
        return m

    # OFDM includes SIFS + signal extension of 16 us and 20 us PLCP.
    # A 14-byte CCK CTS at 1 Mbit/s has a 192 us preamble and 10 us SIFS.
    cases = [(0, 10, 314), (1, 11, 60), (1, 10, 48), (1, 9, 44)]
    for ap, idx, flags, (fmt, sig, air) in product(
            (False, True), range(16), (0, 0x800, 0x1000, 0x1800), cases):
        for band in range(1 + fmt):
            m = feed(ap, idx, flags | 0xb4, fmt, sig, band=band)
            p.run('rx_check_reply')
            assert m[R] == 3 and m[R + 62] == air
            assert p.run('rx_ack_reply', 'rx_ack_arm') == 'rx_ack_arm'
            assert m[0x2321] == (sig << 8 | (0x41 if fmt else 0x40))
            assert m[0x232c] == 14
            assert m[0x232e] == (0x1c0 | sig if fmt else 0x040a)
            assert m[0x232f] == (0 if fmt else 112)
            # After RX release the TX path must use the selected peer.
            peer = [m[0x204a + i] for i in range(3)]
            for i in range(3):
                m[0x204a + i] = 0
            p.run('rx_cts_feed', 'rx_ack_send')
            assert m[0x22a9] == 0xc4 and m[0x22ab] == 500 - air
            for i in range(3):
                assert m[0x22d2 + i] == peer[i]
            assert m[0x2286] == 31 and m[0x23a1] == 10
            assert not m[0x2372] and not m[0x23a0]
            p.run('rx_ack_done', 'rx_ack_phy')
            assert m[0x1f31] == 1 and not m[0x1fb6]

    for ap in (False, True):
        for addr, value in [(0x2041, 0x04b4), (0x2041, 0x80b4),
                            (0x2042, 0), (0x2042, 0x8000), (0x2047, 0x2203),
                            (0x2048, 0), (0x204a, 0x2203), (0x205d, 110),
                            (0x1fe8, 1), (R + 48, 1), (R + 52, 1),
                            (R + 45, 19), (R + 45, 21), (R + 41, 2),
                            (0x2121, 1), (0x2181, 2),
                            (0x1b4 if ap else 0x22b, 0)]:
            m = feed(ap)
            m[addr] = value
            p.run('rx_check_reply')
            assert m[R] == 0, (ap, addr, value)
        # A peer AP emitted Duration 36 us on air even at CCK 1 Mbit/s.
        for fmt, sig, air in cases:
            for dur in (1, 36, air - 1, air, air + 1, 0x7fff):
                m = feed(ap, fmt=fmt, sig=sig, duration=dur)
                p.run('rx_check_reply')
                assert m[R] == 3 and m[R + 4] == max(0, dur - air)
                p.run('rx_cts_feed', 'rx_ack_send')
                assert m[0x22ab] == max(0, dur - air)
        for same in (True, False):
            m = feed(ap)
            for i in range(3):
                m[0x204a + i] = m[0x2047 + i] if same else 0
            p.run('rx_check_reply')
            assert m[R] == 0
        for kind in (0x10a4, 0x18a4):
            m = feed(ap, fc=kind, duration=0xc003)
            p.run('rx_check_reply')
            assert m[R] == int(ap)
    print('CTS addresses, duration, control rates, NAV and PS-Poll passed')


def test_ack_substitution(p):
    m = p.mem
    m.clear()
    peer = (0x2202, 0x4444, 0x4977)
    for i, word in enumerate(peer):
        m[0x204a + i] = word
    m[0x22cb] = 0xfff0
    p.run('rx_response_ra', 'rx_ack_send')
    assert m[0x22cb] == 0xffff
    assert [m[0x22d2 + i] for i in range(3)] == list(peer)
    assert m[0x2286] == 31 and m[0x23a1] == 10
    print('ACK response restores the TXE substitution state')


def test_response_grant(p):
    # Script the TXE wire before and after the disarm readback.
    polls = [pc for pc in range(p.labels['rx_ack_request'], p.labels['rx_ack_feed'])
             if p.code[pc] >> 42 == 0x788]
    assert len(polls) == 2
    assert all(p.code[pc] & 0x3fff == p.labels['rx_ack_feed'] for pc in polls)
    for kind, grant in product((1, 2, 3), (0, 1, 2)):
        m = p.mem
        m.clear()
        m[R], m[0x2199], m[0x2280] = kind, 45, 0x4001
        for n, pc in enumerate(polls, 1):
            target = p.labels['rx_ack_feed'] if n == grant else pc + 1
            p.code[pc] = psmasm.enc(0xf5f, 0x2000, 0, target)
        stop = p.run('rx_ack_request', 'rx_ack_feed')
        assert (stop == 'rx_ack_feed') == bool(grant)
        assert m[0x2280] == 0x4000 + (grant == 1)
        assert m[0x1fef] == int(not grant and kind != 3)
        assert m[0x1f34] == int(not grant and kind == 3)
    print('ACK, BA and CTS grants simultaneous with disarm passed')


def test_response_rates(p):
    # The low four bits are the OFDM SIGNAL rate code.
    codes = (11, 10, 14, 9, 13, 8, 12, 12, 12, 12, 12, 12)
    m = p.mem
    for ap, mask, ba, fmt in product((False, True), (0, 1, 3), (False, True), range(1, 5)):
        for idx in range((0, 1, 16, 10, 12)[fmt]):
            m.clear()
            m[R], m[R + 41] = 1 + ba, fmt
            m[0x21c1], m[0x68] = 4 * ap, mask
            m[0x205d] = (0, 11, idx | 0x80, 0x7f6, idx << 3)[fmt]
            m[0x205e] = (idx << 12) | 0x180 if fmt == 3 else 0
            assert p.run('rx_reply_prepare', 'rx_ack_arm') == 'rx_ack_arm'
            sig = codes[idx % 8 if fmt == 2 else idx]
            length = 32 if ba else 14
            assert m[0x2321] == (sig << 8 | 0x41)
            assert m[0x2323] == (3 if ap and mask == 3 else 1)
            assert m[0x232c] == length
            assert m[0x232e] == (length << 5 | sig)
            assert not m[0x232f]
    print('ACK and BA lengths, MCS mapping and antenna selection passed')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    psm = PSM(source.read_text())
    test_cts(psm)
    test_ack_substitution(psm)
    test_response_rates(psm)
    test_response_grant(psm)
