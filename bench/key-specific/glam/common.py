# SPDX-License-Identifier: MIT
"""Shared linking helpers for glam/build.py and glam/levels.py."""
from pathlib import Path as P
import json, os, re, subprocess as sp, sys, tempfile
from eth_utils import keccak, to_checksum_address

ROOT = P(__file__).resolve().parents[1]
ARGS = ['solc', '--optimize', '--optimize-runs', '3000', '--evm-version', 'osaka']
MAPS = ['InterfaceVerifier/=lib/InterfaceVerifier/src/', 'forge-std/=lib/forge-std/src/', 'sstore2/=lib/sstore2/contracts/']
KSBENCH = os.environ.get('KSBENCH', str(ROOT / 'glam/ksbench/target/release/ksbench'))


def ops(b):
    i = 0
    while i < len(b):
        n = b[i] - 95 if 95 <= b[i] <= 127 else 0
        yield i, b[i], int.from_bytes(b[i + 1:i + 1 + n], 'big')
        i += 1 + n
    assert i == len(b)


def straight(code):
    """No jump, no code introspection: the bytes run unchanged at any offset."""
    return all(op not in (0x56, 0x57, 0x58, 0x38, 0x39) for i, op, v in ops(code))


def jump_targets(code):
    """Rule of fast/build.py: every PUSH2 whose value is a JUMPDEST."""
    dest = {i for i, o, v in ops(code) if o == 0x5B}
    assert all(o not in (0x38, 0x39, 0x58) for i, o, v in ops(code)), 'code introspection'
    return [i + 1 for i, o, v in ops(code) if o == 0x61 and v in dest]


def relocate(code, rels, base):
    out = bytearray(code)
    for p in rels:
        out[p:p + 2] = (int.from_bytes(code[p:p + 2], 'big') + base).to_bytes(2, 'big')
    return bytes(out)


def shake():
    """The ML-DSA SHAKE256 helper of fast/f1600_65.hex and its label fixups."""
    sys.path[:0] = [str(ROOT / 'shake'), str(ROOT / 'pythonref')]
    cwd = os.getcwd()
    os.chdir(ROOT)
    import gen_f1600_65 as g
    captured = {}
    orig = g.link_sponge

    def spy(emitter, obj):
        captured['fixups'] = list(emitter.fixups)
        return orig(emitter, obj)
    g.link_sponge = spy
    try:
        code, labels = g.build()
    finally:
        g.link_sponge = orig
        os.chdir(cwd)
    assert code == bytes.fromhex((ROOT / 'fast/f1600_65.hex').read_text()), 'helper differs from fast/f1600_65.hex'
    rels = [pos for pos, name in captured['fixups']]
    for pos, name in captured['fixups']:
        if name != 'TAIL16':
            assert code[int.from_bytes(code[pos:pos + 2], 'big')] == 0x5B, (pos, name)
    assert all(op not in (0x38, 0x39, 0x58) for i, op, v in ops(code))
    return code, rels


def ir_object(source, name):
    ir = sp.check_output(ARGS + ['--via-ir', '--ir-optimized', *MAPS, source], text=True, cwd=ROOT)
    ir = ir[ir.index(f'object "{name}_'):]
    for stop in ('\nOptimized IR:', '\n======='):
        if stop in ir:
            ir = ir[:ir.index(stop)]
    return ir


def immutable_id(ir, assignment):
    pat = r'setimmutable\(_\d+, "(\d+)", mload\(/\*\* @src [0-9:]+  "' + re.escape(assignment) + r'" \*/'
    return re.search(pat, ir)[1]


def assemble(ir, insert, out_yul):
    entry = ir.index('code {', ir.index('_deployed" {')) + 6
    t = ir[:entry] + '\n' + insert + '\n' + ir[entry:]
    P(out_yul).write_text("\n".join(line.rstrip() for line in t.rstrip().splitlines()) + "\n")
    out = sp.check_output(ARGS + ['--strict-assembly', '--bin', str(out_yul)], text=True)
    return bytes.fromhex(out.strip().splitlines()[-1])


def runtime_of(creation, spec='AMSTERDAM', helper_first=False):
    """Deploy in revm and return the runtime. With helper_first, deploy the
    SHAKE helper first and pass its address as the constructor argument."""
    sender = '0x' + '11' * 20
    rlp = bytes([0xd6, 0x94]) + bytes.fromhex(sender[2:])
    addr = lambda n: to_checksum_address('0x' + keccak(rlp + (b'\x80' if n == 0 else bytes([n])))[12:].hex())
    deploy = []
    if helper_first:
        deploy.append({'init': (ROOT / 'fast/f1600_65_init.hex').read_text().strip(), 'expect': addr(0)})
        creation = creation + bytes(12) + bytes.fromhex(addr(0)[2:])
    deploy.append({'init': creation.hex(), 'expect': addr(len(deploy))})
    sc = {'sender': sender, 'spec': spec, 'deploy': deploy, 'accounts': [], 'calls': []}
    with tempfile.NamedTemporaryFile('w', suffix='.json', delete=False) as fh:
        json.dump(sc, fh)
    out = sp.check_output([KSBENCH, 'code', fh.name], text=True, stderr=sp.DEVNULL)
    os.unlink(fh.name)
    return bytes.fromhex(out.splitlines()[-1].split()[1])


