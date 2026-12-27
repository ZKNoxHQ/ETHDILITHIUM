/- SPDX-License-Identifier: MIT
   The slab phase of ML-DSA-87: the two terminal calls feed the key contracts.

   DFQ87X2 calls the terminal twice, on the responses 0 .. 3 (group 0) and
   on the responses 4 .. 6 and the challenge (group 1), and a key contract
   reads the record bytes of group g at 8192·g + 128·m, each Z word seven
   bytes late. `slab_terminal`: when the input of a key contract holds, for
   both groups, the bytes of the records first .. first + nq - 1 of the
   terminal (`hrec`), and seven zero bytes after the last record of each
   group (`htail`), every output word is Noble's two lazy inverse layers of
   A·ẑ - t1·ĉ on its quartet, ẑ_j and ĉ the NTT of the inputs given to the
   forward kernel (`ForwardOutN 4` per group). The late load works because a
   Z word is below 2^170: its top seven bytes are zero (`late_word`). -/
import L5.TSpec87
import L5.Slab87Spec

set_option autoImplicit false

namespace MLDSA.KS.S87
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.QTerm (phi zOff)
open MLDSA.KS.QT87 (kron4 gain)
open MLDSA.KS.L5 (ForwardOutN)

theorem wordN_one (f : Nat → Nat) (o : Nat) : wordN 1 f o = f o := by
  simp [wordN]

