/- SPDX-License-Identifier: MIT
   L3c: generic tools to read the runtime of a deployed contract from the bytes of its artifact.

   An image is TOP bytes held big-endian in one number N (`getB TOP N p` is byte p); its immutables are
   32-byte words starting at the positions `ps`, which the constructor fills with one value s (the address of
   deployment, for DFQ65G2/G3). `rtO TOP N ps s` is the runtime that the constructor returns.

   * `segOK`: a region of the image away from the immutables, checked as one segment of N against the
     big-endian number of the expected bytes (`codeAt_seg`);
   * `pushOK`: a PUSH32 whose operand is an immutable (`codeAt_push`);
   * `chainG`: one pass of the EVM's JUMPDEST analysis over the image, refusing to visit an immutable byte
     (`chainG_sound` gives `isJD` of the runtime for every listed JUMPDEST, whatever s). -/
import MLDSA.KS.Deploy.Rt

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy

/-- p lies in the immutable word starting at q. -/
def inW (p q : Nat) : Bool := decide (q ≤ p) && decide (p < q + 32)

/-- p lies in an immutable. -/
def inP (ps : List Nat) (p : Nat) : Bool := ps.any (inW p)

/-- Byte p of the image (0 past its end). -/
def imgB (TOP N p : Nat) : Nat := if p < TOP then getB TOP N p else 0

/-- Byte p of the runtime with the immutables set to s. -/
def outV (TOP N : Nat) (ps : List Nat) (s p : Nat) : Nat :=
  match ps.find? (inW p) with
  | some q => s / 256 ^ (31 - (p - q)) % 256
  | none => getB TOP N p

/-- The runtime returned by the constructor. -/
def rtO (TOP N : Nat) (ps : List Nat) (s : Nat) : List Nat := (List.range TOP).map (outV TOP N ps s)

theorem rtO_length (TOP N : Nat) (ps : List Nat) (s : Nat) : (rtO TOP N ps s).length = TOP := by
  simp [rtO]

theorem rtO_getD (TOP N : Nat) (ps : List Nat) (s p : Nat) (hp : p < TOP) :
    (rtO TOP N ps s).getD p 0 = outV TOP N ps s p := by
  unfold rtO
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
  rfl

theorem find_none (ps : List Nat) (p : Nat) (h : inP ps p = false) : ps.find? (inW p) = none := by
  rw [List.find?_eq_none]
  intro q hq hw
  have : inP ps p = true := List.any_eq_true.mpr ⟨q, hq, hw⟩
  rw [h] at this; cases this

theorem rtO_off (TOP N : Nat) (ps : List Nat) (s p : Nat) (h : inP ps p = false) :
    (rtO TOP N ps s).getD p 0 = imgB TOP N p := by
  by_cases hp : p < TOP
  · rw [rtO_getD _ _ _ _ _ hp, imgB, if_pos hp]
    unfold outV
    rw [find_none ps p h]
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [rtO_length]; omega), imgB, if_neg hp]
    rfl

/-! Regions. -/

/-- The bytes L lie at a in the image, on no immutable. -/
def segOK (TOP N : Nat) (ps : List Nat) (a : Nat) (L : List Nat) : Bool :=
  decide (a + L.length ≤ TOP) && ps.all (fun q => decide (q + 32 ≤ a) || decide (a + L.length ≤ q)) &&
    L.all (fun b => decide (b < 256)) && (segN TOP N a L.length == ofBE L)

theorem codeAt_seg (TOP N : Nat) (ps : List Nat) (s : Nat) (code : Nat → Nat)
    (hc : ∀ p, code p = (rtO TOP N ps s).getD p 0) (a : Nat) (L : List Nat) (h : segOK TOP N ps a L = true) :
    CodeAt code a L := by
  simp only [segOK, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq, List.all_eq_true, Bool.or_eq_true] at h
  obtain ⟨⟨⟨hT, hps⟩, hb⟩, hs⟩ := h
  intro i hi
  have hnp : inP ps (a + i) = false := by
    unfold inP
    rw [Bool.eq_false_iff]
    intro hx
    obtain ⟨q, hq, hw⟩ := List.any_eq_true.mp hx
    simp only [inW, Bool.and_eq_true, decide_eq_true_eq] at hw
    rcases hps q hq with h1 | h1 <;> omega
  rw [hc, rtO_off _ _ _ _ _ hnp, imgB, if_pos (by omega), ← segN_byte TOP N a L.length i hi hT, hs,
    nthB_ofBE L (fun b hb' => hb b hb') i hi]

theorem code_seg (TOP N : Nat) (ps : List Nat) (s : Nat) (code : Nat → Nat)
    (hc : ∀ p, code p = (rtO TOP N ps s).getD p 0) (a b : Nat) (h : segOK TOP N ps a [b] = true) : code a = b := by
  have := codeAt_seg TOP N ps s code hc a [b] h 0 (by simp)
  simpa using this

