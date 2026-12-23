; SPDX-License-Identifier: GPL-2.0-only
; Receive MPDUs and send single MPDUs on d11 rev 130.
; SHM counters and host contract are documented in docs/architecture.md.

.equ DBGST, 0x40
.equ M_SKL_BASE, 0x30
.equ CCMP_BMC, 0xbea
.equ CCMP_AG_RECHECK, 0x3db4
.equ CCMP_LEN_WORD, 0x1ed0
.equ TX_EPOCH_ABI, 0x3cba
.equ CCMP_AG_PPDU, 0x3dc0
.equ CCMP_AG_MULTI, 0x3dc2
.equ CCMP_AG_MPDU, 0x3dc4
.equ CCMP_AG_STAGE, 0x3dc6
.equ CCMP_AG_BUSY, 0x3dc8
.equ CCMP_TX_SENT, 0x3dca
.equ CCMP_TX_STOP, 0x3dcc
.equ CCMP_TX_ERROR, 0x3dce
.equ CCMP_RX_STARTED, 0x3db6
.equ CCMP_RX_OK, 0x3db8
.equ CCMP_RX_ERR, 0x3dba
.equ CCMP_RX_BAD_FCS, 0x3dbc
.equ CCMP_RX_BAD_ENGINE, 0x3dbe
.equ RX_STATUS_WORD, 0x0712
.equ RX_DEADLINE_US, 6200
.equ RX_MAX_MPDU, 1992
.equ RX_PLCP_LEN, 14
.equ PHY_STATUS_BUF, 0x1090
.equ PHY_STATUS_WORD, 0x0848
.equ DTIM_COUNT, 0x3fc0
.equ TX_BLOCKED, 0x3fc2
.equ TX_COMPLETED, 0x3fc4
.equ TX_ACK_STATE, 0x3fd0
.equ TX_ACK_SINCE, 0x3fd2
.equ TX_ACKED, 0x3fd4
.equ TX_NOACK, 0x3fd6
.equ TX_ACK_WAITING, 1
.equ TX_ACK_RECEIVED, 2
.equ TX_ACK_DEADLINE_US, 1600
.equ PS_POLL_TX, 0x3f68
.equ PS_POLL_ACKED, 0x3f6a
.equ PS_POLL_RX, 0x3f6c
.equ PS_POLL_AID, 0x3f6e
.equ TX_SELECTED, 0x3fd8
.equ RX_ACK_START, 0x3fda
.equ RTS_LOCAL, 0x3e60
.equ CTS_SENT, 0x3e62
.equ CTS_DURATION, 0x3e64
.equ CTS_BUSY, 0x3e66
.equ CTS_TIMEOUT, 0x3e68
.equ RX_ACK_SENT, 0x3fdc
.equ RX_ACK_TIMEOUT, 0x3fde
.equ TX_ATTEMPTS, 0x3fe0
.equ TX_RETRY_FID, 0x3fe2
.equ TX_RETRY_COUNT, 0x3fe4
.equ TX_SEQ_NEXT, 0x3fee
.equ TX_SEQ_CURRENT, 0x3ff0
.equ DTIM_BCMC_OPEN, 0x3fe6	; BSSes with a completed AID 0 beacon
.equ DTIM_BCMC_BSS, 0x3fe8
.equ DTIM_BCMC_TSF, 0x3fea
.equ DTIM_BCMC_SENT, 0x3fec
.equ DTIM_BCMC_LATE, 0x3ff2
.equ MBSS_BCMC_MAP, 0x322
.equ MBSS_BCMC_FID_WORD, 0x1a4
.equ TX_RLM_LEGACY, 0x3ff4
.equ TX_RLM_NONBASIC, 0x3ff6
.equ TX_RLM_HT, 0x3ff8
.equ TX_VHT, 0x3f70
.equ TX_HE, 0x3f72
.equ TX_TDC_ERR, 0x3f74
.equ TX_EDCF_BASE, 0x120
.equ EDCA_PENDING, 0x3ec0
.equ EDCA_WINS_WORD, 0x1f61
.equ EDCA_TIES_WORD, 0x1f65
.equ TX_CONTEXT_BASE, 0xc9c
.equ TX_BADCH, 0x3ed8
.equ TX_BADCH_STAGE, 0x3eda
.equ TX_BADCH_PL, 0x3edc
.equ TX_BADCH_MQ, 0x3ede
.equ TX_BADCH_TXQ, 0x3ee0
.equ TX_BADCH_FID, 0x3ee2
.equ TX_BADCH_DESC, 0x3ee4
.equ TX_BADCH_PHY, 0x3ee6
.equ TX_RX_EARLY, 0x3ee8
.equ TX_RX_PLCP, 0x3eea
.equ TX_RX_CCA, 0x3eec
.equ TX_CCA_RACE, 0x3eee
.equ TX_CCA_EXPIRED, 0x3ef0
.equ M_RF_FLAGS, 0x78
.equ M_RF_LIFETIME, 0x7c
.equ M_RF_DEADLINE, 0x141e
.equ RF_WAITING, 0x3e80
.equ TX_EXPTIME, 0x3e82
.equ RF_STARTED, 0x3e84
.equ RF_FID, 0x3e86
.equ RF_ATTEMPTS, 0x3e88
.equ RF_STAGE, 0x3e8a
.equ RF_LIMIT, 0x3e8c
.equ RF_LATE, 0x3e8e
.equ RF_PENDING, 0x3e90
.equ BCN_STATE, 0x3e94	; 1 = lead time runs, 2 = templates left, 3 = TBTT start used
.equ BCN_T0, 0x3e96
.equ BCN_COUNT, 0x3e98
.equ BCN_LEFT, 0x3e9a
.equ BCN_NEXT, 0x3e9c
.equ BCN_MAP, 0x3e9e
.equ BCN_DTIM, 0x3ea0
.equ BCN_PREEMPT, 0x3ea2
.equ TX_AIR_FAULT, 0x3ea4	; transmit path resets
.equ TX_AIR_STEP, 0x3ea6	; last step reached, 9 = done
.equ TX_AIR_UNFLOW, 0x3ea8
.equ TX_AIR_ERR, 0x3eaa
.equ TX_AIR_US, 0x3eac
.equ TX_AIR_ACTIVE, 0x3eae
.equ TX_AIR_RESYNC, 0x3eb0	; the cipher tail length is unknown
.equ RX_HDR_CUT, 0x3eb4	; rxhdrwait cut short when reception ended
.equ NAV_LOADED, 0x3eb8	; foreign frames that updated hardware NAV
.equ RX_CUT, 0x3eb2	; PPDUs ended via !0x84 & !spr011[12]
.equ BO_DRAWN, 0x3e92	; retry backoff is in the EDCF record

; SU aggregate bring-up. r20 = ncons, r21 = BA bitmap, r22 = count
; of acknowledged MPDUs, r23 = aggregate, r24 = number submitted.
.equ TX_AGG_LIMIT, 64
.equ TX_AGG_TRIED, 0x3d20
.equ TX_AGG_MULTI, 0x3d22
.equ TX_AGG_BA, 0x3d24
.equ TX_AGG_DONE, 0x3d26
.equ TX_AGG_OK, 0x3d28
.equ TX_AGG_MISS, 0x3d2a
.equ TX_AGG_STAGE, 0x3d2c
.equ TX_AGG_FAIL, 0x3d2e
.equ AG_LEFT, 0x3d30		; the head MPDU waits for another try
.equ AG_NEXT_SC, 0x3d34
.equ AG_LINK, 0x3d36
.equ AG_RETRY, 0x3d38
.equ AG_RECOVER, 0x3d3a
.equ AG_DROP, 0x3d3c
.equ AG_PARTIAL, 0x3d3e
.equ AG_POP, 0x3d40
.equ AG_ACTUAL, 0x3d42
.equ AG_BA_IN, 0x3d44
.equ AG_TX, 0x3d46
.equ AG_PEAK, 0x3d48
.equ AG_SAVE, 0x3d4a
.equ AG_BA_SSN, 0x3d4c
.equ AG_RATE_0, 0x3d4e
.equ AG_RATE_1, 0x3d50
.equ AG_RATE_2, 0x3d52
.equ AG_RATE_3, 0x3d54
.equ AG_RATE, 0x3d56
.equ AG_FALLBACK, 0x3d58
.equ AG_SPAN, 0x3d5a	; BA window length minus one
.equ AG_FLUSH, 0x3d64	; release the whole window
.equ AG_LIVE, 0x3d60	; the AQM may hold ACKs behind the head
.equ TX_FAILS, 0x3d62	; tries of the head without any answer
; Words 1eb2..1ebf hold up to 14 nested retries, rate:8 | length:8.
.equ AG_RATE_WORD, 0x1ea7

; Host publishes 16 BA sessions. Each includes eight groups of 16 SNs.
.equ BA_STATE_WORD, 0x1e60
.equ BA_MISS, 0x3cae
.equ BA_CACHE_WORD, 0x1d50
.equ BA_DATA, 0x3ca0
.equ BA_BAR, 0x3ca2
.equ BA_SENT, 0x3ca4
.equ BA_TIMEOUT, 0x3ca6
.equ BA_SINGLE, 0x3ca8
.equ BA_CTRL, 0x3caa
.equ BA_SSN, 0x3cac
.equ BA_MAP, 0x3cb0
.equ BA_TEMPLATE, 0x100

	.org 0
vec:	or r33, #0, r33
	jzx 0,15, spr1e9, #0, cold
	jnext 0x92, vec_mailbox, plain
vec_other:
	add [0x3f08], #1, [0x3f08]
vec_return:
	.raw 0x805, 0x2f02, 0x2f00, 0
vec_mailbox:
	; Acknowledge every PSMx mailbox message so the IRQ cannot stay pending.
	; Type 3 notifies the main PSM of per-AC queue work on PSMx.
	mov #3, spr1cd
	or spr1cd, #0, #0
	mov #0xff, spr1d0
	jne spr1ce, #3, vec_other
	add [0x3fc6], #1, [0x3fc6]
	jmp vec_return

cold:	orx 0,8, #1, spr1f4, spr1f4
	movi #0x1f88, p6
	; Leave GPT0 disabled. RX waits use the TSF deadline.
	movi #0x4000, spr1b0
	mov #0, spr1b1
	mov #0, spr1b2
	mov #0, spr241
	mov #0, spr1e3
	mov #0, spr1e2
	jnext 0x07, c1, plain
	orx 0,1, #1, spr1e0, spr1e0
c1:	jnzx 0,5, spr1c6, #0, c3
	movi #0x1fff, p5
c2:	mov #0, [0,p5]
	sub p5, #1, p5
	jges p5, #0, c2
c3:	orx 0,5, #1, spr1f4, spr1f4
	mov #0x400, r60
core_sync:
	jnzx 0,13, spr1f4, #0, core_ready
	sub r60, #1, r60
	jne r60, #0, core_sync
	add [0x3fbe], #1, [0x3fbe]
core_ready:
	mov #0, [AG_LEFT]
	movi #BA_CACHE_WORD, p5
	movi #BA_STATE_WORD, p8
	mov #16, r4
	mov #0, [AG_RATE_0]
	mov #0, [AG_RATE_1]
	mov #0, [AG_RATE_2]
	mov #0, [AG_RATE_3]
	mov #0, [AG_SPAN]
	mov #0, [AG_LIVE]
	mov #0, [AG_FLUSH]
	mov #0, [TX_FAILS]
rx_ba_init:
	mov #0, [9,p5]
	mov #0, [16,p8]
	add p5, #16, p5
	add p8, #1, p8
	sub r4, #1, r4
	jne r4, #0, rx_ba_init
	; Ask the driver to confirm separate AQM epochs for HW CCMP.
	movi #0x4550, [TX_EPOCH_ABI]
	mov #0, [CCMP_AG_BUSY]
	movi #0x4241, [0x3cbc]
	mov #0x100, [0x3cbe]
	call aqm_setup
	movi #0x1f88, p6
	movi #0x1c, r34
	call log
	mov #1, [DBGST]
	movi #0x8002, spr1e0
	mov #1, [0x0]
	mov #1, [0x2]

; suspend request (EN_MAC clear) or first pass after cold start
susp:	movi #0x2c, r34
	call log
	mov #2, spr0e8
	orx 0,15, #0, spr1b0, spr1b0
	jext 0x07, s1, plain
	je [DBGST], #1, resume
s1:	movi #0x3c, r34
	call log
	mov #3, [DBGST]
	mov #1, spr1c2
	mov #0, spr0cc
	movi #0x8000, spr02b
	add [0x3f02], #1, [0x3f02]
s2:	jext^ 0x1c, s2, plain

resume:	add [0x3f04], #1, [0x3f04]
	movi #0x4d, r34
	call log
	mov [DBGST], r34
	call log
	mov #2, [DBGST]
	mov #0, spr0e8
	mov #0, spr0cc
	movi #0x8000, spr02b
	orx 0,8, #1, spr1e1, spr1e1
	mov #8, spr1c0
	.raw 0x801, 0x400, 0, 0
	mov #0, spr1e1
	call rxflush
	orx 0,15, #1, spr003, spr003
	orx 0,0, #0, spr008, spr008
	mov #1, spr1c0
	.raw 0x801, 0x400, 0, 0
	orx 0,0, #1, spr008, spr008
	call rxreinit
	call rxidle
	mov #0, spr1c0
	movi #0x5c, r34
	call log

main:	add [0x3f00], #1, [0x3f00]
	; Do not acknowledge suspend or accept RX/ACK TX while the BMC
	; still owns a partial protected PPDU after an error.
	jne [CCMP_AG_BUSY], #0, tx_ag_quarantine
	jext^ 0x96, m1
m1:	jnext^ 0x9c, m2
m2:	jnext^ 0x9d, m3, plain
m3:	jext^ 0x1c, sentry, plain
	jnext 0x83, rx
	jne [TX_ACK_STATE], #0, tx_legacy_rx_wait
	; A partial BA leaves the FIFO, remaining bitmap and attempt
	; count in SHM. Service TBTT before reloading that head.
	je [TX_ATTEMPTS], #0, tx_beacon
	je [AG_LEFT], #0, tx_legacy_selected
tx_beacon:
	jnext 0x95, beacon_tick
	jne [BCN_STATE], #0, beacon_due
tx_beacon_idle:
	jne [TX_ATTEMPTS], #0, tx_legacy_selected
	jnand spr491, #31, main
	jne [TX_BLOCKED], #0, main
	jzx 0,2, spr1c1, #0, tx_legacy_sta
	je [0x30e], #0, main
	jg [0x30e], #8, main
	jl [0x3f90], #3, main
	jmp tx_legacy
tx_legacy_sta:
	mov [0x388], r46
	or [0x38a], r46, r46
	or [0x38c], r46, r46
	je r46, #0, main
	jmp tx_legacy

sentry:
	; Finish a submitted frame before acknowledging MAC suspension.
	jne [TX_ACK_STATE], #0, tx_legacy_rx_wait
sentry_idle:
	mov #0, [TX_AIR_RESYNC]
	mov #0, [TX_AIR_ACTIVE]
	mov #0, [BCN_STATE]
	mov #0, [RF_WAITING]
	mov #0, [RF_PENDING]
	mov #0, [DTIM_BCMC_OPEN]
	orx 0,8, #0, spr1f4, spr1f4
	mov spr1f4, r33
	orx 0,8, #1, spr1f4, spr1f4
	movi #0x6c, r34
	call log
	mov #0xa, [DBGST]
	jmp susp

; Keep the receiver's native PLCP and FCS.
; Discard any stale end event from an earlier PPDU.
rx:	jext 0x84, rx_new_ppdu
rx_new_ppdu:
	add [0x3f06], #1, [0x3f06]
	jnzx 0,11, spr001, #0, main
	mov spr011, r40
	mov r40, [0x3f0a]
	and r40, #0x1f, r41
	jg r41, #4, rxdrop
	jzx 0,12, r40, #0, rxdrop
	add32 spr199, #0, r42
	movi #RX_DEADLINE_US, r51
	mov #0, r52
	mov #0, r53
	mov #0, r0
	mov #0, r1
	add [0x3f48], #1, [0x3f48]
	movi #0xff00, spr1d8
	mov #0x80, spr090
	orx 1,0, #0, spr03e, spr03e
	mov #RX_PLCP_LEN, spr002
	mov #0x40, spr001
	orx 0,13, #0, spr01e, spr01e

rxplcp:
	jnext 0x81, rxstart
	jext 0x1c, rxabort, plain
	sub spr199, r42, r46
	jl r46, r51, rxplcp
	jmp rxdrop
rxstart:
	jand spr012, #0x200, rxagg_start
	jg r41, #2, rxdrop
	je r41, #0, rxcck
	je r41, #2, rxht
	; OFDM: 12-bit length in L-SIG.
	srx 10,5, spr05d, #0, r45
	orx 0,11, spr05e, r45, r45
	jmp rxlen
rxcck:
	; Convert the PLCP duration from microseconds to octets at the PHY rate.
	; Cap duration so the 11 Mbit/s conversion cannot wrap.
	mov spr05e, r45
	movi #16000, r46
	jg r45, r46, rxdrop
	add r45, #256, r51
	srx 7,0, spr05d, #0, r46
	je r46, #10, rxcck1
	je r46, #20, rxcck2
	je r46, #55, rxcck55
	jne r46, #110, rxdrop
	movi #0x6000, r46
	mul r45, r46, r46
	add r45, r46, r45
	jzx 0,15, spr05d, #0, rxlen
	sub r45, #1, r45
	jmp rxlen
