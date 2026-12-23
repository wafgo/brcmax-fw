# D11 rev 130 Special Purpose Registers (SPRs)

16-bit MAC registers, encoded as `0x2000 | NNN`. Many map to host D11 MMIO at
`0x400 + 2 * NNN`. Several blocks are banked via `spr1d8` (`PSM_REG_MUX`):
`0xff00 | slot` = RX slot 0..7; `0xfe00`/`0x0e00`/`0x0f00` = TX/AQM user 0.

## RXE (`spr001..spr03e`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr001` | `RCV_CTL` | R/W | RX slot ctl: `0x40` PLCP ready, `0x20c0` accept MPDU, b1 payload, b0 status DMA, `0x14` drop/idle, b11 FIFO flush active |
| `spr002` | `RXE_RCV_LEN` | W | Expected slot bytes (`14` PLCP, MPDU len, `0` idle) |
| `spr003` | `RXE_CBR_CTL` | R/W | `0x10 \| slot` done; b15 finish/reset PPDU |
| `spr004` | `RXE_CBR_STAT` | R/W | R: `[2:0]` delim slot, `[6:4]` hdr slot, `[10:8]` end slot. W1C b12/13/14 = ack |
| `spr006` | `RXE_DELIM` | R | `[13:0]` MPDU len, b14 EOF, b15 invalid (banked) |
| `spr007` | `RXE_RXCNT` | R | Bytes received in slot (incl. 14 B PLCP) |
| `spr008` | `RXE_FIFOCTL` | R/W | b0 pulsed 0→1 on resume to enable RX FIFO |
| `spr00b` | `RXE_ERRVAL` | R/W | `[3:0]` FIFO err, b5 abort; write `0xfff0`/`0xffff` to clear |
| `spr011` | `RXE_STATUS1` | R | `[4:0]` format (0 CCK, 1 OFDM, 2 HT, 3 VHT, 4 HE-SU, 0x1c HE-TB), b12 PLCP/RX valid |
| `spr012` | `RXE_STATUS2` | R | b9 = A-MPDU |
| `spr013` | `RXE_STATUS3` | R | b3 = error at MPDU end |
| `spr019` | `RXE_PARAM` | W | Loaded from SHM `[0x14]` after PLCP (`0x40` = Mode-2 A-MPDU in stock) |
| `spr01d` | `RXE_STAT_ADDR` | W | SHM word addr of 8-word RX status header |
| `spr01e` | `RXE_STAT_CTL` | R/W | Write `8` to DMA status; b12 busy; clear b13 at RX start |
| `spr021` | `RXE_HDR_STAT` | R | RX header FIFO status (diag) |
| `spr02b` | `RXE_CTL2` | W | `0x8000` suspend/resume, `0x8100` after PLCP |
| `spr03e` | `RXE_MODE` | R/W | `[1:0]`: `0` Mode 0 (used here), `2` VHT/HE Mode 2 |

