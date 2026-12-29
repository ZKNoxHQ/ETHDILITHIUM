/- SPDX-License-Identifier: MIT
   DFQ65X2H, `verify(bytes,bytes32,bytes)`, against FIPS 204.

   The signature argument is the signature of FIPS 204 (3,309 bytes) followed by the hint (600 bytes).
   verify_iff: the contract returns its success word if and only if the argument has 3,909 bytes, FIPS 204 accepts the
     first 3,309 bytes, and the last 600 are the hint of the signature.
   verify_sound: what the contract accepts, FIPS 204 accepts, whatever the last 600 bytes are.
   verify_honest: every signature that FIPS 204 accepts has one hint, and the contract accepts it with this hint. -/
import H4.Q65X2
import MLDSA.KS.Host.Full
import L5h.Full44
set_option autoImplicit false

namespace MLDSA.KS.H4.V65X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (verify_core core_cases_x OKW FAILW shakeP keccakF rm_of_getD SigAt getD_map_toNat Abi3 verdict verify_lift key_at)

set_option maxRecDepth 100000

/-- An argument of another length: the failure word. -/
theorem wrong_len {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) (sl y : Nat) (hs : wxor 3909 sl ≠ 0) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : RunEnd E ⟨785, sl :: y :: 0 :: 3909 :: 0x24ad318 :: S, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  let ρ0 : Nat → Nat := fun i => if i = 5 then sl else if i = 6 then y else if i = 7 then 0 else if i = 8 then 0x24ad318 else F i
  obtain ⟨ρ, m, r, b, -, h⟩ := walk_run (T := S) (Q := fun _ _ _ _ => True) hI _ _ _ _ _ _ _ _ wL_ok (by decide) (bdB_iff (by decide)) ρ0 mem rds buf
      (fun i hi => by have : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by
        play [wL, ρ0, hs])
  obtain ⟨ρ', m', r', b', e, h'⟩ := walk_run (T := vals ρ [.v 7, .v 6, .v 8] ++ S) (Q := fun _ m' _ _ => m' = mstore (mstore m 0 4294967295) 32 0)
    hI _ _ _ _ _ _ _ _ wL2_ok (by decide) nofun F m r b (fun _ _ => rfl) (by play [wL2])
  have f : readMem m' 28 32 = wordBytes FAILW := by
    rw [e, rm_ext _ (mstore (mstore (fun _ => 0) 0 4294967295) 32 0) 28 28 32 (fun j hj => by
      simp only [mstore]
      repeat' split
      all_goals first | rfl | (exfalso; omega))]
    decide +kernel
  rw [← f]
  exact run_end (run_trans h h') (run_ret (by rw [hI.code _ (by decide)]; decide +kernel) 28 32 _ m' r' b')

