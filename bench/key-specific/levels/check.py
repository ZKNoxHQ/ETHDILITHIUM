# SPDX-License-Identifier: MIT
from build import Q, P, re, json, combined, terminal, program, scales, read
import hashlib
import pyrevm, random


def runner(b):
    vm = pyrevm.EVM(spec_id="CANCUN")
    a = "0x" + "11" * 20
    vm.insert_account_info(a, pyrevm.AccountInfo(code=b))
    return lambda x: vm.message_call(
        "0x" + "22" * 20, a, x, gas=1000000, is_static=True
    )


def split(v):
    data = bytearray(3080)
    for i, x in enumerate(v):
        p = i // 4 * 48 + 24 * (i % 2) + 24 - 8 * (i // 2 % 2)
        data[p : p + 8] = x.to_bytes(8, "big")
    return bytes(data)


def poly(v):
    return b"".join(v[i ^ 7].to_bytes(4, "big") for i in range(256))


def packed(v, w):
    return b"".join(
        (
            sum(x << (49 * j) for j, x in enumerate(reversed(col)))
            << (60 if w == 4 else 0)
        ).to_bytes(32, "big")
        for col in zip(*v)
    )


def unpack(x):
    return [
        int.from_bytes(x[p : p + 8], "big")
        for i in range(256)
        for p in [i // 4 * 48 + 24 * (i % 2) + 24 - 8 * (i // 2 % 2)]
    ]


rng = random.Random(44)
for l, w, g in [("44", 5, 1), ("87", 4, 2)]:
    fw = runner(combined(l))
    pack = runner(terminal(w))
    ref = runner(
        bytes.fromhex(
            re.search(
                r'_CODE\s*=\s*hex"([a-f0-9]+)"',
                P("reference/src/ZKNOX_fused" + l + ".sol").read_text(),
            )[1]
        )
    )
    oracle = json.loads(P(f"test/KAT/oracle/hints{l}.json").read_text())
    frames, ok, digest = [bytes.fromhex(oracle[n][2:]) for n in ("h", "ok", "digest")]
    length = 84 if l == "44" else 83
    assert len(ok) == 600 and len(frames) == 600 * length
    for i, valid in enumerate(ok):
        data = rng.randbytes(32) + frames[length * i : length * (i + 1)]
        got = fw(data)
        assert got == ref(data)
        if valid:
            assert len(got) == int(l[0]) * 32
            assert hashlib.sha256(got).digest()[:8] == digest[8 * i : 8 * i + 8]
        else:
            assert got == (1).to_bytes(32, "big")
    print(l, "hint frames", len(ok), "rejected", ok.count(0), flush=True)
    bits, beta, prefix = (18, 78, 6) if l == "44" else (20, 120, 4)
    center = 1 << (bits - 1)
    mid = sum(center << (bits * i) for i in range(256))
    for j in range(256):
        for v in [
            0,
            beta,
            2 * center - beta,
            2 * center - 1,
            beta + 1,
            2 * center - beta - 1,
        ]:
            data = rng.randbytes(prefix) + (
                mid ^ ((center ^ v) << (bits * j))
            ).to_bytes(32 * bits, "little")
            if v <= beta or v >= 2 * center - beta:
                assert fw(data) == ref(data) == (1).to_bytes(32, "big")
            else:
                assert pack(fw(data) * w) == packed([unpack(ref(data))] * w, w)
    print(l, "1024 invalid and 512 valid boundary responses", flush=True)
    m = read("matrix" + l)
    original = runner(m)
    first = runner(
        m[: m.index(bytes.fromhex("7b07fe0010"), 14000)] + bytes.fromhex("6108185ff3")
    )
    code, patch = program(w)
    n = w * g
    for case in range(512):
        if case < 64:
            x = [
                b"".join(rng.randrange(Q).to_bytes(8, "big") for _ in range(256))
                for j in range(w)
            ]
            assert pack(b"".join(map(fw, x))) == packed([unpack(ref(z)) for z in x], w)

        def polynomial(idx):
            if case < 2:
                return [(Q - 1) * case] * 256
            if case == 2:
                return [(Q - 1) * ((i + idx) % 2) for i in range(256)]
            return [rng.randrange(Q) for i in range(256)]

        a = [polynomial(i) for i in range(n)]
        z = [polynomial(i + 1) for i in range(n)]
        buf = bytearray(code)
        for pos, i, j in patch:
            y = sum(
                (a[col][i] * scales[i] * (1 if col < n - 1 else -1) % Q)
                << (49 * (col % w))
                for col in range(j * w, (j + 1) * w)
            )
            sz = 29 if w == 5 else 22
            buf[pos : pos + sz] = (y << (11 if w == 5 else 0)).to_bytes(sz, "big")
        r = runner(bytes(buf))(
            b"".join(packed(z[j * w : j * w + w], w) for j in range(g))
        )
        hint = rng.randbytes(32)
        inp = (
            b"".join(map(split, z))
            + hint
            + poly(a[0])
            + b"".join(bytes(32) + poly(t) for t in a[1:])
        )
        assert first(inp) == r and fw(r + hint) == original(inp), (l, case)
    print(l, "64 packed transforms and 512 specialized rows match V23", flush=True)
