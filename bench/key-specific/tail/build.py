# SPDX-License-Identifier: MIT
"""Build the six tail layouts.

python3 tail/build.py [NAME...]   (from bench/key-specific, after the DFX65,
levels and glam replays, and tail/rows.py)

X (Osaka, 24,576-byte code): DFX65X2, DFX44X2, DFX87X2. The implementation
holds the host, the forward kernel or engine, the tail and the inverse. The
65 terminal and the SHAKE256 helper stay separate accounts, as in DFX and X.
The constructor of DFX65X2 builds its terminal from tail/Join65.sol.

G (EIP-7954, 65,536-byte code): DFX65G2, DFX44G2, DFX87G2. One
implementation holds everything, as in G.

With a slab key (after python3 slab/gen.py and python3 slab/gen4487.py):
DFQ65X2, DFQ44X2, DFQ87X2 and DFQ65G2, DFQ44G2, DFQ87G2, the same layouts
with one call per key contract in place of one per row, and the terminal of
slab/.

G3 (after python3 deep/gen.py, built only when named): DFQ65G3, DFQ44G3,
DFQ87G3, DFX44G3 and DFX87G3, the G2 layouts with the forward kernel of
deep/, which needs EIP-8024. They take the key contracts of their G2 layout.

Writes tail/NAME.sol, tail/NAME.yul and artifacts/NAME.bin.
"""
from pathlib import Path as P
import os, re, sys

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
os.chdir(ROOT)
sys.path[:0] = [str(HERE), str(ROOT / 'glam'), 'fusion']
import common
from common import H, ir_object, assemble, runtime_of, relocate, size_switch, straight
from kernels import shake_marker, SHAKE, join65x_source
from asm import ops
from layout import layout, LIMIT, SPEC
from host import host, derived, name, PLACEHOLDER
from tailgen import tail
from eth_utils import keccak

# An immutable that holds the implementation address, by layout.
SELF = {('X', 65): 'forward65', ('X', 44): 'forward44', ('X', 87): 'forward87',
        ('G', 65): 'f1600Helper', ('G', 44): 'f1600Helper', ('G', 87): 'f1600Helper'}


def immutable_id(source, variable, ir):
    """The immutable id of a state variable is its AST node id."""
    import json, subprocess as sp
    out = sp.check_output(common.ARGS[:1] + ['--ast-compact-json', *common.MAPS, source], text=True, cwd=ROOT, stderr=sp.DEVNULL)
    ids = []

    def walk(node):
        if isinstance(node, dict):
            if node.get('nodeType') == 'VariableDeclaration' and node.get('name') == variable and node.get('stateVariable'):
                ids.append(node['id'])
            for v in node.values():
                walk(v)
        elif isinstance(node, list):
            for v in node:
                walk(v)
    for part in out.split('======= ')[1:]:
        if part.startswith(source + ' ======='):
            walk(json.loads(part[part.index('{'):]))
    assert len(ids) == 1, (variable, ids)
    fid = str(ids[0])
    assert f'loadimmutable("{fid}")' in ir and f'setimmutable(' in ir
    return fid


def read(path):
    return bytes.fromhex(P(path).read_text())


def jump_fixups(code):
    """Rule of fast/build.py: every PUSH2 whose value is a JUMPDEST."""
    dest = {i for i, o, v, n in ops(code) if o == 0x5B}
    assert all(o not in (0x38, 0x39, 0x58) for i, o, v, n in ops(code)), 'code introspection'
    return [i + 1 for i, o, v, n in ops(code) if o == 0x61 and v in dest]


def forward65():
    """The forward kernel of fast/forward.hex and its relocatable jumps."""
    code = read('fast/forward.hex')
    return code, jump_fixups(code)


def terminal65():
    import generate as fusion
    code, template, params = fusion._terminal(31)
    want = re.search(r'K_JOIN_HASH = (0x[0-9a-f]+)', P('src/DFConstants.sol').read_text())[1]
    assert '0x' + keccak(code).hex() == want and straight(code)
    return code


