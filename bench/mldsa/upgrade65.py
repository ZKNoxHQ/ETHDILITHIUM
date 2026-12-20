"""Simulate a change of implementation in a minimal ERC-1967 forwarding fixture.

Use replay_all.sh for all three levels. The slot is set
directly by the test EVM. This fixture has no administration mechanism.
"""

from pathlib import Path
import os
import sys
import re, csv
import json
from eth_abi import encode
from eth_utils import keccak
import pyrevm
from warm65 import ARCHIVED, helper_mode, helper_code as select_helper

if not __debug__:
    raise RuntimeError("Run without -O so assertions are enabled")


def address(n):
    return "0x" + format(n, "040x")


def selector(s):
    return keccak(text=s)[:4]


def call_bytes(name, types, args):
    return selector(name + "(" + ",".join(types) + ")") + encode(types, args)


def unhex(x):
    return bytes.fromhex(x.removeprefix("0x"))


# Keep the original CLI for the previous ML-DSA-65 measurements.
all_levels = sys.argv[1] == "--level"
if all_levels:
    level = int(sys.argv[2])
    del sys.argv[1:3]
else:
    level = 65
assert level in (44, 65, 87)
suffix = "" if level == 44 else str(level)
polys = (level // 10) * (level % 10 + 1)
print(f"ML-DSA-{level}")


def file(d, ext):
    return Path(d, "ZKNOX_dilithium" + suffix + ext).read_text()


before, after = sys.argv[1:3]
for ext in (".abi", "_storage.json"):
    assert file(before, ext) == file(after, ext)
assert json.loads(file(after, "_storage.json"))["storage"] == []

slot = int.from_bytes(keccak(text="eip1967.proxy.implementation"), "big") - 1
# Copy calldata, read the implementation from the slot, delegatecall,
# copy returndata and forward the success or revert bytes.
proxy = (
    bytes.fromhex("365f5f375f5f365f7f") + slot.to_bytes(32, "big") + bytes.fromhex("545af43d5f5f3e")
)
jumpdest = len(proxy) + 6
proxy += bytes([0x60, jumpdest]) + bytes.fromhex("573d5ffd5b3d5ff3")
caller = address(12347)
helper = address(12345)
target = address(12349)
# The previous verifier remains bound to its original image during the upgrade.
baseline = helper_mode(previous=True)
packed = helper_mode() in ARCHIVED or helper_mode() == "1"
helpers = {
    20000: (helper, select_helper(level, previous=True)),
    20001: (address(12346) if packed else helper, select_helper(level)),
}
if baseline in ARCHIVED:
    print(f"Previous implementation uses {baseline.upper()} SHAKE", keccak(helpers[20000][1]).hex())
elif level == 65 and os.getenv("MLDSA65_BASE_V6") == "1":
    print("Previous implementation uses V6 SHAKE", keccak(helpers[20000][1]).hex())
if packed:
    label = helper_mode().upper() if helper_mode() in ARCHIVED else "V20"
    print(f"Current implementation uses {label} SHAKE", keccak(helpers[20001][1]).hex())
assert helpers[20000][0] != helpers[20001][0] or helpers[20000][1] == helpers[20001][1]
evm = pyrevm.EVM(spec_id="CANCUN")
for addr, runtime in helpers.values():
    evm.insert_account_info(addr, pyrevm.AccountInfo(code=runtime))
evm.insert_account_info(target, pyrevm.AccountInfo(code=proxy))
evm.insert_account_storage(target, 0, 0x6517)
runtimes = {}
kernels = {}


def install(machine, n):
    machine.insert_account_info(address(n), pyrevm.AccountInfo(code=runtimes[n]))
    for addr, code in kernels[n].items():
        machine.insert_account_info(addr, pyrevm.AccountInfo(code=code))


def audit_kernel(code, *, prefix=False):
    if not prefix and code.startswith(bytes.fromhex("3661")):
        # Check all static jump targets. The response route decodes one
        # response. The challenge entry takes raw words or packed draws.
        assert code[4:6] == bytes.fromhex("1861")
        assert int.from_bytes(code[2:4], "big") == (582 if level == 44 else 644)
        raw = int.from_bytes(code[6:8], "big")
        assert code[8] == 0x57
        # V19 falls through into the NTT on success. A rejected response
        # jumps over the NTT and the challenge jumps back to its entry.
        fallthrough = code[raw-9:raw+1] == bytes.fromhex("5b60015f5260205ff35b")
        if fallthrough:
            end = int.from_bytes(code[raw+6:raw+8], "big")
            shared = end-4
            assert code[shared] == 0x61 and code[end-1] == 0x56
            start = int.from_bytes(code[shared+1:shared+3], "big")
            assert 13 < start < raw-9 < raw+8 < shared < end < len(code)
            assert code[start-4:start+1] == b"\x61" + (raw-9).to_bytes(2, "big") + b"\x57\x5b"
            decoder = code[9:start-4]
            ntt = code[start+1:raw-9]
        else:
            shared = int.from_bytes(code[raw-11:raw-9], "big")
            decoder = code[9:raw-13]
            assert code[raw-13:raw-11] == b"\x15\x61"
            assert code[raw-9:raw+1] == bytes.fromhex("5760015f5260205ff35b")
        lanes = sum(1 << (64*i) for i in range(4))
        expected = bytearray()
        sliced = False
        hint_length = {44: 116, 65: 93, 87: 115}[level]
        if code[raw+1:raw+5] == bytes([0x36, 0x60, hint_length, 0x14]):
            sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "pythonref/ntt_mont"))
            assert code[raw+5] == 0x61 and code[raw+8] == 0x57
            hints = int.from_bytes(code[raw+6:raw+8], "big")
            if level == 65:
                from hint65 import hint_code
                args = (hints,)
            else:
                from hint4487 import hint_code
                args = (hints, str(level))
            sliced = code[hints:] in (hint_code(*args), hint_code(*args, v14=True))
            if not sliced and level in (44, 87):
                sliced = code[hints:] == hint_code(*args, v22=True)
            if not sliced and level in (65, 87):
                sliced = code[hints:] == hint_code(*args, v15=True)
            if not sliced:
                assert any(code[hints:] == hint_code(*args, **{version: True})
                           for version in ("v13", "v12", "v10", "legacy"))
            code = code[:hints]
            raw += 8
        packed_draws = code[raw+1:raw+5] == bytes.fromhex("36608014")
        # Identify the aligned V9 schedule by its last in-place adjustment.
        # The byte-for-byte reconstruction below still checks every draw,
        # constant and load/store address for the selected schedule.
        lift = packed_draws and code[shared-9:shared] == bytes.fromhex("610440510161044052")
        aligned = lift or packed_draws and code[shared-10:shared] == bytes.fromhex("61044051810161044052")
        base = 32 if aligned else 16
        if packed_draws:
            def literal(n):
                size = (n.bit_length() + 7) // 8
                return bytes([0x5f + size]) + n.to_bytes(size, "big")

            # Fresh memory: signs at offsets 0, 8 and 256 zero lanes at base.
            table = (1 << 192) + (8380416 << 128)
            # V12 reconstructs the sign literal and retains a byte-offset mask.
            shifted = code[raw+21] == 0x67
            if shifted:
                assert lift and table % (1 << 136) == 0
                draws = bytearray(literal(table >> 136) + literal(136) + bytes.fromhex("1b5f52") + literal(255 << 3))
            else:
                draws = bytearray(literal(table) + bytes.fromhex("5f52"))
            compact = shifted or code[raw+21+len(draws):raw+25+len(draws)] == bytes.fromhex("60036008")
            if sliced and level != 87:
                draws.extend(literal(8) + literal(5))
            else:
                if compact:
                    draws.extend(literal(3))
                draws.extend(literal(8))

            def dup(depth):
                assert 1 <= depth <= 16
                return bytes([0x7f + depth])

            tau, first = {44: (39, 24), 65: (49, 24), 87: (60, 32)}[level]
            for k, count in enumerate((first, tau - first)):
                if k and not compact:
                    draws.extend(bytes.fromhex("5050"))
                draws.extend(literal(64*k) + b"\x35")
                short = sliced and count < 32
                if short:
                    # Align all eight bits of the leading sample. A short
                    # batch never uses the five discarded low bits.
                    shift5 = literal(5) if level == 87 else dup(2 + k)
                    draws.extend(shift5 + b"\x1c" + literal(base+2047) + b"\x52")
                elif shifted:
                    # Pre-shift each sample word into the first free memory word.
                    draws.extend(dup(1) + dup(4+2*k) + b"\x1b" + literal(base+2048) + b"\x52")
                draws.extend(literal(64*k+32) + b"\x35")
                for i in range(count):
                    n = first*k+i
                    depth = 3 + (2*k if compact else 0)
                    sign, index, shift = literal(i), literal(i), literal(3)
                    if compact:
                        shift = dup(depth+4)
                        if i == 3:
                            sign, index = dup(depth+3), shift
                        elif i == 8:
                            sign, index = dup(2), dup(3)
                    if sliced:
                        depth = 3 + k
                        if level != 87:
                            sign = dup(4+k) if i == 5 else dup(2) if i == 8 else literal(i)
                        elif i == 3:
                            sign = dup(6+k)
                    draws.extend(dup(depth) + dup(2) + sign + b"\x1a")
                    if short:
                        draws.extend(literal(base+2048-31+i) + b"\x51" + dup(depth+4+(level == 87)) + b"\x16")
                    elif shifted and i:
                        # The unaligned load ends at byte i of the shifted word.
                        draws.extend(literal(base+2048-31+i) + b"\x51" + dup(depth+5) + b"\x16")
                    else:
                        draws.extend(dup(4) + index + b"\x1a" + shift + b"\x1b")
                    if n >= tau - 4:
                        draws.extend(literal(base) + b"\x01")
                    draws.extend(bytes.fromhex("8281") + literal(base + 8*((256-tau+n) ^ 3)) + bytes.fromhex("5e5e"))
            expected += bytes.fromhex("3660801461") + (raw+20).to_bytes(2, "big")
            expected += bytes.fromhex("576108005f") + literal(base) + bytes.fromhex("3761")
            expected += (raw+21+len(draws)).to_bytes(2, "big")
            expected += bytes.fromhex("565b") + draws + b"\x5b"
        # Legacy packed samplers move every word 16 bytes to the left.
        # The new packed response decoder uses the same offset as draws.
        scaled_first = aligned or packed_draws and code[shared-10:shared] == bytes.fromhex("61043051810161043052")
        inplace = scaled_first or packed_draws and code[shared-10:shared] == bytes.fromhex("6104f05181016104f052")
        if lift:
            # V10 consumes the last copy of each bias and uses minimal PUSH widths.
            for lo, hi, bias in [(0, 8, lanes*8380417*7), (8, 24, lanes*8380417*2048),
                                 (32, 34, ((lanes << 33)*pow(0x92E0BB0900CA2087, -1, 1 << 256)) % (1 << 256))]:
                if not fallthrough and shifted and lo == 0:
                    expected += literal(lanes*8380417) + dup(1) + literal(7) + b"\x02"
                elif not fallthrough and shifted and lo == 8:
                    expected += literal(11) + b"\x1b"
                else:
                    expected += literal(bias)
                for i in range(lo, hi):
                    off = literal(32*(i+1))
                    expected += off + bytes.fromhex("51" if i+1 == hi else "5181") + b"\x01" + off + b"\x52"
        for i in range(0 if lift else 24):
            if i in (0, 8):
                expected += b"\x7f" + (lanes * 8380417 * (7 if i == 0 else 2048)).to_bytes(32, "big")
            off = b"\x61" + (32*i + base*inplace).to_bytes(2, "big")
            if packed_draws:
                expected += b"\x61" + (32*i+base).to_bytes(2, "big") + bytes.fromhex("518101") + off + b"\x52"
            else:
                expected += off + bytes.fromhex("358101") + off + b"\x52"
        if packed_draws and not lift:
            bias4 = ((lanes << 33) * pow(0x92E0BB0900CA2087, -1, 1 << 256)) % (1 << 256)
            if not inplace:
                expected += bytes.fromhex("6101006103106103005e")
            expected += b"\x7f" + bias4.to_bytes(32, "big")
            for i in range(32, 34 if scaled_first else 40):
                expected += (b"\x61" + (32*i+base).to_bytes(2, "big") + bytes.fromhex("51810161")
                             + (32*i + base*inplace).to_bytes(2, "big") + b"\x52")
        tail = "5b" if inplace else "6103006105106105005e5b" if packed_draws else "610500610300610300375b"
        if fallthrough:
            assert lift and shifted and sliced and inplace
            assert code[raw+1:shared] == expected
        else:
            assert code[raw+1:shared+1] == expected + bytes.fromhex(tail)
            ntt = code[shared+1:]
        # A success leaves constant registers below the NTT stack. On
        # rejection we return 1. The raw entry has two live bias words.
        # Packed draws also leave width, two batch words and row-4 bias.
        # Compact draws retain the shift and a second pair of batch words.
        peak, height = audit_kernel(decoder, prefix=True)
        assert height >= 1
        live = (9 if compact else 6) if packed_draws else 2
        if lift:
            live -= 3  # All three bias registers have been consumed.
            live += int(shifted)  # V12 keeps the byte-offset mask.
            if sliced:
                live -= 1 if level == 87 else 2  # Each short batch consumes its samples.
        peak = max(peak, height + 1, live + 3,
                   max(live, height - 1) + audit_kernel(ntt))
        assert peak <= 1024
        return peak

    # Skip PUSH immediates. No external calls, storage operations or
    # indirect branches. The 87 hint writer reuses one four-iteration loop.
    destination = None
    loop_end = False
    pos, height, peak = 0, 0, 0
    while pos < len(code):
        op = code[pos]
        pos += 1
        if 0x5F <= op <= 0x7F:
            height += 1
            pos += op - 0x5F
        elif prefix and op == 0x59:  # MSIZE in the response decoder
            height += 1
        elif 0x80 <= op <= 0x8F:
            assert height >= op - 0x7F
            height += 1
        elif 0x90 <= op <= 0x9F:
            assert height > op - 0x8F
        elif op == 0x5B:
            assert level == 87 and destination is None
            # Initial dst=0, maskptr=2072, srcptr=24.
            assert code[pos - 7:pos - 1] == bytes.fromhex("5f6108186018")
            destination, loop_height = pos - 1, height
        elif op == 0x57:
            assert destination is not None and not loop_end and height == loop_height + 2
            # dst += 32, maskptr -= 8, srcptr += 512, branch until srcptr = 2072.
            tail = bytes.fromhex("916020019060089003909161020001610818811861")
            assert code[pos - 3 - len(tail):pos - 3] == tail
            assert int.from_bytes(code[pos - 3:pos - 1], "big") == destination
            height -= 2
            loop_end = True
        elif op in (0x19, 0x35, 0x51):  # NOT, CALLDATALOAD, MLOAD
            assert height >= 1
        elif op == 4:
            # DIV in the inverse transform derives constants from live
            # registers. The divisor is a positive, immediate PUSH1.
            assert height >= 2 and code[pos-4:pos-1] in (
                bytes.fromhex("600384"), bytes.fromhex("600382"), bytes.fromhex("601e81"))
            height -= 1
        elif op in (1, 2, 3, 6, 9, 0x16, 0x17, 0x18, 0x1A, 0x1B, 0x1C, 0x50, 0x52, 0xF3):
            height -= 1 if op == 0x50 else 3 if op == 9 else 2
            assert height >= 0
            if op not in (0x50, 0x52, 0xF3):
                height += 1
            if op == 0xF3:
                assert pos == len(code)
        else:
            raise AssertionError((pos, op))
        peak = max(height, peak)
    if prefix:
        assert pos == len(code) and op == 0x16 and destination is None
        return peak, height
    assert pos == len(code) and op == 0xF3 and peak <= 1024
    assert (destination is not None) == loop_end
    return peak


