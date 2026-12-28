/- SPDX-License-Identifier: MIT
   L16k: the ABI rejection paths of `verify(bytes,bytes32,bytes)` of DFS44G3 / DFS44G3C and the headlines from
   the selector alone (the shape of L14a for DFQ44X2).

   * `abi3_of_ok`: a frame of the host code (`HCode`) whose selector is 0x024ad318, with 4 ≤ CALLDATASIZE < 2^64,
     that returns the success word has a well-formed calldata: `Abi3 E (cdword cd 4) (cdword cd 68) 2420`. Every
     failing ABI check of solc's decoder (CALLVALUE, the head size, the two offsets, the bounds of the two `bytes`
     arguments in the subroutine at 48427) jumps to 159 and REVERTs; a signature length other than 2420 returns the
     failure word (`pLength`); a non-empty key argument REVERTs with BadPubKeyBlob (504). The run to each check is
     L16d's `pEnter`, step for step.
   * `verify3_sel_final(_C)`, `dfs44g3(c)_correct_sel`: the success word ⇔ ∃ po so, `Abi3 E po so 2420` ∧ FIPS 204
     (resp. L7) accepts the message and signature read in the calldata. -/
import L16k.Final

set_option autoImplicit false
set_option linter.deprecated false

namespace L16k
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict cdBytes cdBytes_length cdBytes_at wslt_small)
open MLDSA.KS.Dec (selector)
open L16d.H
open L16i (CallModelM RefillSpec hS)

/-- From 159: JUMPDEST, PUSH0, DUP1, REVERT. -/
theorem rev159 (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) : RunEnd E ⟨159, S, mem, rds⟩ buf (.rev (readMem mem 0 0)) := by
  have s := run_jumpdest E 159 160 rfl S mem rds buf (byteAt E 33 hA C.a 126 91 159 (bA (126, 91) (by decide)) rfl)
  replace s := run_trans s (run_seg E 33 hA C.a 127 s160 2 k160 160 162 rfl rfl _ _ _ _ _ _ (r160 E _ _))
  exact run_end s (end_revert E 162 0 0 S mem rds buf (byteAt E 33 hA C.a 129 253 162 (bA (129, 253) (by decide)) rfl))

/-- **A frame of the host that returns the success word on the selector of `verify(bytes,bytes32,bytes)` has the
    calldata of that function, with an empty key argument and a signature of 2420 bytes.** -/
