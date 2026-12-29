#!/usr/bin/env python3
"""L20b: first pass of the port of an L18b/L18e/L18f host proof file of DFQ87G3 to DFQ44G3.

Every numeric literal (decimal or 0x-hex) that is a program counter of the DFQ87G3 host (an instruction of
[0, 870) or [56858, 59844), aligned op for op with DFQ44G3's [0, 870) and [58189, 61028) by difflib on the
opcode sequence) and lies in [50815, 59844] is replaced by the DFQ44G3 pc (the tail entry 50815 -> 50156);
the names of the 87 host are renamed. The ML-DSA-87 -> 44 mathematics (sizes, memory map, tau) is then
edited by hand. Run from the ks16/bench/key-specific root (reads artifacts/DFQ87G3.bin, DFQ44G3.bin).
Usage: l20b_port.py IN OUT"""
import re, sys, difflib

def load(name):
    raw = bytes.fromhex(open("artifacts/%s.bin" % name).read().strip())
    assert len(raw) == {"DFQ87G3": 59969, "DFQ44G3": 61153}[name]
    return raw[71:]

def decode(code, a, z):
    out = []; p = a
    while p < z:
        op = code[p]; n = op - 0x5f if 0x60 <= op <= 0x7f else 0
        out.append((p, op)); p += 1 + n
    return out

def main():
    src, dst = sys.argv[1], sys.argv[2]
    r87 = load("DFQ87G3"); r44 = load("DFQ44G3")
    A = decode(r87, 0, 870) + decode(r87, 56858, 59844)
    B = decode(r44, 0, 870) + decode(r44, 58189, 61028)
    sm = difflib.SequenceMatcher(None, [o for _, o in A], [o for _, o in B], autojunk=False)
    PM = {}
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == 'equal':
            for k in range(i2 - i1): PM[A[i1 + k][0]] = B[j1 + k][0]
    PM[59844] = 61028; PM[50815] = 50156
    t = open(src).read()
    def sub(m):
        s = m.group(0); v = int(s, 16) if s.lower().startswith("0x") else int(s)
        if 50815 <= v <= 59844 and v in PM:
            w = PM[v]
            return hex(w) if s.lower().startswith("0x") else str(w)
        return s
    t = re.sub(r"(?<![\w.])(0x[0-9a-fA-F]+|\d+)(?![\w.])", sub, t)
    for a, b in [("HostCode87G", "HostCode44G"), ("HostEnv87G3S", "HostEnv44G3S"), ("TailSpec87G3S", "TailSpec44G3S"),
                 ("SelfCall87G", "SelfCall44G"), ("FwdSpec87G", "L19e.FwdSpec44G"), ("namespace L18e", "namespace L20b"),
                 ("namespace L18b", "namespace L20b"), ("end L18e", "end L20b"), ("end L18b", "end L20b"),
                 ("StageTail87G", "StageTail44G")]:
        t = t.replace(a, b)
    open(dst, "w").write(t)

if __name__ == "__main__":
    main()
