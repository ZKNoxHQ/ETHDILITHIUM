/- SPDX-License-Identifier: MIT
   L22c: lemmas for the glue of `dilithiumCore2DotPacked`: layouts read through pointwise agreement of memories,
   word arithmetic without wrap-around, the response and challenge vectors of `wN` from the forward transforms'
   inputs, the challenge bound, the facts of `phaseHintBuffer(768)` (L21d `hbRun`). -/
import L22c.Spec
import L21d.PTd
import L21d.Loop
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L19f.EthMLDSA L20f L21c

theorem wordAt_agree (m m' : Nat → Nat) (a : Nat) (h : ∀ x, a ≤ x → x < a + 32 → m' x = m x) :
    wordAt m' a = wordAt m a :=
  L21d.wordAt_ext _ _ a (fun x h1 h2 => h x h1 h2)

theorem readMem_agree (m m' : Nat → Nat) (a n : Nat) (h : ∀ x, a ≤ x → x < a + n → m' x = m x) :
    readMem m' a n = readMem m a n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  rw [List.mem_range] at hi
  exact h _ (by omega) (by omega)

theorem packed_agree (m m' : Nat → Nat) (p : Nat) (f : Nat → Nat) (h : ∀ x, p ≤ x → x < p + 2080 → m' x = m x)
    (hp : Packed m p f) : Packed m' p f := by
  refine ⟨by rw [wordAt_agree m m' p (fun x h1 h2 => h x h1 (by omega))]; exact hp.1, fun k hk => ?_⟩
  rw [wordAt_agree m m' _ (fun x h1 h2 => h x (by omega) (by omega))]
  exact hp.2 k hk

theorem keyPoly_agree (m m' : Nat → Nat) (p : Nat) (a : Array Nat) (h : ∀ x, p ≤ x → x < p + 1056 → m' x = m x)
    (hp : KeyPoly m p a) : KeyPoly m' p a := by
  refine ⟨by rw [wordAt_agree m m' p (fun x h1 h2 => h x h1 (by omega))]; exact hp.1, fun w hw => ?_⟩
  rw [wordAt_agree m m' _ (fun x h1 h2 => h x (by omega) (by omega))]
  exact hp.2 w hw

theorem keyRow_agree (m m' : Nat → Nat) (p : Nat) (key : Key) (i : Nat)
    (h : ∀ x, p ≤ x → x < p + 160 → m' x = m x)
    (hq : ∀ j, j < 4 → ∀ x, wordAt m (p + 32 + 32 * j) ≤ x → x < wordAt m (p + 32 + 32 * j) + 1056 → m' x = m x)
    (hp : KeyRow m p key i) : KeyRow m' p key i := by
  refine ⟨by rw [wordAt_agree m m' p (fun x h1 h2 => h x h1 (by omega))]; exact hp.1, fun j hj => ?_⟩
  rw [wordAt_agree m m' _ (fun x h1 h2 => h x (by omega) (by omega))]
  exact keyPoly_agree m m' _ _ (hq j hj) (hp.2 j hj)

theorem wshl_c (s v : Nat) (hs : s < 256) (h : v * 2 ^ s < 2 ^ 256) : wshl s v = v * 2 ^ s := by
  unfold wshl W
  rw [if_pos hs, Nat.mod_eq_of_lt h]

/-- The pointer of element i of a memory array at p. -/
theorem idx_addr (i p : Nat) (h : p + 32 + 32 * i < 2 ^ 200) (hi : i < 2 ^ 100) :
    wadd (wadd (wshl 5 i) p) 32 = p + 32 + 32 * i := by
  rw [wshl_c 5 i (by decide) (by omega), L21d.wadd_s (i * 2 ^ 5) p (by omega), L21d.wadd_s _ 32 (by omega)]
  omega

theorem idx_addr' (i p : Nat) (h : p + 32 * i < 2 ^ 200) (hi : i < 2 ^ 100) : wadd (wshl 5 i) p = p + 32 * i := by
  rw [wshl_c 5 i (by decide) (by omega), L21d.wadd_s _ _ (by omega)]
  omega

/-- The lazy lanes of z_j. -/
def fz (x j k : Nat) : Nat := q + 131072 - fieldN 18 x (256 * j + k)

/-- The NTT of z_j that the forward transform writes. -/
def zvec (x j : Nat) : Array Nat := transformN false (fun k => fz x j k % q)

theorem transformN_mod (v : Poly) : transformN false (fun k => v k % q) = transformN false v := by
  rw [← transform_eq]
  exact congrArg toCoeffs (ntt_residue_eq _ _ _ (fun i => Nat.mod_mod _ _))

theorem response_getD (x j : Nat) (hj : j < 4) : (responseN .l44 x).getD j #[] = zvec x j := by
  rw [← response_eq]
  unfold responseE zvec
  rw [Array.getD_eq_getD_getElem?, List.getElem?_toArray, List.getElem?_map, List.getElem?_range (by exact hj)]
  simp only [Option.map_some, Option.getD_some]
  show toCoeffs (nttEvm (schedule false) _) = toCoeffs (nttNoble (schedule false) _)
  apply congrArg toCoeffs
  apply ntt_residue_eq
  intro i
  rw [field_eq, Nat.mod_mod]
  show (q + 131072 - fieldN 18 x (256 * j + i)) % q = _
  rfl

theorem fz_lt (x j k : Nat) : fz x j k < 2 * q := by
  unfold fz; unfold q; omega

/-- A challenge of `sampleNoble` has coefficients below q (as L16j `sample_lt`). -/
theorem sample_lt44 (sg : Nat) (T : List Nat) (c : Nat → Nat) (h : sampleNoble .l44 sg T = some c) : ∀ k, c k < q := by
  unfold sampleNoble Ball.runN at h
  cases hn : Ball.noble Level.l44.tau (256 - Level.l44.tau) sg Ball.zero (T.map (· % 256)) with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    have e := (Option.some.inj h).symm
    intro k
    rw [e]
    unfold Ball.repr
    have h1 : 0 ≤ r.2.1 k % (q : Int) := Int.emod_nonneg _ (by decide)
    have h2 : r.2.1 k % (q : Int) < q := Int.emod_lt_of_pos _ (by decide)
    show (r.2.1 k % (q : Int)).toNat < q
    omega

/-! ## `phaseHintBuffer(768)` -/

theorem hb_round : wand (wadd 832 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 832 := by
  decide

theorem hb_v1 (E : Env3) (y0 : Nat) (mem : Nat → Nat) (h : wordAt mem 64 + 832 < 2 ^ 32) :
    L21d.hbRun_v1 E y0 mem = 0 := by
  unfold L21d.hbRun_v1
  rw [hb_round, L21d.wadd_s _ _ (by omega), if_neg (by omega), if_neg (by omega)]
  rfl

theorem hb_fr (E : Env3) (y0 : Nat) (mem : Nat → Nat) (x : Nat) (h1 : 96 ≤ x) (h2 : x < wordAt mem 64)
    (h : wordAt mem 64 + 832 < 2 ^ 32) : L21d.hbRun_mem E y0 mem x = mem x := by
  unfold L21d.hbRun_mem L21d.hbRun_m4 L21d.hbRun_m3 L21d.hbRun_m2
  rw [L21d.mstore_out _ _ _ x (by omega), writeMem_out _ _ _ x (Or.inl (by rw [L21d.wadd_s _ _ (by omega)]; omega)),
    L21d.mstore_out _ _ _ x (by omega), L21d.mstore_out _ _ _ x (by omega)]

theorem hb_fp (E : Env3) (y0 : Nat) (mem : Nat → Nat) (h : wordAt mem 64 + 832 < 2 ^ 32) (h96 : 96 ≤ wordAt mem 64) :
    wordAt (L21d.hbRun_mem E y0 mem) 64 = wordAt mem 64 + 832 := by
  have e : ∀ x, 64 ≤ x → x < 64 + 32 → L21d.hbRun_mem E y0 mem x =
      mstore mem 64 (wadd (wordAt mem 64) 832) x := by
    intro x h1 h2
    unfold L21d.hbRun_mem L21d.hbRun_m4 L21d.hbRun_m3 L21d.hbRun_m2
    rw [L21d.mstore_out _ _ _ x (by omega), writeMem_out _ _ _ x (Or.inl (by rw [L21d.wadd_s _ _ (by omega)]; omega)),
      L21d.mstore_out _ _ _ x (by omega), hb_round]
  rw [wordAt_agree (mstore mem 64 (wadd (wordAt mem 64) 832)) _ 64 (fun x h1 h2 => e x h1 h2), wordAt_eq, wordN_mstore_in 32 _ _ _ _ (Nat.le_refl _) (Nat.le_refl _)]
  rw [show 64 + 32 - 64 - 32 = 0 by rfl, Nat.pow_zero, Nat.div_one, L21d.wadd_s _ _ (by omega)]
  exact Nat.mod_eq_of_lt (by omega)

theorem hb_len (E : Env3) (y0 : Nat) (mem : Nat → Nat) (h : wordAt mem 64 + 832 < 2 ^ 32) :
    wordAt (L21d.hbRun_mem E y0 mem) (wordAt mem 64) = 768 := by
  unfold L21d.hbRun_mem L21d.hbRun_m4
  rw [wordAt_eq, wordN_mstore_in 32 _ _ _ _ (Nat.le_refl _) (Nat.le_refl _),
    show wordAt mem 64 + 32 - wordAt mem 64 - 32 = 0 by omega]

end L22c
