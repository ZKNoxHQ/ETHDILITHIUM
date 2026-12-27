/- SPDX-License-Identifier: MIT
   L6c: one derived polynomial of A in the loop over A (5511 → 5511): the length word, derive from the
   template with lane 4 = column, row, 0x1f, then unpack23 of the words that the blocks do not fill. -/
import L6c.Unpack
import MLDSA.KS.Wire.Expand44

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- Lane 4 of the state of polynomial f = row·ℓ + col: col, row, the SHAKE128 domain byte 0x1f. -/
def lane4 (f l : Nat) : Nat := f % l + 256 * (f / l) + 0x1f0000

theorem lane4_eq (f l : Nat) (hl : 0 < l) (h1 : f % l < 256) (h2 : f / l < 256) :
    wor (wor (wmod f l) (wshl 8 (if l = 0 then 0 else f / l))) 0x1f0000 = lane4 f l := by
  unfold wor wmod wshl W lane4
  have hl0 : ¬l = 0 := by omega
  rw [if_neg hl0, if_neg hl0, if_pos (show 8 < 256 by decide), Nat.mod_eq_of_lt (show f / l * 2^8 < 2^256 by omega),
    Nat.mul_comm, or_shift _ _ 8 h1]
  rw [show (0x1f0000 : Nat) = 2^16 * 0x1f by rfl, or_shift _ _ 16 (by omega)]
  omega

theorem lane4_lt (f l : Nat) (h1 : f % l < 256) (h2 : f / l < 256) : lane4 f l < 2^64 := by
  unfold lane4; omega

/-- The 33 words of a derived polynomial: the length, the words that the blocks fill, the groups. -/
def dWords (Acc : List Nat) (cd : Nat → UInt8) (p : Nat) : List Nat :=
  32 :: (((List.range (Acc.length / 8)).map fun w => packN 32 (chunk Acc w)) ++ grpsL cd p (32 - Acc.length / 8))

/-- The words at d. -/
def WordsAt (mem : Nat → Nat) (d : Nat) (L : List Nat) : Prop := ∀ i, i < L.length → wordAt mem (d + 32 * i) = L.getD i 0

theorem wordsMem_out (L : List Nat) : ∀ (M : Nat → Nat) (a x : Nat), (x < a ∨ a + 32 * L.length ≤ x) →
    wordsMem M a L x = M x := by
  induction L with
  | nil => intro M a x _; rfl
  | cons v L ih =>
    intro M a x h
    rw [wordsMem, ih _ _ _ (by simp at h; omega), Rec.mstore_out _ _ _ _ (by simp at h; omega)]

theorem wordsMem_lt (L : List Nat) : ∀ (M : Nat → Nat) (a : Nat), (∀ x, M x < 256) → ∀ x, wordsMem M a L x < 256 := by
  induction L with
  | nil => intro M a h; exact h
  | cons v L ih => intro M a h; exact ih _ _ (Rec.mstore_lt _ _ _ h)

theorem wordsMem_at (L : List Nat) : ∀ (M : Nat → Nat) (a j : Nat), j < L.length → (∀ v ∈ L, v < 2^256) →
    wordAt (wordsMem M a L) (a + 32 * j) = L.getD j 0 := by
  induction L with
  | nil => intro M a j h; simp at h
  | cons v L ih =>
    intro M a j hj hv
    rw [wordsMem]
    cases j with
    | zero =>
      have e : wordAt (wordsMem (mstore M a v) (a + 32) L) a = wordAt (mstore M a v) a :=
        Rec.wordAt_congr _ _ _ (fun i hi => wordsMem_out L _ _ _ (by omega))
      show wordAt (wordsMem (mstore M a v) (a + 32) L) a = v
      rw [e, Rec.wordAt_mstore _ _ _ (hv v (by simp))]
    | succ j =>
      rw [show a + 32 * (j + 1) = a + 32 + 32 * j by omega, ih _ _ _ (by simp at hj; omega)
        (fun x hx => hv x (by simp [hx]))]
      rfl

/-- The coefficients that b blocks from the state T accept, 256 at most. -/
def accOf (T : Nat → Nat) (b : Nat) : List Nat := ((blocksF keccakF T b).filter (· < q)).take 256

theorem accOf_length (T : Nat → Nat) (b : Nat) : (accOf T b).length ≤ 256 := by
  unfold accOf; rw [List.length_take]; omega

