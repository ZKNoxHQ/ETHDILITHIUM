# sring changelog

## 1.0.1 (2026-12-25)

Rebuilt and measured on `43aef34` (slab 1.5.0, tail 1.4.0, deep 1.1.1). No change of the code: the artifacts and the generated files of 1.0.0 are reproduced byte for byte.

Changed

* `README.md`, `DECISIONS.md`, `logs`: on this commit `DFQ44G3` takes 407,964.04 gas (412,048.04 on `78d1298`, before the UseHint and packing stage of `slab/pack44.py`). `DFS44G3` saves 44,496.00 gas against it (10.91 %) and `DFS44G3C` 43,824.00 (10.74 %). Implementation creation of `DFQ44G3`: 94,538,937 gas.
* An experiment that is not in the tree is described where it was named.
* `README.md` lists the stage on 32 coefficients of `slab/pack44.py` among what is not built here.

## 1.0.0 (2026-12-24)

First version. ML-DSA-44, Bogota profile only. Experimental. Built and measured on `78d1298` (slab 1.4.0, tail 1.3.0, deep 1.1.0).

Added

* `smath.py`: the ring S = Z_q[Z]/(Z^4 + 1) on words of four 56-bit lanes, the points rho^(8 n + 1), reference transforms (`forward`, `inverse`, `junction`, `from_ntt`), the FIPS 204 pieces, Plantard multipliers, and `Sum`: the interval of every lane of a sum that is not reduced, through additions, subtractions and rotations.
* `gen.py`: abstract instructions over named values and a scheduler that derives the stack moves (DUP, SWAP, DUPN, SWAPN, EXCHANGE); integer model of the same instructions.
* `fwd.py`: `zdft8`, the transform of length eight in Z (twelve butterflies, five rotations); the decoder of a response (transposed windows, range check, lift); the forward kernel: 128 MULMOD by constants, 16 transforms, 128 phases, 9,036 gas per polynomial.
* `slab.py`, `key-s.mjs`: the key contract, 1,280 constants, the first transform of the inverse on its sums. Inline form 53,046 bytes, 43,131 gas before memory; compact form 47,659 bytes, 43,803 gas.
* `inv.py`: the inverse kernel from the junction words: twiddle at the load, transform, untwist, index of Decompose from the product that is not reduced, UseHint and w1; 10,785 gas per row.
* `kernel.py`, `make.py`: the tail and `DFS44G3` (`DFS44G3C` for the compact key contract): the host of `DFX44G3` with one copy of the responses, the draw record of `Draw44S.sol`, no response, challenge or terminal call. Runtime 51,091 bytes.
* `evm.py`, `check.py`: an interpreter for straight-line kernels with EIP-8024 and the checks of the pieces against integer references, in the interpreter and in revm, with mutants.
* `run.sh`, `results.py`, `logs`, `checksums`.

Measured

* `DFS44G3`: 363,468.04 gas per verification, mean of 100 keys (362,961 to 363,983), receipt 418,041.44. `DFS44G3C`: 364,140.04 (363,633 to 364,655), receipt 418,713.44. On the same run `DFQ44G3`: 412,048.04. Saved against it: 48,580.00 gas (11.79 %) and 47,908.00 gas (11.63 %).
* By component for key 0 of `DFS44G3`: proxy 5,657, host frame 16,406, decode 19,172, forward transforms 45,180, inverse with hints and w1 43,140, hint parser 1,761, key contract 44,027, SHAKE256 187,637; total 362,980.
* Implementation creation 79,104,031 gas (94,525,647 for `DFQ44G3`). Key installation 82,340,331.56 gas for the inline form, 74,008,630.56 for the compact form, in one creation (80,280,898.40 for `DFQ44G3`).
* Earlier builds of this layout, not kept: transforms with scalar roots (22 products per block of eight, key contract of one MULMOD per entry without transform) gave 382,080.04, then 379,476.04 after tuning. The change to roots that are powers of Z gave 363,468.04.
