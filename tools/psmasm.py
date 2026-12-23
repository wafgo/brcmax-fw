#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Small assembler for the rev 130 d11 PSM.

Instruction: 64 bit LE, opcode at bit 42, operands a 41:28, b 27:14, c 13:0.
Operands:
  #imm      0x3000 | imm12
  rN        0x2f00 | N          (N < 64)
  sprNNN    0x2000 | NNN        (NNN < 0x800), pN = spr 0x220+N
  [off,pN]  0x2800 | N<<6 | off (indirect, off < 64)
  [0xBYTE]  SHM word BYTE/2     (direct, BYTE < 0x4000, even)
Mnemonics (canonical, also what dis() prints):
  or/and/add/... A, B, C     C = A op B   (ALU table below)
  mov A, C                   = or A, #0, C
  movi #imm16, C             = orx 7,8, #hi, #lo, C
  orx/srx M,S, A, B, C
  je/jne/... A, B, label     (JCC table)
  jzx/jnzx M,S, A, B, label
  jext/jnext COND, label     a=0x2000 = EOI: test and clear the event latch
  jext/jnext COND, label, plain   a=0: plain test, no EOI (stock 0x1c, 0x07)
  jmp label                  = jnext 0x5f
  call label / ret           (a,b as in stock: 0x2f00 / ret 0x2f02,0x2f00)
  nop                        = mov r0, r0 ... use 'or #0,#0,#0'? no: 'jmp next'
  .raw OP, A, B, C           raw fields (numbers)
  .word VALUE                raw 64 bit
  MNEMONIC^ ...              same with opcode bit 11 clear (no effect)
