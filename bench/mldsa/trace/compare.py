# SPDX-License-Identifier: MIT
"""Observe the pinned Noble verifier and compare its intermediates to EVM execution.

Run from the repository root with `python bench/mldsa/trace/compare.py`.
Use --count 1 for a quick run. No debug entry points are added to the verifiers.
"""
import os
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import struct
from subprocess import PIPE, Popen, run
from tempfile import TemporaryDirectory

from eth_abi import encode, decode
from eth_utils import keccak
import pyrevm


HERE = Path(__file__).resolve().parent
Q = 8380417
B = 1 << 64
ERROR = 128 * Q + 1
PARAMS = {44: (4, 4, 32), 65: (6, 5, 48), 87: (8, 7, 64)}
unhex = bytes.fromhex


def addr(i):
    return "0x" + format(i, "040x")


def bytecode(work, contract, ext="bin"):
    return bytes.fromhex((work / "compiled" / (contract + "." + ext)).read_text())


def build(work):
    for directory in ("src", "lib"):
        shutil.copytree(directory, work / directory)
    files = []
    for level, (rows, _, size) in PARAMS.items():
        template = (HERE / "Trace.sol.in").read_text()
        template = template.replace("LEVEL", str(level)).replace("SUFFIX", "" if level == 44 else str(level))
        template = template.replace("ROWS", str(rows)).replace("CHALLENGE", str(size))
        template = template.replace("DRAWFILE", "dilithium65" if level == 65 else "draw4487")
        name = f"Trace{level}.sol"
        (work / name).write_text(template)
        files.append(name)
    run(["solc", "--via-ir", "--optimize", "--optimize-runs", "1000000", "--evm-version", "osaka",
         "--bin", "--bin-runtime", "-o", "compiled", "InterfaceVerifier/=lib/InterfaceVerifier/src/",
         "forge-std/=lib/forge-std/src/", "sstore2/=lib/sstore2/contracts/", *files],
        check=True, cwd=work)


def call_sig(name, types, args):
    return keccak(text=name + "(" + ",".join(types) + ")")[:4] + encode(types, args)


def residual_probe(code, level):
    """Expose the matrix residual before the fused first inverse butterflies.

    At each of the 64 accumulator boundaries, clone the even and odd
    stack values into unused memory above 0x1000. Require exact instruction
    matches. Run only this straight-line prefix, so no JUMP offsets change.
    The original code is run separately for each complete packed row.
    """
    if level == 87:
        # [q, odd, even] just before reserving another q and adding.
        marker = bytes.fromhex("8682820188818b0206")
        even, odd = 0x80, 0x81
    else:
        # [q, even, q, odd] just before the difference.
        marker = bytes.fromhex("80838b01039201")
        even, odd = 0x82, 0x80
    probe = bytearray()
    groups = 0
    pc = 0
    while pc < len(code):
        op = code[pc]
        assert op not in (0x51, 0x56, 0x57, 0x5B, 0x59, 0xF3), (pc, op)
        if code.startswith(marker, pc):
            # DUPn, PUSH2 dst, MSTORE. The stack is unchanged.
            target = 4096 + (63 - groups) * 64
            for dup, off in ((even, target), (odd, target + 32)):
                probe.extend([dup, 0x61, off >> 8, off & 255, 0x52])
            groups += 1
            if groups == 64:
                probe += bytes.fromhex("611000611000f3")
                break
        end = pc + 1 + (op - 0x5F if 0x60 <= op <= 0x7F else 0)
        probe += code[pc:end]
        pc = end
    assert groups == 64 and len(probe) <= 24576
    return bytes(probe)


def unpack_words(raw, bits):
    size = bits // 8
    for i in range(0, len(raw), 32):
        for j in range(i + 32 - size, i - 1, -size):
            yield int.from_bytes(raw[j:j + size], "big")


def word(i):
    return i.to_bytes(32, "big")


def split_poly(values):
    parts = []
    for i in range(0, 256, 4):
        a, b, c, d = values[i:i + 4]
        parts += [word(a + c * B), word(b + d * B)]
    return b"".join(parts)


def residual(raw):
    """Two 64-bit products sit 128 bits apart in each parity word."""
    for e_hi, e2, e_mid, e0, o_hi, o2, o_mid, o0 in struct.iter_unpack(">8Q", raw):
        assert e_hi == e_mid == o_hi == o_mid == 0
        for lane in (e0, o0, e2, o2):
            assert lane < 1 << 49
            yield lane % Q


def check_equal(label, actual, expected):
    if actual != expected:
        first = next((i for i, (a, b) in enumerate(zip(actual, expected)) if a != b), None)
        raise AssertionError((label, len(actual), len(expected), first,
                              None if first is None else (actual[first], expected[first])))