theorem sigAt_take {cd : Nat → UInt8} {sg : Nat} {s : Bytes} (h : SigAt cd sg s) (n : Nat) : SigAt cd sg (s.take n) := by
  intro i hi
  rw [List.length_take] at hi
  rw [h i (by omega), Host.getD_take' _ _ _ _ (by omega)]

/-- The verification of the base model on a key it expands is its core on that key. -/
theorem verify_of_core (X0 : Xof) (pk msg sig ctx : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key)
    (hpk : pk.length = 1952) (hctx : ctx.length ≤ 255)
    (b : Bool) (hb : coreNoble .l65 X0 key msg sig ctx = some b) : verifyNoble .l65 X0 pk msg sig ctx = some b := by
  unfold verifyNoble
  rw [if_neg (by simp [hpk, show Level.l65.pkBytes = 1952 from rfl]; omega)]
  show (expandNoble .l65 X0 pk).bind (fun key => coreNoble .l65 X0 key msg sig ctx) = some b
  rw [hkey]
  exact hb

/-- FIPS 204 accepts exactly when the base model does at some budget. -/
theorem verdict_core (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (msg sig ctx : Bytes) (hctx : ctx.length ≤ 255) :
    FIPS204.Verdict .l65 pk msg sig ctx true ↔ ∃ n, coreNoble .l65 (fips 0 (n + 1)) key msg sig ctx = some true := by
  obtain ⟨a, c, hk⟩ := hkey
  constructor
  · intro hb
    obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l65 a c pk msg sig ctx key true hk hpk hb
    exact ⟨n, verify_core _ pk msg sig ctx key hk' true hv⟩
  · rintro ⟨n, h⟩
    have hv := verify_of_core (fips a (n + 1)) pk msg sig ctx key (key_at .l65 a c pk key hk a (n + 1) (Nat.le_refl _)) hpk hctx true h
    refine ⟨a, n + 1, ?_⟩
    rw [← fips_standard]
    exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv

section
attribute [local irreducible] mstore writeMem readMem

/-- The memory that the entry leaves. -/
theorem entry_mem (E : Env3) (key : Key) (htr : key.tr.length = 64) (msg : Bytes) (hml : msg.length = 32)
    (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) :
    EntM (e6 E (mstore (fun _ => 0) 64 128)) ((msgN key.tr [] msg).map UInt8.toNat) OKW FAILW := by
  have hl : ((msgN key.tr [] msg).map UInt8.toNat).length = 98 := by simp [msgN, htr, hml]
  have e64 : wordAt (e6 E (mstore (fun _ => 0) 64 128)) 64 = 17858 := by
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    simp only [e6]
    memr
  refine ⟨?_, by rw [e64, hl]; decide, by rw [e64]; decide, ?_, ?_, ?_, ?_, ?_⟩
  · simp only [e6]
    repeat (first | exact fun _ => Nat.zero_lt_succ _ | apply Rec.mstore_lt)
  · rw [hl]
    apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    simp only [e6]
    memr
  · intro i h1 h2
    rw [hl] at h2
    obtain ⟨k, rfl⟩ : ∃ k, i = 64 + k := ⟨i - 64, by omega⟩
    rw [getD_map_toNat]
    unfold msgN
    rw [Host.getD_append_r _ _ _ _ (by rw [htr]; omega), htr, show 64 + k - 64 = k by omega, show 17760 + (64 + k) = 17824 + k by omega]
    simp only [e6]
    by_cases h : k < 2
    · memr
      have : k = 0 ∨ k = 1 := by omega
      rcases this with rfl | rfl <;> exact Host.bt_zero _
    · obtain ⟨k, rfl⟩ : ∃ j, k = j + 2 := ⟨k - 2, by omega⟩
      memr
      rw [Dec.cdword_bt _ _ _ (by omega)]
      show _ = (msg.getD k 0).toNat
      rw [← hm k (by omega)]
      exact Host.cd_idx _ _ _ (by omega)
  · apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    simp only [e6]
    memr
  · apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    simp only [e6]
    memr
  · apply Rec.wordAt_bytes _ _ _ (by decide)
    intro j hj
    simp only [e6]
    memr
    exact (Host.bt_zero _).symm

end

section
variable {F : Nat → Nat} {E : Env3} {xs : Nat → Nat} {key : Key} {cal : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8}

/-- **DFQ65X2H accepts if and only if FIPS 204 accepts the signature and the 600 bytes after it are its hint.** -/
theorem verify_iff (pk : Bytes) (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : HEnv65 E xs key F cal addr dir) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s) :
    Ends5 E xs (.ret (verdict true)) ↔ s.length = 3909 ∧ FIPS204.Verdict .l65 pk msg (s.take 3309) [] true ∧
      HintFor hint65 .l65 key msg (s.take 3309) [] ((s.drop 3309).map UInt8.toNat) := by
  have okbad : wordBytes OKW ≠ wordBytes FAILW := by decide +kernel
  have hsel : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := A.sel
  have r1 := run_trans (self39 X.code hsel [] (fun _ => 0) 0 []) (run785 X.code A [] (fun _ => 0) 0 [])
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  by_cases hl : s.length = 3909
  · rw [hl] at r1
    have r2 := run_trans r1 (run21684 X.code X.helperHash (X.lt 2 (by decide)) (4 + so + 32) [] (mstore (fun _ => 0) 64 128) 0 [])
    obtain ⟨g, r2⟩ := r2 0
    have N := entry_mem E key X.trLen msg hml hm
    have hl' : (s.take 3309).length = 3309 := by rw [List.length_take, hl]; rfl
    have C := core_iff X (4 + so + 32) hsg msg (s.take 3309) [] hl' (sigAt_take hs _) [0x24ad318] _ _ rfl
      (by simp [msgN, X.trLen, hml]) OKW okbad N 0 [] g
    have eh : cdB E (4 + so + 32 + 3309) 600 = (s.drop 3309).map UInt8.toNat := by
      rw [cdB_sig E _ s hs 3309 600 (by omega), List.take_of_length_le (by rw [List.length_drop]; omega)]
    rw [eh, ← verdict_core pk key hkey hpk msg _ [] (Nat.zero_le _)] at C
    refine Iff.trans ?_ (C.trans ⟨fun h => ⟨hl, h⟩, fun h => h.2⟩)
    have r2 := reach5_of_reach4 E xs _ _ r2 (by intro e; cases e)
    constructor
    · rintro ⟨g', b', h⟩
      exact ⟨g', b', H44.reach5_det E xs _ _ _ _ _ r2 h trivial⟩
    · rintro ⟨g', b', h⟩
      exact ⟨g', b', reach5_trans r2 h⟩
  · constructor
    · rintro ⟨g', b', h⟩
      obtain ⟨g2, b2, h2⟩ := run_end r1 (wrong_len X.code s.length (4 + so + 32) (fun e => hl (xor_z e).symm) [] _ 0 []) 0
      exact absurd (ret_unique h (reach5_of_reach4 E xs _ _ h2 (by intro e; cases e))) okbad
    · exact fun h => absurd h.1 hl

/-- What the contract accepts, FIPS 204 accepts. No property of the 600 last bytes is assumed. -/
theorem verify_sound (pk : Bytes) (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : HEnv65 E xs key F cal addr dir) (po so : Nat) (msg s : Bytes) (A : Abi3 E po so s.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) (hs : SigAt E.toEnv.cd (4 + so + 32) s)
    (h : Ends5 E xs (.ret (verdict true))) : FIPS204.Verdict .l65 pk msg (s.take 3309) [] true :=
  ((verify_iff pk hkey hpk X po so msg s A hml hm hs).mp h).2.1

end

/-- Every signature that FIPS 204 accepts has exactly one hint, of 600 bytes. -/
theorem honest_exists (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (msg sig ctx : Bytes) (hctx : ctx.length ≤ 255) (h : FIPS204.Verdict .l65 pk msg sig ctx true) :
    ∃ H : Bytes, H.length = 600 ∧ HintFor hint65 .l65 key msg sig ctx (H.map UInt8.toNat) ∧
      ∀ H', HintFor hint65 .l65 key msg sig ctx H' → H' = H.map UInt8.toNat := by
  obtain ⟨n, hn⟩ := (verdict_core pk key hkey hpk msg sig ctx hctx).mp h
  have hl : sig.length = 3309 := by
    rcases core_cases_x _ key msg sig ctx true hn with ⟨-, h⟩ | ⟨h, -⟩ | ⟨h, -⟩ | ⟨h, -⟩
    · cases h
    all_goals exact h
  obtain ⟨M, eM, -⟩ := (core_split .l65 _ key msg sig ctx hl).mp hn
  have hb : ∀ v ∈ hint65 (M.map UInt8.toNat), v < 256 := encHint_lt _
  have e : ((hint65 (M.map UInt8.toNat)).map UInt8.ofNat).map UInt8.toNat = hint65 (M.map UInt8.toNat) := Host.map_toNat_ofNat _ hb
  refine ⟨(hint65 (M.map UInt8.toNat)).map UInt8.ofNat, ?_, ⟨n, M, eM, e⟩, ?_⟩
  · rw [List.length_map]; exact encHint_length _
  · intro H' h'
    rw [e]
    exact hintFor_unique h' ⟨n, M, eM, rfl⟩

end MLDSA.KS.H4.V65X2
