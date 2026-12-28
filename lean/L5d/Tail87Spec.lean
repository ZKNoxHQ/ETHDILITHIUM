/- SPDX-License-Identifier: MIT
   What the tail of the 87 kernel returns.

   tail87_spec: from the state left by the 87 transform (the stack of
   symbolic values fin87, the 64 column words in memory at their slots), the
   tail returns the 128 bytes w1Byte y mask b of the 65 kernel (Inv.w1Byte),
   with the hint mask read at 2072. The proof follows Inv.tail_spec with one
   assignment of the variables for both phases. -/
import L5d.Tail87P
import L5d.Tail87C0
import L5d.Tail87C1
import L5d.Tail87C2
import L5d.Tail87C3
import L5d.Tail87C4
import L5d.Tail87C5
import L5d.Tail87C6
import L5d.Tail87C7
import L5d.Sym
import L5d.SymTab
import MLDSA.KS.Inv.TailSpec

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits MLDSA.KS.Inv

/-- The non-constant values of a symbolic stack, in order. -/
def nodesL : List SV → List SV
  | [] => []
  | .c _ :: l => nodesL l
  | v :: l => v :: nodesL l

/-- Values of the variables: block 67 the permuted mask P, blocks 70.. the dead stack words D,
    otherwise as Inv.sig1 (column words, the mask, memory bytes). -/
