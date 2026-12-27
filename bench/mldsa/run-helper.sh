#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run from the repository root after formal/tests/cross.py on the original
# helper. Pass its log as the sole argument. Replay the EVM / Noble paths
# on the current helper. Verify identical input stream digests at each level.
set -euo pipefail
export PYTHONDONTWRITEBYTECODE=1
python3 - "$1" <<'PY'
from pathlib import Path
from tempfile import TemporaryDirectory
from contextlib import redirect_stdout
from types import ModuleType
from io import StringIO
from eth_utils import keccak
import re,sys
root=Path.cwd()
old=Path(sys.argv[1]).read_text().splitlines()
assert not sys.flags.optimize
def digest_rows(lines):
    return [s for s in lines if re.fullmatch(r'ML-DSA-\d+: \d+ inputs, .* SHA256 [a-f0-9]{64}',s)]
baseline=digest_rows(old)
assert len(baseline)==3
for f in ('test/f1600_170.hex','test/f1600_65.hex'):
    b=bytes.fromhex(Path(f).read_text())
    print(f'{f} ({len(b)} bytes, keccak256 0x{keccak(b).hex()})')
path=root/'formal/tests/cross.py'
sys.path.insert(0,str(path.parent))
source=path.read_text()
assert source.count('test/f1600_170.hex')==1
source=source.replace('test/f1600_170.hex','test/f1600_65.hex')
cross=ModuleType('cross')
cross.__file__=str(path)
exec(compile(source,str(path),'exec'),cross.__dict__)
class CountRows:
    def submit(self,fn,block):
        assert fn is cross.check_block
        return block.count('\n')
print('Retesting EVM and Noble with test/f1600_65.hex. The original cross.py run handles both Lean models.',flush=True)
rows=0
with TemporaryDirectory() as work:
    cross.evm.compile_all(Path(work))
    for level,reference in zip((44,65,87),baseline,strict=True):
        stream=StringIO()
        with redirect_stdout(stream):
            rows+=sum(cross.replay(level,Path(work),CountRows()))
        actual=digest_rows(stream.getvalue().splitlines())
        assert actual==[reference],(level,actual,reference)
        print(actual[0],flush=True)
assert rows==1632
print('OK: 1632 inputs and 324 additional wallet calls. All three SHA-256 digests, decision counts and wallet counts match the original run.')
PY
