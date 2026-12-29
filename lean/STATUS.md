# Status of the formal verification (unified project, Lean 4.36.0; L10, updated by L3c, 2026-12-25)

**References.**
- **FIPS 204:** nist-lean 2.0.0's transcription `MLDSA.FIPS204.Verify` / `Verdict` (`MLDSA/Fips204.lean`), with unbounded SHAKE.
- **Anthropic:** Anthropic's `Standards.Fips204.ML_DSA.Verify` (notes 000014, `vendor/standards`), through `L7.AVerify`.
- **Noble:** the model of noble-post-quantum, `verifyNoble` (`MLDSA/Verify.lean`). It equals FIPS 204 at the budgets where FIPS 204 ends (`fips_eq_noble`, `noble_of_verify`).
- **L7 link:** `L7.verdict_iff` proves FIPS 204 ⇔ Anthropic for every level and |ctx| ≤ 255. For |ctx| > 255, nist-lean returns ⊥ and Anthropic returns `false` (`L7.ctx_long`).

**Gates.** Every theorem gated in `*Axioms.lean` uses at most `propext`, `Classical.choice` and `Quot.sound`. None uses sorry or native_decide, and MLDSAVerity uses no bv_decide. Statements that are vacuous are listed in `VACUOUS.md` and marked `@[deprecated]`; the unsatisfiability of each hypothesis set is proved in Lean (L9 for `deployed4` and `VerifierCall`, L13 for `code`, `code2`, `code3` and `deployed5`).

## Current state (2026-12-29, lots up to L23e, X4, W4 and H4)

Later lots close items that earlier sections list as open. This table is the current state; the sections below keep the detail lot by lot.

| Contract | State | Final theorems |
|---|---|---|
| DFQ44X2, DFQ65X2, DFQ65G2/G3, DFQ87X2 | closed, both entries | L14a, L10, L3c, L14c; world forms in L15 |
| DFS44G3, DFS44G3C | closed, both entries | L16l, L16m, L16n |
| DFQ87G3, DFQ87G2 | closed, both entries | `L18f/Closed.lean`, `L19d/F/Closed.lean` |
| DFQ44G3, DFQ44G2 | closed, both entries | `L21a/Closed3.lean`, `L21a/Closed2.lean` |
| DFQ44X2H, DFQ65X2H, DFQ87X2H, DFS44G3H, DFQ65G3H, DFQ87G3H | `verify(bytes,bytes32,bytes)` closed; constructors, key registration and the context entry are open | H4 (`H4/World*`, `honest_exists`, `H4/Wit*`) |
| Generic verifiers 44/65/87 | closed: constructor, both entries, under `KeyBound` | L19c (`verifierModel*_of_deploy`), L17e/L12j/L17g, `L21b.verifierCtx44`, `L20c.verifierCtx65`, `L20e.verifierCtx87` |
| Wire front end | `verify`, `setKey`, `expandKey` for all transports; its constructor is open (`WireCode` is a hypothesis) | L21e, L19a, L6d, L6f |
| `ZKNOX_mldsa_wire4x` and its two four-way helpers | `verify` and `expandKey` for all valid transports; its constructor is open (`W4Code` is a hypothesis) | X4, W4 (`W4/Final`, `Deploy`, `Closed`) |
| `ZKNOX_ethdilithium` | closed for the context entry, constructor and `setKey`; the accept path of `verify(bytes,bytes32,bytes)` is open | `L23e.ethVerify_correct`, `L23e.ethVerify_world`, L20f, L19f |
| HegotaDevnet bytecode | DFQ65G3 through its proxy, both entries; ZKNOX_dilithium65 and the wire front end with the helper V20 | `L23b.dfq65g3_proxy_correct(_ctx)`, `L23a/Final.lean` |
| `ZKNOX_dilithium_sstore2` | deployment, `setKey` and rejects; accept path open | L22f |
| DFX, X, G, tail row layouts | no proof of a whole contract | |

The context entry of the generic verifiers takes the world model `VerifierModel{44,65,87}S`, which L19c derives from the deployment. The composition of the two is not stated as one theorem.

## DFQ65X2 (ML-DSA-65, keyspecific2): **complete, modulo the modeling hypotheses below**

`L10.dfq65x2_correct` (`verify(bytes,bytes32,bytes)`) and `L10.dfq65x2_correct_ctx` (`verify(bytes,bytes,bytes,bytes)`), in `Headline.lean`:

> deployed DFQ65X2 returns the success word ⇔ `FIPS204.Verdict .l65 pk msg sig ctx true` ⇔ `L7.AVerify .l65 pk msg sig ctx = some true`

The ctx form holds for every |ctx| and every |sig|.

**Bytes covered.**
- the constructor, by L3's symbolic run of DFQ65X2.bin;
- the runtime that the constructor returns (L3, L3b), with its jump destinations, inverse kernel and forward kernel;
- the terminal kernel that it creates;
- the four slab key contracts (Q, L5);
- the SHAKE helper f1600_65.hex on every input length below 2^256 − 136 (L2, L2b, L2c, L2d).

The proof composes L1b, L1c and L7, rerun for the helper function of the code (`Headline/IffH.lean`).

**Hypotheses that remain.** Each is irreducible in this development: it is world or EVM semantics, the input, or a fact outside the contract's bytes.

| Hypothesis | Why it stays |
|---|---|
| `hkey`, `hpk` | The registered `key` is ExpandA of the 1952-byte `pk`. This is the key registration's semantic link to `pk`. |
| `D : CtorCtx` | The constructor's frame: init code ++ helper, value 0, and bounds of EXTCODEHASH and KECCAK256. Three facts are kept as hypotheses: KECCAK256 is abstract (`kecImg`), CREATE semantics (`create`), and the helper's hash is among the 15 accepted (`allowed`). Without `allowed` the constructor reverts, but the 15 revert branches are not run symbolically. |
| `hret : Returns` | The deployment transaction happened. |
| `hW : Installed`, `hE : RunsCode` | The code persists after CREATE, and the call runs the installed code with the EVM's JUMPDEST analysis. There is no world-level EVM model. |
| `CM : CallModelD` | A call runs the callee's code. It has three clauses: `exec` for non-helper accounts, an Evm3 frame for self-calls, and an Evm4 frame for helper calls below 2^256 − 136 bytes. It is weaker than L3b's `CallModel ∧ CallModel4`. |
| `hX : ExtCodeOf` | EXTCODECOPY reads the code. |
| `hhash` | The helper's EXTCODEHASH is unchanged since deployment. |
| `hcdz` | CALLDATALOAD past the calldata size reads 0. |
| `hH : W helper = helperImg` | The helper is L2's image. The constructor accepts 15 builds, and only this one (hash 15/15, 0x884bab6d…fe51) is proved. Alternatively, `CRh` + `hk` (`helper_of_hash`) give it: no keccak collision with that image. |
| `hhuge` | The helper's answers on ≥ 2^256 − 136 bytes. Such calldata is unreachable on the EVM. The model has unbounded calldata, and there the helper's code returns cdsize bytes on 2^256 + 800. |
| `K : KeyReg` | Storage slot 0, the four key contracts' code and the directory. These are written by other transactions. |
| `A`, `hml`, `hm`, `hs`, `hc'` | The calldata: the ABI layout of the arguments. |

**Non-vacuity.** `L10.dfq65x2_correct_nonvacuous` and `_ctx_nonvacuous` (`Headline/Witness.lean`) construct a single environment that satisfies all of these hypotheses together for any `pk`, `key` with `hkey`. The environment consists of a constructor context, the constructor's actual run (`deploy_exists`), an installed world (the key contracts are `Slab.slabCode key`), a frame and an ABI calldata. **L11 closes `hkey`:** `L11.expand_pkLit : expandNoble .l65 (fips 5 c) pkLit = some keyLit` is evaluated in the kernel for the pk of ACVP ML-DSA-65 sigVer tcId 33 and an explicit `keyLit` (30 entries, 6 t rows, tr), and `L11.dfq65x2_correct(_ctx)_nonvacuous_closed` (`L11/Witness.lean`) have no hypothesis left; `L11.dfq65x2_correct(_ctx)_fires` apply the headline theorem to that witness.

## DFQ65G2 / DFQ65G3 (ML-DSA-65, 2 slab contracts): **complete, modulo the modeling hypotheses below** (L3c)

`L3c.dfq65g2_correct_deployed` (`verify(bytes,bytes32,bytes)`) and `L3c.dfq65g2_correct_deployed_ctx`
(`verify(bytes,bytes,bytes,bytes)`), and the same for G3, in `L3c/Headline.lean`:

> deployed DFQ65G2 (G3) returns the success word ⇔ `FIPS204.Verdict .l65 pk msg sig ctx true` ⇔ `L7.AVerify .l65 pk msg sig ctx = some true`

The ctx form holds for every |ctx| and every |sig|.

