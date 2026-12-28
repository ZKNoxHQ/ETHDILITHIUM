#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L16f generator: the key contract of DFS44G3C (sring/slab.py, compact form) as a Lean program template.

  python3 tools/l16f_gen.py            write the Lean files
  python3 tools/l16f_gen.py --check    compare them with what would be written, and check the artifacts

KSROOT: $KS16ROOT or /home/user/l0/ks16/bench/key-specific (keyspecific2 aa1686a, sring 1.0.1).
Reads sring/generated/slab44c.json (sha256 of sring/checksums): the template of the compact form (code with zero
constants, 1280 patches), decodes its instructions (EIP-8024 DUPN/SWAPN/EXCHANGE included), re-encodes them and
compares byte for byte. Each PUSH28 of a patch (n, row, column) becomes `.key n i j`; JUMP and JUMPDEST are
`.other 0x56` / `.other 0x5b`. The program is cut into atoms (straight-line pieces, single JUMP / JUMPDEST /
RETURN atoms) and the execution of each class n0 is written as a path through the atoms (`CI`): the pieces of
the class, and for each of its four rows the call of the subroutine zd (JUMP to zd, its body, JUMP back to the
JUMPDEST after the call). The ACVP ML-DSA-44 sigVer key of L5j (tgId 1, tcId 3) is compiled by sring/key-s.mjs
with SRING_SLAB=compact (tools/l16c_key.mjs ... compact); the code must equal the template filled with L16c's
1280 constants (acvpTab), byte for byte, and its last 64 bytes are tr.
"""
import json, os, sys, subprocess, hashlib

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KS = os.environ.get('KS16ROOT', '/home/user/l0/ks16/bench/key-specific')
CHECK = '--check' in sys.argv
OUT = {}
SIZE = 47659


def emit(path, text):
    OUT[path] = text


def decode(code):
    ops, pc = [], 0
    while pc < len(code):
        o = code[pc]
        if 0x5f <= o <= 0x7f:
            n = o - 0x5f
            ops.append((pc, 'push', n, int.from_bytes(code[pc + 1:pc + 1 + n], 'big')))
            pc += 1 + n
        elif o in (0xe6, 0xe7, 0xe8):
            ops.append((pc, o, code[pc + 1]))
            pc += 2
        else:
            ops.append((pc, o))
            pc += 1
    return ops


NAMES = {0x01: 'add', 0x02: 'mul', 0x03: 'sub', 0x06: 'mod', 0x09: 'mulmod', 0x16: 'and', 0x17: 'or', 0x18: 'xor',
         0x1b: 'shl', 0x1c: 'shr', 0x35: 'cdl', 0x51: 'mload', 0x52: 'mstore', 0x50: 'pop', 0xf3: 'ret'}
JUMP, JUMPDEST, RET, POP = 0x56, 0x5b, 0xf3, 0x50


def encode(op):
    if op[1] == 'push':
        return bytes([0x5f + op[2]]) + op[3].to_bytes(op[2], 'big')
    if op[1] in (0xe6, 0xe7, 0xe8):
        return bytes([op[1], op[2]])
    return bytes([op[1]])


def lean_op(op):
    o = op[1]
    if o == 'push':
        return f'.d (.op (.push {op[2]} {op[3]}))'
    if o == 0xe6:
        return f'.d (.dupn {op[2]})'
    if o == 0xe7:
        return f'.d (.swapn {op[2]})'
    if o == 0xe8:
        return f'.d (.exch {op[2]})'
    if 0x80 <= o <= 0x8f:
        return f'.d (.op (.dup {o - 0x7f}))'
    if 0x90 <= o <= 0x9f:
        return f'.d (.op (.swap {o - 0x8f}))'
    if o in (JUMP, JUMPDEST):
        return f'.d (.op (.other {o}))'
    return f'.d (.op .{NAMES[o]})'


def lean_list(name, items, typ='List TI'):
    return f'def {name} : {typ} := [' + ', '.join(items) + ']\n'


def checksum(rel):
    sums = dict(l.split()[::-1] for l in open(os.path.join(KS, 'sring/checksums')) if l.strip())
    data = open(os.path.join(KS, rel), 'rb').read()
    assert hashlib.sha256(data).hexdigest() == sums[rel], rel + ': sha256 differs from sring/checksums'


def template():
    checksum('sring/generated/slab44c.json')
    t = json.load(open(os.path.join(KS, 'sring/generated/slab44c.json')))
    assert t['mode'] == 'compact' and t['size'] == SIZE and len(t['patches']) == 1280
    code = bytes.fromhex(t['code'])
    assert len(code) == SIZE
    ops = decode(code)
    assert b''.join(encode(o) for o in ops) == code
    patch = {at: (n, i, j) for at, n, i, j in t['patches']}
    items = []
    for op in ops:
        if op[1] == 'push' and op[2] == 28 and op[0] + 1 in patch:
            assert op[3] == 0
            n, i, j = patch[op[0] + 1]
            items.append(f'.key {n} {i} {j}')
        else:
            items.append(lean_op(op))
    assert sum(1 for x in items if x.startswith('.key')) == 1280
    kinds = [o[1] for o in ops]
    # cuts: the residents, the class boundaries (after 40 POPs), around each JUMP, JUMPDEST and RETURN
    assert all(k == 'push' for k in kinds[:8])
    cuts = {0, 8, len(ops)}
    cls_start = [8]
    i = 8
    for c in range(8):
        j = i
        while not all(k == POP for k in kinds[j:j + 40]):
            j += 1
        i = j + 40
        cls_start.append(i)
        cuts.add(i)
    for k, kd in enumerate(kinds):
        if kd in (JUMP, JUMPDEST, RET):
            cuts.add(k)
            cuts.add(k + 1)
    cuts = sorted(cuts)
    atoms = [(a, b) for a, b in zip(cuts, cuts[1:]) if b > a]
    first = {a: n for n, (a, b) in enumerate(atoms)}
    pcs = [o[0] for o in ops] + [len(code)]
    offs = [pcs[a] for a, b in atoms]
    kind = lambda n: kinds[atoms[n][0]] if atoms[n][1] - atoms[n][0] == 1 else None
    # the subroutine: after RETURN, JUMPDEST zd, the body, JUMP
    kret = [n for n in range(len(atoms)) if kind(n) == RET]
    assert len(kret) == 1
    kret = kret[0]
    kzd, kbody, kbj = kret + 1, kret + 2, kret + 3
    assert kind(kzd) == JUMPDEST and kind(kbj) == JUMP and kbj == len(atoms) - 1
    zd = offs[kzd]
    assert zd == 47478
    # the pushes of the subroutine address before each call JUMP, and the return labels
    paths = []
    for c in range(8):
        n = first[cls_start[c]]
        end = first[cls_start[c + 1]]
        p = []
        while n < end:
            if kind(n) == JUMP:
                assert kind(n + 1) == JUMPDEST
                assert ops[atoms[n][0] - 1][1] == 'push' and ops[atoms[n][0] - 1][3] == zd
                p += [f'.jmp {n} {kzd}', f'.seg {kbody}', f'.jmp {kbj} {n + 1}']
                n += 2
            else:
                assert kind(n) not in (JUMPDEST, RET)
                p.append(f'.seg {n}')
                n += 1
        paths.append(p)
    kend = first[cls_start[8]]
    assert kend + 1 == kret and atoms[kend][1] - atoms[kend][0] == 2
    jds = [offs[n] for n in range(len(atoms)) if kind(n) == JUMPDEST]
    assert len(jds) == 33
    # every return label pushed once, before its call
    labels = sorted(o[3] for o in ops if o[1] == 'push' and o[2] == 2 and o[3] in jds and o[3] != zd)
    assert labels == sorted(j for j in jds if j != zd)
    src = ['/- SPDX-License-Identifier: MIT',
           '   Generated by tools/l16f_gen.py from sring/generated/slab44c.json (keyspecific2 aa1686a, sring 1.0.1). Do not edit.',
           f'   The key contract of DFS44G3C, compact form ({SIZE:,} bytes, {len(ops):,} instructions), cut into {len(atoms)} atoms',
           '   (`slabCAtoms`; the code is `slabCProg = slabCAtoms.flatten`): the residents, the pieces of the eight classes',
           '   between the JUMPs and JUMPDESTs of the 32 calls of the subroutine zd, PUSH2 8192 PUSH0, RETURN, and the',
           '   subroutine (JUMPDEST zd, its body, JUMP). `clsPath c`: the execution of class c as a path through the',
           '   atoms. The PUSH28 of the constant of (point n, row i, column j) is `.key n i j`. -/',
           'import L16f.SymJ', 'set_option autoImplicit false', '', 'namespace L16f', 'open MLDSA.KS.Evm MLDSA.KS.Deep L16c', '']
    for n, (a, b) in enumerate(atoms):
        src.append(lean_list(f'cA{n}', items[a:b]))
    src.append('/-- The atoms of the template. -/')
    src.append('def slabCAtoms : List (List TI) := [' + ', '.join(f'cA{n}' for n in range(len(atoms))) + ']\n')
    src.append('/-- The whole template. -/\ndef slabCProg : List TI := slabCAtoms.flatten\n')
    src.append('/-- The 33 jump destinations: the return labels of the 32 calls and zd. -/')
    src.append(lean_list('slabCJD', [str(x) for x in jds], 'List Nat'))
    src.append('/-- The first atom of class c (c = 8: PUSH2 8192, PUSH0) and its address. -/')
    src.append('def clsAtom : Nat → Nat\n' + ''.join(f'  | {c} => {first[cls_start[c]]}\n' for c in range(8)) + f'  | _ => {kend}\n')
    src.append('def clsPc : Nat → Nat\n' + ''.join(f'  | {c} => {offs[first[cls_start[c]]]}\n' for c in range(8)) + f'  | _ => {offs[kend]}\n')
    src.append(f'/-- Atoms: the end (PUSH2 8192, PUSH0), RETURN. -/\ndef kEnd : Nat := {kend}\ndef kRet : Nat := {kret}\n')
    for c in range(8):
        src.append(f'def clsPath{c} : List CI := [' + ', '.join(paths[c]) + ']\n')
    src.append('/-- The path of class c. -/')
    src.append('def clsPath : Nat → List CI\n' + ''.join(f'  | {c} => clsPath{c}\n' for c in range(7)) + '  | _ => clsPath7\n')
    src.append('end L16f\n')
    emit('L16f/SlabCT.lean', '\n'.join(src))
    return t, code, atoms, pcs


def acvp_pk():
    d = json.load(open(os.path.join(ROOT, 'tests/KAT/ACVP_ML-DSA-44_sigVer-FIPS204.json')))
    g = [g for g in d['testGroups'] if g['tgId'] == 1][0]
    t = [t for t in g['tests'] if t['tcId'] == 3][0]
    return t['pk'] if 'pk' in t else g['pk']


def inline_consts():
    """L16c's acvpTab (the constants of the inline form for the same key), read from L16c/SlabK.lean."""
    s = open(os.path.join(ROOT, 'L16c/SlabK.lean')).read()
    a = s.index('def acvpTab : List Nat := [') + len('def acvpTab : List Nat := [')
    return [int(x) for x in s[a:s.index(']', a)].split(',')]


