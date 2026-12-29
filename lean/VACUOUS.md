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

## L19b (appended block)

New hypothesis structures / Props: `L19b.VerifierCtxV` (witness `L19b.verifierCtxV_witness`, every level),
`L19b.C44.CtxAccept44`, `L19b.C65.CtxAccept65`, `L19b.C87.CtxAccept87` (witnesses `L19b.ctxAccept{44,65,87}_closed`,
all in the reference world `L19b.envCtx` whose calls answer `ansCtx`, well defined by `L19b.vc_inj`). The witnesses
show satisfiability of each hypothesis alone, not jointly with `VerifierModel{44,65,87}S`; `CtxAccept` is the
unproved accept path, not a derived fact. All quantifications are over arguments of fewer than 2^32 bytes (no
unbounded call field).

## L19c (wave 26): hypotheses of the deployment of the generic verifiers

| Hypothesis | Witness | Coverage |
|---|---|---|
| `L19c.V{44,65,87}.Kec`, `L19c.KFresh`, `L19c.DeployedX`, `(w0 hp).code = img170`, `hp < 2^160`, `CodeKept` of `verifierModel{44,65,87}_of_deploy` | `L19c.V{44,65,87}.hyps{44,65,87}_nonvacuous` | all jointly: an `Ext` (keccak by input length, creations at 2/3/1), the helper at 5, the creation transaction from the actual symbolic run (`deployedX_exists`) |
| conclusion `VerifierModel{44,65,87}S` in that world | `L19c.V{44,65,87}.verifierModel{44,65,87}_deployed_nonvacuous` | the frame of a transaction in the deployed world |

Note: L15's `Deployed` (L3's creation frame, no BYTE/MSTORE8) of the generic verifiers' init codes is unsatisfiable in
practice: the constructor's frame fails at its first BYTE (observed by the mirror run of `tools/l19c_gen.py`, not
proved in Lean). Use `DeployedX`.

- **L19d (DFQ87G2).** No new vacuity. L19d uses only the corrected forms (`L19d.HostEnv87G2S`, `TailSpec87G2S`: the
  terminal is asked only on selectors < 256), never L18b's `HostEnv87G3` shape. Joint witness: `L19d.W.hostEnvS_nonvacuous`
  (HostEnv87G2S with PermEnv, FwdSpec87G, FwdRaw87G and the self-call code in the closed ACVP 87 world). An L13-style scan
  restricted to `L19d` reports 0 implicit binders and 2 flagged call fields, `HostEnv87G2S.term` (bounded by
  `I.length = 8192`, which the scan does not recognise) and `HostEnv87G2S.slab` (key contracts on all inputs, as in
  `HostEnv87G3S`); both hold in that witness.

## L19f (ZKNOX_ethdilithium): non-vacuity

- `L19f.ECode E` (runtime code in the frame): `ecode_envOf` (any calldata). `EAbi3`/`EAbi4` (ABI layout of the two
  verify entries): `W.abi3a`, `W.abi3b`, `W.abi4a`, `W.abi4b`, each reject theorem applied in `W.*_fires`.
- `EthMLDSA.Inv` (PRNG state): holds at `flip kec input` with offset 0 (used in `pyRead_stream`).
- `contract_spec` (pk length, ctx bound, `expandNoble` key, `FIPS204.Enough`): `W.contract_spec_fires` (kec = 0,
  budgets 24/2, `decide +kernel`).
- `sstore2_code` / `deploy_returns`: `CreateOK`/`Returns` hypotheses of L3's deployment model; `deploy_exists` runs the
  constructor itself.

## L20b (DFQ44G3 host): non-vacuity