class Run:
    def __init__(self, work, level):
        self.level = level
        self.k, self.l, self.size = PARAMS[level]
        self.evm = pyrevm.EVM(spec_id="CANCUN")
        self.caller = addr(18888)
        self.helper = addr(18889)
        self.harness = addr(18890)
        self.tap = addr(18891)
        self.phase = addr(18892)
        self.install(self.helper, unhex(Path("test/f1600_65.hex" if os.getenv("MLDSA65_PACKED") == "1" else "test/f1600_170.hex").read_text()))
        self.install(self.harness, bytecode(work, f"Trace{level}", "bin-runtime"))
        contract = "ZKNOX_dilithium" + ("" if level == 44 else str(level))
        init = bytecode(work, contract) + encode(["address"], [self.helper])
        assert len(init) <= 49152
        self.verifier = self.evm.deploy(self.caller, init, gas=16000000)
        self.matrix, self.forward = [
            "0x" + keccak(b"\xd6\x94" + unhex(self.verifier[2:]) + bytes([nonce]))[-20:].hex()
            for nonce in (1, 2)
        ]
        # Fetch the kernels actually deployed by the constructor.
        matrix = self.evm.get_code(self.matrix).rstrip(b"\x00")
        assert 0 < len(matrix) <= 24576 and matrix[-1] == 0xF3
        self.install(self.tap, residual_probe(matrix, level))
        src = (work / f"src/ZKNOX_matrix{level}.sol").read_text()
        phase_end = int(re.search(rf"MATRIX{level}_PHASE_END\s*=\s*(\d+)", src)[1])
        self.install(self.phase, matrix[:phase_end] + bytes.fromhex("6108006018f3"))
        self.accepted = self.checked = self.max_error = 0
        self.transcript = hashlib.sha256()
        print(f"ML-DSA-{level} initcode sha256 {hashlib.sha256(init).hexdigest()}", flush=True)

    def install(self, address, code):
        self.evm.insert_account_info(address, pyrevm.AccountInfo(code=code))

    def call(self, address, data):
        return self.evm.message_call(self.caller, address, data, gas=9000000)

    def row(self, frame, i, seen):
        raw = self.call(self.tap, frame)
        assert len(raw) == 4096
        check_equal(f"A.z-c.t {i}", list(residual(raw)), seen["residual"][i])
        # Each fixed-point lane represents r/q up to a bounded additive
        # error, with circular distance measured in units of 2^-64.
        phase = self.call(self.phase, frame)
        assert len(phase) == 2048
        # Each inverse word now contains the full-width additive phase
        # bias. Undo it as a 256-bit subtraction, including inter-lane borrows.
        bias = (B - 2**33) * sum(B**k for k in range(4))
        phase = b"".join(word((int.from_bytes(phase[p:p+32], "big") - bias) % (1 << 256))
                         for p in range(0, 2048, 32))
        if self.level == 87:
            # Restore logical lane order after the full-width subtraction.
            phase = b"".join(phase[p+off:p+off+8] for p in range(0, 2048, 32)
                             for off in (0, 16, 8, 24))
        for j, (f, r) in enumerate(zip(unpack_words(phase, 64), seen["inverse"][i], strict=True)):
            delta = (f - (B * r // Q) + B // 2) % B - B // 2
            assert -ERROR <= delta <= ERROR + 1, ("inverse phase", i, j, delta)
            self.max_error = max(self.max_error, abs(delta))
            assert ((f * Q + B // 2) // B) % Q == r, ("inverse residue", i, j)
        packed = self.call(self.matrix, frame)
        bits = 6 if self.level == 44 else 4
        assert len(packed) == bits * 32
        block = int.from_bytes(packed, "little")
        coeffs = [(block >> (j * bits)) & ((1 << bits) - 1) for j in range(256)]
        check_equal(f"UseHint {i}", coeffs, seen["wTick1"][i])
        return packed

    def check(self, case):
        seen = case["trace"]
        blob, message, sig, ctx = (unhex(case[k]) for k in ("blob", "message", "sig", "context"))
        assert len(blob) == self.k * (self.l + 1) * 1056 + 96
        assert len(seen["aHat"]) == self.k * self.l and len(seen["tHat"]) == self.k
        for i, ref in enumerate(seen["aHat"] + seen["tHat"]):
            block = blob[i*1056:(i+1)*1056]
            assert block[:32] == word(32)
            check_equal(f"key polynomial {i}", list(unpack_words(block[32:], 32)), ref)
        tr = blob[-64:]
        assert blob[-96:-64] == word(64) and tr == unhex(seen["tr"])
        assert sig[:self.size] == unhex(seen["cTilde"])
        data = call_sig("decode", ["bytes", "address"], [sig, self.helper])
        z, masks, c = decode(["uint256[][]", f"uint256[{self.k}]", "uint256[]"], self.call(self.harness, data))
        assert len(z) == self.l and len(c) == 64
        for i, mask in enumerate(masks):
            check_equal(f"hint mask {i}", [(mask >> j) & 1 for j in range(256)], seen["h"][i])
        parts = []
        for j, values in enumerate((*z, c)):
            raw = b"".join(map(word, values))
            assert len(raw) == 2048
            if j < self.l:
                ref = [Q + v for v in seen["z"][j]]
                ntt = seen["zNtt"][j]
            else:
                ref = [v % Q for v in seen["sample"]]
                ntt = seen["cNtt"]
            check_equal(f"z or sample {j}", list(unpack_words(raw, 64)), ref)
            if j < self.l:
                prefix, stride = (6, 576) if self.level == 44 else (4, 640)
                start = self.size + j*stride
                payload = sig[start-prefix:start+stride]
            else:
                request = call_sig("prepare", ["bytes", "address"], [sig[:self.size], self.helper])
                payload = self.call(self.harness, request)
                assert len(payload) in (128, 2048)
            split = self.call(self.forward, payload)
            assert len(split) == 3080
            # The eight-byte prefix before the first payload is discarded
            # in the masked product. Test all 192 live bits in each word.
            expected = split_poly(ntt)
            compact = b"".join(expected[p+8:p+32] for p in range(0,4096,32))
            check_equal(f"split NTT {j}", split[8:], compact)
            check_equal(f"raw NTT {j}", self.call(self.forward, raw)[8:], compact)
            parts.append(split)
        packed = []
        width = self.l * 1056
        for i in range(self.k):
            a = blob[i * width:(i + 1) * width]
            off = self.k * width + i * 1056
            frame = b"".join(parts) + word(masks[i]) + a[32:] + blob[off:off + 1056]
            packed.append(self.row(frame, i, seen))
        w1 = b"".join(packed)
        check_equal("w1 encoding", w1, unhex(seen["packed"]))
        data = call_sig("hashes", ["bytes"] * 4 + ["address"], [tr, message, ctx, w1, self.helper])
        preimage, mu, digest = decode(["bytes"] * 3, self.call(self.harness, data))
        check_equal("tr || M'", preimage, tr + unhex(seen["msg"]))
        check_equal("mu", mu, unhex(seen["mu"]))
        check_equal("c2", digest, unhex(seen["c2"]))
        expected = case["valid"]
        assert (digest == sig[:self.size]) == expected
        data = call_sig("verify", ["bytes"] * 4, [blob, message, sig, ctx])
        assert self.call(self.verifier, data) == word(int(expected)), "public FIPS verdict"
        if len(message) == 32 and not ctx:
            data = call_sig("verify", ["bytes", "bytes32", "bytes"], [blob, message, sig])
            result = (data[:4] if expected else b"\xff" * 4) + bytes(28)
            assert self.call(self.verifier, data) == result, "wallet verdict"
        self.checked += 1
        self.accepted += expected
        self.transcript.update(hashlib.sha256(case['label'].encode() + data + w1 + mu + digest + bytes([expected])).digest())

    def report(self, count):
        assert self.checked == 3 * count + 15 and self.accepted == count + 11
        print(f"ML-DSA-{self.level} OK {self.checked} complete traces, {self.accepted} valid, "
              f"{self.checked - self.accepted} invalid, {self.checked * (self.l + 1)} NTTs, "
              f"{self.checked * self.k} matrix rows, max absolute inverse phase error {self.max_error}", flush=True)
        print(f"ML-DSA-{self.level} case digest {self.transcript.hexdigest()}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--count", type=int, default=100)
    args = parser.parse_args()
    if not __debug__ or not 1 <= args.count <= 100:
        parser.error("Use normal Python assertions and a count in [1,100]")
    with TemporaryDirectory() as work:
        work = Path(work)
        build(work)
        runs = {level: Run(work, level) for level in PARAMS}
        with Popen(["node", str(HERE / "noble.mjs"), str(args.count)], stdout=PIPE, text=True) as proc:
            try:
                for line in proc.stdout:
                    case = json.loads(line)
                    try:
                        runs[case["level"]].check(case)
                    except Exception as error:
                        raise AssertionError((case["level"], case["label"])) from error
                assert proc.wait() == 0
            finally:
                if proc.poll() is None:
                    proc.terminate()
        for run_level in runs.values():
            run_level.report(args.count)


if __name__ == "__main__":
    main()
