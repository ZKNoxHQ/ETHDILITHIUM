/- SPDX-License-Identifier: MIT
   W4: the head of a group (12968) and the loop that fills the records (12992): up to four derived polynomials, in
   order, with their counts of blocks, their addresses and lane 4 of their states. -/
import W4.Steps
import W4.Spread

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (weave weave_lt)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The number of derived polynomials before f (bit f of the mask is `mb f`: the polynomial is explicit). -/
def rk (mb : Nat → Bool) : Nat → Nat
  | 0 => 0
  | f + 1 => rk mb f + if mb f then 0 else 1

theorem rk_le (mb : Nat → Bool) (f : Nat) : rk mb f ≤ f := by
  induction f with
  | zero => exact Nat.le_refl _
  | succ f ih => unfold rk; split <;> omega

/-- The parameters of the loops over A: the work area B, the level, the counts at cs, the mask and the template. -/
structure Par where
  B : Nat
  l : Nat
  k : Nat
  w : Nat
  cs : Nat
  mb : Nat → Bool
  T : Nat → Nat

namespace Par
/-- The number of polynomials of A. -/
def nA (P : Par) : Nat := P.k * P.l
/-- The first byte of the expanded key. -/
def pk (P : Par) : Nat := P.B + 4480
/-- The first coefficient of polynomial f. -/
def dst (P : Par) (f : Nat) : Nat := P.B + 4512 + 1056 * f
/-- The count of blocks of the derived polynomial f. -/
def cnt (P : Par) (cd : Nat → UInt8) (f : Nat) : Nat := (cd (P.cs + rk P.mb f)).toNat
/-- The state of polynomial f before its first permutation. -/
def st (P : Par) (f : Nat) : Nat → Nat := lane4St P.T (lane4 f P.l)
/-- The fields that the blocks of polynomial f give. -/
def acc (P : Par) (cd : Nat → UInt8) (f : Nat) : List Nat := accOf (P.st f) (P.cnt cd f)
end Par

/-- The mask as the code reads it, from the byte after the first one of the key. -/
def maskW (cd : Nat → UInt8) (n7 w : Nat) : Nat :=
  wshr (wsub 256 (wand n7 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8)) (wshl 8 (cdword cd w))

/-- What the loops need of the parameters. -/
structure ParOK (P : Par) (cd : Nat → UInt8) : Prop where
  l0 : 0 < P.l
  l8 : P.l < 256
  k8 : P.k < 256
  nA : P.nA ≤ 56
  B0 : 352 ≤ P.B
  B1 : P.B < 2^64
  cs : P.cs < 2^64
  T : ∀ i, P.T i < 2^64
  T4 : ∀ i, 4 ≤ i → P.T i = if i = 20 then 2^63 else 0
  mask : ∀ f, f < P.nA → wand (wshr f (maskW cd (P.nA + 7) P.w)) 1 = if P.mb f then 1 else 0
  cnt : ∀ f, f < P.nA → P.mb f = false → P.cnt cd f ≠ 0

/-- What the derived polynomials before f have left, and the frame above A. -/
structure GInv (P : Par) (cd : Nat → UInt8) (m0 : Nat → Nat) (f : Nat) (mem : Nat → Nat) : Prop where
  bytes : ∀ x, mem x < 256
  spk : wordAt mem 224 = P.pk
  sf : wordAt mem 288 = f
  sB : wordAt mem 320 = P.B
  tpl : StAt mem (P.B + 3520) P.T
  rho : ∀ i, i < 4 → wordAt mem (P.B + 2592 + 32 * i) = weave (fun _ => P.T i)
  words : ∀ i, i < f → P.mb i = false → Words mem (P.dst i) (P.acc cd i)
  fill : ∀ i, i < f → P.mb i = false → mem (P.B + 2528 + i) = (P.acc cd i).length / 8
  frame : ∀ x, ((192 ≤ x ∧ x < 224) ∨ P.pk + 1056 * P.nA ≤ x) → mem x = m0 x

/-- The records of the polynomials fs 0 .. fs (g - 1), taken between f0 and f. -/
structure CInv (P : Par) (cd : Nat → UInt8) (f0 f g mx : Nat) (fs : Nat → Nat) (mem : Nat → Nat) : Prop where
  bytes : ∀ x, mem x < 256
  sg : wordAt mem 128 = g
  spk : wordAt mem 224 = P.pk
  smx : wordAt mem 256 = mx
  sf : wordAt mem 288 = f
  sB : wordAt mem 320 = P.B
  hg : g ≤ 4
  hf : f0 ≤ f ∧ f ≤ P.nA
  hmx : mx < 256
  recs : ∀ i, i < g → RecAt mem (recA P.B i) (P.dst (fs i)) []
  rf : ∀ i, i < g → wordAt mem (recA P.B i + 128) = fs i
  rb : ∀ i, i < g → wordAt mem (recA P.B i + 160) = P.cnt cd (fs i)
  rd : ∀ i, i < g → wordAt mem (recA P.B i + 192) = P.dst (fs i)
  cmx : ∀ i, i < g → P.cnt cd (fs i) ≤ mx
  mono : ∀ i j, i < j → j < g → fs i < fs j
  rng : ∀ i, i < g → f0 ≤ fs i ∧ fs i < f ∧ P.mb (fs i) = false
  cov : ∀ i, f0 ≤ i → i < f → P.mb i = false → ∃ j, j < g ∧ fs j = i

