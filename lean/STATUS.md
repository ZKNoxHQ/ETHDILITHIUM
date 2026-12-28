# Status of the formal verification (unified project, Lean 4.36.0; L10, updated by L3c, 2026-12-25)

**References.**
- **FIPS 204:** nist-lean 2.0.0's transcription `MLDSA.FIPS204.Verify` / `Verdict` (`MLDSA/Fips204.lean`), with unbounded SHAKE.
- **Anthropic:** Anthropic's `Standards.Fips204.ML_DSA.Verify` (notes 000014, `vendor/standards`), through `L7.AVerify`.
- **Noble:** the model of noble-post-quantum, `verifyNoble` (`MLDSA/Verify.lean`). It equals FIPS 204 at the budgets where FIPS 204 ends (`fips_eq_noble`, `noble_of_verify`).
- **L7 link:** `L7.verdict_iff` proves FIPS 204 ⇔ Anthropic for every level and |ctx| ≤ 255. For |ctx| > 255, nist-lean returns ⊥ and Anthropic returns `false` (`L7.ctx_long`).

**Gates.** Every theorem gated in `*Axioms.lean` uses at most `propext`, `Classical.choice` and `Quot.sound`. None uses sorry or native_decide, and MLDSAVerity uses no bv_decide. Statements that are vacuous are listed in `VACUOUS.md` and marked `@[deprecated]`; the unsatisfiability of each hypothesis set is proved in Lean (L9 for `deployed4` and `VerifierCall`, L13 for `code`, `code2`, `code3` and `deployed5`).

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
- **Remains:** DFQ87G2 (host bytes differ from G3; L18b has no G2 host theory; only `L18f.T.tailSpec87G2S_env` is done).

## DFQ44X2/G2 and DFQ87X2/G2 (ML-DSA-44 / 87): slab part only

L5 proves the terminal (forward-NTT output → Z records) and the slab key contracts (→ Noble's two lazy inverse layers of A·ẑ − t1·ĉ), chained (`S44/S87.slab_terminal`), on the artifact bytes.

**Remains:**
- the 44/87 inverse kernels;
- hosts;
- decoders and hint stages;
- the composition up to FIPS 204.

## Wire front end `ZKNOX_mldsa_wire` (pinned solc 0.8.30 bytecode; 44/65/87)

**Proved.**
- **`expandKey{44,65,87}_explicit` / `_fips` (L6):** expandKey of an explicit wire key returns `serialize key` of the FIPS 204 key.
- **Verify front end (L6b, repaired by L9):** `L9.wire_frontend{44,65,87}_nistB` / `_soundB`. The bytecode accepts ⇔ FIPS 204 `Verify` accepts, for explicit keys. The verifier is the hypothesis `VerifierCallB`, and KECCAK256 is abstract: the soundness forms allow an explicit collision disjunct.
- **Reject paths (L6b).**
- **Derived blocks, `setKey` (L6c, L6d) and mode 1 (L6f):** `expandKey` and `setKey` for every valid transport. `verify` (`wire_frontend{44,65,87}_nistD` / `_nistP` / `_mode1_nist`) takes the verifier as the hypothesis `VerifierCallB`.
- **Explicit keys with the generic verifier as bytecode:** `L17e.wire_frontend44_nist`, `L12j.wire_frontend65_nist`, `L17g.wire_frontend87_nist` and their `_sound` forms replace that hypothesis by the world model of the generic verifier (next section).

**Remains:**
- the `verify` theorems of derived blocks and mode 1 on `VerifierCallV`: `VerifierCallB` asks more than the generic contracts give (`L12g/Budget.lean`, and `KeyBound` in `L12b/Canon.lean`);
- the constructor.

## Generic verifiers `ZKNOX_dilithium`, `ZKNOX_dilithium65`, `ZKNOX_dilithium87` (pinned solc 0.8.30 bytecode)

**Proved.** `L17e.verifierCallV44`, `L12j.verifierCallV65`, `L17g.verifierCallV87`: `verify(bytes,bytes32,bytes)` returns the answer of `walletCall` for every blob with key fields below 2^23 (`KeyBound`), whenever `walletCall` has an answer at its SHAKE budget. The hypothesis is the world model `VerifierModel{44,65,87}S`: installed runtime, two kernels and the helper `f1600_170.hex`. Closed witnesses: `verifierCallV{44,65,87}_closed`.

**Remains:** the constructors and the entry with a context.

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
2. 87: the composition from the slabs to FIPS 204 — done for DFQ87X2 by L5k/L14b/L14c (for DFQ44X2 by L5j/L5h/L14a); the G2 variants (slab part only) remain.
3. Wire: `verify` for derived blocks and mode 1 on `VerifierCallV` (see "Wire front end").
4. A Lean proof of the 2^256 + 800 unsatisfiability of the L2/L2b/L2c/L9 statements listed in `VACUOUS.md`.
5. (Done by L15, see "World-level corollaries" above: `Installed`, `RunsCode`, `CallModelD`/`CallModelG`, `ExtCodeOf`, `ExtSizeOf`, `hcdz`, `hhash`, `hH`, `hhuge`, `D`, `hret` are derived from a creation transaction in a world model. What stays: keccak facts, the init code, `Deployed`, `CodeKept`, `KeyReg`, the ABI; completeness holds up to `WOut`.)