theorem grp_lt (cd : Nat → UInt8) (a : Nat) : Wire.grp cd a < 2^256 := by
  rw [grp_eq, MLDSA.pack_eq]
  have := packN_lt 32 (Wire.group 23 8 (cdBytes cd a 23))
  rwa [show (Wire.group 23 8 (cdBytes cd a 23)).length = 8 by simp [Wire.group]] at this

theorem grpsL_lt (cd : Nat → UInt8) : ∀ (p r : Nat), ∀ v ∈ grpsL cd p r, v < 2^256
  | _, 0 => by intro v hv; simp [grpsL_zero] at hv
  | p, r + 1 => by
    intro v hv
    rw [grpsL_succ] at hv
    rcases List.mem_cons.mp hv with h | h
    · rw [h]; exact grp_lt cd p
    · exact grpsL_lt cd (p + 23) r v h

theorem grpsL_getD (cd : Nat → UInt8) : ∀ (p r j : Nat), j < r → (grpsL cd p r).getD j 0 = Wire.grp cd (p + 23 * j)
  | _, 0, _, h => absurd h (by omega)
  | p, r + 1, 0, _ => by rw [grpsL_succ, List.getD_cons_zero, Nat.mul_zero, Nat.add_zero]
  | p, r + 1, j + 1, h => by
    rw [grpsL_succ, List.getD_cons_succ, grpsL_getD cd (p + 23) r j (by omega),
      show p + 23 + 23 * j = p + 23 * (j + 1) by omega]