## MHP, RCF, AMT, FP (`spr040..spr090`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr040` | `MHP_Status` | R | `[6:1]` parsed MAC header length in bytes |
| `spr041` | `MHP_FC` | R | 802.11 Frame Control (`[7:0]` type/sub, b14 Protected) |
| `spr042` | `MHP_DUR` | R | 802.11 Duration/ID (NAV if b15=0, PS-Poll AID) |
| `spr043` | `MHP_SC` | R | Sequence Control (`[3:0]` frag, `[15:4]` SN) |
| `spr044` | `MHP_QOS` | R | QoS Control (`[3:0]` TID, `[6:5]` Ack Policy) |
| `spr047..spr049` | `MHP_Addr1_L/M/H` | R | RA (48 bit; b0 multicast; `spr047` supports 32-bit pair ops) |
| `spr04a..spr04c` | `MHP_Addr2_L/M/H` | R | TA (48 bit; `spr04a` supports 32-bit pair ops) |
| `spr058` | `MHP_EXT_IV` | R | `[15:8]` CCMP KeyID/ExtIV byte (`0x20` = KeyID 0 + ExtIV) |
| `spr05d` | `MHP_PLCP2` | R | PLCP word 2 (OFDM L-SIG, CCK rate/len-ext, HT len lo) |
| `spr05e` | `MHP_PLCP3` | R | PLCP word 3 (OFDM L-SIG b11, CCK dur µs, HT len hi + b11 agg) |
| `spr062` | `MHP_SEL` | W | Frame body word index (write, dummy read `spr062`, read `spr063`) |
| `spr063` | `MHP_DATA` | R | Frame body word at `spr062` (used for RX Block ACK parse) |
| `spr069` | `RXE_RCF_ADDR` | W | Write `0x10` before 5 words to `spr06a` |
| `spr06a` | `RXE_RCF_WDATA` | W | Push 5 descriptor words to commit RX frame to host FIFO 0 |
| `spr06c` | `RXE_RCF_NP_STATS` | R | `[8:0]` RCF fill (`>= 0x100` full) |
| `spr071` | `AMT_Status` | R | b0 = AMT lookup done |
| `spr074` | `AMT_MATCH1` | R | `[7:0]` A1 index, `[15:8]` A2 (station) index |
| `spr090` | `FP_CTL` | W | Frame pattern ctl, set `0x80` at RX start |

## PHY indirect, timeout, suspend (`spr0c1..spr0e8`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr0c1` | `PHY_REG_DATA` | R/W | Indirect PHY data for `.raw 0x902` (addr in `r33`) |
| `spr0c2` | `PHY_REG_CTL` | R/W | Indirect PHY busy (poll b15 == 0) |
| `spr0cc` | `RXE_PHYSTS_TIMEOUT` | W | `0` suspend/resume, `0x200` on `rxlen` |
| `spr0e8` | `MAC_SUSP_CTL` | W | `2` on suspend, `0` on resume |

## NAV, IFS, CCA, backoff (`spr120..spr181`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr120` | `NAV_CTL` | R/W | `[13:11] = 2` loads `spr126` into NAV; b13 = RTS NAV |
| `spr121` | `NAV_STAT` | R | b0 = NAV busy (blocks CTS) |
| `spr122`, `spr123` | `NAV_CTR_L/H` | W | Write `0` to both to clear NAV (CF-End / 0-dur ctrl) |
| `spr126` | `NAV_LOAD` | W | Duration µs to load via `spr120` |
| `spr144` | `IFS_CTL` | R/W | b4 set on TX feed |
| `spr145` | `IFS_BOFF_CTR` | R/W | Hardware backoff slot counter (saved on RX interrupt) |
| `spr148` | `IFS_STAT` | R | b8 = TX/medium busy (polled 0 in `tx_air_fault`) |
| `spr181` | `CCA_NAV_STAT` | R | `[3:0] != 0` = medium busy (blocks CTS) |

