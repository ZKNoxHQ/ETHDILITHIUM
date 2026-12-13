# Replay the stride-two dual-entry helper

These commands start from the ETHDILITHIUM checkout containing this update.
The drivers independently regenerate the bytecode, compare it with
`test/f1600_170.hex` and check both runtime hashes before running. The
Keccak-256 codehash is
`0xc81c32521076a8d972e911488f29316721043e88b33e02914caae8432b89c20b`.
Runtime SHA-256 is
`0621ed5319be8c453ee3a2586dc1e11583216538226b50455ed1cb17644f82c6`.

## Raw and wrapper proofs

Use Python 3.12 and the pinned ratchet checker. The Python SAT package
contains CaDiCaL 1.9.5 via the `Cadical195` solver. The checker uses it
and Z3 5.5.0 independently for each raw proof segment.

```bash
replay_root="$(mktemp -d)"
git init "$replay_root/checker"
git -C "$replay_root/checker" fetch --depth 1 https://github.com/MuncleUscles/pnp.fun.git b00539ab60b84b6ca37af057c754cc24d59ad392
git -C "$replay_root/checker" checkout --detach FETCH_HEAD
python3.12 -m venv "$replay_root/venv"
"$replay_root/venv/bin/python" -m pip install z3-solver==5.5.0.0 python-sat==1.9.dev25 pycryptodome==3.23.0
export PROOF_WORKERS=4
export PQ_RATCHETS_CHECKER="$replay_root/checker"
"$replay_root/venv/bin/python" -B test/f1600_replay/staged.py
"$replay_root/venv/bin/python" -B test/f1600_replay/wrapper.py
```

- **Raw.** Exactly 800 calldata bytes encode 25 clean 64-bit lane words.
  The pinned checker proves entry, 24 round transitions and exit against
  the reference Keccak-f[1600]. It proves exact Prague frame gas of 21,811
  in this model. There are 25 cuts at 1,056 active memory bytes. The first
  cut has an empty stack and clean state words at `[0,800)`. The 23
  intermediate cuts constrain all seven packed stack words and zero
  regions `[88,280)` and `[504,792)`. Other memory is arbitrary. The
  exit has clean state words and an empty stack. The wrapper replay
  checks that the only calldata accesses within the core are two
  zero fills from the end of calldata, independent of input length.
- **Batched.** For any other calldata length, under adequate gas,
  the result is the first 136 SHAKE256 bytes. This replay composes the
  shared round proof with separate Z3 wrapper obligations. The decoded
  loop prefix loads the offset and copies 136 bytes to `[864,1000)`.
  The proof factors out EVM `CALLDATACOPY`: byte `j` is read from
  `offset + j` when `j < size - offset`, and is zero otherwise.
  Symbolic initialization establishes zero lane state and offset, and
  each core cut preserves the offset word at `[1024,1056)`.
  The wrapper checks every terminal padding position, the unpadded
  full-block case, little-endian squeeze, and that each continuation
  advances the offset without overflow and reduces the remaining length.

## Measurements

With Foundry (`anvil` on PATH), run the deterministic Prague
differential check against the pinned baseline. It compares 16 raw lane
states and 19 SHAKE message lengths with the pinned FIPS reference and
Python `hashlib.shake_256`. It also checks every SHAKE length from 0 to
1,024 inclusive except 800, which selects the raw permutation.

```bash
git init "$replay_root/baseline"
git -C "$replay_root/baseline" fetch --depth 1 https://github.com/MuncleUscles/ETHDILITHIUM.git fc7d9f628663190cf6557df5cafb2a61ec7baff8
git -C "$replay_root/baseline" checkout --detach FETCH_HEAD
export ETHDILITHIUM_BASELINE="$replay_root/baseline"
"$replay_root/venv/bin/python" -B test/f1600_replay/differential.py
```

The raw runtime uses 21,811 frame gas versus 23,514 at PR #44.
SHAKE256 uses 23,618 versus 25,321 for 0–135 bytes and 46,331 versus
49,749 for 136–271 bytes. The 23,299-byte runtime costs 4,659,800 gas
in code deposit, an increase of 1,012,400 gas over PR #44.

For the existing Solidity benchmarks use Foundry, solc 0.8.30,
the checkout's pinned submodules and the same Python FFI setup in both
checkouts. This recipe creates the interpreter path required by the tests.

```bash
git init "$replay_root/ntt"
git -C "$replay_root/ntt" fetch --depth 1 https://github.com/ZKNoxHQ/NTT.git 3ac5f5dc0b204e91df4f68e347ade2bd4a82bb37
git -C "$replay_root/ntt" checkout --detach FETCH_HEAD
export PYTHONPATH="$replay_root/ntt/assets/pythonref"
for checkout in "$ETHDILITHIUM_BASELINE" "$PWD"; do
  (
    cd "$checkout" || exit 1
    git submodule update --init || exit 1
    python3.12 -m venv pythonref/myenv || exit 1
    pythonref/myenv/bin/python -m pip install pycryptodome==3.23.0 eth_abi==6.0.0 || exit 1
    make bench CORES=2 || exit 1
    forge test test/benchmarks.t.sol -j2 -vv
  ) || exit 1
done
forge test --match-path 'test/shake*.t.sol' -j2 -vv
```

| Verification gas, Forge 1.10.1 | #44 at `fc7d9f62` | Stride two | Saved |
|---|---:|---:|---:|
| ML-DSA-44 | 757,553 | 742,154 | 15,399 |
| ML-DSA-65 | 911,510 | 896,111 | 15,399 |
| ML-DSA-87 | 1,267,075 | 1,248,246 | 18,829 |
| ETH | 545,157 | 545,157 | 0 |

Run `forge build --sizes src` to check the deployable contracts. The
fixture loader separately enforces EIP-170 for the generated helper.
An unfiltered size report includes four oversized test harnesses.
