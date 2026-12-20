# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Private fused entries for the packed ML-DSA-44/87 hint masks."""

from pathlib import Path

from hint_rows import header, literal_header, previous_header, wide_rows


def hint_code(origin, level, *, legacy=False, v10=False, v12=False, v13=False, v14=False, v15=False, v22=False):
    seeded = not (legacy or v10 or v12 or v13 or v14)
    direct = seeded and not (v15 or v22)
    archived = legacy or v10 or v12
    rows, omega = {"44": (4, 80), "87": (8, 75)}[str(level)]
    lanes = (1 << (8 * rows)) // 255
    code = bytearray()
    labels = {}
    refs = []

    def op(s):
        code.extend(bytes.fromhex(s))

    def push(x):
        n = (x.bit_length()+7)//8
        code.append(0x5f+n)
        code.extend(x.to_bytes(n,'big'))

    def dest(name):
        labels[name] = origin+len(code)
        op('5b')

    def address(name):
        refs.append((name,len(code)+1))
        op('610000')

    def reject_if():
        address('bad')
        op('57')

    dest('hints')
    if archived:
        # The caller provides 32 bytes of ignored prefix, omega index slots
        # and cumulative row counts. Subtract adjacent counts in parallel.
        if legacy:  # V9 bytecode reconstruction in the replay harness
            push((1<<256)//255)
            op('80 6001 90 03')  # ones mask
        else:
            push((1<<256)//255 - 1)  # low byte is zero
        push(32 + omega)
        op('35')
        push(256 - 8 * rows)
        op('1c 80 6008 1c 81 03')  # counts widths
        op('80 82 17')
        push(0x80 * lanes)
        op('16')
        push(omega)
        op('83 601f 1a 11 17')
        reject_if()
        # Zero padding: [0,32), [32,64) and [omega-32,omega).
        op('81 601f 1a 6003 1b')
        op('6020 35 81 1b 90')  # head shift
        # Shift the middle word by max(shift-256, 0) bits.
        op('6040 35 610100 82 03 60ff 83 11 02 1b 90 91 17 90')
        push(8 * omega)
        op('03 5f 19 90 1b 19')
        push(omega)
        op('35 16 17')
        reject_if()
    else:
        op(previous_header(level) if v13 else literal_header(level) if v14 else header(level))
        reject_if()
    op('80')
    push(0x60 * lanes)
    op('16')
    address('ready' if direct else 'wide')
    op('57 6003 1b')
    if direct:
        generated = Path(__file__).resolve().parents[2] / "verity/generated"
        fast = (generated / f"shortRows{level}.hex").read_text().splitlines()
        assert len(fast) == rows
        if rows == 8:
            # The 87 image has room for a PUSH32 instead of NOT and DIV.
            # Keep both the header and the per-row rejection branches.
            push((1 << 256) // 255 - 1)
            steps = bytes.fromhex((generated / "shortMask87.hex").read_text())
            assert len(steps) == 31 * 8 and all(steps[i] == 0x5b for i in range(0, len(steps), 8))
            for i, row in enumerate(fast):
                op(row)  # x, empty mask, distance, bad
                reject_if()
                address(('inline', i))
                op('03 56')
                code.extend(steps)
                dest(('inline', i))
                op('59 52 50')
        else:
            # ML-DSA-44, like 65, shares the 31-step table with the wide path.
            address('finish')
            op('60ff 36 19 04')
            for i, row in enumerate(fast):
                address(('fast', i))
                op(row)
                reject_if()
                op('85 03 56')
                dest(('fast', i))
                op('50 59 52')
        op('59 5f f3')
    elif seeded and not v15 and rows == 8:
        # V16–22 inlined the table at depth six and branched on each bad row.
        steps = bytes.fromhex((Path(__file__).resolve().parents[2] /
                               "verity/generated/shortMask87.hex").read_text())
        op('60ff 36 19 04')
        for i in range(8):
            op('82')
            push(24+i)
            op('1a 35 5f 83')
            push(24+i)
            op('1a 82 80 6008 1c 81 81 03 86 01 18 18 84 16 81 610100 03 1b')
            reject_if()
            address(('inline', i))
            op('03 56')
            code.extend(steps)
            dest(('inline', i))
            op('59 52 50')
        op('59 5f f3')
    else:
        address('row')
    # Short rows fall through. Only a wide row pays for the join.
    if legacy or v10:
        address('ready')
        op('56')
        dest('wide')
        address('long')
    dest('ready')
    if direct:
        address('long')
    # [one,counts,widths,target,mask] remain under each row in V15.
    # For 1 <= CALLDATASIZE <= 255, NOT(CALLDATASIZE) / 255 equals
    # floor(2**256/255) - 1. See HintDelta.maskLiteral.
    op('60ff 36 19 04' if seeded else '6001')
    for i in range(rows):
        address(i)
        op('83')
        push(32-rows+i)
        # Seed the empty mask between width and end. SWAP2 puts all
        # three words in order at the start of the row.
        op('1a 5f 86' if seeded else '1a 85')
        push(32-rows+i)
        op('1a 85 56' if seeded else '1a 84 56')
        dest(i)
        op('50')
        if archived:
            push(32*i)
        else:
            op('59')  # MSIZE is 32*i, including after a wide row.
        op('52')
    if archived:
        push(32 * rows)
    else:
        op('59')  # one word per row
    op('5f f3')
    dest('row')
    op('35 91' if seeded else '35 90')
    # [ret,w,bits]. Validate the strict order using the low n
    # bytes only. No observation depends on the arbitrary prefix.
    if seeded:
        # [ret,w,0,bits], one extra stack slot compared to V14.
        op('82 80 6008 1c 81 81 03 87 01 18 18 85 16')
    elif legacy:
        op('81 80 6008 1c 80 82 03 8b 90 03 18 18 19 88 16')
    else:
        # ~(x-y-ones) = y-x+mask. See HintDelta.orderMask.
        op('81 80 6008 1c 81 81 03 8a 01 18 18 88 16')
    op('81 610100 03 1b')
    reject_if()
    # Each step is eight bytes. The target is a JUMPDEST for every
    # allowed width, with width zero going directly to finish.
    if not seeded:
        op('5f 90')
    address('finish')
    op('03 56')
    begin = len(code)
    for i in range(1, 32):
        op('5b 87 82 60' if seeded else '5b 83 82 60')
        code.append(i)
        op('1a 1b 17')
    dest('finish')
    assert labels['finish']-origin-begin == 248
    op('91 56')
    if archived:
        dest('long')
        # Decode each wide row from the right, with a one-byte overlap
        # so every adjacent pair is checked and duplicate bits vanish under OR.
        # Up to three chunks per row, and two rows may be wide.
        op('6020 82 10')
        address('short')
        op('57')
        # Scratch space after the masks holds end, ret, n, partial mask.
        op('610100 52 90 610120 52 610140 52 5f 610160 52')
        dest('again')
        address('chunk')
        op('60f8 610100 51')
        address('row')
        op('56')
        dest('chunk')
        op('50 610160 51 17 610160 52')
        op('601e 610100 51 03 610100 52')
        op('601e 610140 51 03 80 610140 52')
        op('601f 90 11')
        address('again')
        op('57')
        address('head')
        op('610140 51 6003 1b 610100 51')
        address('row')
        op('56')
        dest('head')
        op('50 610160 51 17 5f 610120 51 56')
    else:
        wide_rows(op, dest, address, seeded=seeded)
    dest('short')
    op('91 6003 1b 91' if seeded else '90 6003 1b 90')
    address('row')
    op('56')
    if not (direct or legacy or v10):
        dest('wide')
        address('long')
        address('ready')
        op('56')
    dest('bad')
    op('6001 5f 52 6020 5f f3')
    for key, p in refs:
        code[p:p+2] = labels[key].to_bytes(2,'big')
    return bytes(code)
