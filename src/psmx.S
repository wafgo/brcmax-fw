; SPDX-License-Identifier: GPL-2.0-only
; Minimal standalone PSMx ucode for d11 rev 130 paired with src/psm.S.
; Handles cold start, core sync, suspend/resume, host MAC requests
; (D11_PSMX_MACREQ / SHMX 0x1c0..0x1c8), M_LINK_UPD (0xf6) and mailbox IRQs.

.equ DBGST_X, 0x00c		; 1 = cold, 2 = active, 3 = suspended
.equ M_LINK_UPD, 0x0f6		; written to 1 by brcmax after link writes
.equ M_MACREQ_ACK, 0x0e6	; completed host MAC requests
.equ M_MACREQ_CMD, 0x1c0	; bit 0 = req, bit 1 = DONE, bits 3:2 = flags
.equ M_MACREQ_TYPE, 0x1c2	; 0 = UPD, 7 = ADD
.equ M_MACREQ_NPARAM, 0x1c6
.equ M_MACREQ_PARAM_W, 0xe4	; SHMX word address of 0x1c8

; Diagnostic counters in upper SHMX (words 0x1f00..0x1f0a, byte 0x3e00..0x3e14).
.equ PSMX_MAIN_CNT, 0x3e00
.equ PSMX_SUSP_CNT, 0x3e02
.equ PSMX_RESUME_CNT, 0x3e04
.equ PSMX_MACREQ_CNT, 0x3e06
.equ PSMX_LINKUPD_CNT, 0x3e08
.equ PSMX_MBOX_CNT, 0x3e0a
.equ PSMX_OTHER_IRQ, 0x3e0c
.equ PSMX_MAGIC, 0x3e0e

	.org 0
vec:	or r33, #0, r33
	jzx 0,15, spr1e9, #0, cold
	jnext 0x92, vec_mbox, plain
vec_other:
	add [PSMX_OTHER_IRQ], #1, [PSMX_OTHER_IRQ]
vec_ret:
	.raw 0x805, 0x2f02, 0x2f00, 0
vec_mbox:
	mov #0xff, spr1d0
	add [PSMX_MBOX_CNT], #1, [PSMX_MBOX_CNT]
	jmp vec_ret

cold:	orx 0,8, #1, spr1f4, spr1f4
	mov #0, spr241
	mov #0, spr1e3
	mov #0, spr1e2
	; Clear 16 KiB SHMX on cold boot (unless warm-init bit 5 is set).
	jnzx 0,5, spr1c6, #0, cold_ready
	movi #0x1fff, p0
cold_clr:
	mov #0, [0,p0]
	sub p0, #1, p0
	jges p0, #0, cold_clr
cold_ready:
	mov #1, [DBGST_X]
	mov #1, [0x000]
	mov #1, [0x002]
	movi #0x5058, [PSMX_MAGIC]
	; Signal core readiness to the main PSM if it polls PSMCoreCtlStat.
	orx 0,5, #1, spr1f4, spr1f4

suspend:
	add [PSMX_SUSP_CNT], #1, [PSMX_SUSP_CNT]
	mov #3, [DBGST_X]
	mov #1, spr1c2
	orx 0,15, #0, spr1b0, spr1b0
	mov #0, spr2b0
susp_loop:
	jzx 0,8, spr1c6, #0, susp_check
	call handle_macreq
susp_check:
	jext^ 0x1c, susp_loop, plain

resume:
	add [PSMX_RESUME_CNT], #1, [PSMX_RESUME_CNT]
	mov #2, [DBGST_X]
	; Clear branch-condition latches cleanly before entering main loop.
	movi #0xffff, spr204
	movi #0xffff, spr205
	movi #0xffe9, spr206
	movi #0xffff, spr207
	movi #0xffff, spr21b
	mov #0, spr204
	mov #0, spr205
	mov #0, spr206
	mov #0, spr207
	mov #0, spr21b
	mov #0, spr2b0

main:	add [PSMX_MAIN_CNT], #1, [PSMX_MAIN_CNT]
	jnext^ 0x8c, m1
m1:	jnext^ 0x96, m2
m2:	jnext^ 0x9c, m3
m3:	jnext^ 0x9d, m4, plain
m4:	jext^ 0x1c, suspend, plain
	jzx 0,8, spr1c6, #0, m_link
	call handle_macreq
m_link:
	jne [M_LINK_UPD], #1, main
	mov #0, [M_LINK_UPD]
	add [PSMX_LINKUPD_CNT], #1, [PSMX_LINKUPD_CNT]
	jmp main

; Acknowledge host MAC requests (ADD / UPD / etc.) on D11_PSMX_MACREQ (spr1c6 b8).
handle_macreq:
	jzx 0,0, [M_MACREQ_CMD], #0, macreq_ack
	jne [M_MACREQ_TYPE], #7, macreq_mark
	; On ADD (type 7), clear bit 15 of link entry word 20 for each param.
	and [M_MACREQ_NPARAM], #0x1f, r46
	je r46, #0, macreq_mark
	jg r46, #16, macreq_cap
	jmp macreq_add_init
macreq_cap:
	mov #16, r46
macreq_add_init:
	mov #M_MACREQ_PARAM_W, p1
macreq_add_loop:
	sl [0,p1], #8, spr234
	or spr234, #0, #0
	orx 0,15, #0, [20,p20], [20,p20]
	add p1, #1, p1
	sub r46, #1, r46
	jne r46, #0, macreq_add_loop
macreq_mark:
	jne [M_MACREQ_TYPE], #1, macreq_set_upd
	jmp macreq_ack
macreq_set_upd:
	mov #2, [M_LINK_UPD]
macreq_ack:
	nand [M_MACREQ_CMD], #0xd, r46
	or r46, #2, [M_MACREQ_CMD]
	mov #0, spr1c6
	orx 0,8, #1, spr1c6, spr1c6
	mov #0, spr1c3
	orx 0,11, #1, spr1c3, spr1c3
	add [M_MACREQ_ACK], #1, [M_MACREQ_ACK]
	add [PSMX_MACREQ_CNT], #1, [PSMX_MACREQ_CNT]
	ret
