# Kernel generators

Code generators and bound models for the packed kernels of `src/`. They are
development tools: nothing here runs in `make test` or `make bench`, and the
verifiers do not depend on Python.

| Script | Emits / checks | Status |
|-|-|-|
| `gen_ntt_dot.py` | `src/ZKNOX_NTT_dilithium_dot.sol` (forward dot kernel, `nttInvPhaseTailTb`) | reproduces the file byte for byte |
| `gen_core_dot.py [44\|65\|87]` | `src/dilithium{44,65,87}/ZKNOX_dilithium{44,65,87}_core_dot.sol`, from the `core*_dot_{head,tail}.sol.in` parts beside it | reproduces the three files byte for byte |
| `model_ntt_mont.py` | schedule and lane bounds of the Montgomery NTT | passes |
| `model_ntt_dot.py` | constants and bounds of the dot kernels, z decoders, UseHint, the fixed-point inverse tail and its hint thresholds (every r in [0, q) with NumPy) | passes |

Regenerating a file (from the repository root):

```bash
python3 tools/gen/gen_core_dot.py 65 | forge fmt --raw - > src/dilithium65/ZKNOX_dilithium65_core_dot.sol
```

`make check_generated` regenerates the four reproducible files and fails if any
differs from what is committed.

## What the models check, and on what

The two models are not proofs about the generated Yul; they are of two kinds,
and the link between a model and the shipped kernel is the differential test
suite (`test/`), which holds every packed kernel to the scalar references on
random, saturated and boundary inputs (audit F-08):

| Step of `model_ntt_dot.py` | Checks | On |
|-|-|-|
| 1 table | `_TW_DOT` recomputed from the psirev tables and `_TW_MONT` | the constants read from the `.sol` files |
| 2 forward, 3 inverse / matvec | lane bounds (no borrow, no carry) and the results against the scalar layers | **Python transcriptions** of the kernels, constants read from the sources |
| 4 z decoders | every input bit lands where BitUnpack puts it, no carry reaches a kept bit | the constants read from the sources, arithmetic transcribed |
| 5 UseHint | the fixed-point form against FIPS 204 UseHint for every r in [0, q) | transcription |
| 6 inverse tail (ADR-015) | the 22 multiplier uses of `nttInvPhaseTailTb` are `ceil(2^64 w/q)` of the weights of the last three inverse layers composed with 1/256, derived here from FIPS 204 Alg. 42 (zeta = 1753); the lane intervals of both blocks of the kernel (inputs canonical: the stores of the first block are < 8q, no subtraction of the second block borrows, the positive operands of every output sum to < 64q); the error bound that follows (< 128q + 1 phase units) is the one the decoder step then uses; then `_PHASE_BIAS44/16` and the cell decoding for every residue | **the Yul of the committed `src/ZKNOX_NTT_dilithium_dot.sol`, parsed statement by statement** (interval arithmetic), and the constants of `ZKNOX_dilithium_phase_hint.sol` |

`model_ntt_mont.py` checks the schedule and lane bounds of the Montgomery NTT
on a Python model of the fused passes; `src/ZKNOX_NTT_dilithium_mont.sol` is
hand-maintained (its first generator, `gen_ntt_mont.py`, was retired when it
no longer reproduced the file: the recomposed twiddle table and the lane-split
and tail kernels were never in it). The constants `_Q4_*`, `_QINV`, `_M32` and
the twelve literal twiddle pairs that `gen_ntt_dot.py` copies from that file
are checked by `model_ntt_dot.py` (steps 1 and 2) and by `bounds_fw_matvec`-style
interval checks in step 3.
