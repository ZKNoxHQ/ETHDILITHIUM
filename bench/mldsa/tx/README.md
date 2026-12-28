# Whole-transaction gas of an ML-DSA verification

This folder measures what a transaction pays from end to end when it carries an ML-DSA signature and its public key to the verifiers of this branch. Under the Glamsterdam gas schedule, which Hegotá inherits, the calldata floor of EIP-7976 decides the receipt of every one of them. The [V25 report](../../../verity/V25.md) gives the results and the wire format of [ZKNOX_mldsa_wire](../../../src/ZKNOX_mldsa_wire.sol).

## What is measured and what is computed

- `txbench` replays transactions in revm 43 under two rule sets: `OSAKA`, and `AMSTERDAM` for EIP-2780, EIP-7976, EIP-8037, EIP-8038 and EIP-7954. For every call it checks the return value and reports the receipt, the total before the floor, the floor, the execution gas and the state gas.
- `txgas.py` holds the same rules, transcribed from the EIP texts of ethereum/EIPs at `255a0b1`. `sweep.py` asserts that every receipt and every floor equal these formulas, and that the state gas of every single-account creation equals `CPSB * (code bytes + 120)`.
- The EIP-8141 frame transaction is computed with `txgas.frame_tx` from the measured execution gas. Nothing executes a frame transaction here, and no verifier of this branch runs in the pure context of a PROOF frame.
- `reference.csv` is computed too: a frame transfer under the leanSPHINCS protocol verifier and a transaction calling a precompile priced as in EIP-8051.

## Files

| File | Role |
|---|---|
| `txbench/` | revm harness with the commands `run`, `profile` and `code` |
| `txgas.py` | transaction formulas for Osaka, Amsterdam and EIP-8141 frames, with self-tests against figures quoted in the EIPs |
| `wire.py` | wire key encoder with its choice of blocks, and an expander written with hashlib SHAKE128 and a schoolbook NTT |
| `common.py` | addresses, compiled artifacts and benchmark inputs |
| `mkscen.py` | scenario of the V23 verifiers, called directly and through an ERC-1967 fixture |
| `mkscen_wire.py` | scenario of the wire front end: transports, `expandKey` calls, proxy |
| `sweep.py` | three levels, two rule sets, both forms of t1 and every number of SHAKE128 blocks up to the balance of the floor |
| `report.py` | cheapest transport, payload table, routes through a proxy, comparison with the key-specific figures quoted from the README of main, frame model, reference points, Markdown tables |
| `gen_wire_vectors.py` | vectors of `test/mldsa_wire.t.sol` |
| `fuzz_expand.py` | `expandKey` on the 100 keys of each level with random numbers of blocks, compared with the expanded key of the JS tooling |
| `mutate.py` | mutation run of `test/mldsa_wire.t.sol` |
| `wire4x.py` | wire key of `ZKNOX_mldsa_wire4x` (block counts in front of A), its choice of blocks and an independent expander |
| `mkscen_wire4x.py` | scenario of the 4-way front end: transports `t10x8b3` (8 polynomials from 3 blocks each), `expandKey` calls, proxy |
| `sweep4x.py` | both front ends around their cheapest transports, 100 keys per level, both rule sets; writes `receipts4x.csv` and `best4x.csv` (copies in `results4x/`) |
| `gen_wire4x_vectors.py` | vectors of `test/mldsa_wire4x.t.sol` |
| `fuzz_expand4x.py` | `expandKey` of the 4-way front end on the 300 benchmark keys with random block counts, under both helpers |

A transport is named by the form of t1 and the number of SHAKE128 blocks of the matrix left to RejNTTPoly. `t23` carries the transformed t1 in 23-bit fields and `t10` the 10-bit t1 of the FIPS 204 key; the words of the matrix that the blocks do not fill travel as 23-bit fields. `t10b16` on ML-DSA-65 is a key of 21,529 bytes: 4 polynomials derived from four blocks each, with their last four words explicit, 26 explicit polynomials and six polynomials of t1 at 320 bytes. `wire.plan` picks the polynomials: four blocks at most per polynomial, and first the polynomials whose blocks reject nothing.

## Reproducing

Run from the repository root with Foundry 1.7.1, Solidity 0.8.30, Node, Rust 1.91 or later (revm 43.0.3 requires it) and Python 3 with `eth-abi`, `eth-utils` and `pycryptodome`. The signer environment of `pythonref/requirements.txt` provides the three packages.

```bash
git submodule update --init --recursive
(cd js && npm ci --ignore-scripts)
forge build
node bench/mldsa/wallet_all.mjs
cargo build --release --locked --manifest-path bench/mldsa/tx/txbench/Cargo.toml
python3 bench/mldsa/tx/sweep.py out/v25 100
python3 bench/mldsa/tx/report.py out/v25
for f in receipts deployment best payload proxy proxy_cheapest key_specific frame reference; do cmp out/v25/$f.csv verity/resultsV25/$f.csv; done
cmp out/v25/tables.md verity/resultsV25/tables.md
python3 bench/mldsa/tx/fuzz_expand.py out/v25
```

`bash verity/testV25.sh` runs these steps after the Forge tests of the front end, then the complete Forge suite. It takes its interpreter from `PYTHON`, for example `PYTHON=pythonref/myenv/bin/python bash verity/testV25.sh`. The sweep takes about three minutes on two cores once the artifacts exist.

One call can be profiled by instruction range and by callee:

```bash
python3 bench/mldsa/tx/mkscen_wire.py 65 AMSTERDAM /tmp/s.json 1 t10b16
bench/mldsa/tx/txbench/target/release/txbench profile /tmp/s.json 0 /tmp/profile.json
```

## Vectors and mutation run

`gen_wire_vectors.py` writes `test/KAT/wire/wire{44,65,87}.json` and `streams.json` from committed files only. The expected hashes of the random and edge keys come from `wire.expand`, which shares no code with the contract or with the JS tooling.

`mutate.py ROOT [PART PARTS]` applies each of its 61 edits to `ROOT/src/ZKNOX_mldsa_wire.sol` or to `ROOT/src/ZKNOX_mldsa_wire_ntt.sol`, runs the Forge tests of the front end and expects at least one failure. Give it a copy of the repository, since it rewrites the source files while it runs. The [archived log](../../../verity/resultsV25/mutation.log) lists the tests that detect each edit, and the edits that change no behaviour.

## The 4-way front end

`ZKNOX_mldsa_wire4x` (DECISIONS.md ADR-020) derives the polynomials of the matrix four at a time with the helper of `bench/key-specific/keccak4x`. After the steps above:

```bash
python3 bench/key-specific/keccak4x/build.py
forge test --match-path test/mldsa_wire4x.t.sol
python3 bench/mldsa/tx/sweep4x.py out/v4x 100
python3 bench/mldsa/tx/fuzz_expand4x.py out/v4x
cmp out/v4x/best4x.csv bench/mldsa/tx/results4x/best4x.csv
```