## TSF, PRNG, timers, host IRQs, mailbox, core (`spr199..spr1f4`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr199` | `TSF_TMR_TSF_L` | R | 1 µs TSF low word (32-bit pair `spr199`/`spr19a`) |
| `spr19d` | `TSF_BCN` | W | Loaded from `[0x1c]` in `bcn_prepare` |
| `spr1a3` | `TSF_RANDOM` | R | 16-bit HW PRNG for backoff |
| `spr1b0..spr1b2` | `TSF_GPT_0_*` | R/W | GPT0 stat (`0x4000` off, clear b15 on suspend) + ctr L/H |
| `spr1c0` | `PSM_SLEEP_TMR` | W | Sleep timer for `.raw 0x801, 0x400, 0, 0` |
| `spr1c1` | `PSM_MAC_CTLH` | R | Upper `MACCONTROL`: b2 AP, b8 promisc, b9 HPS (STA PM bit) |
| `spr1c2` | `MAC_INTSTAT_L` | W | Host IRQ lo: b0 `MI_MACSSPNDD`, b2 `MI_TBTT`, b3 `MI_BCNTPL` |
| `spr1c3` | `MAC_INTSTAT_H` | W | Host IRQ hi: b3 `MI_DTIM_TBTT`, b11 `MI_PSMX_MACREQ`, b13 `MI_TFS` |
| `spr1c6` | `PSM_MACCOMMAND` | R/W | b5 warm init (keep SHM); b8 on PSMx = `D11_PSMX_MACREQ` (W1C) |
| `spr1c7` | `PSM_MUL_LO` | R | Low 16 bits of last `mul` |
| `spr1cd` | `MBOX_IDX` | W | Mailbox word index (write, dummy read, read `spr1ce`) |
| `spr1ce` | `MBOX_DATA` | R/W | Mailbox data port |
| `spr1cf` | `MBOX_BUSY` | R | *(Related)* Outgoing mailbox busy (unused) |
| `spr1d0` | `MBOX_ACK` | W | Write `0xff` to ack cond `0x92` IRQ |
| `spr1d8` | `PSM_REG_MUX` | R/W | Register bank mux (`0xff00\|slot` RX, `0xfe00`/`0x0e00`/`0x0f00` TX) |
| `spr1e0` | `PSM_CTL_0` | R/W | b1 on cold start, `0x8002` after init |
| `spr1e1` | `PSM_MACCTL` | W | Pulse b8 on resume |
| `spr1e2`, `spr1e3` | `PSM_DBG_0/1` | W | Zeroed on cold start |
| `spr1e9` | `SubrStkStatus` | R | At PC 0: b15 = 0 cold reset, 1 = IRQ |
| `spr1f4` | `PSMCoreCtlStat` | R/W | b8 active, b5 init done (peer sees it in b13) |

## Branch conds, pointers, Rate/Link mem (`spr204..spr241`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr204..spr207`, `spr21b` | `PSM_BRCL_0..4` | W | Clear branch latches (`0xffff`/`0xe7ab`/`0xffe9` then `0`) |
| `spr208` | `PSM_BRPO` | W | *(Related)* Branch polarity |
| `spr20c..spr210` | `PSM_BRWK_0..4` | W | *(Related)* Sleep wake masks |
| `spr218`, `spr219` | `PSM_BRC_0/1` | R/W | Backing regs for conds `0x40..0x4f` (global) / `0x50..0x5f` (per slot) |
| `spr220..spr22f` | `p0..p15` | R/W | Indirect SHM/SHMX word pointers |
| `spr230` | `p16` (`PSM_BASE_16`) | W | Rate Memory body pointer (`entry_word + 2`) |
| `spr232` | `p18` (`PSM_BASE_18`) | W | Rate Memory header pointer (dummy read after write) |
| `spr234` | `p20` (`PSM_BASE_20`) | W | Link Memory pointer (`link_idx << 8`, 256 words/station) |
| `spr235` | `p21` (`PSM_BASE_21`) | W | Link Memory secondary pointer (`p20 + off`) |
| `spr238` | `PSM_AQM_CFG` | W | Set `0x6813` after `aqm_setup` |
| `spr23a` | `PSM_RATEMEM_CTL` | R/W | `[7:0]` rate idx; b15 pin, b14 release |
| `spr241` | `PSM_MISC_0` | W | Zeroed on cold start |

## HW Crypto / CCMP (`spr250..spr25a`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr250` | `WEP_CTL` | R/W | RX plain `0x150`, RX CCMP `0x45`→`[8:4]=0x15`; TX plain `0x10`, TX CCMP `5`→`[8:4]=0x11`; R `[15:14]` dec error |
| `spr252` | `WEP_HDRLOC` | R/W | MAC header byte length |
| `spr253` | `WEP_PSDULEN` | R/W | RX: MPDU len. TX: `0`, set `spr252`, then `0x8000 \| len` (reads back before TX) |
| `spr254` | `WEP_KEY_TRIG` | R/W | Write `[13:12]=1`, dummy read; HW clears to `0` when key loaded |
| `spr258`, `spr25a` | `WEP_HWKEY_ADDR/2` | R/W | Key slot `idx << 2` and `spr258 + 2` |

