# Vacuous statements (L10, mechanized by L13)

The theorems below have hypothesis sets that no environment satisfies. They therefore prove nothing,
whatever their conclusion says. Do not cite them.

Each one is marked `@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]` in its
source file. Its statement is unchanged.

| Theorem (file) | Lot | Why it is vacuous | Evidence | Use instead |
|---|---|---|---|---|
| `MLDSA.KS.Helper.dfq65x2_verify_nist_code` (`MLDSA/KS/Helper/Main.lean`) | L2 | The unbounded `HelperCall.ret` and `HostEnv.shake`/`shakeLen` conflict on an input K with \|K\| = 2^256 + 800. The dispatch computes 800 − cdsize mod 2^256 = 0 and takes the 800-byte path, which ends with `RETURN(0, CALLDATASIZE)` and returns 2^256 + 800 bytes. `HostEnv` requires 136. | **proved**: `L13.dfq65x2_verify_nist_code_unsat` (its binders ⇒ `False`); core: `L13.code_core_unsat` / `L13.hostEnv_helperCall_unsat` (`HelperCall` + `HostEnv` for any `H` of 136 bytes) | `L10.dfq65x2_correct` |
| `dfq65x2_verify_nist_code2`, `dfq65x2_verify_ctx_nist_code2` (`Helper/S/Main2.lean`) | L2b | `HelperCallS` + `hrest`: same conflict. Before L9's fix, the field `term` was also unsatisfiable. | **proved**: `L13.dfq65x2_verify_nist_code2_unsat`, `L13.dfq65x2_verify_ctx_nist_code2_unsat`; core: `L13.code2_core_unsat` (`HelperCall` + `hrest`). The old `term` is refuted by `L9.oldTerm_unsat` | `L10.dfq65x2_correct(_ctx)` |
| `dfq65x2_verify_nist_code3`, `dfq65x2_verify_ctx_nist_code3` (`Helper/T/Main3.lean`) | L2c | `HelperCallS` + `hlong`: same conflict | **proved**: `L13.dfq65x2_verify_nist_code3_unsat`, `L13.dfq65x2_verify_ctx_nist_code3_unsat`; core: `L13.code3_core_unsat` (`HelperCall` + `hlong`) | `L10.dfq65x2_correct(_ctx)` |
| `MLDSA.KS.Deploy.dfq65x2_verify_nist_deployed4` (`Deploy/HelperW.lean`) | L3b | `CtorCtx.kec` (keccak values are below 2^256) and `KecCR` (keccak is injective on all lists) contradict each other by pigeonhole | **proved**: `L9.deployed4_hyps_inconsistent` | `L10.dfq65x2_correct` |
| `L9.dfq65x2_verify_nist_deployed5` (`L9/Kec.lean`) | L9 | Its hypotheses fix the helper's code to L2's image (`CRh`, `hk` and `HH`) and include the unbounded `CallModel4` and `HelperRest.shake`/`shakeLen` on every length ≠ 800. That is the same conflict at \|I\| = 2^256 + 800: the frame of the image returns 2^256 + 800 bytes, while `HelperRest` requires `shakeK I` (136 bytes). **New finding of L10.** | **proved**: `L13.dfq65x2_verify_nist_deployed5_unsat`; core: `L13.deployed5_core_unsat` (`CallModel4` + `W helper = helperImg` + `HelperRest` for any `H`), `L13.deployed5_hyps_unsat` (with `HH`, `CRh`, `hk`) | `L10.dfq65x2_correct` (bounded `CallModelD.helper` + `hhuge`) |
| `verify44_model`, `wire_frontend44_nist`, `wire_frontend44_sound` (`Wire/Front.lean`); `verify65_model`, `wire_frontend65_{nist,sound}` (`Wire/Verify65.lean`); `verify87_model`, `wire_frontend87_{nist,sound}` (`Wire/Verify87.lean`) | L6b | `VerifierCall.spec` quantifies over all blobs and signatures. `verifyInput` writes the lengths modulo 2^256, so two inputs collide and require two different replies. | **proved**: `L9.verifierCall_unsat` | `L9.verify{44,65,87}_modelB`, `L9.wire_frontend{44,65,87}_{nist,sound}B` (`VerifierCallB`, witnessed by `L9.verifierCallB_nonvacuous`) |