rxcck55:
	movi #0xb000, r46
	mul r45, r46, r45
	jmp rxlen
rxcck2:
	sr r45, #2, r45
	jmp rxlen
rxcck1:
	sr r45, #3, r45
	jmp rxlen
rxht:
	; Non-aggregated HT has a 16-bit PSDU length across HT-SIG bytes 1 and 2.
	jnzx 0,11, spr05e, #0, rxagg_start
	srx 7,8, spr05d, #0, r45
	orx 7,8, spr05e, r45, r45
	jmp rxlen
rxagg_start:
	mov #1, r52
	mov spr199, r36
	orx 0,14, #1, spr004, spr004
	orx 2,6, #7, spr218, spr218
rxagg_wait:
	jnext 0x83, rx
	jnext^ 0x06, rxdelimiter, plain
	; The latch of event 4 is already set during reception. Only its
	; level tells the PPDU end: a delimiter can be late after a bad FCS.
	jnext 0x84, rxagg_run, plain
	je r53, #0, rxagg_novalid
	jnext 0x06, rxidle_next
rxagg_novalid:
	jnzx 0,12, spr011, #0, rxagg_run
	sub spr199, r36, r46
	jl r46, #4, rxagg_busy
	add [RX_CUT], #1, [RX_CUT]
	jmp rxidle_next
rxagg_run:
	mov spr199, r36
rxagg_busy:
	jext 0x1c, rxabort, plain
	sub spr199, r42, r46
	jl r46, r51, rxagg_wait
	jmp rxdrop
rxdelimiter:
	add [0x3f54], #1, [0x3f54]
	and spr004, #7, r50
	orx 2,0, r50, spr1d8, spr1d8
	orx 0,12, #1, spr004, spr004
	jzx 0,15, spr006, #0, rxdelimiter_len
	jmp rxdrop
rxdelimiter_len:
	srx 13,0, spr006, #0, r45
	je r45, #0, rxagg_busy
	jne r53, #0, rxlen
	jl r41, #3, rxlen
	srx 0,14, spr006, #0, r1
rxlen:
	mov r45, [0x3f40]
	jl r45, #14, rxdrop
	jg r45, #RX_MAX_MPDU, rxdrop
	orx 0,14, #1, spr004, spr004
	srx 13,0, spr006, #0, spr002
	movi #0x20c0, spr001
	mov r45, spr253
	mov #0, spr250
	mov #0x200, spr0cc
	movi #0x8100, spr02b
	mov [0x14], spr019
	orx 2,6, #7, spr218, spr218
	mov spr199, r36

rxhdrwait:
	jnext^ 0x85, rxhdr
	jnext 0x84, rxhdr_run, plain
	jnzx 0,12, spr011, #0, rxhdr_run
	sub spr199, r36, r46
	jl r46, #4, rxhdr_busy
	add [RX_HDR_CUT], #1, [RX_HDR_CUT]
	jmp rxdrop
rxhdr_run:
	mov spr199, r36
rxhdr_busy:
	jext 0x1c, rxabort, plain
	sub spr199, r42, r46
	jl r46, r51, rxhdrwait
	jmp rxdrop
rxhdr:
	je r52, #0, rxhdr_start
	srx 2,4, spr004, #0, r46
	jne r50, r46, rxdrop
rxhdr_start:
	add [0x3f4c], #1, [0x3f4c]
	orx 0,13, #1, spr004, spr004
	srx 5,1, spr040, #0, spr252
	; The host handles protected management and group frames.
	mov #0, r16
	jzx 0,14, spr041, #0, rx_passthrough
	and spr041, #0xff, r46
	je r46, #8, rx_ccmp_data
	jne r46, #0x88, rx_passthrough
rx_ccmp_data:
	jnzx 0,0, spr047, #0, rx_passthrough
	jne32 spr047, [0x388], rx_passthrough
	je spr049, [0x38c], rx_ccmp_local
	; A secondary BSS shares the primary MAC except for the index.
	jzx 0,2, spr1c1, #0, rx_passthrough
	orx 3,8, #0, spr049, r46
	jne r46, [0x30c], rx_passthrough
	srx 3,8, spr049, #0, r46
	sr r46, #1, r47
	add #0x1b4, r47, p9
	jand r46, #1, rx_ccmp_odd
	jzx 7,0, [0,p9], #0, rx_passthrough
	jmp rx_ccmp_local
rx_ccmp_odd:
	jzx 7,8, [0,p9], #0, rx_passthrough
rx_ccmp_local:
	; AMT match is valid after AMT_STATUS bit 0.
	mov spr199, r46
rx_amt_ready:
	jnzx 0,0, spr071, #0, rx_amt_done
	sub spr199, r46, r47
	jl r47, #16, rx_amt_ready
	jmp rx_passthrough
rx_amt_done:
	jext 0x51, rx_passthrough, plain
	srx 7,8, spr074, #0, r19
	je r19, #0, rx_passthrough
	jge r19, #32, rx_passthrough
	add r19, #4, r19
	call ccmp_slot
	jne r30, #1, rx_passthrough
	add spr252, #20, r46
	jl r45, r46, rx_passthrough
	add spr252, #22, r47
rx_ccmp_iv:
	jge spr007, r47, rx_ccmp_check
	jext 0x1c, rxabort, plain
	sub spr199, r42, r46
	jl r46, r51, rx_ccmp_iv
	jmp rxdrop
rx_ccmp_check:
	; Pairwise CCMP KeyID 0 with ExtIV set.
	srx 7,8, spr058, #0, r46
	jne r46, #0x20, rx_passthrough
	mov #0x45, spr250
	call ccmp_select
	orx 4,4, #0x15, spr250, spr250
	mov #8, r16
	add [CCMP_RX_STARTED], #1, [CCMP_RX_STARTED]
	jmp rx_transfer
rx_passthrough:
	mov #0x150, spr250
rx_transfer:
	or spr001, #2, spr001

rxendwait:
	jnext^ 0x01, rxend, plain
	jmp rxend_pending
rxend:
	add r45, #RX_PLCP_LEN, r46
	jl spr007, r46, rxend_pending
	mov spr007, [0x3f42]
	mov spr00b, [0x3f44]
	srx 2,8, spr004, #0, r46
	je r52, #0, rxselect
	jne r50, r46, rxend_pending
rxselect:
	or r46, #0x10, spr003
	orx 0,14, #1, spr004, spr004
	jand spr013, #8, rxdrop
	jand spr00b, #0x20, rxdrop
rxbus:
	jext 0x02, rxcomplete
	jext 0x1c, rxabort, plain
	sub spr199, r42, r46
	jl r46, r51, rxbus
	jmp rxdrop
rxcomplete:
	; A FIFO error leaves no reliable payload for the status header.
	jand spr00b, #0xf, rxdrop
	orx 0,8, #0, spr1f4, spr1f4
	mov spr1f4, r33
	movi #0xfff0, spr00b
	and spr06c, #0x1ff, r46
	jge r46, #0x100, rxunlock_drop

	; Eight status words fill bytes 20..35 of the 40-byte host header.
	movi #RX_STATUS_WORD, p7
	mov #0, r48
	jnext 0x18, rxstatus
	mov #1, r48
rxstatus:
	; A completed, intact single-user reception ends an RF wait.
	jne r48, #0, rx_check_ack
	mov #0, [RF_WAITING]
rx_check_ack:
	jne [TX_ACK_STATE], #TX_ACK_WAITING, rxstatus_done
	jne r48, #0, rxstatus_done
	call tx_context
	jne32 spr047, [45,p14], rxstatus_done
	jne spr049, [47,p14], rxstatus_done
	and [40,p14], #0xff, r47
	jne r23, #0, tx_bar_reply
	je r47, #0x84, tx_bar_reply
	jne r45, #14, rxstatus_done
	and spr041, #0xff, r47
	jne r47, #0xd4, rxstatus_done
	jmp tx_ack_received
tx_bar_reply:
	; A compressed BA response names the same peer and TID as the BAR.
	jne r45, #32, rxstatus_done
	and spr041, #0xff, r47
	jne r47, #0x94, rxstatus_done
	jne32 spr04a, [42,p14], rxstatus_done
	jne spr04c, [44,p14], rxstatus_done
	mov #8, spr062
	or spr062, #0, #0
	jne r23, #0, tx_ag_reply
	nand spr063, #1, r46
	jne r46, [48,p14], rxstatus_done
	mov #9, spr062
	or spr062, #0, #0
	jand spr063, #15, rxstatus_done
	jmp tx_ack_received
tx_ag_reply:
	; Keep the window for the AQM, which aligns it to the head.
	sr [35,p14], #12, r46
	sl r46, #12, r46
	or r46, #4, r46
	nand spr063, #1, r47
	jne r47, r46, rxstatus_done
	mov #9, spr062
	or spr062, #0, #0
	mov spr063, r46
	jand r46, #15, rxstatus_done
	sr r46, #4, [AG_BA_SSN]
	mov #10, spr062
	or spr062, #0, #0
	mov spr063, r21
	mov #11, spr062
	or spr062, #0, #0
	mov spr063, r26
	mov #12, spr062
	or spr062, #0, #0
	mov spr063, r27
	mov #13, spr062
	or spr062, #0, #0
	mov spr063, r28
	add [TX_AGG_BA], #1, [TX_AGG_BA]
tx_ack_received:
	mov #TX_ACK_RECEIVED, [TX_ACK_STATE]
rxstatus_done:
	; Keep IV and MIC in the frame. The host checks the PN.
	; Report DECERR on any engine error or unexpected mode.
	je r16, #0, rx_status_write
	jne spr250, #0x55, rx_ccmp_err
	jne r48, #0, rx_ccmp_err
	add [CCMP_RX_OK], #1, [CCMP_RX_OK]
	jmp rx_status_write
rx_ccmp_err:
	; Keep DECERR on any failure. Count bad FCS separately from a
	; failed engine check on an otherwise intact frame.
	je r48, #0, rx_ccmp_intact
	add [CCMP_RX_BAD_FCS], #1, [CCMP_RX_BAD_FCS]
	jmp rx_ccmp_reject
rx_ccmp_intact:
	add [CCMP_RX_BAD_ENGINE], #1, [CCMP_RX_BAD_ENGINE]
rx_ccmp_reject:
	add [CCMP_RX_ERR], #1, [CCMP_RX_ERR]
	or r16, #16, r16
rx_status_write:
	or r48, r16, [0,p7]
	sl r41, #8, r46
	or r52, r46, [1,p7]
	mov [0xa0], r47
	mov r47, [2,p7]
	and spr06c, #0x1ff, [3,p7]
	mov #0, [4,p7]
	mov r42, [5,p7]
	mov r43, [6,p7]
	mov [0x3f48], r47
	mov r47, [7,p7]
	jne r53, #0, rxpublish
	call rx_physts
	mov #1, r53
rxpublish:
	; RX header DMA and the frame-control FIFO describe the same MPDU.
	mov spr021, [0x3f46]
	mov p7, spr01d
	mov #8, spr01e
	orx 0,0, #1, spr001, spr001
	mov #0x10, spr069
	mov #0, spr06a
	mov #0, spr06a
	mov r45, spr06a
	mov #0, spr06a
	movi #0x8080, spr06a
	add [0x3f4a], #1, [0x3f4a]
	movi #0x1fac, p10
	add p10, r41, p10
	add [0,p10], #1, [0,p10]
	je r52, #0, rxdmawait
	add [0x3f56], #1, [0x3f56]
rxdmawait:
	jzx 0,12, spr01e, #0, rxrelease
	sub spr199, r42, r46
	jl r46, r51, rxdmawait
	add [0x3f4e], #1, [0x3f4e]
rxrelease:
	call rx_check_reply
	nand spr001, #3, spr001
	je r52, #0, rxidle_next
	jne r1, #0, rxidle_next
	orx 0,8, #1, spr1f4, spr1f4
	mov spr199, r36
	jnext 0x43, rxagg_wait
rxidle_next:
	orx 0,15, #1, spr003, spr003
	nand spr218, #0x1c0, spr218
	orx 0,8, #1, spr1f4, spr1f4
	je r0, #0, main
	call rx_ack_reply
	jmp main

rxend_pending:
	sub spr199, r42, r46
	jext 0x1c, rxabort, plain
	jl r46, r51, rxendwait
	jmp rxdrop

rxabort:
	nand spr218, #0x1c0, spr218
	call rxflush
	jmp sentry
rxunlock_drop:
	orx 0,8, #1, spr1f4, spr1f4
rxdrop:
	nand spr218, #0x1c0, spr218
	add [0x3f0c], #1, [0x3f0c]
	; Discard the partial transfer in this slot before flushing the FIFO.
	orx 4,0, #0x14, spr001, spr001
	movi #0xffff, spr00b
	orx 0,15, #1, spr003, spr003
	call rxflush
	jmp main

; Tag and forward the 160-byte PHY status for the current host RX sequence.
rx_physts:
	je spr57c, #0, rx_physts_done
	jand spr2b0, #1, rx_physts_done
	sl r47, #4, r46
	orx 7,0, r47, r46, [0x1092]
	movi #PHY_STATUS_WORD, spr2b2
	mov #80, spr2b3
	mov #0x1b, spr2b0
	mov spr199, r49
rx_physts_wait:
	jnand spr2b0, #1, rx_physts_ready
	sub spr199, r49, r46
	jl r46, #32, rx_physts_wait
	add [0x3f52], #1, [0x3f52]
	ret
rx_physts_ready:
	orx 0,15, #1, [PHY_STATUS_BUF], spr57e
	add [0x3f50], #1, [0x3f50]
rx_physts_done:
	ret

; drop the frame in the RX FIFO (RCV_CTL bit 11)
rxflush:	mov spr1d8, r33
	movi #0xff00, spr1d8
	mov #0, spr002
	orx 0,11, #1, spr001, spr001
	mov r33, spr1d8
	ret

; RCV_CTL idle bits, flush if the RX engine still holds a frame
rxidle:	mov #0, spr002
	orx 4,0, #0x14, spr001, spr001
	jnext 0x43, ri1
	call rxflush
ri1:	ret

; clear RX errors and the branch latches once
rxreinit:	movi #0x4000, r39
	and spr218, r39, spr218
	movi #0xffff, spr00b
	movi #0xffff, spr204
	movi #0xffff, spr205
	movi #0xe7ab, spr206
	movi #0xffff, spr207
	movi #0xffff, spr21b
	call rxidle
	mov #0, spr204
	mov #0, spr205
	mov #0, spr206
	mov #0, spr207
	mov #0, spr21b
rr1:	jnext 0x02, rr1
	ret

; append r34 to the event ring
log:	mov r34, [0,p6]
	add p6, #1, p6
	movi #0x1fa0, r35
	jne p6, r35, lg1
	movi #0x1f88, p6
lg1:	mov p6, [0x3f0e]
	ret

; Initialize the queue layout before the host attaches DMA rings.
aqm_setup:
	mov #0, spr401
	mov #0, spr403
	mov #0, spr488
	mov #0, r53
	movi #0x8cb4, r54
aqm_queues:
	; Both prefetch registers belong to the queue selected by spr488.
	mov r54, spr48e
	mov #0x50, spr48d
	mov #9, r56
	mov #5, r57
	je r53, #1, aqm_large
	je r53, #5, aqm_large
	je r53, #9, aqm_large
	je r53, #13, aqm_large
	jne r53, #33, aqm_apply
aqm_large:
	mov #33, r56
	mov #17, r57
aqm_apply:
	mov r56, spr402
	mov r57, spr404
	sl r53, #1, r55
	or r55, #1, r55
	orx 7,0, r55, spr400, spr400
	mov #0x100, r55
aqm_wait:
	jzx 0,0, spr400, #0, aqm_next
	sub r55, #1, r55
	jne r55, #0, aqm_wait
	mov spr400, [0x3f80]
	ret
aqm_next:
	add [0x3f82], #1, [0x3f82]
	add spr401, r56, spr401
	add spr403, r57, spr403
	add spr488, #0x100, spr488
	add r54, #0x40, r54
	add r53, #1, r53
	jl r53, #38, aqm_queues
	movi #0x2500, spr488
	mov #0xd0, spr48d
	movi #0x6813, spr238
	mov #0, spr488
	movi #0x8000, spr48c
	mov spr401, [0x3f84]
	mov spr403, [0x3f86]
	ret

; Transmit the host's active BSS templates in index order.
; 0x88 (engine ready) and 0x09 (send completion) are level tests.
beacon_tick:
	mov #0, [DTIM_BCMC_OPEN]
	add [0x3f88], #1, [0x3f88]
	mov [0x30e], r63
	je r63, #0, main
	jg r63, #8, main
	jne [0x3f82], #38, main
	jext 0x1a, main, plain
	; Only start the lead time here. RX and TX go on until the TBTT.
	mov spr199, [BCN_T0]
	mov r63, [BCN_COUNT]
	mov #1, [BCN_STATE]
	mov [DTIM_COUNT], r46
	jl r46, [0x12], bcn_dtim_valid
	mov #0, r46
bcn_dtim_valid:
	mov #0, [BCN_DTIM]
	jne r46, #0, main
	; One DTIM IRQ per TBTT. brcmax publishes the map last. With
	; at most eight active APs, 0xffff cannot be a valid map.
	mov #1, [BCN_DTIM]
	mov #0xfff, [MBSS_BCMC_MAP]
	mov #8, spr1c3
	jmp main

