"""Cross-check of test/KAT/oracle/e2e<L>.json against the independent model.

Run from the repository root after node js/gen_oracle_e2e.js:
    python pythonref/oracle/check_e2e.py
For each level: the expanded key written by the repository's JS tooling equals
the blob rebuilt here from the FIPS public key (ExpandA, NTT(t1 * 2^13), tr),
and fips204.verify gives noble's verdict on every variant.
"""

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fips204 as F  # noqa: E402

NONE = 0xFFFF


def field(v, lo, bits):
    return (v >> lo) & ((1 << bits) - 1)


def main():
    total = 0
    for level in (44, 65, 87):
        with open(f"test/KAT/oracle/e2e{level}.json") as fh:
            d = json.load(fh)
        blob = bytes.fromhex(d["blob"][2:])
        a_hat, t1_hat, tr = F.pk_expand(bytes.fromhex(d["pk"][2:]), level)
        assert F.blob(a_hat, t1_hat, tr) == blob, f"level {level}: expanded key differs"
        n = d["sigLen"]
        sigs = bytes.fromhex(d["sigs"][2:])
        accepted = 0
        for v in (int(x, 16) for x in d["variants"]):
            s = field(v, 0, 16)
            sig = bytearray(sigs[n * s : n * (s + 1)])
            msg = bytearray(bytes.fromhex(d["msgs"][s][2:]))
            ctx = bytes.fromhex(d["ctxs"][s][2:])
            for pos, byte in ((field(v, 16, 16), field(v, 32, 8)), (field(v, 40, 16), field(v, 56, 8))):
                if pos != NONE:
                    sig[pos] = byte
            if field(v, 64, 16) != NONE:
                msg[field(v, 64, 16)] ^= field(v, 80, 8)
            if field(v, 88, 8):
                ctx = (ctx + b"\x00")[:255]
            got = F.verify(level, blob, bytes(msg), bytes(sig), ctx)
            assert got == bool(field(v, 96, 8)), f"level {level}: variant {v:#x}"
            accepted += got
            total += 1
        print(f"e2e{level}: key blob identical, {len(d['variants'])} variants agree with noble ({accepted} accepted)")
    print("variants checked:", total)


if __name__ == "__main__":
    main()