def deploy(d, n):
    helper, helper_code = helpers[n]
    machine = pyrevm.EVM(spec_id="CANCUN")
    machine.insert_account_info(helper, pyrevm.AccountInfo(code=helper_code))
    impl = machine.deploy(
        address(n + 100000), unhex(file(d, ".bin")) + encode(["address"], [helper]), gas=15000000
    )
    # REVM may expose zero padding in the analysed bytecode.
    nbytes = len(unhex(file(d, ".bin-runtime")))
    analysed = machine.get_code(impl)
    assert not any(analysed[nbytes:])
    code = analysed[:nbytes]
    assert len(code) == nbytes
    runtimes[n] = code
    print("previous" if d == before else "current", "runtime bytes", len(code), "creation gas", machine.result.gas_used)
    assert len(code) <= 24576
    init_len = len(unhex(file(d, ".bin"))) + 32
    assert init_len <= 49152
    print("initcode bytes with argument", init_len)
    kernels[n] = {}
    # Different CREATE senders keep both versions' immutable kernel
    # addresses live at once, including across the proxy upgrade.
    for i, name in enumerate(("matrix", "forward"), 1):
        addr = "0x" + keccak(b"\xd6\x94" + unhex(impl) + bytes([i]))[-20:].hex()
        # Both routines end in RETURN. REVM may pad with STOP.
        actual = machine.get_code(addr).rstrip(b"\x00")
        assert 0 < len(actual) <= 24576
        if d == after:
            stem = "matrix" if i == 1 else "fused"
            source = (Path(__file__).resolve().parents[2] / "src" / f"ZKNOX_{stem}{level}.sol").read_text()
            symbol = f"{stem.upper()}{level}_CODE"
            expected = unhex(re.search(symbol + r'\s*=\s*hex"([a-f0-9]+)"', source)[1])
            assert actual == expected
        print(name, "runtime bytes", len(actual), "stack peak", audit_kernel(actual),
              "keccak256", keccak(actual).hex())
        kernels[n][addr] = actual
    install(evm, n)