beacon_due:
	sub spr199, [BCN_T0], r46
	jl r46, [0x31a], tx_beacon_idle
	mov [BCN_COUNT], r63
	jne r63, [0x30e], bcn_cancel
	; A beacon this late is of no use.
	movi #30000, r47
	jg r46, r47, bcn_late
	jne spr34b, #0, main
	jne [BCN_STATE], #1, bcn_resume
	mov #2, [BCN_STATE]
	mov r63, [BCN_LEFT]
	mov #0, [BCN_NEXT]
	mov #0, [BCN_MAP]
	je [BCN_DTIM], #0, bcn_resume
	jzx 0,4, spr452, #0, bcn_no_group
	jne [MBSS_BCMC_MAP], #0xfff, bcn_resume
	; Late FIDs stay in SHM for the next DTIM.
	add [DTIM_BCMC_LATE], #1, [DTIM_BCMC_LATE]
bcn_no_group:
	mov #0, [BCN_DTIM]
bcn_resume:
	mov [BCN_LEFT], r62
	mov [BCN_NEXT], r56
	mov [BCN_MAP], r37
	mov [BCN_DTIM], r54
	jmp bcn_find
bcn_late:
	add [0x3f96], #1, [0x3f96]
	mov #0, [BCN_STATE]
	call bcn_tim_advance
	jmp main
bcn_cancel:
	mov #0, [BCN_STATE]
	jmp main
bcn_find:
	jge r56, #16, bcn_tick_done
	jne [0x30e], r63, main
	jext 0x1c, main, plain
	sr r56, #1, r46
	add #0x1b4, r46, p9
	jnzx 0,0, r56, #0, bcn_find_odd
	jnzx 7,0, [0,p9], #0, bcn_prepare
	jmp bcn_skip
bcn_find_odd:
	jnzx 7,8, [0,p9], #0, bcn_prepare
bcn_skip:
	add r56, #1, r56
	jmp bcn_find
bcn_prepare:
	add #0xb0, r56, p8
	mov [0,p8], r57
	jl r57, #36, bcn_skip
	jg r57, #640, bcn_skip
	mul r56, #640, #0
	add spr1c7, #0x200, r58
	add [0x3f8a], #1, [0x3f8a]
	mov spr199, r59
	call bcn_tim_update
	movi #0xff00, spr1d8
	mov #0, spr280
	or spr218, #1, spr218
	mov #0x14, spr320
	add32 #0, #0, spr324
	add32 #0, #0, spr32a
	mov #1, spr329
	mov [0xcc], spr321
	mov [0xce], spr322
	mov [0xd0], spr323
	mov [0x190], spr327
	mov spr327, spr328
	mov #24, spr284
	mov [0x1c], spr19d
	mov #0, spr288
	mov #0x40, spr250
	or r58, #2, spr372
bcn_tpl_word:
	jnand spr372, #2, bcn_tpl_first
	sub spr199, r59, r46
	jl r46, #100, bcn_tpl_word
	jmp bcn_stop
bcn_tpl_first:
	add32 spr370, #0, spr32e
	orx 2,0, #6, r58, spr372
bcn_tpl_tail:
	jnand spr372, #2, bcn_tpl_last
	sub spr199, r59, r46
	jl r46, #100, bcn_tpl_tail
	jmp bcn_stop
bcn_tpl_last:
	mov spr370, spr330
	sub r57, #12, spr3a1
	sub r57, #8, spr32c
	add [0x3f8c], #1, [0x3f8c]
	sl [0x3f8c], #4, spr2db
	mov [0x2a2], r46
	and spr1a3, r46, spr145
	jnext^ 0x88, bcn_ack_end
bcn_ack_end:
	jnext^ 0x09, bcn_arm
bcn_arm:
	; Unsigned waits above 2047 us need a full 16-bit operand.
	movi #5000, r47
	; The TBTT start works once. Later templates and a beacon that
	; lost the medium to an RX start use a plain request.
	jne [BCN_STATE], #2, bcn_plain_arm
	je r62, r63, bcn_first_arm
bcn_plain_arm:
	movi #0x481d, spr280
	jmp bcn_tx_request
bcn_first_arm:
	movi #0x4993, spr280
bcn_tx_request:
	jnext^ 0x88, bcn_tx_feed, plain
	jext 0x1c, bcn_stop, plain
	jnext 0x83, bcn_rx_stop
	sub spr199, r59, r46
	jl r46, r47, bcn_tx_request
	add [0x3f96], #1, [0x3f96]
	jmp bcn_stop
bcn_rx_stop:
	; A concurrent grant wins. Otherwise receive first and arm again.
	jnext^ 0x88, bcn_tx_feed, plain
	orx 0,0, #0, spr280, spr280
	mov spr280, r46
	jnext^ 0x88, bcn_tx_feed, plain
	orx 1,8, #3, spr281, spr281
	mov #0, spr250
	nand spr218, #0x21, spr218
	movi #0xff00, spr1d8
	mov r62, [BCN_LEFT]
	mov r56, [BCN_NEXT]
	mov r37, [BCN_MAP]
	mov #3, [BCN_STATE]
	add [BCN_PREEMPT], #1, [BCN_PREEMPT]
	jmp rx
bcn_tx_feed:
	mov #0, [RF_WAITING]
	add [0x3f98], #1, [0x3f98]
	mov spr348, spr348
	mov #0x81, r34
	call tx_phy_marker
	movi #0x0e00, spr1d8
	movi #0x8000, spr295
	mov #1, spr3b1
	mov #0x88, spr3b0
	mov #0, spr002
	orx 4,0, #0x14, spr001, spr001
	nand spr218, #0x280, spr218
	mov #0x40, spr250
	mov #0, spr28a
	add32 #0, #0, spr286
	mov #0, spr2bb
	add32 #0, #0, spr39c
	nand spr219, #0x242, spr219
	orx 0,4, #1, spr144, spr144
	mov #0, spr424
	orx 0,11, #1, spr286, spr286
	movi #0x1c00, spr283
	orx 0,0, #0, spr280, spr280
	movi #0xfe00, spr1d8
	or spr218, #0x20, spr218
	mov #0x62, spr283
	add r58, #12, r58
	srx 6,9, r58, #0, spr39e
	and r58, #0x1ff, spr3a0
	movi #0x600, spr39d
	movi #0x8000, spr39c
	movi #0x8070, spr39b
	mov #1, spr288
	mov #0x10, spr250
	mov #4, spr1c2
	; A 640-byte template at 1 Mbit/s needs over 5 ms.
	movi #6000, r47
	mov spr199, r61
bcn_wait:
	jext 0x1c, bcn_stop, plain
	sub spr199, r61, r46
	jl r46, #100, bcn_wait
	jnext^ 0x09, bcn_done, plain
	jl r46, r47, bcn_wait
	add [0x3f8e], #1, [0x3f8e]
	jmp bcn_stop
bcn_done:
	or r37, r53, r37
	add [0x3f90], #1, [0x3f90]
	sub spr199, r59, r46
	mov r46, [0x3f9a]
	mov spr349, [0x3f9c]
	mov #1, r34
	call tx_phy_marker
	mov #8, spr1c2
bcn_stop:
	mov spr34b, [0x3f92]
	mov spr348, [0x3f94]
	orx 0,0, #0, spr280, spr280
	orx 1,8, #3, spr281, spr281
	mov spr348, spr348
	mov #0, spr286
	mov #0, spr250
	nand spr218, #0x21, spr218
	movi #0xff00, spr1d8
	sub r62, #1, r62
	jne r62, #0, bcn_skip
bcn_tick_done:
	mov #0, [BCN_STATE]
	mov r37, [DTIM_BCMC_OPEN]
	mov spr199, [DTIM_BCMC_TSF]
	call bcn_tim_advance
	jmp main

; Update the DTIM Count byte of the host template. Preserve the TIM bitmap.
bcn_tim_update:
	mov #0, r53
	mov [0x12], r52
	je r52, #0, tim_return
	jg r52, #255, tim_return
	mov [0,p9], r46
	jzx 0,0, r56, #0, tim_ssid
	sr r46, #8, r46
tim_ssid:
	and r46, #0x7f, r46
	add [0x1e], r46, r46
	add r46, #2, r55
	jl r55, #48, tim_return
	sub r57, #3, r47
	jg r55, r47, tim_return
	mov [DTIM_COUNT], r51
	jl r51, r52, tim_count_ok
	mov #0, r51
tim_count_ok:
	mov r55, r46
	mov #0xff, r52
	call bcn_tim_byte
	jne r46, #0, tim_return
	; The map reports new FIDs only. An unsent FID remains valid
	; across DTIMs even if the host publishes an empty map.
	mov #0, r51
	je r54, #0, tim_bcmc
	add #MBSS_BCMC_FID_WORD, r56, p8
	je [0,p8], #0xfff, tim_bcmc
	mov #1, r51
tim_bcmc:
	add r55, #2, r46
	mov #1, r52
	call bcn_tim_byte
	jne r46, #0, tim_return
	sl r51, r56, r53
	ret

; Read-modify-write one template byte. r46 = 0 on success.
bcn_tim_byte:
	and r46, #3, r47
	sl r47, #3, r47
	nand r46, #3, r46
	add r58, r46, r50
	or r50, #2, spr372
tim_read:
	jnand spr372, #2, tim_ready
	sub spr199, r59, r46
	jl r46, #50, tim_read
	jmp tim_failed
tim_ready:
	add32 spr370, #0, r48
	jne [0x30e], r63, tim_failed
	sub r47, #16, r46
	jl r47, #16, tim_low
	sl r52, r46, r52
	nand r49, r52, r49
	sl r51, r46, r46
	or r49, r46, r49
	jmp tim_write
tim_low:
	sl r52, r47, r52
	nand r48, r52, r48
	sl r51, r47, r46
	or r48, r46, r48
tim_write:
	add32 r48, #0, spr370
	or r50, #1, spr372
tim_written:
	jnand spr372, #1, tim_ok
	sub spr199, r59, r46
	jl r46, #100, tim_written
tim_failed:
	mov #1, r46
	ret
tim_ok:
	mov #0, r46
	ret

; All BSSes on a slice use the same DTIM period and TBTT phase.
bcn_tim_advance:
	mov [0x12], r52
	jle r52, #1, tim_return
	jg r52, #255, tim_return
	mov [DTIM_COUNT], r51
	jge r51, r52, tim_reload
	jne r51, #0, tim_decr
tim_reload:
	mov r52, r51
tim_decr:
	sub r51, #1, [DTIM_COUNT]
tim_return:
	ret

; Service single MPDUs on the four ordinary TX queues.
; The descriptor remains owned by AQM until both consume requests finish.
tx_legacy:
	je [DTIM_BCMC_OPEN], #0, tx_ordinary
	sub spr199, [DTIM_BCMC_TSF], r46
	movi #15000, r47
	jg r46, r47, tx_bcmc_expire
	jzx 0,4, spr491, #0, tx_ordinary
	mov #36, r55
	jmp tx_select_done
tx_bcmc_expire:
	mov #0, [DTIM_BCMC_OPEN]
tx_ordinary:
	; Keep a pending backoff per AC. The lowest AIFSN + slots wins.
	; Descending AC order breaks ties in favour of the higher priority.
	and spr491, #15, r48
	je r48, #0, main
	mov [EDCA_PENDING], r49
	mov r48, [EDCA_PENDING]
	mov #35, r50
	mov #8, r51
	mov #0x150, p5
	mov #0xfff, r47
tx_select:
	jnand r48, r51, tx_select_next
	jand [7,p5], #0x100, tx_ac_init
	jand r49, r51, tx_ac_pending
tx_ac_init:
	nand [7,p5], #0x100, [7,p5]
	mov [1,p5], r46
	mov r46, [3,p5]
	and spr1a3, r46, r46
	mov r46, [5,p5]
	add [4,p5], r46, [6,p5]
tx_ac_pending:
	jge [6,p5], r47, tx_select_next
	mov [6,p5], r47
	mov r50, r55
tx_select_next:
	sub r50, #1, r50
	sub p5, #16, p5
	sr r51, #1, r51
	jne r51, #0, tx_select
tx_select_done:
	mov r55, [TX_SELECTED]
tx_legacy_selected:
	; No AQM or TX submission is outstanding at this point.
	jnext 0x83, tx_rx_early
	mov [TX_SELECTED], spr409
	mov #0, spr4b1
	mov spr199, r59
tx_legacy_ready:
	jzx 0,15, spr4b1, #0, tx_legacy_pending
	jnzx 0,2, spr46c, #0, tx_legacy_header
tx_legacy_pending:
	jext 0x1c, main, plain
	jnext 0x83, tx_rx_early
	sub spr199, r59, r46
	jl r46, #1000, tx_legacy_ready
	jmp main
tx_rx_early:
	add [TX_RX_EARLY], #1, [TX_RX_EARLY]
	jmp rx
tx_legacy_header:
	call tx_context
	jne [TX_SELECTED], #36, tx_legacy_id
	; Queue 36 is shared. Addr2 identifies the BSS at its head.
	jzx 0,0, [42,p14], #0, tx_bcmc_expire
	srx 3,8, [47,p14], #0, r46
	sl #1, r46, r55
	jnand [DTIM_BCMC_OPEN], r55, tx_bcmc_expire
	add #MBSS_BCMC_FID_WORD, r46, p8
	je [0,p8], #0xfff, tx_bcmc_expire
	mov r46, [DTIM_BCMC_BSS]
tx_legacy_id:
	and [29,p14], #0x7f, r46
	jne r46, [TX_SELECTED], main
	movi #0x8403, r46
	jand [40,p14], r46, main
	and [40,p14], #0x0c, r46
	je r46, #0, tx_clear_mpdu
	je r46, #8, tx_clear_mpdu
	and [40,p14], #0xff, r46
	jne r46, #0x84, tx_check_pspoll
	jand [42,p14], #1, main
	jnand [25,p14], #0x80, main
	jne spr4b2, #20, main
	srx 11,0, [48,p14], #0, r46
	jne r46, #4, main
	jmp tx_clear_mpdu
tx_check_pspoll:
	; A PS-Poll is only valid in STA mode.
	jand spr1c1, #4, main
	orx 0,11, #0, [40,p14], r46
	movi #0x10a4, r47
	jne r46, r47, main
	jand [42,p14], #1, main
	jnand [25,p14], #0x80, main
	jne spr4b2, #16, main
tx_clear_mpdu:
	je [AG_LEFT], #0, tx_compare_fid
	; A previous partial BA left a hole at the head of this FIFO.
	mov [35,p14], r46
	jne r46, [AG_LINK], tx_legacy_fault
	mov [51,p14], r46
	jne r46, [AG_NEXT_SC], tx_legacy_fault
	jnand [25,p14], #0x40, tx_legacy_fault
	jmp tx_new_mpdu
tx_compare_fid:
	je [TX_ATTEMPTS], #0, tx_new_mpdu
	mov [29,p14], r46
	jne r46, [TX_RETRY_FID], tx_legacy_fault
	jmp tx_mpdu_flags
tx_new_mpdu:
	mov [29,p14], r46
	mov r46, [TX_RETRY_FID]
tx_mpdu_flags:
	mov [28,p14], r46
	jne [0xa0], r46, tx_bad_channel
	; Suppression must refer to the exact queue and descriptor
	; for which TXE was disarmed. The FID contains both fields.
tx_lifetime:
	je [RF_PENDING], #0, tx_lifetime_ok
	mov #0, [RF_PENDING]
	mov [RF_FID], r46
	je r46, [29,p14], tx_expired
	mov #0, [RF_WAITING]
tx_lifetime_ok:
	; TXL_ENCRYPT requests a hardware MIC. All other frames are complete.
	srx 0,5, [25,p14], #0, r17
	srx 0,7, [25,p14], #0, r54
	and [32,p14], #0xff, r58
	and [40,p14], #0x0c, r46
	jne r46, #4, tx_normal_header
	jne r58, #16, main
	jmp tx_header_valid
tx_normal_header:
	je r58, #24, tx_header_valid
	jne r58, #26, main
tx_header_valid:
	mov spr4b2, r57
	jl r57, r58, main
	jg r57, #1988, main
	add r57, #4, r57
	jne r17, #0, tx_ccmp_validate
	jne r57, [31,p14], tx_ccmp_stop
tx_validated:
	sl r57, #3, r62
	add r62, #384, r62

	movi #0xff00, spr1d8
	call tx_legacy_rate
	mov #0, r32
	mov #1, r20
	mov #0, r21
	mov #0, r22
	mov #0, r23
	mov #0, r24
	je r54, #0, tx_aqm_init
	; AQM supplies one link and one crypto mode for this entire epoch.
	jne [TX_EPOCH_ABI], #0x101, tx_aqm_init
	jl r52, #2, tx_aqm_init
	jnand [25,p14], #0x40, tx_aqm_init
	jne r58, #26, tx_aqm_init
	jne [AG_LEFT], #0, tx_ag_resume
	jne [TX_ATTEMPTS], #0, tx_aqm_init
tx_ag_resume:
	and [40,p14], #0xff, r46
	jne r46, #0x88, tx_aqm_init
	jand [52,p14], #0x60, tx_aqm_init
	sl [35,p14], #8, spr234
	srx 2,12, [35,p14], #0, r46
	add spr234, r46, spr235
	mov [6,p21], r26
	jne [AG_LEFT], #0, tx_ag_active
	je r26, #0, tx_aqm_init
