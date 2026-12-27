"""Measure two successful ML-DSA verifications in one EVM message.

From the project root, after upgrade65.py, run
    python3 bench/mldsa/warm65.py COMPILED execution.csv warm.csv

Each pair starts on a fresh machine. We time only the callee frame (including
its children), checking every first call against the cold execution CSV.
Neither transaction calldata nor fees for the measuring wrapper are included.
"""
import argparse
import os
import csv
import json
from pathlib import Path
from statistics import mean

from eth_abi import encode
from eth_utils import keccak
import pyrevm


def address(n):
    return "0x" + format(n, "040x")


def unhex(x):
    return bytes.fromhex(x.removeprefix("0x"))


HELPER, CALLER, PROXY, METER, IMPL = 12345, 12347, 12349, 12350, 20001
SLOT = int.from_bytes(keccak(text="eip1967.proxy.implementation"), "big") - 1
# Same minimal ERC-1967 forwarding fixture as upgrade65.py.
PROXY_CODE = (bytes.fromhex("365f5f375f5f365f7f") + SLOT.to_bytes(32, "big")
              + bytes.fromhex("545af43d5f5f3e6036573d5ffd5b3d5ff3"))


# Probes are reported alongside measured limits. They are not imposed as budgets.
PROBES = {44: (499999,), 65: (599999,), 87: (799999, 839999)}


# Content pins keep the reference stable when a new release replaces
# test/f1600_65.hex. Each pair is the runtime hash and the CREATE image hash.
ARCHIVED = {
    "v20": ("ae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11",
            "2b84b72c84199a0b0492427cc83eb0a1fe89f35854db3ba5e5a14b17ba939a76"),
    "v19": ("c69faed3ed8e270143efe806daf014dc27b24c5387db460c945a5af7511cb946",
            "a071aa2318f6b7ad7efa5ab02d5dc5b2f1a9b0222b0a99815fb08f636cefc192"),
    "v18": ("30fabad0f5439e268ef2af338d92c011f1f06d8ee57fd3de9e61e4f937b75d54",
            "d1cc24a898cfb8120d7e4a6f8787a34428c4c70ed273e59d86876a9055b92670"),
    "v17": ("550a3625f89d1b760cdf66220ad55b3a6b2d575a4a6f7d8d547c30edf8baa977",
            "ec81ba15871f645a05a34e54b6a12ae38c00e2f173edef4578c741769ddd30e9"),
    "v16": ("63eabb9d6c6b4fa3fc89423c512c0e856547e02b2837863e8dd81a6a84c88832",
            "a54ee4b2540e170f8d7e7642bf3ce0d006697c96235c87b04a76da73da54f225"),
    "v15": ("03440886b64c40b07f7984f9a69ffefaf038104d2007f2480f372b38a58d9e3c",
            "15eadadab88de3300303342846707028243331bc9db23bfe032a1643c44c50a8"),
    "v12": ("0ed45f823cd9a23087461dca35288173381ed0b62915045407264162a732ed72",
            "573195d988935bd97fc652fc6f02b56c13cffc617b84356a9d94949c8a31de1d"),
    "v11": ("3887c9b449193b5816638742deb138713fa49577974539fbcc9277daf9bd7722",
            "9fb7c23f4fb7ffb09fefd6cd90ad238b4ce60ed80415e8457f41a65658bfb4a4"),
    "v10": ("3e87716e13b86e854910646d73f45764704a412f184c5ed1c6156da2b0cf140e",
            "468d1c5bcb0de2f29e301d8fdddc0858a6def358bcfd60ee728997db1a974934"),
    "v7": ("06761ae3e9735f6f5975a80c0660d47b5c924fc0a92d922c2d23d0c8c048050b",
           "85194b76543d34418e186741914925afde0b9f4d21ed06c0ddecc26d0276867e"),
    "v8": ("6ddf2ced9f45c4a38cc8f93e8a7c3c013e94a45b62c2c3896c7f269bb692b7dd",
           "dbecdccef6df98907a184b88ab25dfe1655a1718cc1bb98ddbe8ccf58ed9d4ed"),
    "v9": ("b1b189d5daa3c09b526ca35ff5d782eed073108138a0c6188a3ebb89f47b23f9",
           "c256a74e6d7fafe85c5ff0cdca725846c43bb143a08f5014d2510b62e58c982f"),
}


def packed_image(mode, *, init=False):
    """The latest fixture can stand in for archived bytes only if identical."""
    assert mode == "1" or mode in ARCHIVED
    suffix = "_init" if init else ""
    path = Path(f"test/f1600_65_{mode}{suffix}.hex")
    if mode == "1" or not path.exists():
        path = Path(f"test/f1600_65{suffix}.hex")
    image = unhex(path.read_text())
    if mode in ARCHIVED:
        assert keccak(image).hex() == ARCHIVED[mode][init], f"Expected {mode} fixture at {path}"
    return image


def helper_mode(previous=False):
    if not previous:
        return os.getenv("MLDSA65_PACKED")
    for mode in ARCHIVED:
        if os.getenv("MLDSA_BASE_" + mode.upper()) == "1":
            return mode
    return "v6" if os.getenv("MLDSA65_BASE_V6") == "1" else "0"


def helper_code(level, *, previous=False):
    mode = helper_mode(previous)
    if mode in ARCHIVED or mode == "1":
        return packed_image(mode)
    fixture = "test/f1600_170.hex"
    if level == 65 and mode == "v6":
        fixture = "test/f1600_65_v6.hex"
    return unhex(Path(fixture).read_text())


