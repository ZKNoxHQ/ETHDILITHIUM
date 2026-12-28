/- SPDX-License-Identifier: MIT
   L12e: the generic ML-DSA-65 forward kernel (tests/generic/forward65.hex, created by ZKNOX_dilithium65) from
   byte 0 to RETURN on its two NTT paths.

   * `fwd65_body`: from the JUMPDEST of the NTT body (pc 3820) with KS's body hypotheses, the kernel runs the body
     (bytes [3821, 19110), `body65`) and RETURN(8, 3080) returns `fwdOut` of nist-lean's forward NTT.
   * `fwd65_resp`: on one polynomial of the response (644 bytes of calldata, L12d's `fwd65_dec`), the kernel
     returns the forward NTT of the decoded coefficients `zcoef cd` when every field is in range, the word 1
     otherwise; `fwd65_resp_noble`: the same with FIPS 204's decoding of the response bytes (`zNoble .l65`).
   * `fwd65_raw_full`: on a challenge (any other size but 93 and 128, L12d's `fwd65_raw`), the kernel returns the
     forward NTT of the challenge polynomial c (canonical coefficients). -/
import L12e.Run
import L12d.FwdRaw65
import MLDSA.KS.Dec.Link

set_option autoImplicit false

namespace L12e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Dec L12d

/-- The end of the body: RETURN(8, 3080). -/
def retPre65 : List Op := [.push 2 3080, .push 1 8]

/-- The instructions P are encoded in the kernel from pc on (one instruction at a time); the end pc. -/
def opsAt (pc : Nat) : List Op → Option Nat
  | [] => some pc
  | op :: P => if fwdSlice pc ((enc op).map UInt8.toNat) then opsAt (pc + (enc op).length) P else none

theorem codeAt_append (code : Nat → Nat) (pc : Nat) (A B : List Nat) (hA : CodeAt code pc A)
    (hB : CodeAt code (pc + A.length) B) : CodeAt code pc (A ++ B) := by
  intro i hi
  rw [List.getD_eq_getElem?_getD]
  by_cases h : i < A.length
  · rw [List.getElem?_append_left h, hA i h, List.getD_eq_getElem?_getD]
  · rw [List.getElem?_append_right (by omega)]
    have := hB (i - A.length) (by simp at hi; omega)
    rw [show pc + A.length + (i - A.length) = pc + i by omega] at this
    rw [this, List.getD_eq_getElem?_getD]

theorem opsAt_sound (E : Env3) (F : FwdCode65 E) :
    ∀ (P : List Op) (pc e : Nat), opsAt pc P = some e →
      CodeAt E.toEnv.code pc ((assemble P).map UInt8.toNat) ∧ pc + (assemble P).length = e
  | [], pc, e, h => by
    simp only [opsAt, Option.some.injEq] at h
    subst h
    exact ⟨fun i hi => by simp [assemble] at hi, by simp [assemble]⟩
  | op :: P, pc, e, h => by
    simp only [opsAt] at h
    split at h
    · rename_i hs
      obtain ⟨h1, h2⟩ := opsAt_sound E F P _ e h
      have hc := F.at pc _ hs
      have ha : assemble (op :: P) = enc op ++ assemble P := by simp [assemble, List.flatMap_cons]
      rw [ha, List.map_append]
      refine ⟨codeAt_append _ _ _ _ hc (by rw [List.length_map]; exact h1), ?_⟩
      rw [List.length_append]; omega
    · cases h

set_option maxRecDepth 1000000 in
theorem body_code65 : opsAt 3821 (bodyOps65 ++ retPre65) = some 19115 ∧ segOK (bodyOps65 ++ retPre65) = true ∧
    fwdSlice 3820 [0x5b] = true ∧ fwdSlice 19115 [0xf3] = true := by decide +kernel

theorem run_retPre (cd : Nat → UInt8) (st : List Nat) (mem : Nat → Nat) :
    run cd retPre65 (.running ⟨st, mem⟩) = .running ⟨8 :: 3080 :: st, mem⟩ := rfl

/-- **The NTT body of the generic forward kernel**, from its JUMPDEST to RETURN, on KS's body hypotheses. -/
theorem fwd65_body (E : Env3) (F : FwdCode65 E) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (u : Nat → Nat)
    (v : Nat → Nat → Int) (hw : ∀ n, n < 64 → wordAt mem (32 * (n + 1)) = inWordOf v n)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    Reach E.toEnv (.run ⟨3820, S, mem, rds⟩) (.ret (fwdOut fun k => (transformE false u).getD k 0)) := by
  obtain ⟨c', hrun, hout⟩ := body65 E.toEnv.cd ⟨[], mem⟩ u v rfl hw hb hu
  obtain ⟨st', mem'⟩ := c'
  have hrun' := Inv.run_ext E.toEnv.cd bodyOps65 [] S mem st' mem' hrun
  have hfull : run E.toEnv.cd (bodyOps65 ++ retPre65) (.running ⟨S, mem⟩) =
      .running ⟨8 :: 3080 :: (st' ++ S), mem'⟩ := by
    rw [run_append, show run E.toEnv.cd bodyOps65 (.running ⟨S, mem⟩) = .running ⟨st' ++ S, mem'⟩ from hrun']
    exact run_retPre _ _ _
  obtain ⟨hops, hseg, hj, hr⟩ := body_code65
  obtain ⟨hc, hlen⟩ := opsAt_sound E F _ 3821 19115 hops
  have s0 := reach_step (st_jumpdest E.toEnv 3820 S mem rds (F.byte _ _ hj))
  have s1 := reach_seg E.toEnv (bodyOps65 ++ retPre65) (segOK_sound _ hseg) (3820 + 1) S mem rds _ _ hc hfull
  rw [show 3820 + 1 + (assemble (bodyOps65 ++ retPre65)).length = 19115 by omega] at s1
  have s2 := reach_step (st_return E.toEnv 19115 8 3080 (st' ++ S) mem' rds (F.byte _ _ hr))
  have e : readMem mem' 8 3080 = fwdOut fun k => (transformE false u).getD k 0 := hout
  rw [e] at s2
  exact reach_trans s0 (reach_trans s1 s2)

/-- **The generic forward kernel on one polynomial of the response, from byte 0 to RETURN.** -/
theorem fwd65_resp (E : Env3) (F : FwdCode65 E) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0)
      (.ret (fwdOut fun k => (transformE false (zcoef E.toEnv.cd)).getD k 0), m')) ∧
    (¬ ZRange E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hyes, hno⟩ := fwd65_dec E F hsz hz S mem rds
  refine ⟨fun hr => ?_, hno⟩
  obtain ⟨h1, hw, hb, hu⟩ := hyes hr
  have h2 := fwd65_body E F (decStk S) (mstoreAll mem (decStores E.toEnv.cd)) rds (zcoef E.toEnv.cd)
    (vOf E.toEnv.cd) hw hb hu
  obtain ⟨m', h3⟩ := reach3_of_reach E _ 2080 _ h2 (fun h => by cases h)
  exact ⟨m', reach3_trans h1 h3⟩

theorem startF_congr (u u' : Nat → Nat) (h : ∀ k, k < 256 → u k = u' k) : startF u = startF u' := by
  unfold startF
  congr 1
  funext i
  rw [h i (Nat.lt_of_lt_of_eq i.isLt full_size_f)]

theorem coef_congr (u u' : Nat → Nat) (h : ∀ k, k < 256 → u k = u' k) (k : Nat) (hk : k < 256) :
    (transformE false u).getD k 0 = (transformE false u').getD k 0 := by
  rw [L6e.fwd_res u k hk, L6e.fwd_res u' k hk]
  have e : s6 u = s6 u' := by unfold s6; rw [startF_congr u u' h]
  rw [e]

theorem fwdOut_congr (y y' : Nat → Nat) (h : ∀ k, k < 256 → y k = y' k) : fwdOut y = fwdOut y' := by
  unfold fwdOut
  apply List.map_congr_left
  intro i hi
  have hi' := List.mem_range.mp hi
  split
  · rename_i k hk
    rw [h k (slotOf_spec i k hi' hk).1]
  · rfl

/-- The same, with FIPS 204's decoding of the 640 response bytes after the selector (`zNoble .l65`). -/
theorem fwd65_resp_noble (E : Env3) (F : FwdCode65 E) (hsz : E.cdsize = 644)
    (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0) (bs : Bytes) (j : Nat) (hp : PolyOf E.toEnv.cd bs j)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ((∀ k, k < 256 → zGoodNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) = true) →
      ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (fwdOut fun k => (transformE false
        (fun k => (zNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) % (q : Int)).toNat)).getD k 0),
        m')) ∧
    (¬ (∀ k, k < 256 → zGoodNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) = true) →
      ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨hyes, hno⟩ := fwd65_resp E F hsz hz S mem rds
  have hz' := zrange_noble E.toEnv.cd bs j hp
  have hzc : ∀ k, k < 256 → zcoef E.toEnv.cd k =
      (zNoble .l65 (fieldN Level.l65.zBits (little bs) (256 * j + k)) % (q : Int)).toNat :=
    fun k hk => zcoef_noble E.toEnv.cd bs j hp k hk
  refine ⟨fun h => ?_, fun h => hno (fun h' => h (hz'.mp h'))⟩
  obtain ⟨m', hm⟩ := hyes (hz'.mpr h)
  refine ⟨m', ?_⟩
  rw [fwdOut_congr _ _ (fun k hk => coef_congr _ _ hzc k hk)] at hm
  exact hm

/-- **The generic forward kernel on a challenge, from byte 0 to RETURN.** -/
theorem fwd65_raw_full (E : Env3) (F : FwdCode65 E) (h644 : E.cdsize ≠ 644) (h93 : E.cdsize ≠ 93)
    (h128 : E.cdsize ≠ 128) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * n) = Inv.pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (fwdOut fun k => (transformE false c).getD k 0), m') := by
  obtain ⟨⟨m1, h1⟩, hw, hb, hu⟩ := fwd65_raw E F h644 h93 h128 c hcq hraw S mem rds
  have h2 := fwd65_body E F S (liftMem (rawMem65 E.toEnv.cd mem)) rds c (liftV c) hw hb hu
  obtain ⟨m', h3⟩ := reach3_of_reach E _ m1 _ h2 (fun h => by cases h)
  exact ⟨m', reach3_trans h1 h3⟩

end L12e
