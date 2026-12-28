#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L19d: the host theory of DFQ87G2, ported from the one of DFQ87G3 (L18b, L18e, L18f).

The runtime of DFQ87G2 is the runtime of DFQ87G3 with the forward kernel replaced and every byte behind the kernel
(tail, host regions above it) moved down by 539; the PUSH2 operands naming these places are lower by 539
(`tools/l19d_gen.py --diff` checks this instruction by instruction). The generated host pieces of DFQ87G2 are
written by `tools/l19d_gen.py` (L19d/B/H*.lean). This script copies the hand-written proofs of DFQ87G3 that depend
on the place of the host, and only those:

* a declaration is **copied** if its code mentions a place of DFQ87G3 at or behind the tail (a numeral in
  [50815, 60000], all of which are instruction boundaries of the runtime, checked below), a G3-specific name
  (`87G3`, `87g3`, `L18c.G3`, `L18f.G3c`, ...) or a copied declaration (generated pieces count as copied);
* among those, only the ones that L18f's closed headlines and witnesses (L18f/Code, Env, Closed, Witness) need are
  written; every other declaration is **reused**: the copies refer to the originals (`open L18b` ...);
* in a copy every place in [50815, 60000] moves by -539, names `87G3`/`87g3`/`G3` become `87G2`/`87g2`/`G2` (or
  the G2 analogue that already exists: L18a's kernel `Kern87G2`, L18c's `G2` image and headlines, L18e's
  `fwdRaw87G2_of`, L18f's `tailSpec87G2S_env`), and the copies live in namespace `L19d` (`L19d.G2c`, `L19d.W`),
  where they shadow the originals of the same name.
Proofs are copied verbatim otherwise; Lean checks them on the bytes of DFQ87G2.

Usage (repository root): python3 tools/l19d_port.py [--check] [--list]
"""
import os
import re
import sys

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
SHIFT, LO, HI = 539, 50815, 60000

SRC = (sorted('L18b/' + f for f in os.listdir(R + 'L18b')) + sorted('L18e/' + f for f in os.listdir(R + 'L18e')) +
       sorted('L18f/' + f for f in os.listdir(R + 'L18f') if f.endswith('.lean')) +
       sorted('L18f/B/' + f for f in os.listdir(R + 'L18f/B')) + sorted('L18f/E/' + f for f in os.listdir(R + 'L18f/E')) +
       ['L18c/Witness.lean'])
GENERATED = {'L18b/H' + n + '.lean' for n in ['Code', 'Paths', 'Stage', 'Rf', 'Sp', 'Ctx', 'Rev']}
NOCOPY = {'L18f/TailS.lean'}          # G3/G2 tail theorems: mapped by name, never copied
TARGET_FILES = ['L18f/Code.lean', 'L18f/Env.lean', 'L18f/Closed.lean', 'L18f/Witness.lean']
# Names of DFQ87G3 whose DFQ87G2 analogue exists under a name that the rename rule does not give.
MANUAL = {'L18e.fwdRaw87G_of': 'L18e.fwdRaw87G2_of', 'L18c.W.init3_zero': 'L18c.W.init2_zero'}
# G3-specific names of L18c / L18a that end in 3 (no G3 in the name) and their G2 analogues.
TOK3 = {'deploy3_exists': 'deploy2_exists', 'deploy3_returns': 'deploy2_returns', 'world3': 'world2',
        'env3_jd': 'env2_jd', 'TOP3_pos': 'TOP2_pos', 'init3_zero': 'init2_zero'}
MOD3 = {'L18a.G3': 'L18a.G2', 'L18a.G3Paths': 'L18a.G2Paths', 'L18c.Img3': 'L18c.Img2', 'L18c.Jd3': 'L18c.Jd2',
        'L18c.Ctor3': 'L18c.Ctor2', 'L18c.CtorRun3': 'L18c.CtorRun2'}
NSMAP = {'L18b': 'L19d', 'L18e': 'L19d', 'L18f': 'L19d', 'L18f.B': 'L19d', 'L18f.E': 'L19d', 'L18f.G3c': 'L19d.G2c',
         'L18f.W': 'L19d.W', 'L18c.W': 'L19d.CW'}


def outpath(f):
    d, b = f.split('/')[0], f.split('/')[-1]
    sub = {'L18b': 'B', 'L18e': 'E', 'L18c': 'C'}.get(d)
    if d == 'L18f':
        sub = 'F' + ('B' if '/B/' in f else 'E' if '/E/' in f else '')
    return 'L19d/' + sub + '/' + b


def modname(path):
    return path[:-5].replace('/', '.')


# ------------------------------------------------------------------ parsing
HDR = re.compile(r"^(?:@\[[^\]]*\]\s*)?(?:(?:private|protected|noncomputable)\s+)*"
                 r"(theorem|def|abbrev|structure|lemma|instance|inductive|class)\s+([A-Za-z0-9_.'\u00C0-\u024F]+)")
STRUCT = re.compile(r'^(namespace|end|section|open|attribute|variable|include|set_option|universe|noncomputable section)\b')


def strip_comments(t):
    t = re.sub(r'/-.*?-/', ' ', t, flags=re.S)
    return re.sub(r'--[^\n]*', ' ', t)


def parse(f):
    lines = open(R + f).read().split('\n')
    items = []            # ('line', text, ctx) | ('decl', dict)
    nsstack, kinds, opens = [], [], []
    varstack = [[]]
    i = 0
    n = len(lines)
    pending = []          # indices of lines attached to the next declaration
    while i < n:
        l = lines[i]
        m = HDR.match(l)
        if m:
            ns = '.'.join(nsstack)
            name = m.group(2)
            j = i + 1
            while j < n and not HDR.match(lines[j]) and not STRUCT.match(lines[j]) and not lines[j].startswith('/--') \
                    and not lines[j].startswith('/-!') and not lines[j].startswith('/- '):
                j += 1
            # trailing attached lines of the next declaration (set_option/include ... in) stay with it
            while j > i + 1 and (lines[j - 1].startswith('set_option') or lines[j - 1].startswith('include')) \
                    and lines[j - 1].rstrip().endswith(' in'):
                j -= 1
            text = '\n'.join([lines[k] for k in pending] + lines[i:j])
            full = (ns + '.' if ns else '') + name
            items.append(('decl', dict(name=name, full=full, ns=ns, file=f, text=text, opens=list(opens),
                                       kind=m.group(1), vars='\n'.join(sum(varstack, [])))))
            pending = []
            i = j
            continue
        if (l.startswith('set_option') or l.startswith('include')) and l.rstrip().endswith(' in'):
            pending.append(i); i += 1; continue
        if l.startswith('/--'):
            k = i
            while '-/' not in lines[k]:
                k += 1
            pending.extend(range(i, k + 1)); i = k + 1; continue
        if pending and l.strip() == '':
            pending.append(i); i += 1; continue
        if l.startswith('macro '):      # tactic macros come with the import of the original module
            pending = []; i += 1; continue
        assert not pending, (f, i, l)
        if l.startswith('/-') :      # free comment block (file header or section comment): dropped
            k = i
            while '-/' not in lines[k]:
                k += 1
            items.append(('comment', '\n'.join(lines[i:k + 1]))); i = k + 1; continue
        mm = re.match(r'^namespace\s+(\S+)', l)
        if mm:
            nsstack.extend(mm.group(1).split('.')); kinds.append(('ns', len(mm.group(1).split('.'))))
        elif re.match(r'^(noncomputable\s+)?section\b', l):
            kinds.append(('sec', 0)); varstack.append([])
        elif l.startswith('variable'):
            varstack[-1].append(l)
            while i + 1 < n and lines[i + 1].startswith('  '):
                items.append(('line', l)); i += 1; l = lines[i]
                varstack[-1].append(l)
        elif re.match(r'^end\b', l):
            k, c = kinds.pop()
            if k == 'sec':
                varstack.pop()
            if k == 'ns':
                del nsstack[len(nsstack) - c:]
        elif l.startswith('open '):
            opens.append(l)
        items.append(('line', l))
        i += 1
    return items


DECLS, FILEITEMS = {}, {}
for f in SRC:
    FILEITEMS[f] = parse(f)
    for it in FILEITEMS[f]:
        if it[0] == 'decl':
            d = it[1]
            DECLS.setdefault(d['full'], d)

# external names (for the existence of G2 analogues)
EXT = set()
for d in ['L18a', 'L18c', 'L18d', 'L18e', 'L18f']:
    for root, _, fs in os.walk(R + d):
        for fn in fs:
            if not fn.endswith('.lean'):
                continue
            ns = []
            for l in open(os.path.join(root, fn)).read().split('\n'):
                mm = re.match(r'^namespace\s+(\S+)', l)
                if mm:
                    ns.append(mm.group(1))
                elif re.match(r'^end\s+(\S+)', l) and ns and l.split()[1] == ns[-1]:
                    ns.pop()
                m = HDR.match(l)
                if m:
                    EXT.add('.'.join(ns + [m.group(2)]))


def ext_exists(name):
    return any(e == name or e.endswith('.' + name) for e in EXT)


def opens_of(d):
    """Namespaces opened for d: (namespace, names or None)."""
    out = []
    for l in d['opens']:
        mm = re.match(r'^open\s+([^(]*?)\s*(\((.*)\))?\s*$', l)
        if not mm:
            continue
        nss = mm.group(1).split()
        names = mm.group(3).split() if mm.group(3) else None
        for x in nss:
            out.append((x, names))
    return out


def resolve(tok, d):
    """The declaration of the scanned files that `tok` (a dotted prefix) names in the context of d, if any."""
    parts = d['ns'].split('.') if d['ns'] else []
    for k in range(len(parts), -1, -1):
        c = '.'.join(parts[:k] + [tok])
        if c in DECLS:
            return c
    for ns, names in opens_of(d):
        if names is not None and tok.split('.')[0] not in names:
            continue
        # an `open` relative to the current namespace or absolute
        for base in [ns] + [('.'.join(parts[:k]) + '.' + ns) for k in range(len(parts), 0, -1)]:
            c = base + '.' + tok
            if c in DECLS:
                return c
    return None


TOK = re.compile(r"(?<![A-Za-z0-9_'.])[A-Za-z_][A-Za-z0-9_'!?]*(?:\.[A-Za-z_][A-Za-z0-9_'!?]*)*")
NUM = re.compile(r'0x[0-9a-fA-F]+|\d+')
G3PAT = re.compile(r"87[Gg]3|(?:^|\.)G3(?:\.|$)|(?:^|\.)G3c(?:\.|$)")


def refs(d):
    out = set()
    for m in TOK.finditer(code(d)):
        t = m.group(0).split('.')
        for k in range(len(t), 0, -1):
            r = resolve('.'.join(t[:k]), d)
            if r:
                if r != d['full']:
                    out.add(r)
                break
    return out


def code(d):
    return strip_comments(d['vars'] + '\n' + d['text'])


def g3_opened(d):
    out = set()
    for ns, names in opens_of(d):
        if names and G3PAT.search(ns):
            out |= set(names)
    return out


def has_place(d):
    for m in NUM.finditer(code(d)):
        s = m.group(0)
        v = int(s, 16) if s.startswith('0x') else int(s)
        if LO <= v <= HI:
            return True
    return False


def has_g3(d):
    g = g3_opened(d)
    return any(G3PAT.search(m.group(0)) or m.group(0).split('.')[0] in g for m in TOK.finditer(code(d)))


def g3_rename(s):
    s = s.replace('87G3', '87G2').replace('87g3', '87g2')
    s = re.sub(r'(?<![A-Za-z0-9_])G3c(?![A-Za-z0-9_])', 'G2c', s)
    s = re.sub(r'(?<![A-Za-z0-9_])G3(?![A-Za-z0-9_])', 'G2', s)
    return s


# declarations of DFQ87G3 whose DFQ87G2 analogue already exists: referred to, never copied
MAPPED = dict(MANUAL)
for k in DECLS:
    if g3_rename(k) != k and g3_rename(k) in EXT:
        MAPPED[k] = g3_rename(k)
REFS = {k: refs(d) for k, d in DECLS.items()}
copied = {k for k, d in DECLS.items() if k not in MAPPED and (d['file'] in GENERATED or
          (d['file'] not in NOCOPY and (has_place(d) or has_g3(d))))}
ch = True
while ch:
    ch = False
    for k, d in DECLS.items():
        if k not in copied and k not in MAPPED and d['file'] not in NOCOPY and REFS[k] & copied:
            copied.add(k); ch = True
cone = {k for k, d in DECLS.items() if d['file'] in TARGET_FILES}
ch = True
while ch:
    ch = False
    for k in list(cone):
        for r in REFS[k]:
            if r not in cone:
                cone.add(r); ch = True
emit = {k for k in copied & cone if DECLS[k]['file'] not in GENERATED}


def new_full(k):
    d = DECLS[k]
    return NSMAP[d['ns']] + '.' + g3_rename(d['name'])


NEWNAMES = {}
for k in copied:
    if DECLS[k]['ns'] in NSMAP:
        n = new_full(k)
        NEWNAMES[k] = n
_seen = {}
for k in emit | {k for k in copied if DECLS[k]['file'] in GENERATED}:
    n = NEWNAMES[k]
    assert n not in _seen or DECLS[k]['file'] in GENERATED, ('collision', k, _seen.get(n), n)
    _seen[n] = k
WARN = []


def rewrite(text, d):
    """Rename the tokens of text (from declaration d, or a line in the context of d) and shift the places."""
    def ftok(m):
        tok = m.group(0)
        t = tok.split('.')
        for k in range(len(t), 0, -1):
            r = resolve('.'.join(t[:k]), d) if d else None
            if r:
                if r in MAPPED:
                    tgt = MAPPED[r]
                    return '.'.join([tgt if k > 1 else tgt.split('.')[-1]] + t[k:])
                if r in copied:
                    nn = NEWNAMES[r]
                    head = nn if k > 1 else nn.split('.')[-1]
                    if k == 1 and nn.rsplit('.', 1)[0] not in ('L19d', NSMAP.get(d['ns'])):
                        head = nn[len('L19d.'):]          # L19d.G2c.x / L19d.W.x from elsewhere in L19d
                    return '.'.join([head] + t[k:])
                if G3PAT.search(tok):
                    WARN.append((d['full'], tok, 'G3 declaration neither copied nor mapped'))
                return tok
        if tok in MANUAL:
            return MANUAL[tok]
        tl = tok.split('.')
        if tl[-1] in TOK3 and (len(tl) == 1 or tl[0] == 'L18c'):
            return '.'.join(tl[:-1] + [TOK3[tl[-1]]])
        nt = g3_rename(tok)
        if nt != tok and tok != 'DFQ87G3' and not tok.startswith('L18a.G') and not (tok.startswith('L18')
                                                                 and tok.split('.')[1] in ('G3', 'G2')):
            if not any(ext_exists('.'.join(nt.split('.')[:j])) for j in range(1, len(nt.split('.')) + 1)):
                WARN.append((d['full'] if d else '?', tok, nt))
        return nt
    out = TOK.sub(ftok, text)

    def fnum(m):
        s = m.group(0)
        v = int(s, 16) if s.startswith('0x') else int(s)
        if not LO <= v <= HI:
            return s
        return hex(v - SHIFT) if s.startswith('0x') else str(v - SHIFT)
    return NUM.sub(fnum, out)


# ------------------------------------------------------------------ module graph
def imports(path):
    if not os.path.exists(R + path):
        return []
    return [l.split()[1] for l in open(R + path).read().split('\n') if l.startswith('import ')]


def closure(mod):
    seen, todo = set(), [mod]
    while todo:
        m = todo.pop()
        for i in imports(m.replace('.', '/') + '.lean'):
            if i not in seen:
                seen.add(i); todo.append(i)
    return seen


def generate():
    files_out = {}
    copymods = {}         # source module -> copy module
    for f in SRC:
        if f in GENERATED:
            copymods[modname(f)] = modname(outpath(f))
        elif any(DECLS[k]['file'] == f for k in emit):
            copymods[modname(f)] = modname(outpath(f))
    for f in SRC:
        if f in GENERATED or modname(f) not in copymods:
            continue
        items = FILEITEMS[f]
        cl = closure(modname(f))
        imps = imports(f)
        newimps = [i for i in imps] + [modname(f)]
        newimps += sorted(copymods[m] for m in cl if m in copymods)
        newimps += sorted(MOD3[m] for m in cl if m in MOD3)
        newimps = [MOD3.get(i, i) for i in newimps]
        seen = set(); imps2 = []
        for i in newimps:
            if i not in seen:
                seen.add(i); imps2.append(i)
        body = []
        ctx = None
        nsstack = []
        for it in items:
            if it[0] == 'comment':
                continue
            if it[0] == 'decl':
                d = it[1]
                ctx = d
                if d['full'] in emit:
                    body.append(rewrite(d['text'], d).rstrip() + '\n')
                continue
            l = it[1]
            if l.startswith('import ') or l.startswith('set_option autoImplicit') or \
                    l.startswith('set_option relaxedAutoImplicit'):
                continue
            mm = re.match(r'^namespace\s+(\S+)', l)
            if mm:
                ns = mm.group(1)
                nsstack.append(ns)
                body.append('namespace ' + NSMAP[ns])
                parts = ns.split('.')
                body.append('open ' + ' '.join('.'.join(parts[:j]) for j in range(1, len(parts) + 1)))
                continue
            mm = re.match(r'^end\s+(\S+)', l)
            if mm and nsstack and mm.group(1) == nsstack[-1]:
                body.append('end ' + NSMAP[nsstack.pop()])
                continue
            if l.startswith('open ') or l.startswith('  ') and body and body[-1].startswith('open '):
                body.append(rewrite(l, None) if not G3PAT.search(l) else g3_rename(l))
                continue
            body.append(rewrite(l, ctx) if ctx else l)
        # drop empty sections and collapse blank runs
        txt = '\n'.join(body)
        txt = re.sub(r'\n(section)\n((?:variable[^\n]*\n|include [^\n]*\n|attribute[^\n]*\n|set_option[^\n]*\n|\s*\n)*)end\n',
                     '\n', txt)
        txt = re.sub(r'\n{3,}', '\n\n', txt)
        hdr = ('/- SPDX-License-Identifier: MIT\n   Generated by tools/l19d_port.py from ' + f + ' (DFQ87G3) for DFQ87G2: '
               'the declarations that depend on\n   the place of the host, places at or behind the tail moved by -539, '
               'G3 names -> G2. Do not edit. -/\n')
        src = (hdr + '\n'.join('import ' + i for i in imps2) + '\n\nset_option autoImplicit false\n'
               'set_option relaxedAutoImplicit false\nset_option linter.deprecated false\n' + txt.rstrip() + '\n')
        files_out[outpath(f)] = src
    return files_out


if __name__ == '__main__':
    out = generate()
    if '--list' in sys.argv:
        for k in sorted(emit, key=lambda k: (DECLS[k]['file'], k)):
            print(DECLS[k]['file'], DECLS[k]['kind'], k, '->', NEWNAMES.get(k))
        print(len(emit), 'emitted;', len([k for k in cone if k not in copied]), 'reused in the cone')
        for w in sorted(set(WARN)):
            print('WARN no G2 analogue:', w)
        sys.exit(0)
    if '--check' in sys.argv:
        bad = [p for p, s in out.items() if not os.path.exists(R + p) or open(R + p).read() != s]
        if bad:
            print('l19d_port: out of date:', ' '.join(bad)); sys.exit(1)
        print('l19d_port: %d files up to date' % len(out))
    else:
        for p, s in out.items():
            os.makedirs(os.path.dirname(R + p), exist_ok=True)
            open(R + p, 'w').write(s)
            print(p, len(s.split('\n')))
        for w in sorted(set(WARN)):
            print('WARN no G2 analogue:', w)