**Bytes covered** (all read from `tests/deploy/DFQ65G{2,3}.bin` = `artifacts/DFQ65G{2,3}.bin`, `tools/l3c_gen.py`).
- the constructor (45 bytes, solc's constructor with one immutable `address(this)`): run step by step, both
  branches (`deployG2_returns`: CALLVALUE was 0, nothing created, output = the runtime with both immutables set to
  ADDRESS; `deployG2_exists`). No CREATE, no helper argument, no EXTCODEHASH, no KECCAK256;
- the runtime that it returns (63588 / 64127 bytes): host regions, glue, the inlined inverse kernel, the forward
  kernel at 40162 (G3: the deep kernel), dispatch and routes, the terminal at 18308, the inlined SHAKE helper
  [870, 18307); every jump destination from one JUMPDEST analysis of the whole runtime (`chain_all`);
- the SHAKE helper inlined at 870/1130 (L4e), the terminal (L4d), the hosts (L4b/L4c), the slab contracts (Q).

**Hypotheses that remain.**

| Hypothesis | Why it stays |
|---|---|
| `hkey`, `hpk` | The registered `key` is ExpandA of the 1952-byte `pk` (same obstacle as DFQ65X2). |
| `D : CtorCtxG` | The creation frame runs the artifact's init code at an address < 2^160. Nothing else (no oracle for KECCAK256, CREATE or EXTCODEHASH: the constructor uses none). |
| `hret : Returns` | The deployment transaction happened. |
| `hW : Installed`, `hE : RunsCode` | The code persists after the creation, and the call runs it with the EVM's JUMPDEST analysis. |
| `CM : CallModelG` | A call runs the callee's code: `exec` for any account (the slab contracts), and for calls of the contract to itself one frame of its code whose Evm3 returns, and Evm4 returns below 2^256 − 136 bytes, are the call's result. |
| `hX : ExtCodeOf` | EXTCODECOPY reads the code. |
| `hcdz` | CALLDATALOAD past the calldata size reads 0. |
| `hhuge` | The contract's answers to itself on marked inputs of ≥ 2^256 − 168 bytes (unreachable calldata). |
| `K : KeyRegG` | Storage slot 0, the code of the two slab contracts and the directory (address of contract 1, then tr). |
| `A`, `hml`, `hm`, `hs`, `hc'` | The calldata: the ABI layout of the arguments. |

Compared with DFQ65X2 there is no `hH`/`hhash` (the helper is inlined: impl = helper = the address of deployment)
and no terminal account.

**Non-vacuity.** `L3c.W.dfq65g{2,3}_correct_deployed(_ctx)_nonvacuous` (`L3c/WitnessG.lean`) build one
deployment, world, frame and calldata satisfying all these hypotheses together for any `pk`, `key` with `hkey`
(closed by L11: `L11.dfq65g{2,3}_correct_deployed(_ctx)_nonvacuous_closed` and `_fires`, with `pkLit`/`keyLit`): the
creation frame at address 1 whose constructor provably returns, the installed runtime, the two slab contracts, the
self-calls answered by the unique Evm4 return of a frame of the runtime (and `shakeM` on huge marked inputs; Evm3
runs on marked inputs never return, `noRet3_marked`), every other call by `exec` (which fails on the runtime).

**History.** L4/L4b/L4c: the hosts against FIPS 204/Anthropic; L4d: the terminal route; L4e: the SHAKE helper as
code and `dfq65g{2,3}_correct` with `HostEnvGS`, `hraw` and `hcdz` as hypotheses; L3c: those derived from the
deployment and the account model, and the joint witness.

## DFQ44X2 (ML-DSA-44, keyspecific2): **complete, modulo the modeling hypotheses below** (L5j, L5h, L14a)

`L5j.dfq44x2_correct` (`L5j/Headline.lean`): deployed DFQ44X2 returns the success word ⇔ `FIPS204.Verdict .l44 pk msg sig [] true` ⇔ `L7.AVerify .l44 pk msg sig [] = some true`.
- **Deployment.** L5j runs the constructor of DFQ44X2.bin symbolically (6338-byte constructor; 14 accepted helper hashes; CREATE of the 19037-byte terminal kernel; RETURN of the 24155-byte runtime with 9 immutables). `deploy_returns` and the runtime read from the init code give `HostEnv44 … shakeH …` (`deployed_env44`) from the account model of L3b/L10 plus `ExtSizeOf` (EXTCODESIZE) and `KeyReg44` (3 key contracts, 128-byte directory).
- **Hypotheses.** As DFQ65X2 (`hkey`, `hpk` with 1312 bytes, `D`, `hret`, `hW`, `hE`, `CM`, `hX`, `hhash`, `hH`, `hhuge`, `K`, `A`, `hml`, `hm`, `hs`), plus `hXS : ExtSizeOf` and **`hc`**: SampleInBall of the signature ends within one SHAKE256 block (L5f's one-block verify theorem). `dfq44x2_correct_of` is generic in the verify theorem (`VerifyIff44 pk key P`); once the refill path is proved, instantiate with `P := fun _ => True`.
- **Non-vacuity.** `L5j.dfq44x2_correct_nonvacuous_closed`: every hypothesis, `hkey`/`hpk`/`hc` included, holds together (ACVP ML-DSA-44 sigVer tcId 3 key expanded in the kernel, `L5j/Key*`; zero signature). `dfq44x2_correct_fires` applies the theorem to it.
- **L14a: no one-block condition, both entries, from the selector.** `L14a.dfq44x2_correct_full` (`L14a/Headline.lean`): same conclusion as `dfq44x2_correct` **without `hc`** (L5h's refill path `dfq44x2_verify_iff_fullH`), with `hcdz` (calldata reads 0 past its size) in place of `hc`; `PermEnv` is derived from the helper's code (`permEnv_of_codeB`) in `deployed_full44`. `L14a.dfq44x2_correct_ctx`: `verify(bytes,bytes,bytes,bytes)` returns the word 1 ⇔ `Verdict .l44 pk msg sig ctx true` ⇔ `AVerify … ctx = some true`, for |sig| = 2420 and |ctx| ≤ 255. `dfq44x2_returns_verdict{,_ctx}`: the contract returns the word of every verdict (rejections included).
- **L14a: soundness from the selector.** `L14a/Reject.lean` ports the ABI rejection paths (`verify3_dec44`, `verify4_dec44`, wrong signature length, non-empty key argument, context > 255) on L5f's generated pieces; `L14a.dfq44x2_correct_sel` / `dfq44x2_correct_ctx_sel` (`L14a/Sound.lean`): with only the selector and 4 ≤ CALLDATASIZE < 2^64, the deployed contract returns the success word ⇔ ∃ offsets, `Abi3 E po so 2420` (resp. `Abi4 … 2420 cl`, cl ≤ 255) ∧ FIPS 204 (resp. L7) accepts the bytes read in the calldata.
- **L14a non-vacuity.** `dfq44x2_correct_full_nonvacuous_closed`, `dfq44x2_correct_ctx_nonvacuous_closed`, `dfq44x2_correct_sel_nonvacuous_closed`, `dfq44x2_correct_ctx_sel_nonvacuous_closed` (all hypotheses jointly, ACVP key, zero signature; ctx calldata `cdB44`), and `…_fires`.

## DFQ87X2 (ML-DSA-87, keyspecific2): **complete, modulo the modeling hypotheses below** (L5k, L5i, L14b, L14c)

`L14b.dfq87x2_correct` (`L14b/Headline87.lean`): the deployed DFQ87X2 returns the success word ⇔ `FIPS204.Verdict .l87 pk msg sig [] true` ⇔ `L7.AVerify .l87 pk msg sig [] = some true`.
- **Hint decoder.** L5k's hypothesis `Hint87Spec` is discharged from L5i (`MLDSA.KS.L14b.hint87Spec`; L5i's 305 jump targets = L5k's `hint87JD`, by `decide`). `MLDSA.KS.L14b.dfq87x2_verify_iff_u` etc. are L5k's theorems without `HS`.
- **Deployment.** L14b runs the constructor of DFQ87X2.bin symbolically (6145-byte constructor, 14 accepted helper hashes, CREATE of the 17470-byte terminal kernel, RETURN of the 24464-byte runtime with 9 immutables). `deploy_returns` and the runtime read from the init code give `HostEnv87 … shakeH …` (`deployed_env87`) from the account model plus L5j's `ExtSizeOf` and `KeyReg87` (6 key contracts, 224-byte directory).
- **Hypotheses.** As DFQ44X2 (`hpk` with 2592 bytes, `K : KeyReg87`), with **`hc`**: SampleInBall ends within one SHAKE256 block. `dfq87x2_correct_of` is generic in `VerifyIff87 pk key P`.
- **Non-vacuity.** `L14b.dfq87x2_correct_nonvacuous_closed` (ACVP ML-DSA-87 sigVer tgId 5 tcId 63, ExpandA in the kernel, `L14b/Key87*`; zero signature) and `dfq87x2_correct_fires`.
- **L14c: no one-block condition, both entries, from the selector.** `L14c.dfq87x2_correct_full` (`L14c/Headline87.lean`): same conclusion as `dfq87x2_correct` **without `hc`**, with `hcdz`, on the refill path (`L14c/Rf87…Full87.lean`, `MLDSA.KS.H87.dfq87x2_verify_iff_fullH`); the extra code regions (`HostCode87X`, generated by `tools/l5k_host_gen.py` into `L14c/H87X*.lean`) are read from the deployed runtime (`hostCode87X_of_rt`), `PermEnv` from the helper's code (`deployed_full87`). `L14c.dfq87x2_correct_ctx`: `verify(bytes,bytes,bytes,bytes)` returns the word 1 ⇔ `Verdict .l87 pk msg sig ctx true` ⇔ `AVerify … ctx = some true`, for |sig| = 4627 and |ctx| ≤ 255 (`L14c/CtxEntry87…CtxFull87.lean`, 800-byte transcripts through the host's sponge). `dfq87x2_returns_verdict{,_ctx}`: every verdict, rejections included.
- **L14c: soundness from the selector.** `L14c/Reject87.lean` (ABI rejection paths on the generated `H87XRev` pieces), `L14c.dfq87x2_correct_sel` / `dfq87x2_correct_ctx_sel` (`L14c/Sound87.lean`).
- **L14c non-vacuity.** `dfq87x2_correct_{full,ctx,sel,ctx_sel}_nonvacuous_closed` and `…_fires` (`L14c/Witness87F.lean`, `L14c/Witness87S.lean`; ACVP ML-DSA-87 key, zero signature; ctx calldata `cdB87`).

## DFS44G3 / DFS44G3C (ML-DSA-44, S ring, keyspecific aa1686a): **complete, `verify(bytes,bytes32,bytes)` and the context entry `verify(bytes,bytes,bytes,bytes)`, modulo the deployment/world hypotheses only** (L16l, L16m; L16d host, L16a–L16k)

`L16d.dfs44g3_correct` / `L16d.dfs44g3c_correct` (`L16d/Headline.lean`): the deployed DFS44G3 (key contract 53,110 bytes) / DFS44G3C (47,723 bytes) returns the success word ⇔ `FIPS204.Verdict .l44 pk msg sig [] true` ⇔ `L7.AVerify .l44 pk msg sig [] = some true`, under `HostEnvR` and the one-block conditions `hc` (FIPS) and `hno` (host).
- **Proved on the bytes.** Constructor run and deployment (`deployS/C_returns`, runtime with three immutables = address of deployment), JUMPDEST analysis (EIP-8024 runtime), `HCode` from the deployed runtime (`deployed_hcodeS/C`); the verify3 path: entry/ABI, length rejection, hint call and rejection, root key contract EXTCODESIZE check (revert otherwise), tr copy and µ helper call, challenge stage (helper on c̃, both SampleInBall filters as Evm4 runs with ML-DSA-44 bounds, record and sign words), jump to the tail at 19049 with `AtTail` (`host_run`); `dfs44g3_verify` (every verdict of `coreNoble .l44` is returned), `_noble`, `_nist`, `_iff`, `_iff_L7`.
- **Hypotheses (`HostEnvR`).** `HintCall` (the hint parser at 18313: byte-identical to L5e's DFQ44X2 hint path modulo 25 label operands +5782, proof not ported), `HelperCall` with `hH` (the embedded helper = L4e's DFQ65G3 helper relocated +5, proof not ported), root size = ksz and code bytes, and **`TailSpec`**: the run from 19049 (challenge replay, decoder/forward L16b, key contract/inverse L16c, final SHAKE and compare) returns the verdict. No closed witness (TailSpec is the open obligation); refill path, ctx entry, selector forms and L15 world forms not done.
- **L16e (tail part).** The last stage of the inverse kernel s_inv (sring/inv.py `last`) is proved: `L16e.inv_w1` / `last_bytes` (bytes 0..191 after s_inv = `packN 6` of ((f_k xor h_k) + 1) mod 88 / 2, f_k the extracted half-step index, h_k bit k of the hint word; bit wirings with a sound carry analysis, kernel-checked), `L16e.hint44` (Noble's UseHint at level 44 = ((halfStep r xor h) + 1) mod 88 / 2), and `L16e.row_w1` / `row_w1_emit` (with L16a `s_row`: the 192 bytes = `emitLE 192 (packN 6 (map (hintNoble .l44 (NTT⁻¹ of the row) h)))`, the shape of `nobleRow .l44`). `TailSpec` itself is still open (tail glue, key-contract call, compact key contract, link of the row to `nobleRow`'s `transformN`/`dotNoble`).
- **L16f (tail part).** `L16f.row_nobleRow` (`L16f/Row.lean`): the 192 bytes of s_inv for row i are `nobleRow .l44 key (responseN .l44 x) (transformN false c) hr i` (Â = `keyHat key`: key.a and −t̂; −f_s = Noble's response polynomial, −f_4 = c), with witness `row_nobleRow_fires`. The compact key contract of DFS44G3C (JUMP subroutine zd) is proved: `L16f.slabC_exec` / `slabC_exec_jd` (any key constants; JUMPDEST analysis from the bytes) return L16a's `slabOut`, like L16c's `slab_exec`; ACVP instance `acvpC_code` / `acvpC_exec` (key-s.mjs compact output, `tools/l16f_gen.py --check`). Still open for `TailSpec`: the tail glue [19049, 23302) (lot L16g).
- **L16h (TailSpec proved).** `L16h.tailSpec_of` (`L16h/Main.lean`): `TailSpec` holds for any frame with the tail's code (L16g `TCode`, L16b `Code44`, s_inv at 39897) and `TailEnv` (`HelperCall`, `KeyCall` at the root address, tr at kof): guard ⇔ `goodN .l44` (`guard_good`), slot copies = SampleInBall of the helper's output on c̃ (`chal_words`), the five forward columns = `fwdE (xword (fW x c j))`, the key contract's words (`KeyCall`) give s_inv's rows = `nobleRow .l44` (`row_nobleRow`), finIn = marker ‖ µ ‖ w1, compare = `cmp32`. `KeyCall` is discharged from the deployed key contracts (`keyCall_inline` / `keyCall_compact` for any key whose constants fit PUSH28, `keyCall_acvp` / `keyCall_acvpC` unconditionally, in a `CallModel` frame). Headlines `L16h.dfs44g3_correct_T` / `dfs44g3c_correct_T` (`L16h/Headline.lean`): as L16d's, under `HostEnvT` (= `HostEnvR` without `tail`, with `TailEnv`), code facts from the deployed runtime (L16g `tail_code`); `hH`, `hc`, `hno` stay. Witness: `tailEnv_nonvacuous` / `tailEnv_fires`, `keyCall_nonvacuous` (`L16h/Witness.lean`). Remaining hypotheses: `HintCall`, `HelperCall`/`hH` (lot L16i), `hc`, `hno`.
- **L16j (refill branch proved).** L16i's `RefillSpec` is not provable as stated: the contract runs `_refillBallM` before the tail's z check, so with a bad z and a SHAKE stream that never supplies 39 draws the code diverges while `coreNoble` returns `some false` (z checked first); excluding this needs a fact on Keccak. The corrected `L16j.RefillSpecT` (`L16j/Spec.lean`) asks for a verdict only when the n-block tape supplies a challenge, and for divergence only when no n does; the headlines need only that (`verify_nT`, `dfs44g3_verify_iffT`). `L16j.refillSpecT_of` proves `RefillSpecT` on the bytes from `HCode`, `HelperCallM`, `PermEnv` (raw Keccak-f of the helper), the tail's code and `TailEnvM` (`KeyCall`, tr): stage 48910 → 49016 (`stage_refill`, `L16j/StageR.lean`), `_refillBallM` 49016 → 19049 (`rf_runJ`, `rf_run_divJ`; ported from L5h Rf44/Loop44 on generated pieces `L16j/HPathsR.lean`), the tail in the 2048-byte raw mode (copy loop 23225, `raw_run` / `raw_rep`, `tail_runR`, `tail_refill`). Headlines `L16j.dfs44g3_correct_fullR` / `dfs44g3c_correct_fullR` (`L16j/Headline.lean`): L16i's `dfs44g3(c)_correct_full` with no `RefillSpec`, `PermEnv` from the code (`permEnvS/C`, `CallModelR`), plus `TailEnvM`. Witnesses: `refillSpecT_sat`, `tailEnvM_fires`. Remaining hypotheses: `HintCall`, `TailSpec` (first-block tail, in `HostEnvRM`), `CallModelM/R`, `TailEnvM`.

- **L16k (final headlines).** `L16k.dfs44g3_correct_final` / `dfs44g3c_correct_final` (`L16k/Final.lean`): the deployed contract returns the success word ⇔ `FIPS204.Verdict .l44 pk msg sig [] true` ⇔ `L7.AVerify … = some true`, for every signature, under: deployment (`CtorCtxG`, `Returns`, `Installed`, `RunsCode`), `CallModelM` (marked self-calls, Evm4) and `CallModelH` (116-byte self-calls, Evm3), both restrictions of L3c's `CallModelG` (`_final_G`), `KeyEnv` (root key contract: size, bytes, `KeyCall`, tr; from the world by `keyEnv_of` + L16h `keyCall_*`), `hkey`/`hpk`, the calldata, and **`RefillSpec`** (refill branch of the challenge stage; explicit argument, lot L16j). `HintCall` is proved from the code (`L16k/HintRt.lean`: dispatch 0 → 1120 → 18312 and L5e's hint decoder relocated by +5782, `tools/l16k_hint_reloc.py`); `TailSpec` for the helper of the code by `tailSpec_ofM` (L16h's proof with the helper on marked inputs only). `_final1`: `hc` instead of `RefillSpec`, no hypothesis on the code. Selector forms `dfs44g3(c)_correct_sel` (`L16k/Reject.lean`, `abi3_of_ok`: every ABI check reverts, wrong length returns the failure word, non-empty key reverts). Closed witness with the ACVP 44 key: `L16k.W.dfs44g3(c)_final1_nonvacuous_closed`, `_fires` (`L16k/Witness.lean`). Not done here: the ctx entry (done in L16m), L15 world forms.
- **L16l (closed headlines).** `L16l.dfs44g3_correct_closed` / `dfs44g3c_correct_closed` (`L16l/Closed.lean`): success word ⇔ `FIPS204.Verdict .l44 pk msg sig [] true` ⇔ `L7.AVerify … = some true`, every signature, with no hypothesis on the code: L16k's `hostEnvRM_S/C` (hint parser, first-block `TailSpec` by `tailSpec_ofM`, `KeyEnv`) composed with L16j's `dfs44g3(c)_correct_fullR` (`RefillSpecT` by `refillSpecT_of`, `tail_refill`; `TailEnvM` from `KeyEnv`). Hypotheses: deployment (`CtorCtxG`, `Returns`, `Installed`, `RunsCode`), `CallModelM/H/R` (restrictions of L3c `CallModelG`, `_closed_G`), `KeyEnv`, `hkey`/`hpk`, calldata (`Abi3`, `hml`, `hm`, `hs`, `hcdz`). The non-returning case: `dfs44g3(c)_closed_sides` (FIPS accepts ⇒ the frame ends and its only halted result is the success word; FIPS rejects ⇒ no run ends with the success word; FIPS rejects and some n-block tape supplies the challenge ⇒ the failure word is returned), `fips_accept_tape` (an accepting signature always has a tape supplying the challenge, so the divergence of `_refillBallM` only meets rejected signatures). Closed ACVP witness: `L16l.W.dfs44g3(c)_closed_nonvacuous`, `_closed_fires` (`L16l/Witness.lean`, L16k's world + `callModelR_K`). Not done here: the ctx entry (done in L16m), L15 world forms.
- **L16m (context entry, closed).** `L16m.dfs44g3_correct_ctx_closed` / `dfs44g3c_correct_ctx_closed` (`L16m/Closed.lean`): `verify(bytes,bytes,bytes,bytes)` (selector 0x067874cf) returns the word 1 ⇔ `FIPS204.Verdict .l44 pk msg sig ctx true` ⇔ `L7.AVerify .l44 pk msg sig ctx = some true`, for a 2,420-byte signature, |ctx| ≤ 255 and every message length, with the same hypotheses as L16l's headlines (deployment, `CallModelM/H/R`, `KeyEnv`, `hkey`/`hpk`) and the calldata `Abi4`, `hsl`, `hcl`, `hm`, `hs`, `hc'`, `hcdz`; `_ctx_closed_sides` (accept ⇒ ends with 1 only; reject ⇒ never 1; reject with a supplying tape ⇒ returns 0), `_ctx_closed_G` (`CallModelG`). Generic route (no existing statement changed): pieces with a generic stack bottom (`tools/l16m_gen.py` → `L16m/HPaths4.lean`, `HPathsR4.lean`), the tail (`tail_gen`, from L16k `tailSpec_ofM`), the refill tail (`tail_refillG`), the refill (`rf_runG`, `rf_run_divG`, from L16j) and the whole challenge stage (`stage_gen`) over any host memory with the property `HMem` (µ of the base model with context, reply words); the entry (`entry_run4`/`entry_setup4`, `e4`), hint decoder, µ for |transcript| ≠ 800 (`mu_run4`, `hmem4`, transcript = tr ‖ 0 ‖ |ctx| ‖ ctx ‖ msg) and = 800 through the host's own sponge (`L16m/Sponge.lean`, `mu_run800G`, `hmem800`, `Link800`, `link800_hS`); `verify4_n` / `verify4_div` / `verify4_iff`. Rejections: `dfs44g3(c)_ctx_rejects` (sig length ≠ 2420 or |ctx| > 255 ⇒ revert, never 1). Verify3 recovered: `L16m.tailSpec_gen`, `refillSpecT_gen` (`L16m/V3.lean`, via `hmem3`). Witness: `L16m.W.dfs44g3(c)_ctx_closed_nonvacuous`, `_ctx_closed_fires`, `env4_nonvacuous` (`L16m/Witness.lean`, L16k/L16l world with L14a's ctx calldata `cdB44`). Gate `L16mAxioms.lean` (123 theorems).

- **L16k (final headlines).** `L16k.dfs44g3_correct_final` / `dfs44g3c_correct_final` (`L16k/Final.lean`): the deployed contract returns the success word ⇔ `FIPS204.Verdict .l44 pk msg sig [] true` ⇔ `L7.AVerify … = some true`, for every signature, under: deployment (`CtorCtxG`, `Returns`, `Installed`, `RunsCode`), `CallModelM` (marked self-calls, Evm4) and `CallModelH` (116-byte self-calls, Evm3), both restrictions of L3c's `CallModelG` (`_final_G`), `KeyEnv` (root key contract: size, bytes, `KeyCall`, tr; from the world by `keyEnv_of` + L16h `keyCall_*`), `hkey`/`hpk`, the calldata, and **`RefillSpec`** (refill branch of the challenge stage; explicit argument, lot L16j). `HintCall` is proved from the code (`L16k/HintRt.lean`: dispatch 0 → 1120 → 18312 and L5e's hint decoder relocated by +5782, `tools/l16k_hint_reloc.py`); `TailSpec` for the helper of the code by `tailSpec_ofM` (L16h's proof with the helper on marked inputs only). `_final1`: `hc` instead of `RefillSpec`, no hypothesis on the code. Selector forms `dfs44g3(c)_correct_sel` (`L16k/Reject.lean`, `abi3_of_ok`: every ABI check reverts, wrong length returns the failure word, non-empty key reverts). Closed witness with the ACVP 44 key: `L16k.W.dfs44g3(c)_final1_nonvacuous_closed`, `_fires` (`L16k/Witness.lean`). Not done: the ctx entry `verify(bytes,bytes,bytes,bytes)`, L15 world forms (done by L16n).
- **L16l (closed headlines).** `L16l.dfs44g3_correct_closed` / `dfs44g3c_correct_closed` (`L16l/Closed.lean`): success word ⇔ `FIPS204.Verdict .l44 pk msg sig [] true` ⇔ `L7.AVerify … = some true`, every signature, with no hypothesis on the code: L16k's `hostEnvRM_S/C` (hint parser, first-block `TailSpec` by `tailSpec_ofM`, `KeyEnv`) composed with L16j's `dfs44g3(c)_correct_fullR` (`RefillSpecT` by `refillSpecT_of`, `tail_refill`; `TailEnvM` from `KeyEnv`). Hypotheses: deployment (`CtorCtxG`, `Returns`, `Installed`, `RunsCode`), `CallModelM/H/R` (restrictions of L3c `CallModelG`, `_closed_G`), `KeyEnv`, `hkey`/`hpk`, calldata (`Abi3`, `hml`, `hm`, `hs`, `hcdz`). The non-returning case: `dfs44g3(c)_closed_sides` (FIPS accepts ⇒ the frame ends and its only halted result is the success word; FIPS rejects ⇒ no run ends with the success word; FIPS rejects and some n-block tape supplies the challenge ⇒ the failure word is returned), `fips_accept_tape` (an accepting signature always has a tape supplying the challenge, so the divergence of `_refillBallM` only meets rejected signatures). Closed ACVP witness: `L16l.W.dfs44g3(c)_closed_nonvacuous`, `_closed_fires` (`L16l/Witness.lean`, L16k's world + `callModelR_K`). Not done: the ctx entry `verify(bytes,bytes,bytes,bytes)` (L15 world forms: done by L16n).
- **L16n (world forms).** `L16n.dfs44g3_correct_world` / `dfs44g3c_correct_world` (`L16n/World44.lean`), in L15's world model: the transaction to the contract created by a CREATE carrying the artifact's init code (`hinit`, `Deployed`), in any later world with the code kept (`CodeKept`), returns the success word (`WRet`) ⇒ FIPS 204 / L7 accept; FIPS / L7 accept ⇒ `WRet` success ∨ `WOut`. L15's world frames are already Evm5 at every depth (EXTCODESIZE = length of the installed code, `xsW`), so L16l's Evm5 statement is moved to the bounded model directly (`world5_iff`, `L16n/Frames.lean`), not through L15's Evm4 reduction. Derived: `CtorCtxG`, `Returns`, `Installed` (`worldS/C`), `RunsCode`, `hcdz`, `CallModelG` (hence `CallModelM/H/R`; ideal calls, no patch: no `hhuge` needed), `KeyEnv` (from the key registration `KeyRegW`: slot 0 → kc ++ tr installed, `KeyCodeOK key kc`, discharged for the inline/compact templates under the PUSH28 bound and for the ACVP key contracts). Remaining: `hkey`, `hpk`, `hinit`, `Deployed`, `CodeKept`, `KeyRegW`, the ABI; no keccak fact. Sides: `dfs44g3(c)_world_sides`. Closed world witness with the ACVP key: `L16n.W.dfs44g3(c)_world_nonvacuous_closed`, `_world_fires` (`L16n/Witness.lean`).

## DFQ87G3 / DFQ87G2 (ML-DSA-87, 3 slab contracts): deployment and headline shape (L18c; host proof L18b, kernel L18a)

- **Deployment.** `L18c.deploy3_returns` / `deploy2_returns` (`L18c/Deploy.lean`): the 71-byte constructor (`L18c/Ctor3/2.lean`, symbolic run `CtorRun3/2.lean`, generated by `tools/l18c_gen.py` from `tests/deploy/DFQ87G{3,2}.bin`) returns `rtO TOP N ps self` (G3: TOP 59898, immutables at 1, 57338, 57773, 57371; G2: TOP 59359, ps [1, 56799, 57234, 56832]) for any calldata, value 0, no creation; `_exists` gives the return. JUMPDEST analysis of the runtime: `chain_all` (`Jd3/2.lean`, EIP-8024 opcodes 0xe6–0xe8 one byte).
- **Env.** `L18c.deployed_env87g3/g2` (`L18c/Env.lean`): `Env87G` (runtime installed, `RunsCode`, `CallModelG`, ext code/size, key registration, `hcdz`) from the deployment; projections `Env87G.code/seg/push/jd/selfRet3/selfRet4/slabCall/root/rootSize/dirAddr/dirTr`.
- **Key.** `KeyReg87G` (`L18c/Key.lean`): 3 contracts of 22/21/21 quartets (stride 736/704, `S87.slabCode`), the root followed by a 128-byte directory (addresses of contracts 1, 2; tr): root size 47242 (the host's `EXTCODESIZE` check 0xb88a), contract sizes 47114 / 44978. Not the DFQ87X2 layout (6 contracts, 224-byte directory).
- **Headlines.** `L18c.dfq87g3_correct_of` / `_ctx_of`, `dfq87g2_correct_of` / `_ctx_of` (`L18c/Headline.lean`): `Ends5 … (verdict true)` ⇔ `FIPS204.Verdict .l87 pk msg sig [] true` ⇔ `L7.AVerify … = some true`, generic in the verify theorem (`VerifyIff87G TOP N ps pk key P`, quantified over every `Env87G` world). World forms `dfq87g3(2)_correct(_ctx)_world_of` (`L18c/World.lean`, L15 `DeployG`, `KeyReg87GW`). Closed ACVP 87 witnesses: `L18c.W.dfq87g3(2)_correct_nonvacuous_closed`, `_world_nonvacuous_closed`, `env87g3(2)_nonvacuous`, `_fires` (`L18c/Witness.lean`).
- **Tail (L18d).** `L18d.tailSpec87G3_of` / `tailSpec87G2_of` (`L18d/Tail.lean`): L18b's `TailSpec87G3` from the 688-byte glue at 50815 (G2: 50276, same bytes relinked), the G inverse kernel (L5d's 87 kernel, row table `rowOffG`) at +688 and the 9 JUMPDESTs it uses; `tailSpec87G3_rt` / `_env` (`L18d/Code.lean`) discharge them on L18c's runtime images / `Env87G`. `L18d.dfq87g3_verify_iff_full(_ctx)_T` (`L18d/Host.lean`): L18b's headlines without the tail hypothesis. ACVP 87 key: `L18d.Acvp.keyReg87G_compiled` / `acvp_slabG` (`L18d/Acvp.lean`, per-quartet chunks in `AcvpQ0..2`, generated and checked against `slab/key4487.mjs` by `tools/l18d_gen.py`); `acvp_call` / `slabCalls_env` give the key-contract call facts. Witnesses in `L18d/Witness.lean`. Not proved: joint satisfiability of the remaining TailSpec premises (forward/terminal outputs) for a concrete run.
- **Closed (L18f).** L18b's `HostEnv87G3` is unsatisfiable on the deployment (`L18f.hostEnv87G3_vacuous`, see VACUOUS.md); corrected `HostEnv87G3S` / `TailSpec87G3S` (`L18f/Spec.lean`, terminal on selectors < 256), L18b's / L18e's chain copied onto them (`L18f/B`, `L18f/E`, `tools/l18f_copy.py`), `HostEnv87G3S` and `PermEnv` derived from `Env87G` (`L18f.hostEnvS_env`, `permEnv_env`, `L18f/Env.lean`; dispatch / terminal route / helper / kernel bytes in `L18f/Code.lean`, `L18f/Route.lean`). Headlines with no hypothesis beyond deployment, world frame, key registration and ABI: `L18f.dfq87g3_correct_closed`, `_ctx_closed`, `_sel_closed`, `dfq87g3_correct_world`, `_ctx_world`, `dfq87g3_closed_sides` (verdict word whenever FIPS has a verdict; `NoHalt5` only when no tape gives a challenge, as L16l) (`L18f/Closed.lean`); witnesses and `_fires` in `L18f/Witness.lean`.
- DFQ87G2: closed by L19d (own section below).

## DFQ44X2/G2 and DFQ87X2/G2 (ML-DSA-44 / 87): slab part (L5)

L5 proves the terminal (forward-NTT output → Z records) and the slab key contracts (→ Noble's two lazy inverse layers of A·ẑ − t1·ĉ), chained (`S44/S87.slab_terminal`), on the artifact bytes.

The inverse kernels, hosts, decoders and the composition up to FIPS 204 are done by later lots (see "Current state").

## Wire front end `ZKNOX_mldsa_wire` (pinned solc 0.8.30 bytecode; 44/65/87)

**Proved.**
- **`expandKey{44,65,87}_explicit` / `_fips` (L6):** expandKey of an explicit wire key returns `serialize key` of the FIPS 204 key.
- **Verify front end (L6b, repaired by L9):** `L9.wire_frontend{44,65,87}_nistB` / `_soundB`. The bytecode accepts ⇔ FIPS 204 `Verify` accepts, for explicit keys. The verifier is the hypothesis `VerifierCallB`, and KECCAK256 is abstract: the soundness forms allow an explicit collision disjunct.
- **Reject paths (L6b).**
- **Derived blocks, `setKey` (L6c, L6d) and mode 1 (L6f):** `expandKey` and `setKey` for every valid transport. `verify` (`wire_frontend{44,65,87}_nistD` / `_nistP` / `_mode1_nist`) takes the verifier as the hypothesis `VerifierCallB`.
- **Explicit keys with the generic verifier as bytecode:** `L17e.wire_frontend44_nist`, `L12j.wire_frontend65_nist`, `L17g.wire_frontend87_nist` and their `_sound` forms replace that hypothesis by the world model of the generic verifier (next section).

- **Derived blocks and mode 1 on the proved generic verifiers:** L19a, then L21e without the helper hypothesis (own sections below). They replace the `VerifierCallB` forms, which ask more than the generic contracts give (`L12g/Budget.lean`, and `KeyBound` in `L12b/Canon.lean`).

**Remains:** the constructor.

## Generic verifiers `ZKNOX_dilithium`, `ZKNOX_dilithium65`, `ZKNOX_dilithium87` (pinned solc 0.8.30 bytecode)

**Proved.** `L17e.verifierCallV44`, `L12j.verifierCallV65`, `L17g.verifierCallV87`: `verify(bytes,bytes32,bytes)` returns the answer of `walletCall` for every blob with key fields below 2^23 (`KeyBound`), whenever `walletCall` has an answer at its SHAKE budget. The hypothesis is the world model `VerifierModel{44,65,87}S`: installed runtime, two kernels and the helper `f1600_170.hex`. Closed witnesses: `verifierCallV{44,65,87}_closed`.

The constructors are proved by L19c, the entry with a context by L21b (44), L20c (65) and L20e (87); see their sections below.

## Verity images (MLDSAVerity, branch mldsa-verity 62886bc)

**Proved.** 791 theorems (L8: no bv_decide, all kernel-checked) on the Verity models of the emitted components: order, norms, packing, SHAKE packing, hint deltas, forward images, …. The emitters regenerate the 66 committed files byte for byte (l0_check step 5).

**Reference.** These are component lemmas against bit-level specifications, not a composed FIPS 204 statement.

**Remains.** Connecting the emitted images to an EVM-level verifier and to FIPS 204.

## Transcriptions and primitives

| Result | Statement |
|---|---|
| L7 | ZKNOX FIPS 204 ⇔ Anthropic FIPS 204, for the three levels and \|ctx\| ≤ 255. SHAKE128 and SHAKE256 agree. |
| nist-lean replay (`tests/check_nist.py`, `check_fips202.py`) | ACVP vectors and hashlib, checked by test, not by proof. |
| Helper (L2–L2d) | f1600_65.hex computes `shakeK (I mod 256)` on every length below 2^256 − 136 other than 800, and Keccak-f on 800 bytes. |

## World-level corollaries (L15): `dfq65x2_world`, `dfq65g2_world`, `dfq65g3_world`, `dfq44x2_world`, `dfq87x2_world` (+ `_ctx`)

`L15/World.lean`: a world is `Nat → Acct` (code bytes, storage). A message frame (`frame`) runs the callee's installed code
(Evm5: STATICCALL, RETURNDATACOPY, EXTCODESIZE/COPY/HASH read from the world, JUMPDEST analysis of the code), calldata
`cdOfL I` (0 past its end). CREATE (`createW`) runs the init code at `newAddr self I` (fresh, not the creator) in the
deployment model of L3 and its output becomes the new account's code; `Deployed` is a creation transaction from
`creator` with init code `init` (constructor run, `install`ed codes); `CodeKept w1 w2`: no code changed afterwards.
Calls are bounded (`callG`, 1024 frames): a frame that asks a call of `MAXCD = 2^32` bytes or more leaves the model.
`WRet X w s I v B`: the transaction to s with calldata I and value v returns B; `WOut`: it leaves the model.

> `WRet … success → Verdict` and `Verdict → WRet … success ∨ WOut` (and the same with `L7.AVerify`)

The headlines (L10, L3c, L14a, L14c) are applied to an ideal frame (unbounded calls, `hhuge` answered on the inputs that
no world frame can build) and transferred to the bounded model (`wret_ideal`, `ideal_wret`). For the Evm4-stated
65 family, a kernel walk over the runtime image (`wcheck`) shows that no instruction start holds EXTCODESIZE, so Evm5 = Evm4.

**Derived:** `D`, `hret`, `hW`, `hE`, `CM`, `hX`, `hXS`, `hhash`, `hcdz`, `hH`, `hhuge`. **Remaining:** `hkey`, `hpk`;
`X.kec imgLit = KJ` and `X.kec helperImg ∈ allowedHashes` (X2 only: KECCAK256 is abstract); the helper's code in the
initial world and helper < 2^160 (X2 only); `codeOf init = initCode helper` (and its length); `Deployed`; `CodeKept`;
`KeyReg`/`KeyReg44`/`KeyReg87`/`KeyRegG` on the transaction's frame (storage and key contracts, written by other
transactions); the ABI (`A`, `hml`, `hm`, `hs`, `hc'`). **Non-vacuity:** `L15.dfq*_world_nonvacuous` (every key with a
64-byte tr) and `L15.dfq*_world_nonvacuous_closed` (`hkey` included, ACVP keys of L11, L5j, L14b) build the world, the
creation transaction (the constructor's actual run, CREATE of the terminal kernel through `createW`), the key contracts
and the calldata. Inherited frame limits: gas is not modelled (GAS reads 0, calls cost nothing), no KECCAK256 opcode, SSTORE or value transfer in message frames.

## Open items, by priority

1. (Done by L11: `hkey` witnessed in the kernel, 165 Keccak-f calls each one `decide +kernel`; every hypothesis of the
   DFQ65X2/G2/G3 headline theorems now has a joint Lean witness.)
2. 87: the composition from the slabs to FIPS 204 — done for DFQ87X2 by L5k/L14b/L14c (for DFQ44X2 by L5j/L5h/L14a), DFQ87G2 by L19d, DFQ44G2/G3 by L21a.
3. (Done by L19a and L21e: wire `verify` for derived blocks and mode 1.) What stays: the front end's own constructor.
4. A Lean proof of the 2^256 + 800 unsatisfiability of the L2/L2b/L2c/L9 statements listed in `VACUOUS.md`.
5. (Done by L15, see "World-level corollaries" above: `Installed`, `RunsCode`, `CallModelD`/`CallModelG`, `ExtCodeOf`, `ExtSizeOf`, `hcdz`, `hhash`, `hH`, `hhuge`, `D`, `hret` are derived from a creation transaction in a world model. What stays: keccak facts, the init code, `Deployed`, `CodeKept`, `KeyReg`, the ABI; completeness holds up to `WOut`.)

## L19a (wave 26): wire `verify` for derived blocks, partial masks and mode 1 on the proved generic verifiers

**Proved.** `L19a.wire_frontend{44,65,87}_nistD_V`, `_nistP_V`, `_soundD_V`, `_mode1_V`, `_mode1_sound_V`: L6d's /
L6f's statements with `VerifierCallB` replaced by the world model `VerifierModel{44,65,87}S … L12f.img170` of the
generic verifier (through `L17e.verifierCallV44`, `L12j.verifierCallV65`, `L17g.verifierCallV87`), under the SHAKE
budget premise `hdef` of the explicit-key V headlines (nist forms: `verifyNoble … isSome`; sound forms: `walletCall … (serialize key) … isSome`, the
collision disjunct covering a decoded key on which `walletCall` does not answer). `_CV` forms take `VerifierCallV`.
`L19a.decode_keyBound`: every key that `Wire.decode` accepts satisfies `KeyBound` (explicit fields are 23-bit,
derived coefficients and mode-1 NTT(t1·2^13) are below q): no transport produces a blob outside the generic contract.
With this, item 3 of "Open items" is done; the wire front end's own SHAKE helper (`hperm`) stays a hypothesis, as in L6d/L6f.

## L19b: the context entry of the generic verifiers (appended block)

*Superseded: the accept path listed as open here is proved by L21b (44), L20c (65) and L20e (87).*

`verify(bytes pk, bytes m, bytes signature, bytes ctx)` (selector 0x067874cf, FIPS 204 Alg. 3 with
M' = 0 ‖ |ctx| ‖ ctx ‖ M) of ZKNOX_dilithium{,65,87}, on the canonical calldata `L19b.verifyCtxInput`, in the world
models of the V headlines (`VerifierModel{44,65,87}S`). Spec: `L19b.VerifierCtxV E v p x y err a b` — the call answers
`(fipsCall p (fips x y) blob msg sig ctx err a b).bind replyCtx` (reverts for the three exceptional replies, the ABI
bool word for a verdict) on every input with `KeyBound` where `fipsCall` answers.

* **Proved from the bytecode, no extra hypothesis** (`L19b.C{44,65,87}.verifierCtx{44,65,87}_reject`): the ABI
  decoding of the four arguments, and every rejection before the challenge: signature length (revert), key length /
  `shape` (revert), |ctx| > 255 (revert), malformed hints and out-of-range response (the word 0), with the free pointer
  P = 226 + |ctx| + |m| symbolic. For 87 both decode clones are covered (generic, and the one specialised to P = 258,
  taken when |ctx| + |m| = 32).
* **Conditional** (`L19b.verifierCtx{44,65,87}`): `VerifierCtxV` from the world model and `CtxAccept{44,65,87}`, the
  accept-domain hypothesis (inputs with well-formed hints and an in-range response). Closed witnesses:
  `L19b.ctxAccept{44,65,87}_closed`, `L19b.verifierCtxV_witness` (reference world `envCtx`, from `vc_inj`).
* **Open:** the accept path (challenge stage with refills, matrix rows, μ = H(tr ‖ M') through the 800-byte transcript
  path, final comparison) with P symbolic: L12g–L12j / L17e–L17g prove it at the concrete addresses of the digest entry
  (P = 258) only.

## L19c (wave 26): deployment of the generic verifiers ZKNOX_dilithium{,65,87}

`L19c.V{44,65,87}.verifierModel{44,65,87}_of_deploy`: `VerifierModel{44,65,87}S E s hp H170 fw mx img170` (the world
model of L12g/L17e/L17f, the hypothesis of `verifierCallV{44,65,87}`) for every frame E whose calls are L15's ideal
calls (`callI X w2 (k + 2)`), derived from: a creation transaction (`DeployedX`) of the pinned init code
(tests/generic/ZKNOX_dilithium*.bin, = solc 0.8.30 of the mainwt sources, `tools/l12_pin.sh`) followed by
`abi.encode(hp)`, in a world w0 where hp < 2^160 holds f1600_170.hex; `CodeKept w1 w2`; `Kec X` (keccak of the two
seeds, the two kernel images and the helper); `KFresh` (the two kernel addresses `newAddr s Imx`, `newAddr s Ifw` are
without code in w0, not s, distinct). Headlines: `verifierCallV{44,65,87}_deployed(_frame)`;
`verifierModel{44,65,87}_of_deploys` takes the helper's own creation (`stub11 |c| ++ c`, DeployF1600Helper.s.sol).

- **The runtime depends on parameters**: s holds `immOut len N ws [hp, H170, fw, mx]`: the pinned runtime image with
  the immutables hp (helper, 3 windows), H170 = keccak(f1600_170.hex) (1 window), fw = `newAddr s Ifw` (1 window),
  mx = `newAddr s Imx` (1 window, 2 for 87). The kernels are installed byte for byte (`deploy_gen`).
- **Frame model**: L3's creation frame lacks BYTE and MSTORE8, which the constructors use (first BYTE at pc 20177 of
  the 65 init code), so L15's `Deployed` of these init codes cannot hold; L19c's `xstep`/`DeployedX` adds them (all
  other instructions are L3's, `xstep_other`). CREATE is L15's (`createWX`: fresh address, the init code's frame).
- **Method**: a generic symbolic machine (`L19c/Sym.lean`, sound by `returnsX_of_srun`) runs each constructor
  (28-30k steps) in 6 `decide +kernel` chunks (`tools/l19c_gen.py`); JUMPDESTs of the init codes by segments
  (`tools/l19c_jd.py`), of the runtimes by L3c's `chainG`, of the forward kernels by the existing `jdScanF*` scans
  (`jdScanB_sound`); no EXTCODESIZE at a runtime start (`wcheck`), so the frame's end is the ideal call's answer.
- **Non-vacuity**: `hyps{44,65,87}_nonvacuous`, `verifierModel{44,65,87}_deployed_nonvacuous`.
- Remaining (model-level): keccak and the CREATE address are abstract (`Kec`, `KFresh`); gas is not modelled.

## DFQ87G2 (ML-DSA-87, 3 slab contracts, Bogota): **closed** (L19d, wave 26)

Supersedes the "Remains: DFQ87G2" line of the DFQ87G3 / DFQ87G2 section above.
- **Bytes.** The runtime of DFQ87G2 is the runtime of DFQ87G3 with the forward kernel replaced (L18a: the DFQ87X2
  kernel at 35779) and every byte behind the kernel moved down by 539 (tail 50276, host regions from 56319); in the host
  regions only the 102 PUSH2 operands that name places behind the kernel differ, all by -539 (`tools/l19d_gen.py
  --diff`, instruction by instruction on both artifacts). The earlier "1379 vs 1373 instructions" was a miscount.
- **Generated.** `L19d/B/H{Code,Paths,Stage,Rf,Sp,Ctx,Rev}.lean`: `tools/l19d_gen.py` = L18b's generator with the places
  behind the kernel moved by -539, run on artifacts/DFQ87G2.bin (all scenario asserts against the G2 bytes), `--check`ed.
- **Proofs.** `tools/l19d_port.py` (`--check`ed) copies the L18b / L18e / L18f / L18c declarations that depend on the
  place of the host (175 of them in the cone of the headlines; 119 others are reused as they are), with places moved and
  G3 names mapped to the existing G2 analogues (L18a `Kern87G2`/`fwd87g2_*`, L18c `G2`, L18e `fwdRaw87G2_of`,
  L18f `tailSpec87G2S_env`). Corrected forms only: `L19d.HostEnv87G2S` / `TailSpec87G2S` (terminal on selectors < 256,
  as L18f's `HostEnv87G3S`), derived from L18c's `Env87G` (`L19d.hostEnvS_env`, `permEnv_env`, `L19d/F/Env.lean`).
- **Headlines** (`L19d/F/Closed.lean`): `L19d.dfq87g2_correct_closed`, `dfq87g2_correct_ctx_closed`,
  `dfq87g2_correct_sel_closed`, `dfq87g2_closed_sides`, `dfq87g2_correct_world`, `dfq87g2_correct_ctx_world`, with the
  hypotheses of the DFQ87G3 ones (deployment `CtorCtxG … L18c.G2.initCode`, world frame, `KeyReg87G`, ABI, `hcdz`).
- **Witnesses** (ACVP 87 key, `L19d/F/Witness.lean`, `L19d/Extra.lean`): `L19d.W.hostEnvS_nonvacuous`,
  `hostEnv87G2S_nonvacuous`, `W.dfq87g2_closed/sel/world_nonvacuous`, `_fires` for the closed, ctx, world and sides forms.
- Gate `L19dAxioms.lean` (664 theorems). Remaining hypotheses: as for DFQ87G3 (deployment, world, key registration, ABI).

## L19e: DFQ44G3 / DFQ44G2 (ML-DSA-44, key-specific, 1 slab contract): deployment, forward kernel, self-call layer — **not closed**

*Superseded: closed by L20a, L20b and L21a.*

- **Deployment (`L19e/Ctor*`, `Img*`, `Jd*`, `Deploy`, `Key`, `Env`, generated by `tools/l19e_deploy_gen.py`, checked against the artifacts with `--artifacts KSROOT`).** The constructor returns `rtO G3.TOP G3.N G3.ps self` (61,082 bytes) / `rtO G2.TOP …` (60,529 bytes); `KeyReg44G` (one key contract, 51,834 slab bytes + the 64-byte tr directory, EXTCODESIZE 51,898); `Env44G` from the creation transaction (`deployed_env44g3/2`).
- **Headline shape (`L19e/Headline`, `World`), generic in the verify theorem:** `dfq44g{3,2}_correct_of`, `_ctx_of`, world forms `dfq44g{3,2}_correct(_ctx)_world_of`; they take `VerifyIff44G` / `VerifyIff44GCtx` (the host proof) as hypothesis. Witnesses (`L19e/Witness`): ACVP 44 key, world, calldata (`dfq44g{3,2}_world_nonvacuous_closed`, `env44g{3,2}_nonvacuous`, `keyReg44G_nonvacuous`).
- **Forward kernel of DFQ44G3 from byte 0 (`L19e/FData`, `FDec*`, `FPaths`, `Fwd3`, `H3*`; `tools/l19e_fwd_gen.py`, `tools/l19e_hint_reloc.py`):** `fwd44g3_resp` (582 bytes: deep 44 decoder + DFQ65G3's transform; ZRange44 or word 1), `fwd44g3_draw` (39 draw records), `fwd44g3_raw`, `fwd44g3_hints(_noble)` (L16k's 44 hint decoder relocated to 49420).
- **Routes, code facts and self-calls of the deployed DFQ44G3 (`L19e/Route`, `Code3`, `Calls`, `WitnessC`):** `term_route44` (10,240 bytes, `QT44.termImage` at 18308), `shake/raw/term_dispatch44`; `G3c.disp_of_rt`, `kern_of_rt`, `termRoute_of_rt`, `shakeRoute_of_rt`, `rawRoute_of_rt`, `hcode_of_rt`; from `Env44G`: `selfKC`, `fwdSpec44G3`, `fwd_{resp,draw,hint}_env`, `term_env` (asked only on selectors < 256, per L18f), `shake_env`, `helperCallM_env`, `permEnv_env`; non-vacuity `kc44_nonvacuous`, `calls44g3_nonvacuous`.
- **Remains:** the host of DFQ44G3 ([58189, 61028), aligned op for op with DFQ87G3's host, `VerifyIff44G` = port of L18b/L18e/L18f's host chain), the tail [50156, 58189) (port of L18d), and so the closed headlines `dfq44g{3,2}_correct_closed`, `_ctx_closed`, `_sel_closed`; the G2 forward kernel paths (the X2 44 kernel of L5e is proved at 1009 only; G2 = X2 kernel moved by +36336). Axiom gate: `L19eAxioms.lean` (376 theorems).

## ZKNOX_ethdilithium (ML-DSA-44 with the Keccak PRNG, "ETH" variant; pinned solc 0.8.30 bytecode) (L19f)

**Spec.** `L19f.EthMLDSA.verify kec pk M sig ctx` is nist-lean's `FIPS204.Verify .l44` with the Xof
`EthMLDSA.xof kec nG nH` (state = keccak(input), block i = keccak(state ‖ be64 i), as pythonref's `Keccak256PRNG`),
KECCAK-256 abstract (`kec`). **Proved:** same verdict structure as FIPS 204 (`fips_verdict_iff`, `eth_verdict_iff`,
`GenVerdict`), same rejections on lengths and |ctx| > 255 for any XOF (`same_reject_len`, `same_reject_ctx`),
monotonicity/uniqueness in the budgets (`verify_mono`, `verdict_unique`), equality with the Noble shape
(`eth_eq_noble`); the Python PRNG reads the spec's stream (`pyRead_stream`, `py_h`); the contract's
`verifyInternal` shape equals `coreNoble` on the PRNG Xof (`contractCore_eq`, `contract_spec`, witness
`W.contract_spec_fires`).
**Bytecode.** `tests/eth` (runtime 23265 bytes) recompiled byte for byte by `tools/l19f_pin.sh`; image, JUMPDEST
table (4 kernel chunks), 37 segments and 6 pieces generated by `tools/l19f_gen.py` (`--check`). **Proved on the
runtime (Evm4, lifted to Evm5):** short calldata and unknown selectors revert; `verify(bytes,bytes32,bytes)` returns
0xffffffff·2^224 (= false) when |sig| ≠ 2420 and reverts when |pk| ≠ 20; `verify(bytes,bytes,bytes,bytes)` reverts in
both cases; witnesses in `L19f.W`. Deployment: the constructor returns the runtime (`deploy_returns`,
`deploy_exists`); SSTORE2's init code installs `0x00 ‖ data` (`sstore2_code`). Differential: `tests/eth/check_eth.py`
(Lean replay of Keccak, PRNG, key blob, verify vs pythonref) and `tools/l19f_deploy.py` (pyrevm).
**Remains:** the accept path of the runtime (key read via EXTCODECOPY, solc NTT kernels, sampleInBall with KECCAK256
refills, final compare), the ctx > 255 path after the key read, setKey's CREATE frame (no CREATE in Evm4/Evm5 message
frames), the world form (L15).

## ML-DSA-44 DFQ44G3 / DFQ44G2: tail and G2 forward kernel (L20a)

*The host listed as remaining here is done by L20b (G3) and L21a (G2).*

- **Tail of DFQ44G3 [50156, 58189) and DFQ44G2 [49603, 57636) from the deployed code (`L20a/Kernel`, `Glue`, `Tail`, `Code`; `tools/l20a_gen.py` `--check`ed against the artifacts and `inverse_inline(44, …, pack=True)`):** the interface `L20a.TailSpec44G3S E key Hm` / `TailSpec44G2S` (= `TailSpecAt44S E t0`, same shape as L18f's `TailSpec87G3S`: `ForwardOutN 5` at 3264, terminal at word 2144 asked only on selectors < 256, `∀ dir`, key contract at word 2336 = `runCode (L19e.slabG key ++ dir 0)`, masks at 3136 + 32r, marked helper at word 2176; returns word 2272 iff word 2208 = `take 32` of `Hm (MARK ‖ µ@2432 ‖ w1N44 key u h)`, else 2304); `tailSpec44G{3,2}S_of` (code hypotheses), `_rt` (runtime image + JUMPDEST chain), `_env` (from `L19e.Env44G`, as L18f's `tailSpec87G3S_env`).
- **Forward kernel of DFQ44G2 from byte 0 (`L20a/X2At`, `Code2`, `Calls2`):** DFQ44X2's kernel moved to 37346 (`X2Code44 E kb`, generic in kb), hint decoder at 48867 (L19e's `H2`); `fwd44g2_resp`, `_draw`, `_raw`, `_hints(_noble)`, `KC44G2`, `fwdSpec44G2 : L19e.FwdSpec44G KC44G2`; from `Env44G` of G2: `selfKC2`, `fwd_{resp,draw,hint}_env2`, `term_env2`, `shake_env2`, `helperCallM_env2`, `permEnv_env2`.
- **Witnesses (`L20a/Witness`, `WitnessC2`):** `rowInv44_nonvacuous`, `tailSpec44G{3,2}S_fires` (deployed worlds with the ACVP key), `tail44_premises_nonvacuous` (terminal, key contract and helper premises jointly in the deployed G3 env), `kc44g2_nonvacuous`, `kern44g2_nonvacuous`, `x2code44_nonvacuous`, `calls44g2_nonvacuous`. Axiom gate `L20aAxioms.lean` (129 theorems).
- **Remains:** the host of DFQ44G3 / DFQ44G2 (`VerifyIff44G`, lot L20b) that consumes `TailSpec44G{3,2}S`, then the closed headlines. The data premises of the tail (`ForwardOutN`, masks) are discharged by the host, not here.

## L20b: the host of DFQ44G3 [58189, 61028) and the DFQ44G3 headlines — **closed but for the tail hypothesis `TailRt44G3`**

*Superseded: `TailRt44G3` is discharged and DFQ44G2 is ported by L21a.*

- **Host paths (`L20b/H*`, generated by `tools/l20b_gen.py`, `--check` against artifacts/DFQ44G3.bin from KSROOT).** The host of DFQ44G3 is aligned op for op with DFQ87G3's [56858, 59844); immutables fw 58559, helper 58593, T 58991, impl 0; c̃ of 32 bytes (padded block of 2 words in the refill).
- **Host proofs (port of L18b/L18e/L18f to `HostEnv44G3S`, L18f's corrected form: terminal asked only on 10,240-byte inputs with selector < 256; L18b's vacuous unrestricted form is not used):** entry, decode (5 kernel calls), µ, challenge stage with the first block and the refill (`Rf`, `RfLoop`, `Pre`, `Refill`: `RefillSpec44G` proved from the bytes, `refillSpec44G_of`), `dfq44g3_verify_iff_fullR`, reject paths and selector form (`dfq44g3_verify_iff_fullR_sel`), context entry with the host's 800-byte sponge (`CtxEntry`, `CtxCore`, `CtxFull`, `Sp`, `Mu800`: `dfq44g3_verify_iff_fullR_ctx`).
- **Environment (`L20b/Code`, `Env`):** `HC.hostCode_of_rt` (host regions, immutables, JUMPDESTs by kernel checks of the runtime image), `hostEnvS_env` (every field of `HostEnv44G3S` from L19e's `Env44G`; the tail from `TailRt44G3`).
- **Headlines (`L20b/Closed`, `ClosedCtx`, `Witness`):** `verifyIff44G3`, `verifyIff44G3Ctx` (L19e's `VerifyIff44G … (fun _ => True)` / `VerifyIff44GCtx`), `dfq44g3_correct_closed`, `dfq44g3_correct_ctx_closed`, `dfq44g3_correct_sel_closed`, `dfq44g3_closed_sides`, `dfq44g3_correct_world`, `dfq44g3_correct_ctx_world`, each with the hypothesis `TR : TailRt44G3`; `_fires` on L19e's closed ACVP-44 witnesses.
- **`TailRt44G3` is the statement of L20a's `L20a.tailSpec44G3S_rt`** (L20a's `TailSpec44G3S = TailSpecAt44S E 50156`, which unfolds to L20b's `TailSpec44G3S`): at the merge, `fun E s hc hjd key Hm => L20a.tailSpec44G3S_rt E s hc hjd key Hm` discharges it and every headline above is closed.
- **Remains:** the merge with L20a; DFQ44G2's host (G3's moved by −553) is not ported. Gate: `L20bAxioms.lean` (167 theorems).

## L20c: the context entry of ZKNOX_dilithium65, accept path proved (appended block)

**Proved.** `L20c.verifierCtx65 (M : VerifierModel65S E v hp hh fw mx L12f.img170) : L19b.VerifierCtxV E v .l65 x y err a b`:
the context entry `verify(bytes pk, bytes m, bytes signature, bytes ctx)` of the generic ML-DSA-65 verifier answers
`(fipsCall .l65 (fips x y) blob m sig ctx err a b).bind replyCtx` on every input with `KeyBound` where `fipsCall`
answers (its SHAKE budget), from the world model alone. L19b's `CtxAccept65` is a theorem (`L20c.ctxAccept65`).
Closed witness: `L20c.verifierCtx65_closed` (world `worldS img170 v`). FIPS 204 form: `L20c.verifierCtx65_fips` (on the
expanded key of pk: the ABI word 1 iff `FIPS204.Verify .l65 (FIPS204.shake x y) pk m sig ctx = some true`).

The accepting run `L20c.frame_acceptC` (pc 0 -> RETURN) has the free pointer P = 226 + |ctx| + |m| symbolic: the
challenge stage with its refills (`chalP`), the six matrix rows (`rows65P`, through a virtual digest frame
`shM`/`cdV` so that L12h's row lemmas apply), μ = H(tr ‖ 0 ‖ |ctx| ‖ ctx ‖ m) by the helper (`tailMuP`) or, when the
transcript is exactly 800 bytes (then P = 960), by the verifier's own sponge around the helper's Keccak-f
(`tail800P`: five full blocks, the padded 120-byte block, the squeeze), and the final comparison. Gate:
`L20cAxioms.lean` (282 theorems, propext/Classical.choice/Quot.sound), l0_check.sh L20c block, generator
`tools/l20c_gen.py --check`. The open item "accept path with P symbolic" of the L19b block is closed for ML-DSA-65.

- **L20d (ZKNOX_dilithium ML-DSA-44, context entry, accept path with P symbolic; its `Mu800` is discharged by L21b).** Proved (no sorry/axiom, gate
  `L20dAxioms.lean`, 218 theorems on propext/Classical.choice/Quot.sound): the frame 0 -> 1969 on accepted hints with
  P = 226 + |ctx| + |m| symbolic (`L20d.frame_ctx`, memory facts `L20d.MemT`), the challenge stage with the slot
  P + 13152 symbolic incl. the refill routine (`L20d.chal44s`, ports of L17e Stage/Chal/RAbsorb/RDraw/RRun), the
  four matrix calls (`L20d.rows44`), μ on transcripts of any length but 800 (`L20d.mu_std`), the ABI-bool return
  (`L20d.end_ret`), the spec equation of `fipsCall` on the accept domain (`L20d.fips_core`), the assembled run
  (`L20d.frame_accept_ctx`), `L19b.C44.CtxAccept44` from `VerifierModel44S` and `L20d.Mu800`
  (`L20d.ctxAccept44_of`, `L20d.verifierCtx44_mu`) and `L20d.verifierCtx44_closed_of_mu800` (witness world
  `L17e.worldS44 img170`). Correction to L19b: only transcripts of exactly 800 bytes (|ctx| + |m| = 734) take
  `_shake256Prefix64Compact` (test `len - 800` at 2243-2251). **Remains:** `L20d.Mu800 1 0 2 3`, the 800-byte path
  (pc 2216 -> 2419: state allocation, 5 full blocks + the padded 120-byte block through the helper's raw permutation,
  the 64-byte squeeze, the final hash); its generated pieces are in `L20d/PathsT.lean` (`m8a`, `xK*`, `rev*`,
  `xNext`, `xPad`, `xExit`, `sq32`, `sq0`).

## ZKNOX_dilithium87, context entry `verify(bytes pk, bytes m, bytes signature, bytes ctx)`: accept path (L20e)

**Closed.** `L20e.verifierCtx87_closed v x y err a b : VerifierCtxV (L17f.worldS87 L12f.img170 v) v .l87 x y err a b`
with no hypothesis; `L20e.verifierCtx87` gives `VerifierCtxV` from `VerifierModel87S … img170` alone and
`L20e.ctxAccept87` discharges L19b's `CtxAccept87`. The free pointer P = 226 + |ctx| + |m| is symbolic (affine
pieces from `tools/l20e_gen.py`, class `PB P`); both decode clones (P = 258 and P ≠ 258) are covered.
- Transcript ≠ 800 bytes (`ctx_call87`): frame 0 → 3458 (`frameP`), challenge stage at the slot P + 22648 with the
  refill routine ported to a symbolic slot (`chalP`, `L20e.J.rf_run`), eight matrix rows (`rowsG`, `rowsK`), μ by the
  helper, μ ‖ w1, compare (`tailP`).
- Transcript = 800 bytes (|ctx| + |m| = 734, P = 960, `ctx_call800`): the verifier's own sponge (5660 alloc, 6358
  absorb, 6510 xor, 6489 permutation by the helper on 800 bytes, 3971 squeeze; pieces from `tools/l20e_sgen.py`), KS
  `Host/SpRun`/`Ctx800` ported to a memory clamp on [160, 960) ∪ [st, st + 936) (`L20e.S.block_full8`,
  `blocks_run8`, `block_last8`), with the state at the free pointer left by the challenge stage (`chalPF`:
  P + 34176 or P + 34976). Axiom gate: `L20eAxioms.lean` (37 theorems).

## L20f: ZKNOX_ethdilithium continued (key read, ctx > 255, setKey, world forms) — **accept path not closed**

*Superseded for the context entry: its accept path is closed by L22a to L23e.*

- **Frame model `L20f.Env6` / `step6` (`L20f/Evm6`).** L5f's Evm5 (EXTCODESIZE via `xs`) plus KECCAK256 (`keccak`,
  abstract), EXTCODECOPY from other accounts' code (`E.extcode`, already in `Env3`) and CREATE (`create value init`
  answers `some (addr, code)`). No existing statement changed: Evm4/Evm5 runs lift (`run6_of_run`, `end6_of_end`,
  `reach6_of_reach5/4`). World form `frame6 X w Q a I v k` = L15's `frame` with `xsW w` and `createW X w k a`.
- **Key blob (`L20f/Blob`, `KeyWords`).** setKey's `abi.encode(aHat, tr, tHat)` = `keyBlob key` (22400 bytes when
  |tr| = 64); 56 word lemmas `kw*` for the words the runtime reads.
- **Key read + ctx > 255 (`L20f/KeyRead`, pieces `e4Ctx0/1` in `Paths`).** `verify4_ctx`: with `ECode`, `EAbi4`,
  |sig| = 2420, |pk| = 20, |ctx| > 255 and `KeyCode X (keyPtr X.E po) key` (pointer code = 0x00 ‖ keyBlob key, size
  22401) the verify(bytes,bytes,bytes,bytes) frame reverts; `verify4_ctx_spec` adds that no FIPS 204 / EthMLDSA verdict
  exists. World: `verify4_ctx_world` (deployed contract, `CodeKept`, key contract code in the world).
- **setKey (`L20f/SetKeyMem`, `SetKey`, pieces `kSet0/1`).** `setKey_run`: with `KAbi` (selector 0x218ebfa3, 22400-byte
  argument, canonical head) and CREATE of `sstore2Init (keyData X.E)` answering `(a, c)`, `a ≠ 0`, `a < 2^160`, the
  frame returns `keyOut a` (abi.encode of the pointer). World: `setKey_world` (CREATE of L15 installs `0 :: keyData`),
  `setKey_then_keyCode` (that pointer is a `KeyCode` in every later frame).
- **JUMPDEST chain of the runtime** (`L20f/Jd`, `chain_all`, kernel decide in 4 chunks).
- Generator `tools/l20f_gen.py` (`--check`); gate `L20fAxioms.lean` (312 theorems); l0_check block "L20f".
- **Remains:** the accept path of verify (decode, Keccak PRNG blocks via `run6_keccak`, sampleInBall, solc NTT/dot
  kernels, final compare against `contractCore`) and so `L20f.ethVerify_correct` (see `/mnt/project-files/l20f/REPORT.md`);
  verify3's key read; setKey's failed-CREATE revert; setKey with non-canonical ABI heads.

## L21a: DFQ44G3 and DFQ44G2 closed (ML-DSA-44, key-specific, Bogota)

- **DFQ44G3** (`L21a/Closed3.lean`): `L21a.tailRt44G3 : L20b.TailRt44G3` is `L20a.tailSpec44G3S_rt` (the two
  `TailSpec44G3S` are definitionally equal). Hypothesis-free forms of L20b's headlines: `L21a.verifyIff44G3`,
  `verifyIff44G3Ctx`, `dfq44g3_correct_closed`, `dfq44g3_correct_ctx_closed`, `dfq44g3_correct_sel_closed`,
  `dfq44g3_closed_sides`, `dfq44g3_correct_world`, `dfq44g3_correct_ctx_world`; witnesses `L21a.W.hostEnvS_nonvacuous`
  (no TR), `W.dfq44g3_{closed,world_closed,sides,ctx_closed,ctx_world_closed}_fires`, `W.dfq44g3_closed_nonvacuous`.
- **DFQ44G2 host** (`L21a/G2`, namespace `L21a.G2`): the head [0, 870) and host [57636, 60475) of DFQ44G2 are DFQ44G3's
  moved by −553 with only 99 PUSH2 operands changed, all by −553 (`tools/l21a_gen.py --diff`, instruction by
  instruction; it also checks that every numeral the port moves is a DFQ44G3 instruction boundary / PUSH32 operand with
  the same opcode in DFQ44G2). Generated pieces `L21a/G2/H*.lean` = `tools/l20b_gen.py` shifted, run on DFQ44G2.bin
  (`--check`); the 26 hand-written L20b files copied by `tools/l21a_port.py` (`--check`): places −553, G3 names → L20a's
  G2 kernel/self-call layer (`KC44G2`, `fwdSpec44G2`, `fwd44g2_raw`, `selfKC2`, `term_env2`, `helperCallM_env2`,
  `permEnv_env2`) and L19e's G2 deployment.
- **DFQ44G2 headlines** (`L21a/Closed2.lean`), TR discharged by `L20a.tailSpec44G2S_rt`: `L21a.verifyIff44G2`,
  `verifyIff44G2Ctx`, `dfq44g2_correct_closed`, `_ctx_closed`, `_sel_closed`, `dfq44g2_closed_sides`,
  `dfq44g2_correct_world`, `_ctx_world`; witnesses `L21a.W2.hostEnvS_nonvacuous`, `W2.dfq44g2_*_fires`,
  `W2.dfq44g2_closed_nonvacuous`; `L21a/WitG2.lean` adds the G2 `_fires` helpers missing in L19e.
- Gate `L21aAxioms.lean` (202 theorems, propext/Classical.choice/Quot.sound); l0_check block "L21a".

## ZKNOX_dilithium (ML-DSA-44), context entry: the 800-byte transcript path (L21b) — **closed**

- **`L21b.mu800_44 (hp hh fw mx) : L20d.Mu800 hp hh fw mx`** (`L21b/Mu800.lean`): pc 2216 -> 2419 on a transcript of
  exactly 800 bytes (|ctx| + |m| = 734, P = 960): tr copied at 160 and the state taken at the free pointer st and
  cleared (`m8a`), four full blocks (`L21b.blocks_run`), the fifth block and the padded 120-byte rest built at
  st + 800 (`block_pad`, `xPad`), the padded block, `_squeezePrefixCompact` into P and P + 32 and the helper on
  μ ‖ w1 (`block_last`, `xExit`, `sq32`, `sq0`); μ linked to `shake256` by `absorbN_mem`/`shake256_shakeP`.
  Runs on L20d's generated pieces (`L20d/PathsT.lean`) and L17e's byte reversal returning to 4321 (`L17e.J.rev_a`);
  the KS byte-only sponge lemmas are lifted through L20e's level-generic clamp (`L20e.S.In8`/`B8`: bytes only on
  [160, 960) ∪ [st, st + 936); the matrix answers at P + 64 are words), imported, not copied.
- **Finals (`L21b/Final.lean`):** `L21b.ctxAccept44` (`L19b.C44.CtxAccept44` from `VerifierModel44S … img170`),
  `L21b.verifierCtx44` (`VerifierCtxV E v .l44` from the world model alone), **`L21b.verifierCtx44_closed`** (L17e's
  witness world `worldS44 img170 v`, no hypothesis), `L21b.verifierCtx44_fips` / `_fips_closed` (the entry returns the
  ABI word 1 iff `FIPS204.Verify .l44 (FIPS204.shake x y) pk m sig ctx = some true`, on `KeyBound` keys with the
  SHAKE budget `fipsCall … isSome`). With L20c (65) and L20e (87), the generic verifiers' context entries are closed
  for all three levels.
- Gate: `L21bAxioms.lean` (21 theorems, propext/Classical.choice/Quot.sound), l0_check.sh block "L21b". No new
  generator (all pieces were generated by `tools/l20d_gen.py`).


## L21c (ZKNOX_ethdilithium accept path, part 1: interface, final hash stage, composition)

- **Kernel interface `L21c.KernelSpecs E` (`L21c/Kernels`).** Pre/post on memory of the four solc kernels called from
  `dilithiumCore2DotPacked` (entry 3984): `_tablesDot` (7366, ret 3996), `nttFwMontPackedDotTb` (12759, ret 4407 / 4058),
  `_matvecRowDotMem` (16678, ret 4215), `nttInvPhaseTailTb` (21641, ret 4225), in terms of `transformN`, `dotNoble`,
  `matrixInput`, `invScaled` (`PhaseLane`: error in [-2^30, 2^30+1]) and memory frames; the shapes of the table / split /
  accumulator layouts are existential (`KernelSpecsWith E Tab Split Acc`). To be discharged by L21d.
- **Final hash stage (`L21c/Final`, pieces `fin0..fin5`).** `final_run`: from pc 2887 (stack of `dilithiumCore2DotPacked`'s
  return) with w1 (768 bytes), tr and mPrime in memory, the frame returns the word of
  `wordBytes c̃ = finHash keccak tr mPrime w1` (five KECCAK256 sites 2920, 2941, 2980, 3006, 3016 via `run6_keccak`).
- **Composition (`L21c/Accept`).** `verify4_accept_of_kernels` (contractCore verdict b ⇒ RETURN of the word of b) and
  `ethVerify_correct_of_kernels` (EthMLDSA.Verify verdict ⇒ RETURN; ctx > 255 ⇒ revert and no verdict, from L20f) from
  `KernelSpecs`, `Core2Glue` and `PreSpec`.
- **Open:** `PreSpec` (pc 0 → 3984: decoding, hint parser 4425/22723, z unpack 4726, z bound, sampleInBall 2790..2886
  with KECCAK 2806/2816 and refill 3199) and `Core2Glue` (3984 → 2887 given the kernels: core-2 glue, `writePhaseHint44`
  21654, w1 packing). Both checked on 18 real runs (also with non-zero initial memory) by `tools/l21c_kernels.py`.
- Generator `tools/l21c_gen.py` (`--check`); gate `L21cAxioms.lean` (78 theorems); l0_check block "L21c".

## L21d: ZKNOX_ethdilithium accept path, part 2 — the solc kernel routines of `dilithiumCore2DotPacked`

- **Bytecode, entry to return, with frames** (pinned runtime of L19f, any `E` with `ECode E`; generator
  `tools/l21d_gen.py`, 83 segments / 20 pieces with SSA names and read-through of loads past stores):
  `td_run`/`td_fp`/`td_fr` (`_tablesDot`, 7366 → ret, stack `F+0xb20, F+32`, free pointer F + 0x1220, only
  [F, F+0x1220) changes from byte 96 on), `fw_run`/`fwOut_fr` (`nttFwMontPackedDotTb`, 12759, both loops, 7+8
  iterations; only A's words and [d, d+4096) change), `mv_run`/`mvMem_fr` (`_matvecRowDotMem`, 16678, 16 iterations,
  contiguous rows; only the 64 output words change), `iv_run`/`ivOut_fr` (`nttInvPhaseTailTb` + tail-called
  `inverse`, 21641, 7+7 iterations; only the 64 words of the row change).
- **L21c's interface** (`L21d/Kernels.lean` = L21c/Kernels.lean @940ddd5 in namespace `L21d.K`, plus `96 ≤ F` in
  `tables` and `MvExtra` in `matvec`): `L21d.kernelSpecs : ECode E → ArithOK E → K.KernelSpecs E`
  (`kernelSpecs_envOf` for L19f's `envOf`), with `TabR`/`SplitR`/`AccR` the regions written by the routines.
- **Remains:** `ArithOK E` (the NTT / matvec / inverse arithmetic on the bytecode memory functions `fwOut`,
  `mvMem`, `ivOut`); `writePhaseHint44` (L21c). Gate `L21dAxioms.lean` (123 theorems); l0_check block "L21d".

## L21e: wire front end — helper from its bytes, closed joint witnesses, deployed forms

- **`hperm` derived** (`L21e/Helper`). The front end's constructor stores `helperL = verifierL.f1600Helper()`, the
  helper of the generic verifier (`f1600_170.hex`, `L12f.img170`). `FrontHelper E h hc` (calls of the front end to h
  run the code `hc`, like the helper clause of `SubCalls`) and `h < 2^160` give `hperm`
  (`hperm_of_frontHelper`, via L12h `helperSpec170_img`); in L15's world `(w h).code = img170` gives it directly
  (`hperm_of_world`, via L12f `helper170_world`).
- **Headlines without `hperm`** (`L21e/Front{44,65,87}`, generated): `wire_frontend{L}_{nistD,nistP,soundD,mode1,
  mode1_sound}_W` = L19a's `_V` with `hperm` replaced by `HF : FrontHelper X.E h{L} L12f.img170`.
- **Joint witness frame** (`L21e/World`): `wworld wire digest sig` (front end runtime with verifiers 4/5/6 and helper
  1, ABI calldata of `verify(wire, digest, sig)`, generic verifier witness worlds of L17e/L12g/L17f at 4/5/6, helper
  image at 1). `world_hyps`: `WireCode`, `VerifierModel{44,65,87}S`, `FrontHelper`, `VerifyCall`, `hk256`, `hz` hold
  together for every wire key, digest and signature.
- **Closed headlines** (`L21e/Closed{44,65,87}`; 65/87 generated): on the ACVP keys of L5j / L11 / L14b, XOF
  budgets (255, 1), the zero digest and the empty signature, with no hypothesis:
  `wire_frontend{L}_explicit_closed` (the explicit-key headline of L17e / L12j / L17g), `_explicitP_closed`,
  `_partial_closed`, `_derived_closed`, `_mode1E_closed`, `_mode1D_closed`, `_partial_sound_closed`,
  `_mode1D_sound_closed`, and `_rejects_closed` (the front end does not accept). Parametric forms
  `_nistP_closed`/`_nistD_closed`/`_mode1_closed`/`_soundD_closed`/`_mode1_sound_closed` for every plan whose derived
  polynomials take one block.
- **Deployed forms** (`L21e/Deploy{44,65,87}`, generated): `wire_frontend{L}_{nistP,soundD,mode1,mode1_sound}_deployed`
  take L19c's deployment of the verifier s with helper hp, `CodeKept`, the front end's calls as L15's ideal calls
  (`hE`), and `WireCode X.E …` with the level's verifier s and helper hp; `VerifierModel{L}S`, `hperm` (helper kept at
  hp, `helper_kept{L}`) and `hv` are derived. `wire_frontend{L}_deployed_closed`: they fire in L19c's witness world.
- **Remains:** the front end's own constructor (that it stores `s` and `s.f1600Helper() = hp`; `WireCode` stays a
  hypothesis of the deployed forms); an accepting ACVP signature in the closed forms (`hdef` and the FIPS verdict are
  discharged by the empty signature, which FIPS 204 rejects); gas.

## L22a (ZKNOX_ethdilithium, first half of L21c's PreSpec: pc 0 → 2790)

- **Finding:** L21c's `PreSpec X` cannot hold for a realistic frame. It quantifies over every `key` with `KeyCode`,
  but the blob gives the compact words only mod 2^256, so a key with a coefficient ≥ q also has `KeyCode`, and that
  clashes with `Core2In.key_lt`/`KeyPoly`. Also, `Core2In.FB` fails when calldata ≥ 2^32. Fix: `KeyLt` and `PreSpecK`
  (`L22a/Split`), which add `KeyLt key` and `X.E.cdsize < 2^30`. On top of it: `verify4_accept_ofK`,
  `ethVerify_correct_ofK`, `ethVerify_correct_ofK_kernels`.
- **Split:** `PreDecode X` (pc 0 → 2790, L22a) and `PreSample X` (pc 2790 → 3984, L22b), joined by
  `SampleIn`/`DecIn` at pc 2790; `preSpecK_of_sample : PreDecode X → PreSample X → PreSpecK X`;
  `core2In_of_sampleIn` (frame lemma for L22b).
- **From the bytecode:** `front_run` (pc 0 → 4425: ABI, key read through L20f, key table `KeyIn`, mPrime, free
  pointer), the hint reject (`dH0`), hint accept → z unpack (`dZ`), the decode reject → RETURN false (`dF`/`dec_reject`),
  the decode accept → 2790 (`dT`/`dec_accept`), `preDecode_of : HintRun X.E → ZRun X.E → PreDecode X`.
- **Remains:** `HintRun` (`_parseHintCalldata44`, pc 4425 → 3500) and `ZRun` (`_unpackZRotCalldata` +
  core1, pc 3508 → 2753). Both are stated exactly in `L22a/Compose` and both are open.

## L22b (wave 29): ZKNOX_ethdilithium, `sampleInBallKeccakPacked` (pc 2790 → 3984), the `PreSample` half of PreSpec

- **Generated pieces** (`tools/l22b_gen.py` → `L22b/Code.lean`, `L22b/Paths.lean`): 13 pieces on stacks of variables
  from 2790 to 3984: allocation + zeroing of the challenge array (`sbA`), state / block 0 (`sbB`, `sbC`, cut at the
  KECCAK256 2806 and 2816), the sign loop (`sgBody`, `sgExit`), the main loop head / exit (`mlHead`, `mlExit`), the
  refill (`rfA`, `rfB`, cut at the KECCAK256 3199) or not (`noRf`), the rejected / accepted draw (`dRej`, `dAcc0`,
  `dAcc1`).
- **Proved** (`L22b/{Lanes,Cw,Stream,Loop,Entry,Sample}.lean`): the draw's memory update is `ins i j s` (c[i] := c[j],
  c[j] := ±1) on the packed lanes, the packed image of Noble's `insertN` (`acc0_ins`, `acc1_ins`, `ins_repr`); the
  stream byte g is byte g % 32 of block g / 32 (`stream_get`), the refill hashes state ‖ be64(ctr) (`readMem_refill`);
  `loop`: the main loop against `MLDSA.Ball.noble` by induction on the tape; `sample_run`: when `sampleNoble .l44`
  on the Keccak stream of c̃ cut after nH blocks gives c, the frame goes from pc 2790 to the call at pc 3984 with c
  packed at the free pointer F (`Packed`), free pointer F + 0x820, memory unchanged on [96, F); `sample_short`/
  `loop_none` (the non-accepting case): when `sampleNoble = none` the frame reaches the KECCAK256 at 3199 asking for
  block nH (counter word nH at 32), with draws left; `preSample X cdz : PreSample X` (L22a's split statement, copied
  in `L22b/Split.lean`), `preSpecK_of_decode : PreDecode X → PreSpecK X`.