- `HostEnv44G3S` (L18f's corrected form; terminal asked only on 10,240-byte inputs with selector < 256): every field but
  `tail` holds in L19e's closed ACVP-44 witness frame (`W.hostCode_nonvacuous` for `HostCode44G`/`SelfCall44G`); with
  `TailRt44G3`, `W.hostEnvS_nonvacuous` gives the whole structure jointly with `PermEnv`, `FwdSpec44G KC44`,
  `FwdRaw44G KC44` and `KC44` of every self-call frame.
- `TailSpec44G3S` / `TailRt44G3`: the statement of L20a's `tailSpec44G3S_rt` (proved by L20a from the bytes of the tail;
  not imported here). `FwdRaw44G KC44`: `fwdRaw44G3_of`. `RefillSpec44G`: `refillSpec44G_sat` (and `refillSpec44G_of`).
  `MuRun44G` / `Mu800Spec44G`: `mu_ne800_44`, `mu800Spec44G_of`.
- Every other hypothesis of the headlines: `W.dfq44g3_closed_nonvacuous`, `W.dfq44g3_sel_nonvacuous`,
  `W.dfq44g3_world_nonvacuous` (L19e's witnesses); `_fires` theorems apply the headlines on them (given `TR`).

## L20c (context entry of ZKNOX_dilithium65, accept path with P symbolic): non-vacuity

| Hypothesis / Prop | Witness | Coverage |
|---|---|---|
| `VerifierModel65S E v hp hh fw mx L12f.img170` of `L20c.verifierCtx65`, `ctxAccept65`, `verifierCtx65_fips` | `L20c.verifierModel65S_inhabited` (= `L12g.verifierModel65S_nonvacuous`), used in `L20c.verifierCtx65_closed`, `L20c.ctxAccept65_closedS` | the conclusion `VerifierCtxV (worldS img170 v) v .l65` with no hypothesis |
| internal Props `Out`, `OutR`, `Bz`, `AgO` (L20c/Mem), `BytesOn` (L20c/CtxMem), structures `RowsAt` (L20c/Rows), `InvP` (L20c/TailRows) | `L20c.out_nonvacuous`, `outR_nonvacuous`, `bz_nonvacuous`, `agO_nonvacuous`, `bytesOn_nonvacuous`, `rowsAt_nonvacuous`, `invP_nonvacuous` | each is also established along the run in `frame_acceptC` |

No new hypothesis structure on the world: `L19b.C65.CtxAccept65` (L19b's accept-domain hypothesis) is now a theorem
(`L20c.ctxAccept65`) of the world model, in every world, not only in the reference world `envCtx`.

## L20d: hypotheses

- `L20d.Mu800 hp hh fw mx` (the 800-byte transcript path, pc 2216 -> 2419) is a closed statement about the bytecode
  and the installed kernels, in the role of L17e's `ChalStage44` before its proof; it is **not** proved and has no
  witness of truth in L20d (it was the open obligation). **Discharged by L21b:** `L21b.mu800_44 hp hh fw mx :
  L20d.Mu800 hp hh fw mx` for all immutables (see the L21b block below). The conclusions that use it are stated with it as an explicit
  hypothesis (`L20d.ctxAccept44_of`, `L20d.verifierCtx44_mu`, `L20d.verifierCtx44_closed_of_mu800`). Its antecedents
  (`VCode44`, `SubCalls44 … img170`, calldata zero past its end) hold in the frames of `L17e.worldS44`
  (`L17e.vcodeS44`, `L17e.subCalls44_nonvacuous`).
- `L20d.At2004`, `L20d.MxMem`, `L20d.Inv`, `L20d.ZOkS` are memory/contract descriptions produced by the run
  (`frame_accept_ctx` builds each from the frame), not assumptions of a final theorem.

## L20e (ZKNOX_dilithium87 context entry, accept path): non-vacuity

- No new hypothesis in the final statements: `L20e.verifierCtx87_closed` is closed (L17f's witness world
  `worldS87 img170 v`, `L17f.verifierModel87S_nonvacuous`).
- The intermediate structures `ChalMem`, `At3493P`, `TxMem`, `InvP`, `RowCtx`, `TailCtx`, `Tail8` and the clamp
  predicates `L20e.J.Bz`, `L20e.S.B8`/`A8` are all built inside `frame_acceptP` / `frame_accept800` from the memory of
  the actual run (`memC4`, `memT4`), so every one is inhabited on every input of `ctxAccept87`.

## L20f (ZKNOX_ethdilithium, key read / setKey): non-vacuity

- `KeyCode X ptr key`: `keyCode_keyFrame` (frame with the pointer code installed) and `keyCode_world` /
  `setKey_then_keyCode` (from L15 worlds); `W.verify4_ctx_fires` applies `verify4_ctx` with `ECode`, `EAbi4`
  (`W.abi4c`: |pk| = 20, |sig| = 2420, |ctx| = 256) and `KeyCode` all proved on one concrete frame.
- `KAbi E`: `W.kabi` (22468-byte calldata); `W.setKey_fires` applies `setKey_run` with a CREATE answering `(1, [])`.
- `Env6` adds only total functions (no Prop); `frame6` is defined from L15's world.

## L21a (DFQ44G3/DFQ44G2 closed): non-vacuity

- No new hypothesis structure. The only hypothesis of L20b's headlines (`TailRt44G3`) is discharged by L20a's theorem;
  the G2 copy `L21a.G2.TailRt44G2` by `L20a.tailSpec44G2S_rt`. The tail's data premises (`L5.ForwardOutN 5`, the four
  hint masks, terminal, key contract, helper) are produced by the host run itself (`stage_tail44G`), and every field
  of `HostEnv44G{3,2}S` comes from L19e's `Env44G`; `L21a.W.hostEnvS_nonvacuous` / `W2.hostEnvS_nonvacuous` exhibit
  them with no hypothesis on the ACVP-44 witness world, and the `_fires` theorems apply every headline there.

## L21b (ZKNOX_dilithium ML-DSA-44 context entry, the 800-byte path): non-vacuity

- `L20d.Mu800` is no longer an open obligation: `L21b.mu800_44 : ∀ hp hh fw mx, L20d.Mu800 hp hh fw mx` (proved from
  the bytecode pieces of `L20d/PathsT.lean`, L17e's byte reversal at 4321, L20e's clamp `In8`/`B8` and the helper's
  permutation `Helper170Ans.perm`). The conclusions L20d stated under it are now unconditional in the world model:
  `L21b.ctxAccept44`, `L21b.verifierCtx44` (hypothesis `VerifierModel44S … img170` only),
  `L21b.verifierCtx44_closed` (no hypothesis, L17e's witness world `worldS44 img170 v`), `L21b.verifierCtx44_fips`
  and `_fips_closed`.
- No new definition, structure or Prop is introduced by L21b (only theorems); the clamp predicates used
  (`L20e.S.B8`, `In8`) are built in `mu800_44` from the memory of the run (`hB0`), so they are inhabited on every
  input of the 800-byte path. The world-model hypothesis of `verifierCtx44` is inhabited by
  `L17e.verifierModel44S_nonvacuous` (used in `verifierCtx44_closed`).

## L21c (ZKNOX_ethdilithium accept path, part 1): non-vacuity

- `KernelSpecs E` (hypothesis of the final theorems), `Core2Glue X`, `PreSpec X`: not provable inside L21c (they are the
  open obligations / the L21d interface). Evidence that they are satisfiable on the deployed code:
  `tools/l21c_kernels.py` executes the pinned runtime on 18 calls (3 keys × 3 message/ctx pairs × valid / flipped
  signature) and checks at every one of the 14 kernel calls per run the entry stack, preconditions, postconditions
  (`transformN`, `dotNoble`, `PhaseLane` bounds) and frames of `KernelSpecs`, `Core2In` at pc 3984 and `FinState` at
  pc 2887 (w1 = w1Encode(UseHint(h, w')) of the reference), and the returned word; the same 18 runs also pass with
  non-zero initial memory (Core2Run / PreSpec quantify over arbitrary `mem`). Optional in l0_check (`L21C_PYREF`,
  `L21C_PYDEPS`, `L21C_PYTHON`).
- `FinState`, `Core2In`: built at pcs 2887 / 3984 on every one of the runs above; `final_run` has only memory-layout
  hypotheses that the same runs check.

## L21d (ZKNOX_ethdilithium kernel routines): non-vacuity

- `ECode E`: `L19f.ecode_envOf`; `L21d.kernelSpecs_envOf` applies the result to that environment.
- `FwLay`, `MvLay`, `IvLay` are derived inside `kernelSpecsWith` from L21c's hypotheses (bounds, `Disj`), so they
  hold whenever the interface's hypotheses do; `TabR` is inhabited by `_tablesDot`'s own output (`tabR_witness`),
  `SplitR`/`AccR` by the outputs of the forward / matvec routines (the `ntt` / `matvec` fields build them).
- `MvExtra` (added hypothesis): `mvExtra_witness` (concrete row memory `rowMem`); in the contract it is the layout
  of `readPubKeyPacked`'s blob (key polynomials at stride 1056) and the free pointer ≥ 0x80 gives `96 ≤ F`.
- `ArithOK E` is **not proved** (open obligation, an explicit hypothesis of `kernelSpecs`). Argument for its truth:
  it states that the bytecode's inverse transform outputs the phases of NTT⁻¹(v)·256⁻¹ for the accumulator the
  bytecode matvec computes from the bytecode forward transforms; the pinned runtime accepts the valid signatures of
  L19f's pyrevm runs (l19f_deploy.py, 30 verify calls agree with the model), which go through exactly these calls.

## L21e (wire front end: helper, joint witness, deployed forms): non-vacuity

- `FrontHelper E h hc` (new structure): `frontHelper_nonvacuous` (a frame whose callee at h is the helper image) and
  `frontHelper_w` inside the joint witness; `HPerm` (the old `hperm` as a definition): `hperm_nonvacuous`.
- **The joint set of the wire headlines is now built, not argued** (closes the L9 rows 10/13 gap for the
  `VerifierModel{44,65,87}S` forms): `world_hyps` gives `WireCode`, `VerifierModel{44,65,87}S`, `FrontHelper`,
  `VerifyCall`, `hk256`, `hz` on one frame, and `wire_frontend{44,65,87}_*_closed` apply L17e/L12j/L17g's explicit
  headlines and L21e's `_W` headlines (so L19a's `_V` headlines) to it with the key/transport hypotheses discharged on
  the ACVP keys (explicit, partial mask, all derived, mode 1 explicit, mode 1 with a derived polynomial).
- Deployed forms: `wire_frontend{44,65,87}_deployed_closed` (L19c's witness worlds, every hypothesis discharged).

## L22a (PreDecode / PreSpecK): non-vacuity

- `KeyLt` has the witness `keyLt_empty`. For reduced keys it is the exact content of `Core2In.key_lt`, so L22a adds
  nothing there. Without it, L21c's `PreSpec` is unsatisfiable on any frame with a key blob and a decodable signature
  (see STATUS L22a).
- `DecIn`/`SampleIn` (pc 2790), `HintRun`, `ZRun`: argued, not built in Lean. Each field matches a memory fact seen in
  the concrete run of tools/l22a_gen.py (key table at 0x5ca0, mPrime at 0x5d00, masks at P+128, zp at P+256,
  c̃ at zp+0x6540). `dec_accept` derives `SampleIn` from the two obligations and the bytecode segments.
- `PreSample` (L22b) and `PreDecode` are frame properties. Their truth on the pinned runtime is argued in REPORT
  (l22a). No closed witness frame is built.

## L22b (ZKNOX_ethdilithium `sampleInBallKeccakPacked`): non-vacuity

- `sample_run` / `sample_short`: every hypothesis is discharged on one concrete frame (`L22b.W.sample_run_fires`,
  `L22b.W.sample_short_fires`: `L19f.envOf` with empty calldata, so `cdz` holds, Keccak = 0 < 2^256, free pointer 160,
  c̃ = 32 zero bytes at 96; nH = 2 lets SampleIn end, nH = 1 does not).
- The new predicates `CW`, `Lt64`, `Pool`, `TapeOK`, `LFrame` are internal invariants: `sample_pre` builds them from
  the hypotheses of `sample_run` and `loop` preserves them, so they hold on the witness frame above.
- `preSample` uses L22a's `SampleIn` (copied in `L22b/Split.lean`); its satisfiability is L22a's (`PreDecode`
  produces it). `cdz` is satisfied by every EVM frame.

## L22c (glue of dilithiumCore2DotPacked, writePhaseHint44, L21c/L21d join): non-vacuity

- `Core2Lo`, `KeyContig` (new): `core2Lo_keyContig_witness` (a memory `layMem` with both layouts); on the contract,
  `tools/l22c_layout.py` (optional in l0_check, `L22C_LAYOUT=1`) checks both at pc 3984 of the traced valid run.
- `WpRun E` (new): proved from the bytecode (`wpRun`, for every `ECode E`); its premises are satisfiable
  (`wpRun_premises`), so the theorem is not vacuous.
- `KS2 E Tab Split Acc Ex` (new): built from L21c's `KernelSpecsWith` (`ks2_of_l21c`, Ex = True) and L21d's
  (`ks2_of_l21d`, Ex = `MvExtra`), hence from `ArithOK` through `L21d.kernelSpecs`.
- `Core2RunE`, `Core2RunEC` (new): proved (`core2RunE_of_kernels`, `core2RunEC_of_arith`).
- `PreSpecX X` (new, hypothesis of the final theorems): L21c's `PreSpec` (whose non-vacuity L21c argues on its 18
  traced runs) with `Core2Lo ∧ KeyContig` added at pc 3984; both added facts hold on the traced run
  (`tools/l22c_layout.py`). Not proved here (L22a/b's obligation).

## L22d (ArithOK split, tables, forward NTT): non-vacuity

- `TabM` (new Prop): `tabM_witness` (the output of `_tablesDot` from any memory, via `tabR_witness`). `SplitM`:
  `splitM_witness` (zero memory, zero vector). `AccRM`: `accRM_of_accR` from every `AccR` (inhabited per L21d).
- `TabOK E`, `FwOK E` are proved for every E (`arith_tables`, `arith_fwd`), so they add no hypothesis; `MvIvOK E` is
  the only remaining premise (`arithOK_of_mvIv`).
- Internal Props (`RepW`, `RepWL`, `StepOK`, `PW`, `DW`, `LaneOK`) appear only as conclusions or as intermediate facts
  built from the bytecode memory; none is a hypothesis of a delivered theorem.

## L22e (matvec / inverse NTT arithmetic): non-vacuity

- Internal hypothesis structures `MvIn`, `IvIn` and predicates `Wd`, `L4` are discharged inside the proofs: `MvIn`
  from `AccRM` (in `arith_matvec`), `IvIn` from `TabM ∧ AccM` (`ivIn_of`); they add nothing to the public statements.
- `AccM` (new) is a conclusion of `arith_matvec`; `AccRM` follows from L21d's `AccR` (inhabited by the matvec routine's
  own output, L21d) via `accRM_of` under `TabR → TabM`, `SplitR → SplitM`.
- `TabM mem F`: memory holding the `_TW_DOT` words at F (e.g. `fun a => TW.getD ((a-F)/32) 0` laid out by `mstore`) —
  it is exactly what `_tablesDot` writes (L21d `tabR_witness`, L22d's goal).
- `arithOK_of`'s two hypotheses are L22d's per-routine statements (true: bytecode behaviour agrees with the model on
  L19f's pyrevm runs; a Python evaluation of L21d's generated `ivOut` against `invScaled ∘ transformN true` passed on
  random inputs during L22e's development).

## L22f (legacy ZKNOX_dilithium_sstore2: image, rejects, spec, deployment, setKey): non-vacuity

- `LCode E` (new structure, the pinned legacy runtime): `L22f.lcode_envOf`; in L15's world `L22f.lcode_world` /
  `lcode_deployed` (from the creation transaction with the pinned creation code).
- `EAbi3`, `EAbi4`, `KAbi` (L19f / L20f, statements about the calldata only): decided on concrete calldata in
  `L22f.W.abi3a/abi3b/abi4a/abi4b/kabi`; every reject theorem and `setKey_run` fire there (`W.*_fires`).
- `hsz : E.cdsize < 2^32` (new hypothesis of `verify4_badsig`/`verify4_badpk`/`verify4_args`): decided in the
  witnesses; for a real transaction calldata of 2^32 bytes costs ≥ 2^34 gas, above any block gas limit. It keeps
  the four `bytes memory` allocations of the context entry below solc's 2^64 free-pointer panic bound even when the
  ABI offsets alias.
- `KeyReg X ptr pk nG nH` (new definition: the pointer holds `0x00 ‖ keyBlob key` for the SHAKE expansion `key` of
  pk): `L22f.W.keyReg_nonvacuous` on the ACVP-44 key of L5j (`legKey_pkLit`: the SHAKE expansion evaluated in the
  kernel by L5j), and `setKey_then_keyReg` produces it from a setKey transaction with that blob.
- Not vacuous by construction but **open**: no theorem of L22f states an accept path; `legacy_spec` only says that
  the FIPS 204 verdict is `coreNoble .l44 (FIPS204.shake …)` on the expanded key (the functional target).

## L23a (the SHAKE helper V20 deployed on the devnet): non-vacuity

- `MLDSA.KS.Helper.V.HelperCallV20` (new structure: the calls to hp run V20): `L23a.helperCallV20_nonvacuous` in a
  concrete world with V20 at 1; `L23a.helperV20Spec_nonvacuous` (L12f's `Helper170Spec` for V20).
- `VerifierModel65S … imgV20`: `L23a.L20cV.verifierModel65S_inhabited` (L12g's parametric witness world with V20);
  every V20 headline fires there (`L23a.verifierCallV65_v20_closed`, `verifierCtx65_v20_closed`,
  `wire_frontend65_v20_explicit_closed`).
- `L23a.Dep.V65.Kec` (L19c's `Kec` with `helper : X.kec (imgV20 bytes) = 0xae0a…ac11`) and the deployment
  hypotheses: `L23a.Dep.V65.hyps65_nonvacuous`, `verifierModel65_deployed_nonvacuous`,
  `L23a.wire_frontend65_v20_deployed_closed` (all hypotheses discharged in L19c's witness world with V20).

## L23b (devnet bytecode: tagged DFQ65G3, proxy, metadata): non-vacuity
- `dfq65g3_proxy_correct(_ctx)`: every hypothesis holds together (`HypsP`, `HypsPctx`), `hkey`/`hpk` included, in
  `dfq65g3_proxy_nonvacuous_closed` (world X0/wE, init g3Bin ++ devTag created at 1, proxy at 2 with slot 0 = 4, slabs
  at 4, 5, L10's calldata, L11's ACVP key).
- New Props: `VCode65M`/`Frame65M` (`vcode65M_dev`, `frame65M_nonvacuous`: the devnet runtime itself),
  `WireCodeM` (`wireCodeM_dev`), `Sealed` (`seal65`, `sealW` from any `VCode65M`/`WireCodeM`), `WRetP`/`WOutP`
  (definitions; `WRetP` holds in the witness iff FIPS 204 accepts, by the headline).

## L23c (`HintRun` from the bytecode): non-vacuity

- `hintRun` has no hypothesis besides the frame (it proves L22a's obligation `HintRun E` for all E); `HintRun`'s
  own premises (`ECode`, bounds on so/cdsize/M) are satisfied in `L23c.W.hint_accept_fires` /
  `hint_reject_fires` (`envOf` frames with the pinned image, `ecode_envOf`): an all-zero hint section (accepted:
  ok ≠ 0, four zero masks) and counts 1,0,0,0 (rejected: ok = 0 and `hintsNoble … = none`).
- New definitions (`padW`, `ohs`, `errW`, `Pk`, `cdS`) are functions, used only in conclusions or proved equal to
  the bytecode's terms; no new hypothesis structure.

## L23d (ZRun, ArithOK, KeyWords, composition): non-vacuity

- `unpack_run` and `zRun` fire on a concrete frame (`L23d.W.unpack_run_fires`, `L23d.W.zRun_fires`: `L19f.envOf`
  with 2420 zero calldata bytes, free pointer 96 / word 0 = 2^256 − 1): all their hypotheses are met there.
- `KeyWords` (new definition): `L23d.W.keyWords_nonvacuous` (L22a's key-read memory `dTab`, `keyWords_dTab`).
- `PreSpecXK` (new definition) is a conclusion (`preSpecXK_of`), not a hypothesis of the final theorems.
- `cdz` (L22b's hypothesis, now in the final frame-form statement): `L23d.W.cdz0` on `envOf (fun _ => 0)`, and
  `cdz_frame6` proves it for every frame of L15's world (calldata = the input list read with default 0), so the
  world form `ethVerify_world_of_hint` has no `cdz` hypothesis.
- The other hypotheses of `ethVerify_correct_of_hint` are those of L22a/L22c (KeyLt, cdsize < 2^30, EAbi4,
  KeyCode, Enough) with their witnesses there; `HintRun` is L22a's open obligation (lot L23c).

## X4, W4 (wire front end with the four-way helper): non-vacuity

- **The joint set of hypotheses of the headlines holds on one frame**, for every wire key, digest and signature and for each
  of the two four-way helpers: `W4.world4_hyps` (`W4Code`, `VerifierModel{44,65,87}S`, `FrontHelper`, `X4Helper`,
  `VerifyCall`, keccak bound, zero padding). `W4.wire4_{44,65,87}_closed` / `_sound_closed` apply the headlines to it with the
  hypotheses on the key and the transport discharged on the ACVP keys. `X4Helper` holds there through the code of the
  helper (`Runs4`), not through an immutable 0.
- `hdef` (nist-lean's verifier answers at the SHAKE budgets) is discharged with the empty signature, which FIPS 204
  rejects, as in L21e: no closed form runs an accepting signature.
- The deployed forms (`W4/Deploy`) are not applied to a closed world here; their hypotheses on the verifier and its helper are
  those of L21e's deployed forms, which fire in L19c's witness worlds, and the four-way helper adds the code of one account.

## H4 (preloaded-key verifiers with a hinted SHAKE256): non-vacuity

- **The joint set of hypotheses of `world_iff` holds on one frame**, for every public key that expands, every message of 32 bytes and
  every string in the place of the signature: `H4.V{44X2,65X2,87X2,44G3,65G3,87G3}.W.world_exists`. The calls to the helper and to the
  contract answer what a run of their code returns (`Wit.ans`).
- `W.accepts`: in this frame the success word is returned for each signature that FIPS 204 accepts, so the accepting side is reached
  as soon as one exists. No ACVP signature is run in the kernel.
- In this frame EXTCODECOPY of the root key contract gives the directory, and 0 for the bytes before it, which the runtimes do
  not read; the addresses are constants.
- The hypotheses on SHAKE256 of `H4/Z*` (`HEnv*`) quantify over lists of numbers, reduced modulo 256 (`shakeM`), and are derived from the code
  in `World*.henv`.