/-- The image of the region [a, a + n) is the big-endian number V, on no immutable. -/
def natOK (TOP N : Nat) (ps : List Nat) (a n V : Nat) : Bool :=
  decide (a + n ≤ TOP) && ps.all (fun q => decide (q + 32 ≤ a) || decide (a + n ≤ q)) && (segN TOP N a n == V)

theorem code_nat (TOP N : Nat) (ps : List Nat) (s : Nat) (code : Nat → Nat)
    (hc : ∀ p, code p = (rtO TOP N ps s).getD p 0) (a n V : Nat) (h : natOK TOP N ps a n V = true)
    (i : Nat) (hi : i < n) : code (a + i) = nthB n V i := by
  simp only [natOK, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq, List.all_eq_true, Bool.or_eq_true] at h
  obtain ⟨⟨hT, hps⟩, hs⟩ := h
  have hnp : inP ps (a + i) = false := by
    unfold inP
    rw [Bool.eq_false_iff]
    intro hx
    obtain ⟨q, hq, hw⟩ := List.any_eq_true.mp hx
    simp only [inW, Bool.and_eq_true, decide_eq_true_eq] at hw
    rcases hps q hq with h1 | h1 <;> omega
  rw [hc, rtO_off _ _ _ _ _ hnp, imgB, if_pos (by omega), ← segN_byte TOP N a n i hi hT, hs]

/-! The immutables. -/

/-- At q - 1 the image holds PUSH32 and q starts an immutable (the first that contains q), and the byte before
    is not in an immutable. -/
def pushOK (TOP N : Nat) (ps : List Nat) (q : Nat) : Bool :=
  decide (1 ≤ q) && decide (q + 32 ≤ TOP) && (ps.find? (inW q) == some q) && !inP ps (q - 1) &&
    imgB TOP N (q - 1) == 0x7f &&
    (List.range 32).all (fun k => ps.find? (inW (q + k)) == some q)

theorem be_getD' (w v i : Nat) (hi : i < w) : ((be w v).map UInt8.toNat).getD i 0 = v / 256 ^ (w - 1 - i) % 256 :=
  be_getD w v i hi

theorem codeAt_push (TOP N : Nat) (ps : List Nat) (s : Nat) (code : Nat → Nat)
    (hc : ∀ p, code p = (rtO TOP N ps s).getD p 0) (q : Nat) (h : pushOK TOP N ps q = true) :
    CodeAt code (q - 1) ((assemble [Op.push 32 s]).map UInt8.toNat) := by
  simp only [pushOK, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq, Bool.not_eq_true',
    List.all_eq_true, List.mem_range] at h
  obtain ⟨⟨⟨⟨⟨h1, hT⟩, -⟩, hnp⟩, h7⟩, hk⟩ := h
  have hasm : (assemble [Op.push 32 s]).map UInt8.toNat = 0x7f :: (be 32 s).map UInt8.toNat := by
    simp only [assemble, List.flatMap_cons, List.flatMap_nil, List.append_nil, enc, List.map_cons, u8]
  rw [hasm]
  intro i hi
  cases i with
  | zero => rw [List.getD_cons_zero, Nat.add_zero, hc, rtO_off _ _ _ _ _ hnp, h7]
  | succ k =>
    have hk32 : k < 32 := by simp only [List.length_cons, List.length_map, Evm.be_length] at hi; omega
    rw [List.getD_cons_succ, be_getD' 32 _ k hk32, hc, show q - 1 + (k + 1) = q + k by omega,
      rtO_getD _ _ _ _ _ (by omega)]
    unfold outV
    rw [hk k hk32]
    simp only
    congr 3
    omega

/-! Jump destinations. -/

/-- The walk over the image, refusing to visit an immutable byte. -/
def rwalkG (TOP N : Nat) (ps : List Nat) : Nat → Nat → Nat → Bool
  | 0, _, _ => false
  | f + 1, pc, t => if pc = t then true else if t < pc then false
    else !inP ps pc && rwalkG TOP N ps f (pc + opLen (imgB TOP N pc)) t

