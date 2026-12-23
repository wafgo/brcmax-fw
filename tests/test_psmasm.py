#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Roundtrip and encoding tests for tools/psmasm.py."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import psmasm


SAMPLES = [
    'mov r1, r2',
    'movi #0x1234, r5',
    'movi #0xabcd, [0x100]',
    'add r1, #0x10, r2',
    'sub [0x40], r3, [0x42]',
    'mul r4, r5, r6',
    'sl r1, #4, r2',
    'sr spr199, #8, r3',
    'sra r7, #1, r8',
    'and spr1a3, [1,p5], r46',
    'nand spr218, #0x1c0, spr218',
    'or [0,p12], #0x20, [0,p12]',
    'xor r10, r11, r12',
    'add32 spr199, #0, r42',
    'add32x spr199, [0x12], r30',
    'sub32 r42, r44, r46',
    'sub32x r42, #10, r46',
    'orx 7,8, r1, r2, r3',
    'srx 3,12, spr05e, #0, r46',
    'jzx 0,15, spr4b1, #0, 0x10',
    'jnzx 0,12, spr011, #0, 0x20',
    'je r1, #0, 0x30',
    'jne [0x3fe0], #1, 0x31',
    'jl r46, r47, 0x32',
    'jge r46, #10, 0x33',
    'jls r1, r2, 0x34',
    'jges r1, #0, 0x35',
    'jand spr041, #0x403, 0x36',
    'jnand spr372, #1, 0x37',
    'je32 spr047, [0x388], 0x38',
    'jne32 spr047, [0x308], 0x39',
    'jext 0x1c, 0x40, plain',
    'jext 0x02, 0x41',
    'jnext 0x83, 0x42',
    'jnext^ 0x88, 0x43, plain',
    'jmp 0x44',
    'call 0x45',
    'ret',
    '.raw 0x805, 0x2f02, 0x2f00, 0',
    '.raw 0x902, 0x2f21, 0x3020, 0x20c2',
    '.raw 0x801, 0x400, 0, 0',
]


def check_roundtrip(words, label):
    rebuilt = psmasm.assemble('\n'.join(psmasm.dis(w) for w in words))[0]
    assert rebuilt == words, f'roundtrip mismatch in {label}'
    print(f'{label}: {len(words)} instructions roundtripped cleanly')


if __name__ == '__main__':
    sample_words = psmasm.assemble('\n'.join(SAMPLES))[0]
    check_roundtrip(sample_words, 'synthetic ISA samples')
    for name in ('psm.S', 'psmx.S'):
        words = psmasm.assemble((ROOT / 'src' / name).read_text())[0]
        check_roundtrip(words, f'src/{name}')
