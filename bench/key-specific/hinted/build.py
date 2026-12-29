# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Build the hinted verifiers and their helpers.

python3 hinted/build.py [NAME...]   (from bench/key-specific, solc in the PATH)

Each verifier is derived from a committed one, whose generators and artifacts
are left as they are. It reads the same key contracts.

  Osaka    DFQ44X2H, DFQ65X2H, DFQ87X2H   from DFQ44X2, DFQ65X2, DFQ87X2
  Bogota   DFS44G3H, DFQ65G3H, DFQ87G3H   from DFS44G3, DFQ65G3, DFQ87G3

Changes to the host and to the tail:

  * the signature is followed by the 600 bytes of the hint (hint.py);
  * the constructor takes the helper of helper.py and pins its code hash;
  * mu is no longer hashed on its own. 44, 65: the transcript goes with w1 and
    the hint in the last call. 87: pass 1 gives the SampleInBall block and the
    state for the last call;
  * the reply is positive if the digest is c_tilde and the hint is right.

Writes hinted/generated/{NAME.sol, NAME.yul, helper*.hex} and artifacts/NAME.bin,
artifacts/hinted-helper*.bin (creation code).

python3 hinted/build.py --refill   writes to out/hinted the Bogota verifiers
used by refill.mjs. They ask an account of the scenario, MOCK, for the
SampleInBall stream instead of themselves; nothing else changes.
"""
from pathlib import Path as P
import json, os, re, subprocess as sp, sys, tempfile

HERE = P(__file__).resolve().parent
ROOT = HERE.parent
os.chdir(ROOT)
sys.path[:0] = [str(HERE), str(ROOT / 'sring'), str(ROOT / 'tail'), str(ROOT / 'glam'), str(ROOT / 'keccak4x'), 'fusion']
from eth_utils import keccak, to_checksum_address
import importlib.util
import host as th             # tail/host.py
import common
from common import ir_object, H
from asm import Asm
from kernels import shake_marker
from layout import layout, LIMIT, SPEC
from tailgen import tail
import helper as hh
import keccak4x

_spec = importlib.util.spec_from_file_location('tail_build', ROOT / 'tail/build.py')
tb = importlib.util.module_from_spec(_spec)      # tail/build.py: this file is a `build` too
_spec.loader.exec_module(tb)

HINT = 600
REFILL = sys.argv[1:] == ['--refill']
OUT = P('out/hinted' if REFILL else 'hinted/generated')
ARTIFACTS = OUT if REFILL else P('artifacts')
MOCK = '0x00000000000000000000000000000000000f111e'
BASE = {'DFQ44X2H': (44, 'X'), 'DFQ65X2H': (65, 'X'), 'DFQ87X2H': (87, 'X'),
        'DFS44G3H': (44, 'G'), 'DFQ65G3H': (65, 'G'), 'DFQ87G3H': (87, 'G')}


def once(src, old, new, count=1):
    assert src.count(old) == count, (old, src.count(old))
    return src.replace(old, new)


def cut(src, start, end, new=''):
    """Replace src[start .. end) by new; both marks are unique after `start`."""
    assert src.count(start) == 1, start
    a = src.index(start)
    return src[:a] + new + src[src.index(end, a):]


def rebase(src, folder):
    """Relative imports of a source of `folder`, written for hinted/generated."""
    return re.sub(r'from "(\.\.?/[^"]*)"', lambda m: f'from "{os.path.relpath(os.path.normpath(os.path.join(folder, m[1])), OUT)}"', src)


# --- helpers -----------------------------------------------------------------

def helper_name(level, fork):
    return f'helper{87 if level == 87 else 65}{fork.lower()}'


def creation(runtime):
    """PUSH3 size DUP1 PUSH1 11 PUSH0 CODECOPY PUSH0 RETURN, then the runtime."""
    return b'\x62' + len(runtime).to_bytes(3, 'big') + H('80600b5f395ff3') + runtime


def permutation(fork):
    """The four-way Keccak-f of ../keccak4x on interleaved states: a loop on
    Osaka, straight-line code on a deep stack (EIP-8024) on Bogota."""
    def code(A, B):
        k = keccak4x.perm(A, B, 'loop' if fork == 'X' else 'resident', layout='bits')
        return k.code, k.relocs
    return code


def helpers():
    """The four helper runtimes: {name: bytes}."""
    out = {}
    for kind in (65, 87):
        for fork in 'XG':
            legacy = common.shake() if (kind, fork) == (65, 'X') else None
            code = hh.build(kind, permutation(fork), legacy)
            name = helper_name(kind, fork)
            assert len(code) <= LIMIT[fork], (name, len(code))
            out[name] = code
            print(name, 'runtime', len(code), 'spare', LIMIT[fork] - len(code), file=sys.stderr)
    return out


def runtime_of(helper):
    """glam/common.runtime_of with the helper of the hinted verifiers."""
    def run(code, spec, helper_first):
        assert helper_first
        sender = '0x' + '11' * 20
        rlp = bytes([0xD6, 0x94]) + H(sender[2:])
        addr = lambda n: to_checksum_address('0x' + keccak(rlp + (b'\x80' if n == 0 else bytes([n])))[12:].hex())
        deploy = [{'init': creation(helper).hex(), 'expect': addr(0)},
                  {'init': (code + bytes(12) + H(addr(0)[2:])).hex(), 'expect': addr(1)}]
        with tempfile.NamedTemporaryFile('w', suffix='.json', delete=False) as fh:
            json.dump({'sender': sender, 'spec': spec, 'deploy': deploy, 'accounts': [], 'calls': []}, fh)
        out = sp.check_output([common.KSBENCH, 'code', fh.name], text=True, stderr=sp.DEVNULL)
        os.unlink(fh.name)
        return H(out.splitlines()[-1].split()[1])
    return run


# --- hosts ---------------------------------------------------------------------

def arrange(l):
    """Addresses of the hinted layout, over those of the committed one."""
    level = l['level']
    l = dict(l)
    # The words of tr are free once it is copied to the transcript.
    l['SIGOFF'] = l['TR']
    extent = max(at + size for _, _, _, at, size in l['slabs']['calls']) if l.get('slabs') else 2048 * (l['L'] + 1)
    if level == 87:
        # Pass 1 takes its input right below tr, over the length word of the
        # transcript and the free end of the challenge slot. Its state waits
        # above everything the tail writes.
        l['PASS1'] = l['T0'] + 32 - 696
        assert l['PASS1'] >= l['SLOT'] + 96
        l['STATE'] = l['ZS'] + extent
        assert l['STATE'] + 800 <= l['ZS'] + 33088, 'below the memory of a refill'
    else:
        # The transcript is read last: above the refilled challenge and the rows.
        l['T0'] = max(l['SLOT'] + 4096 + 32, l['ZS'] + extent)
    return l


def host(src, l, name, helper_hash):
    level, fork, sig = l['level'], l['fork'], l['sig']
    src = re.sub(r'contract \w+ is ISigVerifier', f'contract {name} is ISigVerifier', src)
    src = re.sub(r'^// (?:Build with|Generated by) .*\n', '', src)
    src = '// Generated by hinted/build.py. The final Yul links the kernels and the tail.\n' + src
    src = rebase(src, 'sring' if name == 'DFS44G3H' else 'tail')
    src = once(src, f'xor(signature.length, {sig})', f'xor(signature.length, {sig + HINT})', 2)
    src = re.sub(rf'The {sig}-byte (ML-DSA-\d+ signature)', rf'The {sig}-byte \1, then the {HINT}-byte hint', src)

    # Constructor: the helper, pinned by its code hash.
    if fork == 'X':
        old = re.search(r'    /// @[^\n]*\n(?:    /// [^\n]*\n)*    bytes32 internal constant F1600_CODEHASH[\s\S]*?(?=    bytes32 private immutable selectedHash)', src)
        src = src.replace(old[0], '    /// @dev keccak256 of the runtime of the helper (hinted/helper.py).\n'
                                  f'    bytes32 private constant HELPER_CODEHASH = {helper_hash};\n')
        test = re.search(r'if \(\s*runtimeHash != F1600_CODEHASH[\s\S]*?\) \{', src)
        src = src.replace(test[0], 'if (runtimeHash != HELPER_CODEHASH) {')
        src = src.replace('the bound Keccak-f[1600] helper', 'the bound SHAKE256 helper (hinted/helper.py)')
    else:
        src = re.sub(r'    /// @dev Bind each instance permanently[^\n]*\n', '', src)
        src = re.sub(r'    bytes32 (?:internal|private) constant \w*CODEHASH\w* = 0x[0-9a-f]+;\n\n?', '', src)
        at = src.index('    constructor() {\n')
        src = (src[:at] + '    /// @dev keccak256 of the runtime of the helper (hinted/helper.py).\n'
               f'    bytes32 private constant HELPER_CODEHASH = {helper_hash};\n'
               '    /// @notice the bound SHAKE256 helper (hinted/helper.py)\n    address public immutable hintedHelper;\n\n'
               + ('' if 'error BadHelper()' in src else '    error BadHelper();\n\n')
               + '    constructor(address helper) {\n        if (helper.codehash != HELPER_CODEHASH) revert BadHelper();\n'
               '        hintedHelper = helper;\n' + src[at + len('    constructor() {\n'):])
    assert 'F1600_CODEHASH' not in src

    # mu.
    mu = '        // The helper interprets 800 input bytes as a raw permutation.'
    prepare = '        uint256 size = _prepareChallenge'
    last = 'helper' if fork == 'X' else 'hintedHelper'
    if level == 87:
        pass1 = f'''        // Pass 1: tag, c_tilde, hint, transcript. The hint covers the length word.
        address hinted = {last};
        assembly ("memory-safe") {{
            let n := mload(transcript)
            mstore({l["PASS1"]}, shl(248, 1))
            calldatacopy({l["PASS1"] + 32}, signature.offset, 64)
            calldatacopy({l["PASS1"] + 96}, add(signature.offset, {sig}), {HINT})
            ok := staticcall(gas(), hinted, {l["PASS1"]}, add(n, 696), 0, 0)
            if iszero(and(ok, eq(returndatasize(), 960))) {{
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }}
            returndatacopy(add(slot, 1848), 0, 136)
            returndatacopy({l["STATE"]}, 160, 800)
        }}
'''
        src = cut(src, mu, prepare, pass1)
        last = 'hinted'
        src = re.sub(r'from "[^"]*(?:Draw4487M|ZKNOX_draw4487)\.sol"', f'from "./Draw87{fork}.sol"', src)
        assert src.count(f'./Draw87{fork}.sol') == 1
    else:
        src = cut(src, mu, prepare)
        # The transcript stays: memory is allocated behind it, not behind the arena.
        free = re.findall(r' *mstore\(64, add\(first, \d+\)\)\n', src)
        assert len(free) == 1
        src = src.replace(free[0], '')
        if fork == 'G':
            last = 'hinted'
            src = once(src, prepare, f'        address hinted = hintedHelper;\n{prepare}')
    src = once(src, f'            mstore({l["A_HELPER"]}, helper)\n',
               f'            mstore({l["A_HELPER"]}, {last})\n            mstore({l["SIGOFF"]}, signature.offset)\n')
    return src


def draws87(fork):
    """The draws of 87 on the block that pass 1 has left at slot + 1848."""
    if fork == 'X':
        path, call = 'reference/src/ZKNOX_draw4487.sol', '        ok := staticcall(gas(), helper, add(challenge, 32), 64, p, 136)\n        ok := and(ok, eq(returndatasize(), 136))\n'
    else:
        path, call = 'tail/Draw4487M.sol', ('        // The SHAKE256 marker word over the length word (tail/).\n        mstore(challenge, shl(224, 0xface6504))\n'
                                            '        ok := staticcall(gas(), helper, challenge, 96, p, 136)\n        mstore(challenge, 64)\n        ok := and(ok, eq(returndatasize(), 136))\n')
    src = P(path).read_text()
    a = src.index('function _prepareChallenge87')
    a = src.rindex('\n}\n', 0, a) + 3
    head = src[:src.index('function _prepareChallenge44')]
    head = head[:head.rindex(';\n') + 2]
    body = once(src[a:], call, '        ok := 1 // the block is there (pass 1)\n')
    head = re.sub(r'^// Generated by .*\n', '', head)
    folder = P(path).parent
    return f'// Generated by hinted/build.py from {path}.\n' + rebase(head, folder) + body


# --- tail ----------------------------------------------------------------------

def last_call(l):
    """The final hash and the test of the reply; ends with the value that is
    zero if the signature is accepted. Every push is a constant."""
    level, P0, w1 = l['level'], l['P'], l['w1'] * l['K']
    a = Asm()
    MLOAD, MSTORE, ADD, XOR, OR = 0x51, 0x52, 0x01, 0x18, 0x17
    end = P0 + 64 + w1
    a.push(HINT).push(l['sig']).push(l['SIGOFF']).op(MLOAD, ADD).push(end).op(0x37)          # CALLDATACOPY
    if level == 87:
        a.push(2 << 248).push(P0 + 32).op(MSTORE)
        a.push(800).push(l['STATE']).push(end + HINT).op(0x5E)                              # MCOPY
        a.push(96).push(0).push(32 + w1 + HINT + 800).push(P0 + 32)
    else:
        a.push(96).push(0)
        a.push(l['T0']).op(MLOAD)
        a.op(0x80).push(l['T0'] + 32).push(end + HINT).op(0x5E)
        a.push(w1 + HINT).op(ADD).push(P0 + 64)
    a.push(l['A_HELPER']).op(MLOAD, 0x5A, 0xFA)                                             # GAS STATICCALL
    a.op(0x15, 0x3D).push(96).op(XOR, OR).to('fail').op(0x57)
    a.push(64).op(MLOAD)
    a.push(l['CT0']).op(MLOAD).push(0).op(MLOAD, XOR, OR)
    if l['ct'] > 32:
        a.push(l['CT1']).op(MLOAD).push(l['ct'] - 32).op(MLOAD, XOR, OR)
    return a.items


def splice(items, l):
    """Put last_call in place of the final hash of a committed tail: what lies
    between the copy of the last w1 row and the last jump to 'differs'."""
    end = max(i for i, x in enumerate(items) if x == ('push2', 'differs'))
    code = lambda x: x if isinstance(x, bytes) else b''
    row = l['P'] + 64 + l['w1'] * (l['K'] - 1)
    copy = b'\x61' + row.to_bytes(2, 'big') + b'\x5e'
    # Items may be split at any byte: work on the run of bytes before `end`.
    start = end
    while start and isinstance(items[start - 1], bytes) or items[start - 1] == ('push2', 'fail'):
        start -= 1
    run = items[start:end]
    text = b''.join(code(x) for x in run)
    assert run.count(('push2', 'fail')) == 1 and text.count(copy) == 1, 'final hash'
    keep = text.index(copy) + len(copy)
    size = 64 + l['w1'] * l['K']
    assert size.to_bytes(2, 'big') in text[keep:] or (size + 32).to_bytes(2, 'big') in text[keep:]
    return items[:start] + [text[:keep]] + last_call(l) + items[end:]


# --- link ----------------------------------------------------------------------

def link(name, l, src, runtime, dispatch, kernels, items, inner):
    fork = l['fork']
    path = OUT / f'{name}.sol'
    if REFILL:
        src = once(src, '(slot, challenge, helper);', f'(slot, challenge, address({to_checksum_address(MOCK)}));')
    path.write_text(src)
    ir = ir_object(str(path), name)
    assert 'mstore(64, memoryguard(0x80))' in ir[ir.index('_deployed" {'):], 'no variable was moved to memory'
    fid = tb.immutable_id(str(path), tb.SELF[fork, l['level']], ir)
    a = Asm()
    a.items = items
    tb.runtime_of = runtime_of(runtime)       # tail/build.py deploys the committed helper
    code, rt, where = tb.link(ir, fid, dispatch, kernels, a, str(OUT / f'{name}.yul'), SPEC[fork], LIMIT[fork], True, inner)
    (ARTIFACTS / f'{name}.bin').write_text(code.hex())
    print(name, 'runtime', len(rt), 'spare', LIMIT[fork] - len(rt), file=sys.stderr)


def build(name, runtimes):
    level, fork = BASE[name]
    runtime = runtimes[helper_name(level, fork)]
    digest = '0x' + keccak(runtime).hex()
    inner, prefix = {}, b''
    if fork == 'G':
        sk, sk_rels, prefix, raw = shake_marker()
        inner['sk_raw'] = ('sk', raw)
        kernels = [('sk', sk, sk_rels)]
    if name == 'DFS44G3H':
        sys.modules['build'] = tb
        import make as sm                     # sring/make.py
        l, t = sm.s_layout()
        l = arrange(l)
        items, _ = sm.sk.build(l, t['input'], t['out'], sm.SHAKE)
        src = sm.host(l)
        kernels.append(('fw',) + sm.hint_parser())
        dispatch = sm.dispatcher(prefix)
    else:
        l = arrange(layout(level, fork, 'slabs', 3 if fork == 'G' else 2))
        src = th.host(l)
        if fork == 'G':
            term = tb.read('slab/generated/terminal.hex' if level == 65 else f'slab/generated/terminal{level}.hex')
            kernels += [('term', term, []), ('fw',) + tb.deep_forward(level)]
        else:
            kernels = [('fw',) + (tb.forward65() if level == 65 else tb.engine(level))]
        items = tail(l).items
        dispatch = tb.dispatcher(level, fork, fork == 'G', prefix)
    if level == 87:
        (OUT / f'Draw87{fork}.sol').write_text(draws87(fork))
    link(name, l, host(src, l, name, digest), runtime, dispatch, kernels, splice(items, l), inner)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    runtimes = helpers()
    for n, code in runtimes.items():
        (OUT / f'{n}.hex').write_text(code.hex())
        (ARTIFACTS / f'hinted-{n}.bin').write_text(creation(code).hex())
    for n in [n for n in BASE if 'G' in n] if REFILL else sys.argv[1:] or BASE:
        build(n, runtimes)


if __name__ == '__main__':
    main()
