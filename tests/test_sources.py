#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Check that each ALU or comparison reads at most one SHM and one SPR address."""
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import psmasm


def source(v):
    if v < 0x2000 or 0x2800 <= v < 0x2f00:
        return 'SHM'
    if 0x2000 <= v < 0x2800:
        return 'SPR'
    return None


def check_sources(words):
    conflicts = []
    for pc, word in enumerate(words):
        op = (word >> 42) | 0x800
        if not 0x820 <= op < 0xe00:
            continue
        a, b = word >> 28 & 0x3fff, word >> 14 & 0x3fff
        kind = source(a)
        if a != b and kind and kind == source(b):
            conflicts.append(f'{pc:04x} reads distinct {kind} addresses in {psmasm.dis(word)}')
    return conflicts


def test_sources(path):
    for line, kind in [('or spr04a, spr04b, r46', 'SPR'),
                       ('jne32 spr04a, spr047, 0', 'SPR'),
                       ('je spr04c, spr049, 0', 'SPR'),
                       ('add^ [0x12], [1,p5], r2', 'SHM'),
                       ('jzx 0,1, [1,p5], [2,p6], 0', 'SHM')]:
        errors = check_sources(psmasm.assemble(line)[0])
        assert len(errors) == 1 and kind in errors[0]
    words = psmasm.assemble(path.read_text())[0]
    errors = check_sources(words)
    assert not errors, '\n'.join(errors)
    print(f'{len(words)} instructions checked for SHM and SPR source conflicts')


if __name__ == '__main__':
    source_path = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / 'src/psm.S'
    test_sources(source_path)
