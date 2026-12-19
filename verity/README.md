# ML-DSA-65 kernels in Verity

The [Verity source](Response65.lean) contains two stateless `verity_contract` declarations. They implement the response decoder, the specialized hint checks and the matrix kernel's final UseHint and packing step. [Emit.lean](Emit.lean) invokes the LFG Labs compiler on the function bodies and specializes their Yul expressions at fixed positions. The Solidity entry points, the long-row fallback, the NTT schedules and the SHAKE helper remain in the existing codebase.

The reference is [b530378cbeba](https://github.com/ZKNoxHQ/ETHDILITHIUM/commit/b530378cbeba2060f7c3c245199c66771067c4b6). Both `verify` overloads, `setKey`, the constructor argument, the 38,112-byte key and the 3,309-byte signature keep their previous formats. ABI and empty storage layout match byte for byte. The verifier still creates two stateless helpers. The matrix code hash changes, so deploy through the constructor and review any implementation allowlists before upgrading. No network deployment is required to run the tests.

## Results

Cold calls on the same inputs, solc 0.8.30, via IR, one million optimizer runs, Osaka. Each mean covers 100 signatures. See [summary](results/summary.csv), [paired execution](results/execution.csv), [receipts](results/receipts.csv) and [upgrade checks](results/upgrade.log).

| Measurement | Before | Verity | Saved |
|---|---:|---:|---:|
| Wallet execution, direct | 618,041.67 | 615,634.00 | 2,407.67 |
| Wallet execution, ERC-1967 | 633,904.67 | 631,497.00 | 2,407.67 |
| FIPS overload, 32-byte messages, direct | 618,435.67 | 616,028.00 | 2,407.67 |
| FIPS KAT execution, variable messages, direct | 897,020.55 | 894,610.42 | 2,410.13 |
| Wallet receipt, either route | 1,364,881.20 | 1,364,881.20 | 0.00 |
| FIPS KAT receipt, direct | 1,518,959.06 | 1,517,487.36 | 1,471.70 |

Every signed wallet call saved 1,926 to 2,787 execution gas. The transaction data floor bound all 100 wallet receipts. It bound 39 of 100 variable-length KAT receipts in the direct comparison. The ERC-1967 test changes the implementation slot in a local fixture and checks a sentinel. Wallet-specific access control remains outside this test.

| Deployment | Before | Verity |
|---|---:|---:|
| Creation gas including the two kernels | 12,067,004 | 12,320,065 |
| Verifier runtime, bytes | 12,907 | 14,153 |
| Matrix runtime, bytes | 24,332 | 24,218 |
| Forward runtime, bytes | 15,983 | 15,983 |
| Initcode with helper argument, bytes | 44,924 | 46,202 |
| [Inherited test contract](results/inheritance.log) initcode, bytes | 47,808 | 49,086 |

Specialization adds 253,061 creation gas. Only 66 bytes remain under the 49,152-byte limit for the inherited test fixture. Recheck the exact initcode of downstream derived contracts. The implementation itself has 2,950 bytes of headroom.

## Implementation and proof scope

- **Response.** Gather three overlapping calldata words at −4, −2 and 0 bytes. Reverse triples except the eighth triple. One truncated product and three cyclic products place 12 unsigned 20-bit fields in four lanes at bit offsets 40, 20 and 0. The independent [model](../pythonref/ntt_mont/model_ntt_dot.py) reads the generated source and checks all seven windows and the tail, including bit placement, carry bounds and surrounding bytes.
- **Hints.** Dispatch rows of lengths 1 through 13 to fixed expressions. Lengths 5 through 13 use the low bit of each byte to detect a borrow in a packed subtraction. Lengths 2 through 4 compare adjacent one-hot masks. Empty rows and lengths 14 through 55 use the retained general decoder. Count, weight and padding checks remain active.
- **Matrix.** Four delta swaps transpose the 256 hint bits once per row. Two shifted loads per pair and a shared shift place 16 cells at the offsets needed for the final multiplication. The matrix row falls from 41,175 to 40,969 gas, saving 1,236 gas over six rows.
- **Lowering.** Verity emits the expressions through `compileStmtList`. Host blocks use the compiler's Yul AST and pretty printer. The decoder and hint blocks go through solc as inline Yul. The [terminal block](generated/phase.yul) also goes through a small, explicitly restricted local stack emitter in Lean to fit the existing matrix schedule. The Python generator appends the resulting [bytecode](generated/phase.hex). The [three-way check](check_phase.py) compares that exact suffix to solc's independent Yul lowering and a scalar oracle.
- **Proof.** [Order.lean](Order.lean) proves the packed order predicate for every input word at the nine specialized lengths. [Bridge.lean](Bridge.lean) connects it to `Response65.ordered` on the arguments supplied by the dispatcher. The [axiom report](results/lean.log) records the native evaluation dependency of Lean's `bv_decide`. The intrinsic declaration assumes standard EVM MULMOD semantics. The proof covers the order predicate only. The remaining arithmetic, dispatcher, assembler, compiler and complete deployed verifier rely on separate checks. This is experimental code without an independent audit.

## Reproduce

Run from the repository root. A source ZIP includes snapshots of the Solidity submodules. A Git checkout needs `git submodule update --init --recursive`. The Verity project has its own toolchain, separate from the existing `formal/` project. The regeneration script fetches [LFG Labs Verity](https://github.com/lfglabs-dev/verity/tree/ab64f5c457402b63f499b6b3a3fe78a5b9098239) at the pinned revision. Set `VERITY_DIR` to an existing checkout of that revision to reuse it. The small Lake project imports only the compiler and DSL modules needed by these kernels. The registry context declaration follows upstream `Contracts.Common` under the [MIT license](Verity-LICENSE.md).

Use Lean 4.36.0 via elan, Foundry 1.7.1, solc 0.8.30 on PATH, Python 3.12 and Node 24. The pre-generated Solidity sources also work without Lean.

```bash
python3 -m venv pythonref/myenv
source pythonref/myenv/bin/activate
python -m pip install -r pythonref/requirements.txt
python -m pip install pyrevm==0.3.7 eth-abi==6.0.0 eth-utils==6.0.0 pycryptodome==3.23.0
(cd js && npm ci --ignore-scripts)
bash verity/rebuild.sh
bash verity/test.sh
```

The test script uses the reference commit in local Git history. When running from the ZIP, supply the bundled baseline source directory with `bash verity/test.sh reference`. Output goes to `out/verity-tests`. The [recorded results](results/) use the same test programs. The main validation sets overlap.

| Check | Result |
|---|---|
| [Decoder](results/decoder.log) | 5,120 boundary cases on dirty memory |
| [Matrix](results/matrix.log) | 3,336 matching rows, including unrestricted inputs |
| [Phase](results/phase.log) | 2,752 matching rows across the three implementations |
| [Noble 0.5.4](results/noble.json) | 5,681 ML-DSA-65 inputs, including 645 accepted, 5,024 rejected and 12 length or context reverts |
| [Foundry](results/forge.log) | 95 tests passed across 28 suites for ML-DSA-65, Ledger compatibility, oracles, benchmarks and challenge comparison |
| [Osaka](results/upgrade.log) | 335 distinct calls, two versions and two routes, 1,340 transaction receipts and call results |