theorem abi3_of_ok (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2 ^ 64)
    (hok : Ends5 E xs (.ret (verdict true))) :
    Abi3 E (cdword E.toEnv.cd 4) (cdword E.toEnv.cd 68) 2420 := by
  have hsel' : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := hsel
  have NR : ∀ (st : St) (buf : List Nat) (r : Res), Run E ⟨0, [], fun _ => 0, 0⟩ [] st buf → RunEnd E st buf r →
      r ≠ .fail → Halted5 r → r = .ret (verdict true) := by
    intro st buf r s e hf hh
    exact (ends5_unique E xs _ _ hok (ends5_of E xs _ (end5_of_end E xs hf (run_end s e))) trivial hh).symm
  have nr159 : ∀ (pc c : Nat) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      E.toEnv.code pc = 0x57 → Run E ⟨0, [], fun _ => 0, 0⟩ [] ⟨pc, 159 :: c :: st, mem, rds⟩ buf → c = 0 := by
    intro pc c st mem rds buf hj s
    refine Classical.byContradiction fun hc => ?_
    have e := NR _ _ _ (run_trans s (run_jumpi_yes E pc 159 c st mem rds buf hj hc (C.jd 159 (by decide))))
      (rev159 E impl helper fw ksz kof C st mem rds buf) (by intro h; cases h) trivial
    cases e
  have r0 : Run E ⟨0, [], fun _ => 0, 0⟩ [] ⟨40, [impl], fun _ => 0, 0⟩ [] := by
    by_cases hs : E.self = impl
    · exact pHeadSelf E impl helper fw ksz kof C [] _ 0 [] (by rw [if_pos hs]; decide) (by rw [hsel']; decide)
        (by rw [hsel']; decide) (by rw [hsel']; decide)
    · exact pHeadOther E impl helper fw ksz kof C [] _ 0 [] (by rw [if_neg hs])
  have s := run_trans r0 (run_jumpdest E 40 41 rfl _ _ _ _ (byteAt E 33 hA C.a 7 91 40 (bA (7, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 33 hA C.a 8 s41 13 k41 41 54 rfl rfl _ _ _ _ _ _ (r41 E _ _))
  replace s := run_trans s (run_jumpi_yes E 54 58 _ _ _ _ _ (byteAt E 33 hA C.a 21 87 54 (bA (21, 87) (by decide)) rfl) (by rw [if_neg (show ¬ E.cdsize < 4 by omega)]; decide) (C.jd 58 (by decide)))
  replace s := run_trans s (run_jumpdest E 58 59 rfl _ _ _ _ (byteAt E 33 hA C.a 25 91 58 (bA (25, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 33 hA C.a 26 s59 15 k59 59 74 rfl rfl _ _ _ _ _ _ (r59 E _ _))
  replace s := run_trans s (run_jumpi_yes E 74 557 _ _ _ _ _ (byteAt E 33 hA C.a 41 87 74 (bA (41, 87) (by decide)) rfl) (by rw [hsel']; decide) (C.jd 557 (by decide)))
  replace s := run_trans s (run_jumpdest E 557 558 rfl _ _ _ _ (byteAt E 33 hA C.a 524 91 557 (bA (524, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 33 hA C.a 525 s558 4 k558 558 562 rfl rfl _ _ _ _ _ _ (r558 E _ _))
  have c562 := nr159 562 _ _ _ _ _ (byteAt E 33 hA C.a 529 87 562 (bA (529, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 562 563 rfl _ _ _ _ _ _ (byteAt E 33 hA C.a 529 87 562 (bA (529, 87) (by decide)) rfl) c562)
  replace s := run_trans s (run_seg E 33 hA C.a 530 s563 11 k563 563 574 rfl rfl _ _ _ _ _ _ (r563 E _ _))
  have c574 := nr159 574 _ _ _ _ _ (byteAt E 33 hA C.a 541 87 574 (bA (541, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 574 575 rfl _ _ _ _ _ _ (byteAt E 33 hA C.a 541 87 574 (bA (541, 87) (by decide)) rfl) c574)
  replace s := run_trans s (run_seg E 33 hA C.a 542 s575 17 k575 575 592 rfl rfl _ _ _ _ _ _ (r575 E _ _))
  have c592 := nr159 592 _ _ _ _ _ (byteAt E 33 hA C.a 559 87 592 (bA (559, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 592 593 rfl _ _ _ _ _ _ (byteAt E 33 hA C.a 559 87 592 (bA (559, 87) (by decide)) rfl) c592)
  replace s := run_trans s (run_seg E 33 hA C.a 560 s593 12 k593 593 605 rfl rfl _ _ _ _ _ _ (r593 E _ _ _))
  replace s := run_trans s (run_jump E 605 48427 _ _ _ _ (byteAt E 33 hA C.a 572 86 605 (bA (572, 86) (by decide)) rfl) (C.jd 48427 (by decide)))
  replace s := run_trans s (run_jumpdest E 48427 48428 rfl _ _ _ _ (byteAt E 48416 hE C.e 11 91 48427 (bE (11, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 48416 hE C.e 12 s48428 11 k48428 48428 48439 rfl rfl _ _ _ _ _ _ (r48428 E _ _ _ _ _))
  have c48439 := nr159 48439 _ _ _ _ _ (byteAt E 48416 hE C.e 23 87 48439 (bE (23, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 48439 48440 rfl _ _ _ _ _ _ (byteAt E 48416 hE C.e 23 87 48439 (bE (23, 87) (by decide)) rfl) c48439)
  replace s := run_trans s (run_seg E 48416 hE C.e 24 s48440 17 k48440 48440 48457 rfl rfl _ _ _ _ _ _ (r48440 E _ _ _ _ _))
  have c48457 := nr159 48457 _ _ _ _ _ (byteAt E 48416 hE C.e 41 87 48457 (bE (41, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 48457 48458 rfl _ _ _ _ _ _ (byteAt E 48416 hE C.e 41 87 48457 (bE (41, 87) (by decide)) rfl) c48457)
  replace s := run_trans s (run_seg E 48416 hE C.e 42 s48458 13 k48458 48458 48471 rfl rfl _ _ _ _ _ _ (r48458 E _ _ _ _ _ _))
  have c48471 := nr159 48471 _ _ _ _ _ (byteAt E 48416 hE C.e 55 87 48471 (bE (55, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 48471 48472 rfl _ _ _ _ _ _ (byteAt E 48416 hE C.e 55 87 48471 (bE (55, 87) (by decide)) rfl) c48471)
  replace s := run_trans s (run_jump E 48472 606 _ _ _ _ (byteAt E 48416 hE C.e 56 86 48472 (bE (56, 86) (by decide)) rfl) (C.jd 606 (by decide)))
  replace s := run_trans s (run_jumpdest E 606 607 rfl _ _ _ _ (byteAt E 33 hA C.a 573 91 606 (bA (573, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 33 hA C.a 574 s607 19 k607 607 626 rfl rfl _ _ _ _ _ _ (r607 E _ _ _ _))
  have c626 := nr159 626 _ _ _ _ _ (byteAt E 33 hA C.a 593 87 626 (bA (593, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 626 627 rfl _ _ _ _ _ _ (byteAt E 33 hA C.a 593 87 626 (bA (593, 87) (by decide)) rfl) c626)
  replace s := run_trans s (run_seg E 33 hA C.a 594 s627 15 k627 627 642 rfl rfl _ _ _ _ _ _ (r627 E _ _ _ _))
  replace s := run_trans s (run_jump E 642 48427 _ _ _ _ (byteAt E 33 hA C.a 609 86 642 (bA (609, 86) (by decide)) rfl) (C.jd 48427 (by decide)))
  replace s := run_trans s (run_jumpdest E 48427 48428 rfl _ _ _ _ (byteAt E 48416 hE C.e 11 91 48427 (bE (11, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 48416 hE C.e 12 s48428 11 k48428 48428 48439 rfl rfl _ _ _ _ _ _ (r48428 E _ _ _ _ _))
  have c48439_1 := nr159 48439 _ _ _ _ _ (byteAt E 48416 hE C.e 23 87 48439 (bE (23, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 48439 48440 rfl _ _ _ _ _ _ (byteAt E 48416 hE C.e 23 87 48439 (bE (23, 87) (by decide)) rfl) c48439_1)
  replace s := run_trans s (run_seg E 48416 hE C.e 24 s48440 17 k48440 48440 48457 rfl rfl _ _ _ _ _ _ (r48440 E _ _ _ _ _))
  have c48457_1 := nr159 48457 _ _ _ _ _ (byteAt E 48416 hE C.e 41 87 48457 (bE (41, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 48457 48458 rfl _ _ _ _ _ _ (byteAt E 48416 hE C.e 41 87 48457 (bE (41, 87) (by decide)) rfl) c48457_1)
  replace s := run_trans s (run_seg E 48416 hE C.e 42 s48458 13 k48458 48458 48471 rfl rfl _ _ _ _ _ _ (r48458 E _ _ _ _ _ _))
  have c48471_1 := nr159 48471 _ _ _ _ _ (byteAt E 48416 hE C.e 55 87 48471 (bE (55, 87) (by decide)) rfl) s
  replace s := run_trans s (run_jumpi_no E 48471 48472 rfl _ _ _ _ _ _ (byteAt E 48416 hE C.e 55 87 48471 (bE (55, 87) (by decide)) rfl) c48471_1)
  replace s := run_trans s (run_jump E 48472 643 _ _ _ _ (byteAt E 48416 hE C.e 56 86 48472 (bE (56, 86) (by decide)) rfl) (C.jd 643 (by decide)))
  replace s := run_trans s (run_jumpdest E 643 644 rfl _ _ _ _ (byteAt E 33 hA C.a 610 91 643 (bA (610, 91) (by decide)) rfl))
  replace s := run_trans s (run_seg E 33 hA C.a 611 s644 6 k644 644 650 rfl rfl _ _ _ _ _ _ (r644 E _ _ _ _ _ _))
  -- the signature length
  have cx : wxor 0x974 (cdword E.toEnv.cd (wadd 4 (cdword E.toEnv.cd 68))) = 0 := by
    refine Classical.byContradiction fun h => ?_
    have e := NR _ _ _ s (pLength E impl helper fw ksz kof C _ _ _ _ _ [] _ 0 [] h) (by intro h; cases h) trivial
    rw [MLDSA.KS.Host.len_ret] at e
    exact MLDSA.KS.H44.verdict_ne ((Res.ret.inj e).symm.trans rfl)
  -- the key argument
  have cy : cdword E.toEnv.cd (wadd 4 (cdword E.toEnv.cd 4)) = 0 := by
    refine Classical.byContradiction fun h => ?_
    have s2 := run_trans s (run_jumpi_no E 650 651 rfl _ _ _ _ _ _
      (byteAt E 33 hA C.a 617 87 650 (bA (617, 87) (by decide)) rfl) cx)
    replace s2 := run_trans s2 (run_seg E 33 hA C.a 618 s651 3 k651 651 654 rfl rfl _ _ _ _ _ _ (r651 E _ _))
    replace s2 := run_trans s2 (run_jumpi_yes E 654 504 _ _ _ _ _
      (byteAt E 33 hA C.a 621 87 654 (bA (621, 87) (by decide)) rfl) h (C.jd 504 (by decide)))
    replace s2 := run_trans s2 (run_jumpdest E 504 505 rfl _ _ _ _
      (byteAt E 33 hA C.a 471 91 504 (bA (471, 91) (by decide)) rfl))
    replace s2 := run_trans s2 (run_seg E 33 hA C.a 472 s505 38 k505 505 543 rfl rfl _ _ _ _ _ _ (r505 E _ _))
    have e := NR _ _ _ s2 (end_revert E 543 _ _ _ _ _ _ (byteAt E 33 hA C.a 510 253 543 (bA (510, 253) (by decide)) rfl))
      (by intro h; cases h) trivial
    cases e
  -- the calldata
  have hpo : ¬ (0xffffffffffffffff < cdword E.toEnv.cd 4) := fun h => by rw [if_pos h] at c592; cases c592
  have hso : ¬ (0xffffffffffffffff < cdword E.toEnv.cd 68) := fun h => by rw [if_pos h] at c626; cases c626
  have w1 : wadd 4 (cdword E.toEnv.cd 4) = 4 + cdword E.toEnv.cd 4 := Rec.wadd_small _ _ (by omega)
  have w2 : wadd 4 (cdword E.toEnv.cd 68) = 4 + cdword E.toEnv.cd 68 := Rec.wadd_small _ _ (by omega)
  rw [w1] at c48457 c48471 cy
  rw [w2] at c48457_1 c48471_1 cx
  have hpl : ¬ (0xffffffffffffffff < cdword E.toEnv.cd (4 + cdword E.toEnv.cd 4)) :=
    fun h => by rw [if_pos h] at c48457; cases c48457
  have hsl : ¬ (0xffffffffffffffff < cdword E.toEnv.cd (4 + cdword E.toEnv.cd 68)) :=
    fun h => by rw [if_pos h] at c48457_1; cases c48457_1
  rw [Rec.wadd_small (4 + cdword E.toEnv.cd 4) _ (by omega), Rec.wadd_small _ 32 (by omega)] at c48471
  rw [Rec.wadd_small (4 + cdword E.toEnv.cd 68) _ (by omega), Rec.wadd_small _ 32 (by omega)] at c48471_1
  have hb1 : ¬ (E.cdsize < 4 + cdword E.toEnv.cd 4 + cdword E.toEnv.cd (4 + cdword E.toEnv.cd 4) + 32) :=
    fun h => by rw [if_pos h] at c48471; cases c48471
  have hb2 : ¬ (E.cdsize < 4 + cdword E.toEnv.cd 68 + cdword E.toEnv.cd (4 + cdword E.toEnv.cd 68) + 32) :=
    fun h => by rw [if_pos h] at c48471_1; cases c48471_1
  have hsl' : cdword E.toEnv.cd (4 + cdword E.toEnv.cd 68) = 2420 := (MLDSA.KS.Host.xor_zero_eq _ _ cx).symm
  have w0 : wadd E.cdsize (2^256 - 1 - 3) = E.cdsize - 4 := by
    show (E.cdsize + (2^256 - 1 - 3)) % 2^256 = E.cdsize - 4
    omega
  rw [w0, wslt_small _ _ (by omega) (by decide)] at c574
  have hhd : ¬ (E.cdsize - 4 < 96) := fun h => by rw [if_pos h] at c574; cases c574
  exact ⟨hsel, c562, hsz, by omega, rfl, rfl, cy, hsl', by omega, by omega⟩

/-- **DFS44G3 from the selector alone**: for the deployed contract, with the selector of
    `verify(bytes,bytes32,bytes)` and 4 ≤ CALLDATASIZE < 2^64, the success word is returned iff the calldata is
    well formed (`Abi3 E po so 2420`: empty key argument, 2420-byte signature) and FIPS 204 (resp. L7) accepts the
    message and the signature read in the calldata. Same hypotheses as `dfs44g3_correct_final` otherwise. -/
theorem dfs44g3_correct_sel (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (K : KeyEnv E xs key 53110 53046)
    (RS : RefillSpec E xs C.self C.self C.self 53046 hS key)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2 ^ 64) :
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      L7.AVerify .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] = some true) := by
  have F : ∀ po so, Abi3 E po so 2420 →
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔
        L7.AVerify .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] = some true) := fun po so A =>
    dfs44g3_correct_final pk key hkey hpk C D out made hret W hW E xs hE CM CH K RS po so (cdBytes E 36 32)
      (cdBytes E (4 + so + 32) 2420) (by rw [cdBytes_length]; exact A) (cdBytes_length E 36 32)
      (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at E _ _)
  have HC := L16d.deployed_hcodeS C D out made hret W hW E hE
  refine ⟨⟨fun hok => ?_, fun ⟨po, so, A, hv⟩ => (F po so A).1.mpr hv⟩,
    ⟨fun hok => ?_, fun ⟨po, so, A, hv⟩ => (F po so A).2.mpr hv⟩⟩
  · have A := abi3_of_ok E xs _ _ _ _ _ HC hsel h4 hsz hok
    exact ⟨_, _, A, (F _ _ A).1.mp hok⟩
  · have A := abi3_of_ok E xs _ _ _ _ _ HC hsel h4 hsz hok
    exact ⟨_, _, A, (F _ _ A).2.mp hok⟩

/-- **DFS44G3C from the selector alone**: for the deployed contract, with the selector of
    `verify(bytes,bytes32,bytes)` and 4 ≤ CALLDATASIZE < 2^64, the success word is returned iff the calldata is
    well formed (`Abi3 E po so 2420`: empty key argument, 2420-byte signature) and FIPS 204 (resp. L7) accepts the
    message and the signature read in the calldata. Same hypotheses as `dfs44g3c_correct_final` otherwise. -/
theorem dfs44g3c_correct_sel (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (K : KeyEnv E xs key 47723 47659)
    (RS : RefillSpec E xs C.self C.self C.self 47659 hS key)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2 ^ 64) :
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      L7.AVerify .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] = some true) := by
  have F : ∀ po so, Abi3 E po so 2420 →
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔
        L7.AVerify .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] = some true) := fun po so A =>
    dfs44g3c_correct_final pk key hkey hpk C D out made hret W hW E xs hE CM CH K RS po so (cdBytes E 36 32)
      (cdBytes E (4 + so + 32) 2420) (by rw [cdBytes_length]; exact A) (cdBytes_length E 36 32)
      (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at E _ _)
  have HC := L16d.deployed_hcodeC C D out made hret W hW E hE
  refine ⟨⟨fun hok => ?_, fun ⟨po, so, A, hv⟩ => (F po so A).1.mpr hv⟩,
    ⟨fun hok => ?_, fun ⟨po, so, A, hv⟩ => (F po so A).2.mpr hv⟩⟩
  · have A := abi3_of_ok E xs _ _ _ _ _ HC hsel h4 hsz hok
    exact ⟨_, _, A, (F _ _ A).1.mp hok⟩
  · have A := abi3_of_ok E xs _ _ _ _ _ HC hsel h4 hsz hok
    exact ⟨_, _, A, (F _ _ A).2.mp hok⟩

end L16k
