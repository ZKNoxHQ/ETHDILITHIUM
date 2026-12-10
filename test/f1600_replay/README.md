# Replay the shared-rho dual-entry helper

These commands start from the ETHDILITHIUM checkout containing this update.
The drivers independently regenerate the bytecode, compare it with
`test/f1600_170.hex` and check both runtime hashes before running. The
Keccak-256 codehash is
`0xa7f2864e8316eb15802a09fb92818efc7657a9ed845108a59eb2c838f4ccd736`.
Runtime SHA-256 is
`71a31038f697a12bed1977c5f77cdbc7421317b1d42bf95fe213e871a1e67db1`.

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
export PQ_RATCHETS_CHECKER="$replay_root/checker"
"$replay_root/venv/bin/python" -B test/f1600_replay/staged.py
"$replay_root/venv/bin/python" -B test/f1600_replay/wrapper.py
```

- **Raw.** Exactly 800 calldata bytes encode 25 clean 64-bit lane words.
  The pinned checker proves entry, 24 round transitions and exit against
  the reference Keccak-f[1600]. It proves exact Prague frame gas of 23,514
  in this model. There are 25 cuts at 1,056 active memory bytes. The first
  cut has an empty stack and clean state words at `[0,800)`. The 23
  intermediate cuts constrain the seven live stack words, the global
  mask and a zero memory word at `[736,768)`. Five other stack words
  are unconstrained at each intermediate cut. The exit has clean state
  words in memory and six unconstrained stack words. Other memory bytes
  and unspecified word portions at the cuts are arbitrary.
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
Python `hashlib.shake_256`.

```bash
git init "$replay_root/baseline"
git -C "$replay_root/baseline" fetch --depth 1 https://github.com/MuncleUscles/ETHDILITHIUM.git 92db3e480ad1837a5ecd00cc7b1da1a2f7a19808
git -C "$replay_root/baseline" checkout --detach FETCH_HEAD
export ETHDILITHIUM_BASELINE="$replay_root/baseline"
"$replay_root/venv/bin/python" -B test/f1600_replay/differential.py
```

The raw runtime uses 23,514 frame gas versus 29,145 at the baseline.
SHAKE256 uses 25,321 versus 30,978 for 0–135 bytes, and 49,749 versus
61,728 for 136–271 bytes. Code deposit is 3,647,400 gas for the candidate
runtime alone.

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

| Benchmark | PR #44 at `92db3e48` | Shared-rho |
| --- | ---: | ---: |
| ML-DSA-44 | 812,456 | 757,553 |
| ML-DSA-65 | 963,913 | 909,010 |
| ML-DSA-87 | 1,332,122 | 1,264,575 |
| ETH (native Keccak) | 542,704 | 542,704 |

Both revisions passed all 10 benchmark tests. The candidate passed all 35
SHAKE tests, including the upstream fuzz runs. These are execution
measurements from the existing suite.