/-- **One derived polynomial** (5511 → 5511). -/
theorem derivedRun (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (n23 l dst st k helper f w y8 ptr y10 y11 y12 y13 y14 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call helper (encState T) = some (encState (keccakF T)))
    (Ttpl : Nat → Nat) (hb : ∀ x, mem x < 256) (hT : StAt mem (st + 800) Ttpl) (hTl : ∀ i, Ttpl i < 2^64)
    (hkl : f < wmul k l)
    (hbit : (wand (wshr f (wshr (wsub 256 (wand n23 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8))
      (wshl 8 (cdword E.toEnv.cd w)))) 1) = 0)
    (hcnt : (E.toEnv.cd ptr).toNat ≠ 0) (hl : 0 < l) (hfl1 : f % l < 256) (hfl2 : f / l < 256)
    (hlay : st + 1600 ≤ dst) (hdst : dst + 4096 < 2^200) (hptr : ptr + 1 + 23 * 32 < 2^200) (hf : f + 1 < 2^256) :
    ∃ memF rdsF bufF,
      Run E ⟨5511, n23 :: l :: dst :: st :: k :: helper :: f :: w :: y8 :: ptr :: y10 :: y11 :: y12 :: y13 :: y14 :: S,
          mem, rds⟩ buf
        ⟨5511, n23 :: l :: (dst + 1056) :: st :: k :: helper :: (f + 1) :: w :: y8 ::
          (ptr + 1 + 23 * (32 - (accOf (lane4St Ttpl (lane4 f l)) (E.toEnv.cd ptr).toNat).length / 8)) ::
          y10 :: y11 :: y12 :: y13 :: y14 :: S, memF, rdsF⟩ bufF ∧
      WordsAt memF dst (dWords (accOf (lane4St Ttpl (lane4 f l)) (E.toEnv.cd ptr).toNat) E.toEnv.cd (ptr + 1)) ∧
      (∀ x, memF x < 256) ∧
      (∀ x, (x < st ∨ st + 800 ≤ x) → (x < dst ∨ dst + 1056 ≤ x) → memF x = mem x) := by
  have s1 := wADerive E v44 v65 v87 h44 h65 h87 C n23 l dst st k helper f w y8 ptr
    (y10 :: y11 :: y12 :: y13 :: y14 :: S) mem rds buf (by rw [if_pos hkl]; decide) hbit
    (by rw [if_pos (show 0 < 32 by decide), cdword_byte0, if_neg hcnt])
  unfold wADerive_mem at s1
  rw [wadd_small st 800 (by omega), lane4_eq f l hl hfl1 hfl2, wadd_small dst 32 (by omega),
    if_pos (by decide), cdword_byte0] at s1
  generalize hB : (E.toEnv.cd ptr).toNat = b at s1 hcnt ⊢
  have hblt : b < 256 := by rw [← hB]; exact UInt8.toNat_lt _
  have hb1 := Rec.mstore_lt mem dst 32 hb
  have hT1 : StAt (mstore mem dst 32) (st + 800) Ttpl :=
    stAt_frame _ _ _ _ hT (fun x _ hx => Rec.mstore_out _ _ _ _ (by omega))
  obtain ⟨m2, rd2, b2, r2, W2, B2, F2⟩ := deriveRun E v44 v65 v87 h44 h65 h87 C st (st + 800) helper (lane4 f l)
    (dst + 32) b (0x420 :: dst :: ptr :: 0x1637 :: 1 :: l :: n23 :: l :: 1 :: st :: k :: helper :: w :: y8 :: f ::
      y10 :: y11 :: y12 :: y13 :: y14 :: S) keccakF hperm (fun T _ i => keccakF_lt T i) Ttpl (mstore mem dst 32) rds
    buf hb1 hT1 hTl (lane4_lt f l hfl1 hfl2) (by omega) (by omega) (by omega) (by omega)
  have hA := accOf_length (lane4St Ttpl (lane4 f l)) b
  generalize hAcc : (((blocksF keccakF (lane4St Ttpl (lane4 f l)) b).filter (· < q)).take 256) = Acc at r2 W2
  have hAcc' : accOf (lane4St Ttpl (lane4 f l)) b = Acc := hAcc
  rw [hAcc'] at hA ⊢
  have s3 := wAUnpack E v44 v65 v87 h44 h65 h87 C (dst + 32 + 32 * (Acc.length / 8)) 0x420 dst ptr 0x1637 1 l n23 l 1
    (st :: k :: helper :: w :: y8 :: f :: y10 :: y11 :: y12 :: y13 :: y14 :: S) m2 rd2 b2
  rw [wadd_small dst 0x420 (by omega), wneg224 _ (by omega) (by omega), wadd_small ptr 1 (by omega)] at s3
  have s4 := unpackRun E v44 v65 v87 h44 h65 h87 C (dst + 1056) (32 - Acc.length / 8) (ptr + 1) 1 l n23 l (dst + 1056)
    st k helper w y8 f y10 y11 y12 (y13 :: y14 :: S) rd2 b2 m2 (by omega) (by omega) (by omega) (by omega)
  rw [show dst + 1056 - 32 * (32 - Acc.length / 8) = dst + 32 + 32 * (Acc.length / 8) by omega,
    wadd_small f 1 (by omega)] at s4
  refine ⟨_, rd2, b2, run_trans s1 (run_trans r2 (run_trans s3 s4)), ?_, wordsMem_lt _ _ _ B2, ?_⟩
  · intro i hi
    unfold dWords at hi ⊢
    simp only [List.length_cons, List.length_append, List.length_map, List.length_range, grpsL_length] at hi
    by_cases h0 : i = 0
    · subst h0
      simp only [Nat.mul_zero, Nat.add_zero, List.getD_cons_zero]
      rw [Rec.wordAt_congr _ m2 _ (fun j hj => wordsMem_out _ _ _ _ (by omega)),
        Rec.wordAt_congr _ (mstore mem dst 32) _ (fun j hj => F2 _ (by omega) (by omega)),
        Rec.wordAt_mstore _ _ _ (by decide)]
    · obtain ⟨j, rfl⟩ : ∃ j, i = j + 1 := ⟨i - 1, by omega⟩
      rw [List.getD_cons_succ]
      by_cases hj : j < Acc.length / 8
      · rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by simp; omega), List.getElem?_map,
          List.getElem?_range hj, Option.map_some, Option.getD_some,
          Rec.wordAt_congr _ m2 _ (fun t ht => wordsMem_out _ _ _ _ (by omega)),
          show dst + 32 * (j + 1) = dst + 32 + 32 * j by omega, W2 j hj]
      · rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp; omega), List.length_map, List.length_range,
          ← List.getD_eq_getElem?_getD,
          show dst + 32 * (j + 1) = dst + 32 + 32 * (Acc.length / 8) + 32 * (j - Acc.length / 8) by omega,
          wordsMem_at _ _ _ _ (by rw [grpsL_length]; omega) (grpsL_lt _ _ _)]
  · intro x hx hx'
    rw [wordsMem_out _ _ _ _ (by rw [grpsL_length]; omega), F2 x hx (by omega), Rec.mstore_out _ _ _ _ (by omega)]

end L6c