tx_ag_active:
	add [TX_AGG_TRIED], #1, [TX_AGG_TRIED]
	mov #1, [TX_AGG_STAGE]
	mov #1, r23
	je r17, #0, tx_aqm_init
	jl r19, #5, tx_ag_rate_stop
	jg r19, #35, tx_ag_rate_stop
	jnzx 0,11, [25,p14], #0, tx_ag_rate_stop
	mov #1, [CCMP_AG_STAGE]
tx_aqm_init:
	je [AG_LEFT], #0, tx_aqm_run
	je r23, #0, tx_legacy_fault
tx_aqm_run:
	movi #0xfe00, spr1d8
	mov #1, spr405
	jl r52, #2, tx_aqm_start
	mov #1, spr537
	mov #1, spr505
	orx 0,11, #0, spr3e4, spr3e4
tx_aqm_start:
	mov spr199, r59
tx_legacy_aqm_init:
	je spr405, #0, tx_legacy_aqm_configure
	sub spr199, r59, r46
	jl r46, #100, tx_legacy_aqm_init
	jmp tx_legacy_fault
tx_legacy_aqm_configure:
	mov [TX_SELECTED], spr409
	; AQM accounts for an extra 8-byte MIC in hardware CCMP mode.
	sl r17, #3, r46
	add r46, #8, r46
	orx 5,8, r58, r46, spr415
	mov spr415, spr416
	jl r52, #2, tx_aqm_only
	; HT singles omit the delimiter. VHT and HE singles require one.
	; The rate entry supplies SIG fields, the link supplies PE thresholds.
	movi #0x8000, r46
	movi #0x1528, r47
	jne r23, #0, tx_tdc_setup
	jne r52, #2, tx_tdc_setup
	or r46, #0x80, r46
	movi #0xffff, r47
tx_tdc_setup:
	or r46, r52, spr500
	mov r47, spr514
	add32 [1,p16], #0, spr506
	mov [3,p16], spr508
	mov #0x18, spr501
	sl [35,p14], #8, spr234
	add32 [16,p20], #0, spr511
	je r23, #0, tx_tdc_go
	; The two per-TID limits in the link entry are encoded minus one.
	sr r26, #8, r46
	jl r46, #TX_AGG_LIMIT, tx_ag_limit
	sub #TX_AGG_LIMIT, #1, r46
tx_ag_limit:
	orx 0,8, #0, spr410, spr410
	mov r46, spr40c
	orx 7,0, r26, spr40f, spr40f
	sr [17,p20], #8, spr515
	mov [15,p20], spr514
	; EDCF_TXOP is in microseconds. A nonzero limit must also cover
	; the SIFS and the BA response. A zero limit permits one PPDU.
	sub [TX_SELECTED], #32, r46
	sl r46, #4, r46
	add #TX_EDCF_BASE, r46, p8
	mov [0,p8], r46
	je r46, #0, tx_ag_budget
	jle r46, #84, tx_ag_short
	sub r46, #84, r46
	jge r46, spr514, tx_ag_budget
	mov r46, spr514
	jmp tx_ag_budget
tx_ag_short:
	mov #0, spr40c
tx_ag_budget:
	and [5,p20], #63, spr513
tx_tdc_go:
	mov #0x41, spr41c
	mov #1, spr41d
	mov #1, spr502
	jmp tx_aqm_requested
tx_aqm_only:
	mov #1, spr41c
	mov #1, spr41d
tx_aqm_requested:
	mov spr199, r59
tx_legacy_aqm_length:
	jne spr41d, #0, tx_aqm_busy
	jl r52, #2, tx_legacy_plcp
	jnzx 0,15, spr500, #0, tx_aqm_busy
	jnzx 7,6, spr504, #0, tx_tdc_fault
	je r23, #0, tx_legacy_plcp
	mov #2, [TX_AGG_STAGE]
	mov spr422, r20
	je r20, #0, tx_tdc_fault
	jg r20, #TX_AGG_LIMIT, tx_tdc_fault
	mov #0, spr424
	mov #1, spr44c
	and spr423, #0xff, r46
	jle r46, [AG_SPAN], tx_ag_span_ok
	mov r46, [AG_SPAN]
tx_ag_span_ok:
	je r20, #1, tx_legacy_plcp
	add [TX_AGG_MULTI], #1, [TX_AGG_MULTI]
	jmp tx_legacy_plcp
tx_aqm_busy:
	sub spr199, r59, r46
	jl r46, #200, tx_legacy_aqm_length
	jmp tx_tdc_fault

tx_legacy_plcp:
	mov #0, r26
	mov #0, r27
	mov #0, r28
	; PLCP length includes the FCS.
	movi #0xff00, spr1d8
	mov #0x14, spr320
	srx 2,8, [0x8c], #0, r46
	sl r46, #2, spr322
	mov #1, spr323
	add32 #0, #0, spr324
	movi #0x0a0a, spr327
	mov spr327, spr328
	mov #1, spr329
	add32 #0, #0, spr32a
	jge r52, #2, tx_tdc_plcp
	mov r57, spr32c
	mov #0, spr32d
	je r52, #1, tx_legacy_ofdm
	orx 7,8, #4, r51, spr32e
	sl r57, #3, r62
	je r51, #10, tx_legacy_cck_len
	jne r51, #20, tx_legacy_cck_fraction
	sr r62, #1, r62
	jmp tx_legacy_cck_len
tx_legacy_cck_fraction:
	mov r62, r46
	je r51, #110, tx_legacy_cck_div
	sl r46, #1, r46
tx_legacy_cck_div:
	add r46, #10, r46
	movi #23832, r47
	mul r46, r47, r46
	sr r46, #2, r62
	jne r51, #110, tx_legacy_cck_len
	sl r62, #3, r46
	sl r62, #1, r47
	add r46, r47, r46
	add r46, r62, r46
	sl r57, #3, r47
	sub r46, r47, r46
	jl r46, #8, tx_legacy_cck_len
	orx 0,15, #1, spr32e, spr32e
tx_legacy_cck_len:
	mov r62, spr32f
	jzx 0,7, spr321, #0, tx_legacy_long_pre
	add r62, #288, r62
	jmp tx_legacy_plcp_done
tx_legacy_long_pre:
	add r62, #384, r62
	jmp tx_legacy_plcp_done
tx_legacy_ofdm:
	sl r57, #5, r46
	or r46, r51, spr32e
	mov #0, spr32f
	call tx_ofdm_symbol_bits
	sl r57, #3, r46
	add r46, #22, r46
	mov #216, r62
tx_ofdm_symbols:
	jle r46, r47, tx_legacy_plcp_done
	sub r46, r47, r46
	add r62, #4, r62
	jmp tx_ofdm_symbols
tx_legacy_plcp_done:
	mov #0, spr330
	jmp tx_plcp_valid
tx_tdc_fault:
	add [TX_TDC_ERR], #1, [TX_TDC_ERR]
	jmp tx_legacy_fault
tx_tdc_plcp:
	; TDC returns L-SIG length in bytes and PPDU airtime in us.
	mov spr518, r62
	jl r62, #32, tx_tdc_fault
	movi #5500, r46
	jg r62, r46, tx_tdc_fault
	add r62, #192, r62
	or [4,p16], #0x40, spr321
	add32 [5,p16], #0, spr322
	; Both PHY words have one backoff byte per chain from brcmax.
	add32 [7,p16], #0, spr327
	orx 10,5, spr519, #0xb, spr32c
	srx 0,11, spr519, #0, spr32d
	add32 spr506, #0, spr32e
	jne r52, #2, tx_tdc_vht_he
	orx 3,8, #7, spr32f, spr32f
	orx 0,11, r23, spr32f, spr32f
	mov #0, spr330
	add [TX_RLM_HT], #1, [TX_RLM_HT]
	jmp tx_plcp_valid
tx_tdc_vht_he:
	je r52, #4, tx_tdc_he
	and [3,p16], #0xfe, spr330
	add32 spr508, #0, spr331
	add [TX_VHT], #1, [TX_VHT]
	jmp tx_plcp_valid
tx_tdc_he:
	nand spr508, #0x10, spr330
	add [TX_HE], #1, [TX_HE]
tx_plcp_valid:
	mov #0x24, spr284
	mov #0, spr288
	mov #0x40, spr250
	call tx_legacy_backoff
	jnext^ 0x88, tx_legacy_clear_end
tx_legacy_clear_end:
	jnext^ 0x09, tx_legacy_arm
tx_legacy_arm:
	; AQM is idle again. A later selection rebuilds the PHY fields.
	jnext 0x83, tx_rx_plcp
	mov spr199, r59
	movi #0x481d, spr280
tx_legacy_cca:
	jnext^ 0x88, tx_legacy_start, plain
	jext 0x1c, tx_legacy_disarm, plain
	jnext 0x83, tx_cca_rx_stop
	; RF-aware lifetime starts on medium contention. The TSF tick
	; is 256 us. The 16-bit deadline is shared across the ACs.
	jnand [M_RF_FLAGS], #0x20, tx_cca_poll
	add32 spr199, #0, r48
	srx 15,8, r48, r49, r48
	jne [RF_WAITING], #0, tx_cca_check
	mov [M_RF_LIFETIME], r46
	mov r46, [RF_LIMIT]
	add r48, r46, [M_RF_DEADLINE]
	mov #1, [RF_WAITING]
	add [RF_STARTED], #1, [RF_STARTED]
tx_cca_check:
	sub r48, [M_RF_DEADLINE], r46
	jnzx 0,15, r46, #0, tx_cca_poll
	mov r46, [RF_LATE]
	mov #1, r49
	jmp tx_cca_stop
tx_cca_poll:
	sub spr199, r59, r46
	jl r46, r47, tx_legacy_cca
	add [TX_CCA_EXPIRED], #1, [TX_CCA_EXPIRED]
	jmp tx_legacy_disarm
tx_cca_rx_stop:
	mov #2, r49
	jmp tx_cca_stop
tx_legacy_disarm:
	mov #0, r49
tx_cca_stop:
	mov spr145, r50
	jnext^ 0x88, tx_legacy_start, plain
	orx 0,0, #0, spr280, spr280
	; A concurrent grant wins. Otherwise release the rate and
	; revalidate the queue head before touching its preload.
	mov spr280, r46
	jnext^ 0x88, tx_legacy_start, plain
	mov #0, spr250
	call tx_ac_age
	call tx_rate_put
	je r49, #0, main
	; Only a fully withdrawn request can take the discard path.
	jand r46, #1, tx_legacy_fault
	je r49, #2, tx_cca_receive
tx_expire_remember:
	mov [29,p14], [RF_FID]
	mov #1, [RF_PENDING]
	jmp tx_legacy_selected
tx_cca_receive:
	; No TX grant. The RX start event is already acknowledged.
	add [TX_RX_CCA], #1, [TX_RX_CCA]
	jmp rx
tx_rx_plcp:
	add [TX_RX_PLCP], #1, [TX_RX_PLCP]
	mov #0, spr250
	call tx_rate_put
	jmp rx
tx_legacy_start:
	mov #0, [BO_DRAWN]
	mov #0, [RF_WAITING]
	mov spr348, spr348
	mov #0x81, r34
	call tx_phy_marker
	movi #0xfe00, spr1d8
	movi #0x8000, spr295
	mov #1, spr3b1
	; With TXE_CTL 0x481d use SU scheduling, including A-MPDUs.
	mov #0x88, spr3b0
	mov #0, spr002
	orx 4,0, #0x14, spr001, spr001
	nand spr218, #0x280, spr218
	mov #0, spr28a
	jne r23, #0, tx_plain_mpdu
	jl r52, #3, tx_plain_mpdu
	mov #3, spr28a
tx_plain_mpdu:
	add32 #0, #0, spr286
	mov #0, spr2bb
	add32 #0, #0, spr39c
	nand spr219, #0x242, spr219
	orx 0,4, #1, spr144, spr144
	movi #0x1c00, spr283
	orx 0,0, #0, spr280, spr280
	orx 0,5, #1, spr218, spr218
	mov #0, spr424
	jne r17, #0, tx_ccmp_start
	jand [25,p14], #0x20, tx_ccmp_fault
	je r23, #0, tx_plain_dma_go
	mov #1, spr44d
	mov #1, spr288
	movi #0x8000, spr295
	mov #0, spr253
	mov r58, spr252
	movi #0x8000, spr253
	mov #0, spr250
	mov #0x10, spr250
	mov #3, spr28a
	mov #1, spr28a
	jmp tx_dma_enter
tx_plain_dma_go:
	mov #0x10, spr250
	mov #1, spr44d
	jmp tx_dma_enter
tx_ccmp_start:
	mov #1, spr44d
	je r23, #0, tx_ccmp_setup
	mov #1, spr288
	movi #0x8000, spr295
	mov #2, [CCMP_AG_STAGE]
tx_ccmp_setup:
	mov spr39f, r18
	mov #0, spr253
	orx 5,8, r58, #0x40, spr39c
	mov r58, spr252
	; Before TX mode WEP_PSDULEN reads back the programmed length.
	orx 0,15, #1, r57, r46
	mov r46, spr253
	mov spr253, r47
	jne r47, r46, tx_ccmp_fault
	mov #5, spr250
	call ccmp_select
	orx 4,4, #0x11, spr250, spr250
	je r23, #0, tx_dma_enter
	mov #3, spr28a
	mov #1, spr28a
tx_dma_enter:
	movi #0xfe00, spr1d8
	mov spr199, r59
tx_legacy_dma:
	je r23, #0, tx_legacy_loaded
	jzx 0,15, spr424, #0, tx_legacy_dma_pending
tx_legacy_loaded:
	je spr427, r57, tx_legacy_feed
tx_legacy_dma_pending:
	jext 0x1c, tx_legacy_fault, plain
	sub spr199, r59, r46
	jl r46, #500, tx_legacy_dma
	jmp tx_legacy_fault
tx_legacy_feed:
	add [TX_ATTEMPTS], #1, [TX_ATTEMPTS]
	je [AG_LEFT], #0, tx_ag_marked
	je [AG_RATE], #0, tx_ag_marked
	add [AG_FALLBACK], #1, [AG_FALLBACK]
tx_ag_marked:
	mov spr199, r25
tx_ag_next:
	je r23, #0, tx_ag_fc_ready
	mov spr199, r59
tx_ag_bmc_ready:
	jnand spr397, #0x30, tx_ag_bitsub
	jnzx 0,5, spr397, #0, tx_ag_flow
	movi #0xffff, spr399
	jmp tx_ag_flow
tx_ag_bitsub:
	jne spr395, #0, tx_ag_fc_ready
	jnand spr398, #0x30, tx_ag_fc_ready
tx_ag_flow:
	; Underflow and PHY error stay set until their status is cleared.
	jnext 0x8b, tx_air_fault, plain
	jnext 0x0b, tx_air_fault, plain
	sub spr199, r59, r46
	; A full BitSub queue may need up to the PPDU time to drain.
	jl r46, r62, tx_ag_bmc_ready
	mov #8, [TX_AGG_STAGE]
	jmp tx_air_fault
tx_ag_fc_ready:
	movi #0x1800, r47
	and [40,p14], r47, r46
	je r23, #0, tx_fc_first
	; An aggregate can mix gaps and new MPDUs.
	jne [AG_LIVE], #0, tx_fc_retry
tx_fc_first:
	je [TX_ATTEMPTS], #1, tx_legacy_fc
tx_fc_retry:
	orx 0,11, #1, r46, r46
tx_legacy_fc:
	; Keep the PM bit set by mac80211 on PS-Poll.
	je r58, #16, tx_legacy_fc_ready
	; In STA mode take the power-management bit from MACCONTROL.HPS.
	jand spr1c1, #4, tx_legacy_fc_ready
	orx 0,12, #0, r46, r46
	jzx 0,9, spr1c1, #0, tx_legacy_fc_ready
	orx 0,12, #1, r46, r46
tx_legacy_fc_ready:
	movi #0x1800, r47
	jne [TX_SELECTED], #36, tx_fc_write
	; More Data ends at the last frame for this BSS.
	movi #0x3800, r47
	add #MBSS_BCMC_FID_WORD, [DTIM_BCMC_BSS], p8
	mov [29,p14], r49
	je [0,p8], r49, tx_fc_write
	orx 0,13, #1, r46, r46
tx_fc_write:
	mov r46, spr2a9
	mov r47, spr2aa
	je r23, #0, tx_duration_plain
	mov #84, spr2ab
	jmp tx_duration_done
tx_duration_plain:
	mov #1, spr399
	mov [41,p14], spr2ab
	je r54, #0, tx_duration_done
	jl r52, #2, tx_duration_done
	jne [41,p14], #0, tx_duration_done
	; SIFS and one 6 Mbit/s ACK.
	mov #60, spr2ab
tx_duration_done:
	jne r58, #16, tx_duration_seq
	and [40,p14], #0xff, r46
	je r46, #0x84, tx_bar_control
	; PS-Poll carries AID in Duration/ID and has no Sequence Control.
	; Only replace frame control, leaving the other seven words intact.
	mov #1, spr286
	add [PS_POLL_TX], #1, [PS_POLL_TX]
	mov [41,p14], [PS_POLL_AID]
	jmp tx_legacy_no_aseq
tx_bar_control:
	mov #1, spr286
	jmp tx_legacy_no_aseq
tx_duration_seq:
	mov #3, spr286
	jne r23, #0, tx_aggregate_feed
	jzx 0,11, [25,p14], #0, tx_legacy_no_aseq
	jne [TX_ATTEMPTS], #1, tx_legacy_write_seq
	add [TX_SEQ_NEXT], #1, r46
	srx 11,0, r46, #0, r46
	mov r46, [TX_SEQ_NEXT]
	mov r46, [TX_SEQ_CURRENT]
