#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# L18f: copies the theorems of L18b / L18e that mention `HostEnv87G3` / `TailSpec87G3` (and those needing them, in
# the cone of the L18e headlines) onto L18f's corrected `HostEnv87G3S` / `TailSpec87G3S`, suffix S, into
# L18f/B/*.lean and L18f/E/*.lean. Proofs are copied verbatim; only names are rewritten.
# Usage: python3 tools/l18f_copy.py [--check]   (from the repository root; --check regenerates in memory and diffs)
import os
import re
import sys

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
START = re.compile(r'^(theorem|def|abbrev|structure|lemma|noncomputable def|private theorem|instance)\s+([A-Za-z0-9_.\']+)')


def blocks(path):
    lines = open(path).read().split('\n')
    starts = []
    for i, l in enumerate(lines):
        m = START.match(l)
        if m:
            s = i
            j = i - 1
            while j >= 0:
                if lines[j].startswith('set_option') and lines[j].rstrip().endswith(' in'):
                    s = j; j -= 1; continue
                break
            if s - 1 >= 0 and lines[s-1].rstrip().endswith('-/'):
                k = s - 1
                while k >= 0 and not lines[k].startswith('/--'):
                    k -= 1
                if k >= 0:
                    s = k
                    j = s - 1
                    while j >= 0 and lines[j].startswith('set_option') and lines[j].rstrip().endswith(' in'):
                        s = j; j -= 1
            starts.append((s, i, m.group(1), m.group(2)))
    out = []
    for idx, (s, i, kind, name) in enumerate(starts):
        nxt = starts[idx+1][0] if idx + 1 < len(starts) else len(lines)
        e = nxt
        for k in range(i+1, nxt):
            if re.match(r'^(end\b|namespace\b|section\b|open\b|attribute\b|/-!|variable\b)', lines[k]):
                e = k; break
        out.append(dict(name=name, kind=kind, start=s, end=e, text='\n'.join(lines[s:e]).rstrip()+'\n'))
    return lines, out


B = ['L18b/Challenge.lean', 'L18b/Verify.lean', 'L18b/VerifyN.lean', 'L18b/Full.lean', 'L18b/Sel.lean',
     'L18b/CtxCore.lean', 'L18b/CtxFull.lean']
E = ['L18e/Refill.lean', 'L18e/Loop.lean', 'L18e/Mu800.lean', 'L18e/Spec.lean']
decls = {}
order = []
for f in B + E:
    ns = 'b' if f.startswith('L18b') else 'e'
    _, bs = blocks(R + f)
    for b in bs:
        b['file'] = f; b['ns'] = ns
        decls[(ns, b['name'])] = b; order.append((ns, b['name']))


def refs(b):
    toks = set(re.findall(r"[A-Za-z_][A-Za-z0-9_']*", b['text']))
    out = set()
    for t in toks:
        if t == b['name']: continue
        if b['ns'] == 'e' and ('e', t) in decls: out.add(('e', t))
        elif ('b', t) in decls: out.add(('b', t))
    return out


cp = {k for k in order if ('HostEnv87G3' in decls[k]['text'] or 'TailSpec87G3' in decls[k]['text'])
      and decls[k]['name'] != 'HostEnv87G3'}
ch = True
while ch:
    ch = False
    for k in order:
        if k not in cp and k[1] != 'HostEnv87G3' and refs(decls[k]) & cp:
            cp.add(k); ch = True
targets = {('e', 'refillSpec87G_of'), ('e', 'dfq87g3_verify_iff_fullR'), ('e', 'dfq87g3_verify_verdict_fullR'),
           ('e', 'dfq87g3_verify_iff_fullR_sel'), ('e', 'dfq87g3_verify_iff_fullR_ctx'), ('e', 'mu800Spec87G_of')}
cone = set(targets); ch = True
while ch:
    ch = False
    for k in list(cone):
        for r in refs(decls[k]):
            if r not in cone: cone.add(r); ch = True
sel = [k for k in order if k in cp and k in cone]

