#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L23a: the generic ML-DSA-65 verifier, its context entry and the wire front end with the SHAKE helper V20.

The proofs of L12h..L12j (VerifierCallV of ZKNOX_dilithium65), L20c (its context entry), L19a/L21e (the wire front
end) are stated for the world model `VerifierModel65S … L12f.img170` (helper f1600_170.hex) and, inside, use the helper
only through L12g's code-level specification `HelperSpec170 L12f.img170` (`L12h.helperSpec170_img`) or L12f's world
form (`helper170_world`). L23a/H/Main.lean proves the same specification for V20 (`helperSpec170_v20`,
`helperV20_world`). This script copies the declarations that mention the image `img170` (or one of these facts), and
those that use a copied declaration, and only those that the target headlines need (`TARGETS`):
  * in a copy, `L12f.img170` -> `MLDSA.KS.Helper.V.imgV20`, and the facts of `MAPPED` -> their V20 versions;
  * a copied declaration X of namespace N lives in `L23a.NV` (`L23a.L12hV.X` ...); references to copied
    declarations are written with their full new names; everything else is reused.
Proofs are copied verbatim otherwise; Lean checks them with V20.
Usage (repository root): python3 tools/l23a_vport.py [--check] [--list]"""
import os
import re
import sys

R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'


def lean_files(d):
    out = []
    for root, _, fs in os.walk(R + d):
        for fn in sorted(fs):
            if fn.endswith('.lean'):
                out.append(os.path.join(root, fn)[len(R):])
    return sorted(out)


SRC = (lean_files('L12h') + lean_files('L12i') + lean_files('L12j') + lean_files('L20c') + ['L19b/Final.lean'] +
       ['L19a/Final65.lean'] + ['L21e/Helper.lean', 'L21e/World.lean', 'L21e/Front65.lean', 'L21e/Closed65.lean'] +
       ([] if '--selftest' in sys.argv else ['L21e/Deploy65.lean']))
GENERATED = set()
NOCOPY = set()
TARGET_FILES = ['L12j/Final.lean', 'L20c/Final.lean', 'L20c/Witness.lean', 'L19a/Final65.lean', 'L21e/Helper.lean',
                'L21e/Front65.lean', 'L21e/Closed65.lean'] + ([] if '--selftest' in sys.argv else ['L21e/Deploy65.lean'])
# L19c's deployment of ZKNOX_dilithium65 (namespace L19c.V65) -> its regeneration with V20 (tools/l23a_dep.py)
DEP = {'H170': 'HV20', 'img170_ne': 'imgV20_ne'}
EXTRA_IMPORTS = {'L21e/Deploy65.lean': ['L23a.Dep.H65', 'L23a.Dep.W65']}
MAPPED = {'L12f.img170': 'MLDSA.KS.Helper.V.imgV20',
          'L12h.helperSpec170_img': 'MLDSA.KS.Helper.V.helperSpec170_v20',
          'L12f.helper170_world': 'MLDSA.KS.Helper.V.helperV20_world',
          'L12f.helperCall170_world': 'MLDSA.KS.Helper.V.helperCallV20_world'}
if '--selftest' in sys.argv:
    # mechanics test only: every fact is mapped to itself (the copies are then the originals again)
    MAPPED = {k: k for k in MAPPED}
SEEDTOK = {'img170', 'L12f.img170', 'helperSpec170_img', 'L12h.helperSpec170_img', 'helper170_world',
           'L12f.helper170_world', 'helperCall170_world', 'L12f.helperCall170_world'}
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


def outpath(f):
    return 'L23a/V/' + f


def modname(path):
    return path[:-5].replace('/', '.')


def opens_of(d):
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
    parts = d['ns'].split('.') if d['ns'] else []
    for k in range(len(parts), -1, -1):
        c = '.'.join(parts[:k] + [tok])
        if c in DECLS or c in MAPPED:
            return c
    for ns, names in opens_of(d):
        if names is not None and tok.split('.')[0] not in names:
            continue
        for base in [ns] + [('.'.join(parts[:k]) + '.' + ns) for k in range(len(parts), 0, -1)]:
            c = base + '.' + tok
            if c in DECLS or c in MAPPED:
                return c
    return None


TOK = re.compile(r"(?<![A-Za-z0-9_'.])[A-Za-z_][A-Za-z0-9_'!?]*(?:\.[A-Za-z_][A-Za-z0-9_'!?]*)*")


def code(d):
    return strip_comments(d['vars'] + '\n' + d['text'])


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


def seeded(d):
    return any(r in MAPPED for r in REFS[d['full']])


REFS = {k: refs(d) for k, d in DECLS.items()}
copied = {k for k, d in DECLS.items() if k not in MAPPED and seeded(d)}
ch = True
while ch:
    ch = False
    for k, d in DECLS.items():
        if k not in copied and k not in MAPPED and REFS[k] & copied:
            copied.add(k); ch = True
cone = {k for k, d in DECLS.items() if d['file'] in TARGET_FILES}
ch = True
while ch:
    ch = False
    for k in list(cone):
        if k in MAPPED:
            continue
        for r in REFS[k]:
            if r in DECLS and r not in cone:
                cone.add(r); ch = True
emit = copied & cone


def new_full(k):
    return newns(DECLS[k]['ns']) + '.' + DECLS[k]['name']


def newns(ns):
    """`N` -> `L23a.NV`: not `L23a.N`, since inside `L23a.M` the `open N` of a copied file would open `L23a.N`."""
    return 'L23a.' + ns + 'V'


NEWNAMES = {k: new_full(k) for k in copied}
WARN = []


def rewrite(text, d):
    def ftok(m):
        tok = m.group(0)
        t = tok.split('.')
        for k in range(len(t), 0, -1):
            r = resolve('.'.join(t[:k]), d) if d else None
            if r:
                if r in MAPPED:
                    return '.'.join([MAPPED[r]] + t[k:])
                if r in copied:
                    if r not in emit:
                        WARN.append((d['full'], tok, 'copied but not emitted'))
                    return '.'.join([NEWNAMES[r]] + t[k:])
                return tok
        if tok == 'img170':
            return 'imgV20'
        if tok.startswith('L19c.V65.'):
            x = tok[len('L19c.V65.'):]
            return 'L23a.Dep.V65.' + DEP.get(x, x)
        if tok in SEEDTOK:
            WARN.append((d['full'] if d else '?', tok, 'unresolved seed'))
        return tok
    return TOK.sub(ftok, text)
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


def keep_name(text, d):
    """The declared name stays relative to the (prefixed) namespace."""
    ls = text.split('\n')
    for i, l in enumerate(ls):
        m = HDR.match(l)
        if m:
            ls[i] = l[:m.start(2)] + d['name'] + l[m.end(2):]
            return '\n'.join(ls)
    raise AssertionError(d['full'])


def generate():
    files_out = {}
    copymods = {}
    for f in SRC:
        if any(DECLS[k]['file'] == f for k in emit):
            copymods[modname(f)] = modname(outpath(f))
    for f in SRC:
        if modname(f) not in copymods:
            continue
        items = FILEITEMS[f]
        cl = closure(modname(f))
        imps = imports(f)
        newimps = [i for i in imps] + [modname(f)] + ([] if '--selftest' in sys.argv else ['L23a.H.Main'])
        newimps += sorted(copymods[m] for m in cl if m in copymods) + EXTRA_IMPORTS.get(f, [])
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
                    body.append(keep_name(rewrite(d['text'], d), d).rstrip() + '\n')
                continue
            l = it[1]
            if l.startswith('import ') or l.startswith('set_option autoImplicit') or \
                    l.startswith('set_option relaxedAutoImplicit'):
                continue
            mm = re.match(r'^namespace\s+(\S+)', l)
            if mm:
                ns = mm.group(1)
                nsstack.append(ns)
                parts = ns.split('.')
                body.append('open ' + ' '.join('.'.join(parts[:j]) for j in range(1, len(parts) + 1)))
                body.append('namespace ' + newns(ns))
                continue
            mm = re.match(r'^end\s+(\S+)', l)
            if mm and nsstack and mm.group(1) == nsstack[-1]:
                body.append('end ' + newns(nsstack.pop()))
                continue
            if l.startswith('open ') or l.startswith('  ') and body and body[-1].startswith('open '):
                body.append(l)
                continue
            body.append(rewrite(l, ctx) if ctx else l)
        txt = '\n'.join(body)
        txt = re.sub(r'\n(section)\n((?:variable[^\n]*\n|include [^\n]*\n|attribute[^\n]*\n|set_option[^\n]*\n|\s*\n)*)end\n',
                     '\n', txt)
        txt = re.sub(r'\n{3,}', '\n\n', txt)
        hdr = ('/- SPDX-License-Identifier: MIT\n   Generated by tools/l23a_vport.py from ' + f + ' for the SHAKE helper V20: '
               'the declarations that depend on\n   the helper image, `L12f.img170` -> `imgV20` (L23a/H/Main.lean). '
               'Do not edit. -/\n')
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
            print('WARN:', w)
        sys.exit(0)
    if '--check' in sys.argv:
        bad = [p for p, s in out.items() if not os.path.exists(R + p) or open(R + p).read() != s]
        if bad:
            print('l23a_vport: out of date:', ' '.join(bad)); sys.exit(1)
        print('l23a_vport: %d files up to date' % len(out))
    else:
        for p, s in out.items():
            os.makedirs(os.path.dirname(R + p), exist_ok=True)
            open(R + p, 'w').write(s)
            print(p, len(s.split('\n')))
        for w in sorted(set(WARN)):
            print('WARN:', w)
