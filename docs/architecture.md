# Firmware Architecture

Two images replace both vendor blobs:
- `src/psm.S` (2763 insns): RX, TX, A-MPDU, BA, HW CCMP, beacons/MBSS/DTIM, STA PS, NAV/CTS, TX fault recovery.
- `src/psmx.S` (81 insns): cold start, core sync, suspend/resume, host `MACREQ`, `M_LINK_UPD`, mailbox ack.

## Why PSMx is 81 instructions

The vendor PSMx (~55 KiB) is mostly a MU-MIMO / UL-OFDMA and queue scheduler.
`src/psm.S` is SU-only and drives queues `32..36` itself, so PSMx only does:
1. Cold start: `spr1f4` b8, clear 16 KiB SHMX (unless `spr1c6` b5), write version `1.1`, set `spr1f4` b5 (peer sees b13).
2. Suspend/resume: `[0x00c] = 3`, `spr1c2 = 1` (`MI_MACSSPNDD`), wait `0x1c`, clear `spr204..207`/`spr21b`, `[0x00c] = 2`.
3. `D11_PSMX_MACREQ` (`spr1c6` b8, handled in both suspend and run): on `ADD` (type 7) clear `[20,p20]` b15 for each station, set `MACREQ_DONE` (`[0x1c0]` b1), `[0x0f6] = 2`, W1C `spr1c6` b8, raise `spr1c3` b11.
4. `M_LINK_UPD` (`[0x0f6]`): clear `1 -> 0`.
5. Mailbox IRQ (`0x92`): write `spr1d0 = 0xff`, IRQ-return.

Pair `src/psmx.S` with `src/psm.S` only (vendor main PSM expects vendor PSMx).

## Main PSM flow

- **Cold start:** disable GPT0, clear 16 KiB SHM (unless `spr1c6` b5), write version `1.1`, sync `spr1f4` b5/b13, init 16 RX BA slots, run `aqm_setup` (38 queues).
- **Main loop:** check `0x1c` (suspend) → `0x83` (RX) → `0x95` (pre-TBTT) → `BCN_STATE` (beacons) → `spr491` (TX queues `36`, `35..32`).
- **RX (Mode 0):** `0x83` → `0x81` PLCP → `0x06` delimiter loop (up to 64 MPDUs, 4 µs cut on `!0x84 & !spr011[12]`) → `0x85` header + AMT/CCMP (`spr250..25a`) → `0x01` end + FCS (`0x18`) → 8-word status DMA (`spr01d/01e`) + RCF (`spr069/06a`) + STS `ShmDma` (`spr2b0..2b3`, `spr57e`) → SIFS ACK/BA/CTS (`TXE_CTL = 0x4001`) + NAV (`spr126`/`spr120` or clear `spr122/123`).
- **TX:** pick queue (`spr409`/`spr4b1`) → check lifetime & channel → pin/read Rate Mem (`spr23a`/`p16`/`p18`) & Link Mem (`p20`) → AQM + TDC (`spr41c/41d`, `spr500..519`) → EDCA CCA (`spr145` rest kept across RX, `TXE_CTL = 0x481d`) → `0x88` grant → HW CCMP + BMC stream (`spr395..3a1`, `spr2a9..2db`) → `0x09` done → wait ACK/BA (128 µs on 5 GHz / 1600 µs fallback) → `tx_ba_commit` (`spr432..43b`) → 2×8-word TX status (`spr299/29a`, `spr1c3 = 0x2000`). Underflow/PHY error (`0x0b`/`0x8b`/`spr349`) → `tx_air_fault` resets PHY/BMC/AQM/TXE and keeps queue head.
- **Beacons / DTIM / STA PS:** up to 8 MBSS templates patched in Template RAM (`spr370..372`) for DTIM count & AID 0; DTIM 0 raises `MI_DTIM_TBTT` (`spr1c3 = 8`) and opens BCMC queue `36` with More Data until last FID; STA copies `spr1c1` b9 (`HPS`) to PM bit (except PS-Poll).

## SHM / SHMX map

Main SHM (`src/psm.S`):
- `0x0000`, `0x0002`: version (`1`, `1`)
- `0x0040`: `DBGST` (`1` cold, `2` run, `3` susp)
- `0x0120..`: `TX_EDCF_BASE` (4 AC records)
- `0x0308..0x0322`: MBSS MACs, BSS count (`0x30e`), TBTT lead (`0x31a`), `MBSS_BCMC_MAP` (`0x322`)
- `0x0388..0x038c`: local MAC
- `0x0c9c..`: `TX_CONTEXT_BASE` (preloaded TX descriptor)
- `0x3d20..0x3ff8`: diag counters (`TX_AGG_*`, `CCMP_*`, `BCN_*`, `TX_AIR_*`, `NAV_LOADED`, `AQM` count at `0x3f82` = 38)

PSMx SHMX (`src/psmx.S`):
- `0x0000`, `0x0002`: version (`1`, `1`)
- `0x000c`: `DBGST_X` (`1`/`2`/`3`)
- `0x00e6`: `M_MACREQ_ACK`
- `0x00f6`: `M_LINK_UPD`
- `0x01c0..0x01c8`: `M_MACREQ_*` (cmd, type, nparam, params)
- `0x3e00..0x3e0e`: diag counters (`MAIN`, `SUSP`, `RESUME`, `MACREQ`, `LINKUPD`, `MBOX`, `OTHER_IRQ`, magic `0x5058`)