deploy(before, 20000)
deploy(after, 20001)
assert kernels[20000].keys().isdisjoint(kernels[20001])
corpus = Path(f"out/inputs/{level}") if all_levels else Path("test/KAT")
vectors = json.loads((corpus / f"mldsa{level}_vectors.json").read_text())["vectors"]
wallet = json.loads((corpus / f"wallet{level}.json").read_text())
if all_levels:
    assert len(vectors) == len(wallet) == 100
    boundaries = json.loads((corpus / "boundaries.json").read_text())
    assert len(boundaries) == 30 and sum(v["valid"] for v in boundaries) == 15
    vectors.extend(boundaries)
    kat = vectors[0]
    device = {**wallet[0], "blob": kat["blob"]}
    devices = []
else:
    kat = json.loads((corpus / "mldsa65_kat0.json").read_text())
    devices = json.loads((corpus / "ecml_device_vectors.json").read_text())["vectors"]
    device = devices[0]
key, msg, sig = (unhex(kat[k]) for k in ("blob", "msg", "sig"))
assert len(key) == polys * 1056 + 96
pk, digest, signature = (unhex(device[k]) for k in ("blob", "hash", "sig"))


def fips(k, m, s, ctx=b""):
    return call_bytes("verify", ["bytes"] * 4, [k, m, s, ctx])


