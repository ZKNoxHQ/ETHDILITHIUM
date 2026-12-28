# Lean proof of the key-specific ML-DSA-65 verifiers

This project proves two families of key-specific ML-DSA-65 verifiers against Noble's pure ML-DSA-65 verification. Formal 2.12.1 follows `keyspecific2` at 43aef34 (slab 1.5.0, tail 1.4.0). The commits after slab 1.3.0 concern the ML-DSA-44 and ML-DSA-87 slab verifiers and leave the ML-DSA-65 artifacts unchanged; among the files that the check reads, the last one changes `tail/kernels.py` only, with an option for ML-DSA-44.

- DFX (formal 1.x): six per-key row contracts, the terminal kernel and the shared inverse kernel. The model layer covers every public key, message, signature and context (`dfx_verify_eq`). The row contracts and the terminal kernel are proved on their bytes, the inverse kernel on its bytes up to its tail.
- The slab verifiers of `keyspecific2` (formal 2.x): DFQ65X2 (four key contracts of one slab, Osaka profile), DFQ65G2 (two key contracts of two slabs, Bogota profile) and DFQ65G3 (the layout of DFQ65G2 with the EIP-8024 forward kernel). The slab terminal, the key contracts (slab 1.3.0), the inverse kernel inlined in the verifier (with its tail: hint, w1 encoding) and the glue that calls them are proved on the deployed bytes. `dfq65x2_tail`, `dfq65g2_tail` and `dfq65g3_tail` state that, from the end of the forward kernel, the verifier hands µ followed by Noble's w1 encoding of the six rows to the SHAKE helper and returns the success word exactly when the first 48 bytes of the helper output equal c̃.
- The forward kernel of DFQ65X2 and DFQ65G2 (formal 2.1.0, 2.3.0, 2.4.x and 2.5.0): the dispatch of the runtime to the kernel, the response decoder with its range check, the two challenge paths (draw record and raw refill), the challenge lift, the NTT body and the hint decoder are proved on their bytes, from the first byte of the runtime to RETURN. `dfq65x2_response` and `dfq65g2_response` state that the contract, called at its own address with the selector 0xface6501 and one packed polynomial of the response, returns a block that meets the interface `ForwardOut` of the tail theorems when every coefficient is within the bound of ML-DSA-65, and the word 1 otherwise; `zcoef_noble` and `zrange_noble` identify these coefficients and this bound with those of the scalar reference. `dfq65x2_draw` and `dfq65g2_draw` give the same block for the challenge rebuilt from the 49 draws of a record, which `draw_noble` identifies with the insertions of Noble's SampleInBall and `draw_sample` with the challenge `sampleNoble` of the base model when the record carries the accepted bytes of the XOF. `dfq65x2_hints_noble` and `dfq65g2_hints_noble` state that the contract, called with the hint section of a signature, returns the six rows of `hintsNoble` of the base model as 256-bit masks, and the word 1 when `hintsNoble` rejects the section. The four calldata shapes of the kernel (response polynomial, hint section, draw record, raw challenge) are now proved on its bytes.
- The challenge stage of the host of DFQ65X2 (formal 2.6.0), compiled from Solidity: from the call of the SHAKE helper on c̃ to the jump into the tail. `stage_run` states that the calldata of the kernel call is the selector 0xface6501 followed by a well-formed draw record for the bytes that SampleInBall accepts among the 128 candidates of the helper output and for its 49 sign bits, when these candidates supply the 49 draws. `stage_challenge` composes it with the kernel and with the base model: the block left at the place of the challenge is a forward block of the challenge `sampleNoble` of the base model, and the tail finds the addresses and the two words of c̃ where it reads them. `stage_tail` (formal 2.6.1) joins the stage and `dfq65x2_tail`: from 22241 to RETURN, the verifier returns its success word exactly when c̃ equals the first 48 bytes of the helper output on µ followed by Noble's w1 encoding.
- `verify(bytes,bytes32,bytes)` of DFQ65X2 from the first byte of the runtime to RETURN (formal 2.7.0). `dfq65x2_verify` states that a call frame of the deployed code, entered directly or by DELEGATECALL from a proxy, returns the selector of `verify` when the verification of the base model accepts the signature and the word 0xffffffff when it rejects it, both left aligned. The frame runs the dispatcher and the ABI decoder of Solidity, the six calls of the forward kernel with their rejection exits, the reading of the key directory, the two calls of the SHAKE helper before the tail, the challenge stage and the tail. The statement covers the signatures for which the first 128 candidate bytes of the challenge supply its 49 draws.
- `verify(bytes,bytes,bytes,bytes)` of DFQ65X2, the entry with a context (formal 2.8.0). `dfq65x2_verify_ctx` is the same statement for a message of any length and a context of at most 255 bytes: the frame returns the word 1 when the base model accepts and the word 0 when it rejects. It covers the signatures of 3,309 bytes and the transcripts whose length is not 800.
- The calls that the host of DFQ65X2 refuses, and soundness on any calldata (formal 2.9.0). `verify3_dec` and `verify4_dec` state that calldata outside what the ABI decoder accepts (`Dec3`, `Dec4`) reverts without data; six more theorems give the error of each later test in the order of the code. `host_nosel`, `host_unknown`, `host_getter` and `host_setkey` cover the rest of the dispatcher. A run has one end, so `dfq65x2_verify_sound` and `dfq65x2_verify_ctx_sound` follow: if a `verify` function returns its success word, the calldata is well formed, the key argument is empty, the signature has 3,309 bytes and the base model does not reject it. Two cases stay open in these statements, the refill of the challenge and, with a context, a transcript of exactly 800 bytes. This version also limits three hypotheses to the inputs that the code sends, because the deployed contracts cannot meet the former ones (see below).
- A transcript of exactly 800 bytes in the entry with a context (formal 2.10.0). The SHAKE helper reads 800 bytes as a state to permute, so the host hashes such a transcript through its own sponge, with one call of the helper per block. `dfq65x2_verify_ctx_any` is `dfq65x2_verify_ctx` for a transcript of any length, and `dfq65x2_verify_ctx_sound_any` is the soundness statement without the case of 800 bytes. Both take the permutation as a parameter P with the hypotheses `Perm800`: the helper applies P to a state of 800 bytes, and H is the sponge of P on inputs of 800 bytes. The refill of the challenge was the one case left open for DFQ65X2.
- The refill of the challenge (formal 2.11.0). When the first 128 candidate bytes do not supply the 49 draws, the host draws the challenge again with a second sampler that reads further blocks of 136 bytes through its own sponge. `dfq65x2_verify_n` and `dfq65x2_verify_ctx_n` are the statements of both `verify` functions for the base model whose challenge tape is the answer of the helper on c̃ followed by n blocks of the sponge of a permutation P, for every n. `dfq65x2_verify_sound_n` and `dfq65x2_verify_ctx_sound_n` are the soundness statements with no case left open: a call that returns the success word is rejected by the base model for no n. They take the hypotheses `PermEnv` (the helper applies P to a state of 800 bytes) and, on the frame of the kernel, the bytes of the path that lifts a raw challenge.
- The base model with its SHAKE256 (formal 2.12.0). `shake256_shakeP` and `shake256_tape` prove that the sponge specification of the host around `keccakF`, and its challenge tape of n + 1 blocks, are `shake256` of the base model. `dfq65x2_verify_fips` and `dfq65x2_verify_ctx_fips` state both `verify` functions against `verifyNoble` with the concrete XOF `fips` of the base model, and `dfq65x2_verify_sound_fips` and `dfq65x2_verify_ctx_sound_fips` are the soundness statements. The helper enters these statements through two hypotheses: it answers `shakeK`, SHAKE256 on 136 bytes, on an input whose length is not 800, and `keccakF` on a state of 800 bytes.