## TXE, TX status, substitution, ShmDma (`spr280..spr2db`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr280` | `TXE_CTL` | R/W | `0x4001` SIFS reply, `0x481d` contended TX, `0x4993` 1st beacon; b0 = armed |
| `spr281` | `TXE_ABORT` | R/W | `[9:8]=3` cancels armed TX |
| `spr283` | `TXE_AUX` | R/W | `0x1c00` start, `0x1800` DMA, `0x62` template; pulse `0x201` 8 µs to reset TXE |
| `spr284` | `TXE_PRE_LEN` | W | `24` beacon, `0x24` data, `0` SIFS reply |
| `spr285` | `TXE_TIME_OUT` | W | *(Related)* HW ACK timeout for cond `0x15` |
| `spr286` | `TXE_WM_0` | R/W | Header word-sub mask (32-bit pair): `1` FC, `3` FC+Dur, b11 Seq (`spr2db`), `0x1f` ACK/CTS |
| `spr288` | `TXE_TX_START` | W | `0` prepare, `1` feed commit |
| `spr28a` | `TXE_AGG_CTL` | W | `0` plain, `3` VHT/HE single delim, `3→1` A-MPDU |
| `spr293` | `TXE_MEND_CNT` | R | MPDUs finished on air in current PPDU |
| `spr295` | `TXE_FIFO_CLR` | W | Write `0x8000` at TX start |
| `spr299` | `TXS_IDX` | W | TX status halfword idx (b7 auto-dec; `0x87` → 8 writes to `spr29a` commits at idx 0) |
| `spr29a` | `TXS_DATA` | W | TX status data port (2 packages × 8 words, then `spr1c3 = 0x2000`) |
| `spr2a9`, `spr2aa` | `TXE_BV_REG0` / `BM_REG0` | W | FC sub value (`0xd4` ACK, `0xc4` CTS, Retry/PM/MoreData) and bitmask |
| `spr2ab` | `TXE_BV_REG1` | W | Duration/ID sub value |
| `spr2b0` | `SHMDMA_CTL` | R/W | b0 busy; write `0x1b` to DMA PHY status to STS ring, `0` on suspend |
| `spr2b2`, `spr2b3` | `SHMDMA_SRC/LEN` | W | SHM word src (`PHY_STATUS_WORD`) and word len (`80`) |
| `spr2bb` | `TXE_BITSUB_IDX` | R/W | BitSub ring index (`0 .. spr3a6-1`) |
| `spr2cb` | `TXE_SUB_MASK_RA` | W | **Must write `0xffff` before single OFDM ACK**, else undecodable on air |
| `spr2d2..spr2d4` | `TXE_RA_L/M/H` | W | Substituted RA (48 bit) for ACK/CTS |
| `spr2db` | `TXE_SEQ_SUB` | W | Substituted Sequence Control (`seq << 4`, enabled by `spr286` b11) |