def eip(k, m, s):
    return call_bytes("verify", ["bytes", "bytes32", "bytes"], [k, m, s])


cases = [
    (call_bytes("setKey", ["bytes"], [key]), encode(["bytes"], [key])),
    (fips(key, msg, sig), encode(["bool"], [True])),
    (fips(key, msg, sig, b"x"), bytes(32)),
    (fips(key, bytes(734), sig), bytes(32)),
    (fips(key, msg, sig, bytes(255)), bytes(32)),
    (eip(pk, digest, signature), selector("verify(bytes,bytes32,bytes)") + bytes(28)),
    (eip(pk, digest, signature[:-1]), b"\xff" * 4 + bytes(28)),
]
bad = [
    (fips(key, msg, sig[:-1]), "InvalidSignatureLength()"),
    (fips(key, msg, sig, bytes(256)), "ContextTooLong()"),
    (fips(key[:-1], msg, sig), "BadPubKeyBlob()"),
    (call_bytes("setKey", ["bytes"], [key[:-1]]), "BadKeyLength()"),
]
# Fully exercise all polynomial length words plus the tr header.
for idx in range(polys + 1):
    malformed = bytearray(key)
    malformed[idx * 1056 + idx % 32] ^= 0x80
    bad.append((fips(bytes(malformed), msg, sig), "BadPubKeyBlob()"))