def keyed(t, code, atoms, pcs):
    pk = acvp_pk()
    out = subprocess.run(['node', os.path.join(ROOT, 'tools/l16c_key.mjs'), KS, pk.lower(), 'compact'],
                         capture_output=True, text=True, check=True).stdout.strip()
    full = bytes.fromhex(out)
    assert len(full) == SIZE + 64
    body, tr = full[:SIZE], full[SIZE:]
    tab = inline_consts()
    filled = bytearray(code)
    for at, n, i, j in t['patches']:
        v = int.from_bytes(body[at:at + 28], 'big')
        assert v == tab[20 * n + 5 * i + j], 'compact constant differs from the inline one'
        filled[at:at + 28] = body[at:at + 28]
    assert bytes(filled) == body, 'key-s.mjs changes bytes outside the patches'
    src = ['/- SPDX-License-Identifier: MIT',
           '   Generated by tools/l16f_gen.py: the compact key contract of the ACVP ML-DSA-44 sigVer key of L5j (tgId 1,',
           '   tcId 3) compiled by sring/key-s.mjs with SRING_SLAB=compact (keyspecific2 aa1686a, sring 1.0.1). Do not edit.',
           f'   acvpCodeC: the {SIZE:,} bytes of the code, in nine chunks (acvpCB0..acvpCB8: the atoms of each class, the',
           '   residents with class 0, the end and the subroutine with the last); the constants are L16c\'s `acvpTab`',
           '   (checked by the generator). The root contract is this code, then tr = acvpTrC. -/',
           'set_option autoImplicit false', '', 'namespace L16f', '']
    # chunks of atoms: [0, clsAtom 1), [clsAtom 1, clsAtom 2), ..., [clsAtom 7, end]
    ends = [n for n, (a, b) in enumerate(atoms) if a in CLS]
    bounds = [0] + ends[1:8] + [len(atoms)]
    names = []
    for c in range(8):
        lo, hi = bounds[c], bounds[c + 1]
        names.append(f'acvpCB{c}')
        src.append(f'/-- Atoms {lo} .. {hi - 1}. -/')
        src.append(lean_list(f'acvpCB{c}', [str(x) for x in body[pcs[atoms[lo][0]]:pcs[atoms[hi - 1][1]]]], 'List Nat'))
    src.append('def acvpCodeC : List Nat := ' + ' ++ '.join(names) + '\n')
    src.append(f'def acvpChunk : Nat → Nat × Nat\n' + ''.join(f'  | {c} => ({bounds[c]}, {bounds[c + 1]})\n' for c in range(7)) +
               f'  | _ => ({bounds[7]}, {bounds[8]})\n')
    src.append(lean_list('acvpTrC', [str(x) for x in tr], 'List Nat'))
    src.append('end L16f\n')
    emit('L16f/SlabCK.lean', '\n'.join(src))


CLS = set()


def main():
    t, code, atoms, pcs = template()
    # the class starts (instruction indices) for the chunking of the ACVP bytes
    s = OUT['L16f/SlabCT.lean']
    a = s.index('def clsAtom')
    for line in s[a:].split('\n')[1:9]:
        CLS.add(atoms[int(line.split('=>')[1])][0])
    keyed(t, code, atoms, pcs)
    bad = 0
    for path, text in OUT.items():
        full = os.path.join(ROOT, path)
        if CHECK:
            ok = os.path.exists(full) and open(full).read() == text
            print(('ok  ' if ok else 'DIFF') + ' ' + path)
            bad += not ok
        else:
            open(full, 'w').write(text)
            print('wrote ' + path)
    if CHECK and bad:
        sys.exit(1)


if __name__ == '__main__':
    main()