/-- The stack of the group loop at 12968, polynomial f being the next one. -/
def stGr (P : Par) (helper n f : Nat) (S : List Nat) : List Nat :=
  helper :: (P.nA + 7) :: P.l :: P.k :: P.w :: n :: (P.cs + rk P.mb f) :: S

/-- Lane 4 of the four states of a group. -/
def w4At (P : Par) (g : Nat) (fs : Nat → Nat) : Nat := weave (fun k => if k < g then lane4 (fs k) P.l else 0)

/-- The memory with one more record. -/
def recMem (mem : Nat → Nat) (r d f b : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (mstore (mstore mem r d) (r + 32) (d + 1024)) (r + 64) 0) (r + 96) 0) (r + 128) f)
    (r + 160) b) (r + 192) d

theorem recMem_out (mem : Nat → Nat) (r d f b x : Nat) (h : x < r ∨ r + 224 ≤ x) : recMem mem r d f b x = mem x := by
  unfold recMem
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega)]

theorem recMem_lt (mem : Nat → Nat) (r d f b : Nat) (hb : ∀ x, mem x < 256) : ∀ x, recMem mem r d f b x < 256 := by
  unfold recMem
  exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _
    (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hb))))))

theorem recMem_rec (mem : Nat → Nat) (r d f b : Nat) (hd : d + 1024 < 2^256) (hf : f < 2^256) (hb : b < 2^256) :
    RecAt (recMem mem r d f b) r d [] ∧ wordAt (recMem mem r d f b) (r + 128) = f ∧
      wordAt (recMem mem r d f b) (r + 160) = b ∧ wordAt (recMem mem r d f b) (r + 192) = d := by
  unfold recMem
  refine ⟨⟨?_, ?_, fun _ => ?_, fun _ => ?_⟩, ?_, ?_, ?_⟩
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega),
      wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega),
      Rec.wordAt_mstore _ _ _ (by omega)]
    rfl
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega),
      wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), Rec.wordAt_mstore _ _ _ hd]
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega),
      wordAt_mstore_ne _ _ _ _ (by omega), Rec.wordAt_mstore _ _ _ (by decide)]
    rfl
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega),
      Rec.wordAt_mstore _ _ _ (by decide)]
    rfl
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), Rec.wordAt_mstore _ _ _ hf]
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), Rec.wordAt_mstore _ _ _ hb]
  · rw [Rec.wordAt_mstore _ _ _ (by omega)]

/-- The memory after a polynomial is taken: its record, the largest count, and the two counters. -/
def takeMem (mem : Nat → Nat) (r d f b g : Nat) (mx : Option Nat) : Nat → Nat :=
  mstore (mstore (match mx with | none => recMem mem r d f b | some v => mstore (recMem mem r d f b) 256 v) 128 (g + 1))
    288 (f + 1)

theorem takeMem_out (mem : Nat → Nat) (r d f b g : Nat) (mx : Option Nat) (x : Nat) (h : x < r ∨ r + 224 ≤ x)
    (h1 : x < 128 ∨ (160 ≤ x ∧ x < 256) ∨ 320 ≤ x) : takeMem mem r d f b g mx x = mem x := by
  unfold takeMem
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  cases mx with
  | none => exact recMem_out _ _ _ _ _ _ h
  | some v => show mstore _ _ _ _ = _; rw [Rec.mstore_out _ _ _ _ (by omega)]; exact recMem_out _ _ _ _ _ _ h

