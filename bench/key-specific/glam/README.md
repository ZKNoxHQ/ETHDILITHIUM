# Fewer accounts per verification

Experimental layouts of the key-specific verifiers that touch fewer cold accounts. The public ABI, the row programs and the kernels are those of [DFX65](../README.md) and [DFX44/DFX87](../levels/README.md).

* **G** (Bogota profile, 65,536-byte code under EIP-7954). One implementation holds the host, the forward or engine kernel, the terminal, the inverse and the SHAKE256 helper. The rows are packed: three per contract for 65, four in one contract for 44, two per contract for 87.
* **X** (Osaka, 24,576-byte code). The 44 and 87 engine is linked into the implementation, as DFX65 already does for its forward kernel.

Osaka 65 is unchanged: see [the account floor](#osaka-65).

[tail](../tail/README.md) builds four of the [leads](#leads-not-taken) below: kernels in the host frame, SHAKE256 behind a marker word, three rows of 87 per contract and Osaka rows that span contracts. [slab](../slab/README.md) builds a fifth for 65, rows that share their calldata loads, with a key cut in slabs of 16 quartets.

## Verification

Mean gas over the same 100 keys and signed 32-byte digests as the committed benchmarks. The DFX lines are the committed layouts, measured with the same harness. They match the Geth t8n execution and receipt figures of [levels/README.md](../levels/README.md) and [fast/logs](../fast/logs) to the unit.

| Level | Fork | Layout | Execution | Saved | Receipt | Saved per tx |
|---|---|---|---:|---:|---:|---:|
| 65 | Osaka | DFX | 517,423.47 | | 592,227.87 | |
| 65 | Bogota | DFX | 521,123.47 | | 589,927.87 | |
| 65 | Bogota | G | 505,567.47 | 15,556.00 | 574,371.87 | 15,556.00 |
| 44 | Osaka | DFX | 439,259.78 | | 499,833.18 | |
| 44 | Osaka | X | 437,492.04 | 1,767.74 | 498,065.44 | 1,767.74 |
| 44 | Bogota | DFX | 442,659.78 | | 497,233.18 | |
| 44 | Bogota | G | 427,629.04 | 15,030.74 | 482,202.44 | 15,030.74 |
| 87 | Osaka | DFX | 682,908.96 | | 778,696.12 | |
| 87 | Osaka | X | 681,665.28 | 1,243.68 | 777,452.44 | 1,243.68 |
| 87 | Bogota | DFX | 687,908.96 | | 777,696.12 | |
| 87 | Bogota | G | 671,477.28 | 16,431.68 | 761,264.44 | 16,431.68 |

Cold accounts per verification, besides the account itself:

| Level | DFX | X | G |
|---|---:|---:|---:|
| 65 | 9 | | 3 |
| 44 | 8 | 7 | 2 |
| 87 | 12 | 11 | 5 |

A first account access costs 2,600 on Osaka and 3,000 in the Bogota profile. The G layouts remove 18,000 (65 and 44) and 21,000 (87) of access charges and spend 2,444, 2,969 and 4,568 of it again. A profile of the first transaction of each level places that cost (its totals are within 5 gas of the means):

| Level | Trampoline frames | Kernel dispatch | Row prologues | Host markers and directory |
|---|---:|---:|---:|---:|
| 65 | 1,111 | 644 | 204 | 485 |
| 44 | 1,042 | 1,079 | 140 | 703 |
| 87 | 1,094 | 1,782 | 280 | 1,408 |

Each SHAKE256 call goes through one trampoline frame (298 to 486 gas). The dispatch costs 2 to 172 gas per kernel call: 2 on the 65 inverse, 46 on the 65 forward kernel and on SHAKE256, about 79 on the 44 and 87 engine, 150 to 172 on the terminal. The X layouts save one access (2,600) and pay about 80 gas of dispatch on each of the 10 engine calls of 44 and the 17 of 87.

The G and X runs check the return value of every call: valid, modified digest, FIPS 204 with and without context, modified and short signature, other key, boundary transcripts, `pk` and `setKey` reverts, and direct calls to the implementation. The 65 boundary set adds 70 FIPS vectors whose absorbed length is 93, 160, 644, 800, 2,080, 2,104 or 12,288 bytes, or one more or one less ([boundaries.mjs](boundaries.mjs)). Honest signatures never reach the raw 2,048-byte challenge of a SampleInBall refill, so [rawdiff.mjs](rawdiff.mjs) feeds four raw challenges to the committed 44 and 87 engine and to the engine linked in X and G: the outputs are identical.

## Deployment

Shared contracts are the SHAKE256 helper (inside the implementation for G), the implementation and the kernels its constructor creates. Rows per key is the mean over the same 100 keys, one creation transaction per contract, children first and then the root with its directory. It differs from the committed one-key figures by a few gas because child addresses, and so the zero bytes of the directory, differ between harnesses.

| Level | Fork | Layout | Shared contracts | Rows per key | Contracts per key |
|---|---|---|---:|---:|---:|
| 65 | Osaka | DFX | 13,704,070 | 23,642,277.36 | 6 |
| 65 | Bogota | DFX | 100,328,206 | 170,675,015.36 | 6 |
| 65 | Bogota | G | 99,938,614 | 169,706,764.72 | 2 |
| 44 | Osaka | DFX | 13,120,845 | 14,106,377.28 | 4 |
| 44 | Osaka | X | 13,080,463 | 14,106,377.28 | 4 |
| 44 | Bogota | DFX | 95,461,761 | 101,724,367.28 | 4 |
| 44 | Bogota | G | 94,844,730 | 100,990,006.04 | 1 |
| 87 | Osaka | DFX | 12,772,837 | 37,772,505.76 | 8 |
| 87 | Osaka | X | 12,733,697 | 37,772,505.76 | 8 |
| 87 | Bogota | DFX | 92,765,973 | 272,898,847.76 | 8 |
| 87 | Bogota | G | 92,246,522 | 271,988,942.00 | 4 |

G cannot be deployed on Osaka. X keeps the row contracts of DFX44 and DFX87.

Each level deployed alone costs less with G: fewer accounts are created for the shared code and for each key, and the directory is shorter. DFX and X, however, share one SHAKE256 helper between the three levels, while every G implementation embeds its own. With the three levels on one chain:

| Fork | DFX | New layouts | Three levels | Difference |
|---|---:|---|---:|---:|
| Osaka | 32,422,626 | DFX65, X44, X87 | 32,343,104 | −79,522 |
| Bogota | 235,379,670 | G65, G44, G87 | 287,029,866 | +51,650,196 |

In the Bogota profile the per-key savings repay the 51,650,196 after 54 keys of 65 (968,250.64 each), 71 of 44 (734,361.24) or 57 of 87 (909,905.76). The verification savings alone repay it after 3,321, 3,437 or 3,144 verifications.

G also puts more code in each creation transaction. In the Bogota profile the largest one grows from 73,740,071 gas (the DFX65 implementation, which creates its terminal) to 100,990,820 (the single 44 row contract), and the largest per-key creation from 34,501,717 to that same 100,990,820. Any per-transaction limit on this gas reaches G first.

## Layouts

| Runtime | Bytes | Content (offset) |
|---|---:|---|
| DFXG | 64,574 | host, SHAKE256 helper (849), terminal (18,025), inverse (41,200), forward (49,006) |
| DFX44G | 61,274 | host, helper, terminal, engine |
| DFX87G | 59,590 | host, helper, terminal, engine |
| DFX44X | 23,882 | host, engine |
| DFX87X | 23,941 | host, engine |

Row contracts of G start with a prologue that jumps to row k. Each row is the unchanged program of `pre-key.mjs` or `levels/key.mjs` behind a JUMPDEST.

* 65 ([key.mjs](key.mjs)): 14-byte prologue, k is the first input byte (ignored by the DFX65 row programs), stride 18,270. Root: rows 0 to 2, then the child address and tr (54,920 bytes). Child: rows 3 to 5 (54,824 bytes).
* 44 ([keylevels.mjs](keylevels.mjs)): 16-byte prologue, k is the byte after the 8,192-byte row input. One contract: four rows, then tr (65,328 bytes).
* 87: same prologue after the 16,384-byte input. Root: rows 0 and 1, the three child addresses and tr (44,064 bytes). Three children of two rows (43,904 bytes).

## Kernel mode

A kernel runs only when the implementation is the called account (ADDRESS equals the immutable self address). The first calldata word then selects the route:

| Condition | Route | Layouts |
|---|---|---|
| CALLER equals ADDRESS | SHAKE256 helper | G |
| first four bytes 0xface6501 | forward (65) or engine (44, 87) | all |
| first four bytes 0xface6502 | inverse | 65 |
| first four bytes 0xface6503 | trampoline | G |
| first three bytes zero, terminal input size | terminal | G |
| first three bytes zero, 800 bytes | raw Keccak-f[1600] | G |
| anything else | Solidity dispatcher | all |

DFX65 already routed its embedded kernels with 0xface6501 and 0xface6502. G adds the other routes.

* The trampoline strips the 32-byte marker word and calls the implementation with the rest. In that frame CALLER equals ADDRESS, which only the implementation can produce. SHAKE256 inputs start with data and carry no marker, so they always take this path: the mu transcript (its length word is replaced by the marker, then restored), the w1 preimage (marker in the 32 bytes before it) and the challenge seed (`_refillBallG`, `_prepareChallenge44G`, `_prepareChallenge87G`).
* The terminal input starts with three zero bytes because forward lanes stay below 2^40. A raw permutation state holds one 64-bit lane per word. A transcript of exactly 800 bytes still uses the Solidity sponge, as in DFX.
* Engine calls of 44 and 87 carry 0xface6501 at the marker sites of DFX65: input bytes the engine ignores (the overlap in front of each response, the first word of the hint frame, the 24 zero bytes in front of a row output) or a dispatch word. The response markers overwrite the end of c_tilde, which the host copies back from calldata. The challenge entry takes a 32-byte dispatch word, as `fast/build.py` already does for 65: `engine_with_word` in [levels.py](levels.py) changes the size test from 128 to 160, the raw copy offset from 0 to 32 and the four draw loads, then remaps the PUSH2 jump targets.

The four selectors of these implementations are 0x024ad318, 0x067874cf, 0x218ebfa3 and 0xac7e2e2d. None equals a marker or starts with a zero byte, so every ABI call reaches Solidity. The `direct` test calls both `verify` overloads on the implementation and `direct-sized` truncates or zero-pads them to 20 lengths that include every kernel input size. Both must revert.

The first G build routed kernel calls on calldata size alone. A direct call of `verify` on the implementation, padded to a SHAKE256 input size, returned SHAKE256 of the caller's bytes instead of reverting. A caller that compares only the first four returned bytes with the magic value accepts after about 2^32 trials; Solidity's ABI decoding of bytes4 or bool also checks the rest of the word. The `direct` test caught it. The marker routes above replace size routing and cost about 1,100 gas more per verification for 65, mostly in the trampoline frames.

A residual path remains for a call whose first three bytes are zero and whose length is exactly the terminal input or 800 bytes. Only a caller that sends such a selector to the implementation address and trusts the returned bytes is exposed. No function of the verifier interface has such a selector.

## Osaka 65

DFX65 touches nine accounts: the implementation (24,417 bytes: host, forward and inverse), the helper (17,175), the terminal (23,174) and six row contracts (18,269 bytes each, plus a 224-byte directory in the root). The shared code needs three 24,576-byte accounts and the 109,838 bytes of rows and directory need five, so eight is the floor. Reaching it needs rows that span two contracts, which adds a call for each split row and saves at most 2,600 minus that call. No two of the current contracts fit in one account, and a looped terminal small enough to share an account costs about 13,000 more gas.

## Leads not taken

* Kernels inlined in the host frame. Beyond its work, each kernel call costs roughly 400 gas: a warm call, the dispatch, fresh memory expansion and the input copy. That is 13 forward and inverse calls for 65 and 10 and 17 engine calls for 44 and 87, on both forks. The kernels would have to read memory instead of calldata, in a region that the host leaves free.
* A SHAKE256 helper that reads past a marker word would remove the three trampoline frames (about 1,100 gas per verification in G). Every calldata access of the generated helper moves by 32 bytes, and the raw permutation calls of the Solidity sponge would carry the word too.
* 87 with rows packed 3, 3 and 2 would drop one account (3,000 gas). With the directory in the two-row root, each three-row contract is still 312 bytes over the limit. All rows share their opcode sequence and 6,899 bytes of immediates, but only a 30-byte prefix and a 104-byte suffix are contiguous; sharing those recovers about 245 bytes, so the row generator would have to save about 70 more per contract.
* Interleaved rows that share calldata loads saved no gas once the stack shuffling was paid. For 65 the [slab](../slab/README.md) key gets that saving by pushing the inputs once per quartet and never popping them.
* G with the SHAKE256 helper left outside the implementation, still shared between the levels. The three levels would no longer cost more to deploy than DFX. Each verification pays one more cold access (2,900 over the warm self call) and saves the trampoline frames and the SHAKE256 dispatch (1,180 to 1,249 in the profiles): about 1,700 gas less saved than G, estimated, not built.

## Trust and limits

Gas figures come from [ksbench](ksbench), a revm 43 harness. With the OSAKA and AMSTERDAM rule sets it reproduces the committed Geth b3564aed figures of the DFX layouts. The G and X figures have not been replayed with Geth.

At build time the forward, inverse and terminal kernels and the helper are compared with `fast/` (byte equality, or K_JOIN_HASH for the terminal). Only the PUSH2 jump targets of the forward kernel, the engine and the helper move: by the rule of `fast/build.py` for the first two and by the emitter's own fixups for the helper. The 44 and 87 challenge entry is rewritten as described above. The linked runtimes have no audit and no Lean proof.

Rows keep the trust model of `levels/`: nothing on chain authenticates the directory or the row code against the public key. Bind the code hashes of every row contract to the intended key and protect writes to slot zero. As in DFX65, the 65 host checks return sizes but not the code length of the root.

## Reproduction

From `bench/key-specific`, after the DFX65 and levels replays, with the `.venv` of the [replay](../README.md#replay):

```bash
python3 glam/build.py
python3 glam/levels.py
sha256sum -c glam/checksums
cargo build --release --manifest-path glam/ksbench/Cargo.toml
bash glam/run.sh
```

`run.sh` writes one log per configuration in `glam/logs`. [results.py](results.py) prints the tables above, `logs/summary.csv` and the key-specific tables of the root README, which it computes from the committed generic receipts.
