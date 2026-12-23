# Open-source microcode for Broadcom D11 rev 130

Open-source firmware written from scratch for both MAC cores of Broadcom
D11 rev 130 (802.11ax):
- `src/psm.S` — main PSM (2763 insns, 22104 B)
- `src/psmx.S` — PSMx (81 insns, 648 B)
- `tools/psmasm.py` — assembler / disassembler
- `tests/` — simulator unit tests

Tested on ASUS RT-AX56U (BCM6755 / BCM47622, 2.4 + 5 GHz 2x2) with the
`brcmax` mac80211 driver. Replaces both Broadcom ucode blobs completely.
PHY/radio tables, initvals and SMC are not part of this repo.

Works: monitor (with STS RSSI), AP/MBSS (up to 8 BSS), STA, CCK/OFDM/HT/VHT80/HE-SU,
TX+RX A-MPDU (up to 64), Block ACK + retries, HW CCMP (WPA2/WPA3-PMF), WMM,
DTIM multicast, STA PS-Poll, RTS/CTS, NAV, TX fault recovery, DFS CAC.
No MU-MIMO, UL-OFDMA or beamforming.

## Build & test

Needs Python 3 only.

```sh
make          # builds build/psm.bin and build/psmx.bin
make test     # runs all 17 tests + SHM/SPR source checks
make sha256   # reproducible checksums
```

## Docs

- `docs/isa.md` — instruction set and operand encoding
- `docs/signals.md` — jump conditions (`jext`/`jnext`), polarity, EOI, IRQ
- `docs/sprs.md` — all SPRs used by the firmware
- `docs/architecture.md` — RX/TX/beacon flow, PSMx role, SHM map

## License

GPL-2.0-only (`LICENSE`).