class Asm:
    """Tiny assembler with labels. Items: bytes, ('label', name), ('push2', name)."""

    def __init__(self, items):
        self.items = items

    def bytes(self, base, external):
        labels, pos = {}, base
        for i in self.items:
            if isinstance(i, tuple):
                if i[0] == 'label':
                    labels[i[1]] = pos
                pos += 1 if i[0] == 'label' else 3
            else:
                pos += len(i)
        out = bytearray()
        for i in self.items:
            if isinstance(i, tuple):
                if i[0] == 'label':
                    out.append(0x5B)
                else:
                    t = labels.get(i[1], external.get(i[1], 0))
                    out += b'\x61' + t.to_bytes(2, 'big')
            else:
                out += i
        return bytes(out)


# Route markers in the first four calldata bytes of a kernel-mode call:
# 0xface6501 engine/forward (z, hints, challenge word, 44/87 inverse),
# 0xface6502 inverse of 65, 0xface6503 trampoline. No ABI selector of the
# verifiers equals one of them or starts with a zero byte.
H = bytes.fromhex

def trampoline():
    """Strip the 32-byte marker word and STATICCALL the implementation with the
    rest. CALLER equals ADDRESS in that frame, which only this code can do."""
    return [('label', 'tramp'), H('50'),  # POP w
            H('3660209003'),              # n = CALLDATASIZE - 32
            H('8060205f37'),              # CALLDATACOPY(0, 32, n)
            H('5f5f825f305afa'),          # STATICCALL(gas, self, 0, n, 0, 0)
            H('3d5f5f3e'),                # RETURNDATACOPY(0, 0, rds)
            ('push2', 'tramp_ok'), H('57'),
            H('3d5ffd'),                  # REVERT(0, rds)
            ('label', 'tramp_ok'), H('3d5ff3')]


def size_switch(cases, default):
    """CALLDATASIZE on top of a clean stack: exact sizes to targets."""
    items = [H('36')]
    for size, target in cases:
        items += [H('80'), b'\x61' + size.to_bytes(2, 'big'), H('14'), ('push2', target), H('57')]
    items += [H('50'), ('push2', default), H('56')]
    return items


def link_safe(ir, fid, disp_items, kernels, out_yul, spec, limit, helper_first=False):
    """Kernel-mode block: dispatcher, kernels after a JUMPDEST each, then the
    'end' JUMPDEST where every non-kernel call resumes the Solidity code.
    kernels: [(name, code, rels)]. Returns (creation, runtime, offsets)."""
    tag = H('5b63c0ffee0750')  # JUMPDEST PUSH4 tag POP: unique 'end'
    asm = Asm(disp_items)

    def block(disp, blobs):
        body = '\n'.join(f'  verbatim_0i_0o(hex"5b{b.hex()}")' for b in blobs)
        return f'''if eq(address(), loadimmutable("{fid}")) {{
  verbatim_0i_0o(hex"{disp.hex()}")
{body}
  verbatim_0i_0o(hex"{tag.hex()}")
 }}'''
    d0 = asm.bytes(0, {})
    bin1 = assemble(ir, block(d0, [k[1] for k in kernels]), out_yul)
    rt1 = runtime_of(bin1, spec, helper_first)
    where = {}
    for name, code, rels in kernels:
        assert rt1.count(code) == 1, name
        where[name] = rt1.find(code)
    assert rt1.count(tag) == 1 and rt1.count(d0) == 1
    base = rt1.find(d0)
    ext = {n: w - 1 for n, w in where.items()}
    ext['end'] = rt1.find(tag)
    disp = asm.bytes(base, ext)
    assert len(disp) == len(d0)
    final = [relocate(code, rels, where[name]) for name, code, rels in kernels]
    bin2 = assemble(ir, block(disp, final), out_yul)
    rt2 = runtime_of(bin2, spec, helper_first)
    assert len(rt2) == len(rt1) <= limit, (len(rt2), limit)
    assert rt2.find(disp) == base and rt2.find(tag) == ext['end']
    for (name, code, rels), f in zip(kernels, final):
        assert rt2.find(f) == where[name], name
    return bin2, rt2, where