## PHYCTL, PLCP, MEND, Template RAM, BMC (`spr30f..spr3e4`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr30f` | `TXE_FLUSH_CTL` | W | Write `0x8000` in `tx_air_fault` |
| `spr320` | `TXE_PHYCTL_CFG` | W | Always `0x14` |
| `spr321` | `TXE_PHYCTL_0` | R/W | `[2:0]` format (0..4), b6 valid (`0x40`), b7 short CCK pre |
| `spr322`, `spr323` | `TXE_PHYCTL_1/2` | W | BW/chain config and antenna mask (`1`/`3` or `[5..6,p16]`) |
| `spr324`, `spr32a` | `TXE_PHYCTL_3/9` | W | Zeroed 32-bit pairs (`324/325`, `32a/32b`) |
| `spr327`, `spr328` | `TXE_PHYCTL_6/7` | R/W | TX power index words (`[0x190]` or `0x0a0a`) |
| `spr329` | `TXE_PHYCTL_8` | W | Set to `1` |
| `spr32c`, `spr32d` | `PLCP_LSIG0/1` | W | L-SIG / legacy length (or TDC `spr519`) |
| `spr32e..spr331` | `PLCP_SIG0..3` | R/W | CCK/OFDM rate or HT/VHT/HE SIG words (from TDC `spr506`/`spr508`) |
| `spr348` | `TXE_MEND_STATUS` | R/W | b0 = MEND occurred; write self / `0xffff` to clear |
| `spr349`, `spr34a` | `TXE_UNFLOW` / `ERR` | R/W | TX underflow and PHY error status (W1C `0xffff`) |
| `spr34b` | `TXE_BUSY_STAT` | R | Nonzero while TXE busy |
| `spr370`, `spr371` | `TPL_DATA_L/H` | R/W | Template RAM 32-bit data port (beacons, BA bitmap) |
| `spr372` | `TPL_ADDR_CTL` | R/W | Template RAM byte addr + strobe (b1 read busy) |
| `spr374..spr378` | `TX_FIFO_STOP_0..4` | W | Stop/flush TX FIFOs (`0xffff` in `tx_air_fault`) |
| `spr379..spr37d` | `TX_FIFO_UNSTOP_0..4` | W | Resume TX FIFOs (`0xffff` after `tx_air_fault`) |
| `spr395` | `BMC_BITSUB_FREE` | R | Nonzero = BitSub ready |
| `spr397`, `spr398` | `BMC_STAT0/1` | R | `[5:4]` BMC busy/flow status (`0x30`) |
| `spr399` | `BMC_BITSUB_KICK` | W | `1` per MPDU, `0xffff` drain |
| `spr39b` | `BMC_CMD` | W | `0x8060` AQM DMA MPDU, `0x8070` template/SHM frame |
| `spr39c..spr3a1` | `BMC_PSMCMD0..5` | W | `39c` flags/hdrlen/bitsub, `39d` `0x600` or `0x400\|q`, `39e` bank/buf, `39f` len, `3a0` off, `3a1` tpl len |
| `spr3a6` | `BMC_BITSUB_DEPTH` | R | BitSub ring wrap limit for `spr2bb` |
| `spr3ac`, `spr3ad` | `BMC_SCHED_BUSY/STOP` | R/W | Stop (`0xffff`) & wait `0` during `tx_air_fault` |
| `spr3b0`, `spr3b1` | `BMC_MODE` / `USER_EN` | W | `0x88` (SU) and `1` (user 0) |
| `spr3bc` | `BMC_FIFO_PROG_2` | R | Queues 32..47 in-progress bitmap (polled 0 in `tx_air_fault`) |
| `spr3c9..spr3cd` | `BMC_DMA_BUSY_0..4` | R | TX DMA busy bitmaps (polled 0 in `tx_air_fault`) |
| `spr3e4` | `BMC_TDC_CTL` | R/W | Clear b11 before TDC |