tx_legacy_write_seq:
	sl [TX_SEQ_CURRENT], #4, spr2db
	orx 0,11, #1, spr286, spr286
tx_legacy_no_aseq:
	mov #1, spr288
	movi #0x1800, spr283
	movi #0x8000, r63
	orx 4,8, r58, r63, spr39c
	orx 0,10, #1, [TX_SELECTED], spr39d
	mov #0, spr39e
	mov r57, spr39f
	mov #0x20, spr3a0
	mov #0, spr3a1
	jne r17, #0, tx_ccmp_ready
	jand [25,p14], #0x20, tx_ccmp_fault
	mov r58, spr252
tx_bmc_commit:
	movi #0x8060, spr39b
	jmp tx_ag_issued
tx_aggregate_feed:
	mov #3, [TX_AGG_STAGE]
	jl spr427, #30, tx_legacy_fault
	jg spr427, #1992, tx_legacy_fault
	; Bit 14 tags the last BMC operation in this PPDU.
	add r24, #1, r46
	srx 0,14, spr424, #0, r63
	je r46, r20, tx_ag_last
	jne r63, #0, tx_legacy_fault
	jmp tx_ag_command
tx_ag_last:
	je r63, #0, tx_legacy_fault
tx_ag_command:
	sl r63, #15, r63
	orx 4,8, r58, r63, r63
	or r63, spr2bb, spr39c
	je r17, #0, tx_ag_complete
	; Preserve BitSub index and end-of-PPDU marker in the per-MPDU command.
	orx 4,3, #8, spr39c, spr39c
	jmp tx_ag_crypto
tx_ag_complete:
	jand [25,p14], #0x20, tx_ccmp_fault
tx_ag_crypto:
	orx 0,10, #1, [TX_SELECTED], spr39d
	and spr42b, #0xff, spr39e
	mov spr427, spr39f
	add spr428, #0x20, spr3a0
	jne r17, #0, tx_ag_ccmp_guard
tx_ag_crypto_ready:
	add r24, #1, r24
	add spr2bb, #1, r46
	jl r46, spr3a6, tx_bit_next
	mov #0, r46
tx_bit_next:
	mov r46, spr2bb
	mov #1, spr399
	movi #0x8060, spr39b
tx_ag_issued:
	add spr424, #1, spr424
	mov spr199, r59
tx_legacy_account:
	jnzx 0,15, spr424, #0, tx_legacy_accounted
	sub spr199, r59, r46
	jl r46, #200, tx_legacy_account
	jmp tx_air_fault
tx_legacy_accounted:
	je r23, #0, tx_ag_sent
	mov #4, [TX_AGG_STAGE]
	jl r24, r20, tx_ag_next
	movi #0xffff, spr399
tx_ag_sent:
	je r54, #0, tx_legacy_group
	; Return the PHY to RX near the end of the PPDU.
	mov r25, r59
	sub r62, #210, r47
tx_legacy_physend:
	jle r20, #1, tx_legacy_timecheck
	jnand spr348, #1, tx_legacy_timecheck
	mov spr293, r31
	je r31, #0, tx_legacy_timecheck
	add r31, r32, r46
	jge r46, r20, tx_legacy_timecheck
	; Drain MEND events while the next MPDU is still on air.
	movi #0xfe00, spr1d8
	mov #1, spr348
	mov r31, spr295
	add r32, r31, r32
	mov #0x11, spr442
	sub r31, #1, r46
	orx 7,8, r46, #2, spr441
	call tx_legacy_consume
	jne spr443, #0, tx_air_fault
	movi #0xfe00, spr1d8
	mov r25, r59
tx_legacy_timecheck:
	sub spr199, r59, r46
	jl r46, r47, tx_legacy_physend
	je [CCMP_AG_BUSY], #0, tx_ag_end
	; Do not clear the engine until transmit completion.
	jnext^ 0x09, tx_ag_ccmp_end, plain
	movi #8000, r30
	jl r46, r30, tx_legacy_physend
	jmp tx_air_fault
tx_ag_ccmp_end:
	mov #0, [CCMP_AG_BUSY]
	mov #9, [CCMP_AG_STAGE]
tx_ag_end:
	mov #TX_ACK_WAITING, [TX_ACK_STATE]
	mov spr199, [TX_ACK_SINCE]
	mov #1, r34
	call tx_phy_marker
	mov #0, spr250
	movi #0xff00, spr1d8
	jmp main

tx_legacy_rx_wait:
	je [TX_ACK_STATE], #TX_ACK_RECEIVED, tx_legacy_rx_ack
	sub spr199, [TX_ACK_SINCE], r46
	jge r46, #TX_ACK_DEADLINE_US, tx_ack_expired
	; At 5 GHz the longest basic-rate BA needs 84 us including SIFS.
	; Check TX completion too, as the clear path starts the timer early.
	jl r46, #128, main
	jzx 0,14, [0x8c], #0, main
	jext^ 0x09, main, plain
tx_ack_expired:
	mov #0, r54
	add [TX_NOACK], #1, [TX_NOACK]
	jmp tx_legacy_rx_finish
tx_legacy_rx_ack:
	mov #1, r54
	add [TX_ACKED], #1, [TX_ACKED]
tx_legacy_rx_finish:
	mov #0, [TX_ACK_STATE]
	call tx_context
	movi #0xfe00, spr1d8
	jne spr349, #0, tx_air_fault
	je r23, #0, tx_plain_release
	mov #5, [TX_AGG_STAGE]
	add spr293, r32, r46
	jne r46, r20, tx_air_fault
	jne r54, #0, tx_legacy_release
	add [TX_AGG_MISS], #1, [TX_AGG_MISS]
	jmp tx_legacy_release
tx_plain_release:
	jne spr293, #1, tx_air_fault
	jext 0x1c, tx_legacy_release, plain
	jne r54, #0, tx_legacy_release
	jzx 0,2, spr1c1, #0, tx_legacy_retry_limit
	je [0x30e], #0, tx_legacy_release
	jg [0x30e], #8, tx_legacy_release
tx_legacy_retry_limit:
	; M_AC_RETRY uses the ordinary hardware FIFO number.
	mov [TX_SELECTED], r47
	sub r47, #32, r47
	add #0x180, r47, p8
	and [0,p8], #0xf, r46
	jge [TX_ATTEMPTS], r46, tx_legacy_release
	add [TX_RETRY_COUNT], #1, [TX_RETRY_COUNT]
	; Retire the transmit event and keep the descriptor at the queue head.
	movi #0x0e00, spr1d8
	mov #1, spr348
	mov #1, spr295
	mov #0, spr286
	nand spr218, #0x21, spr218
	movi #0xff00, spr1d8
	call tx_rate_put
	jmp tx_legacy_selected

tx_legacy_group:
	mov spr199, r59

	; MEND alone can arrive while the PHY is still transmitting.
	movi #5000, r63
	add r62, r63, r63
tx_legacy_airtime:
	sub spr199, r59, r46
	jl r46, r62, tx_legacy_airtime
tx_legacy_end:
	jne spr349, #0, tx_air_fault
	je spr293, #1, tx_legacy_release
	sub spr199, r59, r46
	jl r46, r63, tx_legacy_end
	jmp tx_air_fault
tx_legacy_release:
	call tx_ac_finish
	mov [29,p14], r56
	and [40,p14], #0xff, r46
	jne r46, #0xa4, tx_release_seq
	mov #0, r55
	add [PS_POLL_ACKED], r54, [PS_POLL_ACKED]
	jmp tx_release_consume
tx_release_seq:
	mov [51,p14], r55
	jne r46, #0x84, tx_release_consume
	mov [49,p14], r55
tx_release_consume:
	jne [TX_AIR_ACTIVE], #0, tx_release_flushed
	movi #0xfe00, spr1d8
	mov #1, spr348
	sub r20, r32, spr295
	mov #0x11, spr442
	; The last MEND retires any remaining DMA buffers.
	mov #4, spr441
	call tx_legacy_consume
	jne spr443, #0, tx_legacy_fault
	; ACK processing and the last MEND are complete. The descriptor
	; stays at the head until phase two, even after a partial BA.
tx_release_flushed:
	mov #0, [TX_AIR_ACTIVE]
	call tx_rate_put
	je r23, #0, tx_phase_two
	; DMA is idle. Let the AQM mark the MPDUs of the received BA.
	jle r20, [AG_PEAK], tx_ag_peak
	mov r20, [AG_PEAK]
tx_ag_peak:
	add [AG_TX], r20, [AG_TX]
	mov #0, r22
	jne r54, #0, tx_ba_apply
	mov #0, r21
	add [TX_FAILS], #1, [TX_FAILS]
	jmp tx_ba_count
tx_ba_apply:
	mov #0, [TX_FAILS]
	mov #1, [AG_LIVE]
	call tx_ba_commit
	jne spr43a, #0, tx_legacy_fault
	jne spr43b, #0, tx_legacy_fault
	and spr440, #0x1ff, r22
	and spr43c, #1, r21
tx_ba_count:
	; Transmissions and ACKs per rate block, one byte each.
	movi #AG_RATE_WORD, p8
	add [AG_RATE], p8, p8
	mov [0,p8], r46
	and r46, #0xff, r47
	add r47, r20, r47
	jle r47, #255, tx_ba_tries
	mov #255, r47
tx_ba_tries:
	sr r46, #8, r46
	add r46, r22, r46
	jle r46, #255, tx_ba_acks
	mov #255, r46
tx_ba_acks:
	orx 7,8, r46, r47, [0,p8]
	jne r21, #0, tx_phase_two
	; The head is missing. Keep it until its tries are used up.
	jext 0x1c, tx_ag_exhausted, plain
	sub [TX_SELECTED], #32, r47
	add #0x180, r47, p8
	and [0,p8], #15, r47
	jge [TX_ATTEMPTS], r47, tx_ag_exhausted
	add [AG_PARTIAL], #1, [AG_PARTIAL]
	mov [35,p14], r46
	mov r46, [AG_LINK]
	mov [51,p14], r46
	mov r46, [AG_NEXT_SC]
	mov #1, [AG_LEFT]
	jmp tx_ag_repeat
tx_ag_exhausted:
	add [AG_DROP], #1, [AG_DROP]
	; No answer at all to the last try: give up the whole window. The
	; status keeps the ACKs the AQM already holds.
	je [TX_FAILS], #0, tx_phase_two
	mov #1, [AG_FLUSH]
	mov #0, r21
	mov #0, r26
	mov #0, r27
	mov #0, r28
	je [AG_LIVE], #0, tx_phase_two
	; An empty BA brings the map up to date with the current head.
	sr [30,p14], #4, [AG_BA_SSN]
	call tx_ba_commit
	jne spr43a, #0, tx_legacy_fault
	jne spr43b, #0, tx_legacy_fault
	mov spr43c, r21
	mov spr43d, r26
	mov spr43e, r27
	mov spr43f, r28
tx_phase_two:
tx_pop_configure:
	mov #0xff, spr438
	mov #1, spr442
	; Retire the head and every acknowledged MPDU right behind it.
	mov #2, spr441
	je [AG_FLUSH], #0, tx_pop_ready
	orx 7,8, [AG_SPAN], #2, spr441
tx_pop_ready:
	mov spr199, r59
tx_legacy_wait_mq:
	je spr46a, #0, tx_legacy_pop
	sub spr199, r59, r46
	jl r46, #500, tx_legacy_wait_mq
	jmp tx_pop_fault
tx_legacy_pop:
	call tx_legacy_consume
	jne spr443, #0, tx_pop_fault
	mov spr444, r47
	mov r47, [AG_ACTUAL]
	jne r23, #0, tx_ag_consumed
	and r54, #1, r21
	jl r54, #4, tx_plain_consumed
	mov #0, r21
tx_plain_consumed:
	mov r21, r22
	mov [TX_ATTEMPTS], r24
	mov #0, r26
	mov #0, r27
	mov #0, r28
	je r47, #1, tx_consumed
	je [AG_LIVE], #0, tx_pop_fault
tx_ag_consumed:
	je r47, #0, tx_pop_fault
	jg r47, #TX_AGG_LIMIT, tx_pop_fault
	mov r47, r20
	je [AG_FLUSH], #0, tx_ag_prefix
	mov #0, [AG_FLUSH]
	call tx_ag_mask
	and r21, r46, r21
	call tx_ag_mask
	and r26, r46, r26
	call tx_ag_mask
	and r27, r46, r27
	call tx_ag_mask
	and r28, r46, r28
	or r21, r26, r46
	or r46, r27, r46
	or r46, r28, r46
	mov #0, r22
	mov #0, r54
	je r46, #0, tx_ag_count
	mov #1, r54
	jmp tx_ag_count
tx_ag_prefix:
	; Everything behind the head is acknowledged.
	add r20, r21, r22
	sub r22, #1, r22
	mov r21, r49
	call tx_ag_mask
	nand r46, #1, r46
	or r46, r49, r21
	call tx_ag_mask
	mov r46, r26
	call tx_ag_mask
	mov r46, r27
	call tx_ag_mask
	mov r46, r28
	je r23, #0, tx_consumed
	mov #0, r54
	je r22, #0, tx_ag_count
	mov #1, r54
tx_ag_count:
	add [TX_AGG_DONE], r20, [TX_AGG_DONE]
	add [TX_AGG_OK], r22, [TX_AGG_OK]
	mov #7, [TX_AGG_STAGE]
tx_consumed:
	mov #1, spr43b
	mov #0, [AG_LEFT]
	mov #0, [TX_FAILS]
	; The BA window moves along with the head.
	jl [AG_SPAN], r20, tx_window_done
	sub [AG_SPAN], r20, [AG_SPAN]
	jmp tx_ag_report
tx_window_done:
	mov #0, [AG_SPAN]
	mov #0, [AG_LIVE]
tx_ag_report:
	; The host drops the ACK map of a suppressed frame.
	mov r54, [AG_SAVE]
	jl r54, #4, tx_ag_report_go
	je r20, #1, tx_ag_report_go
	mov #1, r54
tx_ag_report_go:
	call tx_legacy_report
	mov [AG_SAVE], r54
	jne [TX_SELECTED], #36, tx_report_count
	jge r54, #4, tx_bcmc_retire
	add [DTIM_BCMC_SENT], #1, [DTIM_BCMC_SENT]
tx_bcmc_retire:
	mov [DTIM_BCMC_BSS], r46
	add #MBSS_BCMC_FID_WORD, r46, p8
	jne [0,p8], r56, tx_report_count
	mov #0xfff, [0,p8]
	sl #1, r46, r46
	nand [DTIM_BCMC_OPEN], r46, [DTIM_BCMC_OPEN]
tx_report_count:
	add [TX_COMPLETED], r20, [TX_COMPLETED]
	je r54, #5, tx_expire_done
	jmp tx_status_done
tx_ag_repeat:
	add [AG_RETRY], #1, [AG_RETRY]
	add [TX_RETRY_COUNT], #1, [TX_RETRY_COUNT]
	orx 0,8, #1, spr409, spr4a6
	jmp tx_legacy_cleanup
tx_status_done:
	mov #0, [TX_ATTEMPTS]
	jne r54, #4, tx_legacy_cleanup
	add [TX_BADCH], #1, [TX_BADCH]
	mov #3, [TX_BADCH_STAGE]
	movi #0xff00, spr1d8
	jmp main

; The AQM keeps earlier ACKs behind an expired head. They retire with it.
tx_expire_done:
	add [TX_EXPTIME], #1, [TX_EXPTIME]
	mov #3, [RF_STAGE]
	add [M_RF_DEADLINE], #4, [M_RF_DEADLINE]
	mov #0, [TX_ATTEMPTS]
tx_held_idle:
	movi #0xff00, spr1d8
	jmp main

tx_expired:
	mov [TX_ATTEMPTS], [RF_ATTEMPTS]
	mov #1, [RF_STAGE]
	mov #5, r54
tx_retire_head:
	mov #1, r20
	mov #0, r23
	mov #0, r26
	mov #0, r27
	mov #0, r28
	mov [29,p14], r56
	mov [30,p14], r55
	movi #0x0e00, spr1d8
	jmp tx_check_preload

; A stale descriptor needs one status but must never trigger TX DMA.
; This path does not retire any TX event.
tx_bad_channel:
	mov #4, r54
	mov #1, r20
	mov #0, r23
	mov #0, r26
	mov #0, r27
	mov #0, r28
	mov #0, [AG_LEFT]
	mov #0, [AG_RATE_0]
	mov #0, [AG_RATE_1]
	mov #0, [AG_RATE_2]
	mov #0, [AG_RATE_3]
	mov #1, [TX_BADCH_STAGE]
	mov r46, [TX_BADCH_DESC]
	mov [0xa0], [TX_BADCH_PHY]
	mov [29,p14], r56
	mov r56, [TX_BADCH_FID]
	mov [30,p14], r55
	movi #0x0e00, spr1d8
	mov spr4a0, [TX_BADCH_PL]
	mov spr46c, [TX_BADCH_TXQ]
	mov spr46a, [TX_BADCH_MQ]
tx_check_preload:
	jne spr443, #0, tx_pop_fault
	jne spr409, [TX_SELECTED], tx_pop_fault
	jnand spr4a0, #1, tx_badch_pop
	; Preloading staged this MPDU in MQ. Discard its staged payload
	; before popping the corresponding descriptor from the AQM.
	mov spr199, r59