# Check actual positive responses around absorb lengths 135, 136, 137
# and 799, 800, 801 including the longest allowed context.
for v in vectors:
    if v["name"].startswith("boundary "):
        args = [unhex(v[k]) for k in ("blob", "msg", "sig", "ctx")]
        cases.append((fips(*args), encode(["bool"], [v["valid"]])))
for impl in (20000, 20001):
    evm.insert_account_storage(target, slot, impl)
    getter = (selector("f1600Helper()"), encode(["address"], [helpers[impl][0]]))
    for data, want in [getter, *cases]:
        got = evm.message_call(caller, target, data, gas=7000000)
        assert got == want, (impl, data[:4].hex(), got[:32].hex())
    for data, err in bad:
        try:
            evm.message_call(caller, target, data, gas=7000000)
        except RuntimeError as exc:
            assert selector(err).hex() in str(exc).lower(), str(exc)
        else:
            raise AssertionError("missing revert " + err)
    assert evm.storage(target, slot) == impl and evm.storage(target, 0) == 0x6517
    print("OK", impl, len(cases)+1, "returns and", len(bad), "reverts, sentinel intact")


# Benchmark cold calls on fresh machines so status checks above never
# warm the implementation slot, helper or implementation address.
def cold_call(impl, data, expected, use_proxy):
    helper, helper_code = helpers[impl]
    m = pyrevm.EVM(spec_id="CANCUN")
    m.insert_account_info(helper, pyrevm.AccountInfo(code=helper_code))
    install(m, impl)
    to = address(impl)
    if use_proxy:
        m.insert_account_info(target, pyrevm.AccountInfo(code=proxy))
        m.insert_account_storage(target, slot, impl)
        to = target
    assert m.message_call(caller, to, data, gas=7000000) == expected
    gas = m.result.gas_used
    tokens = 4 * len(data) - 3 * data.count(0)
    return gas, gas - 21000 - 4 * tokens, max(gas, 21000 + 10 * tokens)