def contracts(compiled, level=65, *, previous=False):
    suffix = {44: "", 65: "65", 87: "87"}[level]
    code = {HELPER: helper_code(level, previous=previous), PROXY: PROXY_CODE}
    machine = pyrevm.EVM(spec_id="CANCUN")
    machine.insert_account_info(address(HELPER), pyrevm.AccountInfo(code=code[HELPER]))
    creation = unhex((compiled / f"ZKNOX_dilithium{suffix}.bin").read_text())
    deployed = machine.deploy(address(IMPL + 100000), creation + encode(["address"], [address(HELPER)]),
                              gas=15000000)
    size = len(unhex((compiled / f"ZKNOX_dilithium{suffix}.bin-runtime").read_text()))
    code[IMPL] = machine.get_code(deployed)[:size]
    for nonce in (1, 2):
        child = keccak(b"\xd6\x94" + unhex(deployed) + bytes([nonce]))[-20:]
        code[int.from_bytes(child, "big")] = machine.get_code("0x" + child.hex()).rstrip(b"\x00")
    return code


def meter(target):
    # EXTCODESIZE warms only the outer recipient, as in a transaction.
    # No implementation slot, delegate or child is touched by the wrapper.
    # Pre-expand memory with calldata at 0x100. Each 128-byte result holds
    # gas after, STATICCALL success, gas before and the returned word.
    code = bytearray([0x61]) + target.to_bytes(2, "big") + bytes.fromhex("3b50365f61010037")
    for start in (0, 128):
        code.extend([0x5a, 0x60, 32, 0x60, start + 96, 0x36, 0x61, 1, 0, 0x61])
        code.extend(target.to_bytes(2, "big"))
        code.extend([0x5a, 0xfa, 0x5a])
        for offset in (0, 32, 64):
            code.extend([0x60, start + offset, 0x52])
        # Revert if a call did not return precisely 32 bytes.
        code.extend([0x3d, 0x60, 32, 0x14, 0x60, len(code) + 10, 0x57, 0x5f, 0x5f, 0xfd, 0x5b])
    return bytes(code) + bytes.fromhex("6101005ff3")


def pair(code, data, expected, target):
    machine = pyrevm.EVM(spec_id="CANCUN")
    for n, runtime in {**code, METER: meter(target)}.items():
        machine.insert_account_info(address(n), pyrevm.AccountInfo(code=runtime))
    machine.insert_account_storage(address(PROXY), SLOT, IMPL)
    raw = machine.message_call(address(CALLER), address(METER), data, gas=7000000)
    assert len(raw) == 256
    result = []
    for start in (0, 128):
        after, success, before = (int.from_bytes(raw[i:i+32], "big") for i in range(start, start+96, 32))
        assert success == 1 and raw[start+96:start+128] == expected
        # Four PUSHes, CALLDATASIZE, GAS twice and the warm external access.
        result.append(before - after - 18 - 100)
    return result


def payloads(level=65):
    root = Path(f"out/inputs/{level}")
    kat = json.loads((root / f"mldsa{level}_vectors.json").read_text())["vectors"]
    wallet = json.loads((root / f"wallet{level}.json").read_text())
    assert len(kat) == len(wallet) == 100
    for i, (v, w) in enumerate(zip(kat, wallet)):
        key, digest, sig = unhex(v["blob"]), unhex(w["hash"]), unhex(w["sig"])
        assert w["count"] == int(v["name"].split()[-1]) == i and keccak(unhex(v["msg"])) == digest
        for kind, types, args in (("Wallet32", ["bytes", "bytes32", "bytes"], [key, digest, sig]),
                                  ("Digest32", ["bytes"] * 4, [key, digest, sig, b""])):
            selector = keccak(text="verify(" + ",".join(types) + ")")[:4]
            expected = selector + bytes(28) if kind == "Wallet32" else (1).to_bytes(32, "big")
            yield f"{kind} {i}", selector + encode(types, args), expected


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("compiled", "execution", "output"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--previous", action="store_true", help="match the reference implementation")
    parser.add_argument("--level", type=int, choices=[44,65,87], default=65)
    args = parser.parse_args()
    version = "previous_" if args.previous else "current_"
    code = contracts(args.compiled, args.level, previous=args.previous)
    with args.execution.open() as f:
        baseline = {row["input"]: row for row in csv.DictReader(f)}
    rows = []
    for name, data, expected in payloads(args.level):
        row = {"input": name}
        for target, route in ((IMPL, "direct"), (PROXY, "proxy")):
            cold, warm = pair(code, data, expected, target)
            assert cold == int(baseline[name][version + route]), (name, route, cold, baseline[name])
            row["cold_" + route], row["warm_" + route] = cold, warm
        rows.append(row)
    with args.output.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=rows[0].keys(), lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    for kind in ("Wallet32", "Digest32"):
        for route in ("direct", "proxy"):
            group = [r for r in rows if r["input"].startswith(kind)]
            warm = [r["warm_" + route] for r in group]
            print(kind, route, "cold mean", mean(r["cold_" + route] for r in group),
                  "warm mean", mean(warm), "warm range", min(warm), max(warm),
                  *(f"warm below {p+1} {sum(x <= p for x in warm)} / {len(group)}" for p in PROBES[args.level]))


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run without -O so assertions are enabled")
    main()