tx_badch_ready:
	jand spr46c, #2, tx_badch_unstage
	sub spr199, r59, r46
	jl r46, #500, tx_badch_ready
	jmp tx_pop_fault
tx_badch_unstage:
	jne r54, #4, tx_unstage
	mov #4, [TX_BADCH_STAGE]
tx_unstage:
	mov #0x11, spr442
	mov #4, spr441
	call tx_legacy_consume
	mov spr443, [0x3ef2]
	mov spr444, [0x3ef4]
	mov spr46a, [0x3ef6]
	jne spr443, #0, tx_pop_fault
tx_badch_pop:
	jne r54, #4, tx_pop_configure
	mov #2, [TX_BADCH_STAGE]
	jmp tx_pop_configure
tx_pop_fault:
	jl r54, #3, tx_legacy_fault
	; No status until the AQM has demonstrably released exactly one frame.
	mov #1, [TX_BLOCKED]
	mov #0, [TX_ATTEMPTS]
	movi #0xff00, spr1d8
	jmp main

tx_ag_rate_stop:
	call tx_rate_put
	jmp tx_ccmp_stop

; Only one TX attempt holds a rate entry at any time. Pair the lookup
; with a release before selecting any new or repeated transmission.
; The low byte selects the entry. The rate block number is separate.
tx_rate_put:
	and [36,p14], #0xff, spr23a
	orx 0,14, #1, spr23a, spr23a
	ret

; Read the requested rate block. Unsupported PHY formats use the basic rate.
tx_legacy_rate:
	mov [36,p14], r46
	and r46, #0xff, r47
	mov r47, spr23a
	orx 0,15, #1, spr23a, spr23a
	or spr23a, #0, #0
	sl r47, #8, r47
	; Read the entry header on p18, then select its rate block on
	; p16. A host update can replace a probe at the same index.
	mov r47, spr232
	or spr232, #0, #0
	mov [0,p18], r53
	srx 1,12, r46, #0, r46
	sl r46, #4, r53
	add r47, r53, r47
	add r47, #2, spr230

	; SFBL attempts on the first block, then one per block.
	; Recompute from the completed attempts so a CCA timeout costs no try.
	mov [TX_ATTEMPTS], r49
	je r49, #0, tx_rate_selected
	jand [26,p14], #2, tx_rate_selected
	; A retry after a partial BA follows the current head rate.
	jne [AG_LEFT], #0, tx_rate_ac
	jand [25,p14], #0x40, tx_rate_selected
tx_rate_ac:
	jge [TX_SELECTED], #36, tx_rate_selected
	add [TX_SELECTED], #0x160, p8
	srx 3,4, [0,p8], #0, r50
	jne r50, #0, tx_rate_retry
	mov #1, r50
tx_rate_retry:
	jl r49, r50, tx_rate_selected
	jge r46, #3, tx_rate_selected
	jand [0,p16], #0x20, tx_rate_selected
	je [AG_LEFT], #0, tx_rate_next
	; An A-MPDU retry still needs a Block ACK. Stop before any
	; legacy or unsupported rate instead of changing its format.
	and [20,p16], #31, r51
	jl r51, #2, tx_rate_selected
	jg r51, #4, tx_rate_selected
tx_rate_next:
	sub r49, r50, r49
	mov #1, r50
	add r46, #1, r46
	add r47, #16, r47
	add r47, #2, spr230
	jmp tx_rate_retry
tx_rate_selected:
	mov r46, [AG_RATE]
	and [4,p16], #7, r52
	srx 7,0, [1,p16], #0, r51
	je r52, #1, tx_legacy_valid_ofdm
	je r52, #2, tx_tdc_rate
	je r52, #3, tx_tdc_rate
	je r52, #4, tx_tdc_rate
	jne r52, #0, tx_legacy_basic
	jnzx 0,14, [0x8c], #0, tx_legacy_basic
	je r51, #10, tx_legacy_rate_valid
	je r51, #20, tx_legacy_rate_valid
	je r51, #55, tx_legacy_rate_valid
	je r51, #110, tx_legacy_rate_valid
	jmp tx_legacy_basic
tx_tdc_rate:
	je r54, #0, tx_legacy_basic
	jnzx 1,3, [4,p16], #0, tx_legacy_basic
	je r52, #2, tx_tdc_ok
	; The host clears TXH_VHT for all A-MPDU descriptors.
	jand [25,p14], #0x40, tx_tdc_ok
	; TXH_VHT describes only the first block.
	jand [26,p14], #4, tx_tdc_ok
	jand [26,p14], #2, tx_legacy_basic
	je r46, #0, tx_legacy_basic
tx_tdc_ok:
	or [4,p16], #0x40, spr321
	ret
tx_legacy_valid_ofdm:
	jl r51, #8, tx_legacy_basic
	jg r51, #15, tx_legacy_basic
tx_legacy_rate_valid:
	or [4,p16], #0x40, spr321
	add [TX_RLM_LEGACY], #1, [TX_RLM_LEGACY]
	je r52, #0, tx_legacy_check_cck
	je r51, #0xb, tx_symbol_done
	jmp tx_legacy_nonbasic
tx_legacy_check_cck:
	je r51, #10, tx_symbol_done
tx_legacy_nonbasic:
	add [TX_RLM_NONBASIC], #1, [TX_RLM_NONBASIC]
	ret
tx_legacy_basic:
	jnzx 0,14, [0x8c], #0, tx_legacy_basic_ofdm
	mov #0, r52
	mov #10, r51
	movi #0x0a40, spr321
	ret
tx_legacy_basic_ofdm:
	mov #1, r52
	mov #0xb, r51
	movi #0x0b41, spr321
	ret

tx_ofdm_symbol_bits:
	mov #24, r47
	je r51, #0xb, tx_symbol_done
	mov #36, r47
	je r51, #0xf, tx_symbol_done
	mov #48, r47
	je r51, #0xa, tx_symbol_done
	mov #72, r47
	je r51, #0xe, tx_symbol_done
	mov #96, r47
	je r51, #9, tx_symbol_done
	mov #144, r47
	je r51, #0xd, tx_symbol_done
	mov #192, r47
	je r51, #8, tx_symbol_done
	mov #216, r47
tx_symbol_done:
	ret

; The host writes AIFS and the contention window bounds per AC.
tx_legacy_backoff:
	mov [TX_SELECTED], r47
	jne r47, #36, tx_legacy_ac
	; BCMC contends with BE parameters independently.
	mov #0x130, p5
	mov [1,p5], r46
	jmp tx_legacy_choose_backoff
tx_legacy_ac:
	sub r47, #32, r47
	sl r47, #4, r47
	add #TX_EDCF_BASE, r47, p5
	je [TX_ATTEMPTS], #0, tx_ac_drawn
	je [BO_DRAWN], #0, tx_ac_retry
tx_ac_drawn:
	mov [6,p5], r47
	jmp tx_set_slots
tx_ac_retry:
	mov #1, [BO_DRAWN]
	mov [3,p5], r46
	mov [2,p5], r47
	mov [TX_ATTEMPTS], r49
	je [AG_LEFT], #0, tx_legacy_grow_cw
	mov [TX_FAILS], r49
tx_legacy_grow_cw:
	je r49, #0, tx_legacy_choose_backoff
	jge r46, r47, tx_legacy_cap_cw
	sl r46, #1, r46
	or r46, #1, r46
	sub r49, #1, r49
	jmp tx_legacy_grow_cw
tx_legacy_cap_cw:
	mov r47, r46
tx_legacy_choose_backoff:
	and spr1a3, r46, r46
	add [4,p5], r46, r47
	je [TX_SELECTED], #36, tx_set_slots
	mov r46, [5,p5]
	mov r47, [6,p5]
tx_set_slots:
	mov r47, spr145
	; Deadline = 2.5 ms plus up to 20 us per backoff slot.
	; AIFSN <= 15 and CW <= 1023 for the driver's EDCA settings.
	sl r47, #4, r48
	sl r47, #2, r47
	add r48, r47, r47
	movi #2500, r46
	add r46, r47, r47
	ret

; No grant: r50 = slots left in the hardware counter. All pending ACs
; continue with the rest, each after its own AIFS. Keeps r46 and r49.
tx_ac_age:
	mov [TX_SELECTED], r48
	je r48, #36, tx_ac_return
	sub r48, #32, r48
	sl r48, #4, r47
	add #TX_EDCF_BASE, r47, p5
	mov [6,p5], r51
	jge r50, r51, tx_ac_return
	sub r51, r50, r51
	sl #1, r48, r48
	or [EDCA_PENDING], r48, r48
	mov #TX_EDCF_BASE, p5
tx_age_ac:
	jnand r48, #1, tx_age_next
	jge [4,p5], r51, tx_age_next
	sub r51, [4,p5], r47
	jge r47, [5,p5], tx_age_zero
	sub [5,p5], r47, r47
	jmp tx_age_store
tx_age_zero:
	mov #0, r47
tx_age_store:
	mov r47, [5,p5]
	add [4,p5], r47, [6,p5]
tx_age_next:
	add p5, #16, p5
	sr r48, #1, r48
	jne r48, #0, tx_age_ac
	ret

; Only account for contention after transmission. Retries keep ownership.
tx_ac_finish:
	mov [TX_SELECTED], r48
	je r48, #36, tx_ac_return
	sub r48, #32, r48
	sl r48, #4, r46
	add #TX_EDCF_BASE, r46, p5
	mov [6,p5], r47
	mov [1,p5], r46
	mov r46, [3,p5]
	mov #0, [5,p5]
	mov [4,p5], [6,p5]
	movi #EDCA_WINS_WORD, p8
	add p8, r48, p8
	add [0,p8], #1, [0,p8]
	sl #1, r48, r46
	nand [EDCA_PENDING], r46, r49
	mov r49, [EDCA_PENDING]
	mov #TX_EDCF_BASE, p5
	mov #0, r50
tx_ac_other:
	je r49, #0, tx_ac_return
	jnand r49, #1, tx_ac_next
	je [6,p5], r47, tx_ac_collision
	jge [4,p5], r47, tx_ac_next
	; Slots start after this AC's own AIFS.
	sub [6,p5], r47, r46
	mov r46, [5,p5]
	add [4,p5], r46, [6,p5]
	jmp tx_ac_next
tx_ac_collision:
	movi #EDCA_TIES_WORD, p8
	add p8, r50, p8
	add [0,p8], #1, [0,p8]
	mov [2,p5], r51
	mov [3,p5], r46
	jge r46, r51, tx_ac_cap
	sl r46, #1, r46
	or r46, #1, r46
	jle r46, r51, tx_ac_draw
tx_ac_cap:
	mov r51, r46
tx_ac_draw:
	mov r46, [3,p5]
	and spr1a3, r46, r46
	mov r46, [5,p5]
	add [4,p5], r46, [6,p5]
tx_ac_next:
	add p5, #16, p5
	add r50, #1, r50
	sr r49, #1, r49
	jmp tx_ac_other
tx_ac_return:
	ret

tx_context:
	mov [TX_SELECTED], r47
	sl r47, #6, r47
	movi #TX_CONTEXT_BASE, p14
	add p14, r47, p14
	ret

tx_ag_mask:
	jge r47, #16, tx_ag_full_word
	sl #1, r47, r46
	sub r46, #1, r46
	mov #0, r47
	ret
tx_ag_full_word:
	sub r47, #16, r47
	movi #0xffff, r46
	ret

; Hand the map r21, r26..r28 from AG_BA_SSN on to the AQM.
tx_ba_commit:
	mov r21, spr432
	mov r26, spr433
	mov r27, spr434
	mov r28, spr435
	mov [AG_BA_SSN], spr436
	sr [30,p14], #4, spr437
	sr [35,p14], #12, r46
	sl r46, #12, r46
	orx 7,0, [AG_SPAN], r46, spr438
	mov #1, spr439
	mov #1, spr43a
	mov spr199, r59
tx_ba_load:
	je spr43a, #0, tx_ba_loaded
	sub spr199, r59, r46
	jl r46, #100, tx_ba_load
	ret
tx_ba_loaded:
	mov #1, spr43b
tx_ba_update:
	je spr43b, #0, tx_ba_updated
	sub spr199, r59, r46
	jl r46, #100, tx_ba_update
tx_ba_updated:
	ret

tx_legacy_consume:
	mov #1, spr443
	mov spr199, r59
tx_legacy_consume_wait:
	je spr443, #0, tx_legacy_consume_done
	sub spr199, r59, r46
	jl r46, #500, tx_legacy_consume_wait
tx_legacy_consume_done:
	ret

tx_legacy_report:
	; Two packages of four words. Each package commits at index zero.
	movi #0xfe00, spr1d8
	mov [AG_RATE_0], r46
	or [AG_RATE_1], r46, r46
	or [AG_RATE_2], r46, r46
	or [AG_RATE_3], r46, r46
	jne r46, #0, tx_status_rates
	orx 7,8, r22, r24, [AG_RATE_0]
tx_status_rates:
	movi #0x87, spr299
	mov [AG_RATE_3], spr29a
	mov [AG_RATE_2], spr29a
	mov [AG_RATE_1], spr29a
	mov [AG_RATE_0], spr29a
	mov #0, spr29a
	sr r55, #4, spr29a
	mov r56, spr29a
	orx 6,8, r20, #3, r46
	jl r54, #4, tx_status_emit
	orx 3,4, r54, r46, spr29a
	jmp tx_status_bitmap
tx_status_emit:
	orx 0,15, r54, r46, spr29a
tx_status_bitmap:
	movi #0x87, spr299
	mov #0, spr29a
	mov #0, spr29a
	; Words 1 and 2 of the second package hold the whole ACK map.
	mov r28, spr29a
	mov r27, spr29a
	mov r26, spr29a
	mov r21, spr29a
	mov #0, spr29a
	mov #1, spr29a
	movi #0x2000, spr1c3
	mov #0, [AG_RATE_0]
	mov #0, [AG_RATE_1]
	mov #0, [AG_RATE_2]
	mov #0, [AG_RATE_3]
	ret

; The PPDU broke on air. Reset the transmit path, keep the queue head and
; count one try without an answer. Every wait is bounded.
tx_air_fault:
	mov spr199, r44
	add [TX_AIR_FAULT], #1, [TX_AIR_FAULT]
	mov #1, [TX_AIR_ACTIVE]
	mov #1, [TX_AIR_STEP]
	mov #0, [TX_ACK_STATE]
	orx 0,0, #0, spr280, spr280
	movi #0xfe00, spr1d8
	mov spr349, [TX_AIR_UNFLOW]
	mov spr34a, [TX_AIR_ERR]
	movi #0xffff, spr3ad
	movi #0xffff, spr348
	movi #0xffff, spr349
	; Drop the PHY out of TX before the error status can clear.
	movi #0x11c9, r33
	call tx_phy_read
	or spr0c1, #1, r34
	call tx_phy_put
tx_air_phy:
	movi #0x2b, r33
	call tx_phy_read
	orx 0,15, #1, spr0c1, r34
	call tx_phy_put
	orx 0,15, #0, r34, r34
	call tx_phy_put
	movi #0xffff, spr34a
tx_air_phy_wait:
	sub spr199, r44, r46
	movi #3000, r47
	jg r46, r47, tx_air_dead
	jnext 0x0b, tx_air_phy, plain
	jnzx 0,8, spr148, #0, tx_air_phy_wait
	mov #2, [TX_AIR_STEP]
	; Aggregation, cipher engine and BitSub start over.
	mov #0, spr28a
	orx 1,4, #3, spr250, spr250
	mov #0, spr2bb
	mov spr199, r59
tx_air_sched:
	je spr3ac, #0, tx_air_flush
	sub spr199, r59, r46
	jl r46, #500, tx_air_sched
	jmp tx_air_dead
tx_air_flush:
	mov #0, spr3ad
	movi #0x8000, spr30f
	mov #0, [CCMP_AG_BUSY]
	mov #1, [TX_AIR_RESYNC]
	mov #3, [TX_AIR_STEP]
	; Stop the queue, drop every staged MPDU, then let it run again.
	movi #0x0f00, spr1d8
	orx 0,0, #1, spr470, spr470
	mov #1, spr471
	mov spr199, r59
tx_air_susp:
	jnext 0x20, tx_air_dma, plain
	sub spr199, r59, r46
	jl r46, #500, tx_air_susp
	jmp tx_air_dead
tx_air_dma:
	mov #4, [TX_AIR_STEP]
	mov spr199, r59
tx_air_dma_wait:
	mov spr3c9, r46
	or spr3ca, r46, r46
	or spr3cb, r46, r46
	or spr3cc, r46, r46
	or spr3cd, r46, r46
	je r46, #0, tx_air_stopped
	sub spr199, r59, r46
	jl r46, #500, tx_air_dma_wait
	jmp tx_air_dead
tx_air_stopped:
	mov #5, [TX_AIR_STEP]
	movi #0xffff, spr374
	movi #0xffff, spr375
	movi #0xffff, spr376
	movi #0xffff, spr377
	movi #0xffff, spr378
	mov #1, spr472
	mov spr199, r59
tx_air_bqflush:
	jnext 0x20, tx_air_progress, plain
	sub spr199, r59, r46
	jl r46, #500, tx_air_bqflush
	jmp tx_air_dead
tx_air_progress:
	mov #6, [TX_AIR_STEP]
	; All our queues live in the third word of the FIFO bitmaps.
	sub [TX_SELECTED], #32, r47
	sl #1, r47, r47
	mov spr199, r59