def sigT (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (D : List Nat) (P : Nat) (n : Nat) : Bool :=
  if 256 * 67 ≤ n ∧ n < 256 * 68 then P.testBit (n - 256 * 67)
  else if 256 * 70 ≤ n ∧ n < 256 * (70 + D.length) then (D.getD (n / 256 - 70) 0).testBit (n % 256)
  else sig1 y mask M n

theorem sigT_low (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (D : List Nat) (P n : Nat) (h : n < 256 * 67) :
    sigT y mask M D P n = sig1 y mask M n := by
  unfold sigT; rw [if_neg (by omega), if_neg (by omega)]

theorem sigT_high (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (D : List Nat) (P n : Nat) (h : 2^20 ≤ n)
    (hD : D.length < 1000) : sigT y mask M D P n = sig1 y mask M n := by
  unfold sigT; rw [if_neg (by omega), if_neg (by omega)]

theorem svWs_ag (σ : Nat → Bool) (f : SV → Nat) (hf : ∀ v, svOk v = true → f v < 2^256)
    (hc : ∀ v, f (.c v) = v) :
    ∀ (l : List SV) (b : Nat), (∀ v ∈ l, svOk v = true) →
    (∀ k v, (nodesL l)[k]? = some v → ∀ i, i < 256 → σ (256 * (b + k) + i) = (f v).testBit i) →
    SAg σ (svWs l b) (l.map f)
  | [], _, _, _ => trivial
  | .c v :: l, b, hok, hσ => by
    have hv : v < 2^256 := by simpa [svOk] using hok (.c v) (by simp)
    refine ⟨⟨ofNatW_length v, ?_⟩, svWs_ag σ f hf hc l b (fun x hx => hok x (by simp [hx])) ?_⟩
    · rw [hc, bv_ofNatW σ v hv]
    · intro k x hx; exact hσ k x (by simpa [nodesL] using hx)
  | .n j :: l, b, hok, hσ => by
    refine ⟨varW_ag σ b _ (hf _ (hok _ (by simp))) (fun i hi => by
        have := hσ 0 (.n j) (by simp [nodesL]) i hi
        rwa [Nat.add_zero] at this), svWs_ag σ f hf hc l (b + 1) (fun x hx => hok x (by simp [hx])) ?_⟩
    intro k x hx i hi
    have := hσ (k + 1) x (by simpa [nodesL] using hx) i hi
    rwa [show b + (k + 1) = b + 1 + k by omega] at this
  | .d a :: l, b, hok, hσ => by
    refine ⟨varW_ag σ b _ (hf _ (hok _ (by simp))) (fun i hi => by
        have := hσ 0 (.d a) (by simp [nodesL]) i hi
        rwa [Nat.add_zero] at this), svWs_ag σ f hf hc l (b + 1) (fun x hx => hok x (by simp [hx])) ?_⟩
    intro k x hx i hi
    have := hσ (k + 1) x (by simpa [nodesL] using hx) i hi
    rwa [show b + (k + 1) = b + 1 + k by omega] at this

theorem nodesL_map_length (f : SV → Nat) (l : List SV) (k : Nat) (v : SV) (h : (nodesL l)[k]? = some v) :
    k < ((nodesL l).map f).length ∧ ((nodesL l).map f).getD k 0 = f v := by
  have hk : k < (nodesL l).length := by
    rcases Nat.lt_or_ge k (nodesL l).length with h' | h'
    · exact h'
    · rw [List.getElem?_eq_none h'] at h; cases h
  refine ⟨by simpa using hk, ?_⟩
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, h]; rfl

/-- The concrete memory at the start of the tail agrees with mem0A87. -/
theorem mem0_ag87 (σ : Nat → Bool) (y : Nat → Nat → Nat) (mem : Nat → Nat) (hb : ∀ a, mem a < 256)
    (hw : ∀ c j, c < 8 → j < 8 → wordAt mem (slotAddr j c) = colWord (uu y) c j)
    (hσc : ∀ w i, w < 64 → i < 256 → σ (256 * w + i) = (colWord (uu y) (w / 8) (w % 8)).testBit i)
    (hσm : ∀ x t, t < 8 → σ (2^20 + 8 * x + t) = (mem x).testBit t) :
    MAg σ mem0A87 mem := by
  intro x
  have unk : (unknownByte x).length = 8 ∧ mem x = bv σ (unknownByte x) := by
    refine ⟨by simp [unknownByte], ?_⟩
    unfold unknownByte
    rw [bv8 _ _ (mem x) (hb x)]
    intro t ht
    simp only [BE.eval]
    rw [hσm _ _ ht]
  unfold mem0A87
  split
  · rename_i hx
    simp only []
    have hj : (x - 24) / 256 < 8 := by omega
    have hc : (x - 24) % 256 / 32 < 8 := by omega
    refine ⟨by simp, ?_⟩
    generalize hJ : (x - 24) / 256 = j at *
    generalize hC : (x - 24) % 256 / 32 = c at *
    generalize hB : (x - 24) % 32 = b at *
    have hxa : x = slotAddr j c + b := by unfold slotAddr; omega
    have hb32 : b < 32 := by omega
    rw [hxa, byte_of_word mem (slotAddr j c) b (fun i _ => hb _) hb32, ← wordAt_eq, hw c j hc hj]
    symm
    apply bv8 _ _ _ (Nat.mod_lt _ (by decide))
    intro t ht
    simp only [BE.eval]
    rw [show 256 * (8 * c + j) + 8 * (31 - b) + t = 256 * (8 * c + j) + (8 * (31 - b) + t) by omega,
      hσc _ _ (by omega) (by omega), show (8 * c + j) / 8 = c by omega, show (8 * c + j) % 8 = j by omega]
    rw [show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
    simp only [ht, decide_true, Bool.true_and]
    rw [show t + 8 * (31 - b) = 8 * (31 - b) + t by omega]
  · exact unk

theorem chunkOK87 : ∀ c, c < 8 → bytesOK87 (16 * c) 16 = true
  | 0, _ => bytesOK87_0
  | 1, _ => bytesOK87_1
  | 2, _ => bytesOK87_2
  | 3, _ => bytesOK87_3
  | 4, _ => bytesOK87_4
  | 5, _ => bytesOK87_5
  | 6, _ => bytesOK87_6
  | 7, _ => bytesOK87_7
  | c + 8, h => absurd h (by omega)

theorem chunk87_facts (c : Nat) (h : bytesOK87 (16 * c) 16 = true) : ∃ out, postA87 = .ret out ∧ out.length = 128 ∧
    ∀ d, d < 16 → (out.getD (16 * c + d) []).length = 8 ∧ ∀ t, t < 8 →
      evalTT (vars6 (2 * (16 * c + d) + t / 4)) ((out.getD (16 * c + d) []).getD t ff) = some (expTT (t % 4)) := by
  unfold bytesOK87 at h
  split at h
  · rename_i out hout
    simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at h
    obtain ⟨hl, hall⟩ := h
    exact ⟨out, hout, hl, fun d hd => ⟨(hall d hd).1, fun t ht => (hall d hd).2 t ht⟩⟩
  · simp at h

/-- The returned bytes, from the per-byte checks. -/
theorem out_bytes87 (σ : Nat → Bool) (y : Nat → Nat → Nat) (mask x : Nat) (out : List (List BE))
    (hpost : postA87 = .ret out) (hl128 : out.length = 128)
    (hσc : ∀ w i, w < 64 → i < 256 → σ (256 * w + i) = (colWord (uu y) (w / 8) (w % 8)).testBit i)
    (hσP : ∀ i, i < 256 → σ (256 * 67 + i) = x.testBit i)
    (xbit : ∀ i, i < 256 → x.testBit i = mask.testBit (piOf i)) :
    out.map (bv σ) = (List.range 128).map fun b => w1Byte y mask b := by
  apply List.ext_getElem
  · simp [hl128]
  · intro b h1 h2
    simp only [List.getElem_map, List.getElem_range]
    have hb : b < 128 := by simpa using h2
    obtain ⟨out', hpost', -, hfacts⟩ := chunk87_facts (b / 16) (chunkOK87 (b / 16) (by omega))
    have hoo : out' = out := by
      have e := hpost'.symm.trans hpost
      cases e; rfl
    subst hoo
    obtain ⟨hl8, hbits⟩ := hfacts (b % 16) (Nat.mod_lt _ (by decide))
    rw [show 16 * (b / 16) + b % 16 = b by omega] at hl8 hbits
    rw [getElem_getD out' b (by rw [hl128]; exact hb) []]
    apply Nat.eq_of_testBit_eq
    intro t
    rw [bv_testBit]
    by_cases ht : t < 8
    · have hk : 2 * b + t / 4 < 256 := by omega
      have hv6 : (vars6 (2 * b + t / 4)).length = 6 := rfl
      rw [evalTT_sound σ _ hv6 _ _ (hbits t ht)]
      have hidx := idx_lt σ (vars6 (2 * b + t / 4))
      rw [hv6] at hidx
      rw [expTT_bit (t % 4) (by omega) _ hidx]
      have hcell : (idx σ (vars6 (2 * b + t / 4))) % 32 = cellOf y (2 * b + t / 4) := by
        apply Nat.eq_of_testBit_eq
        intro u
        have e1 : ((idx σ (vars6 (2 * b + t / 4))) % 32).testBit u =
            (decide (u < 5) && (idx σ (vars6 (2 * b + t / 4))).testBit u) := Nat.testBit_mod_two_pow _ 5 u
        have e2 : (cellOf y (2 * b + t / 4)).testBit u = (decide (u < 5) &&
            (colWord (uu y) ((2 * b + t / 4) % 32 / 4) ((2 * b + t / 4) / 32)).testBit
              (u + (64 * rho ((2 * b + t / 4) % 4) + 59))) := by
          unfold cellOf
          show ((colWord (uu y) ((2 * b + t / 4) % 32 / 4) ((2 * b + t / 4) / 32) /
            2 ^ (64 * rho ((2 * b + t / 4) % 4) + 59)) % 2^5).testBit u = _
          rw [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
        rw [e1, e2]
        by_cases hu : u < 5
        · simp only [hu, decide_true, Bool.true_and]
          have hl := rho_lt ((2 * b + t / 4) % 4)
          rw [idx_testBit _ _ u (by rw [hv6]; omega)]
          have hvu : (vars6 (2 * b + t / 4))[u]'(by rw [hv6]; omega) = cellVar (2 * b + t / 4) u := by
            match u, hu with
            | 0, _ => rfl
            | 1, _ => rfl
            | 2, _ => rfl
            | 3, _ => rfl
            | 4, _ => rfl
          rw [hvu]
          unfold cellVar
          rw [show 256 * (8 * ((2 * b + t / 4) % 32 / 4) + (2 * b + t / 4) / 32) + 64 * rho ((2 * b + t / 4) % 4) + 59 + u =
            256 * (8 * ((2 * b + t / 4) % 32 / 4) + (2 * b + t / 4) / 32) + (64 * rho ((2 * b + t / 4) % 4) + 59 + u)
            by omega, hσc _ _ (by omega) (by omega)]
          rw [show (8 * ((2 * b + t / 4) % 32 / 4) + (2 * b + t / 4) / 32) / 8 = (2 * b + t / 4) % 32 / 4 by omega,
            show (8 * ((2 * b + t / 4) % 32 / 4) + (2 * b + t / 4) / 32) % 8 = (2 * b + t / 4) / 32 by omega,
            show u + (64 * rho ((2 * b + t / 4) % 4) + 59) = 64 * rho ((2 * b + t / 4) % 4) + 59 + u by omega]
        · simp [hu]
      have hhint : (idx σ (vars6 (2 * b + t / 4))).testBit 5 = mask.testBit (2 * b + t / 4) := by
        rw [idx_testBit _ _ 5 (by rw [hv6]; omega)]
        show σ (256 * 67 + psiOf (2 * b + t / 4)) = _
        rw [hσP _ (psi_lt _ hk), xbit _ (psi_lt _ hk), pi_psi _ hk]
      rw [hcell, hhint, nib_bit y mask b t ht]
      rfl
    · rw [getD_out _ _ (by omega)]
      simp only [ff, BE.eval]
      have : w1Byte y mask b < 256 := by
        unfold w1Byte; have := nibK_lt y mask (2*b); have := nibK_lt y mask (2*b+1); omega
      exact (Nat.testBit_lt_two_pow (lt_two_pow_of _ 8 t this (by omega))).symm

theorem nodesL_len : ((nodesL fin87.stk).map (fun _ => (0 : Nat))).length < 1000 := by decide

theorem fin87_ok : ∀ v ∈ fin87.stk, svOk v = true := by decide

set_option maxRecDepth 100000 in
/-- The 87 tail from the state left by the transform: the 128 bytes of the 65 kernel. -/
theorem tail87_spec (cd : Nat → UInt8) (y : Nat → Nat → Nat) (mem : Nat → Nat) (hb : ∀ a, mem a < 256)
    (hw : ∀ c j, c < 8 → j < 8 → wordAt mem (slotAddr j c) = colWord (uu y) c j) :
    run cd tail87 (.running ⟨fin87.stk.map (den symT cd), mem⟩) =
      .returned ((List.range 128).map fun b => w1Byte y (cdword cd 2072) b) := by
  have hmask : cdword cd 2072 < 2^256 := cdword_lt' cd 2072
  generalize hMk : cdword cd 2072 = mask at *
  have hDl : ((nodesL fin87.stk).map (den symT cd)).length = (nodesL fin87.stk).length := List.length_map _
  have hD : ((nodesL fin87.stk).map (den symT cd)).length < 1000 := by
    have := nodesL_len; simp only [List.length_map] at this ⊢; exact this
  -- the facts on the assignment, for any value P of block 67
  have hσc : ∀ P w i, w < 64 → i < 256 → sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) P (256 * w + i) =
      (colWord (uu y) (w / 8) (w % 8)).testBit i := by
    intro P w i hw' hi
    rw [sigT_low _ _ _ _ _ _ (by omega), sig1_block _ _ _ _ _ (by omega) hi]
    unfold inWordT; rw [if_pos hw']
  have hσm : ∀ P x t, t < 8 → sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) P (2^20 + 8 * x + t) =
      (mem x).testBit t := by
    intro P x t ht
    rw [sigT_high _ _ _ _ _ _ (by omega) hD, sig1_byte _ _ _ _ _ ht]
  have hσ64 : ∀ P i, i < 256 → sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) P (256 * 64 + i) =
      mask.testBit i := by
    intro P i hi
    rw [sigT_low _ _ _ _ _ _ (by omega), sig1_block _ _ _ _ _ (by omega) hi]
    simp [inWordT]
  have hσP : ∀ P i, i < 256 → sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) P (256 * 67 + i) =
      P.testBit i := by
    intro P i hi
    unfold sigT; rw [if_pos (by omega), show 256 * 67 + i - 256 * 67 = i by omega]
  have hcd : ∀ P n w, cdA0 n = some w → WAg (sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) P) w
      (cdword cd n) := by
    intro P n w h
    unfold cdA0 at h
    split at h
    · rename_i hn; subst hn; simp at h; subst h
      rw [hMk]
      exact varW_ag _ 64 mask hmask (hσ64 P)
    · simp at h
  have hstk : ∀ P, SAg (sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) P) stack0A87
      (fin87.stk.map (den symT cd)) := by
    intro P
    apply svWs_ag _ (den symT cd) (fun v hv => den_lt symT symT_ok cd v hv) (fun v => rfl) fin87.stk 70 fin87_ok
    intro k v hv i hi
    obtain ⟨hk, hg⟩ := nodesL_map_length (den symT cd) fin87.stk k v hv
    unfold sigT
    rw [hDl] at hk
    rw [if_neg (by omega), if_pos (by rw [hDl]; constructor <;> omega),
      show (256 * (70 + k) + i) / 256 - 70 = k by omega, show (256 * (70 + k) + i) % 256 = i by omega]
    exact congrArg (fun z => Nat.testBit z i) hg
  have pre_ag : ∀ P, RAg (sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) P) (.run ⟨preStk87, mem0A87⟩)
      (run cd tailPre87 (.running ⟨fin87.stk.map (den symT cd), mem⟩)) := by
    intro P
    have a0 : RAg (sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) P) (.run ⟨stack0A87, mem0A87⟩)
        (.running ⟨fin87.stk.map (den symT cd), mem⟩) :=
      ⟨hstk P, mem0_ag87 _ y mem hb hw (hσc P) (hσm P)⟩
    have r1 := arun_sound _ cd cdA0 (hcd P) tailPre87 _ _ a0
    have e1 : arun cdA0 tailPre87 (.run ⟨stack0A87, mem0A87⟩) = preA87 := rfl
    rw [e1, preA87_eq] at r1
    exact r1
  have hpre := preOK87_true
  unfold preOK87 at hpre
  rw [preA87_eq] at hpre
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at hpre
  obtain ⟨hlen, hhl, hxor⟩ := hpre
  have r0 := pre_ag 0
  cases hR : run cd tailPre87 (.running ⟨fin87.stk.map (den symT cd), mem⟩) with
  | failed => rw [hR] at r0; exact r0.elim
  | returned _ => rw [hR] at r0; exact r0.elim
  | running s1 =>
    obtain ⟨st1, mem1⟩ := s1
    cases hps : preStk87 with
    | nil => rw [hps] at hlen; simp at hlen
    | cons h tl =>
      rw [hps] at hhl hxor
      cases st1 with
      | nil => rw [hR] at r0; rw [hps] at r0; exact r0.1.elim
      | cons x rest =>
        let σ := sigT y mask mem ((nodesL fin87.stk).map (den symT cd)) x
        have r1 := pre_ag x
        rw [hR, hps] at r1
        obtain ⟨⟨hx, hrest⟩, hm1⟩ := r1
        have xbit : ∀ i, i < 256 → x.testBit i = mask.testBit (piOf i) := by
          intro i hi
          rw [hx.2, bv_testBit]
          simp only [List.headD_cons] at hxor
          rw [xorMask_sound σ _ _ (hxor i hi), xorPar_pow σ _ (pi_lt i hi)]
          rw [show 16384 + piOf i = 256 * 64 + piOf i by omega]; exact hσ64 x _ (pi_lt i hi)
        have hxlt : x < 2^256 := by rw [hx.2, ← hx.1]; exact bv_lt σ h
        have hP : WAg σ (varW 67) x := varW_ag σ 67 x hxlt (hσP x)
        have a2 : RAg σ postInit87 (.running ⟨x :: rest, mem1⟩) := by
          have : postInit87 = .run ⟨varW 67 :: preStk87.tail, mem0A87⟩ := by unfold postInit87; rw [preA87_eq]
          rw [this, hps]
          exact ⟨⟨hP, hrest⟩, hm1⟩
        have r2 := arun_sound σ cd cdA0 (hcd x) tailPost87 _ _ a2
        obtain ⟨out, hpost, hl128, -⟩ := chunk87_facts 0 (chunkOK87 0 (by decide))
        have e2 : arun cdA0 tailPost87 postInit87 = postA87 := rfl
        rw [e2, hpost] at r2
        have split : tail87 = tailPre87 ++ tailPost87 := (List.take_append_drop 53 tail87).symm
        rw [split, run_append, hR]
        revert r2
        generalize run cd tailPost87 (.running ⟨x :: rest, mem1⟩) = R
        intro r2
        cases R with
        | running _ => exact r2.elim
        | failed => exact r2.elim
        | returned o =>
          simp only [RAg] at r2
          subst r2
          congr 1
          exact out_bytes87 σ y mask x out hpost hl128 (hσc x) (hσP x) xbit

end MLDSA.KS.L5d