## AQM (`spr400..spr4b2`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr400` | `AQM_QCFG_CTL` | R/W | `(q<<1)\|1` allocates queue in `aqm_setup`, poll b0 == 0 |
| `spr401..spr404` | `AQM_BUF/PKT_BASE/SIZE` | R/W | Pool bases & sizes (`33/17` large queues, `9/5` others) |
| `spr405` | `AQM_INIT_TRIG` | R/W | Write `1` to init AQM per PPDU, poll `0` |
| `spr409` | `AQM_QMAP` | R/W | Active TX queue (`32..36`) |
| `spr40c`, `spr40f`, `spr410` | `AQM_MAX_MPDU/WIN/CTL` | R/W | Max MPDUs-1, per-TID window, clear b8 on `spr410` |
| `spr415`, `spr416` | `AQM_HDR_OVERHEAD/2` | R/W | `(hdrlen<<8) \| (8 plain / 16 CCMP)` |
| `spr41c`, `spr41d` | `AQM_AGG_MODE/TRIG` | R/W | `0x41` with TDC, `1` legacy; write `1` to `spr41d`, poll `0` |
| `spr422`, `spr423` | `AQM_AGG_NUM/SPAN` | R | Packed MPDU count and SN span `[7:0]` |
| `spr424` | `AQM_MPDU_IDX` | R/W | Current MPDU idx; b15 ready, b14 last in PPDU; `+1` per BMC feed |
| `spr427`, `spr428`, `spr42b` | `AQM_MPDU_LEN/OFF/BUF` | R | Staged MPDU byte len, offset, buffer handle `[7:0]` |
| `spr432..spr435` | `AQM_BA_MAP0..3` | W | 64-bit BA bitmap input |
| `spr436..spr439` | `AQM_BA_SSN/HEAD/SPAN/CFG` | W | BA SSN, head SN, `(tid<<12)\|span`, `1` |
| `spr43a`, `spr43b` | `AQM_BA_LOAD/UPD` | R/W | Write `1`, poll `0` to load and apply BA bitmap |
| `spr43c..spr43f`, `spr440` | `AQM_BA_OUT0..3` / `ACKED` | R | Resulting 64-bit ACK map and acked count `[8:0]` |
| `spr441..spr444` | `AQM_CONS_CMD/MODE/TRIG/STAT` | R/W | Pop/retire: cmd `2` (BA pop) or `4` (DMA unstage), mode `1`/`0x11`, trig `1` |
| `spr44c`, `spr44d` | `AQM_DMA_PREP/GO` | W | `1` to prep aggregate DMA, `1` on grant to start DMA |
| `spr452` | `AQM_Q_NONEMPTY_2` | R | b4 = queue 36 (BCMC) non-empty |
| `spr46a`, `spr46c` | `AQM_MQ_BUSY` / `TXQ_STAT` | R | MQ busy; TXQ b2 head ready, b1 unstage ready |
| `spr470..spr472` | `AQM_SUSP_CFG/TRIG` / `FLUSH` | R/W | Queue suspend/flush during `tx_air_fault` |
| `spr488`, `spr48c..spr48e` | `AQM_PREF_*` | R/W | Prefetch config per queue (`q<<8`, addr, `0x50`/`0xd0`, enable `0x8000`) |
| `spr491` | `AQM_READY_MAP_2` | R | Ready TX queues 32..47 (`[3:0]` BK..VO, b4 BCMC) |
| `spr4a0`, `spr4a6` | `AQM_PRELOAD_STAT` / `FORCE` | R/W | b0 preloaded; `spr409\|0x100` re-stage retry, b15 reset |
| `spr4b1`, `spr4b2` | `AQMF_RPTR` / `HEAD_LEN` | R/W | Write `0`, wait b15 set; `spr4b2` = head frame len |

## TDC & STS ring (`spr500..spr57e`)

| SPR | Name | R/W | Role |
|---|---|---|---|
| `spr500..spr502` | `TDC_CTL/CFG/GO` | R/W | `0x8000\|fmt` (`\|0x80` HT single), cfg `0x18`, go `1`; poll `spr500` b15 == 0 |
| `spr504`, `spr505`, `spr537` | `TDC_ERR/INIT/RESET` | R/W | `[13:6]` error; write `1` to `537`/`505` to reset |
| `spr506`, `spr508` | `TDC_SIG_A/B` | R/W | 32-bit SIG pairs: load from rate entry `[1/3,p16]`, read back after TDC |
| `spr511`, `spr513..spr515` | `TDC_PE/MIN/MAXTIME/DEN` | R/W | HE PE thresh (32-bit), density, max airtime µs, A-MPDU spacing |
| `spr518`, `spr519` | `TDC_AIRTIME` / `LSIG_LEN` | R | Computed PPDU airtime µs and 12-bit L-SIG length |
| `spr57c`, `spr57e` | `STS_RING_AVAIL` / `COMMIT` | R/W | Nonzero = STS space free; write `[PHY_STATUS_BUF]\|0x8000` to commit |