tx_air_progress_wait:
	jnand spr3bc, r47, tx_air_unstage
	sub spr199, r59, r46
	jl r46, #500, tx_air_progress_wait
	jmp tx_air_dead
tx_air_unstage:
	mov #7, [TX_AIR_STEP]
	mov #0x11, spr442
	mov #4, spr441
	call tx_legacy_consume
	jne spr443, #0, tx_air_dead
	movi #0xffff, spr379
	movi #0xffff, spr37a
	movi #0xffff, spr37b
	movi #0xffff, spr37c
	movi #0xffff, spr37d
	mov #0, spr471
	mov #0, spr472
	orx 0,15, #1, spr4a6, spr4a6
	; Restart the transmit engine.
	or spr283, #0x201, spr283
	mov spr199, r59
tx_air_txe:
	sub spr199, r59, r46
	jl r46, #8, tx_air_txe
	orx 0,9, #0, spr283, spr283
	movi #0xfe00, spr1d8
	mov #9, [TX_AIR_STEP]
	sub spr199, r44, [TX_AIR_US]
	mov #0, r54
	; Aggregates share the path of a missing BA. A single frame is kept
	; while it has tries left. Group frames have only one.
	jne r23, #0, tx_legacy_release
	je [TX_SELECTED], #36, tx_legacy_release
	jext 0x1c, tx_legacy_release, plain
	jzx 0,2, spr1c1, #0, tx_air_limit
	je [0x30e], #0, tx_legacy_release
	jg [0x30e], #8, tx_legacy_release
tx_air_limit:
	sub [TX_SELECTED], #32, r47
	add #0x180, r47, p8
	and [0,p8], #0xf, r46
	jge [TX_ATTEMPTS], r46, tx_legacy_release
	mov #0, [TX_AIR_ACTIVE]
	call tx_rate_put
	jmp tx_ag_repeat
tx_air_dead:
	; The hardware did not stop. Only a restart of the MAC helps.
	mov #0, [TX_AIR_ACTIVE]
	jmp tx_legacy_fault

; r33 = PHY register, the value is in spr0c1 afterwards.
tx_phy_read:
	mov spr199, r59
tx_phy_read_free:
	jzx 0,15, spr0c2, #0, tx_phy_read_go
	sub spr199, r59, r46
	jl r46, #16, tx_phy_read_free
	ret
tx_phy_read_go:
	.raw 0x902, 0x2f21, 0x3000, 0x20c2
	mov spr199, r59
tx_phy_read_wait:
	jzx 0,15, spr0c2, #0, tx_phy_read_done
	sub spr199, r59, r46
	jl r46, #16, tx_phy_read_wait
tx_phy_read_done:
	ret
; Write r34 to PHY register r33.
tx_phy_put:
	mov spr199, r59
tx_phy_put_free:
	jzx 0,15, spr0c2, #0, tx_phy_put_go
	sub spr199, r59, r46
	jl r46, #16, tx_phy_put_free
	ret
tx_phy_put_go:
	mov r34, spr0c1
	.raw 0x902, 0x2f21, 0x3020, 0x20c2
	ret

tx_legacy_fault:
	add [TX_AGG_FAIL], #1, [TX_AGG_FAIL]
	je [CCMP_AG_BUSY], #0, tx_ag_stop
	; An issued, incomplete command still owns the encryption engine.
	; Never change that engine to clear mode on an uncertain completion.
	mov #1, [TX_BLOCKED]
	mov #0, [TX_ATTEMPTS]
	jmp main
tx_ag_quarantine:
	jnext^ 0x09, tx_ag_retired, plain
	add spr293, r32, r46
	jne r46, r24, main
tx_ag_retired:
	mov #0, [CCMP_AG_BUSY]
	jmp tx_legacy_cleanup
tx_ag_stop:
	; Recovery needs a queue reset. Don't retransmit a frame of unknown ownership.
	mov #1, [TX_BLOCKED]
	mov #0, [TX_ATTEMPTS]
tx_legacy_cleanup:
	mov #1, r34
	call tx_phy_marker
	mov spr348, spr348
	mov #0, spr286
	mov #0, spr250
	nand spr218, #0x21, spr218
	movi #0xff00, spr1d8
	jmp main

; Select a response for the PPDU. r0 = 0 (none), 1 (ACK), 2 (BA), 3 (CTS).
rx_check_reply:
	; Per-MPDU receive processing uses p5. Recover the selected session
	; even on a bad last MPDU, so earlier accepted MPDUs can be ACKed.
	jne r0, #2, rx_check_fcs
	mov r15, p5
rx_check_fcs:
	mov [0x388], r46
	or [0x38a], r46, r46
	or [0x38c], r46, r46
	je r46, #0, rx_ack_return
	jne [TX_ACK_STATE], #0, rx_ack_return
	jne r48, #0, rx_ack_return
	je r45, #14, rx_nav_short
	jand spr04a, #1, rx_nav_check
	jne r45, #20, rx_ack_regular
	jne r52, #0, rx_nav_check
	; Both RTS and PS-Poll have a 16-byte header.
	orx 0,11, #0, spr041, r46
	je r46, #0xb4, rx_ack_addr
	movi #0x10b4, r47
	je r46, r47, rx_ack_addr
	; ACK a PS-Poll to an active BSS. mac80211 releases the frame.
	jzx 0,2, spr1c1, #0, rx_nav_check
	movi #0x10a4, r47
	jne r46, r47, rx_nav_check
	movi #0xc001, r46
	jl spr042, r46, rx_ack_return
	add r46, #2006, r46
	jg spr042, r46, rx_ack_return
	jmp rx_ack_ap
rx_ack_regular:
	jl r45, #24, rx_nav_check
	jand spr041, #0x403, rx_nav_check
	jand spr047, #1, rx_nav_foreign
rx_ack_addr:
	jand spr1c1, #4, rx_ack_ap
	jne32 spr047, [0x388], rx_nav_foreign
	jne spr049, [0x38c], rx_nav_foreign
	jmp rx_ack_source
rx_ack_ap:
	je [0x30e], #0, rx_nav_foreign
	jg [0x30e], #8, rx_nav_foreign
	jne32 spr047, [0x308], rx_nav_foreign
	; Clear just the BSS index nibble in the last MAC octet.
	orx 3,8, #0, spr049, r46
	jne r46, [0x30c], rx_nav_foreign
	srx 3,8, spr049, #0, r46
	sr r46, #1, r47
	add #0x1b4, r47, p9
	; The host uses a nonzero SSID length byte for each active BSS.
	jand r46, #1, rx_ack_ap_odd
	jzx 7,0, [0,p9], #0, rx_ack_return
	jmp rx_ack_source
rx_ack_ap_odd:
	jzx 7,8, [0,p9], #0, rx_ack_return
rx_ack_source:
	je r45, #20, rx_short_control
	and spr041, #0xff, r4
	je r4, #0x84, rx_ba_bar
	jl r45, #28, rx_ack_return
	and r4, #0x0c, r5
	je r5, #0, rx_ack_normal
	jne r5, #8, rx_ack_return
	jzx 0,7, r4, #0, rx_ack_normal
	jl r45, #30, rx_ack_return
	jand spr044, #0x60, rx_ack_return
	je r52, #0, rx_ack_normal
	; An EOF-marked VHT/HE single MPDU takes a normal ACK.
	jne r1, #0, rx_ack_normal
	jne r4, #0x88, rx_ack_return
	; Keep frames with a hardware receive error out of the BA window.
	jand r16, #0x10, rx_ack_return
	jand spr043, #15, rx_ack_return
	and spr044, #15, r4
	sl r4, #12, r4
	or r4, #4, r4
	mov spr043, r5
	jmp rx_ba_lookup
rx_ack_normal:
	jne r0, #0, rx_ack_return
	je r52, #0, rx_ack_single
	je r1, #0, rx_ack_return
	add [BA_SINGLE], #1, [BA_SINGLE]
rx_ack_single:
	mov #1, r0
	ret

; Limit CTS to unwrapped legacy RTS at basic control rates. The host
; does not publish an arbitrary per-BSS basic-rate mask to the PSM.
rx_short_control:
	and spr041, #0xff, r4
	je r4, #0xa4, rx_ack_single
	jne r0, #0, rx_ack_return
	jand spr047, #1, rx_ack_return
	; Compare through GPRs. The receive SPRs share one read port.
	mov spr04a, r46
	or spr04b, r46, r46
	or spr04c, r46, r46
	je r46, #0, rx_ack_return
	add32 spr04a, #0, r46
	jne32 spr047, r46, rx_rts_peer
	mov spr04c, r46
	je spr049, r46, rx_ack_return
rx_rts_peer:
	jand spr1c1, #4, rx_rts_local
	; For a STA, accept only the AP configured by brcmax_bssid_set.
	jne32 spr04a, [0x456], rx_ack_return
	jne spr04c, [0x45a], rx_ack_return
rx_rts_local:
	add [RTS_LOCAL], #1, [RTS_LOCAL]
	jnzx 0,15, spr042, #0, rx_ack_return
	jand spr121, #1, rx_rts_busy
	jand spr181, #15, rx_rts_busy
	je r41, #1, rx_rts_ofdm
	jne r41, #0, rx_ack_return
	jnzx 0,14, [0x8c], #0, rx_ack_return
	srx 7,0, spr05d, #0, r46
	jne r46, #10, rx_ack_return
	; CCK 1 Mbit/s, long preamble, 10 us SIFS.
	mov #314, r62
	jmp rx_rts_duration
rx_rts_ofdm:
	; SIFS plus CTS airtime for 14 bytes at 6, 12 or 24 Mbit/s.
	and spr05d, #15, r5
	mov #60, r62
	je r5, #11, rx_rts_duration
	mov #48, r62
	je r5, #10, rx_rts_duration
	mov #44, r62
	jne r5, #9, rx_ack_return
rx_rts_duration:
	; A peer can reserve less time than the CTS itself takes.
	; Never let a short Duration wrap into a long reservation.
	je spr042, #0, rx_ack_return
	mov #0, r4
	jle spr042, r62, rx_cts_ready
	sub spr042, r62, r4
rx_cts_ready:
	; Keep the RTS sender across RX FIFO release and TX context selection.
	mov spr04a, r8
	mov spr04b, r9
	mov spr04c, r10
	mov #3, r0
	ret
rx_rts_busy:
	add [CTS_BUSY], #1, [CTS_BUSY]
	ret

rx_ba_bar:
	jne r0, #0, rx_ack_return
	jne r45, #24, rx_ack_return
	mov #8, spr062
	or spr062, #0, #0
	mov spr063, r4
	srx 11,0, r4, #0, r6
	jne r6, #4, rx_ack_return
	mov #9, spr062
	or spr062, #0, #0
	mov spr063, r5
	jand r5, #15, rx_ack_return
	add [BA_BAR], #1, [BA_BAR]

; Slot [0..7] bitmap, [8] newest group, [9] TID and generation,
; [10..12] peer, [13..15] local address. r2 = SSC, r3 = BA control.
rx_ba_lookup:
	je r0, #0, rx_ba_first
	jne r4, r3, rx_ack_return
	jne [9,p5], r14, rx_ack_return
	jne spr04a, [10,p5], rx_ack_return
	jne spr04b, [11,p5], rx_ack_return
	jne spr04c, [12,p5], rx_ack_return
	jne spr047, [13,p5], rx_ack_return
	jne spr048, [14,p5], rx_ack_return
	jne spr049, [15,p5], rx_ack_return
	jmp rx_ba_data
rx_ba_first:
	mov r4, r3
	movi #BA_CACHE_WORD, p5
	movi #BA_STATE_WORD, p8
	mov #16, r15
rx_ba_find:
	mov [9,p5], r14
	je r14, #0, rx_ba_next
	xor r14, r3, r6
	jnzx 3,12, r6, #0, rx_ba_next
	jne spr04a, [10,p5], rx_ba_next
	jne spr04b, [11,p5], rx_ba_next
	jne spr04c, [12,p5], rx_ba_next
	jne spr047, [13,p5], rx_ba_next
	jne spr048, [14,p5], rx_ba_next
	jne spr049, [15,p5], rx_ba_next
	je [9,p5], r14, rx_ba_match
rx_ba_next:
	add p5, #16, p5
	add p8, #1, p8
	sub r15, #1, r15
	jne r15, #0, rx_ba_find
	add [BA_MISS], #1, [BA_MISS]
	ret
rx_ba_match:
	mov p5, r15
	; Host writes initial SSC, PSM echoes the cookie after resetting state.
	je [16,p8], r14, rx_ba_live
	add32 #0, #0, [0,p5]
	add32 #0, #0, [2,p5]
	add32 #0, #0, [4,p5]
	add32 #0, #0, [6,p5]
	mov [0,p8], r6
	mov r6, [32,p8]
	nand r6, #0xff, [8,p5]
	mov r14, [16,p8]
rx_ba_live:
	mov r5, r2
	and spr041, #0xff, r6
	jne r6, #0x84, rx_ba_data
	; A BAR cannot move the receive window backwards.
	sub r5, [32,p8], r6
	jzx 0,15, r6, #0, rx_ba_bar_advance
	mov [32,p8], r2
	jmp rx_ba_pending
rx_ba_bar_advance:
	mov r5, [32,p8]
	jmp rx_ba_group
rx_ba_data:
	sub r5, [32,p8], r6
	jnzx 0,15, r6, #0, rx_ack_return
	jl r6, #1024, rx_ba_group
	sub r5, #1008, [32,p8]
rx_ba_group:
	nand r5, #0xff, r6
	sub r6, [8,p5], r7
	je r7, #0, rx_ba_record
	jls r7, #0, rx_ba_older
	sr r7, #8, r7
	jl r7, #8, rx_ba_advance
	add32 #0, #0, [0,p5]
	add32 #0, #0, [2,p5]
	add32 #0, #0, [4,p5]
	add32 #0, #0, [6,p5]
	mov r6, [8,p5]
	jmp rx_ba_record
rx_ba_advance:
	add [8,p5], #256, r6
	mov r6, [8,p5]
	srx 2,8, r6, #0, r6
	add p5, r6, p10
	mov #0, [0,p10]
	sub r7, #1, r7
	jne r7, #0, rx_ba_advance
	jmp rx_ba_record
rx_ba_older:
	sub #0, r7, r7
	sr r7, #8, r7
	jge r7, #8, rx_ack_return
rx_ba_record:
	and spr041, #0xff, r6
	je r6, #0x84, rx_ba_pending
	srx 2,8, r5, #0, r6
	add p5, r6, p10
	srx 3,4, r5, #0, r7
	sl #1, r7, r7
	or [0,p10], r7, [0,p10]
	add [BA_DATA], #1, [BA_DATA]
rx_ba_pending:
	mov #2, r0
	ret

; Gather four bitmap words at the request's SSN. Shift together parts
; of adjacent groups. Groups beyond the newest one must read as zero.
rx_ba_word:
	mov #0, r9
	sub [8,p5], r6, r8
	sr r8, #8, r8
	jge r8, #8, rx_ba_word_done
	srx 2,8, r6, #0, r8
	add p5, r8, p10
	mov [0,p10], r9
rx_ba_word_done:
	add r6, #256, r6
	ret

rx_ba_template:
	mov r2, [BA_SSN]
	mov r3, [BA_CTRL]
	nand r2, #0xff, r6
	srx 3,4, r2, #0, r7
	sub #16, r7, r10
	movi #0x1e58, p10
	mov p10, r11
	mov #4, r12
	call rx_ba_word
rx_ba_shift:
	sr r9, r7, r13
	call rx_ba_word
	je r7, #0, rx_ba_aligned
	sl r9, r10, r8
	or r13, r8, r13
rx_ba_aligned:
	mov r11, p10
	mov r13, [0,p10]
	add r11, #1, r11
	sub r12, #1, r12
	jne r12, #0, rx_ba_shift

	; Template RAM below 0x200 is outside the beacon area.
	mov #BA_TEMPLATE, r8
	mov #0x94, spr370
	mov #0, spr371
	call rx_ba_pair
	add32 [10,p5], #0, spr370
	call rx_ba_pair
	add32 [12,p5], #0, spr370
	call rx_ba_pair
	add32 [14,p5], #0, spr370
	call rx_ba_pair
	mov r3, spr370
	mov r2, spr371
	call rx_ba_pair
	add32 [BA_MAP], #0, spr370
	call rx_ba_pair
	add32 [0x3cb4], #0, spr370
rx_ba_pair:
	je r0, #0, rx_ack_return
	or r8, #1, spr372
	add r8, #4, r8
rx_ba_ready:
	jnand spr372, #1, rx_ack_return
	sub spr199, r59, r9
	jl r9, #12, rx_ba_ready
	add [BA_TIMEOUT], #1, [BA_TIMEOUT]
	mov #0, r0
	ret

rx_ack_reply:
	mov spr199, r59
	jne r0, #2, rx_ack_prepare
	jne [9,p5], r14, rx_ack_return
	call rx_ba_template
	je r0, #0, rx_ack_return
	jne [9,p5], r14, rx_ack_return
rx_ack_prepare:
	je r0, #3, rx_reply_prepare
	add [RX_ACK_START], #1, [RX_ACK_START]
rx_reply_prepare:
	movi #0xff00, spr1d8
	mov #0x14, spr320
	srx 2,8, [0x8c], #0, r46
	sl r46, #2, spr322
	mov #1, spr323
	; Use the active AP's beacon antenna mask for control responses.
	jnand spr1c1, #4, rx_antenna_ready
	jne [0xd0], #3, rx_antenna_ready
	mov #3, spr323