/-- Words read at two offsets agree when the bytes agree. -/
theorem wordN_congr' (k : Nat) (f g : Nat → Nat) (o o' : Nat) (h : ∀ i, i < k → f (o+i) = g (o'+i)) :
    wordN k f o = wordN k g o' := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [wordN_add k 1, wordN_add k 1, ih (fun i hi => h i (by omega)), wordN_one, wordN_one, h k (by omega)]

theorem wordN_zero (k : Nat) (f : Nat → Nat) (o : Nat) (h : ∀ i, i < k → f (o+i) = 0) : wordN k f o = 0 := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [wordN_add k 1, ih (fun i hi => h i (by omega)), wordN_one, h k (by omega)]

theorem kron4_lt (f : Nat → Nat) (hf : ∀ j, j < 4 → f j < q) : kron4 f < 2^170 := by
  have h0 := hf 0 (by decide); have h1 := hf 1 (by decide)
  have h2 := hf 2 (by decide); have h3 := hf 3 (by decide)
  unfold kron4; unfold q at *; omega

/-- A word below 2^200 of bytes: its top seven bytes are zero, the rest is the word. -/
theorem split_200 (f : Nat → Nat) (b W : Nat) (hb : ∀ i, i < 32 → f (b+i) < 256)
    (hW : wordN 32 f b = W) (hlt : W < 2^200) :
    wordN 7 f b = 0 ∧ wordN 25 f (b+7) = W := by
  have e := wordN_add 7 25 f b
  have l := wordN_lt 25 f (b+7) (fun i hi => by rw [Nat.add_assoc]; exact hb (7+i) (by omega))
  rw [show (7:Nat) + 25 = 32 from rfl, hW] at e
  have p : (256:Nat)^25 = 2^200 := by decide
  rw [p] at e l
  constructor
  · generalize wordN 7 f b = t at *
    rcases Nat.eq_zero_or_pos t with h | h
    · exact h
    · exfalso
      have : 2^200 ≤ t * 2^200 := Nat.le_mul_of_pos_left _ h
      omega
  · generalize wordN 7 f b = t at *
    rcases Nat.eq_zero_or_pos t with h | h
    · subst h; omega
    · exfalso
      have : 2^200 ≤ t * 2^200 := Nat.le_mul_of_pos_left _ h
      omega

/-- A load seven bytes late: 2^56 times the word when the word is below 2^200
    and the next seven bytes are zero. -/
theorem late_word (f : Nat → Nat) (b W : Nat) (hb : ∀ i, i < 32 → f (b+i) < 256)
    (hW : wordN 32 f b = W) (hlt : W < 2^200) (hz : wordN 7 f (b+32) = 0) :
    wordN 32 f (b+7) = 2^56 * W := by
  obtain ⟨_, h25⟩ := split_200 f b W hb hW hlt
  rw [show (32:Nat) = 25 + 7 from rfl, wordN_add 25 7, h25, show b + 7 + 25 = b + 32 by omega, hz]
  rw [show (256:Nat)^7 = 2^56 by decide]; omega

/-- Column col of NTT coefficient k: group col / 4, input col % 4 of that group. -/
def nttCols (u : Nat → Nat → Poly) (k col : Nat) : Nat := (transformE false (u (col / 4) (col % 4))).getD k 0

theorem slab_terminal (key : Key) (u : Nat → Nat → Poly) (cdT : Nat → Nat → UInt8)
    (hf : ∀ g, g < 2 → ForwardOutN 4 (cdT g) (u g))
    (first nq st : Nat) (hnq : nq ≤ 64) (hfirst : first + nq ≤ 64)
    (hst : 32*nq + 24 ≤ st) (hst' : st * 7 + 32 * nq + 56 < 65536) (cd : Nat → UInt8) (rest : List UInt8)
    (hrec : ∀ g, g < 2 → ∀ m, m < nq → ∀ off, off < 128 →
      (cd (8192*g + 128*m + off)).toNat = QT87.termMem (cdT g) (128*(first + m) + off))
    (htail : ∀ g, g < 2 → ∀ j, j < 7 → cd (8192*g + 128*nq + j) = 0) :
    exec (slabCode key first nq st ++ rest) cd = .returned (slabOut cd nq st (keyK first) (keyAA key first)) ∧
    ∀ r m, r < 8 → m < nq →
      wordN 32 (slabMem cd nq st (keyK first) (keyAA key first)) (outAt st r m) =
        quartetWord key r (first + m) (nttCols u) := by
  apply slab_rows key first nq st hnq hfirst hst hst' cd rest
  intro m hm i hi g hg
  let f : Nat → Nat := fun a => (cd a).toNat
  -- the record word of the terminal
  have hz (n idx : Nat) (hn : n < 64) (hidx : idx < 4) :
      wordN 32 (QT87.termMem (cdT g)) (128*n + zOff idx) =
        kron4 (fun j => gain j * (phi (4*n + idx) * (transformE false (u g j)).getD (4*n + idx) 0) % q) :=
    QT87.record_z (cdT g) (u g) (hf g hg) n idx hn hidx
  have hzOff (idx : Nat) (hidx : idx < 4) : zOff idx ≤ 96 ∧ zOff idx % 32 = 0 := by
    rcases (show idx = 0 ∨ idx = 1 ∨ idx = 2 ∨ idx = 3 by omega) with rfl|rfl|rfl|rfl <;> decide
  -- the word in the input, at the record position
  have hin (m' idx : Nat) (hm' : m' < nq) (hidx : idx < 4) :
      wordN 32 f (8192*g + 128*m' + zOff idx) =
        kron4 (fun j => gain j * (phi (4*(first+m') + idx) *
          (transformE false (u g j)).getD (4*(first+m') + idx) 0) % q) := by
    rw [← hz (first + m') idx (by omega) hidx]
    apply wordN_congr'
    intro t ht
    have := hrec g hg m' hm' (zOff idx + t) (by have := hzOff idx hidx; omega)
    rw [← Nat.add_assoc] at this
    rw [show 128 * (first + m') + zOff idx + t = 128 * (first + m') + (zOff idx + t) by omega]
    exact this
  have hbytes (a : Nat) : f a < 256 := (cd a).toNat_lt
  have klt (n idx : Nat) : kron4 (fun j => gain j * (phi (4*n + idx) *
      (transformE false (u g j)).getD (4*n + idx) 0) % q) < 2^200 :=
    Nat.lt_of_lt_of_le (kron4_lt _ (fun j _ => Nat.mod_lt _ (by decide))) (by decide)
  -- the seven bytes after the word are zero
  have hnext : wordN 7 f (8192*g + 128*m + zOff i + 32) = 0 := by
    have top (m' idx : Nat) (hm' : m' < nq) (hidx : idx < 4) : wordN 7 f (8192*g + 128*m' + zOff idx) = 0 :=
      (split_200 f _ _ (fun _ _ => hbytes _) (hin m' idx hm' hidx) (klt _ _)).1
    rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl|rfl|rfl|rfl
    · -- 64 + 32 = 96: word 2 of the record
      have := top m 2 hm (by decide)
      simpa [zOff, Nat.add_assoc] using this
    · have := top m 3 hm (by decide)
      simpa [zOff, Nat.add_assoc] using this
    · -- 96 + 32: word 1 of the next record, or the tail
      by_cases hm1 : m + 1 < nq
      · have := top (m+1) 1 hm1 (by decide)
        have e : 8192*g + 128*(m+1) + zOff 1 = 8192*g + 128*m + zOff 2 + 32 := by simp [zOff]; omega
        rw [← e]; exact this
      · have hmn : m + 1 = nq := by omega
        apply wordN_zero
        intro j hj
        have e : 8192*g + 128*m + zOff 2 + 32 + j = 8192*g + 128*nq + j := by simp [zOff]; omega
        show (cd _).toNat = 0
        rw [e, htail g hg j hj]; rfl
    · have := top m 0 hm (by decide)
      simpa [zOff, Nat.add_assoc] using this
  have hw := late_word f (8192*g + 128*m + zOff i) _ (fun _ _ => hbytes _) (hin m i hm hi) (klt _ _) hnext
  have e : cdword cd (zAt m i g) = wordN 32 f (8192*g + 128*m + zOff i + 7) := by
    unfold cdword zAt
    rw [wordAt_eq, show 128*m + QTerm.zOff i + 8192*g + 7 = 8192*g + 128*m + zOff i + 7 by omega]
  rw [e, hw]
  apply congrArg (2^56 * ·)
  unfold kron4 zS nttCols
  rcases (show g = 0 ∨ g = 1 by omega) with rfl|rfl <;>
    simp only [Nat.mul_zero, Nat.mul_one, Nat.zero_add, Nat.reduceAdd, Nat.reduceMul, Nat.reduceDiv,
      Nat.reduceMod]

end MLDSA.KS.S87