- **Hypothesis added: `cdz`** (`∀ i, X.E.cdsize ≤ i → X.E.toEnv.cd i = 0`): solc zeroes `new uint256[](64)` with
  CALLDATACOPY from CALLDATASIZE (pc 3877); the frame model leaves `cd` past `cdsize` free, so L21c's `PreSpec` and
  L22a's `PreSample`/`PreSpecK` cannot hold without it (the array would start with arbitrary lanes). It holds in the
  EVM and for `L19f.envOf` frames built from a calldata list.

## L22c (ZKNOX_ethdilithium: the glue of dilithiumCore2DotPacked, writePhaseHint44, the L21c/L21d join)

- **`Core2Glue` of L21c is not provable as stated** (three missing hypotheses, found while proving it): `Core2In`
  bounds neither c (the forward transform of c needs c k < 2q; the value is `sampleNoble`'s output, so c k < q,
  `sample_lt44`), nor the key pointers from below (the kernels' scratch stores at [0, 64) and the hint buffer would
  clobber key polynomials placed there), nor the row layout of Â (L21d's matvec needs the four key polynomials of a
  row at stride 1056, `MvExtra`). L22c states the glue with them: `Core2RunE` (L21c's `Core2Run` + `Core2Lo` + c < q),
  `Core2RunEC` (+ `KeyContig`), and `PreSpecX` = L21c's `PreSpec` whose state at pc 3984 also has `Core2Lo` and
  `KeyContig` (`preSpec_of_X` gives `PreSpec` back; `tools/l22c_layout.py` checks both facts on the traced run).
- **Glue from the bytecode** (`L22c/Glue`, pieces generated by `tools/l22c_gen.py`: `L22c/Code`, `PGlue`, `PWp`):
  `core2_glue` runs pc 3984 → 2887 through `_tablesDot`, the five forward transforms (`jloop`), `phaseHintBuffer`
  (L21d `hbRun`), the four rows (`iloop`: matvec, inverse tail, `writePhaseHint44`) and builds L21c's `FinState`
  against `KS2` (L21c's interface with L21d's two extras, `ks2_of_l21c` / `ks2_of_l21d`) and `WpRun`.
- **`writePhaseHint44` from the bytecode** (`wpRun : ECode E → WpRun E`): UseHint on one lane (`Hint44`:
  `code_cell` — bias ⌊2^64/88⌋ − 2^33, ×88 >> 32 gives the cell 2·HighBits + (LowBits > 0) for every phase error of
  `PhaseLane` and carry ≤ 1; `adj_hint`), the lane algebra and byte packing (`Lane`: `packW_byte`, the masked
  products are ORs of disjoint shifts below 2^256), the coded / adjusted word lane by lane (`Iter`: `codeW_ln`,
  `adjW_L4`), the four branches of one iteration (`WpIter.wp_iter`), the 32-iteration loop (`WpLoop.wp_loop`): the
  row bytes are `emitLE 192 (packN 6 (hintNoble .l44 r k (bit k)))`, memory changes only in [o, o + 218).
- **Final** (`L22c/Final`): `core2RunE_of_kernels` (L21c `KernelSpecs` → `Core2RunE`), `core2RunEC_of_arith`
  (L21d `ArithOK` → `Core2RunEC`), **`verify4_accept_of_arith`** and **`ethVerify_correct_of_arith`**: L21c's
  `verify4_accept_of_kernels` / `ethVerify_correct_of_kernels` with `KernelSpecs` and `Core2Glue` discharged, from
  `ArithOK` (L22d/e) and `PreSpecX` (L22a/b must deliver `PreSpecX`, i.e. also `Core2Lo` and `KeyContig`).
- **Remains:** `ArithOK` (L21d's obligation) and `PreSpecX` (L21c's `PreSpec` + the two layout facts).

## L22d: ZKNOX_ethdilithium arithmetic, part 1 — ArithOK split, tables, forward NTT

- **Split** (`L22d/Split.lean`): `ArithOK E` = three conjuncts. `TabOK E` (`TabR → TabM`: length word 0x1200 and the
  144 words of `_TW_DOT` from F + 32), `FwOK E` (`SplitR → SplitM`: canonical entries, word d + 64n is
  v[4n] + 2^64 v[4n+2], word d + 64n + 32 is v[4n+1] + 2^64 v[4n+3]), `MvIvOK E` (lot L22e: matvec and inverse from
  `TabM` and `AccRM`). `arithOK_of_split`, `kernelSpecs_of_split`, `mvIvOK_of`.
- **`L22d.arith_tables (E) : TabOK E`** (`L22d/Tab.lean`): `_tablesDot`'s stores are `twDot` (`L22d/Tw.lean`,
  generated and checked against L21d/PTd.lean and the Solidity `_TW_DOT` hex).