theorem walk_of_rwalkG (TOP N : Nat) (ps : List Nat) (code : Nat → Nat)
    (hc : ∀ p, inP ps p = false → code p = imgB TOP N p) :
    ∀ f pc t, rwalkG TOP N ps f pc t = true → walk code f pc t = true
  | 0, _, _, h => by simp [rwalkG] at h
  | f + 1, pc, t, h => by
    unfold rwalkG at h
    unfold walk
    split
    · rfl
    · next hne =>
      rw [if_neg hne] at h
      split
      · next hlt => rw [if_pos hlt] at h; exact h
      · next hlt =>
        rw [if_neg hlt] at h
        simp only [Bool.and_eq_true, Bool.not_eq_true'] at h
        rw [hc pc h.1]
        exact walk_of_rwalkG TOP N ps code hc f _ t h.2

/-- Walking the image from pc reaches each of ds in order, each a JUMPDEST off the immutables. -/
def chainG (TOP N : Nat) (ps : List Nat) : Nat → List Nat → Bool
  | _, [] => true
  | pc, d :: ds => rwalkG TOP N ps (d - pc + 1) pc d && !inP ps d && imgB TOP N d == 0x5b && chainG TOP N ps d ds

theorem chainG_sound (TOP N : Nat) (ps : List Nat) (code : Nat → Nat)
    (hc : ∀ p, inP ps p = false → code p = imgB TOP N p) :
    ∀ ds pc, walk code (pc + 1) 0 pc = true → chainG TOP N ps pc ds = true → ∀ d ∈ ds, isJD code d = true
  | [], _, _, _, _, hd => by simp at hd
  | d :: ds, pc, h0, h, x, hx => by
    simp only [chainG, Bool.and_eq_true, Bool.not_eq_true', beq_iff_eq] at h
    obtain ⟨⟨⟨h1, hp⟩, hb⟩, h3⟩ := h
    have w1 := walk_of_rwalkG TOP N ps code hc _ _ _ h1
    have w := walk_fuel code _ _ _ (walk_trans code _ _ 0 pc d h0 w1)
    rw [Nat.sub_zero] at w
    rcases List.mem_cons.1 hx with rfl | hx
    · unfold isJD; rw [w, hc _ hp, hb]; rfl
    · exact chainG_sound TOP N ps code hc ds d w h3 x hx

theorem chainG_app (TOP N : Nat) (ps : List Nat) (pc d : Nat) (A B : List Nat)
    (h1 : chainG TOP N ps pc (A ++ [d]) = true) (h2 : chainG TOP N ps d B = true) :
    chainG TOP N ps pc (A ++ d :: B) = true := by
  induction A generalizing pc with
  | nil =>
    simp only [List.nil_append, chainG, Bool.and_eq_true] at h1 ⊢
    exact ⟨h1.1, h2⟩
  | cons a A ih =>
    simp only [List.cons_append, chainG, Bool.and_eq_true] at h1 ⊢
    exact ⟨h1.1, ih a h1.2⟩

theorem chainG_cat (TOP N : Nat) (ps : List Nat) (l : Nat) (B : List Nat) (hB : chainG TOP N ps l B = true) :
    ∀ (A : List Nat) (pc : Nat), chainG TOP N ps pc (A ++ [l]) = true → chainG TOP N ps pc (A ++ l :: B) = true :=
  fun A pc hA => chainG_app TOP N ps pc l A B hA hB

theorem chainG_join (TOP N : Nat) (ps : List Nat) (l : Nat) (B : List Nat) (hB : chainG TOP N ps l B = true) :
    ∀ (A : List Nat) (pc : Nat), chainG TOP N ps pc A = true → A.getLast? = some l →
      chainG TOP N ps pc (A ++ B) = true
  | [], _, _, h => by simp at h
  | [a], pc, hA, h => by
    simp only [List.getLast?_singleton, Option.some.injEq] at h
    subst h
    exact chainG_app TOP N ps pc a [] B hA hB
  | a :: b :: A, pc, hA, h => by
    have hA' : (rwalkG TOP N ps (a - pc + 1) pc a && !inP ps a && imgB TOP N a == 0x5b) = true ∧
        chainG TOP N ps a (b :: A) = true := Bool.and_eq_true _ _ ▸ hA
    have ih := chainG_join TOP N ps l B hB (b :: A) a hA'.2 (by rw [List.getLast?_cons_cons] at h; exact h)
    show (rwalkG TOP N ps (a - pc + 1) pc a && !inP ps a && imgB TOP N a == 0x5b && chainG TOP N ps a (b :: A ++ B)) = true
    rw [Bool.and_eq_true]
    exact ⟨hA'.1, ih⟩

theorem jd_of_chain (TOP N : Nat) (ps : List Nat) (s : Nat) (F : Env3)
    (hc : ∀ p, F.toEnv.code p = (rtO TOP N ps s).getD p 0) (hj : JdOK F) (ds : List Nat)
    (hch : chainG TOP N ps 0 ds = true) (d : Nat) (hd : d ∈ ds) : F.toEnv.jd d = true :=
  hj d (chainG_sound TOP N ps _ (fun p hp => by rw [hc, rtO_off _ _ _ _ _ hp]) ds 0 rfl hch d hd)

theorem jd_of_chain_all (TOP N : Nat) (ps : List Nat) (s : Nat) (F : Env3)
    (hc : ∀ p, F.toEnv.code p = (rtO TOP N ps s).getD p 0) (hj : JdOK F) (ds : List Nat)
    (hch : chainG TOP N ps 0 ds = true) (L : List Nat) (hL : L.all (ds.contains ·) = true) :
    ∀ d ∈ L, F.toEnv.jd d = true := by
  intro d hd
  have := List.all_eq_true.mp hL d hd
  exact jd_of_chain TOP N ps s F hc hj ds hch d (by simpa using this)

end L3c
