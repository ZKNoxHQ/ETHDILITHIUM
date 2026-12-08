# Kernel generators

Code generators and bound models for the packed kernels of `src/`. They are
development tools: nothing here runs in `make test` or `make bench`, and the
verifiers do not depend on Python.

| Script | Emits / checks | Status |
|-|-|-|
| `gen_ntt_dot.py` | `src/ZKNOX_NTT_dilithium_dot.sol` (forward dot kernel, `nttInvPhaseTailTb`) | reproduces the file byte for byte |
| `gen_core_dot.py [44\|65\|87]` | `src/dilithium{44,65,87}/ZKNOX_dilithium{44,65,87}_core_dot.sol`, from the `core*_dot_{head,tail}.sol.in` parts beside it | reproduces the three files byte for byte |
| `gen_ntt_mont.py` | first version of `src/ZKNOX_NTT_dilithium_mont.sol` | **stale**: see below |
| `model_ntt_mont.py` | schedule and lane bounds of the Montgomery NTT | passes |
| `model_ntt_dot.py` | constants and bounds of the dot kernels, z decoders, UseHint, the fixed-point inverse tail and its hint thresholds (every r in [0, q) with NumPy) | passes |

Regenerating a file (from the repository root):

```bash
python3 tools/gen/gen_core_dot.py 65 | forge fmt --raw - > src/dilithium65/ZKNOX_dilithium65_core_dot.sol
```

`make check_generated` regenerates the four reproducible files and fails if any
differs from what is committed.

## `gen_ntt_mont.py` is stale

`src/ZKNOX_NTT_dilithium_mont.sol` was changed after its last generation (the
file was last modified in commit `ccdc874`, the generator in `f85ca80`): the recomposed twiddle table and the lane-split and tail kernels
(`nttFwMontPackedFusedTbSplit`, `nttInvMontPackedTailTb`) are not in the
generator, whose output is about 670 lines shorter. The committed `.sol` is the
reference; the generator is kept as the record of how the fused passes are
scheduled, until it is brought back in line or retired.
