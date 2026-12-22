#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Compare the raw V20 and Kronecker row outputs on synthetic canonical inputs."""

import argparse
from random import Random

import pyrevm
import json
from pathlib import Path
def address(i): return '0x'+format(i,'040x')
tpl=json.loads(Path('template.json').read_text())
from precompose import transform,build
pre=json.loads(Path('pre.json').read_text())
combined=build(False)[0]
fused=bytes.fromhex(Path('artifacts/KF.hex').read_text())
assert bytes.fromhex(Path('artifacts/DF.hex').read_text())==bytes.fromhex(pre['inverse'])
def compile_row(key,tpl=tpl):
    code=bytearray.fromhex(tpl['prefix'])
    for dst,src,n in tpl['patches']:
        data=key[src:src+n]
        if n==11: data=data[:3]+bytes(5)+data[8:]
        code[dst:dst+n]=data
    return bytes(code)

from generate import Q, V20, matrix, transpose

WIDTHS = (31,)


def run(code, data):
    vm = pyrevm.EVM(spec_id="CANCUN")
    vm.insert_account_info(address(99), pyrevm.AccountInfo(code=code))
    out = vm.message_call(address(100), address(99), data, gas=1_000_000)
    # This isolated kernel has only arithmetic, CALLDATALOAD, memory and
    # RETURN. Its execution cost is identical in Cancun and Osaka.
    gas = vm.result.gas_used - 21_000 - 16 * len(data) + 12 * data.count(0)
    return out, gas


def split(poly):
    buf = bytearray(3080)
    for k, x in enumerate(poly):
        n, i = divmod(k, 4)
        o = 48 * n + 24 * (i % 2) + 24 - 8 * (i // 2)
        buf[o : o + 8] = x.to_bytes(8, "big")
    return bytes(buf)


def poly32(poly):
    words = [
        sum(x << (32 * j) for j, x in enumerate(poly[i : i + 8]))
        for i in range(0, 256, 8)
    ]
    return b"".join(w.to_bytes(32, "big") for w in words)


def packed(rows, shifts, width):
    return b"".join(
        sum(x << s for x, s in zip(lane, shifts, strict=True)).to_bytes(width, "big")
        for lane in zip(*rows, strict=True)
    )


def main():
    if not __debug__:
        raise SystemExit("Run without -O")
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--count", type=int, default=2048)
    n = args.parse_args().count
    assert n >= 4
    rng = Random(0x2065)
    kernels = {w: (matrix(w), transpose(w)[0]) for w in WIDTHS}
    gas = {}
    for case in range(n):

        def polynomial(idx):
            if case < 2:
                return [case * (Q - 1)] * 256
            if case == 2:
                return [((idx + k) % 2) * (Q - 1) for k in range(256)]
            if case == 3:
                return [((idx + 1) * 256 + k) for k in range(256)]
            return [rng.randrange(Q) for _ in range(256)]

        z = [polynomial(i) for i in range(5)]
        c = split(polynomial(5))
        a = [polynomial(i) for i in range(6, 11)]
        t1 = poly32(polynomial(11))
        splits = b"".join(map(split, z))
        hint = rng.randbytes(32)
        old_data = (
            splits
            + c
            + hint
            + poly32(a[0])
            + b"".join((32).to_bytes(32, "big") + poly32(p) for p in a[1:])
            + (32).to_bytes(32, "big")
            + t1
        )
        ref, cost = run(V20, old_data)
        assert len(ref) == 128
        assert gas.setdefault("V20", cost) == cost
        for width, (row, trans) in kernels.items():
            zs, cost_z = run(trans, rng.randbytes(8) + splits)
            offset = 0 if width == 16 else 11
            assert zs == packed(z, [offset + 49 * (4 - i) for i in range(5)], 32), (
                case,
                width,
                "transpose",
            )
            shifts = [0, 49, 98, 24, 73] if width == 16 else [0, 49, 98, 147, 196]
            key = packed(a, shifts, width) + t1
            got, cost_row = run(row, splits[:7208] + zs + c + hint + key)
            assert got == ref, (case, width, "row")
            assert gas.setdefault(width, (cost_row, cost_z)) == (cost_row, cost_z)
            tmp, cost_d = run(compile_row(key), splits[:7208]+zs+c)
            assert len(tmp)==2072
            result, cost_i=run(bytes.fromhex(tpl["inverse"]), tmp+hint)
            assert result==ref,(case,"D")
            xx, cost_x=run(bytes.fromhex(Path("fast/inverse.hex").read_text()),bytes.fromhex("face6502")+tmp[4:]+hint)
            assert xx==ref,(case,"DFX")
            scaled=transform(key)
            pretmp, cost_pre=run(compile_row(scaled,pre), splits[:7208]+zs+c)
            assert pretmp==tmp,(case,"prefix")
            preres, cost_k=run(combined,splits[:7208]+zs+c+hint+scaled)
            assert preres==ref,(case,"combined")
            merged,_=run(fused,c+zs+hint+scaled)
            assert merged==ref,(case,"fused K31")
    print("DFX inverse",cost_x)
    print("Precomposed D prefix",cost_pre,"combined K31",cost_k)
    print(n, "rows identical for fused K31, precomposed K31, D, K31 and V20. Gas for D prefix, inverse and K31",cost_d,cost_i,cost_row)

if __name__=="__main__":
    main()