files = ['L18b/Challenge.lean', 'L18b/VerifyN.lean', 'L18b/Full.lean', 'L18b/Sel.lean', 'L18b/CtxCore.lean',
         'L18b/CtxFull.lean', 'L18e/Refill.lean', 'L18e/Loop.lean', 'L18e/Mu800.lean', 'L18e/Spec.lean']
WEAK_OLD = '∀ I, I.length = 8192 → E.toEnv.call T I'
WEAK_NEW = '∀ I, I.length = 8192 → MLDSA.KS.Dec.selector (cdOfL I) < 256 → E.toEnv.call T I'


def modname(f):
    return 'L18f.' + ('B' if f.startswith('L18b') else 'E') + '.' + os.path.basename(f)[:-5]


def generate():
    res = {}
    gen = []
    for f in files:
        ns = 'b' if f.startswith('L18b') else 'e'
        lines = open(R + f).read().split('\n')
        mine = [k for k in sel if decls[k]['file'] == f]
        if not mine: continue
        first = min(decls[k]['start'] for k in [k2 for k2 in order if decls[k2]['file'] == f])
        out_hdr = []
        imports = [l for l in lines[:first] if l.startswith('import ')]
        inopen = False
        for l in lines:
            if l.startswith('open '):
                out_hdr.append(l); inopen = True; continue
            if inopen and l.startswith('  '):
                out_hdr.append(l); continue
            inopen = False
        imports.append('import ' + f[:-5].replace('/', '.'))
        imports += ['import ' + g for g in gen]
        imports.append('import L18f.Spec')
        body = []
        for k in mine:
            t = decls[k]['text']
            t = re.sub(r'\bHostEnv87G3\b', 'HostEnv87G3S', t)
            t = re.sub(r'\bTailSpec87G3\b', 'TailSpec87G3S', t)
            t = t.replace(WEAK_OLD, WEAK_NEW)
            for k2 in sel:
                n = k2[1]
                if ns == 'b' and k2[0] != 'b': continue
                if ns == 'e' and k2[0] == 'b' and ('e', n) in decls: continue
                t = re.sub(r'(?<![A-Za-z0-9_.\'])L18b\.' + re.escape(n) + r'(?![A-Za-z0-9_\'])', n + 'S', t)
                t = re.sub(r'(?<![A-Za-z0-9_.\'])' + re.escape(n) + r'(?![A-Za-z0-9_\'])', n + 'S', t)
            body.append(t)
        mn = modname(f)
        nsname = 'L18f.' + ('B' if ns == 'b' else 'E')
        opens = ['open L18b', 'open L18f'] + (['open L18e', 'open L18f.B'] if ns == 'e' else [])
        src = ('/- SPDX-License-Identifier: MIT\n   Generated by tools/l18f_copy.py from ' + f +
               ': its theorems on `HostEnv87G3` restated on L18f\'s\n   `HostEnv87G3S` (tail `TailSpec87G3S`, terminal on selectors < 256), suffix S. Proofs unchanged\n   (stage_tail87S: the terminal hypothesis hTm on selectors < 256, as TailSpec87G3S asks). -/\n' +
               '\n'.join(imports) + '\n\nset_option autoImplicit false\nset_option relaxedAutoImplicit false\n\n' +
               'namespace ' + nsname + '\n' + '\n'.join(opens) + '\n' + '\n'.join(out_hdr) + '\n\n' + '\n'.join(body) +
               '\nend ' + nsname + '\n')
        res[mn.replace('.', '/') + '.lean'] = src
        gen.append(mn)
    return res


if __name__ == '__main__':
    out = generate()
    if '--check' in sys.argv[1:]:
        bad = [p for p, s in out.items() if not os.path.exists(R + p) or open(R + p).read() != s]
        if bad:
            print('l18f_copy: out of date:', ' '.join(bad)); sys.exit(1)
        print('l18f_copy: %d files up to date' % len(out))
    else:
        for p, s in out.items():
            os.makedirs(os.path.dirname(R + p), exist_ok=True)
            open(R + p, 'w').write(s)
            print(p, len(s.split('\n')))