The base modules under `MLDSA/` come unchanged from [formal/ at 742604e](https://github.com/ZKNoxHQ/ETHDILITHIUM/tree/742604e45d4e9a39e958f25e248a9d227130c10e/formal), the reference for DFX. `Matrix.lean` gains public lemmas at its end and no existing statement changes. The key-specific modules are in `MLDSA/KS/`: the slab verifiers in `MLDSA/KS/Q/`, the inverse kernel in `MLDSA/KS/Inv/`.

## Check the proof

Use the pinned Lean 4.19.0 toolchain. The project imports only Std. From `bench/key-specific`, after the setup of [README.md](../README.md#replay) and `npm ci`, run

```bash
bash formal/ks_check.sh
```

The script builds the library and the `kscheck` program, regenerates the row tables from `pre.json`, the terminal data, the inverse kernel segments, the slab terminal, the slab templates, the inlined kernels, the glue bytes, the DFQ65G3 tail proofs, the forward kernel body, its response decoder, its draw-record path, its hint decoder, the challenge stage of the host and the paths of the host (accepted, refused, sponge, refill) from their generators and compares them, and rejects any axiom other than `propext`, `Quot.sound` and `Classical.choice` in 759 theorems. It then checks 778 SHAKE outputs against Python hashlib and runs the differential tests below.

Several modules close large finite checks in the kernel (`decide +kernel`). Each needs up to 4.5 GB of memory: `Inv/TailCheckA` and `Inv/TailCheckB` (about two minutes each), `Inv/NobleS` (one minute), `Inv/NobleC0` to `Inv/NobleC7` (about 20 seconds each), `Inv/InlineInv` (25 seconds), `Fwd/Body` (45 seconds, 3.6 GB), `Dec/Route` (50 seconds, 3.5 GB). Two of them built in parallel exceed 8 GB. On a small machine, build these modules one at a time (`lake build MLDSA.KS.Inv.TailCheckB`, then `lake build MLDSA.KS.Inv.NobleC7`, then `lake build MLDSA`).

## Standalone archive

```bash
python3 formal/tools/ks_pack.py OUT.zip
```

Run from `bench/key-specific`, [tools/ks_pack.py](tools/ks_pack.py) writes one archive with this directory as committed at HEAD, `formal/`, `VERSION.md` and `DECISIONS.md` from the worktree, the license of the repository and a `STANDALONE.md` that names the commit and gives the commands of the check. The check runs in the extracted folder without the rest of the repository. The script refuses a worktree whose committed files of this directory are modified, and the same worktree gives the same bytes.

Outside `formal/`, the check opens 34 files of this directory:

- the artifacts `artifacts/DFQ65X2.bin`, `artifacts/DFQ65G2.bin` and `artifacts/DFQ65G3.bin`, the kernels `fast/forward.hex` and `fast/inverse.hex`, the helper `fast/f1600_65.hex`, `slab/generated/terminal.hex`, `slab/slab.json`, `verity/generated/matrix65.hex` and `pre.json`;
- the generators that the scripts of `formal/tools/` import, `kronecker/precompose.py`, `kronecker/generate.py`, `fusion/generate.py`, `pythonref/ntt_mont/gen_forward65.py`, `pythonref/ntt_mont/pack_kernel.py`, `slab/gen.py`, `tail/asm.py` and `tail/kernels.py`, with the three files of `src/` that they read (`DFConstants.sol`, `ZKNOX_NTT_dilithium_dot.sol`, `ZKNOX_dilithium_core_dot.sol`);
- the deployment compilers `pre-key.mjs`, `slab/key.mjs` and `slab/keyg.mjs` with their imports, `slab/key4487.mjs`, `bench/mldsa/blob44.mjs` and six files of `js/`;
- `test/KAT/PQCsignKAT_Dilithium3.rsp` and `package.json`.

From `node_modules` it loads `@noble/post-quantum`, `@noble/hashes` and `ethers` with its dependencies. The list comes from a trace of the system calls of `ks_check.sh` (strace) at formal 2.12.1. The archive holds the whole directory.

## Main statements of formal 2.0.0 (tail of the slab verifiers)

[Q/Tail.lean](MLDSA/KS/Q/Tail.lean):

```lean
theorem dfq65x2_tail (key : Key) (u : Nat → Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env) (hg : CodeAt E.code 13182 glueBX) (hi : CodeAt E.code 13745 (invCode 3360))
    (hjd : ∀ t ∈ [13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745], E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (hF : ForwardOut (cdOfL (readMem M0 3360 12288)) u)
    (hT : ∀ I, I.length = 12288 → E.call (wordAt M0 2144) I = runCode termImage I)
    (dir : Nat → List UInt8)
    (hS : ∀ c, c < 4 → ∀ I, E.call (wordAt M0 (2336 + 32 * c)) I = runCode (slabCode key 1 c ++ dir c) I)
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 →
      (wordAt M0 (3168 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hH : ∀ I, I.length = 832 → E.call (wordAt M0 2176) I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) :
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem M0 2528 64 ++ w1)
    Reach E (.run ⟨13182, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = out.take 32 ∧ readMem M0 2240 32 = (out.drop 16).take 32
        then readMem M0 2272 32 else readMem M0 2304 32))
```

`E` is an environment of the pc-based model [Evm2](MLDSA/KS/Evm2.lean): code, valid jump destinations, calldata, the value of GAS and the other contracts as a function from address and input bytes to output bytes. `glueBX` and `invCode 3360` are the bytes [13182, 21557) of the deployed DFQ65X2 runtime: the glue and the inlined inverse kernel, extracted from `artifacts/DFQ65X2.bin` by [tools/ks_inl_gen.py](tools/ks_inl_gen.py). The run starts where the forward kernel ends, with memory `M0`. The hypotheses say what the rest of the system provides:

- `hF`: the 12,288 bytes at 3360 are the forward kernel output for the five responses and the challenge `u`, the interface `ForwardOut` of formal 1.1.0.
- `hT`, `hS`: the address stored at 2144 answers a record of 12,288 bytes as the slab terminal does (`termImage`, proved byte for byte), and the addresses stored at 2336 + 32c hold the four key contracts compiled from `key` (`slabCode key 1 c`, proved byte for byte, followed by any directory).
- `hmask`: the word at 3168 + 32r holds the hint bits of row r.
- `hH`: the address stored at 2176 answers H, 136 bytes, on an input of 832 bytes (864 for DFQ65G2 and DFQ65G3, whose input starts with the mark). Since formal 2.9.0 `hT` and `hH` are limited to these input sizes. In DFQ65G2 and DFQ65G3 the helper and the terminal are the contract itself, which tells its callers apart by the calldata, so the two hypotheses stated for every input could not hold together.

`nobleRow .l65 key z ĉ h r` is the w1 encoding (4 bits per coefficient) of UseHint of Noble's inverse NTT of matrix row r, as in the base project, with `zOf u` and `cOf u` the forward NTT of the responses and of the challenge. With H the SHAKE256 helper and the host words as written by the host (µ at 2528, c̃ at 2208 and 2240), the verdict is Noble's `exactCheck` on the same w1. `dfq65g2_tail` is the same statement for DFQ65G2: bytes [52860, 61214) of its runtime, rows at 3296, two key contracts of two slabs (`slabCode key 2 k`), masks at 3104 + 32r, a 32-byte mark stored at 2432 before µ for the helper.

The proof chains these theorems:

| Module | Statement |
|---|---|
| [Q/Terminal, Q/TermSpec](MLDSA/KS/Q/TermSpec.lean) | `term_exec`: the slab terminal (64 records of 207 bytes) for all calldata. `record_z`, `record_c`: the Kronecker response words and the challenge pairs of each record, from `ForwardOut` (see formal 2.2.0 below for their scaling). |
| [Q/SlabCode, Q/SlabArith, Q/SlabSpec](MLDSA/KS/Q/SlabSpec.lean) | `slabCode_exec`: a key contract of one or two slabs for all calldata. `slab_word`: each returned row word. `slab_quartet`: on terminal records it equals the DFX quartet output `quartetOut`, so the slab rows are the DFX rows. |
| [Inv/TailBits, TailCheckA/B/P, TailSpec](MLDSA/KS/Inv/TailSpec.lean) | `tail_spec`: the 543 instructions of the kernel tail (hint mask permutation, cell extraction, correction, nibble packing) return the 128 bytes `w1Byte`. A verified bit-level abstract interpreter computes each output bit as a formula, checked on all 2⁶ patterns of its inputs. |
| [Inv/Noble0, NobleS, NobleC0-7, Noble](MLDSA/KS/Inv/Noble.lean) | `resid_eq`: each residue of `colWord_hint` is Noble's scaled inverse NTT coefficient 32j + 4c + ρ(l) of the row, ρ = (0, 2, 1, 3). Both sides are put in linear normal form modulo q (an expression language with a sound normal form for the kernel, closed forms of the six butterfly stages for the model) and compared for the 256 coefficients. `nibK_noble`: each nibble of the tail is `hintNoble` of that coefficient. |
| [Inv/Inline, InlineInv, Row](MLDSA/KS/Inv/Row.lean) | `inl_run`: replacing each CALLDATALOAD at a constant by MLOAD at the inlined address preserves the run when stores stay below 2072. `inl_inverse`, `inl_row`: the inlined kernel of DFQ65X2 (rows at 3360) or DFQ65G2 (3296), byte for byte the deployed one, leaves seven words on the stack, keeps memory above 2072 and writes Noble's w1 bytes of the row at [0, 128). |
| [Evm2](MLDSA/KS/Evm2.lean) | The pc-based model. `seg_run`: a straight-line segment of the subset of `Evm` runs as there, so every earlier bytecode proof applies. |
| [Q/GlueBase, GlueRows, GlueBlocks, GlueOK, GlueRun](MLDSA/KS/Q/GlueRun.lean) | The glue blocks: checked STATICCALL (`call_block`, `call_gen`), row setup by MCOPY (`row_block`, `rowMem`), the inlined kernel as a subroutine (`inv_call`), comparison with c̃ and return (`cmp_block`). `RowState` describes memory before each kernel call and `rows_run` carries it through the six rows. |
| [Q/GlueX2, GlueG2](MLDSA/KS/Q/GlueX2.lean) | `glueX2_run`, `glueG2_run`: the whole tail from the end of the forward kernel to RETURN, for given call results. |
| [Q/TailNoble, Q/Tail](MLDSA/KS/Q/Tail.lean) | `w1_dfx`: on slab rows the w1 bytes are `nobleRow`. `slab_rows` chains terminal records and slab words. `dfq65x2_tail`, `dfq65g2_tail` above. |

## Main statements of formal 2.1.0

[Fwd/Kernel.lean](MLDSA/KS/Fwd/Kernel.lean) and [Fwd/Lift.lean](MLDSA/KS/Fwd/Lift.lean):

```lean
def BlockOK (u : Poly) (B : List Nat) : Prop :=
  B.length = 2048 ∧ ∀ n, n < 64 → ∀ l, l < 4 →
    lane (wordN 32 (fun x => B.getD x 0) (32 * n)) l ≤ bound n ∧
    ((sigma n * lane (wordN 32 (fun x => B.getD x 0) (32 * n)) l : Nat) : Int) % 8380417 =
      (s6 u).getD (4 * n + l) 0 % 8380417

theorem fwd_body_ret (E : Env) (b : Nat) (hj : E.code b = 0x5b) (hc : CodeAt E.code (b + 1) bodyB)
    (hr : E.code (b + 6172) = 0xf3) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (u : Nat → Nat)
    (v : Nat → Nat → Int) (hw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) = inWordOf v n)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    ∃ B, Reach E (.run ⟨b, S, mem, rds⟩) (.ret B) ∧ BlockOK u B

theorem fwd_lift_ret (E : Env) (kb : Nat)
    (hj0 : E.code (kb + 10965) = 0x5b) (hl : CodeAt E.code (kb + 10966) liftB)
    (hjp : CodeAt E.code (kb + 11301) [0x61, (kb + 3820) / 256, (kb + 3820) % 256, 0x56])
    (hjd : E.jd (kb + 3820) = true)
    (hj : E.code (kb + 3820) = 0x5b) (hc : CodeAt E.code (kb + 3821) bodyB) (hr : E.code (kb + 9992) = 0xf3)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    ∃ B, Reach E (.run ⟨kb + 10965, S, mem, rds⟩) (.ret B) ∧ BlockOK c B

theorem forwardOut_of_blocks (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (zs : Nat) (u : Nat → Poly)
    (h : ∀ j, j < 6 → BlockOK (u j) (readMem M0 (zs + 2048 * j) 2048)) :
    ForwardOut (cdOfL (readMem M0 zs 12288)) u
```

`bodyB` is the NTT body of the forward kernel, bytes [3821, 9992) of `fast/forward.hex`, and `liftB` its challenge lift, bytes [10966, 11301). With the kernel at `kb` in the deployed runtime (1037 for DFQ65X2, 40162 for DFQ65G2), [ks_fwd_gen.py](tools/ks_fwd_gen.py) checks that the artifacts hold these bytes at `kb + 3821` and `kb + 10966`, the JUMPDESTs before them, the RETURN at `kb + 9992` and the jump to `kb + 3820` after the lift.

- `inWordOf v n` is the word whose four signed 64-bit lanes are `v n 0` to `v n 3`, plus the phase constant `DELTA` on words 32 and 33. `hb` bounds the lanes by row of eight words: [7q, 8q + 2¹⁹] for words 0 to 7, [2048q, 2049q + 2¹⁹] for words 8 to 23, [0, q + 2¹⁹] for the others. These intervals contain what the response decoder writes (k·q + 2¹⁹ − field, with k = 8, 2049, 2049, 1, 1, 1, 1, 1 by row) and what the challenge lift produces. `hu` says that lane i of word n is coefficient 4n + i of `u` modulo q.
- `BlockOK u B` is `ForwardOut` for one 2,048-byte block: every lane is at most `bound n`, and `sigma n` times the lane is coefficient 4n + l of `s6 u`, the state of Noble's forward NTT of `u` after six stages. `forward_split` (formal 1.1.0) then gives the full transform from the terminal outputs.
- `fwd_lift_ret` starts at the challenge lift with the 64 words of a polynomial with canonical coefficients, as left there by both challenge paths of the kernel.
- `forwardOut_of_blocks` turns six such blocks, stored one after the other at `zs` (3360 in DFQ65X2, 3296 in DFQ65G2), into the hypothesis `hF` of the tail theorems.

The body has 2,732 instructions and 98 reductions (AND, MULMOD by q·2¹⁹² modulo 2²⁵⁶ − 1, AND). The proof does not follow its schedule. [Fwd/Abs](MLDSA/KS/Fwd/Abs.lean) interprets it on abstract words: a constant, or four lanes given by one integer linear form over lane variables (the 64 input words and one variable per reduction), exact modulo 2²⁵⁶. ADD, SUB and MUL by a constant act on the forms without side condition. A reduction of a form f checks, from the intervals of the variables, that no lane leaves the window in which the three instructions return the canonical residue of the high part of f·q (`extract_sound`), and introduces a variable in [0, q − 1]. Every variable carries its coefficients over the 64 inputs modulo q, packed in one natural number ([Fwd/Pack](MLDSA/KS/Fwd/Pack.lean)). `astep_sound` proves each abstract step against `Evm.step`. One kernel computation (`bodyOK_true`) runs the interpreter on the 2,732 instructions and checks, for the 64 output words, the interval [0, bound n] and the congruence of `sigma n` times the coefficients with the closed form of the six stages (`s6_packed`).

| Module | Statement |
|---|---|
| [Fwd/Form, Fwd/Pack](MLDSA/KS/Fwd/Form.lean) | Linear forms with intervals (`iv_sound`) and packed coefficient vectors (`Means`, `meanP_sound`, `congP_sound`). |
| [Fwd/Extract](MLDSA/KS/Fwd/Extract.lean) | `ext0` to `ext3`: the digit of a lane, its carry and the residue returned by the reduction. `split_eval`: f·q = 2⁶⁴·A + R coefficient by coefficient. |
| [Fwd/Abs](MLDSA/KS/Fwd/Abs.lean) | The abstract interpreter `astep`, `arun` and its soundness `astep_sound`, `arun_sound`. |
| [Fwd/Stages0, Fwd/Stages](MLDSA/KS/Fwd/Stages.lean) | `first_closed`: the six stages position by position. `s6_packed`: position k is the packed vector of word k / 4 applied to the inputs of its class modulo 4. |
| [Fwd/BodyData, Fwd/Body0, Fwd/Body](MLDSA/KS/Fwd/Body.lean) | `bodyOK_true` and `fwd_body`: the body on `Evm.run`. |
| [Fwd/Kernel, Fwd/Lift](MLDSA/KS/Fwd/Kernel.lean) | `body_code`, `lift_code`: the instructions assemble to the kernel bytes. `fwd_body_ret`, `fwd_lift_ret`, `forwardOut_of_blocks` above. |
| [Q/GlueG3, Q/TailG3](MLDSA/KS/Q/TailG3.lean) | `glueG3_run`, `dfq65g3_tail`: the statements of DFQ65G2 at the addresses of DFQ65G3 (glue at [52846, 53388), inverse kernel at 53388). Both files are generated from the DFQ65G2 proofs by [ks_g3_gen.py](tools/ks_g3_gen.py) and checked by Lean like the others. |

## Main statements of formal 2.2.0 (slab 1.3.0)

d988843 changes the arithmetic of the slab terminal and of the key contracts. The statements of the tail theorems keep their form; the code addresses of DFQ65G2 and DFQ65G3 move by 553 bytes (glue of DFQ65G2 at [52307, 52849), inverse kernel at 52849), the terminal returns 13,248 bytes and a slab reads 3,312 bytes per unit and returns its rows 3,312 bytes apart.

[Q/TermSpec.lean](MLDSA/KS/Q/TermSpec.lean):

```lean
theorem record_z (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOut cd u) (n idx : Nat)
    (hn : n < 64) (hi : idx < 4) :
    wordN 32 (termMem cd) (zA n idx) =
      kron49 (fun j => gainZ j * (phi (4*n + idx) * (transformE false (u j)).getD (4*n + idx) 0) % q)

theorem record_c (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOut cd u) (n odd : Nat) (hn : n < 64)
    (ho : odd < 2) :
    wordN 32 (termMem cd) (recA n + pOff odd) = cPhi u (4*n + odd) + 2^120 * cPhi u (4*n + (odd + 2))
```

Record n of the terminal starts at byte 207n. The response word of coefficient 4n + idx is at offset 64, 0, 96, 32 for idx = 0 to 3 and holds five 49-bit lanes: lane j is 2ʲ·φ·ẑⱼ mod q, with φ = `phi (4n + idx)` the factor chosen by the generator for this coefficient and ẑⱼ the forward NTT coefficient of response j. The challenge pairs are at offsets 143 and 175: φ·ĉ mod q for coefficients 4n + odd and 4n + odd + 2, 120 bits apart.

- A lane is one MULMOD of the forward word by 16·K modulo q·2ᴴ, with H = 196, 211, 210, 209, 208 by lane, stored as a 32-byte word at its byte offset. The product K·W splits into the lane products of weight at most 2 (`lowSum`) and 2¹⁹² times those of weight at least 3 (`uSum`, `kw_split`). `lane_gen` shows that the residue read above its byte boundary is 2ʲ times `uSum` modulo q, as long as the low part stays below that boundary (`split_mod`: (L + M·x) mod (q·M) = L + M·(x mod q) for L < M). `ktOK_all` checks in the kernel, for the 256 multipliers, the bound `bound n · lowK K < 2¹⁸⁸` and the congruence of the weights with φ times those of the root of the DF terminal (`beta`), so `uSum_mod` gives φ times the output of the DF terminal and `term_transform` (formal 1.1.0) the NTT coefficient.
- The six stores of a coefficient overlap: each one overwrites 24 bytes of the previous one. [Q/Read](MLDSA/KS/Q/Read.lean) reads a byte range back from such a sequence (`read_idx`: the range is covered by store i and by none of the following ones, a decidable condition on the offsets).

[Q/SlabArith.lean](MLDSA/KS/Q/SlabArith.lean) and [Q/SlabSpec.lean](MLDSA/KS/Q/SlabSpec.lean):

```lean
theorem slab_eq (n : Nat) (hn : n < 64) (A : Nat → Nat → Nat) (t : Nat → Nat)
    (z : Nat → Nat → Nat) (c : Nat → Nat) (v : Nat → Int)
    (hv : ∀ r, r < 4 → v r % Q = ((dot5 (A r) (z r) : Nat) - (t r : Int) * c r) % Q) :
    rowVals (kq n) (slabA n A) (slabT n t) (fun r => kron49 (zScaled n z r)) (pairC (cScaled n c)) =
      (res (y0 v), res (y1 n v), res (y2 n v), res (y3 n v))

theorem slab_quartet (key : Key) (z : Vec) (c : Array Nat) (i n : Nat) (hn : n < 64)
    (hz : ∀ j k, (z.getD j #[]).getD k 0 < q) (hc : Canonical c) :
    rowVals (kq n) (slabA n (keyA key i n)) (slabT n (keyT key i n))
      (fun r => kron49 (zScaled n (respZ z n) r)) (pairC (cScaled n (chalC c n))) = quartetOut key z c i n
```

`rowVals` is the word computation of one row of a quartet as the bytecode does it: two pair words (the dot products of coefficients 4n and 4n + 2, then 4n + 1 and 4n + 3, one in the low bits and one from bit 201), their sum and their biased difference, and four MULMOD by q·2¹⁹². A multiplier is k_a + 2¹¹²·k_b + 2¹⁹²·k_c with k_b + 2⁸⁰·k_c ≡ 0 mod q, so the cross terms of a pair cancel modulo q and the residue read above bit 192 is (k_c·lo + 2⁹·k_a·hi) mod q (`outM`). `constQ_all` checks the 64 sets of multipliers, the fixed one and the scales of the key constants (inverse of φ, inverse of 2ʲ by lane, pair scales) against the inverse twiddles of `quartet_eq` in the kernel. `slab_eq` then equates the four residues with the first two lazy inverse layers, and `slab_quartet` with the DFX quartet output for a compiled key (`slabA`, `slabT`: the constants written by `slab/key.mjs`).

`slab_word` reads the row word back from the four overlapping stores of a row with `read_idx`. `Q.slab_inputs` joins `record_z` and `record_c` to the inputs of `slab_quartet`, and `Q.slab_rows` gives the DFX row words, as before.

## Main statements of formal 2.3.0 (response decoder of the forward kernel)

[Dec/Kernel.lean](MLDSA/KS/Dec/Kernel.lean):

```lean
theorem fwd_response (E : Env3) (kb : Nat) (hkb : kb + 10002 < 65536)
    (he : CodeAt E.toEnv.code kb ((assemble (entryOps kb)).map UInt8.toNat)) (hej : E.toEnv.code (kb + 8) = 0x57)
    (hd : CodeAt E.toEnv.code (kb + 9) decB)
    (hp : CodeAt E.toEnv.code (kb + 3816) ((assemble [Op.push 2 (kb + 9993)]).map UInt8.toNat))
    (hpj : E.toEnv.code (kb + 3819) = 0x57)
    (hj : E.toEnv.code (kb + 3820) = 0x5b) (hc : CodeAt E.toEnv.code (kb + 3821) bodyB)
    (hr : E.toEnv.code (kb + 9992) = 0xf3)
    (hrj : E.toEnv.code (kb + 9993) = 0x5b) (hjd : E.toEnv.jd (kb + 9993) = true)
    (hro : CodeAt E.toEnv.code (kb + 9994) ((assemble rejectOps).map UInt8.toNat))
    (hrr : E.toEnv.code (kb + 10001) = 0xf3)
    (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m'))
```

The kernel is at `kb` in the runtime (1037 for DFQ65X2, 40162 for DFQ65G2). The calldata has 644 bytes: four bytes, then the 640 bytes of one polynomial of the response, 256 fields of 20 bits, least significant bit first (`zfld cd k` is field k, `zbit cd t` bit t of the packed string). `hz` says that the calldata reads as zero past its end. The run starts at the first byte of the kernel with any stack, any memory content and the memory size 0, which is the state in which the runtime enters it.

- `ZRange cd`: every field lies in [197, 2²⁰ − 197]. The coefficient of a field is 2¹⁹ − field, so this is the bound ‖z‖∞ < γ₁ − β of ML-DSA-65 (γ₁ = 2¹⁹, β = 196).
- In range, the kernel returns a 2,048-byte block B with `BlockOK (zcoef cd) B`: the interface of formal 2.1.0 for the polynomial whose coefficient k is (2¹⁹ − field k) mod q. Six such blocks give the hypothesis `ForwardOut` of the tail theorems (`forwardOut_of_blocks`).
- Out of range, it returns the 32-byte word 1.

`decB` holds bytes [9, 3816) of `fast/forward.hex`: fifteen constants, 22 decoder blocks and the mask of the range check. The entry test and the final jump push absolute addresses that move with the kernel (`entryOps kb`, `PUSH2 (kb + 9993)`), and [ks_dec_gen.py](tools/ks_dec_gen.py) compares them, the decoder bytes and the rejection block with both runtimes.

`Env3` and `Reach3` belong to [Evm3](MLDSA/KS/Evm3.lean), the pc-based model with the size of memory: a state is a state of Evm2 and the memory size, MSIZE, CALLDATASIZE, ADDRESS, EQ, LT, GT, NOT, BYTE, DIV and CALLDATACOPY are added, and the instructions that touch memory update the size. `lift3` shows that a run of Evm2 that does not fail is a run of Evm3, so `fwd_body_ret` and the tail theorems carry over.

The proof has four parts.

1. Execution. A decoder block stores at the offset given by MSIZE. `resolve` replaces every MSIZE of a segment by the PUSH of its value when each MSTORE follows the PUSH or the MSIZE that gives its offset, and `resolve_run` shows that the segment then runs as in `Evm.run`. The generator emits one theorem per block (`blk0` to `blk21`, closed by `rfl`): the three words it stores and the flags it adds, as functions of the two calldata words it loads (`yOf`, `stA`, `stB`, `stC`, `chk`). `dec_run` composes them: the decoder stores `sval cd n` at 32(n + 1) for the 64 words and leaves `wand MASKF (accE cd)` on the stack.
2. Routing ([Dec/Route](MLDSA/KS/Dec/Route.lean)). A block routes twelve fields to three per 64-bit lane with masks, a byte swap through two overlapping loads, multiplications by constants and two MULMOD modulo 2²⁴⁴ − 1. The instructions run on abstract bits ([Bits](MLDSA/KS/Bits.lean)); [BitsM](MLDSA/KS/BitsM.lean) adds MULMOD by a constant modulo 2²⁴⁴ − 1 as the exact sum of the rotated copies, followed by the end-around addition of its bits above 244, accepted when an upper bound of the result stays below the modulus. The rotated copies overlap in places that the next mask discards; their carries are part of the sum and die in zero bits. `std_ok` and `last_ok` check in the kernel that every bit of the routed word, and of the three masked words taken from it, is one given bit of the calldata or zero. `block_words` and `last_word` turn this into fields: lane l of the routed word of block b holds fields 12b + 4 + l, 12b + l and 12b + 8 + l at bits 0, 20 and 44.
3. Range check ([Dec/Window](MLDSA/KS/Dec/Window.lean)). The decoder adds to the routed word a constant whose windows hold 2ʷ − 198 (2ʷ − 197 for the lowest one), subtracts the sum from a constant whose windows hold 2²⁰ − 394, and tests bit 19 of every window in the AND of both words. `window_flags` proves, by induction on the windows from the lowest one, that the masked AND is zero exactly when every field lies in [197, 2²⁰ − 197]: while the fields are in range each addition carries into the next window and no subtraction borrows, and at the first field out of range both words have bit 19 set. `flag_zero` applies it to the 21 blocks of twelve windows and to the last block of four.
4. Link to the body ([Dec/Spec](MLDSA/KS/Dec/Spec.lean)). `store_in`: the word stored at 32(n + 1) is the input word of the NTT body whose lane l is k·q + 2¹⁹ − field 4n + l, with k = 8, 2049 or 1 by row of eight words and `DELTA` on words 32 and 33. `vOf_bounds` and `vOf_cong` give the intervals and the congruences assumed by `fwd_body_ret`.

| Module | Statement |
|---|---|
| [Evm3](MLDSA/KS/Evm3.lean) | `step3`, `Reach3`, `lift3`, `seg3_run`, `resolve_run`. |
| [BitsM](MLDSA/KS/BitsM.lean) | `mulmodW_sound`, `arunM_sound`: MULMOD by a constant modulo 2²⁴⁴ − 1 on abstract bits. |
| [Dec/Defs, Dec/Data, Dec/Run](MLDSA/KS/Dec/Run.lean) | The words of a block, the generated block theorems, `dec_run` and `dec_code` (the instructions assemble to `decB`). |
| [Dec/Route](MLDSA/KS/Dec/Route.lean) | `std_ok`, `last_ok`, `block_words`, `last_word`. |
| [Dec/Window](MLDSA/KS/Dec/Window.lean) | `window_flags`. |
| [Dec/Spec, Dec/Kernel](MLDSA/KS/Dec/Kernel.lean) | `store_in`, `flag_zero`, `fwd_response`. |

## Main statements of formal 2.4.0 and 2.4.1 (calls of the forward kernel: dispatch, challenge paths, base model)

[Dec/Call.lean](MLDSA/KS/Dec/Call.lean) and [Dec/Draw.lean](MLDSA/KS/Dec/Draw.lean) take the runs of formal 2.1.0 and 2.3.0 back to the first byte of the runtime, on an empty stack, which is the state of a call of the contract.

```lean
theorem dfq65x2_response (E : Env3) (D : DispX E) (C : RespCode E 1037)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m'))

theorem dfq65x2_draw (E : Env3) (D : DispX E) (C : DrawCode E 1037) (hsel : selector E.toEnv.cd = 0xface6501)
    (hsz : E.cdsize = 160) (js ss : Nat → Nat) (hrec : ∀ i, i < 49 → DrawOK E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC js ss) B

theorem dfq65x2_raw (E : Env3) (D : DispX E) (C : RawCode E 1037) (hsel : selector E.toEnv.cd = 0xface6501)
    (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B
```

`dfq65g2_response`, `dfq65g2_draw` and `dfq65g2_raw` are the same statements for DFQ65G2, with the kernel at 40162.

- Dispatch. The runtime starts with PUSH32 of an address, ADDRESS and EQ. `DispX E` and `DispG E` say that this address is `E.self`, the executing address, and list the bytes of the two tests (address, then selector). The constructor writes the address there at deployment; before deployment the 32 bytes are zero in the artifacts, and the constructor is outside the proof. `x2_dispatch` and `g2_dispatch` reach the first byte of the kernel without touching memory. Any other address or selector leads to the host, which is not proved.
- `RespCode`, `RawCode` and `DrawCode` list the bytes of the kernel that each path runs, at their place in the runtime. [ks_dec_gen.py](tools/ks_dec_gen.py) and [ks_draw_gen.py](tools/ks_draw_gen.py) compare them with both runtimes, with the bytes of the dispatch and of the tests of the calldata size.
- Calldata size. 644 bytes select the response decoder, 93 the hint decoder, 160 the draw record, any other size the raw refill: the kernel copies 2,048 bytes of calldata from offset 32 and lifts them. `fwd_raw` asks for 64 words of four canonical coefficients.
- Draw record ([Dec/Draw](MLDSA/KS/Dec/Draw.lean)). The record holds, for draw i of the 49 accepted draws of SampleInBall, one byte for the lane of the index j and one byte for the sign. `DrawOK cd i j s` reads them: the index byte is (j xor 3) + 4 for i < 45 and j xor 3 for the last four draws, with j ≤ 207 + i, and the sign byte is 8s with s ≤ 1. The path keeps coefficient k in the eight bytes at 32 + 8 (k xor 3). Draw i copies the lane of coefficient j to the lane of coefficient 207 + i, then a sign lane (1 at address 0, q − 1 at address 8) to the lane of coefficient j, with two MCOPY. `drawC js ss` is the result of the 49 insertions `Ball.insertE` of the base model on the zero polynomial, and `draw_noble` rewrites it with the insertions of the scalar reference:

```lean
theorem draw_noble (js ss : Nat → Nat) (k : Nat) :
    drawC js ss k = Ball.repr (foldN js ss 0 49 (fun _ => 0) k)
```

  `foldN` applies `Ball.insertN (207 + i) (js i) (ss i)` for i = 0 to 48, the assignments of Noble's SampleInBall for the accepted index `js i` and the sign bit `ss i`. [Dec/Sample](MLDSA/KS/Dec/Sample.lean) (formal 2.4.1) closes the model side: `accepted 49 207 xs` lists the bytes that `Ball.noble` accepts on the candidate bytes xs, `noble_fold` shows that the polynomial of `Ball.noble` is `foldN` on these bytes and on the successive bits of the sign word, and

```lean
theorem draw_sample (signs : Nat) (tape : List Nat) (c : Nat → Nat)
    (h : sampleNoble .l65 signs tape = some c) (k : Nat) :
    drawC (fun i => (accepted 49 207 (tape.map (· % 256))).getD i 0) (fun i => signs / 2 ^ i % 2) k = c k
```

  `sampleNoble` is the challenge that `Verify` of the base model computes from c̃. That the SHAKE helper writes these accepted bytes and sign bits into the record (`DrawOK`) belongs to the helper and stays outside the proof.
- `hmem`: the memory of the frame is zero on [32, 2080) when the call starts. The record path reads the lanes before it has written all of them.
- Base model ([Dec/Link](MLDSA/KS/Dec/Link.lean)). The base model reads the response of a signature as one little-endian number (`fields`) and takes field 256 j + k as coefficient k of polynomial j. `PolyOf cd bs j` says that the calldata holds the 640 bytes of polynomial j after the selector.

```lean
theorem zcoef_noble (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf cd bs j) (k : Nat) (hk : k < 256) :
    zcoef cd k = (zNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) % (q : Int)).toNat

theorem zrange_noble (cd : Nat → UInt8) (bs : Bytes) (j : Nat) (h : PolyOf cd bs j) :
    ZRange cd ↔ ∀ k, k < 256 → zGoodNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) = true
```

  The block returned by the kernel is thus the block of the polynomial that `responseN` transforms, and the kernel rejects exactly when `goodN` fails on one of its 256 coefficients.

How the record path is proved. [ks_draw_gen.py](tools/ks_draw_gen.py) cuts bytes [10032, 10965) of the kernel into a head, 24 draws, a middle part that loads the second half of the record and 25 draws, checks the shape of every draw and emits one theorem per draw, closed by `rfl`: its two copies as a function of the byte index, the destination and the offset (`Sem`). The address of a lane comes from a word stored at 2079 that holds the record word shifted right by five bits: `window` shows that bits 3 to 10 of the word read at 2049 + k are eight times byte k of the record word. `move_inv` proves one draw on lanes against `Ball.insertE`, `chain` composes consecutive draws under the invariant `DInv` (the two sign lanes and the lanes below a limit). The word stored at 2079 shares its first byte with lane 255: the invariant covers the lanes below 255 until draw 45 writes lane 255, and the indices j ≤ 207 + i < 252 of the first 45 draws never read it. `draw_run` gives the 256 lanes, `draw_words` the 64 words that `fwd_lift_ret` expects.

`ext1` of [Evm3](MLDSA/KS/Evm3.lean) gives the straight-line segments the instructions ADDRESS, EQ, LT, GT, NOT, BYTE, DIV, CALLDATACOPY and MCOPY, and `ext1_step3` shows that they agree with the pc-based model.

| Module | Statement |
|---|---|
| [Dec/Call](MLDSA/KS/Dec/Call.lean) | `fwd_raw`, `x2_dispatch`, `g2_dispatch`, `dfq65x2_response`, `dfq65g2_response`, `dfq65x2_raw`, `dfq65g2_raw`. |
| [Dec/DrawDefs, Dec/DrawData](MLDSA/KS/Dec/DrawData.lean) | The vocabulary of a draw, the generated instructions and draw theorems, `semA`, `semB`. |
| [Dec/Draw](MLDSA/KS/Dec/Draw.lean) | `move_inv`, `window`, `step_inv`, `chain`, `draw_code`, `draw_run`, `draw_words`, `fwd_draw`, `dfq65x2_draw`, `dfq65g2_draw`, `draw_noble`. |
| [Dec/Link](MLDSA/KS/Dec/Link.lean) | `zfld_field`, `zcoef_noble`, `zrange_noble`. |
| [Dec/Sample](MLDSA/KS/Dec/Sample.lean) | `noble_fold`, `draw_sample`. |

## Main statements of formal 2.5.0 (hint decoder of the forward kernel)

The verifier calls the forward kernel with 93 bytes of calldata for the hint section of a signature: the selector word, the 55 position bytes at 32 and the six running counts at 87. [Hint/Kernel.lean](MLDSA/KS/Hint/Kernel.lean) proves this path on the bytes [11305, 12145) of the kernel, from the first byte of the runtime, and [Hint/Spec.lean](MLDSA/KS/Hint/Spec.lean) states the result on the hint decoding of the base model.

```lean
theorem dfq65x2_hints_noble (E : Env3) (D : Dec.DispX E) (N : HintEntry E 1037)
    (hcode : CodeAt E.toEnv.code (1037 + 11305) hintBX) (hd : ∀ p, p ∈ hintDests → E.toEnv.jd (1037 + p) = true)
    (hsel : Dec.selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 93) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 192 ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m'))
```

`hintsNoble` is the hint decoding of [HintRows.lean](MLDSA/HintRows.lean), the one `Verify` of the base model calls. `idxOf cd` and `cntOf cd` are the calldata bytes 32 to 86 and 87 to 92. When the decoding succeeds, the contract returns 192 bytes and bit k of word r is bit k of row r: this is the hypothesis `hmask` of the tail theorems, on the returned bytes. When it fails, the contract returns the word 1. `dfq65g2_hints_noble` is the same statement with the kernel at 40162, and `fwd_hints_noble` the statement for the kernel at any place `kb`.

- Head ([Hint/Counts.lean](MLDSA/KS/Hint/Counts.lean)). `head_ok`: the word tested by the first JUMPI is zero exactly when the six counts do not decrease, the last one is at most 55 and every position byte from the last count on is zero. `split_ok`: the second test takes the short path exactly when every row holds fewer than 32 positions. `cw_bytes`, `dw_bytes` and `dw8_bytes` give the bytes of the count word, of the word of row sizes and of its multiple by 8 that the rows read with BYTE.
- Order test ([Hint/Carry.lean](MLDSA/KS/Hint/Carry.lean)). The kernel compares all neighbouring positions of a 32-byte window with one subtraction, `(w >> 8) - w`, and reads the borrows through the constant `KH = (2^256 - 94) / 255`. `flag_iff` gives the borrow of one byte, `g_zero` the test of a row: after the shift that keeps the comparisons inside the row, the word is zero exactly when the positions increase strictly.
- Rows ([Hint/Rows.lean](MLDSA/KS/Hint/Rows.lean)). The mask of a row is built by a chain of 31 blocks, each of which sets the bit named by one byte of the window; the kernel enters the chain by a computed jump at the block of the row size. `small_row` covers a row of at most 31 positions, `big_row` a row of 32 to 55 positions, read as two windows that share one position. Both give the mask as `orRange`, the OR of `2^position` over the row, and the order condition `RowInc`.
- Code ([Hint/Frame.lean](MLDSA/KS/Hint/Frame.lean)). The decoder holds 30 two-byte addresses of the kernel, so its bytes differ between the two runtimes. The instructions are written once as a function of the place `kb` of the kernel (`pieces kb`, 98 pieces). `hint_code` checks in the Lean kernel that they assemble to the 840 bytes of each runtime (`hintBX` and `hintBG`, read from the artifacts by `tools/ks_hint_gen.py`). `dests_valid`: the jump destinations that the proof assumes (`hintDests`) are JUMPDESTs of both runtimes under the jump destination analysis of the whole code. `seg` runs one piece, `chain_run` the chain from any block, `into_chain` the computed jump.
- Runs ([Hint/Kernel.lean](MLDSA/KS/Hint/Kernel.lean)). `fast_row` and `slow_row` run one row on each path: the mask is appended to memory when the row is in order, and the run reaches the reject block otherwise. `rows_run` composes the six rows, `hints_from` adds the head, `fwd_hints` the entry of the kernel and its size test, `dfq65x2_hints` and `dfq65g2_hints` the dispatch of the runtime. They are stated on `HintAcc` (counts, padding and order of each row) and `HintOut` (the six masks).
- Base model ([Hint/Spec.lean](MLDSA/KS/Hint/Spec.lean)). `hints_noble`: `hintsNoble` returns rows exactly when `HintAcc` holds, and row r is then the bits of the mask r. `dense_slice` and `slices_spec` are the same facts for one row and for the list of rows.

## Main statements of formal 2.6.0 and 2.6.1 (challenge stage of the host of DFQ65X2)

The host is compiled from [tail/DFQ65X2.sol](../tail/DFQ65X2.sol). Its last stage before the tail, bytes [22241, 22408), [22435, 22915) and [23082, 23490) of the runtime, calls the SHAKE helper on the 48 bytes of c̃, forms the draw record (`_prepareChallenge65K`, `filterDraws`), calls the forward kernel on it, stores the address of the terminal kernel, the address of the helper and two words of c̃, and jumps to the tail at 13182. At 22241 the stack holds the address `slot` of the challenge block (13600 in the deployed layout), the address `fw` of the kernel, the calldata offset of the signature and the address of the helper.

```lean
def RecOK (K out : List Nat) : Prop :=
  K.length = 160 ∧ (∀ v ∈ K, v < 256) ∧ Dec.selector (cdOfL K) = 0xface6501 ∧
    ∀ i, i < 49 → DrawOK (cdOfL K) i ((accepted 49 207 (out.drop 8)).getD i 0) (sgnOf out / 2^i % 2)

theorem stage_run (E : Env3) (T : Nat) (hT : T < 2^256) (C : RecCode E T) (slot fw sigoff helper : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2272 ≤ slot) (h2 : slot < 2^64) (h3 : sigoff < 2^64)
    (hh : helper < 2^256) (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem mem (slot + 32) 48) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (hno : (accepted 49 207 (out.drop 8)).length = 49) :
    ∃ K, RecOK K out ∧ ∀ out2, E.toEnv.call fw K = some out2 → out2.length = 2048 → (∀ v ∈ out2, v < 256) →
      ∃ M m', Reach3 E (.run ⟨22241, slot :: fw :: sigoff :: helper :: R, mem, rds⟩, m)
          (.run ⟨13182, R, M, 2048⟩, m') ∧
        (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
        wordAt M 2208 = cdword E.toEnv.cd sigoff ∧ wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16) ∧
        (∀ j, j < 2048 → M (slot + j) = out2.getD j 0) ∧
        ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a
```

`out` is the output of the helper: eight bytes of signs, then 128 candidate bytes. `accepted 49 207` is the rejection sampling of SampleInBall as a filter on a list (Dec/Sample.lean), `sgnOf out` the number written by the eight sign bytes, first byte lowest, and `DrawOK` the well-formed record of formal 2.4.0. `hno` says that the 128 candidates supply the 49 draws. Otherwise the host refills the challenge with a full sampler; this path is not proved. T is the operand of the PUSH32 at 22351, zero in the artifact, where the constructor writes the address of the terminal kernel.

```lean
theorem stage_challenge ... (hc : sampleNoble .l65 (sgnOf out) (out.drop 8) = some c) (callee : List Nat → Env3)
    (hcal : ∀ K, (callee K).toEnv.cd = cdOfL K ∧ (callee K).cdsize = K.length ∧ Dec.DispX (callee K) ∧
      Dec.DrawCode (callee K) 1037)
    (hself : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call fw K = some B ∧ ∀ v ∈ B, v < 256) :
    ∃ M m', Reach3 E (.run ⟨22241, slot :: fw :: sigoff :: helper :: R, mem, rds⟩, m)
        (.run ⟨13182, R, M, 2048⟩, m') ∧
      (∀ a, M a < 256) ∧ wordAt M 2144 = T ∧ wordAt M 2176 = helper ∧
      wordAt M 2208 = cdword E.toEnv.cd sigoff ∧ wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16) ∧
      BlockOK c (readMem M slot 2048) ∧
      ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a
```

`stage_challenge` has the hypotheses of `stage_run`, with `hno` replaced by `hc`: the scalar sampler of the base model draws c from the output of the helper. The kernel is the contract itself. `callee K` is the frame of a call with calldata K, and `hself` says that a call of `fw` returns what a run of this frame returns. The conclusion gives the facts that `dfq65x2_tail` reads at 13182 for the challenge: the block of c at `slot`, the two addresses, the words of c̃ at 2208 and 2240, a memory of bytes, and the rest of the memory as it was before the stage.

```lean
theorem stage_tail (key : Key) (z : Nat → Poly) (h : Rows) (H : List Nat → List Nat) (E : Env3) (T : Nat) ...
    (hH : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)) ...
    (hc : sampleNoble .l65 (sgnOf (H (readMem mem 13632 48))) ((H (readMem mem 13632 48)).drop 8) = some c) ...
    (hz : ∀ j, j < 5 → BlockOK (z j) (readMem mem (3360 + 2048 * j) 2048))
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt mem (3168 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hTm : ∀ I, E.toEnv.call T I = runCode termImage I) (dir : Nat → List UInt8)
    (hS : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I = runCode (slabCode key 1 cc ++ dir cc) I) :
    let u : Nat → Poly := fun j => if j < 5 then z j else c
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem mem 2528 64 ++ w1)
    ∃ m', Reach3 E (.run ⟨22241, 13600 :: fw :: sigoff :: helper :: R, mem, rds⟩, m)
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32 ∧
            readMem (fun a => (E.toEnv.cd a).toNat) (sigoff + 16) 32 = (out.drop 16).take 32
          then readMem mem 2272 32 else readMem mem 2304 32), m')
```

`stage_tail` (formal 2.6.1) is `stage_challenge` followed by `dfq65x2_tail`, with `slot` = 13600. Its hypotheses on the memory at 22241 are what the earlier stages of the host leave there: the forward blocks of the five polynomials of the response at 3360 (`hz`, the conclusion of `dfq65x2_response` for each call), the six mask words of the hints at 3168 (`hmask`, the conclusion of `dfq65x2_hints_noble`), µ at 2528, the addresses of the key contracts at 2336 and the two return words at 2272 and 2304. The 48 bytes of c̃ are read in the calldata at `sigoff`. The verifier returns the word at 2272 exactly when they are the first 48 bytes of the helper output on µ followed by Noble's w1 encoding of the six rows, computed for the response, the hint rows and the challenge that `sampleNoble` draws from the helper output on c̃.

- Test of the 32 candidates of a window ([Rec/Filter.lean](MLDSA/KS/Rec/Filter.lean)). The host compares 32 candidate bytes w with 32 bounds B by one subtraction, `0x80..80 and w and (B - w)`; every byte of B is at least 128. `sub_byte` gives a byte of the difference with its borrow, `flag_byte` shows that the flag of a byte is the borrow out of this byte. `flags_zero`: no flag exactly when every candidate is at most its bound. `flags_first`: the lowest flag marks a candidate above its bound, although a borrow can raise flags above it. `low_mask` and `splice`: the mask `F xor (F - 1)` and the update of the window replace this byte and the bytes after it.
- Removal of one candidate ([Rec/Greedy.lean](MLDSA/KS/Rec/Greedy.lean)). `accepted_del`: a candidate above the bound of the place where it stands in the stream is skipped by the sampler, whatever precedes it, because the bound of a draw grows with its index. The host removes such candidates one at a time in an order that differs from the order of the sampler; the accepted bytes are the same. `accepted_take`: candidates that all pass at their place are the first accepted bytes.
- Loop ([Rec/Loop.lean](MLDSA/KS/Rec/Loop.lean)). `LInv` is the invariant of a filter after r removals: the window followed by the untouched memory gives the same accepted bytes as the stream at the start (`linv_step`). `loop_run` runs the loop from either of its two tests to the return of the filter; the two filters (bounds 207 to 230, then 231 to 255) are two instances of it (`LoopAt`). The loop ends because the stream still holds the accepted bytes.
- Words of the record ([Rec/Words.lean](MLDSA/KS/Rec/Words.lean)). `idx_word`: `(M3 xor w) + M4` adds byte by byte, because no byte overflows. `spr0`, `spr1`, `spr2` (closed by `decide`): one byte of sign bits times a constant spreads its eight bits over eight bytes. `sign_word`, `sign_word2`, `last_sign` and `sgn_bit` give the 49 sign bytes of the record as the bits of the sign number.
- Code ([Rec/Code.lean](MLDSA/KS/Rec/Code.lean), generated by `tools/ks_rec_gen.py`). The four regions are cut into 22 straight-line segments between JUMPDEST, JUMP, JUMPI, STATICCALL and RETURNDATASIZE. For each segment, `k<pc>` checks that its assembly is the slice of the region (`decide +kernel`) and `r<pc>` states what it computes on a symbolic stack and memory. The generator executes the segment symbolically and Lean checks the result against its own semantics by `rfl`. `RecCode` collects the hypotheses on the code: the four regions, the PUSH32 of T, the jump destinations.
- Stage ([Rec/Stage.lean](MLDSA/KS/Rec/Stage.lean), [Rec/Challenge.lean](MLDSA/KS/Rec/Challenge.lean)). `filter_run` is one filter from entry to return. `batch1` and `batch2` read the 49 accepted bytes in the two final windows, `record_ok` turns the four words into `DrawOK`, `frame_chain` states which memory the stage leaves unchanged. `noble_len` relates `sampleNoble` to `accepted`.

The segment model gains ISZERO and GAS (`ext1` and `ext1_step3` of [Evm3.lean](MLDSA/KS/Evm3.lean)).

## Main statements of formal 2.7.0 (DFQ65X2: `verify(bytes,bytes32,bytes)` from the first byte to RETURN)

[Host/Verify.lean](MLDSA/KS/Host/Verify.lean):

```lean
theorem dfq65x2_verify (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : coreNoble .l65 (xofOf H) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf')
```

The run starts as a call frame does: first byte of the runtime, empty stack, zero memory, no return data. It ends in RETURN with the 32 bytes `verdict b`: the selector 0x024ad318 followed by 28 zero bytes when b is true, 0xffffffff followed by 28 zero bytes when b is false.

- The calldata (`Abi3`, `hm`, `hs`). The selector is 0x024ad318 and no value is sent. `po` and `so` are the two offsets of the ABI encoding. The first byte string, the key argument, is empty. The second one is the signature `sig`: its length word is at 4 + so and its bytes follow. The 32 bytes at 36 are the message `msg`. `Abi3` also lists the bounds that the ABI decoder checks (the calldata holds both strings, its size is below 2⁶⁴). For calldata outside `Abi3` the bytecode reverts; this is not stated.
- The base model. `coreNoble .l65 (xofOf H) key msg sig []` is the verification of [MLDSA/Verify.lean](MLDSA/Verify.lean) for the expanded key `key`, the message, the signature and the empty context: length of the signature, hint decoding, norm of the response, µ, challenge, w1, comparison with c̃. `verifyNoble` is `expandNoble` followed by `coreNoble`. `xofOf H` is the XOF given by the helper, whose answer on an input is `H`: `hash I n` is the first n bytes of `H I`, and the tape of the challenge is `H c̃`, eight sign bytes and 128 candidates. With H the first 136 bytes of SHAKE256, this is the XOF of ML-DSA cut after one block.
- `some b`. The base model returns `none` when the 128 candidates do not supply the 49 draws of the challenge. The host then refills the challenge with a full sampler. This statement says nothing for such a signature; `dfq65x2_verify_n` of formal 2.11.0 covers it.
- The public key. `dfq65x2_verify_noble` is the same statement with `verifyNoble .l65 X0 pk msg sig [] = some b` in place of `hb`, for a public key `pk` whose expansion `expandNoble .l65 X0 pk` is `key` and an XOF `X0` that the helper computes (`XofOf X0 H`: the hashes of 64 and 48 bytes are prefixes of `H I`, and the tape of the challenge is `H c̃`). That the deployed key contracts are those of this expansion is the key registration, outside the proof.
- The frame (`HostEnv`). The code is the deployed runtime: the regions of the host that the paths run (`HostCode`), the challenge stage (`RecCode`), the glue and the inlined inverse kernel, with the operands that the constructor writes as parameters: `impl` (the address of deployment, place 0), `helper` (448, 793 and 21963), `hash` (482 and 827), `fw` (21996) and `T` (22351). The helper has the code hash `hash` and answers `H I`, 136 bytes. The terminal kernel at `T` is `termImage` followed by any bytes. Storage slot 0 holds the address `addr 0` of the root key contract, whose code holds at 22074 the addresses `addr 1`, `addr 2`, `addr 3` and tr. The contract at `addr cc` is the slab code of `key` for contract cc followed by any bytes.
- The calls of the forward kernel (`SelfCall`). The host calls `fw` six times before the challenge stage and once in it. `fw` is the contract itself. `callee K` is the frame of such a call with calldata K: it holds the code of the kernel (`KernelCode`: dispatch, response decoder, record replay, hint decoder), and a call of `fw` on K returns the bytes that a run of this frame returns. The model has no call stack; this hypothesis stands for it, as `hself` does in `stage_challenge`.
- Two ways into the host. The runtime starts by comparing the executing address with `impl`. At `impl` it tests the selector of the kernel and enters the host for any other selector. At another address it enters the host at once: this is a DELEGATECALL from a proxy, the deployment of `slab/random.mjs` and `glam/mkscen.mjs`, where slot 0 of the proxy holds the root address. The statement assumes neither case (`pHeadSelf`, `pHeadOther`). `E.sload`, `E.callvalue` and `E.self` are the storage, the value and the address of the executing account.

`Reach4` belongs to [Evm4](MLDSA/KS/Evm4.lean): a state of Evm3 with the bytes returned by the last STATICCALL, which RETURNDATACOPY reads. Every other instruction runs as in Evm3, and `lift4` carries the earlier statements over. Evm3 gains CALLVALUE, SLT, EXTCODEHASH, SLOAD and EXTCODECOPY, with the value, the storage, the code hashes and the code of the other accounts as fields of `Env3`.

What the frame does, and where each part is proved:

| Stage | Bytes of the runtime | Statement |
|---|---|---|
| Entry | [0, 74), [699, 1036), [21557, 21614) | `entry_run` ([Host/Entry](MLDSA/KS/Host/Entry.lean)): dispatch, selector, ABI decoder, to the test of the signature length. `entry_length`: another length than 3,309 returns the failure word. `entry_setup`: the code hash of the helper, the empty key argument, the transcript header (length 98, two zero bytes, the message) and the two return words at 2272 and 2304. |
| Decode | [21614, 21962) | [Host/Decode](MLDSA/KS/Host/Decode.lean). The host calls the kernel on the hint section (`kHint`, 93 bytes) and on each polynomial of the response (`kPoly`, 644 bytes). `decode_reject`: when the kernel answers the 32-byte word 1 to one of the six calls, the host reads it with RETURNDATACOPY and the frame returns the failure word. `decode_accept`: otherwise the six mask words are at 3168, the five forward blocks at 3360, c̃ at 13632. |
| Message hash | [21962, 22086), [22951, 22998) | `mu_run` ([Host/Mu](MLDSA/KS/Host/Mu.lean)): SLOAD of the root address, EXTCODECOPY of the directory, tr in front of the transcript, call of the helper; µ is at 2528. |
| Challenge and tail | [22241, 23490), [13182, 21557) | `stage_tail` of formal 2.6.1. |
| Base model | | [Host/Model](MLDSA/KS/Host/Model.lean): `kHint_idx`, `kHint_cnt` and `kPoly_poly` (the calldata of the six calls is the hint section and the polynomials of `sig`), `good_iff` (the five range checks are `goodN`), `signs_of`, `draws_of` (sign word and candidates), `cmp48` (the two word comparisons of the tail are the comparison of the 48 bytes of c̃), `core_cases` (the outcomes of `coreNoble`). |

How a path is proved. [tools/ks_host_gen.py](tools/ks_host_gen.py) follows the path of an accepted signature from the first byte of the runtime, with the branches of each JUMPI given, and cuts it into pieces at 39, 792, 21652, 22039 and 22241; the rejection paths start at 21652. It writes [Host/Code.lean](MLDSA/KS/Host/Code.lean), the regions and their straight-line segments with the theorems `k<pc>` and `r<pc>` as in formal 2.6.0, and [Host/Paths.lean](MLDSA/KS/Host/Paths.lean), one theorem per piece (13 pieces for this entry). A piece starts from a stack of variables, the literals of the path kept (return addresses, constant offsets). Its hypotheses are the conditions of the JUMPI on the path, the results of the calls and the bound of RETURNDATACOPY; its conclusion is the stack, the memory and the return data at the end. The proof is a chain of steps (`Evm4.run_seg`, `run_jump`, `run_jumpi_yes`, `run_jumpi_no`, `run_call`, `run_rdsize`, `run_rdcopy`, `run_imm`), each checked by Lean against the bytes of the region. The generator is not trusted: a wrong state or a wrong hypothesis fails the check.

The memory at the end of a piece is a nest of writes at constant addresses. [Host/Mem](MLDSA/KS/Host/Mem.lean) reads one byte through it: each write misses the address or supplies the byte, and `omega` decides which (`memr`). The stage files restate each piece with the conditions discharged from `Abi3` and from the results of the calls, and give the facts that the next stage reads.

## Main statements of formal 2.8.0 (DFQ65X2: `verify(bytes,bytes,bytes,bytes)`, the entry with a context)

[Host/Ctx.lean](MLDSA/KS/Host/Ctx.lean):

```lean
theorem dfq65x2_verify_ctx (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (h800 : 66 + ctx.length + msg.length ≠ 800)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : coreNoble .l65 (xofOf H) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf')
```

This is the function of FIPS 204 with a context: `verify(bytes pk, bytes m, bytes signature, bytes ctx)`, selector 0x067874cf. `HostEnv` is the frame of formal 2.7.0, entered directly or by DELEGATECALL. `verdictC b` is the 32-byte word 1 when b is true and the word 0 when b is false. `coreNoble` hashes tr, a zero byte, the length of the context, the context and the message.

- The calldata (`Abi4`, `hm`, `hs`, `hc`). Four offsets follow the selector. The key argument is empty; the message, the signature and the context are byte strings of any offsets inside the calldata, the message of any length.
- `hsl`. This entry reverts on a signature of another length (`InvalidSignatureLength`), where the entry of formal 2.7.0 returns the failure word. The revert is stated in formal 2.9.0 (`verify4_length`).
- `hcl`. A context of more than 255 bytes reverts (`ContextTooLong`, `verify4_ctx` in formal 2.9.0); `verifyNoble` of the base model returns `none` for it.
- `h800`. The transcript holds 66 bytes and the context and the message. The helper reads an input of exactly 800 bytes as a raw permutation, so the host hashes such a transcript through its own sponge (`_shake256Prefix64Compact`). Formal 2.10.0 proves this path (`dfq65x2_verify_ctx_any`, below).
- `some b`, as in formal 2.7.0: the refill of the challenge is outside this statement (see formal 2.11.0).

The entry decodes the four strings ([283, 593) of the runtime, with the ABI helper at 21568), checks the length of the signature, the code hash of the helper, the empty key argument and the length of the context, and writes the transcript: `entry_runC`, `entry_setupC`, and `e6c_read` for the memory, where the context and the message are calldata copies of variable length. From there the frame runs the code of the other entry with other return addresses on the stack. The generator follows this path too and writes its ten pieces (`pEnterC`, `pSetupC`, `pDecodeC`, `pMuC`, `pRejectC0` to `pRejectC5`); `decode_rejectC`, `decode_acceptC` and `mu_runC` restate the stages on them, with the lemmas of Host/Decode and Host/Mu on the calls and on the memory unchanged. A rejection of the kernel returns the word 0. `transcript_eqC` identifies the hashed bytes with `msgN key.tr ctx msg`, and `core_cases` of Host/Model holds for any context. `dfq65x2_verify_ctx_noble` states the result against `verifyNoble` on the public key, as `dfq65x2_verify_noble` does; the bound on the context then follows from `verifyNoble`.

## Main statements of formal 2.9.0 (DFQ65X2: the calls that the host refuses, soundness on any calldata)

[Host/Revert.lean](MLDSA/KS/Host/Revert.lean) and [Host/Total.lean](MLDSA/KS/Host/Total.lean):

```lean
theorem verify3_dec (E : Env3) (impl helper hash fw : Nat) (C : HostCode E impl helper hash fw)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    (∃ po so pl sl, Dec3 E po so pl sl) ∨ RunEnd E ⟨0, S, mem, rds⟩ buf (.rev [])

theorem dfq65x2_verify_sound (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      coreNoble .l65 (xofOf H) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false

theorem dfq65x2_verify_ctx_sound ... (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize)
    (hsz : E.cdsize < 2^64) (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      (66 + cl + ml = 800 ∨
        coreNoble .l65 (xofOf H) key (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) ≠ some false)
```

`Dec3 E po so pl sl` is what the ABI decoder of `verify(bytes,bytes32,bytes)` accepts, in plain inequalities: no value, at least 100 bytes of calldata, and two byte strings of offsets `po`, `so` and lengths `pl`, `sl` that end inside the calldata. `Dec4` is the same for the four strings of the entry with a context. `Abi3` and `Abi4` of formal 2.7.0 and 2.8.0 are `Dec3` and `Dec4` with an empty key argument (`abi3_of_dec`, `abi4_of_dec`). `RunEnd E s buf r` is a run from the state `s` to the end `r` of the frame; `.rev d` is a revert with the data `d`. `errData s` is the four bytes of the error selector `s`. `Ends E r` is a run from the first byte of the runtime, with an empty stack, memory and return data. `cdBytes E off n` reads n bytes of the calldata.

The ends of the frame, with the theorem of each:

| Call | End |
| --- | --- |
| less than four bytes of calldata | revert without data (`host_nosel`) |
| a selector that the contract does not have | revert without data (`host_unknown`) |
| `f1600Helper()` | the address of the helper; revert without data with a value (`host_getter`) |
| `setKey(bytes)` | revert without data when the decoder refuses the calldata, with BadKeyLength() otherwise (`host_setkey`) |
| `verify(bytes,bytes32,bytes)`, calldata outside `Dec3` | revert without data (`verify3_dec`) |
| then a signature whose length is not 3,309 | the failure word, whatever the key argument and the helper are (`verify3_length`) |
| then a helper whose code hash is not the immutable | BadHelper() (`verify3_helper`) |
| then a key argument that is not empty | BadPubKeyBlob() (`verify3_key`) |
| `verify(bytes,bytes,bytes,bytes)`, calldata outside `Dec4` | revert without data (`verify4_dec`) |
| then a signature whose length is not 3,309 | InvalidSignatureLength() (`verify4_length`) |
| then a helper whose code hash is not the immutable | BadHelper() (`verify4_helper`) |
| then a key argument that is not empty | BadPubKeyBlob() (`verify4_key`) |
| then a context of more than 255 bytes | ContextTooLong() (`verify4_ctx`) |

Each row assumes that the rows above it for the same function do not apply. The statements of the dispatcher exclude the selector 0xface6501, which enters the forward kernel when the frame runs at the address of deployment.

- `hsz`. The decoder compares offsets and sizes as signed words. Below 2^64 bytes of calldata, which holds for any call, these comparisons are the unsigned ones.
- The decoder. It runs ten tests for `verify(bytes,bytes32,bytes)` and eighteen for the entry with a context: a value, the size of the head, and for each byte string its offset (at most 2^64 - 1), the place of its length word, its length (at most 2^64 - 1) and its end. `abi_arg_or` takes the four tests of one string in the order of the code and gives either the plain inequality or the first test that fails with the earlier ones passed. [tools/ks_host_gen.py](tools/ks_host_gen.py) writes one piece of path per failing test, from the dispatcher to REVERT ([Host/PathsRev.lean](MLDSA/KS/Host/PathsRev.lean), 46 pieces with those of the later tests, of the dispatcher, of the getter and of `setKey`). The generator now ends a piece on REVERT (`end_revert`) and takes one decision per visit of a JUMPI, since the decoder of a byte string is one subroutine entered several times.
- Soundness. `reach4_end_unique`: two ends of the same run are equal, because a state that has returned, reverted or failed does not move. An accepting run therefore excludes every row of the table, and the theorem of formal 2.7.0 or 2.8.0 for a rejected signature. What is left is `coreNoble ... ≠ some false`: the base model accepts the signature, or it has no answer because the first 128 candidates of the tape do not supply the 49 draws of the challenge. For the entry with a context the transcript of 800 bytes is the other open case in this statement; `dfq65x2_verify_ctx_sound_any` of formal 2.10.0 closes it, and the statements of formal 2.11.0 close the case of the tape. `dfq65x2_verify_sound_noble` and `dfq65x2_verify_ctx_sound_noble` state the conclusion with `verifyNoble` on a public key.

Hypotheses limited to the inputs that the code sends. The field `shake` of `HostEnv` said that the helper answers H, 136 bytes, on every input. The deployed helper answers an input of 800 bytes with the raw permutation, 800 bytes, so no deployment met this field. It now reads `∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)`; the proofs call the helper on 48 bytes, on 832 bytes and on the transcript, whose length is not 800 in the statements. `stage_tail` changes in the same way. `dfq65x2_tail`, `dfq65g2_tail` and `dfq65g3_tail` take the terminal on inputs of 12,288 bytes and the helper on the input of the last hash, as described in the section of formal 2.0.0. The conclusions are unchanged.

The differential test 18 runs 94 refused calls in revm, through the proxy and directly, and compares each end with its row of the table. It also calls the helper on 327 input lengths other than 800 against SHAKE256 of Python hashlib, and on 16 states of 800 bytes against a transcription of Keccak-f[1600].

## Main statements of formal 2.10.0 (DFQ65X2: a transcript of exactly 800 bytes, the sponge of the host)

[Host/Ctx800.lean](MLDSA/KS/Host/Ctx800.lean):

```lean
structure Perm800 (E : Env3) (H : List Nat → List Nat) (helper : Nat) (P : (Nat → Nat) → Nat → Nat) : Prop where
  perm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (P S))
  lanes : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64
  link : ∀ I, I.length = 800 → (H I).take 64 = shakeP P I 64
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0

theorem dfq65x2_verify_ctx_any (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : coreNoble .l65 (xofOf H) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf')

theorem dfq65x2_verify_ctx_sound_any ... (Y : Perm800 E H helper P)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      coreNoble .l65 (xofOf H) key (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false
```

`dfq65x2_verify_ctx_any` is `dfq65x2_verify_ctx` of formal 2.8.0 without the hypothesis `h800`. When the transcript does not have 800 bytes it is that theorem. When it has 800 bytes, the stage that computes µ is the sponge of the host, and the rest of the frame is unchanged. The statement has one more parameter, a function P on states of 25 lanes, and the hypotheses `Perm800` on it:

- `perm`. A state S is a function from the lane index to a lane below 2⁶⁴. `encState S` is its 800 bytes as the host writes them: lane i in the low eight bytes of the 32-byte word i, big endian, the 24 bytes above it zero. The helper, called on these bytes, answers the bytes of `P S`. This is what the deployed helper does on an input of 800 bytes, with P the permutation Keccak-f[1600].
- `lanes`. P returns lanes below 2⁶⁴.
- `link`. On an input of 800 bytes, the first 64 bytes of `H I` are those of `shakeP P I`. `shakeP` ([Host/Sponge.lean](MLDSA/KS/Host/Sponge.lean)) is the sponge of rate 136 around P: each full block is XORed into the first 17 lanes, little endian, and P is applied; the last block takes the byte 0x1f after the input and the bit 0x80 in its last byte; the output reads the lanes little endian. With P the permutation Keccak-f[1600] this is SHAKE256, so `link` says that H is SHAKE256 on these inputs, as `shake` of `HostEnv` says that the helper computes H on the others.
- `cdz`. The calldata reads as zero past its end, as in the EVM. The host clears the 800 bytes of its state with a CALLDATACOPY from `calldatasize()`.

The frame stays abstract in P, as it is in H. [Host/Keccak.lean](MLDSA/KS/Host/Keccak.lean) gives the permutation for the tests: `keccakL` is a transcription of Keccak-f[1600] on a list of 25 lanes and `keccakF` the same on functions. `keccakF_lt` proves `lanes` for it. `perm` (the helper in revm against `keccakF`) and `link` (`shakeP keccakF` against SHAKE256 of Python hashlib) are checked by test 19 on the inputs tried. The bytes of the helper are not proved. In this version the sponge of the base model ([MLDSA/Shake.lean](MLDSA/Shake.lean)) is not related to `shakeP keccakF` by a theorem; formal 2.12.0 proves this relation (`shake256_shakeP`), and `link` then holds by definition for the helper `shakeK`.

What the frame runs on this path, bytes [22086, 22241), [22915, 22951), [22998, 23037) and [24048, 24384) of the runtime:

| Step | Statement |
|---|---|
| Byte reversal of four lanes in one word (`_reverseFourCompact`, three mask-and-shift steps) | [Host/Swar.lean](MLDSA/KS/Host/Swar.lean). `swar_byte`: byte t of `swar w` is byte 8·(t/8) + 7 − t mod 8 of `w`. The proof runs the three steps on 256 abstract bits (`swarA_ok`, closed by `decide +kernel` with the parity form of the tail of formal 2.2.0) and reads one bit of the result. `lanes4`: the four lanes of a word of input, read little endian. |
| XOR of a block into the state (`_xorBlockCompact`) | [Host/Sponge.lean](MLDSA/KS/Host/Sponge.lean), [Host/SpRun.lean](MLDSA/KS/Host/SpRun.lean). `StAt M st S`: the memory holds the state S at `st`. `xor_chain` runs the four words of 32 bytes and the last lane of a block; `xorblock_mem` reads its result as `xorBlock S` of the 136 bytes of the block. |
| A full block: XOR, call of the helper on the 800 bytes of the state | `block_full`, with `perm`. |
| All full blocks | `blocks_run` ([Host/Ctx800.lean](MLDSA/KS/Host/Ctx800.lean)), by induction on their number; `absorbN_mem` reads the specification on the input held in memory. |
| The last block: copy of the rest, the byte 0x1f, the bit 0x80, XOR, call | `block_last`; `pad_mem` identifies the padded block. |
| Output: two words, each the byte reversal of four lanes | `sq_mem`: the 64 bytes written at 2528 are `squeeze S 64`. |
| The stage | `mu_run800`: from the end of the decode stage to the challenge stage. `mu_800` states it as `MuRun`, the interface that `ctx_core` of [Host/Ctx.lean](MLDSA/KS/Host/Ctx.lean) takes for the stage of µ; `mu_ne800` is the stage of formal 2.8.0 in the same form. |

The sponge leaves more in memory than the call of the helper does: its state at 22096 and the padded block at 22896, both above the transcript, and the free memory pointer moved from 22096 to 22896. `ctx_tail` restates the rest of the frame for any memory that agrees with the one of formal 2.8.0 on the bytes that the challenge stage and the tail read.

[tools/ks_host_gen.py](tools/ks_host_gen.py) writes the 17 pieces of this path in [Host/PathsSp.lean](MLDSA/KS/Host/PathsSp.lean). The loops are cut at each entry of the byte reversal and at each return from it, so that every piece is straight-line with a stack of variables: one piece from the head of the block loop to the first reversal, one per word of the XOR, one per return site. The generator follows these pieces without a concrete stack: it reads only the literals of the path and takes the shape of the stack at each cut from the previous piece. Evm4 gains MSTORE8.

## Main statements of formal 2.11.0 (DFQ65X2: the refill of the challenge)

[Host/BallN.lean](MLDSA/KS/Host/BallN.lean), [Host/Refill.lean](MLDSA/KS/Host/Refill.lean), [Host/Full.lean](MLDSA/KS/Host/Full.lean):

```lean
def blocks (P : (Nat → Nat) → Nat → Nat) : Nat → (Nat → Nat) → List Nat
  | 0, _ => []
  | n + 1, S => squeeze (P S) 136 ++ blocks P n (P S)

def tapeN (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) (ct : List Nat) : List Nat :=
  H ct ++ blocks P n (absorb P ct)

def xofN (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) : Xof := xofT H (tapeN H P n)

structure PermEnv (E : Env3) (helper : Nat) (P : (Nat → Nat) → Nat → Nat) : Prop where
  perm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (P S))
  lanes : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0

theorem dfq65x2_verify_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (n : Nat) (b : Bool) (hb : coreNoble .l65 (xofN H P n) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf')

theorem dfq65x2_verify_ctx_n ... (Y : Perm800 E H helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037) ...
    (n : Nat) (b : Bool) (hb : coreNoble .l65 (xofN H P n) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf')

theorem dfq65x2_verify_sound_n ... (Y : PermEnv E helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      ∀ n, coreNoble .l65 (xofN H P n) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false
```

The statements of formal 2.7.0 to 2.10.0 take the verdict of the base model for the XOF `xofOf H`, whose challenge tape is the answer of the helper on c̃: eight sign bytes and 128 candidates. The base model answers `none` when these candidates do not supply the 49 draws, and those statements then say nothing. The host handles such a signature with a second sampler (`_refillBall`), which draws the challenge again from the start of the tape and reads the tape block by block through its own sponge. The statements above cover both ways: the tape is `tapeN H P n ct`, and they hold for every n. With n = 0 they are the former statements (`tapeN_zero`).

- `tapeN`. `absorb P ct` is the state of the sponge of [Host/Sponge.lean](MLDSA/KS/Host/Sponge.lean) after c̃, and `blocks P n` reads n times 136 bytes, each after one more application of P. With H the first 136 bytes of SHAKE256 and P the permutation Keccak-f[1600], `tapeN H P n ct` is the first 136 (n + 1) bytes of SHAKE256 of c̃. This is the tape `shake256 seed (136 * blocksC)` of the concrete XOF `fips` of the base model ([MLDSA/Concrete.lean](MLDSA/Concrete.lean)) with n + 1 blocks. Test 20 checks the equality with Python hashlib through `kscheck`, for `keccakF`, and formal 2.12.0 proves it (`shake256_tape`).
- `n`. The base model answers `some b` once the tape supplies the 49 draws, and a longer tape gives the same challenge (`sample_prefix`). For a tape that never supplies them the host runs until the gas is spent. The model has no gas, no n gives `some b`, and the statements say nothing.
- `PermEnv` is `Perm800` of formal 2.10.0 without `link`: the helper answers the 800 bytes of a state with the state permuted by P, P returns lanes below 2⁶⁴, and the calldata reads as zero past its end (the refill clears the polynomial with a CALLDATACOPY from `calldatasize()`). `Perm800.permEnv` gives it from `Perm800`, which the entry with a context takes for its transcripts of 800 bytes.
- `hraw`. The frame of the kernel holds the bytes of the path that lifts a raw challenge (`Dec.RawCode`, formal 2.4.0). After a refill the host sends the polynomial itself, 2,080 bytes of calldata, where the other path sends a draw record of 160 bytes. These bytes belong to the same runtime; `HostEnv` states the code of the kernel for the three other calldata shapes.
- `HostCode` gains the two regions of the refill, [22409, 22435) and [23490, 24048), and the jump destination 22289 where the refill returns.
- Soundness. `dfq65x2_verify_sound_n` and `dfq65x2_verify_ctx_sound_n` conclude `≠ some false` for every n: when a `verify` function returns its success word, the calldata is well formed, the key argument is empty, the signature has 3,309 bytes (and the context at most 255), and the base model rejects the signature for no length of the tape. No case of the calldata or of the signature is left open in these statements.
- `dfq65x2_verify_n_noble`, `dfq65x2_verify_ctx_n_noble`, `dfq65x2_verify_sound_n_noble` and `dfq65x2_verify_ctx_sound_n_noble` state the same with `verifyNoble` on a public key, for an XOF X0 of the base model that meets `XofN X0 H P n`: its hashes of 64 and 48 bytes are prefixes of H, and its challenge tape is `tapeN H P n`.

What the frame runs on this path:

| Step | Statement |
|---|---|
| The challenge stage up to the refill: call of the helper on c̃, the two filters, the test of the cursor | `Rec.stage_pre` ([Rec/Refill.lean](MLDSA/KS/Rec/Refill.lean)), from 22241 to 22409. The filters of formal 2.6.0 run on the 128 candidates followed by the 64 zero bytes that the stage writes after them. `loop_runQ` and `filter_runQ` are the loop and the filter of formal 2.6.0 with one more invariant as a parameter. `ZInv` is this invariant: the bytes accepted so far are counted on the real candidates, and the window holds zeros beyond them. A zero passes every bound, so each filter ends (`accepted_zeros`). When the candidates supply fewer than 49 draws, the cursor of the second filter ends above the place that the test allows (`refill := gt(pos, add(p, 111))`), and the stage enters the refill. |
| Absorption of c̃ | `short_block`, `rf_absorb` ([Host/RfRun.lean](MLDSA/KS/Host/RfRun.lean)). The state takes 25 words at the free pointer. The block of c̃ is 48 bytes, the byte 0x1f and the bit 0x80: `_xorBlockCompact` stops after its second word and XORs the bit into lane 16. One call of the helper permutes the state, a second one on c̃ gives the first 136 bytes of the tape, a CALLDATACOPY clears the polynomial, and the eight sign bytes are reversed into one lane. |
| The candidates of one block | `rf_inner`, by induction on the bytes left in the block. The loop is the fold `fy` of [Host/BallN.lean](MLDSA/KS/Host/BallN.lean) on the index of the draw, the sign number and the polynomial: a byte j at most equal to the index i copies lane j to lane i, writes 1 or q − 1 in lane j by the low bit of the sign number, and shifts the signs (`poly_step`, `lane_copy`). |
| The next block | `rf_squeeze`: one permutation, then the 17 lanes of the rate written over the block, by four byte reversals of four lanes and one lane alone. `sq_bytes` reads them as `squeeze (P S) 136`. |
| All blocks | `rf_blocks`, by induction on the blocks left on the tape. `rf_run`: from 22409 to 22289, the memory holds the challenge of `sampleNoble` as 256 lanes of 8 bytes at the place of the polynomial (`PolyAt`) and is unchanged outside the stream, the polynomial, the state and the padded block. |
| The draws against the base model | `noble_fy`, `sample_fy`: when `sampleNoble` answers `some c` on a tape, the fold reaches the index 256 with c in the lane order of the kernel. `sample_first`: when the first 128 candidates supply the draws, the challenge of the tape of n blocks is the one of its first block, and the stage is the one of formal 2.6.0. |
| The call of the kernel and the tail | `Rec.stage_post`: the call with the selector word and the polynomial, and the 2,048 bytes of the answer copied to the slot. `Dec.dfq65x2_raw` of formal 2.4.0 gives the block. `Rec.tail_from` is the tail of `stage_tail` from 13182, stated on the memory at that place. |
| The stage as an interface | `StageTail` ([Host/Verify.lean](MLDSA/KS/Host/Verify.lean)): from 22241 to RETURN for a challenge c. `stageTail_rec` proves it on the path of the draw record, `stageTail_refill` on the path above, and `stageTail_n` for the tape of n blocks, by cases on its first block. `verify3_gen` and `ctx_core` take the tape and this interface as parameters. `dfq65x2_verify` and `dfq65x2_verify_ctx_any` are their instances for the tape H, with unchanged statements. |

[tools/ks_host_gen.py](tools/ks_host_gen.py) writes the 15 pieces of this path in [Host/PathsRf.lean](MLDSA/KS/Host/PathsRf.lean), cut at the head of each loop and at each entry and return of the byte reversal. The pieces of the XOR of a block (formal 2.10.0) keep the stack below their five entries as one variable, so that the sponge of the transcript and the refill share them. The pieces use BYTE, which the frame model already has.

No signature of the tests takes this path with SHAKE256: at least 80 of the 128 candidates would have to be rejected, and a candidate is rejected with probability at most 48/256. Test 20 forces the path in revm. The deployed runtime is placed at a second address with another helper in its operands, a contract that answers from a table and calls the real helper otherwise (the constructor accepts only the helpers of its list, which the test checks). For each signature the table answers c̃ with the sign bytes of SHAKE256(c̃) followed by 128 bytes 0xff, which the draw of index 207 rejects, and answers the states of the sponge with blocks: zero to two blocks of 0xff, then the candidates of SHAKE256(c̃). The challenge that the refill draws is then the one of SHAKE256(c̃), and both `verify` functions return the word of `@noble/post-quantum` on the 84 signatures of test 17, through a proxy and directly. With one block of the table replaced, a valid signature is rejected. This helper and this permutation are an instance of H and P in the statements; they are not SHAKE256.

## Main statements of formal 2.12.0 (DFQ65X2 against the base model with its SHAKE256)

[Host/ShakeLink.lean](MLDSA/KS/Host/ShakeLink.lean):

```lean
def shakeK (I : List Nat) : List Nat := shakeP keccakF I 136

theorem shake256_shakeP (I : List UInt8) (n : Nat) (hn : n ≤ 136) :
    (shake256 I n).map UInt8.toNat = shakeP keccakF (I.map UInt8.toNat) n

theorem shake256_tape (ct : List UInt8) (n : Nat) :
    (shake256 ct (136 * (n + 1))).map UInt8.toNat = tapeN shakeK keccakF n (ct.map UInt8.toNat)

theorem xofN_fips (blocksA n : Nat) : XofN (fips blocksA (n + 1)) shakeK keccakF n

theorem dfq65x2_verify_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf')

theorem dfq65x2_verify_sound_fips ... (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 (fips blocksA (n + 1)) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false
```

The statements of formal 2.7.0 to 2.11.0 are abstract in the helper: a function H for the hashes and a permutation P for the sponge of the host, with two hypotheses that relate them to an XOF of the base model, `link` (formal 2.10.0) and `XofN` (formal 2.11.0). For SHAKE256 these two were checked by test. This version proves them. `fips blocksA blocksC` is the concrete XOF of the base model ([MLDSA/Concrete.lean](MLDSA/Concrete.lean)): SHAKE128 for the matrix, SHAKE256 for the hashes, and SHAKE256 on 136 · blocksC bytes for the challenge tape, all from [MLDSA/Shake.lean](MLDSA/Shake.lean), which `tests/check_shake.py` compares with Python hashlib.

- `shakeK` is the helper of these statements: the first 136 bytes of the sponge specification of the host around `keccakF`. `shakeK_shake256`: on a list of bytes it is `shake256` of the base model on 136 bytes. `shake` of `HostEnv` quantifies over lists of numbers, and the EVM sends bytes.
- `shake256_shakeP` gives the first n bytes, n at most 136. `shake256_tape`: the tape `tapeN shakeK keccakF n` of formal 2.11.0 is `shake256` on 136 (n + 1) bytes.
- `xofN_fips`: the XOF `fips blocksA (n + 1)` meets `XofN` for `shakeK` and `keccakF`. `perm800_shakeK`: for `shakeK`, `link` of `Perm800` holds by definition, so the entry with a context takes `PermEnv` like the other one.
- `dfq65x2_verify_fips` and `dfq65x2_verify_ctx_fips`: a frame of the deployed code returns the verdict of `verifyNoble .l65 (fips blocksA (n + 1))` on the public key. `dfq65x2_verify_sound_fips` and `dfq65x2_verify_ctx_sound_fips`: `verifyNoble` with this XOF does not reject a call that returns the success word. `blocksA` and `n` are the two lengths that the base model leaves explicit, the blocks of SHAKE128 for a polynomial of the matrix and the blocks of the challenge tape. The statements hold for all of them, and `verifyNoble` answers `none` when one of them is too short.
- The hypotheses on the helper are `shake` of `HostEnv` with H = `shakeK` (and `shakeLen`, `shakeBytes`, which `shakeK_length` and `shakeK_lt` prove) and `perm` of `PermEnv` with P = `keccakF` (`permEnv_keccak` builds `PermEnv` from `perm` and `cdz`; `lanes` is `keccakF_lt`). The bytes of the helper are not proved. Tests 18 and 19 compare the helper in revm with SHAKE256 of Python hashlib, with `shakeK` of Lean and with `keccakF` of Lean.

The definitions of MLDSA/Shake.lean are private, and the base modules stay unchanged. Host/ShakeLink.lean holds copies of the text of `inject`, `padded`, `squeeze` and `sponge` (`kInject`, `kPadded`, `kSqueeze`, `kSponge`), as [Host/Keccak.lean](MLDSA/KS/Host/Keccak.lean) holds a copy of the round. `shake256_copy : shake256 bytes n = kSponge 136 bytes n` is proved by `rfl`: both sides unfold to the same term, with `smartUnfolding` off so that the two recursive functions are compared by their bodies. A copy that differed from the original would make this proof fail.

| Step | Statement |
|---|---|
| The permutation | `fnA a` reads the lanes of an array of the base model as numbers. `fnA_permute`: the 24 rounds of the base model are `keccakF` on these lanes. `kRound_size`: a round returns 25 lanes, by evaluation of its loops with `simp`. |
| One byte into the state | `byteL_inject`: `inject` XORs the byte into one byte of one lane. `byteL_inj`, `byteL_le64`, `byteL_xor`: a lane is its eight bytes, a lane of the specification (`le64`) holds the bytes of the block, and XOR acts byte by byte. |
| A block | `LInv a S R`: the array holds the state S with the bytes R of the current block XORed in, `xorBlock S R`. `lane_step`: one more byte. |
| The padding | `lane_pad`: the bytes 0x1f and 0x80 leave `xorBlock S (padBlock R)`, also when both fall on byte 135. |
| The absorption | `kPadded_fold`: the loop of `padded` as a fold (`kloop`, by induction). `absorb_fold`, by induction on the input: from a state that holds S with R, the fold ends on a state that holds some S' with the rest R', and `absorbN` of the specification from S is its last step from S'. `padded_absorb`: after one more permutation the state is `absorb keccakF`. |
| The output | `kSqueeze_range`: byte j of the output is read from the state after j / 136 + 1 permutations (`kIter`, `kByte`). `blocks_range`: m blocks of output are `blocks keccakF m`. |

## Main statements of formal 1.x (DFX)


[Verify.lean](MLDSA/KS/Verify.lean):

```lean
theorem dfx_verify_eq (H : Xof) (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    verifyDFX H pk msg sig ctx err padA padB = verifyNoble .l65 H pk msg sig ctx
```

`verifyDFX` expands the compact key, compiles its rows and runs the key-specific row arithmetic, the remaining six inverse layers, the hint and the w1 packing. The quantifiers are those of `serialized_fips` in the base project. `dfx_fips_call_eq` and `dfx_wallet_call_eq` give the return conventions of the two `verify` overloads with an empty key argument and a key registered from `pk`.

[RowCode.lean](MLDSA/KS/RowCode.lean):

```lean
theorem row_exec_layout (key : Key) (z : Vec) (c : Array Nat) (i : Nat) (cd : Nat → UInt8)
    (rest : List UInt8) (hz : ∀ j k, (z.getD j #[]).getD k 0 < q) (hc : Canonical c)
    (hl : Layout cd z c) :
    exec (rowImage (rowA key i) (rowT key i) ++ rest) cd =
      .returned ((List.range 2072).map (outByte (quartetOut key z c i)))
```

`rowImage` is the runtime of row i for this key, `rest` the directory and tr appended to row zero. `exec` decodes the bytes and runs them. For any calldata holding the Kronecker response words and the split challenge, the row returns the 2,072 bytes read by the shared inverse kernel. `quartetOut` is the function used by the model layer, so both layers describe the same values. `template_eq` shows that the program with zero key immediates is byte for byte the template of `pre.json`.

[Compose.lean](MLDSA/KS/Compose.lean):

```lean
theorem row_after_terminal (key : Key) (x : Nat) (c : Poly) (i : Nat) (tcd cd : Nat → UInt8)
    (rest : List UInt8) (hf : ForwardOut tcd (inputs x c)) (out : List Nat)
    (ht : exec termImage tcd = .returned out) (hh : HostCopy cd out) :
    exec (rowImage (rowA key i) (rowT key i) ++ rest) cd =
      .returned ((List.range 2072).map (outByte (quartetOut key (responseE .l65 x) (transformE false c) i)))
```

`termImage` is the terminal kernel, byte for byte the preimage of `K_JOIN_HASH` (`Term.template_eq`). The row input is no longer assumed: it is derived from the bytes the terminal returns. Two hypotheses remain. `ForwardOut` states what the forward kernel returns: for each of the six inputs (five decoded responses, then the challenge) and each quartet n, the four 64-bit lanes are at most `bound n`, and `sigma n` times each lane is congruent to Noble's forward NTT after six layers. `HostCopy` states the two `mcopy` of DFX.sol from the terminal output to the row arena.

[Inv/Kernel.lean](MLDSA/KS/Inv/Kernel.lean):

```lean
theorem inv_exec (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) :
    exec invImage cd = run cd tailOps (.running ⟨tailStack y, memCols y⟩)

theorem colWord_hint (p : Level) (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417) (c j : Nat)
    (hc : c < 8) (hj : j < 8) (l : Nat) (hl : l < 4) (h : Bool) :
    Phase.fromDigit p (Phase.digit (colWord (uu y) c j : Int) l) h =
      hintNoble p (Phase.residue (Phase.dot (Phase.inverse (outOf j))
        (Phase.operands (outOf j) (colV (uu y) c l) 0))) h
```

`invImage` is the shared inverse kernel, byte for byte `fast/inverse.hex` (`inv_template`). `CdIn cd y` says that window n of the calldata, at 24 + 32n, holds the four canonical lanes `y n 0..3`, which is what `row_exec_layout` gives. Up to the tail (hint bit permutation, cell extraction, correction, packing of the 128 output bytes) the kernel is proved: it leaves the 64 words of the last three layers in memory (62, read back by `memCols_read`) and on the stack (2). `uu y j c l` is lane l of slot c of block j after the octet layers, a closed form in residues of fixed-point products. `colWord_hint` decodes each 64-bit digit of a word with a hint bit as `Phase.fromDigit` does and obtains Noble's UseHint of the residue of the exact inverse weights.

## What is proved at each step

| Module | Statements and scope |
|---|---|
| [Arith](MLDSA/KS/Arith.lean) | `kron_dot`: one MUL of the 31-byte key word and the response word, then SHR 207, gives the exact five-column dot product for canonical inputs. `chal_lanes`: MUL by the 11-byte challenge word, then AND with the lane mask, keeps two products when bits 128 to 191 of the loaded word are zero. `trunc`: the truncated product of two lane pairs. |
| [Quartet](MLDSA/KS/Quartet.lean) | `quartetW` is the word computation of one quartet with the operand order of the bytecode. `quartet_eq` returns the canonical residues of the first two lazy inverse layers, for every key and every quartet. `constOK_all` checks the 64 sets of scales and PUSH19 multipliers against the inverse twiddles by `decide`. |
| [Layers](MLDSA/KS/Layers.lean) | `schedule_split` cuts Noble's inverse schedule after two layers. `two_layers` gives their closed form per quartet. `inverse_split` shows that the remaining six layers applied to the row outputs give `transformE true` of the matrix products. |
| [Verify](MLDSA/KS/Verify.lean) | `dfxRow_eq` equates a key-specific row of w1 with `evmRow`. `coreDFX_eq`, `dfx_verify_eq` and the call conventions follow. |
| [Evm](MLDSA/KS/Evm.lean) | Decoding, assembly and execution of straight-line code. `exec_assemble` shows that decoding inverts assembly and that bytes after RETURN are never executed. |
| [Forward](MLDSA/KS/Forward.lean) | `fwd_split` cuts the forward schedule after six layers. `two_fwd` gives the closed form of the last two layers per quartet, and `forward_split` reconstructs `transformE false` from quartet outputs given up to congruence. |
| [Mem](MLDSA/KS/Mem.lean) | Words read back after a sequence of MSTOREs: `read_last` for the last store covering a range. |
| [Terminal](MLDSA/KS/Terminal.lean) | The 64-quartet program with its PUSH27 roots. `term_exec` executes the decoded image for all calldata. `template_eq` checks the image against the generator output in TermData.lean. |
| [TermSpec](MLDSA/KS/TermSpec.lean) | `zv_read`, `cw_read0`, `cw_read1`: Kronecker words and split challenge words read from the final memory. `tv_eq`: MUL by the root then MOD q keeps the products of weight at most 3, given the lane bounds. `termOK_all` checks the 256 roots against sigma and the forward twiddles by `decide`. `out_spec` and `term_transform` give each output as the canonical forward NTT coefficient. `zv_kron` turns the OR chain into `kronZ`. |
| [Compose](MLDSA/KS/Compose.lean) | `layout_of_terminal` derives the row input from the terminal output. `row_after_terminal` chains the terminal and a row. |
| [Inv/Swar, Recover, Lanes](MLDSA/KS/Inv/Lanes.lean) | Words as four signed 64-bit lanes (`ipk`): ADD, SUB and MUL by a constant act lane by lane without hypothesis. `rec_ipk`: AND, MULMOD by q·2¹⁹², AND recovers `(r·x + s·y) mod q` in each lane under the bounds of Verity's `signedPair`, with signed carries between lanes. |
| [Inv/Octet, Blk10](MLDSA/KS/Inv/Octet.lean) | `oct_spec`: the eight stores of an octet of blocks 7 to 2 for any thirteen roots. `blk10_spec`: blocks 1 and 0, whose outputs partly stay on the stack. |
| [Inv/Phase0](MLDSA/KS/Inv/Phase0.lean) | The carry and error analysis of `MLDSA.Phase` for unlifted, signed operands, as deployed. `octet0_eq` is `Phase.octet_eq` without the 80q lift. |
| [Inv/Cols1, Cols2, ColSteps](MLDSA/KS/Inv/Cols1.lean) | One theorem per column: the eight words are `Phase.factored` of the operands plus the bias, modulo 2²⁵⁶, for any block values. |
| [Inv/Prog, Prefix, Run, Kernel](MLDSA/KS/Inv/Kernel.lean) | `inv_template` and `inv_plain`: the 24 generated parts assemble to the deployed bytes. `pre_run`, `cols_run`, `memCols_read` and `inv_exec` compose the segments. `colWord_cast` and `colWord_hint` give the digit semantics. |
| [RowCode](MLDSA/KS/RowCode.lean) | `rowProg` reproduces `build(True)` of [precompose.py](../kronecker/precompose.py). `row_exec` executes it for all immediates and all calldata. `row_exec_spec` and `row_exec_layout` connect it to `quartetOut` and give the byte layout. `template_eq` fixes the template. |

## Where testing takes over

For DFX, the proofs cover the per-key row programs and the terminal kernel as bytes, the inverse kernel as bytes up to its tail, and the rest of the pipeline as the existing model. For DFQ65X2, DFQ65G2 and DFQ65G3, the proofs cover as bytes the slab terminal, the key contracts, the inlined inverse kernel with its tail and the glue between the end of the forward kernel and RETURN; the link from the kernel residues to Noble's inverse NTT is proved. For DFQ65X2 and DFQ65G2 they also cover the forward kernel from the first byte of the runtime, for a response polynomial, for a challenge given as a draw record or as a raw refill and for the hint section: dispatch, response decoder with its range check, record replay, challenge lift, NTT body and hint decoder. For DFQ65X2 they cover both `verify` functions from the first byte of the runtime to RETURN (`dfq65x2_verify_n`, `dfq65x2_verify_ctx_n`), with the challenge drawn from the first 128 candidates or by the refill, and the calls that these functions refuse. The same theorems close the two links left open for the DFX inverse kernel: `inv_exec_noble` states that `fast/inverse.hex` returns Noble's w1 bytes of the row on its calldata windows.

Not proved at bytecode level:

- in the host of DFQ65X2: the reverts after a call that fails (the kernel, the helper), which the hypotheses on these contracts exclude, and the run of the refill on a tape that never supplies the 49 draws, which ends when the gas is spent;
- the hosts of DFQ65G2 and DFQ65G3;
- the constructors, which write the address of deployment, the helper, the hash of its code and the address of the terminal kernel into the runtime, and create the terminal kernel;
- the forward kernel of DFQ65G3, the same code with its temporaries kept on the stack by DUPN, SWAPN and EXCHANGE, which the model does not have;
- the SHAKE helper: that its bytes return `shakeK` on an input whose length is not 800 and `keccakF` on a state of 800 bytes.

The statements take what they do not prove as hypotheses. `dfq65x2_verify_fips` and `dfq65x2_verify_ctx_fips` (and `dfq65x2_verify_n`, `dfq65x2_verify_ctx_n`, of which they are instances) assume the code of the runtime with the operands of its immutables as parameters, the helper as the function `shakeK` on every input whose length is not 800 and as the permutation `keccakF` on a state of 800 bytes (in the abstract forms: a function H with 136 bytes of output and a permutation P, with `PermEnv` for the refill and `Perm800` for a transcript of 800 bytes), the terminal kernel and the key contracts at the addresses that the storage and the directory give, and, for the calls of the contract by itself, that the result of a call is the result of a run of the code (`SelfCall`). The tail theorems of DFQ65G2 and DFQ65G3 assume in addition what their hosts leave in memory: `ForwardOut` at the end of the forward kernel (or `BlockOK` on each block, which `dfq65g2_response` and `dfq65g2_draw` prove on the bytes that the kernel returns), the mask words (`dfq65g2_hints_noble`), µ, the return words and the addresses of the key contracts. The key registration (which addresses hold which key contracts, and that `key` is the expansion of a public key) is outside the proof, as for DFX.

`exec`, `Evm2`, `Evm3` and `Evm4` model the opcodes used by the proved code (Evm4 adds the return data of the last call and MSTORE8). Gas, the 1,024-item stack limit, memory expansion costs and the return data of a failed call are outside the model; a failed call leads to a revert in the deployed code, on paths that the statements do not use. The frames of the other contracts are not modelled: a call is a function from the address and the input to the output. The glue leaves seven words per row on the stack (42 in all) on top of the host's stack.

[tools/ks_check.py](tools/ks_check.py) checks these links by execution:

- For the 100 public keys of `PQCsignKAT_Dilithium3.rsp`, the Lean generator and `pre-key.mjs` emit the same 600 rows.
- On 64 runs, the Lean EVM model and revm (pyrevm 0.3.7, Cancun) return the same bytes for deployed rows and for templates patched with random immediates. Calldata is random or zero.
- On 32 runs of deployed rows in revm, with canonical responses and challenges laid out as by the terminal kernel and random bytes elsewhere, the output equals the bytes predicted by `row_exec_layout`. The runs include all-zero and all-(q−1) coefficients.
- The forward kernel `fast/forward.hex` meets `ForwardOut` in revm on 64 responses (including all-minimum and all-maximum fields) and 128 challenges, from draw records and from raw 2,048-byte refills.
- The entry conditions of the proved part of the forward kernel hold in revm: cut at the NTT body, the kernel returns the 64 words assumed by `fwd_body_ret` for 64 responses (lanes k·q + 2¹⁹ − field inside the intervals, `DELTA` on words 32 and 33); cut at the challenge lift, it returns the canonical coefficients assumed by `fwd_lift_ret` for 128 challenges (draw records and raw refills); 64 responses with one field outside [197, 2²⁰ − 197] are rejected.
- On 8 runs, the Lean EVM model and revm return the same bytes for the terminal kernel, on random calldata and on forward outputs.
- On 16 runs of the full chain in revm (forward kernel, terminal kernel, the host copy, deployed row), the row output equals the prediction of `row_after_terminal` for the decoded responses and the transformed challenge.

- On 16 runs, the Lean EVM model and revm return the same 128 bytes for the inverse kernel, on canonical row windows (random, all-zero, all-(q−1) lanes) with a random hint word, and on random calldata.

Use `python3 formal/tools/ks_check.py --keys 100 --exec 512 --spec 256 --forward 512 --terminal 64 --chain 256 --inverse 256` for a longer run.

- For 8 public keys, the Lean generator (`slabCode`, one and two slabs per contract) and the deployment compilers `slab/key.mjs` and `slab/keyg.mjs` emit the same 32 and 16 key contracts.
- On 36 runs, the Lean EVM model and revm return the same bytes for the slab terminal (`slab/generated/terminal.hex`) and for key contracts of both shapes, on the records of the chain below and on random calldata.
- On 6 runs of the slab chain in revm (forward kernel, slab terminal, the four key contracts of one slab and the two of two slabs), every row word equals the one predicted by `slab_word` and `slab_quartet` for the decoded responses and the transformed challenge. The runs include all-minimum and all-maximum response fields.

Use `--slab-keys 100 --slab-chain 64` for a longer run of the last three.

- The runtimes of DFQ65X2 and DFQ65G2, placed in revm at the address that their first instruction pushes and called with the selector 0xface6501, return the bytes of `fast/forward.hex` on responses in range, responses out of range, raw challenges and draw records (32 runtimes with two addresses). Placed at another address they do not.
- On 256 runs, the frame model of Lean (`Evm3.runN3`, request `exec3` of `kscheck`: program counter, jumps, memory size, MCOPY, BYTE, CALLDATACOPY, ADDRESS) and revm return the same bytes for the forward kernel alone and through both runtimes: responses in and out of range, raw challenges, draw records (well formed and random), hint sections (well formed and random) and other calldata sizes.
- On 3,851 hint sections, the forward kernel in revm, alone and through both runtimes, returns the six masks of a transcription of `hintsNoble` when it accepts the section and the word 1 otherwise: rows of every size from 0 to 55 at each of the six places, random splits, two positions swapped or repeated, a non-zero byte after the last position, a count replaced by a random byte, a last count above 55 and random bytes (855 accepted, 2,996 rejected).
- On 128 runs in revm of the challenge stage of the host of DFQ65X2, with the helper `fast/f1600_65.hex` and a second copy of the runtime as kernel, the record left in memory carries the index and sign bytes of `DrawOK` for the bytes accepted from SHAKE256(c̃) computed by Python hashlib, the block at the place of the challenge is the one the kernel returns on this record, and the words at 2144, 2176, 2208 and 2240 are the ones stated by `stage_run`. The runtime is entered through a prologue written over its first bytes, and the tail is replaced by a RETURN of the memory.

- `verify(bytes,bytes32,bytes)` of DFQ65X2 in revm, from a deployment by the constructor of `artifacts/DFQ65X2.bin`. The deployed runtime is the artifact with nine PUSH32 operands written, at the places that the statements assume: the address of deployment at 0 and 21996, the helper at 152, 448, 793 and 21963, the hash of its code at 482 and 827, the terminal kernel at 22351; 33 zero bytes follow the 24,438 bytes of code. The terminal kernel that the constructor creates is `slab/generated/terminal.hex` followed by zero bytes, and the helper returns the first 136 bytes of SHAKE256. For a fresh key with its four key contracts (the root with the three other addresses and tr at 22074) and 6 signed messages, 48 signatures are sent through a proxy that DELEGATECALLs the verifier, with the root address in slot 0 of the proxy, and to the verifier itself: the valid one, one byte less, one bit flipped in c̃, in the response, in the hint section or in the message, a response field out of range, a last count above 55. The 32 bytes returned are the selector or 0xffffffff, left aligned, as `@noble/post-quantum` decides (42 rejections; no signature needs the refill of the challenge). Then 36 signatures of messages of 0 to 300 bytes under contexts of 0 to 255 bytes are sent to `verify(bytes,bytes,bytes,bytes)` the same two ways: valid, one bit flipped in c̃ or in the response, a last count above 55, a longer message, another context. The word returned is 1 or 0 as `@noble/post-quantum` decides (30 rejections). Four of them have a transcript of exactly 800 bytes, which the host hashes through its own sponge. Use `--host 64` for a longer run.
- The calls that the host of DFQ65X2 refuses, in revm, through the proxy and directly (94 calls). Without data: less than four bytes, an unknown selector, a value and, for `setKey` and both `verify` functions, a head that is too short and for each byte string an offset of 2^64, an offset whose length word is outside the calldata, a length of 2^64 and a length that ends outside the calldata. With the four bytes of the error: `setKey`, a key argument that is not empty, a helper whose code was changed after deployment and, with a context, another signature length and a context of 256 bytes. The order of the tests is the one of the statements. `f1600Helper()` returns the address of the helper.
- The helper `fast/f1600_65.hex` in revm returns the first 136 bytes of SHAKE256 (Python hashlib) on inputs of every length from 0 to 299 and of 27 other lengths below 3,000, none of them 800. On 16 inputs of 800 bytes that hold 25 lanes, one per 32-byte word, it returns Keccak-f[1600] of these lanes in the same layout.
- The sponge specification of the host and the permutation of the tests, through `kscheck`. `shakeP keccakF` of Lean, evaluated on lists (`shakeP_list`), returns the first 1, 64 and 136 bytes of SHAKE256 of Python hashlib on 24 input lengths: around the block boundaries (0, 1, 7 to 9, 135 to 137, 271 to 273, 680, 799 to 801, 1,088) and eight random lengths below 1,400. The helper in revm returns `shakeK` of Lean on the 23 inputs whose length is not 800, and `keccakF` of Lean on 16 states of 800 bytes: these are `shake` of `HostEnv` and `perm` of `PermEnv` for the statements of formal 2.12.0, on the inputs tried.
- The refill of the challenge in revm (test 20, described in the section of formal 2.11.0): with a helper that answers from a table, the 48 signatures of `verify(bytes,bytes32,bytes)` and the 36 of `verify(bytes,bytes,bytes,bytes)` take the refill over one to three more blocks, through the proxy and directly, and the word returned is the one `@noble/post-quantum` decides (72 rejections, 4 transcripts of 800 bytes). A valid signature is rejected when one block of the table is replaced and accepted when it is restored. Through `kscheck`, `tapeN` of Lean with `keccakF` and H the first 136 bytes of `shakeP keccakF` equals the first 136 (n + 1) bytes of SHAKE256 of Python hashlib on 21 cases (inputs of 0, 1, 48, 135, 136, 137 and 300 bytes; n = 0, 1, 3).

The slab terminal, the key contracts, the inlined kernels, the glue, the forward kernel body, its decoder, its record path, its hint decoder, the dispatch, the challenge stage and the regions of the host of DFQ65X2 are also checked against the deployed artifacts byte for byte (`ks_qterm_gen.py`, `ks_slab_gen.py`, `ks_inl_gen.py`, `ks_g3_gen.py`, `ks_fwd_gen.py`, `ks_dec_gen.py`, `ks_draw_gen.py`, `ks_hint_gen.py`, `ks_rec_gen.py` and `ks_host_gen.py` with `--check`).