Labels: 'name:'; '; comment'. '.equ NAME, value'.
usage: psmasm.py in.S out.bin [list]
"""
import re
import sys

JCC = {'je': 0x890, 'jne': 0x891, 'jls': 0x892, 'jges': 0x893, 'jgs': 0x894,
       'jles': 0x895, 'jdn': 0x896, 'jdpz': 0x897, 'jdp': 0x898, 'jdnz': 0x899,
       'jl': 0x89a, 'jge': 0x89b, 'jg': 0x89c, 'jle': 0x89d,
       'jnand': 0x840, 'jand': 0x841, 'js': 0x850, 'jns': 0x851,
       # psmlab t8/t9: 0x8FC = condition C on ALU op F (C as in 0x89C)
       'jsrz': 0x820, 'jsrnz': 0x821, 'jsran': 0x832, 'jsrapz': 0x833,
       'jorz': 0x860, 'jornz': 0x861, 'jxe': 0x870, 'jxne': 0x871,
       'jaddz': 0x880, 'jaddnz': 0x881, 'jaddn': 0x886, 'jaddpz': 0x887,
       'jadd32z': 0x8a0, 'jadd32nz': 0x8a1, 'jadd32n': 0x8a6,
       'jadd32pz': 0x8a7}
# 0x8bC: 32 bit compare of {A+1:A} with {B+1:B} (register/SHM pairs)
for _c, _n in enumerate(['je', 'jne', 'jls', 'jges', 'jgs', 'jles', 'jdn',
                         'jdpz', 'jdp', 'jdnz', 'jl', 'jge', 'jg', 'jle']):
    JCC[_n + '32'] = 0x8b0 + _c
ALU = {'mul': 0x901, 'sl': 0x910, 'sr': 0x920, 'sra': 0x930, 'and': 0x940,
       'nand': 0x950, 'or': 0x960, 'xor': 0x970, 'add': 0x980, 'addc': 0x984,
       'sub': 0x990, 'subc': 0x994, 'add32': 0x9a0, 'add32x': 0x9a4,
       'sub32': 0x9b0, 'sub32x': 0x9b4}
RJCC = {v: k for k, v in JCC.items()}
RALU = {v: k for k, v in ALU.items()}
# old names, still accepted for the lab programs t1..t10
ALU.update({'add.': 0x9a0, 'addc.': 0x9a4, 'sub.': 0x9b0, 'subc.': 0x9b4})


def num(s, eq):
    s = s.strip()
    if s in eq:
        return eq[s]
    return int(s, 0)


def opnd(s, eq):
    s = s.strip()
    if s in eq:
        s = str(eq[s])
    m = re.fullmatch(r'#(.+)', s)
    if m:
        v = num(m.group(1), eq)
        if not 0 <= v <= 0xfff:
            raise ValueError('imm12 out of range: ' + s)
        return 0x3000 | v
    m = re.fullmatch(r'r(\d+)', s)
    if m and int(m.group(1)) < 64:
        return 0x2f00 | int(m.group(1))
    m = re.fullmatch(r'p(\d+)', s)
    if m and int(m.group(1)) < 16:
        return 0x2000 | (0x220 + int(m.group(1)))
    m = re.fullmatch(r'spr([0-9a-fA-F]+)', s)
    if m:
        v = int(m.group(1), 16)
        if v >= 0x800:
            raise ValueError('spr out of range: ' + s)
        return 0x2000 | v
    m = re.fullmatch(r'\[(\w+),\s*p(\d+)\]', s)
    if m:
        off, p = num(m.group(1), eq), int(m.group(2))
        if off >= 64 or p >= 32:
            raise ValueError('indirect out of range: ' + s)
        return 0x2800 | p << 6 | off
    m = re.fullmatch(r'\[(.+)\]', s)
    if m:
        a = num(m.group(1), eq)
        if a & 1 or a >= 0x4000:
            raise ValueError('shm byte address bad: ' + s)
        return a >> 1
    raise ValueError('bad operand: ' + s)


def enc(op, a, b, c):
    return op << 42 | a << 28 | b << 14 | c


def split(args):
    out, depth, cur = [], 0, ''
    for ch in args:
        if ch == '[':
            depth += 1
        elif ch == ']':
            depth -= 1
        if ch == ',' and not depth:
            out.append(cur.strip())
            cur = ''
        else:
            cur += ch
    if cur.strip():
        out.append(cur.strip())
    return out


def assemble(text):
    lines, labels, eq, pc = [], {}, {}, 0
    for ln, raw in enumerate(text.splitlines(), 1):
        s = raw.split(';')[0].strip()
        while True:
            m = re.match(r'([A-Za-z_]\w*):\s*(.*)', s)
            if not m:
                break
            labels[m.group(1)] = pc
            s = m.group(2)
        if not s:
            continue
        m = re.match(r'\.equ\s+(\w+)\s*,\s*(.+)', s)
        if m:
            eq[m.group(1)] = num(m.group(2), eq)
            continue
        m = re.match(r'\.org\s+(.+)', s)
        if m:
            org = num(m.group(1), eq)
            while pc < org:
                lines.append((ln, 'jmp', ['%d' % (pc + 1)]))
                pc += 1
            continue
        mn, _, args = s.partition(' ')
        lines.append((ln, mn.lower(), split(args)))
        pc += 1

    def tgt(s):
        s = s.strip()
        if s.startswith('->'):
            s = s[2:].strip()
        if s in labels:
            return labels[s]
        return int(s, 0)

    words = []
    for ln, mn, a in lines:
        try:
            words.append(one(mn, a, eq, tgt))
        except (ValueError, IndexError, KeyError) as e:
            raise SystemExit('line %d: %s: %s' % (ln, mn, e))
    return words, labels


def ms(s):
    m, s2 = s.split(',') if ',' in s else (None, None)
    return int(m), int(s2)


def one(mn, a, eq, tgt):
    if mn.endswith('^'):
        return one(mn[:-1], a, eq, tgt) & ~(1 << 53)
    O = lambda s: opnd(s, eq)
    if mn == '.word':
        return num(a[0], eq)
    if mn == '.raw':
        return enc(*[num(x, eq) for x in a])
    if mn in ALU:
        return enc(ALU[mn], O(a[0]), O(a[1]), O(a[2]))
    if mn == 'mov':
        return enc(0x960, O(a[0]), 0x3000, O(a[1]))
    if mn == 'movi':
        v = num(a[0].lstrip('#'), eq)
        return enc(0xb78, 0x3000 | v >> 8, 0x3000 | (v & 0xff), O(a[1]))
    if mn in ('orx', 'srx', 'jzx', 'jnzx'):
        m, s = int(a[0]), int(a[1])
        base = {'orx': 0xb00, 'srx': 0xa00, 'jzx': 0xc00, 'jnzx': 0xd00}[mn]
        last = tgt(a[4]) if mn[0] == 'j' else O(a[4])
        return enc(base | m << 4 | s, O(a[2]), O(a[3]), last)
    if mn in JCC:
        return enc(JCC[mn], O(a[0]), O(a[1]), tgt(a[2]))
    if re.fullmatch(r'jc[0-9a-f]{3}', mn):
        return enc(int(mn[2:], 16), O(a[0]), O(a[1]), tgt(a[2]))
    if mn == 'jmp':
        return enc(0xf5f, 0x2000, 0, tgt(a[0]))
    if mn in ('jext', 'jnext'):
        eoi = 0 if len(a) > 2 and a[2].strip() == 'plain' else 0x2000
        return enc((0xe00 if mn == 'jext' else 0xf00) | num(a[0], eq),
                   eoi, 0, tgt(a[1]))
    if mn == 'call':
        return enc(0x804, 0x2f00, 0x2f00, tgt(a[0]))
    if mn == 'ret':
        return enc(0x805, 0x2f00, 0x2f00, 0)
    raise ValueError('unknown mnemonic')


def dopnd(v):
    if v & 0x3000 == 0x3000:
        return '#0x%x' % (v & 0xfff)
    if v & 0x3f00 == 0x2f00 and (v & 0xff) < 64:
        return 'r%d' % (v & 0xff)
    if v & 0x3800 == 0x2800 and v & 0x3f00 != 0x2f00:
        return '[%d,p%d]' % (v & 0x3f, (v >> 6) & 0x1f)
    if v & 0x3800 == 0x2000:
        n = v & 0x7ff
        if 0x220 <= n < 0x230:
            return 'p%d' % (n - 0x220)
        return 'spr%03x' % n
    if v < 0x2000:
        return '[0x%x]' % (v * 2)
    return None


def dis(x):
    """canonical text that assembles back to exactly x, else .raw"""
    if not x >> 53 & 1:
        t = dis(x | 1 << 53)
        if t.startswith('.raw'):
            return dis1(x)
        mn, _, rest = t.partition(' ')
        return mn + '^ ' + rest
    return dis1(x)


def dis1(x):
    op, a, b, c = x >> 42, (x >> 28) & 0x3fff, (x >> 14) & 0x3fff, x & 0x3fff
    A, B, C = dopnd(a), dopnd(b), dopnd(c)
    raw = '.raw 0x%x, 0x%x, 0x%x, 0x%x' % (op, a, b, c)
    if None in (A, B):
        return raw
    if op in RALU and C:
        return '%s %s, %s, %s' % (RALU[op], A, B, C)
    hi, m, s = op & 0xf00, (op >> 4) & 0xf, op & 0xf
    if hi in (0xa00, 0xb00) and C:
        return '%s %d,%d, %s, %s, %s' % ('orx' if hi == 0xb00 else 'srx', m, s, A, B, C)
    if hi in (0xc00, 0xd00):
        return '%s %d,%d, %s, %s, 0x%x' % ('jzx' if hi == 0xc00 else 'jnzx', m, s, A, B, c)
    if op in RJCC:
        return '%s %s, %s, 0x%x' % (RJCC[op], A, B, c)
    if hi in (0xe00, 0xf00) and a in (0, 0x2000) and b == 0:
        if op == 0xf5f and a:
            return 'jmp 0x%x' % c
        return '%s 0x%x, 0x%x%s' % ('jext' if hi == 0xe00 else 'jnext', op & 0xff,
                                    c, '' if a else ', plain')
    if op == 0x804 and a == b == 0x2f00:
        return 'call 0x%x' % c
    if op == 0x805 and (a, b, c) == (0x2f00, 0x2f00, 0):
        return 'ret'
    return raw


def main():
    src, out = sys.argv[1], sys.argv[2]
    words, labels = assemble(open(src).read())
    with open(out, 'wb') as f:
        for w in words:
            f.write(w.to_bytes(8, 'little'))
    if len(sys.argv) > 3:
        inv = {}
        for k, v in labels.items():
            inv.setdefault(v, []).append(k)
        for pc, w in enumerate(words):
            for k in inv.get(pc, []):
                print('%s:' % k)
            print('  %04x: %016x  %s' % (pc, w, dis(w)))
    print('%d instructions, %d bytes' % (len(words), 8 * len(words)),
          file=sys.stderr)


if __name__ == '__main__':
    main()
