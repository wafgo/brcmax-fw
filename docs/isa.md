# D11 rev 130 PSM ISA

Both PSM and PSMx use the same 64-bit LE instruction format. Main UCM is up to
`0x2800` instructions (80 KiB). Live main PSM PC is readable at D11 reg `0x154`.

## Format

```
63:54  53  52:42      41:28    27:14    13:0
0      L   op[10:0]   a[13:0]  b[13:0]  c[13:0]
```

- `op` is 12 bits (`53:42`). Bit 53 (`L`) is normally `1` (`0x800..0xfff`).
  Tested 34 pairs with bit 53 clear vs set on BCM6755: identical behavior.
  In `psmasm.py`, trailing `^` clears bit 53.
- ALU/bitfield: `c = a OP b`.
- Compare jumps: compare `a` and `b`, target PC `c`.
- `jext`/`jnext`: `a = 0x2000` (EOI) or `0` (plain), `b = 0`, target `c`.

## Operands (14 bit)

| Range | Syntax | Meaning |
|---|---|---|
| `0x0000..0x1fff` | `[0xBYTE]` | Direct SHM/SHMX word (`BYTE / 2`, 16 KiB total) |
| `0x2000..0x27ff` | `sprNNN`, `p0..p15` | SPR `NNN` (`p0..p15` = `spr220..spr22f`) |
| `0x2800..0x2eff` | `[off,pN]` | Indirect word `pN + off` (`off` 0..63, `N` 0..27; `p16..p21` = Rate/Link mem) |
| `0x2f00..0x2f3f` | `r0..r63` | 16-bit GPRs |
| `0x3000..0x3fff` | `#imm12` | 12-bit unsigned immediate |

### Hardware rules (tested on BCM6755)

- **Max 1 SHM source per instruction.** Two SHM sources read the first one twice (`a + a`). One SHM source + SHM dest is fine.
- **Max 1 distinct SPR source per instruction.** Same single read port. Checked by `tests/test_sources.py`.
- `[off,pN]` counts in **16-bit words**, not bytes.
- No carry flag (`0x984`/`0x994` act like plain `add`/`sub`). Use 32-bit pair ops instead.

## ALU (`0x900..0x9bf`)

| Op | Mnemonic | Effect |
|---|---|---|
| `0x901` | `mul A, B, C` | `C = (A*B) >> 16`, `spr1c7 = (A*B) & 0xffff` (unsigned) |
| `0x910` | `sl` | `(A << (B & 15)) & 0xffff` |
| `0x920` | `sr` | `A >> (B & 15)` (logical) |
| `0x930` | `sra` | `signed(A) >> (B & 15)` |
| `0x940` | `and` | `A & B` |
| `0x950` | `nand` | `A & ~B` (bit clear, not `~(A&B)`) |
| `0x960` | `or` | `A \| B` (`mov A, C` = `or A, #0, C`) |
| `0x970` | `xor` | `A ^ B` |
| `0x980` | `add` (`0x984` `addc`) | `(A + B) & 0xffff` |
| `0x990` | `sub` (`0x994` `subc`) | `(A - B) & 0xffff` |
| `0x9a0` | `add32` | 32-bit pair `{C+1:C} = {A+1:A} + {B+1:B}` (`#imm` has hi=0) |
| `0x9a4` | `add32x` | `{C+1:C} = {A+1:A} + zext16(B)` |
| `0x9b0` | `sub32` | `{C+1:C} = {A+1:A} - {B+1:B}` |
| `0x9b4` | `sub32x` | `{C+1:C} = {A+1:A} - zext16(B)` |

Pseudo-ops: `mov A, C` = `or A, #0, C`; `movi #imm16, C` = `orx 7,8, #(imm16>>8), #(imm16&0xff), C`.

## Bitfield (`0xa00..0xdff`)

Low byte = `M<<4 | S`, `mask = (1 << (M + 1)) - 1`.