## Not vacuous (checked)

- **`dfq65x2_verify_nist_deployed` (L3).** It was vacuous because of the auto-bound `termImage`. L9 fixed the field, and `L9.runtimeRest_nonvacuous` witnesses it.
- **`dfq65x2_verify_nist_deployed2/3` (L3b).** The helper's code is not fixed, so a code whose frames never return satisfies the unbounded `CallModel` at the helper. This is argued, not built in Lean.
- **`dfq65x2_verify_nist_code4` and its ctx form (L2d).** `HelperCallB` + `hhuge` is witnessed by `helperCallB_nonvacuous`. `HostEnvC` is witnessed by `L9.hostEnvC_nonvacuous`.
- **The L1b/L1c family (`dfq65x2_verify_iff…`).** Witnessed by `L9.dfq65x2_env_nonvacuous`. Its `HostEnv … shakeK …` is satisfiable, but the helper's code does not give it on inputs with entries ≥ 256. The code gives `HostEnv … shakeH …`, which L10 uses.
- **`L10.dfq65x2_correct` / `_ctx`.** Witnessed by `L10.dfq65x2_correct_nonvacuous` / `_ctx_nonvacuous` for any key with `hkey`, and with `hkey` itself by `L11.dfq65x2_correct(_ctx)_nonvacuous_closed` (ACVP pk, ExpandA in the kernel). Likewise `L3c.dfq65g{2,3}_correct_deployed(_ctx)` by `L11.dfq65g{2,3}_correct_deployed(_ctx)_nonvacuous_closed`.

- **L16m (`Env4`, `HMem`, `Link800`).** `Env4` is witnessed by `L16m.W.env4_nonvacuous` (deployed DFS44G3 in the L16k/L16l world); `Link800` by `L16m.link800_hS` (the helper of the code); `HMem` by `L16m.hmem4` / `hmem800` / `hmem3` (the host memories of the code), used inside `dfs44g3(c)_correct_ctx_closed`, whose full hypothesis set is witnessed by `L16m.W.dfs44g3(c)_ctx_closed_nonvacuous` (ACVP key, ctx calldata `cdB44`).

## How the vacuity is proved (L13)

`L13/Huge.lean`: `L13.helper_huge` runs L2's helper image on `Kh`, 2^256 + 800 zero bytes, under the unbounded
`HelperCall` (or `CallModel4` with the image), and gets a return of 2^256 + 800 bytes:
- 0 → 254 and 347 → 1026: L2's entry pieces rerun with the calldata size left open (`L13.entryN_ok`, `decide +kernel`);
- 254 → 347, the dispatch, by hand (`L13.dispatch_huge`): the size is not 98, 48, 64 or 32, not below 104, the mask of
  `0x340 − size` is 2^256 − 32 ≠ 0, and `0x320 − size` = 0 mod 2^256, so the 800-byte branch is taken;
- 1026 → 12397, L2's `rounds_run` (it does not read the size);
- 12397 → 12739, L2's exit pieces without the final `CALLDATASIZE; PUSH0` (`L13.exitN_ok`), then
  `CALLDATASIZE; PUSH0; RETURN` = `RETURN(0, 2^256 + 800)`.
`L13.huge_conflict136`: no hypothesis can then make the helper answer 136 bytes on `Kh`. Each
`L13.dfq65x2_verify_*_unsat` has exactly the binders of its deprecated theorem with conclusion `False`; `L13/Match.lean`
checks this (type equality up to alpha-equivalence) when it is built.

## Also unsatisfiable (not a deprecated theorem)