def engine(level):
    """The 44/87 engine without its inverse entry, which the tail replaces,
    and with the 32-byte dispatch word of glam/levels.py on the challenge."""
    b = bytearray(read(f'levels/generated/engine{level}.hex'))
    at = bytes(b).rindex(b'\x5f' * 7 + b'\x7b')
    # ... JUMPDEST CALLDATASIZE PUSH2 2104 XOR PUSH2 entry JUMPI | inverse
    glue = bytes(b[at - 10:at])
    assert glue[:7] == H('5b366108381861') and glue[9] == 0x57, glue.hex()
    fw = b[:at - 10]
    assert fw[5] == 0x61 and fw[8] == 0x57 and int.from_bytes(fw[6:8], 'big') == len(fw)
    fw[6:8] = glue[7:9]
    b = fw
    start = bytes(b).index(H('3660801461'))
    assert b[start + 8:start + 14].hex() == '6108005f6020'
    draw = read(f'verity/generated/draw{level}.hex')
    lift = read('verity/generated/challengeLift.hex')
    end = bytes(b).index(draw) + len(draw) + 1 + len(lift)
    assert b[end - len(lift):end] == lift
    b[start + 2] = 160
    out = bytearray(); fix = []; positions = {}; loads = 0
    code = list(ops(bytes(b)))
    dest = {i for i, o, v, n in code if o == 0x5B}
    for k, (i, op, v, n) in enumerate(code):
        positions[i] = len(out)
        if op == 0x61 and v in dest:
            fix.append((len(out) + 1, v))
        if i == start + 11:
            assert op == 0x5F
            out.extend(H('6020')); continue
        if start < i < end and op in (0x5F, 0x60) and code[k + 1][1] == 0x35:
            out.extend((0x60, v + 32)); loads += 1; continue
        out.extend(b[i:i + 1 + n])
    assert loads == 4, loads
    for p_, v in fix:
        out[p_:p_ + 2] = positions[v].to_bytes(2, 'big')
    return bytes(out), [p_ for p_, v in fix]


def deep_forward(level):
    """The forward kernel or engine as deep/gen.py rewrites it: same entries,
    same jump rule, temporaries on the stack (EIP-8024)."""
    import json
    code = read(f'deep/generated/forward{level}.hex')
    return code, json.loads(P('deep/generated/forward.json').read_text())[str(level)]['rels']


def dispatcher(level, fork, callable_terminal, raw_prefix=b''):
    """Kernel mode, a direct call to the implementation. Every route but the
    last two needs a marker in the first four calldata bytes:

      0xface6501   forward kernel (65) or engine (44, 87)
      0xface6504   G: SHAKE256 of the bytes after the marker word

    G also routes two inputs that start with three zero bytes, by exact
    size: the 800-byte raw permutation state (register prefix of the helper,
    then its RAW label) and, where the terminal is still a call, the
    terminal input. Every ABI selector reaches Solidity."""
    if fork == 'X':
        return [H('5f3560e01c63face650114'), ('push2', 'fw'), H('57'), ('push2', 'end'), H('56')]
    sizes = [(800, 'raw')]
    if callable_terminal:
        sizes.insert(0, ({65: 12288, 44: 10240, 87: 8192}[level], 'term'))
    return ([H('5f3560e01c'),
             H('8063face650114'), ('push2', 'fw'), H('57'),
             H('8063') + SHAKE.to_bytes(4, 'big') + H('14'), ('push2', 'sk'), H('57'),
             H('8061010011'), ('push2', 'zero'), H('57'),
             H('50'), ('push2', 'end'), H('56'),
             ('label', 'zero'), H('50')] + size_switch(sizes, 'end')
            + [('label', 'raw'), raw_prefix, ('push2', 'sk_raw'), H('56')])