/-- One more record keeps the invariant. -/
theorem cinv_take (P : Par) (cd : Nat → UInt8) (H : ParOK P cd) (f0 f g mx mx' : Nat) (fs : Nat → Nat) (mem : Nat → Nat)
    (I : CInv P cd f0 f g mx fs mem) (hg : g < 4) (hf : f < P.nA) (hm : P.mb f = false) (o : Option Nat)
    (ho : o = none ∧ mx' = mx ∨ o = some mx') (h1 : mx ≤ mx') (h2 : P.cnt cd f ≤ mx') (h3 : mx' < 256) :
    CInv P cd f0 (f + 1) (g + 1) mx' (fun i => if i = g then f else fs i)
      (takeMem mem (recA P.B g) (P.dst f) f (P.cnt cd f) g o) := by
  have hB0 := H.B0
  have hB1 := H.B1
  have hn := H.nA
  have hcl : P.cnt cd f < 256 := UInt8.toNat_lt _
  have hdl : P.dst f + 1024 < 2^256 := by unfold Par.dst; omega
  obtain ⟨R1, R2, R3, R4⟩ := recMem_rec mem (recA P.B g) (P.dst f) f (P.cnt cd f) hdl (by omega) (by omega)
  have hrb := recMem_lt mem (recA P.B g) (P.dst f) f (P.cnt cd f) I.bytes
  -- the memory above the slots is that of recMem
  have hi : ∀ x, 320 ≤ x → takeMem mem (recA P.B g) (P.dst f) f (P.cnt cd f) g o x =
      recMem mem (recA P.B g) (P.dst f) f (P.cnt cd f) x := fun x hx => by
    unfold takeMem
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    cases o with
    | none => rfl
    | some v => exact Rec.mstore_out _ _ _ _ (by omega)
  have hw : ∀ a, 320 ≤ a → wordAt (takeMem mem (recA P.B g) (P.dst f) f (P.cnt cd f) g o) a =
      wordAt (recMem mem (recA P.B g) (P.dst f) f (P.cnt cd f)) a := fun a ha =>
    Rec.wordAt_congr _ _ _ (fun j hj => hi _ (by omega))
  have hwo : ∀ a, 320 ≤ a → (a + 32 ≤ recA P.B g ∨ recA P.B g + 224 ≤ a) →
      wordAt (takeMem mem (recA P.B g) (P.dst f) f (P.cnt cd f) g o) a = wordAt mem a := fun a ha ho => by
    rw [hw a ha]; exact Rec.wordAt_congr _ _ _ (fun j hj => recMem_out _ _ _ _ _ _ (by omega))
  have old : ∀ i, i < g → (if i = g then f else fs i) = fs i := fun i hi => if_neg (by omega)
  have rr : ∀ i, i < g → recA P.B i + 256 ≤ recA P.B g := fun i hi => by unfold recA; omega
  have r0 : ∀ i, 320 ≤ recA P.B i := fun i => by unfold recA; omega
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, by omega, ⟨by have := I.hf; omega, by omega⟩, h3, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · unfold takeMem
    refine Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ ?_)
    cases o with
    | none => exact hrb
    | some v => exact Rec.mstore_lt _ _ _ hrb
  · unfold takeMem
    rw [wordAt_mstore_ne _ _ _ _ (by omega), Rec.wordAt_mstore _ _ _ (by omega)]
  · rw [Rec.wordAt_congr _ mem _ (fun j hj => takeMem_out _ _ _ _ _ _ _ _ (by unfold recA; omega) (by omega))]; exact I.spk
  · unfold takeMem
    rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega)]
    rcases ho with ⟨rfl, rfl⟩ | rfl
    · show wordAt (recMem _ _ _ _ _) 256 = _
      rw [Rec.wordAt_congr _ mem _ (fun j hj => recMem_out _ _ _ _ _ _ (by unfold recA; omega))]; exact I.smx
    · exact Rec.wordAt_mstore _ _ _ (by omega)
  · unfold takeMem; exact Rec.wordAt_mstore _ _ _ (by omega)
  · rw [hwo _ (by omega) (by unfold recA; omega)]; exact I.sB
  · intro i hi'
    by_cases h : i = g
    · subst h; rw [if_pos rfl]; exact recAt_frame _ _ _ _ _ R1 (fun x hx _ => hi x (by have := r0 i; omega))
    · rw [if_neg h]
      exact recAt_frame mem _ _ _ _ (I.recs i (by omega)) (fun x hx hx' => takeMem_out _ _ _ _ _ _ _ _
        (by have := rr i (by omega); omega) (by have := r0 i; omega))
  · intro i hi'
    by_cases h : i = g
    · subst h; rw [if_pos rfl, hw _ (by have := r0 i; omega)]; exact R2
    · rw [if_neg h, hwo _ (by have := r0 i; omega) (by have := rr i (by omega); omega)]; exact I.rf i (by omega)
  · intro i hi'
    by_cases h : i = g
    · subst h; rw [if_pos rfl, hw _ (by have := r0 i; omega)]; exact R3
    · rw [if_neg h, hwo _ (by have := r0 i; omega) (by have := rr i (by omega); omega)]; exact I.rb i (by omega)
  · intro i hi'
    by_cases h : i = g
    · subst h; rw [if_pos rfl, hw _ (by have := r0 i; omega)]; exact R4
    · rw [if_neg h, hwo _ (by have := r0 i; omega) (by have := rr i (by omega); omega)]; exact I.rd i (by omega)
  · intro i hi'
    by_cases h : i = g
    · subst h; rw [if_pos rfl]; exact h2
    · rw [if_neg h]; exact Nat.le_trans (I.cmx i (by omega)) h1
  · intro i j hij hj
    rw [old i (by omega)]
    by_cases h : j = g
    · rw [if_pos h]; exact (I.rng i (by omega)).2.1
    · rw [if_neg h]; exact I.mono i j hij (by omega)
  · intro i hi'
    by_cases h : i = g
    · subst h; rw [if_pos rfl]; exact ⟨by have := I.hf; omega, by omega, hm⟩
    · rw [if_neg h]
      have := I.rng i (by omega)
      exact ⟨this.1, by omega, this.2.2⟩
  · intro i h0 h1 hmb
    by_cases h : i = f
    · exact ⟨g, by omega, by rw [if_pos rfl, h]⟩
    · obtain ⟨j, hj, e⟩ := I.cov i h0 (by omega) hmb
      exact ⟨j, by omega, by rw [old j hj]; exact e⟩

end W4
