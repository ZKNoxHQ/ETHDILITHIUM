#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compile the delivered ML-DSA-65 hint decoder and check a scalar oracle."""
from collections import Counter
from pathlib import Path
import random
import re
import subprocess

from eth_abi import encode
from eth_utils import keccak
import pyrevm


def oracle(sig):
    start, masks = 0, []
    for end in sig[55:]:
        if not start <= end <= 55:
            return False, []
        if any(sig[i] <= sig[i-1] for i in range(start+1, end)):
            return False, []
        masks.append(sum(1 << x for x in sig[start:end]))
        start = end
    return (False, []) if any(sig[start:55]) else (True, masks)


def cases():
    rng = random.Random(165)
    # Isolate all 56 possible row lengths in every position.
    for pos in range(6):
        for n in range(56):
            row = sorted(rng.sample(range(256), n))
            sig = bytes(row + [0]*(55-n) + [0]*pos + [n]*(6-pos))
            yield sig
            for i in range(6):
                yield sig[:55+i] + bytes([rng.randrange(256)]) + sig[56+i:]
            for i in range(1, n):
                yield sig[:i-1] + sig[i:i+1] + sig[i-1:i] + sig[i+1:]
    # Six complete rows and a one-bit mutation of every generated example.
    for _ in range(5000):
        ends = sorted(rng.choices(range(56), k=6))
        data = bytes(x for a, b in zip([0]+ends, ends) for x in sorted(rng.sample(range(256), b-a)))
        sig = data + bytes(55-ends[-1]) + bytes(ends)
        yield sig
        pos = rng.randrange(61)
        yield sig[:pos] + bytes([sig[pos] ^ (1 << rng.randrange(8))]) + sig[pos+1:]


def compile_decoder():
    path = Path(__file__).resolve().parents[1] / "src/ZKNOX_dilithium65_core_dot.sol"
    source = path.read_text()
    core = source[source.index("function _parseHintCalldata65("):].split("\n}\n", 2)
    core = "\n}\n".join(core[:2]) + "\n}"
    src = "// SPDX-License-Identifier: MIT\npragma solidity ^0.8.25;\n" + core + """
contract T {
    function hint(bytes calldata h) external pure returns(bool, uint256[6] memory) {
        return _parseHintCalldata65(h[32:]);
    }
}
"""
    result = subprocess.check_output(
        ["solc", "--via-ir", "--optimize", "--optimize-runs", "1000000",
         "--evm-version", "osaka", "--bin-runtime", "-"],
        text=True, input=src,
    )
    return bytes.fromhex(result.strip().splitlines()[-1])


def main():
    if not __debug__:
        raise RuntimeError("Run without -O to keep the arithmetic checks enabled")
    evm = pyrevm.EVM(spec_id="CANCUN")
    address = "0x" + "22"*20
    evm.insert_account_info(address, pyrevm.AccountInfo(code=compile_decoder()))
    fused = "0x" + "33"*20
    source = (Path(__file__).resolve().parents[1] / "src/ZKNOX_fused65.sol").read_text()
    raw = re.search(r'FUSED65_CODE\s*=\s*hex"([a-f0-9]+)"', source)
    evm.insert_account_info(fused, pyrevm.AccountInfo(code=bytes.fromhex(raw.group(1))))
    selector = keccak(text="hint(bytes)")[:4]
    trials = Counter()
    for sig in cases():
        valid, masks = oracle(sig)
        # The first row may read 31 bytes before h. Exercise a nonzero
        # prefix by passing a longer byte slice to an inline harness.
        payload = selector + encode(["bytes"], [b"\xa5"*32 + sig])
        ret = evm.message_call("0x"+"11"*20, address, payload, gas=7_000_000, is_static=True)
        assert ret[:32] == int(valid).to_bytes(32, "big"), sig.hex()
        if valid:
            assert ret[32:] == b"".join(z.to_bytes(32, "big") for z in masks), sig.hex()
        frame = b"\xa5"*32 + sig
        result = evm.message_call("0x"+"11"*20, fused, frame, gas=7_000_000, is_static=True)
        assert result == (ret[32:] if valid else (1).to_bytes(32, "big")), sig.hex()
        trials[valid] += 1
    print(f"OK: {sum(trials.values())} hint encodings, {trials[True]} valid, {trials[False]} rejected")


if __name__ == "__main__":
    main()