def link(ir, fid, disp_items, kernels, tail_asm, out_yul, spec, limit, helper_first, inner=None):
    """glam/common.link_safe plus the tail after the kernels. The Solidity
    code reaches it through the placeholder, replaced by PUSH2 tail JUMP.
    inner: dispatcher labels inside a kernel, {label: (kernel, offset)}."""
    tag = H('5b63c0ffee0750')
    asm = common.Asm(disp_items)
    assert ir.count(PLACEHOLDER) == 1

    def source(target):
        return ir.replace(PLACEHOLDER, f'verbatim_0i_0o(hex"61{target:04x}56")\n invalid()')

    def block(disp, blobs, t):
        body = '\n'.join(f'  verbatim_0i_0o(hex"5b{b.hex()}")' for b in blobs)
        return f'''if eq(address(), loadimmutable("{fid}")) {{
  verbatim_0i_0o(hex"{disp.hex()}")
{body}
  verbatim_0i_0o(hex"{t.hex()}")
  verbatim_0i_0o(hex"{tag.hex()}")
 }}'''
    d0 = asm.bytes(0, {})
    t0 = tail_asm.bytes(0, None)
    bin1 = assemble(source(0), block(d0, [k[1] for k in kernels], t0), out_yul)
    rt1 = runtime_of(bin1, spec, helper_first)
    where = {}
    for kname, code, rels in kernels:
        assert rt1.count(code) == 1, kname
        where[kname] = rt1.find(code)
    assert rt1.count(tag) == 1 and rt1.count(d0) == 1 and rt1.count(t0) == 1
    base = rt1.find(d0)
    tail_base = rt1.find(t0)
    ext = {n: w - 1 for n, w in where.items()}
    ext['end'] = rt1.find(tag)
    for label, (kname, offset) in (inner or {}).items():
        ext[label] = where[kname] + offset
    disp = asm.bytes(base, ext)
    assert len(disp) == len(d0)
    final = [relocate(code, rels, where[kname]) for kname, code, rels in kernels]
    t = tail_asm.bytes(tail_base, {})
    assert len(t) == len(t0) and t[0] == 0x5B
    bin2 = assemble(source(tail_base), block(disp, final, t), out_yul)
    rt2 = runtime_of(bin2, spec, helper_first)
    assert len(rt2) == len(rt1) <= limit, (len(rt2), limit)
    assert rt2.find(disp) == base and rt2.find(tag) == ext['end'] and rt2.find(t) == tail_base
    for (kname, code, rels), f in zip(kernels, final):
        assert rt2.find(f) == where[kname], kname
    jump = H('61') + tail_base.to_bytes(2, 'big') + H('56fe')
    assert rt2.count(jump) >= 1, 'jump to the tail'
    where['tail'] = tail_base
    return bin2, rt2, where


def build(level, fork, key='rows', gen=2):
    """key: 'rows', or 'slabs' for the layouts whose key is compiled by slab/.
    gen 3 (G): the forward kernel keeps its temporaries on the stack (deep/)."""
    l = layout(level, fork, key, gen)
    n = name(level, fork, key, gen)
    for file, text in derived().items():
        P(f'tail/{file}').write_text(text)
    if (level, fork, key) == (65, 'X', 'rows'):
        P('tail/Join65.sol').write_text(join65x_source())
    P(f'tail/{n}.sol').write_text(host(l))
    ir = ir_object(f'tail/{n}.sol', n)
    deployed = ir[ir.index('_deployed" {'):]
    assert 'mstore(64, memoryguard(0x80))' in deployed, 'no variable was moved to memory'
    fid = immutable_id(f'tail/{n}.sol', SELF[fork, level], ir)
    if gen == 3:
        fw = ('fw',) + deep_forward(level)
    elif level == 65:
        fw = ('fw',) + forward65()
    else:
        fw = ('fw',) + engine(level)
    kernels = []
    term = None
    inner = {}
    prefix = b''
    if fork == 'G':
        sk, sk_rels, prefix, raw = shake_marker()
        inner['sk_raw'] = ('sk', raw)
        term = terminal65() if level == 65 else read(f'levels/generated/pack{level}.hex')
        if key == 'slabs':
            # The terminal of slab/: same input as the terminal it replaces.
            term = read('slab/generated/terminal.hex' if level == 65 else f'slab/generated/terminal{level}.hex')
        assert straight(term)
        kernels.append(('sk', sk, sk_rels))
        if not l['term_inline']:
            kernels.append(('term', term, []))
    kernels.append(fw)
    disp = dispatcher(level, fork, fork == 'G' and not l['term_inline'], prefix)
    bin2, rt2, where = link(ir, fid, disp, kernels, tail(l, term), f'tail/{n}.yul', SPEC[fork], LIMIT[fork], fork == 'X', inner)
    P(f'artifacts/{n}.bin').write_text(bin2.hex())
    print(n, 'runtime', len(rt2), 'spare', LIMIT[fork] - len(rt2), where)


if __name__ == '__main__':
    wanted = sys.argv[1:]
    for fork in 'XG':
        for level, key in ((65, 'rows'), (44, 'rows'), (87, 'rows'), (65, 'slabs'), (44, 'slabs'), (87, 'slabs')):
            if not wanted or name(level, fork, key) in wanted:
                build(level, fork, key)
    # G3, only by name: needs python3 deep/gen.py.
    for level, key in ((65, 'slabs'), (44, 'rows'), (87, 'rows'), (44, 'slabs'), (87, 'slabs')):
        if name(level, 'G', key, 3) in wanted:
            build(level, 'G', key, 3)