- **`L13.callModel4_hhuge_unsat`:** L3b's `CallModel4`, `W helper = helperImg` and L10's `hhuge` cannot hold together.
  So `L10.CallModelD.of_world` cannot be used to obtain the hypotheses of `L10.dfq65x2_correct` from L3b's world model.
  `CallModelD` has to be assumed directly, as the headline does, and `L10.dfq65x2_correct_nonvacuous` builds it without
  `CallModel4`. The headline itself is not affected.
- **`L18f.hostEnv87G3_vacuous`:** L18b's `HostEnv87G3` with T = helper (as in the deployed DFQ87G3, where the host,
  helper, forward kernel and terminal are all the same account) is unsatisfiable: `term` fixes the answer on every
  8192-byte input to the 8192-byte terminal image, while `helper` (L16i `HelperCallM`) fixes the answer on the marked
  8192-byte input MARK‖0^8160 to 136 bytes. L18b's / L18e's headlines on `HostEnv87G3` (`dfq87g3_verify_iff_full`,
  `_fullR`, `_ctx`, `_sel`, ...) are therefore vacuous for the deployment. Use L18f's `HostEnv87G3S` (terminal only on
  selectors < 256, which is what the dispatch routes there) and the copies `L18f.E.dfq87g3_verify_iff_fullRS` etc.;
  `L18f.W.hostEnvS_nonvacuous` witnesses it on the ACVP 87 key.

## Replacements: non-vacuity (checked by L13)

| Replacement | Witness | Coverage |
|---|---|---|
| `L10.dfq65x2_correct`, `_ctx` | `L10.dfq65x2_correct(_ctx)_nonvacuous`; `L11.dfq65x2_correct(_ctx)_nonvacuous_closed` | all hypotheses jointly, `hkey`/`hpk` included; `L11.dfq65x2_correct(_ctx)_fires` applies the theorem to the witness |
| `L3c.dfq65g{2,3}_correct_deployed(_ctx)` | `L11.dfq65g{2,3}_correct_deployed(_ctx)_nonvacuous_closed` | all hypotheses jointly |
| `L9.verify{44,65,87}_modelB`, `L9.wire_frontend{44,65,87}_{nist,sound}B` | `L9.verifierCallB_nonvacuous` | `VerifierCallB` alone, in any frame (it overrides only `call`). The joint set (`WireCode` on the code, `VerifyCall` on the calldata, `hk256` on `keccak`, `hk`/`hpk` on the key) is argued, not built: the hypotheses constrain disjoint fields of the frame (L9 REPORT rows 10 and 13) |

## Scan of all hypothesis structures (L13, `l0_check.sh` step 2c)

`#l13scan` (`L13/Scan.lean`, run by `L13Scan.lean`) covers every Prop structure and Prop definition of the loaded
libraries (247 constants; L3c, L5f and L11 were reviewed by hand because they were not built for the scan).
- **Implicit binders:** 6, all written explicitly (`{M : Type}` in `Deploy.Halted`/`Reach`, `{p} {tail}` in
  `Response.valid`/`checkWord`). No auto-bound implicit.
- **Unbounded `Env.call` fields** (a statement on every input list with no upper bound on its length): 34, reviewed in
  L13's REPORT. Two kinds:
  - run-determined (the answer is whatever a frame of the code returns): `HelperCall.ret`, `CallModel(4).frame`,
    `CallModel.straight`, `CallModelD.straight/self`, `SelfCall*.ret`, `SelfCallG4.ret4`;
  - spec-fixed (the answer is a given function): `HostEnv*.shake`, `HelperRest.shake`, `KeyHelperRest.shake`,
    `RuntimeRest.shake`, and `term`/`slab` (answers of T and the key contracts given by `runCode`).
  A hypothesis set is vacuous when both kinds constrain the same account on inputs of 2^256 bytes or more and the code
  is fixed. The only such sets are the rows above and `callModel4_hhuge_unsat`. Everywhere else, either the code is
  not fixed (`deployed2/3`, `SelfCallG` frames whose code past the dispatcher is free) or a Lean witness exists.
  Step 2c fails on any new implicit binder or unreviewed unbounded field.
