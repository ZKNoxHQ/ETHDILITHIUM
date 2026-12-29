/- SPDX-License-Identifier: MIT
   W4: the runs of the head of a group (12968) and of the loop that fills the records (12992). -/
import W4.Collect

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (weave weave_lt)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem w4_take (P : Par) (g f : Nat) (fs : Nat → Nat) (hg : g < 4) (hl : lane4 f P.l < 2^64) :
    wor (wshl g (spread (lane4 f P.l))) (w4At P g fs) = w4At P (g + 1) (fun i => if i = g then f else fs i) := by
  unfold w4At
  rw [weave_add _ _ _ hl hg (if_neg (Nat.lt_irrefl _))]
  congr 1
  funext k
  by_cases h : k = g
  · subst h; rw [if_pos rfl, if_pos (by omega)]; show _ = lane4 (if k = k then f else fs k) P.l; rw [if_pos rfl]
  · rw [if_neg h]
    by_cases h' : k < g
    · rw [if_pos h', if_pos (by omega)]; show _ = lane4 (if k = g then f else fs k) P.l; rw [if_neg h]
    · rw [if_neg h', if_neg (by omega)]

theorem nA_wmul (P : Par) (cd : Nat → UInt8) (H : ParOK P cd) : wmul P.k P.l = P.nA := by
  have := H.nA
  unfold wmul W Par.nA at *
  exact Nat.mod_eq_of_lt (by omega)

theorem par_div (P : Par) (cd : Nat → UInt8) (H : ParOK P cd) (f : Nat) (hf : f < P.nA) :
    f % P.l < 256 ∧ f / P.l < 256 := by
  have h1 := Nat.mod_lt f H.l0
  have h2 := H.l8
  have h3 := Nat.div_le_self f P.l
  have h4 := H.nA
  exact ⟨by omega, by omega⟩

/-- The stack of the loop over the records at 12992. -/
def stCo (P : Par) (helper n f g : Nat) (fs : Nat → Nat) (S : List Nat) : List Nat :=
  w4At P g fs :: stGr P helper n f S

theorem collectLoop (E : Env3) (K : Imms) (C : W4Code E K) (P : Par) (H : ParOK P E.toEnv.cd) (f0 helper n a b : Nat)
    (S : List Nat) (rds : Nat) (buf : List Nat) (N : Nat) :
    ∀ (f g mx : Nat) (fs : Nat → Nat) (mem : Nat → Nat), f + N = P.nA → CInv P E.toEnv.cd f0 f g mx fs mem →
      ∃ f' g' mx' fs' mem', Run E ⟨12992, stCo P helper n f g fs (a :: b :: S), mem, rds⟩ buf
          ⟨12992, stCo P helper n f' g' fs' (a :: b :: S), mem', rds⟩ buf ∧
        CInv P E.toEnv.cd f0 f' g' mx' fs' mem' ∧ (f' = P.nA ∨ g' = 4) ∧ f ≤ f' ∧
        (∀ x, ((192 ≤ x ∧ x < 224) ∨ P.B + 2528 ≤ x) → mem' x = mem x) := by
  induction N with
  | zero =>
    intro f g mx fs mem hN I
    exact ⟨f, g, mx, fs, mem, fun m => ⟨m, reach4_refl E _⟩, I, Or.inl (by omega), Nat.le_refl _, fun _ _ => rfl⟩
  | succ N ih =>
    intro f g mx fs mem hN I
    by_cases hg4 : g = 4
    · exact ⟨f, g, mx, fs, mem, fun m => ⟨m, reach4_refl E _⟩, I, Or.inr hg4, Nat.le_refl _, fun _ _ => rfl⟩
    have hg : g < 4 := by have := I.hg; omega
    have hB0 := H.B0
    have hB1 := H.B1
    have hcs := H.cs
    have hn := H.nA
    have hrk := rk_le P.mb f
    have hf : f < P.nA := by omega
    have hmk := H.mask f hf
    unfold maskW at hmk
    have h1 : wand (if f < wmul P.k P.l then 1 else 0) (if g < 4 then 1 else 0) ≠ 0 := by
      rw [nA_wmul P _ H, if_pos hf, if_pos hg]; decide
    by_cases hm : P.mb f = true
    · -- an explicit polynomial
      have s := wGSkip E K C (w4At P g fs) helper (P.nA + 7) P.l P.k P.w n (P.cs + rk P.mb f) a b g f S mem rds buf
        I.sg I.sf h1 (by rw [hmk, if_pos hm]; rfl)
      unfold wGSkip_mem at s
      rw [wadd_small f 1 (by omega)] at s
      have hrk' : rk P.mb (f + 1) = rk P.mb f := by show rk P.mb f + _ = _; rw [if_pos hm]; rfl
      have hout : ∀ x, (x < 288 ∨ 320 ≤ x) → mstore mem 288 (f + 1) x = mem x := fun x h => Rec.mstore_out _ _ _ _ (by omega)
      have hw : ∀ c, (c + 32 ≤ 288 ∨ 320 ≤ c) → wordAt (mstore mem 288 (f + 1)) c = wordAt mem c := fun c h =>
        wordAt_mstore_ne _ _ _ _ (by omega)
      have r0 : ∀ i, 320 ≤ recA P.B i := fun i => by unfold recA; omega
      have I' : CInv P E.toEnv.cd f0 (f + 1) g mx fs (mstore mem 288 (f + 1)) :=
        ⟨Rec.mstore_lt _ _ _ I.bytes, by rw [hw _ (by omega)]; exact I.sg, by rw [hw _ (by omega)]; exact I.spk,
          by rw [hw _ (by omega)]; exact I.smx, Rec.wordAt_mstore _ _ _ (by omega), by rw [hw _ (by omega)]; exact I.sB,
          I.hg, ⟨by have := I.hf; omega, by omega⟩, I.hmx,
          fun i hi => recAt_frame _ _ _ _ _ (I.recs i hi) (fun x hx _ => hout x (by have := r0 i; omega)),
          fun i hi => by rw [hw _ (by have := r0 i; omega)]; exact I.rf i hi,
          fun i hi => by rw [hw _ (by have := r0 i; omega)]; exact I.rb i hi,
          fun i hi => by rw [hw _ (by have := r0 i; omega)]; exact I.rd i hi, I.cmx, I.mono,
          fun i hi => ⟨(I.rng i hi).1, by have := (I.rng i hi).2.1; omega, (I.rng i hi).2.2⟩,
          fun i h0 h1 hmb => by
            by_cases h : i = f
            · subst h; rw [hm] at hmb; exact absurd hmb (by decide)
            · exact I.cov i h0 (by omega) hmb⟩
      obtain ⟨f', g', mx', fs', m', r, J, he, hle, hfr⟩ := ih (f + 1) g mx fs _ (by omega) I'
      refine ⟨f', g', mx', fs', m', run_trans ?_ r, J, he, by omega, fun x hx => by rw [hfr x hx, hout x (by omega)]⟩
      unfold stCo stGr
      rw [hrk']
      exact s
    · -- a derived polynomial
      have hm' : P.mb f = false := by cases h : P.mb f; rfl; exact absurd h hm
      have er : wshl 8 g = 256 * g := wshl8 g hg
      have hcnt := H.cnt f hf hm'
      have hd := par_div P _ H f hf
      have hl4 := lane4_eq f P.l H.l0 hd.1 hd.2
      have hl4' := lane4_lt f P.l hd.1 hd.2
      have hcl : P.cnt E.toEnv.cd f < 256 := UInt8.toNat_lt _
      have hbyte : (if 0 < 32 then cdword E.toEnv.cd (P.cs + rk P.mb f) / 256 ^ (31 - 0) % 256 else 0) =
          P.cnt E.toEnv.cd f := by rw [if_pos (by decide), cdword_byte0]; rfl
      have hrk' : P.cs + rk P.mb (f + 1) = wadd 1 (P.cs + rk P.mb f) := by
        rw [wadd_small _ _ (by omega)]; show P.cs + (rk P.mb f + _) = _; rw [if_neg hm]; omega
      have ea : ∀ o r, r = P.B + 256 * g + o → o < 2^20 → wadd (wadd P.B (wshl 8 g)) o = r := fun o r h1 h2 => by
        rw [er, wadd_small P.B _ (by omega), wadd_small _ _ (by omega), h1]
      have ed : ∀ o r, r = P.B + 1056 * f + o → o < 2^20 → wadd (wadd P.B (wmul f 0x420)) o = r := fun o r h1 h2 => by
        rw [show wmul f 0x420 = 1056 * f by unfold wmul W; omega, wadd_small P.B _ (by omega), wadd_small _ _ (by omega), h1]
      have a0 := ea 0x5e0 (recA P.B g) (by unfold recA; omega) (by decide)
      have a1 := ea 0x600 (recA P.B g + 32) (by unfold recA; omega) (by decide)
      have a2 := ea 0x620 (recA P.B g + 64) (by unfold recA; omega) (by decide)
      have a3 := ea 0x640 (recA P.B g + 96) (by unfold recA; omega) (by decide)
      have a4 := ea 0x660 (recA P.B g + 128) (by unfold recA; omega) (by decide)
      have a5 := ea 0x680 (recA P.B g + 160) (by unfold recA; omega) (by decide)
      have a6 := ea 0x6a0 (recA P.B g + 192) (by unfold recA; omega) (by decide)
      have d0 := ed 0x11a0 (P.dst f) (by unfold Par.dst; omega) (by decide)
      have d1 := ed 0x15a0 (P.dst f + 1024) (by unfold Par.dst; omega) (by decide)
      have hrec : ∀ (mx' : Nat) (o : Option Nat), (o = none ∧ mx' = mx ∨ o = some mx') → mx ≤ mx' → P.cnt E.toEnv.cd f ≤ mx' →
          mx' < 256 → Run E ⟨12992, stCo P helper n f g fs (a :: b :: S), mem, rds⟩ buf
            ⟨12992, stCo P helper n (f + 1) (g + 1) (fun i => if i = g then f else fs i) (a :: b :: S),
              takeMem mem (recA P.B g) (P.dst f) f (P.cnt E.toEnv.cd f) g o, rds⟩ buf →
          ∃ f' g' mx' fs' mem', Run E ⟨12992, stCo P helper n f g fs (a :: b :: S), mem, rds⟩ buf
              ⟨12992, stCo P helper n f' g' fs' (a :: b :: S), mem', rds⟩ buf ∧
            CInv P E.toEnv.cd f0 f' g' mx' fs' mem' ∧ (f' = P.nA ∨ g' = 4) ∧ f ≤ f' ∧
            (∀ x, ((192 ≤ x ∧ x < 224) ∨ P.B + 2528 ≤ x) → mem' x = mem x) := by
        intro mx' o ho h1 h2 h3 s
        obtain ⟨f', g', mx'', fs', m', r, J, he, hle, hfr⟩ := ih (f + 1) (g + 1) mx' _ _ (by omega)
          (cinv_take P _ H f0 f g mx mx' fs mem I hg hf hm' o ho h1 h2 h3)
        exact ⟨f', g', mx'', fs', m', run_trans s r, J, he, by omega, fun x hx => by
          rw [hfr x hx, takeMem_out _ _ _ _ _ _ _ _ (by unfold recA; omega) (by omega)]⟩
      have hbit : (if wand (wshr f (wshr (wsub 256 (wand (P.nA + 7)
          0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8)) (wshl 8 (cdword E.toEnv.cd P.w)))) 1 = 0
          then 1 else 0) ≠ 0 := by rw [hmk, if_neg hm]; decide
      by_cases hmx : mx < P.cnt E.toEnv.cd f
      · refine hrec (P.cnt E.toEnv.cd f) (some _) (Or.inr rfl) (by omega) (Nat.le_refl _) hcl ?_
        have s := wGMax E K C (w4At P g fs) helper (P.nA + 7) P.l P.k P.w n (P.cs + rk P.mb f) a b g f P.B mx S mem rds buf
          I.sg I.sf I.sB I.smx
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          h1 hbit (by rw [hbyte, if_neg hcnt]) (by rw [hbyte, if_pos hmx]; decide)
        unfold wGMax_mem at s
        rw [hbyte, hl4, a0, a1, a2, a3, a4, a5, a6, d0, d1, wadd_small g 1 (by omega), wadd_small f 1 (by omega),
          show spr 6 3 _ _ _ = spread (lane4 f P.l) from rfl, w4_take P g f fs hg hl4', ← hrk'] at s
        exact s
      · refine hrec mx none (Or.inl ⟨rfl, rfl⟩) (Nat.le_refl _) (by omega) I.hmx ?_
        have s := wGRec E K C (w4At P g fs) helper (P.nA + 7) P.l P.k P.w n (P.cs + rk P.mb f) a b g f P.B mx S mem rds buf
          I.sg I.sf I.sB I.smx
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          (by rw [er]; hdisj) (by rw [er]; hdisj) (by rw [er]; hdisj)
          h1 hbit (by rw [hbyte, if_neg hcnt]) (by rw [hbyte, if_neg hmx])
        unfold wGRec_mem at s
        rw [hbyte, hl4, a0, a1, a2, a3, a4, a5, a6, d0, d1, wadd_small g 1 (by omega), wadd_small f 1 (by omega),
          show spr 6 3 _ _ _ = spread (lane4 f P.l) from rfl, w4_take P g f fs hg hl4', ← hrk'] at s
        exact s

end W4
