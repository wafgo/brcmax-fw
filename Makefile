# SPDX-License-Identifier: GPL-2.0-only
PYTHON ?= python3
ASM    := tools/psmasm.py
BUILD  := build

.PHONY: all test check clean sha256

all: $(BUILD)/psm.bin $(BUILD)/psmx.bin

$(BUILD):
	mkdir -p $(BUILD)

$(BUILD)/psm.bin: src/psm.S $(ASM) | $(BUILD)
	$(PYTHON) -B $(ASM) $< $@

$(BUILD)/psmx.bin: src/psmx.S $(ASM) | $(BUILD)
	$(PYTHON) -B $(ASM) $< $@

test: all
	$(PYTHON) -B tests/run_tests.py

check: test

sha256: all
	sha256sum $(BUILD)/psm.bin $(BUILD)/psmx.bin

clean:
	rm -rf $(BUILD)
