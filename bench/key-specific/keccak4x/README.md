# Keccak-f[1600] on four states at once

`keccak4x.py` writes EVM bytecode that applies Keccak-f[1600] to four independent states held in 25 words of memory. It is the permutation of the 4-way helper of [`ZKNOX_mldsa_wire4x`](../../../src/ZKNOX_mldsa_wire4x.sol) (DECISIONS.md ADR-020), which derives four SHAKE128 streams of the ML-DSA matrix per call.

## Layouts

Word i holds lane i (i = x + 5y) of the four states, as in [`src/ZKNOX_shake4x.sol`](../../../src/ZKNOX_shake4x.sol).

- `fields`: state k in bits 64k .. 64k+63. A rotation of the four lanes by s takes one mask and 11 instructions.
- `bits`: bit z of state k at bit 4z + k. A rotation of the four lanes by s is a rotation of the whole word by 4s: 7 instructions, no mask. Theta, pi and chi are unchanged; each bit of a round constant becomes a nibble.

## Variants

`perm(A, B, variant, rot=0, layout="fields")`: state at memory address A, result at A, 25 words of work space at B, nothing else read or written in memory. Nothing below the stack level at entry is read or changed, and no item is left at exit. `rot` holds every lane rotated left by `rot` bits (only the round constants change).

| Variant | Layout | Bytes | Gas |
|---|---|---:|---:|
| `loop`: two rounds, A to B then B to A, run 12 times; the round constants are pushed at entry and consumed; `relocs` lists the PUSH2 of the loop head | fields | 4,406 | 53,008 |
| | bits | 2,466 | 44,656 |
| `unrolled`: 24 rounds, straight-line | fields | 43,837 | 52,512 |
| | bits | 20,377 | 44,160 |
| `resident`: `unrolled` in two segments of 12 rounds rewritten by [`../deep/resident.py`](../deep/resident.py) (EIP-8024), stack peak below 700 items | fields | 40,259 | 47,012 |
| | bits | 17,495 | 38,660 |

Gas of the kernel alone (static costs, memory already expanded), from [`minievm.py`](minievm.py).

## Helper

`helper_runtime(variant, layout)` is the runtime of the 4-way helper: calldata is the 800-byte state; it returns the permuted state, then the 21 rate lanes in the `fields` layout (six delta swaps per word in the `bits` layout), 1,472 bytes. [`build.py`](build.py) writes `test/f1600x4.hex` (Osaka: `loop`, `bits`, 7,764 bytes, 49,473 gas) and `test/f1600x4_8024.hex` (Bogota: `resident`, `bits`, 22,780 bytes, 43,531 gas), with their creation codes.

## Checks

```bash
python3 bench/key-specific/keccak4x/test_keccak4x.py   # every variant and helper against a Python Keccak-f[1600]
python3 bench/key-specific/keccak4x/build.py           # rewrites the four test/f1600x4*.hex files
```

`test/mldsa_wire4x.t.sol` also runs the Osaka helper in Forge against vectors of `bench/mldsa/tx/gen_wire4x_vectors.py`.