| Op | Mnemonic | Effect |
|---|---|---|
| `0xaMS` | `srx M,S, A, B, C` | `C = (((B<<16) \| A) >> S) & mask` |
| `0xbMS` | `orx M,S, A, B, C` | `C = (B & ~(mask<<S)) \| ((A & mask) << S)` |
| `0xcMS` | `jzx M,S, A, B, pc` | jump if `((((B<<16) \| A) >> S) & mask) == 0` |
| `0xdMS` | `jnzx M,S, A, B, pc` | jump if `!= 0` |

## Conditional jumps (`0x820..0x8bf`)

Encoding `0x8FC`: `F` = ALU op (no writeback), `C` = condition, `c` = target PC.

Condition `C`: `0` `==0`, `1` `!=0`, `2` `<s`, `3` `>=s`, `4` `>s`, `5` `<=s`,
`6` `N` (bit 15 set), `7` `!N`, `8` `>0` diff, `9` `<=0` diff, `a` `<u`,
`b` `>=u`, `c` `>u`, `d` `<=u`, `e/f` never.

| `F` | Op | Mnemonics |
|---|---|---|
| `0x82` | `A >> B` | `jsrz` (0), `jsrnz` (1) |
| `0x83` | `sra(A, B)` | `jsran` (2), `jsrapz` (3) |
| `0x84` | `A & B` | `jnand` (`0x840`: `(A&B)==0`), `jand` (`0x841`: `(A&B)!=0`) |
| `0x85` | `A & ~B` | `js` (0), `jns` (1) |
| `0x86` | `A \| B` | `jorz` (0), `jornz` (1) |
| `0x87` | `A ^ B` | `jxe` (0), `jxne` (1) |
| `0x88` | `A + B` | `jaddz` (0), `jaddnz` (1), `jaddn` (6), `jaddpz` (7) |
| `0x89` | `A - B` | `je`, `jne`, `jls`, `jges`, `jgs`, `jles`, `jdn`, `jdpz`, `jdp`, `jdnz`, `jl`, `jge`, `jg`, `jle` (0..d) |
| `0x8a` | `A32 + B32` | `jadd32z` (0), `jadd32nz` (1), `jadd32n` (6), `jadd32pz` (7) |
| `0x8b` | `A32 - B32` | `je32`..`jle32` (0..d, same order as `0x89`) |

`0x896..0x899` (`jdn`/`jdpz`/`jdp`/`jdnz`) test sign of wrapping 16-bit `(A - B)`.

## External jumps (`0xe00..0xfff`)

- `0xe00 | COND`: `jext COND, pc[, plain]` — jump if `COND` is **0 (clear)**.
- `0xf00 | COND`: `jnext COND, pc[, plain]` — jump if `COND` is **1 (set)**.
- `0xf5f` (`a=0x2000`): `jmp pc` (`jnext 0x5f`).
- Default `a = 0x2000` (EOI, clears latch); `, plain` sets `a = 0` (level test only).

## Control flow & special ops

| Encoding | Mnemonic | Effect |
|---|---|---|
| `0x804, 0x2f00, 0x2f00, pc` | `call pc` | push `PC+1`, jump |
| `0x805, 0x2f00, 0x2f00, 0` | `ret` | pop PC |
| `.raw 0x805, 0x2f02, 0x2f00, 0` | IRQ return | return from PC 0 interrupt |
| `.raw 0x801, A, B, C` | sleep | wait for timer `spr1c0` or `PSM_BRWK_*` wake |
| `.raw 0x902, 0x2f21, 0x3000, 0x20c2` | PHY read | read PHY reg `r33` -> `spr0c1` (poll `spr0c2` bit 15) |
| `.raw 0x902, 0x2f21, 0x3020, 0x20c2` | PHY write | write `spr0c1` to PHY reg `r33` |

## Directives (`tools/psmasm.py`)

`label:`, `; comment`, `.equ NAME, expr`, `.org PC`, `.raw OP, A, B, C`, `.word U64`.