for label, index in [("setKey", 0), ("KAT0", 1), ("Wallet0" if all_levels else "Ledger0", 5)]:
    for use_proxy in (False, True):
        for impl in (20000, 20001):
            costs = cold_call(impl, *cases[index], use_proxy)
            print(
                label,
                "proxy" if use_proxy else "direct",
                impl,
                "raw",
                costs[0],
                "execution",
                costs[1],
                "with floor",
                costs[2],
            )


# Invalid cumulative count, before the first norm check.
invalid_hint = signature[:-1] + b"\xff"
for label, data, result in [
    ("wallet", eip(pk, digest, invalid_hint), b"\xff"*4 + bytes(28)),
    ("FIPS", fips(pk, digest, invalid_hint), bytes(32)),
]:
    for via_proxy in (False, True):
        old, new = (cold_call(n, data, result, via_proxy)[1] for n in (20000, 20001))
        print("Hint", label, "proxy" if via_proxy else "direct", old, new, "saved", old-new)

# Supplement the common receipt corpus with all possible row-level early
# exits of the fused decoder. Zero the final unsigned field of one row
# of the same valid wallet signature. Check both external APIs.
start, stride, bits = {44: (32, 576, 18), 65: (48, 640, 20), 87: (64, 640, 20)}[level]
for row in range(level % 10):
    end = start + stride*(row+1)
    altered = bytearray(signature)
    altered[end-3] &= (1 << (24 - bits)) - 1
    altered[end-2:end] = bytes(2)
    for label, data, result in [
        ("wallet", eip(pk, digest, bytes(altered)), b"\xff"*4 + bytes(28)),
        ("FIPS", fips(pk, digest, bytes(altered)), bytes(32)),
    ]:
        for via_proxy in (False, True):
            old, new = (cold_call(n, data, result, via_proxy)[1] for n in (20000, 20001))
            print("Norm", row+1, label, "proxy" if via_proxy else "direct", old, new, "saved", old-new)

