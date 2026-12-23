#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-only
"""Run all unit tests for src/psm.S, src/psmx.S and tools/psmasm.py."""
from pathlib import Path
import subprocess
import sys

TESTS = Path(__file__).resolve().parent
ROOT = TESTS.parent

failed = 0
for test in sorted(TESTS.glob('test_*.py')):
    cmd = [sys.executable, '-B', str(test)]
    res = subprocess.run(cmd, cwd=TESTS)
    if res.returncode != 0:
        print(f'FAIL: {test.name}', file=sys.stderr)
        failed += 1

# Also check src/psmx.S for SHM/SPR source conflicts.
res = subprocess.run([sys.executable, '-B', str(TESTS / 'test_sources.py'),
                      str(ROOT / 'src/psmx.S')], cwd=TESTS)
if res.returncode != 0:
    print('FAIL: test_sources.py src/psmx.S', file=sys.stderr)
    failed += 1

if failed:
    sys.exit(1)
print('All tests passed.')