- **`L22d.arith_fwd (E) : FwOK E`** (`L22d/Fwd.lean`): what `nttFwMontPackedDotTb` (L21d's `fwOut`) leaves at d is the
  lane split of `transformN false (f mod q)` (Noble's NTT), entries < q. Route: the pieces of L21d (fw1Next/fw1Last,
  fw2Body) as programs (`L22d/Prog.lean`, `L22d/Link.lean`: read-through + `runT` closed terms, no symbolic run of
  the interpreter); an abstract word interpreter over the KS forward domain (`L22d/Abs.lean`: lanes, Q0.64
  extractions, constant folding, dot products, `arunW_sound`; `L22d/Out.lean`: `linOK_sound`, `outOK_sound`);
  per column / octet kernel checks (`L22d/Chk.lean`, `decide +kernel`, ~30 s): first pass = `gtab 3` with row
  intervals, second pass = dot products of `gtab 6` with keys `kK`/`kU` of `_TW_DOT`, key weights `kapOK`; the last
  two stages from the weights (`dot_fyr`, `kap_tco`, L6e's `fwd_res`/`fy_tco`), `s6_packed`, `ntt_residue_eq`.
- Corollaries: `accRM_of_accR`, `arithOK_of_mvIv (E) : MvIvOK E → ArithOK E`, `kernelSpecs_of_mvIv`.
- **Remains:** `MvIvOK E` (lot L22e). Gate `L22dAxioms.lean` (214 theorems); l0_check block "L22d" (build, axioms,
  sorry/native scan, `python3 tools/l22d_gen.py --check`).

## L22e (ZKNOX_ethdilithium arithmetic, part 2: matvec and inverse NTT)

- **`L22e.arith_matvec`** (`L22e/MvAcc`): `AccRM E mem p v → AccM mem p v`: the memory `mvMem` leaves (L21d) holds,
  word by word, the first two inverse layers of the row dot product `v` (L19f's `RowSpec`, lanes < 2^64, words < 2^256);
  `arith_matvec_inverse` composes with `inverse_split` (restList fold = `transformE true v`).
- **`L22e.arith_inv`** (`L22e/IvMain`): `TabM mem F → AccM mem row v → (layout) → ∀ k < 256, PhaseLane (lane of
  ivOut E row (F+0xb20) mem at 4n+l) (invScaled (transformN true v) k)`: nttInvPhaseTailTb's two loops (blocks:
  stages 2–4 with `rec` recovery, `IvBlk`; columns: factored phase digits, `IvCol`) and `ivResid_eq` (linear forms
  checked per 32 positions by `decide +kernel`, `IvChk0..7`) against Noble's NTT⁻¹.
- `mvIvOK E : MvIvOK E` (same text as L22d's `MvIvOK`), `arithOK_of`: `(TabR → TabM) → (SplitR → SplitM) → ArithOK E`,
  `kernelSpecs_of`: L21d's `KernelSpecs E` from those two obligations (tables, forward NTT = lot L22d).
- `TabM`/`SplitM`/`AccRM` are textual copies of L22d's `Split.lean` with `L22e.TW` in place of `twDot` (both the
  144-word `_TW_DOT` literal; `tools/l22e_gen.py --check` matches it to the bytecode stores).
- Generators (all `--check` in l0_check): `tools/l22e_{gen,slots,iter,inv,blk,col}.py`.
- **Remains:** `TabR → TabM` and `SplitR → SplitM` (L22d).

## L22f: legacy ZKNOX_dilithium_sstore2 (ML-DSA-44, FIPS 204 with SHAKE, expanded key stored with SSTORE2) — **started, accept path open**

- **What it verifies.** FIPS 204 ML-DSA-44 with SHAKE (not the ETH variant): SHAKE256 written in Solidity
  (`ZKNOX_shake.sol`, Keccak-f[1600] in EVM code, no KECCAK256 opcode in the runtime) for μ, c̃ and SampleInBall
  (`sampleInBallNist`); unpacked core `dilithiumCore1/2` (src/ZKNOX_dilithium_core.sol: Montgomery NTT of
  ZKNOX_NTT_dilithium_mont.sol, plain `nttFw` of ZKNOX_NTT_dilithium.sol for c, `useHintDilithium`), on the expanded
  key that setKey stores with SSTORE2 (`abi.encode(abi.encode(Â), tr, abi.encode(NTT(t1·2^d)))`, the blob layout
  of ZKNOX_ethdilithium, Â/tr computed with SHAKE). Shares no kernel with the proved contracts (generic: packed core
  + Verity/f1600 helper; eth: dot/packed core + KECCAK256 PRNG); shares setKey (same Solidity, same memory layout),
  the SSTORE2 init code, the blob layout and the Evm6 frame model with ZKNOX_ethdilithium.
- **Pinned.** `tests/legacy` (runtime 23073 bytes, 12 sources in SOURCES.sha256), `tools/l22f_pin.sh` (solc 0.8.30
  via-ir, runs 1e6, osaka: byte for byte); `tools/l22f_deploy.py` (pyrevm): 24 noble KAT vectors + 3 of the
  32-byte entry answer as the KAT says, 15 FIPS-blob vectors and 31 pythonref calls agree with pythonref; and
  `legreplay` (L22f/Replay.lean): 51 lines, Lean `keyBlob` of the SHAKE expansion = the stored blob, and nist-lean's
  `FIPS204.Verify .l44` = the **deployed contract's answer** (accepts, rejects, ctx > 255).
- **Proved** (`L22fAxioms.lean`, 219 theorems; generator `tools/l22f_gen.py --check`): image and JUMPDESTs
  (`legJD_*`, `chain_all`); `short_reverts`, `badsel_reverts`; `verify3_badsig`, `verify3_badpk` (both return
  0xffffffff‖0^28: unlike ethdilithium, a bad key length does not revert); the context entry's ABI decoding of four
  `bytes memory` arguments with the free pointer symbolic (`dec_call`, `verify4_args`: pc 0 → 792), then
  `verify4_badsig`, `verify4_badpk` (revert; hypothesis `E.cdsize < 2^32`); spec `legVerify` = `FIPS204.Verdict .l44`,
  `legacy_spec` (= `coreNoble` at SHAKE on the expanded key), `verify3_badsig_spec`, `verify4_badsig_spec`,
  `ctx_spec`, `KeyReg`; deployment `deploy_returns`/`deploy_exists`; `setKey_run` (Evm6, CREATE of `sstore2Init`);
  world forms `lcode_world`, `deployed_code`, `setKey_world`, `setKey_then_keyReg`, `verify{3,4}_badsig_world`;
  witnesses `L22f.W.*`.
- **Remains** (see /mnt/project-files/l22f/REPORT.md): the key read (`SSTORE2.read` + `abi.decode` of
  (bytes,bytes,bytes) from memory + nested `uint256[][][]`/`uint256[][]` decode loops) and so the ctx > 255 revert;
  the accept path (unpackH/unpackZ, z-norm loop, Solidity SHAKE/Keccak-f, sampleInBallNist, nttFw, expandVec/expandMat,
  Montgomery NTT, matVecProductDilithium, vecSubMulMod, nttInv, useHintDilithium, final compare); verify3's key read.

## L23a: the SHAKE helper actually deployed on the devnet, f1600_65.hex "V20" — **proved**

- **What.** HegotaDevnet's `DeployMldsaMain.s.sol` deploys ZKNOX_dilithium65 with the helper f1600_65.hex "V20"
  (`tests/l23a/f1600_65_v20.hex`, 17,286 bytes, keccak 0xae0a741a…0becac11; = the devnet's `bin/f1600_65.hex` = the
  output of the main checkout's `pythonref/gen_f1600_65.py`, checked by `tools/l23a_gen.py --artifacts`), not
  f1600_170.hex (`L12f.img170`) on which L12f..L21e were stated. V20 is the KS helper of L2..L2d (17,175 bytes) with
  another dispatch (EQ tests 98/1088/64/832/48/32, LT 104), other memory slots of the first-block legs, its own
  output stores, SHORT48 through R0, and the same 24 rounds byte for byte (rounds at 1000..12370 instead of 1026..12397).
- **Helper (L23a/H, namespace `MLDSA.KS.Helper.V`).** `tools/l23a_gen.py` (image + pieces), `tools/l23a_port.py`
  (the 60 L2..L2d check/proof modules with V20's places), `tools/L23aGenFrames.lean` (frame templates), hand-written
  `U/Hand.lean` (dispatch), `S/Short.lean`, `Main.lean`. Proved: `helper_raw` (|I| = 800: Keccak-f[1600]),
  `helper_short` (|I| < 136), `helper_shake_all` (every |I| ≠ 800: SHAKE256), **`helperSpec170_v20 :
  L12g.HelperSpec170 imgV20`**, `helperV20_spec` / `helperV20_world` (L12f's `Helper170Spec`).
- **Verifier with V20 (L23a/V, `tools/l23a_vport.py`).** The 93 declarations of L12h..L12j, L20c, L19a, L21e that
  depend on the helper image, copied with `img170` → `imgV20` into `L23a.<N>V` (proofs verbatim):
  `L23a.L12jV.verifierCallV65`, `wire_frontend65_nist/_sound`, `L23a.L20cV.verifierCtx65(_fips)`, the L19a/L21e 65
  headlines (`L23a.L19aV.*_V`, `L23a.L21eV.*_W`, `*_closed`), closed witnesses.
- **Deployment with V20 (L23a/Dep, `tools/l23a_dep.py`).** The constructor's code-hash chain takes V20's branch: the
  symbolic run (28,331 steps) and its jump targets regenerated by L19c's own tools with V20; `L23a.Dep.V65.*`
  (`verifierCallV65_deployed`, `verifierModel65_of_deploys`, `hyps65_nonvacuous`), `L23a.L21eV.*_deployed(_closed)`.
- **Headlines** `L23a/Final.lean`: `helperSpec_v20`, `verifierCallV65_v20(_closed)`, `verifierCtx65_v20(_closed)`,
  `wire_frontend65_v20_explicit_closed`, `verifierCallV65_v20_deployed`, `wire_frontend65_v20_deployed_closed`.
  `L23aAxioms.lean`: 111 theorems, propext/Classical.choice/Quot.sound only.

## L23b: the bytecode deployed on HegotaDevnet (a5d1ca3) — DFQ65G3 behind the EIP-1167 proxy, metadata independence
- **Headline** `L23b.dfq65g3_proxy_correct(_ctx)`: DFQ65G3 created from the devnet's init code (DFQ65G3.bin ++ tag,
  `Tagged._createBig`; `deployT_returns`: the constructor never reads the tag), a 45-byte EIP-1167 proxy to it
  (`proxyU`, run in Evm7 = Evm5 + DELEGATECALL) whose storage registers the key (slot 0 = root slab): the
  transaction that calls the proxy returns the success word ⇒ FIPS 204 / Anthropic accept; FIPS 204 accepts ⇒ it
  returns the success word or leaves the model (`WOutP`). Proxy: `proxy_wret` (returns B ⇔ delegated frame returns B,
  verbatim), `proxy_rev`. Delegated frame `frameD` (implementation code, proxy address and storage); `rtG3_noDelegate`.
  Closed witness `dfq65g3_proxy_nonvacuous_closed` (ACVP key, tag "ZKNOXHegotaPocv24", proxy ≠ implementation).
- **Metadata independence**: `runN4_withCode`/`runN5w_withCode` (generic, `Sealed`); `verifierModel65S_of_meta`,
  `verifierCallV65_meta` (ZKNOX_dilithium65, any metadata from 5234, any helper code), `wire_frontend65_{nist,sound}_meta`
  (ZKNOX_mldsa_wire, from 14781). Devnet runtimes pinned in tests/l23b (`tools/l23b_gen.py --check`: equal to the proved
  images below the metadata, 31/32 differing bytes all in the CBOR hash, no 0x5b).
- **Not covered** (REPORT /mnt/project-files/l23b/REPORT.md): the devnet's V22 ZKNOX_dilithium65 uses helper
  f1600_65 (V20), not `img170`; the tagged constructors of ZKNOX_dilithium65 / ZKNOX_mldsa_wire; the slab_7913 front
  end and the proxy's init code (slot 0 = root is a hypothesis, `KeyRegG`).

## L23c: ZKNOX_ethdilithium, L22a's `HintRun` (`_parseHintCalldata44`, pc 4425 → 3500) — **closed**

- **`L23c.hintRun (E : Env3) : L22a.HintRun E`** (`L23c/Hint.lean`), for every frame, no extra hypothesis (no `cdz`):
  the parser allocates the masks at the free pointer M (free pointer M+128, nothing written in [96, M)), answers
  ok = 0 iff `hintsNoble .l44 (indices sig) (counts sig) = none` (HintBitUnpack's failures: counts not monotone or
  above ω = 80, a row not strictly increasing, a nonzero index byte after the last count), and otherwise bit k of
  mask i is h[i][k]. `preDecode_of_zrun : ZRun X.E → PreDecode X`: L22a's `PreDecode` now needs only `ZRun` (L23d).
- Route: generated pieces on stacks of variables (`tools/l23c_gen.py --check`: `L23c/Code`, `Paths`, `Trees`): entry
  with the count test (`hRej`, `hAcc`), the row helper 0x58c3 (fast paths for rows of 1..17, 18..24, 25..32 bytes:
  `rF1..rF3`; rows of 0 or > 32 bytes: `rS`, loop `lB`/`lX`), the three returns `c1..c3` and `c4` (→ 3500).
  `rowRun` (`Row.lean`): the helper returns `orRange cd (j+32-n) n` and err' = 0 ↔ err = 0 ∧ `RowInc`. Word lemmas:
  `errW_zero` (order test = the KS decoder's `XW`, `flags_dec`), `fast_mask`/`bt_padW` (padded word), `counts_test`,
  `pad_test` (L5e `f1_zero44`, `pad_lo44/hi44`, `pad_shl`). `hint_spec` states the run against L5e's `HintAcc44` /
  `rowMask44` on the calldata seen from so+2304 (`cdS`); `L5e.hints44_noble` turns it into `hintsNoble`.
- `cdz` (L22b's finding): the parser zeroes its masks with CALLDATACOPY from CALLDATASIZE (bytes `cd (cdsize+i)`),
  but `HintRun` does not need it: on acceptance the four mask words are overwritten by the rows, on rejection
  nothing is said about them. (`dilithiumCore1DotCalldata` also zeroes a 128-byte array that way at pc 3477, inside
  L22a's proved `front_run`; the masks that `dec_accept` passes on as `hm` are the parser's, at mpP + 128.)
- Gate `L23cAxioms.lean` (131 theorems, ⊆ {propext, Classical.choice, Quot.sound}); l0_check block "L23c".

## L23d (wave 30): ZKNOX_ethdilithium `_unpackZRotCalldata` (ZRun) and the composition

- **Proved** (`L23dAxioms.lean`, 29 theorems, propext/Quot.sound/Classical.choice only; generator
  `tools/l23d_gen.py --check`): `L23d.zRun : ZRun E` for every `Env3` (L22a's obligation, pc 3508 → 2753): the
  bytecode pieces (L23d/PZ.lean, generated) of the entry, `unpack` (loop head, iteration, last iteration, 9-byte
  tail) and the three return blocks; the word-level bit unpacking by symbolic bit cells (L23d/Bits, Win, WinSpec:
  calldata byte-swap masks, MULMOD by sparse constants modulo 2^256−1 = sums of rotations with end-around carry,
  `decide +kernel` on 256-cell lists only), the lazy lanes `q + 2^17 − field` (Sub/Check: `zq_lanes`) and the norm
  test (`win_bad`/`tail_bad`: MASK bits clear ⇔ 79 ≤ field ≤ 262065 = `zGoodNoble .l44`); `unpack_run`,
  `fieldAt_fields` (fields of `fields .l44 (sigAt E so)`), `goodN_iff`.
- `L23d.arithOK : L21d.ArithOK E` for every E (L22d `arith_tables`/`arith_fwd` + L22e `arithOK_of`; `TW_eq :
  L22e.TW = L22d.twDot` by `decide`).
- `KeyWords` (pointer words of the zero-copy key at pk = 0x5ca0) from L22a's `dTab`, carried by copies of
  `front_run`/`dec_accept` (`front_runX`, `dec_acceptX`) and L22b's `sample_run` frame: `Core2Lo`, `KeyContig`.
- `preSpecXK_of X cdz H : PreSpecXK X` (L22c's `PreSpecX` + `cdsize < 2^30` + `KeyLt key`);
  **`ethVerify_correct_of_hint`** (frame form: ECode, keccak < 2^256, cdz, HintRun, EAbi4 with |sig| = 2420 and
  |handle| = 20, cdsize < 2^30, KeyCode, KeyLt, |pk| = 1312, expandNoble = some key, FIPS204.Enough) and
  **`ethVerify_world_of_hint`** (deployed contract in L15's world; `cdz` derived: `cdz_frame6`).
- **Remains**: L22a's `HintRun` (`_parseHintCalldata44`), lot L23c.

## ZKNOX_ethdilithium closed (L23e)

`L23e.ethVerify_correct` (frame form) and `L23e.ethVerify_world` (deployed contract, L15 world): for a well-formed
`verify(bytes,bytes,bytes,bytes)` call (2420-byte signature, 20-byte key handle whose account holds `0x00 ‖ keyBlob key`
for the reduced key expanded from pk, calldata below 2^30 bytes, Keccak budget `FIPS204.Enough`), every verdict b of
`EthMLDSA.Verify` (FIPS 204 at the Keccak-PRNG XOF, ctx ≤ 255) is returned as the ABI word of b; for ctx > 255 the call
reverts and there is no verdict. They are L23d's theorems with L23c's `hintRun` for the last hypothesis. No closed
joint witness yet (an accepting witness would need the verifier run in the kernel); each component has its own.

## X4, W4: the wire front end with the four-way helper (`ZKNOX_mldsa_wire4x`), ML-DSA-44, 65 and 87

- **Four-way helpers (`X4`).** `runs_osaka` / `runs_bogota` (`X4/Call`): a frame that runs the bytes of `test/f1600x4.hex`
  (7,764 bytes, loop kernel) or of `test/f1600x4_8024.hex` (22,780 bytes, EIP-8024 kernel) on 25 words holding four
  interleaved states returns the words after Keccak-f[1600] on each state, then the rate of each state in 64-bit
  fields. `X4Perm E h` is the resulting specification of the calls of E to h (`x4Perm_osaka`, `x4Perm_bogota`).
  The kernels alone: `kernL{0,160}_run`, `kernR{0,160}_run`.
- **Bytecode of the front end (`W4/Image`, `W4/Base`).** Pinned runtime of `tests/wire4x` (22,042 bytes, solc 0.8.30, see
  `tests/wire4x/SOURCE`; `tools/wire4x_pin.sh` compiles again and compares). `W4Code E K`: the frame runs it with the
  immutables K (three verifiers, their Keccak helpers, the four-way helper).
- **Model of the format (`W4/Model`).** `Wire4x.encode` / `decode` / `expand`: the format of `Wire` with the block counts
  in front of the polynomials of A. `decode_encode`: every valid transport of a key decodes to that key.
- **Stages.** Derivation of the polynomials by groups of at most four, with one squeeze of the four-way helper per block
  or the Keccak helper for a single one (`Lanes`, `Collect`, `CollectRun`, `Group*`, `Entry`); the loop over A (`ALoop`);
  t1 from 23-bit fields (`Entry.t0Loop`) or through the forward transform (`N/Ntt.nttLoop`); the whole `_expand`
  (`Whole.wholeRun`), for a symbolic level, form of t1 and mask.
- **Run (`W4/Verify`).** `runs4`: on every wire key that the model decodes to a key K of level p, `verify` hashes
  `serialize K`, calls the verifier of level p with the canonical calldata of `verify(serialize K, digest, sig)` and ends as
  `frontOut` says on its answer. `W4/ExpandKey.expandKey4`: `expandKey` returns the ABI encoding of the expanded key.
- **Headlines (`W4/Final`), one pair per level L:** `wire4_L_nist`: for every valid transport of a public key,
  **the call returns the magic value and the hash of the expanded key ⇔ `FIPS204.Verify` accepts**. `wire4_L_sound`: on
  every wire key that the model decodes, an accepting run gives FIPS 204 accept or a keccak256 collision. The verifier
  is the world model of the proved generic verifier, the Keccak helper the bytes of f1600_170.hex, the four-way helper
  the bytes of one of the two hex files (`X4Helper`; also the front end built without four-way helper, immutable 0).
- **Deployed forms (`W4/Deploy`):** `wire4_L_{nist,sound}_deployed`, on L19c's deployment of the generic verifier and its
  helper, the four-way helper being the code of its account.
- **Closed forms (`W4/Closed`):** on the ACVP keys, with each of the two four-way helpers and every transport whose derived
  polynomials take one block: `wire4_L_closed`, `_sound_closed`, `_rejects` (the empty signature is not accepted).
- **Remains:** the constructor of the front end (`W4Code` is a hypothesis); the revert on a wire key that the model does
  not decode (soundness takes the decoding as a hypothesis, as for `ZKNOX_mldsa_wire`); gas and the 1024-word stack limit.
- Generators `tools/x4_gen.py`, `tools/x4w_gen.py`, `tools/x4w_ntt.py` (`--check`); gates `X4Axioms.lean` (185 theorems) and
  `W4Axioms.lean` (752 theorems); l0_check blocks "X4" and "W4".

## H4: the preloaded-key verifiers with a hinted SHAKE256, ML-DSA-44, 65 and 87

Contracts of `bench/key-specific/hinted`: DFQ44X2H, DFQ65X2H, DFQ87X2H (Osaka), DFS44G3H, DFQ65G3H, DFQ87G3H (Bogota), with their
helpers helper65x, helper87x, helper65g, helper87g. The caller appends 600 bytes to the signature: three intermediate states of
the last SHAKE256 of the verification.

- **Final theorems (`H4/World{44X2,65X2,87X2,44G3,65G3,87G3}`).** `world_iff`: in a frame that holds the bytes of the runtime, on the
  calldata of `verify(bytes,bytes32,bytes)`, **the call returns the success word ⇔ the signature has the right length,
  `FIPS204.Verdict` accepts its first 2,420 / 3,309 / 4,627 bytes, and the last 600 bytes are the hint of that signature
  (`HintFor`)**. `world_sound`: what the contract accepts, FIPS 204 accepts, whatever the 600 bytes are.
- **Honest hint (`H4/Honest`, `honest_exists` in `H4/Z*`).** A signature that FIPS 204 accepts has a hint of 600 bytes, and only one.
- **Intermediate states (`H4/HintStates`).** If each call of the four-way permutation maps a claimed state to the next claimed one,
  all the claimed states are the ones of the sponge (`hintStates65`, `hintStates87`). The permutation is any function: nothing is
  assumed on Keccak.
- **Four-way permutation (`X4`).** The loop kernel (Osaka) and the EIP-8024 kernel (Bogota) apply Keccak-f[1600] to the four
  interleaved states: `kernL{0,160}_run`, `kernR{0,160}_run`.
- **Helpers (`H4/Run65x`, `Run87x`, `Run65g`, `Run87g`).** From the bytes of the four files `generated/helper*.hex`: the hinted
  route answers the last block of SHAKE256 when the hint is right, and otherwise an answer that the contract refuses. The ordinary routes: `H4/Old65x`
  (SHAKE256 and the permutation of helper65x) and `H4/Raw87x` (the permutation of helper87x).
- **Runtimes (`H4/V*`, `H4/Sim*`).** A runtime with a hint is the proved runtime (L5j, L14c, L16, L18, MLDSA/KS) with its last hash
  replaced and the rest moved. `H4/Sim` is a checker, proved sound in `H4/SimT`, of a lockstep execution of two codes; the files `H4/V*`
  are the certificates, checked by the kernel. `H4/Self*G3`: the calls of a Bogota contract to itself.
- **What `World*` assumes.** The frame holds the runtime with the values that the deployment writes; a STATICCALL to the helper, to
  the contract or to the terminal kernel returns what their code returns; the key contracts answer as the compiled key. No field
  states a property of SHAKE256 or of Keccak.
- **Closed world (`H4/Wit*`).** `world_exists`: for every public key, message and signature these hypotheses hold together.
  `accepts`: in that world, a signature that FIPS 204 accepts is accepted with some 600 bytes behind it.
- **Remains:** the entry `verify(bytes,bytes,bytes,bytes)` with a context (transcripts of 128 bytes and more go through their own
  sponge first); the constructors, and the registration of the key (the key contracts are those of the proved layouts); gas and the 1,024-word stack limit.
- Generators `tools/x4_gen.py`, `tools/h4_gen.py`, `tools/h4_sim_gen.py` (`--check`); gate `H4Axioms.lean` (1,620 theorems);
  l0_check block "H4".
