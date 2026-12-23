# D11 rev 130 Hardware Signals & Jump Conditions

## Polarity and EOI

- `jnext COND, pc` jumps when `COND` is **set (1)**.
- `jext COND, pc` jumps when `COND` is **clear (0)**.
- Default (`a = 0x2000`): **EOI** — test and clear event latch.
- `, plain` (`a = 0`): **level test** — read without clearing latch.
- `0x80 | n` is the paired/inverted view of `n`.

Watch out on `0x06` / `0x84`:
- `0x06` with `plain` = delimiter ready; `0x06` with EOI (after `0x84` plain drops) = PPDU end.
- Always test `0x84` with `plain`, not EOI, or the latch triggers PPDU end too early.

## Hardware conditions (when `jnext` jumps)

### System / timers / IRQ

| Cond | Mode | Active when | Notes |
|---|---|---|---|
| `0x1c` | `plain` | `MACCONTROL.EN_MAC == 1` | `jext 0x1c` = host suspend (PSM + PSMx) |
| `0x1a` | `plain` | Beacon/TBTT gate on | `jext 0x1a` skips beacon |
| `0x95` | EOI | Pre-TBTT timer fired | Starts beacon lead time + DTIM IRQ |
| `0x96` | EOI | System event latch | Cleared in `main` (PSM + PSMx) |
| `0x9c` | EOI | System event latch | Cleared in `main` (PSM + PSMx) |
| `0x9d` | `plain` | System event | Checked in `main` (PSM + PSMx) |
| `0x8c` | EOI | PSMx event latch | Cleared in PSMx `main` |
| `0x90` | EOI | Fatal/stack IRQ | Stock PC 0 vector |
| `0x91` | EOI | Suspend IRQ | Stock PC 0 vector |
| `0x92` | `plain` | **PSM ↔ PSMx mailbox IRQ** | Ack with `spr1d0 = 0xff` |
| `0x93` | EOI | Aux IRQ | Stock PC 0 vector |

### Receive (RXE / MHP / PHY)

| Cond | Mode | Active when | Notes |
|---|---|---|---|
| `0x83` | EOI | **RX start** (preamble) | Preempts TX CCA / beacon contention |
| `0x81` | EOI | **PLCP ready** (14 bytes) | `spr05d..05e`, `spr011..012` valid |
| `0x06` | `plain` | **Delimiter ready** | Slot in `spr004[2:0]`, len in `spr006` |
| `0x06` | EOI | **PPDU end latch** | Check after `0x84` plain drops |
| `0x85` | EOI | **MAC header ready** | Slot in `spr004[6:4]`, `spr040..04c` valid |
| `0x01` | `plain` | **MPDU end ready** | Slot in `spr004[10:8]`; check `spr007` too |
| `0x84` | `plain` | **PPDU on air** | Clear + `!spr011[12]` for 4 µs = silent end |
| `0x02` | EOI/`plain` | **RX bus busy** | `jext 0x02` = DMA transfer ready to commit |
| `0x18` | EOI | **FCS good** | CRC-32 passed |
| `0x07` | `plain`/EOI | RXE error / special state | Checked on cold start |

### Transmit (TXE / IFS / PHY)

| Cond | Mode | Active when | Notes |
|---|---|---|---|
| `0x88` | `plain`/EOI | **TX grant** | Backoff or SIFS done, feed BMC now |
| `0x09` | `plain`/EOI | **TX done** | PPDU finished on air |
| `0x08` | `plain` | TXE response-arm gate | Stock checks before SIFS `TXE_CTL = 0x4001` |
| `0x15` | EOI | HW ACK/BA timeout | From `spr285` (`psm.S` uses TSF instead) |
| `0x0b` | `plain` | **TX error / underflow** | Sticky until `spr349`/`spr34a` + PHY reset |
| `0x8b` | `plain` | **TX underflow** (paired) | Checked with `0x0b` in A-MPDU feed |
| `0x20` | `plain` | AQM/DMA status | Used in `tx_air_fault` suspend/flush waits |

## Branch condition bits `0x40..0x5f`

- `0x40..0x4f` = `spr218` (`PSM_BRC_0`, global).
- `0x50..0x5f` = `spr219` (`PSM_BRC_1`, banked per RX slot via `spr1d8`).

| Cond | Bit | Writer | Meaning |
|---|---|---|---|
| `0x43` | `spr218[3]` | HW/SW | A-MPDU RX active |
| `0x44` | `spr218[4]` | SW | Waiting for TX response (stock) |
| `0x46..0x4a` | `spr218[10:6]` | HW/SW | RX/A-MPDU state (`0x1c0` set at RX start, cleared on exit) |
| `0x4d`, `0x4f` | `spr218[13,15]` | HW/SW | A-MPDU / Mode-2 RX (stock) |
| `0x50` | `spr219[0]` | HW (AMT) | RA did not match AMT (`jext 0x50` = match) |
| `0x51` | `spr219[1]` | HW (AMT) | TA did not match AMT (`jext 0x51` = no station key) |

Latch clear: `spr204..207`, `spr21b`. Polarity: `spr208`. Sleep wake: `spr20c..210`, `spr21d`.

## PC 0 IRQ vector

PC 0 handles both cold reset and IRQs:
1. `spr1e9` bit 15 == 0 → `cold:`; bit 15 == 1 → IRQ.
2. `jnext 0x92, ..., plain` → mailbox IRQ. Always write `spr1d0 = 0xff` or it stays pending.
3. Return with `.raw 0x805, 0x2f02, 0x2f00, 0` (not plain `ret`).
