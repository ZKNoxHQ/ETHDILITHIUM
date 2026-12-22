# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Private 93-byte entry for the six packed ML-DSA-65 hint masks."""

from pathlib import Path

from hint_rows import header, literal_header, previous_header, wide_rows


def hint_code(origin, *, legacy=False, v10=False, v12=False, v13=False, v14=False, v15=False):
    seeded = not (legacy or v10 or v12 or v13 or v14)
    direct = seeded and not v15
    archived = legacy or v10 or v12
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
        # The caller provides 32 bytes of ignored prefix, 55 index slots
        # and six cumulative counts. Subtract adjacent counts in parallel.
        if legacy:  # V9 bytecode reconstruction in the replay harness
            push((1<<256)//255)
            op('80 6001 90 03')  # ones mask
        else:
            push((1<<256)//255 - 1)  # low byte is zero
        op('6057 35 60d0 1c 80 6008 1c 81 03')  # c d
        op('80 82 17 65808080808080 16')
        op('6037 83 601f 1a 11 17')
        reject_if()
        # Zero padding: [0,32) and [23,55) overlap.
        op('81 601f 1a 6003 1b')
        op('6020 35 81 1b 90')
        op('6101b8 03 5f 19 90 1b 19 6037 35 16 17')
        reject_if()
    else:
        op(previous_header(65) if v13 else literal_header(65) if v14 else header(65))
        reject_if()
    # Select a decoder once. For six widths <32 the shift has
    # no cross-byte carry and each width becomes a jump distance.
    op('80 65202020202020 16')
    address('ready' if direct else 'wide')
    op('57 6003 1b')
    if direct:
        # Keep a single copy of the insertion table for all rows, including
        # the two overlapping chunks used for a wide row. Inline just the
        # six checks and jump straight into the selected insertion step.
        address('finish')
        op('60ff 36 19 04')
        fast = (Path(__file__).resolve().parents[2] /
                'verity/generated/shortRows65.hex').read_text().splitlines()
        assert len(fast) == 6
        for i, row in enumerate(fast):
            address(('fast', i))
            op(row)
            reject_if()
            op('85 03 56')
            dest(('fast', i))
            op('50 59 52')
        op('59 5f f3')
    else:
        address('row')
    # Preserve the old row dispatch when replaying earlier implementations.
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
    for i in range(6):
        address(i)
        op('83')
        push(26+i)
        # Seed the empty mask between width and end. SWAP2 puts all
        # three words in order at the start of the row.
        op('1a 5f 86' if seeded else '1a 85')
        push(26+i)
        op('1a 85 56' if seeded else '1a 84 56')
        dest(i)
        op('50')
        if archived:
            push(32*i)
        else:
            op('59')  # MSIZE is 32*i, including after a wide row.
        op('52')
    op('60c0 5f f3' if archived else '59 5f f3')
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
        # A row longer than 31 bytes occurs at most once. Decode it as
        # n-30 bytes followed by 31, overlapping exactly one byte. Its
        # duplicated bit disappears under OR and every adjacent pair
        # belongs to one of the two strict-order checks.
        op('6020 82 10')
        address('short')
        op('57')
        # [ret,n,end] -> save ret and end above the six output masks.
        op('80 60c0 52 91 60e0 52')  # end n
        op('601e 90 03 6003 1b 90 601e 90 03')  # bits end'
        address('left')
        op('91 90')  # left bits end'
        address('row')
        op('56')
        dest('left')
        op('50 610100 52')
        address('right')
        op('60f8 60c0 51')
        address('row')
        op('56')
        dest('right')
        op('50 610100 51 17 5f 60e0 51 56')
    else:
        # At most 55 indices. After the first chunk at most 25 remain.
        wide_rows(op, dest, address, seeded=seeded, two_chunks=True)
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