rx_antenna_ready:
	add32 #0, #0, spr324
	movi #0x0a0a, spr327
	mov spr327, spr328
	mov #1, spr329
	add32 #0, #0, spr32a
	mov #0, spr330
	je r0, #2, rx_ba_rate
	mov #14, spr32c
	je r0, #3, rx_cts_rate
	jne r41, #0, rx_ack_ofdm
	movi #0x0a40, spr321
	movi #0x040a, spr32e
	mov #112, spr32f
	mov #320, r62
	jmp rx_ack_arm
rx_ack_ofdm:
	mov #0x1c0, r6
	jmp rx_ofdm_select
rx_cts_rate:
	jne r41, #0, rx_cts_ofdm
	movi #0x0a40, spr321
	movi #0x040a, spr32e
	mov #112, spr32f
	jmp rx_ack_arm
rx_cts_ofdm:
	orx 3,8, r5, #0x41, spr321
	or r5, #0x1c0, spr32e
	mov #0, spr32f
	jmp rx_ack_arm
rx_ba_rate:
	mov #32, spr32c
	je r41, #0, rx_ba_cck
	movi #0x400, r6
rx_ofdm_select:
	; Non-HT reference rates for single-user MCS, independent of NSS.
	; For legacy control frames keep the basic 6 Mbit/s fallback.
	mov #11, r5
	jl r41, #2, rx_ofdm_reply
	and spr05d, #7, r46
	je r41, #2, rx_ofdm_mcs
	srx 3,12, spr05e, #0, r46
	je r41, #3, rx_ofdm_mcs
	srx 3,3, spr05d, #0, r46
rx_ofdm_mcs:
	je r46, #0, rx_ofdm_reply
	mov #10, r5
	je r46, #1, rx_ofdm_reply
	mov #14, r5
	je r46, #2, rx_ofdm_reply
	mov #9, r5
	je r46, #3, rx_ofdm_reply
	mov #13, r5
	je r46, #4, rx_ofdm_reply
	mov #8, r5
	je r46, #5, rx_ofdm_reply
	mov #12, r5
rx_ofdm_reply:
	orx 3,8, r5, #0x41, spr321
	or r6, r5, spr32e
	mov #0, spr32f
	; Wait for TX completion after the shortest possible response.
	mov #24, r62
	jmp rx_ack_arm
rx_ba_cck:
	movi #0x0a40, spr321
	movi #0x040a, spr32e
	mov #256, spr32f
	mov #460, r62
rx_ack_arm:
	mov #0, spr284
	mov #0, spr288
	mov #0x40, spr250
	jnext^ 0x88, rx_ack_clear_end
rx_ack_clear_end:
	jnext^ 0x09, rx_ack_start
rx_ack_start:
	movi #0x4001, spr280
rx_ack_request:
	jnext^ 0x88, rx_ack_feed, plain
	sub spr199, r59, r46
	jl r46, #45, rx_ack_request
	; A grant concurrent with withdrawal still owns TXE. Complete
	; that response before starting any further transmission.
	orx 0,0, #0, spr280, spr280
	mov spr280, r46
	jnext^ 0x88, rx_ack_feed, plain
	jne r0, #3, rx_ack_timeout_count
	add [CTS_TIMEOUT], #1, [CTS_TIMEOUT]
	jmp rx_ack_stop
rx_ack_timeout_count:
	add [RX_ACK_TIMEOUT], #1, [RX_ACK_TIMEOUT]
	jmp rx_ack_stop
rx_ack_feed:
	mov #0, [RF_WAITING]
	mov #0x81, r34
	call tx_phy_marker
	movi #0x0e00, spr1d8
	movi #0x8000, spr295
	mov #1, spr3b1
	mov #0x88, spr3b0
	mov #0, spr28a
	mov #0, spr2bb
	movi #0x1c00, spr283
	orx 0,0, #0, spr280, spr280
	movi #0xfe00, spr1d8
	je r0, #2, rx_ba_feed
	je r0, #3, rx_cts_feed
	mov #0, spr2ab
	mov #0xd4, spr2a9
	jmp rx_response_ra
rx_cts_feed:
	mov r4, spr2ab
	mov #0xc4, spr2a9
	mov r4, [CTS_DURATION]
	mov r8, spr2d2
	mov r9, spr2d3
	mov r10, spr2d4
	movi #0xffff, spr2aa
	jmp rx_response_substitute
rx_response_ra:
	movi #0xffff, spr2aa
	; Stale low bits in spr2cb leave the OFDM ACK undecodable.
	movi #0xffff, spr2cb
	add32 spr04a, #0, spr2d2
	mov spr04c, spr2d4
rx_response_substitute:
	; Substitute all five control header words and let TXE append the FCS.
	mov #0x1f, spr286
	mov #0x62, spr283
	mov #0, spr3a0
	mov #10, spr3a1
	jmp rx_ack_send
rx_ba_feed:
	mov #0, spr286
	mov #0x62, spr283
	mov #BA_TEMPLATE, spr3a0
	mov #28, spr3a1
rx_ack_send:
	mov #0, spr39e
	movi #0x600, spr39d
	movi #0x8000, spr39c
	movi #0x8070, spr39b
	mov #1, spr288
	mov #0x10, spr250
	mov spr199, r60
rx_ack_wait:
	sub spr199, r60, r46
	jl r46, r62, rx_ack_wait
	jnext^ 0x09, rx_ack_done, plain
	jl r46, #500, rx_ack_wait
	jmp rx_ack_phy
rx_ack_done:
	jne r0, #3, rx_ack_or_ba
	add [CTS_SENT], #1, [CTS_SENT]
	jmp rx_ack_phy
rx_ack_or_ba:
	jne r0, #2, rx_ack_count
	add [BA_SENT], #1, [BA_SENT]
	jmp rx_ack_phy
rx_ack_count:
	add [RX_ACK_SENT], #1, [RX_ACK_SENT]
	jne r45, #20, rx_ack_phy
	add [PS_POLL_RX], #1, [PS_POLL_RX]
	mov spr042, [PS_POLL_AID]
rx_ack_phy:
	mov #1, r34
	call tx_phy_marker
rx_ack_stop:
	orx 0,0, #0, spr280, spr280
	mov #0, spr286
	mov #0, spr250
	movi #0xff00, spr1d8
rx_nav_short:
rx_nav_check:
	; Do not set NAV from frames addressed to our own MAC / BSS.
	jand spr047, #1, rx_nav_foreign
	jand spr1c1, #4, rx_nav_check_ap
	jne32 spr047, [0x388], rx_nav_foreign
	jne spr049, [0x38c], rx_nav_foreign
	ret
rx_nav_check_ap:
	je [0x30e], #0, rx_nav_foreign
	jg [0x30e], #8, rx_nav_foreign
	jne32 spr047, [0x308], rx_nav_foreign
	orx 3,8, #0, spr049, r46
	jne r46, [0x30c], rx_nav_foreign
	ret
rx_nav_foreign:
	; Update hardware NAV from intact foreign frames with Duration/ID bit 15 clear.
	jnzx 0,15, spr042, #0, rx_ack_return
	orx 14,0, spr042, #0, r46
	je r46, #0, rx_nav_zero
	mov r46, spr126
	orx 2,11, #2, spr120, spr120
	and spr041, #0xff, r47
	jne r47, #0xb4, rx_nav_counted
	orx 0,13, #1, spr120, spr120
rx_nav_counted:
	add [NAV_LOADED], #1, [NAV_LOADED]
	ret
rx_nav_zero:
	and spr041, #0xf0, r47
	jne r47, #0xe0, rx_nav_cfend2
	jmp rx_nav_clear
rx_nav_cfend2:
	jne r47, #0xf0, rx_ack_return
rx_nav_clear:
	and spr041, #0x0f, r47
	jne r47, #4, rx_ack_return
	mov #0, spr123
	mov #0, spr122
	ret
rx_ack_return:
	ret

; The PHY TX-active marker accompanies the MAC transmit events.
tx_phy_marker:
	mov spr199, r60
tx_phy_wait:
	jzx 0,15, spr0c2, #0, tx_phy_write
	sub spr199, r60, r46
	jl r46, #16, tx_phy_wait
	ret
tx_phy_write:
	mov r34, spr0c1
	movi #0x87ce, r33
	.raw 0x902, 0x2f21, 0x3020, 0x20c2
	add [0x3f9e], #1, [0x3f9e]
	ret

; r19 = driver slot (0..3, 5..35). Require a matching SKL metadata word.
ccmp_slot:
	mov [M_SKL_BASE], r18
	movi #0xbac, r30
	jne r18, r30, ccmp_slot_miss
	add r18, r19, p5
	sl r19, #5, r18
	or r18, #5, r18
	mov [0,p5], r30
	jne r18, r30, ccmp_slot_miss
	mov #1, r30
	ret
ccmp_slot_miss:
	mov #0, r30
	ret

; Slot stride is 32 bytes. WEP_HWKEY_ADDR uses 8-byte units.
ccmp_select:
	sl r19, #2, spr258
	add spr258, #2, spr25a
	orx 1,12, #1, spr254, spr254
	or spr254, #0, #0
	ret

; TXD length includes the MIC and FCS. AQM input length omits both.
; The MAC remains enabled until the transaction completes or is aborted.
tx_ccmp_validate:
	jzx 0,14, [40,p14], #0, tx_ccmp_stop
	and [40,p14], #0xff, r46
	je r46, #8, tx_ccmp_legacy
	jne r46, #0x88, tx_ccmp_stop
	jne r58, #26, tx_ccmp_stop
	jmp tx_ccmp_length
tx_ccmp_legacy:
	jne r58, #24, tx_ccmp_stop
tx_ccmp_length:
	add r57, #8, r57
	jg r57, #1992, tx_ccmp_stop
	add r58, #20, r46
	jl r57, r46, tx_ccmp_stop
	jne r57, [31,p14], tx_ccmp_stop
	and [35,p14], #0xff, r46
	sl r46, #8, spr234
	or spr234, #0, #0
	srx 6,5, [2,p20], #0, r19
	je r46, #63, tx_ccmp_group
	je r46, #0, tx_ccmp_stop
	jge r46, #32, tx_ccmp_stop
	jnzx 0,0, [42,p14], #0, tx_ccmp_stop
	add r46, #4, r46
	jne r46, r19, tx_ccmp_stop
	mov #0, r46
	jmp tx_ccmp_id
tx_ccmp_group:
	; Only the primary AP installs a group key.
	jzx 0,0, [42,p14], #0, tx_ccmp_stop
	add32 [45,p14], #0, r46
	jne32 r46, [0x388], tx_ccmp_stop
	mov [47,p14], r46
	jne r46, [0x38c], tx_ccmp_stop
	jge r19, #4, tx_ccmp_stop
	mov r19, r46
tx_ccmp_id:
	; Match ExtIV and the on-air key ID, including during GTK changes.
	sl r46, #6, r46
	or r46, #0x20, r46
	srx 7,8, [53,p14], #0, r47
	je r58, #24, tx_ccmp_iv
	srx 7,8, [54,p14], #0, r47
tx_ccmp_iv:
	jne r46, r47, tx_ccmp_stop
	srx 12,0, [2,p20], #0, r46
	sl r19, #5, r47
	or r47, #5, r47
	jne r46, r47, tx_ccmp_stop
	call ccmp_slot
	jne r30, #1, tx_ccmp_stop
	movi #0x808, r46
	mov [CCMP_BMC], r47
	jne r46, r47, tx_ccmp_stop
	jmp tx_validated

; Require the engine, header, lengths and BMC controls to match before
; submitting a hardware-protected MPDU. Never retry in clear mode.
tx_ccmp_ready:
	orx 4,3, #8, spr39c, spr39c
	jzx 0,5, [25,p14], #0, tx_ccmp_fault
	jzx 0,14, [40,p14], #0, tx_ccmp_fault
	jne spr250, #0x15, tx_ccmp_fault
	jne spr252, r58, tx_ccmp_fault
	jnzx 1,12, spr254, #0, tx_ccmp_fault
	sl r19, #2, r46
	jne spr258, r46, tx_ccmp_fault
	; TX auto-length exposes the last committed BMC length until
	; submission. The current length must match BMC and AQM below.
	orx 0,15, #1, r18, r46
	mov spr253, r47
	je r47, r46, tx_one_tail_ok
	je [TX_AIR_RESYNC], #0, tx_ccmp_fault
	jzx 0,15, r47, #0, tx_ccmp_fault
tx_one_tail_ok:
	mov #0, [TX_AIR_RESYNC]
	mov spr39f, r47
	jne r47, r57, tx_ccmp_fault
	mov spr427, r47
	jne r47, r57, tx_ccmp_fault
	orx 5,8, r58, #16, r46
	mov spr415, r47
	jne r47, r46, tx_ccmp_fault
	movi #0x8040, r46
	orx 5,8, r58, r46, r46
	mov spr39c, r47
	jne r47, r46, tx_ccmp_fault
	add [CCMP_TX_SENT], #1, [CCMP_TX_SENT]
	jmp tx_bmc_commit
; AQM and the BMC command must agree on each new length. In TX
; auto mode the engine reports the active length, potentially behind
; several queued commands. Track the issued lengths in FIFO order.
tx_ag_ccmp_guard:
	mov #3, [CCMP_AG_STAGE]
	jne [TX_EPOCH_ABI], #0x101, tx_ccmp_fault
	and [25,p14], #0xe0, r46
	jne r46, #0xe0, tx_ccmp_fault
	jzx 0,14, [40,p14], #0, tx_ccmp_fault
	jne r58, #26, tx_ccmp_fault
	jl spr427, #46, tx_ccmp_fault
	mov #4, [CCMP_AG_STAGE]
	; Auto mode can briefly reassert the start bit at an MPDU boundary.
	; Never submit until the engine again reports the exact ready value.
	mov #8, r46
tx_ag_wait_ccmp:
	mov spr250, r47
	je r47, #0x15, tx_ag_engine_ready
	jne r47, #0x115, tx_ccmp_fault
	add [CCMP_AG_RECHECK], #1, [CCMP_AG_RECHECK]
	sub r46, #1, r46
	jne r46, #0, tx_ag_wait_ccmp
	jmp tx_ccmp_fault
tx_ag_engine_ready:
	jne spr252, r58, tx_ccmp_fault
	jnzx 1,12, spr254, #0, tx_ccmp_fault
	sl r19, #2, r46
	jne spr258, r46, tx_ccmp_fault
	mov #5, [CCMP_AG_STAGE]
	mov spr253, r47
	jne r24, #0, tx_ag_active_len
	; Before the first command this is still the previous PPDU's tail.
tx_ag_tail:
	orx 0,15, #1, r18, r46
	je r47, r46, tx_ag_tail_ok
	; After a reset the engine still shows the MPDU it was stopped at.
	je [TX_AIR_RESYNC], #0, tx_ccmp_fault
	jzx 0,15, r47, #0, tx_ccmp_fault
tx_ag_tail_ok:
	mov #0, [TX_AIR_RESYNC]
	mov #0, r30
	jmp tx_ag_length_ok
tx_ag_active_len:
	jzx 0,15, r47, #0, tx_ag_bad_len
	; At most eight slots. Never look before this PPDU, behind the
	; observed active command, or beyond the last submitted one.
	sub r24, r30, r46
	jle r46, #8, tx_ag_match_len
	sub r24, #8, r30
tx_ag_match_len:
	movi #CCMP_LEN_WORD, p8
	orx 2,0, r30, p8, p8
	je r47, [0,p8], tx_ag_length_ok
	add r30, #1, r30
	jl r30, r24, tx_ag_match_len
tx_ag_bad_len:
	mov r47, [0x3db0]
	mov r24, [0x3db2]
	jmp tx_ccmp_fault
tx_ag_length_ok:
	mov #6, [CCMP_AG_STAGE]
	mov spr427, r46
	jne spr39f, r46, tx_ccmp_fault
	movi #CCMP_LEN_WORD, p8
	orx 2,0, r24, p8, p8
	orx 0,15, #1, r46, [0,p8]
	orx 5,8, r58, #16, r46
	jne spr415, r46, tx_ccmp_fault
	mov #7, [CCMP_AG_STAGE]
	jg spr2bb, #7, tx_ccmp_fault
	or r63, #0x40, r46
	or r46, spr2bb, r46
	jne spr39c, r46, tx_ccmp_fault
	mov #8, [CCMP_AG_STAGE]
	jne r24, #0, tx_ag_ccmp_commit
	add [CCMP_AG_PPDU], #1, [CCMP_AG_PPDU]
	je r20, #1, tx_ag_ccmp_commit
	add [CCMP_AG_MULTI], #1, [CCMP_AG_MULTI]
tx_ag_ccmp_commit:
	add [CCMP_AG_MPDU], #1, [CCMP_AG_MPDU]
	add [CCMP_TX_SENT], #1, [CCMP_TX_SENT]
	mov #1, [CCMP_AG_BUSY]
	jmp tx_ag_crypto_ready
tx_ccmp_fault:
	add [CCMP_TX_ERROR], #1, [CCMP_TX_ERROR]
	jmp tx_legacy_fault
tx_ccmp_stop:
	add [CCMP_TX_STOP], #1, [CCMP_TX_STOP]
	mov #1, [TX_BLOCKED]
	mov #0, [TX_ATTEMPTS]
	jmp main