payloads = [("setKey", *cases[0])]
known_keys = {}
for v in vectors:
    args = [unhex(v[k]) for k in ("blob", "msg", "sig", "ctx")]
    if v["name"].startswith("PQCsignKAT"):
        index = int(v["name"].split()[-1])
        assert len(args[1]) == 33 * (index + 1) and not args[3]
        known_keys[index] = (args[0], keccak(args[1]))
    label = v["name"]
    if not all_levels and label.startswith("boundary "):
        label += " valid" if v["valid"] else " modified"
    payloads.append((label, fips(*args), encode(["bool"], [v["valid"]])))
for i, v in enumerate(devices):
    args = [unhex(v[k]) for k in ("blob", "hash", "sig")]
    payloads.append((v["flow"] + " " + str(i), eip(*args), cases[5][1]))
assert len(known_keys) == 100
for i, v in enumerate(wallet):
    blob, expected_hash = known_keys[i]
    assert v["count"] == i and unhex(v["hash"]) == expected_hash
    signed = unhex(v["sig"])
    # The FIPS overload isolates the effect of replacing a variable-length
    # message by a signed digest, while the other route models the wallet.
    payloads.append((f"Digest32 {i}", fips(blob, expected_hash, signed), encode(["bool"], [True])))
    payloads.append((f"Wallet32 {i}", eip(blob, expected_hash, signed), cases[5][1]))
if all_levels:
    # Contrast the two overloaded entry points on malformed hints and
    # a well-formed signature used with the wrong digest.
    rejected = b"\xff" * 4 + bytes(28)
    bad_hint = signature[:-1] + b"\xff"
    payloads += [
        ("Wallet modified", eip(pk, bytes([digest[0] ^ 1]) + digest[1:], signature), rejected),
        ("Wallet bad hint", eip(pk, digest, bad_hint), rejected),
        ("Wallet truncated", eip(pk, digest, signature[:-1]), rejected),
        ("FIPS bad hint", fips(pk, digest, bad_hint), bytes(32)),
    ]
expected_count = 335 if all_levels else 352
assert len(payloads) == len({label for label, _, _ in payloads}) == len({data for _, data, _ in payloads}) == expected_count
if len(sys.argv) >= 4:
    with Path(sys.argv[3]).open("w", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(
            [
                "input",
                "expected",
                "bytes",
                "intrinsic",
                "previous_direct",
                "current_direct",
                "saved_direct",
                "previous_proxy",
                "current_proxy",
                "saved_proxy",
            ]
        )
        for name, data, result in payloads:
            row = [
                name,
                "identity" if name == "setKey" else int(any(result) and result[:4] != b"\xff" * 4),
                len(data),
                21000 + 16 * len(data) - 12 * data.count(0),
            ]
            for proxy_call in (False, True):
                old, new = [cold_call(n, data, result, proxy_call)[1] for n in (20000, 20001)]
                row += [old, new, old - new]
            writer.writerow(row)
    print(f"Checked {len(payloads)} unique calls on two implementations, direct and proxy")
if len(sys.argv) == 5:
    from osaka import receipts

    receipts(
        sys.argv[4],
        [
            (20000, "previous", unhex(file(before, ".bin"))),
            (20001, "current", unhex(file(after, ".bin"))),
        ],
        helpers,
        proxy,
        target,
        slot,
        payloads,
        cold_call,
        level=level,
    )
