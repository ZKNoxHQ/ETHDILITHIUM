/- SPDX-License-Identifier: MIT
   L19c: soundness of the symbolic machine (Sym.lean) against the creation frame `xstep` (Model.lean).

   `VOK P V`: the valuation V gives the frame the init code of P with argument `V.helper` (< 2^160), its jump
   destinations, the hashes of `P.kt`, EXTCODEHASH `P.hx` of the argument, and answers the k-th CREATE of the init
   code `P.cr[k]` (value 0) with the account `V.vars k` (< 2^160, distinct, not the argument) holding the code
   that follows the 10-byte stub; the assumptions `P.asm` hold. `madeAt V P k`: the accounts made by the first k
   creations, newest first.

   `ssim_run`: a run of the machine is a run of `xstep`; `returnsX_of_srun`: a symbolic run from the start that
   returns `out` after k creations is a run of the frame that returns `out` (evaluated) and made `madeAt V P k`. -/
import L19c.Sym
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E Val ev sun ev_sun sbytes32 combine isAtom isLit litv covers getB segN putN nthB be32 ofBE
  binop unop isBin isUn swapOp swapOp_map codeOf St Res Ctx FI gbody ctl stackOp hashOf segN_byte putN_byte
  bytes_ofBE be32_eq ofBE_lt nthB_ofBE ev_sbytes32 ofBE_cons isJD codeBytes)

/-- The accounts made by the first k creations, newest first. -/
def madeAt (V : Val) (P : GP) : Nat → List (Nat × List Nat)
  | 0 => []
  | k + 1 => (V.vars k, bytesOf (crCode (P.cr.getD k (0, 0))).1 (crCode (P.cr.getD k (0, 0))).2) :: madeAt V P k

/-- **The valuation of a run.** -/
structure VOK (P : GP) (V : Val) : Prop where
  code : V.C.code = gcode P.L P.K V.helper
  size : V.C.size = P.L + 32
  helper : V.helper < 2 ^ 160
  self : V.C.self < 2 ^ 256
  value : V.C.value < 2 ^ 256
  vars : ∀ i, V.vars i < 2 ^ 160
  kecLt : ∀ l, V.C.kec l < 2 ^ 256
  chLt : ∀ a, V.C.codehash a < 2 ^ 256
  jd : ∀ d ∈ P.jds, isJD (gcode P.L P.K V.helper) d = true
  kec : ∀ q ∈ P.kt, V.C.kec (bytesOf q.1 q.2.1) = q.2.2
  hx : V.C.codehash V.helper = P.hx
  hne : ∀ i, i < P.cr.length → V.vars i ≠ V.helper
  inj : ∀ i j, i < P.cr.length → j < P.cr.length → V.vars i = V.vars j → i = j
  create : ∀ i q, P.cr[i]? = some q →
    V.C.create 0 (bytesOf q.1 q.2) = some (V.vars i, bytesOf (crCode q).1 (crCode q).2)
  asm : ∀ p ∈ P.asm, decide (ev V p.1 ≠ 0) = p.2

section
variable {P : GP} {V : Val}

theorem atom_lt (hV : VOK P V) (e : E) (h : isAtom e = true) : ev V e < 2 ^ 256 := by
  cases e with
  | arg => have := hV.helper; show V.helper < _; omega
  | self => exact hV.self
  | value => exact hV.value
  | var i => have := hV.vars i; show V.vars i < _; omega
  | xh e =>
    show hashOf _ _ _ < _
    unfold hashOf
    split
    · exact hV.kecLt _
    · exact hV.chLt _
  | kl bs => exact hV.kecLt bs
  | _ => simp [isAtom] at h

theorem addr_lt (hV : VOK P V) (e : E) (h : isAddr e = true) : ev V e < 2 ^ 160 := by
  cases e with
  | arg => exact hV.helper
  | var i => exact hV.vars i
  | _ => simp [isAddr] at h

theorem land_mask (x : Nat) (h : x < 2 ^ 160) : x &&& mask160 = x := by
  unfold mask160
  rw [Nat.and_two_pow_sub_one_eq_mod, Nat.mod_eq_of_lt h]

theorem wsub_self (x : Nat) : wsub x x = 0 := by
  unfold wsub W
  have h1 := Nat.mod_lt x (Nat.two_pow_pos 256)
  have h2 := Nat.div_add_mod x (2 ^ 256)
  have : x + (2 ^ 256 - x % 2 ^ 256) = (x / 2 ^ 256 + 1) * 2 ^ 256 := by
    rw [Nat.add_mul, Nat.one_mul]; omega
  rw [this, Nat.mul_mod_left]

theorem xbin_ok (hV : VOK P V) (o : Nat) (a b : E) : ev V (xbin o a b) = binop o (ev V a) (ev V b) := by
  unfold xbin
  split
  · rfl
  · split
    · next h =>
      obtain ⟨ho, hb, ha⟩ := h
      subst ho hb
      show ev V a = binop 0x16 (ev V a) mask160
      simp only [binop]
      show ev V a = wand (ev V a) mask160
      unfold wand
      rw [land_mask _ (addr_lt hV a ha)]
    · split
      · next h =>
        obtain ⟨ho, ha, hb⟩ := h
        subst ho ha
        show ev V b = binop 0x16 mask160 (ev V b)
        simp only [binop]
        show ev V b = wand mask160 (ev V b)
        unfold wand
        rw [Nat.and_comm, land_mask _ (addr_lt hV b hb)]
      · split
        · next h =>
          obtain ⟨ho, hab⟩ := h
          subst hab
          rcases ho with ho | ho
          · subst ho; show 0 = wsub (ev V a) (ev V a); rw [wsub_self]
          · subst ho; show 0 = wxor (ev V a) (ev V a); unfold wxor; rw [Nat.xor_self]
        · split
          · next h =>
            obtain ⟨ho, hab⟩ := h
            subst ho hab
            show 1 = binop 0x14 (ev V a) (ev V a)
            simp [binop]
          · rfl

theorem xstackOp_ok (hV : VOK P V) (o : Nat) (st st' : List E) (h : xstackOp o st = some st') :
    stackOp o (st.map (ev V)) = some (st'.map (ev V)) := by
  unfold xstackOp at h
  unfold stackOp
  by_cases h1 : 0x80 ≤ o ∧ o ≤ 0x8f
  · rw [if_pos h1] at h ⊢
    rw [List.getElem?_map]
    cases hv : st[o - 0x80]? with
    | none => rw [hv] at h; cases h
    | some v => rw [hv] at h; cases h; rfl
  rw [if_neg h1] at h ⊢
  by_cases h2 : 0x90 ≤ o ∧ o ≤ 0x9f
  · rw [if_pos h2] at h ⊢
    rw [swapOp_map, h]; rfl
  rw [if_neg h2] at h ⊢
  by_cases h3 : o = 0x50
  · rw [if_pos h3] at h ⊢
    cases st with
    | nil => cases h
    | cons a t => cases h; rfl
  rw [if_neg h3] at h ⊢
  by_cases h4 : o = 0x5b
  · rw [if_pos h4] at h ⊢; cases h; rfl
  rw [if_neg h4] at h ⊢
  by_cases h5 : isUn o = true
  · rw [if_pos h5] at h ⊢
    cases st with
    | nil => cases h
    | cons a t => cases h; simp [ev_sun]
  rw [if_neg h5] at h ⊢
  by_cases h6 : isBin o = true
  · rw [if_pos h6] at h ⊢
    match st, h with
    | a :: b :: t, h => cases h; simp [xbin_ok hV]
  rw [if_neg h6] at h
  cases h

theorem xstackOp_none (o : Nat) (st : List E) (h : xstackOp o st = none) :
    stackOp o (st.map (ev V)) = none := by
  unfold xstackOp at h
  unfold stackOp
  by_cases h1 : 0x80 ≤ o ∧ o ≤ 0x8f
  · rw [if_pos h1] at h ⊢
    rw [List.getElem?_map]
    cases hv : st[o - 0x80]? with
    | none => rfl
    | some v => rw [hv] at h; cases h
  rw [if_neg h1] at h ⊢
  by_cases h2 : 0x90 ≤ o ∧ o ≤ 0x9f
  · rw [if_pos h2] at h ⊢
    rw [swapOp_map, h]; rfl
  rw [if_neg h2] at h ⊢
  by_cases h3 : o = 0x50
  · rw [if_pos h3] at h ⊢
    cases st with
    | nil => rfl
    | cons a t => cases h
  rw [if_neg h3] at h ⊢
  by_cases h4 : o = 0x5b
  · rw [if_pos h4] at h; cases h
  rw [if_neg h4] at h ⊢
  by_cases h5 : isUn o = true
  · rw [if_pos h5] at h ⊢
    cases st with
    | nil => rfl
    | cons a t => cases h
  rw [if_neg h5] at h ⊢
  by_cases h6 : isBin o = true
  · rw [if_pos h6] at h ⊢
    match st, h with
    | [], _ => rfl
    | [_], _ => rfl
    | a :: b :: t, h => cases h
  rw [if_neg h6]

/-! Memory. -/

theorem find_clear (ov : List (Nat × List E)) (a n x : Nat) (h : clear ov a n = true) (hx : a ≤ x ∧ x < a + n) :
    ov.find? (covers x) = none := by
  rw [List.find?_eq_none]
  intro s hs
  have := List.all_eq_true.mp h s hs
  simp only [Bool.or_eq_true, decide_eq_true_eq] at this
  simp only [Deploy.covers, Bool.and_eq_true, decide_eq_true_eq, not_and]
  omega

theorem sread1_fast (T N : Nat) (ov : List (Nat × List E)) (a n x : Nat) (h : clear ov a n = true)
    (hx : a ≤ x ∧ x < a + n) (ht : a + n ≤ T) : sread1 T N ov x = .lit (getB T N x) := by
  unfold sread1
  rw [find_clear ov a n x h hx, if_pos (by omega)]

theorem sreadL_fast (T N : Nat) (ov : List (Nat × List E)) (a n : Nat) (h : clear ov a n = true) (ht : a + n ≤ T) :
    sreadL T N ov a n = (List.range n).map fun i => .lit (nthB n (segN T N a n) i) := by
  unfold sreadL
  rw [if_pos (by simp [h, ht])]

theorem sreadL_ok (T : Nat) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 T N ov x)) (a n : Nat) :
    readMem m a n = (sreadL T N ov a n).map (ev V) := by
  unfold sreadL readMem
  split
  · next h =>
    simp only [Bool.and_eq_true, decide_eq_true_eq] at h
    rw [List.map_map]
    apply List.map_congr_left
    intro i hi
    have hi := List.mem_range.mp hi
    rw [hm, sread1_fast T N ov a n (a + i) h.1 (by omega) h.2]
    simp only [Function.comp, ev]
    rw [segN_byte T N a n i hi h.2]
  · rw [List.map_map]
    apply List.map_congr_left
    intro i _
    exact hm _

theorem bytesOf_lits (n v : Nat) :
    ((List.range n).map fun i => E.lit (nthB n v i)).map (ev V) = bytesOf n v := by
  unfold bytesOf
  rw [List.map_map]
  rfl

theorem sload_ok (hV : VOK P V) (T : Nat) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 T N ov x)) (a : Nat) (v : E) (h : sload T N ov a = some v) :
    ofBE (readMem m a 32) = ev V v := by
  rw [sreadL_ok T m N ov hm]
  unfold sload at h
  split at h
  · next hc =>
    cases h
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
    unfold sreadL
    rw [if_pos (by simp [hc.1, hc.2])]
    rw [List.map_map]
    have : (ev V ∘ fun i => E.lit (nthB 32 (segN T N a 32) i)) = nthB 32 (segN T N a 32) := rfl
    rw [this, bytes_ofBE]
    unfold segN
    exact Nat.mod_mod_of_dvd _ (Nat.dvd_refl _)
  · unfold combine at h
    split at h
    · next hl =>
      cases h
      show _ = ofBE _
      congr 1
      apply List.map_congr_left
      intro b hb
      have := List.all_eq_true.mp hl b hb
      cases b <;> simp_all [isLit, litv, ev]
    · split at h
      · next e _ =>
        split at h
        · next hc =>
          cases h
          simp only [Bool.and_eq_true, beq_iff_eq] at hc
          rw [hc.2, ev_sbytes32, be32_eq, bytes_ofBE, Nat.mod_mod_of_dvd _ (Nat.dvd_refl _)]
          exact Nat.mod_eq_of_lt (atom_lt hV v hc.1)
        · cases h
      · cases h

theorem swrite_ok (T : Nat) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 T N ov x)) (a : Nat) (bs : List E) :
    ∀ x, writeMem m a (bs.map (ev V)) x = ev V (sread1 T (swrite T N ov a bs).1 (swrite T N ov a bs).2 x) := by
  intro x
  unfold swrite
  split
  · next h =>
    simp only [Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true] at h
    obtain ⟨⟨hl, hc⟩, ht⟩ := h
    have hlits : ∀ b ∈ bs.map litv, b < 256 := by
      intro b hb
      obtain ⟨e, he, rfl⟩ := List.mem_map.mp hb
      exact (hl e he).2
    have hev : bs.map (ev V) = bs.map litv := by
      apply List.map_congr_left
      intro e he
      have := (hl e he).1
      cases e <;> simp_all [isLit, litv, ev]
    unfold writeMem
    rw [hev, List.length_map]
    by_cases hx : a ≤ x ∧ x < a + bs.length
    · rw [if_pos hx]
      simp only
      rw [sread1_fast _ _ ov a bs.length x hc hx ht]
      simp only [ev]
      have hlen : (bs.map litv).length = bs.length := List.length_map ..
      have hv : ofBE (bs.map litv) < 2 ^ (8 * bs.length) := by rw [← hlen]; exact ofBE_lt _ hlits
      rw [putN_byte T N a bs.length (ofBE (bs.map litv)) x hv ht (by omega), if_pos hx]
      have := nthB_ofBE _ hlits (x - a) (by rw [hlen]; omega)
      rw [hlen] at this
      rw [this]
    · rw [if_neg hx, hm]
      simp only
      unfold sread1
      split
      · rfl
      · by_cases hT : x < T
        · rw [if_pos hT, if_pos hT]
          simp only [ev]
          have hv : ofBE (bs.map litv) < 2 ^ (8 * bs.length) := by
            have := ofBE_lt _ hlits; rwa [List.length_map] at this
          rw [putN_byte T N a bs.length (ofBE (bs.map litv)) x hv ht hT, if_neg hx]
        · rw [if_neg hT, if_neg hT]
  · unfold sread1 writeMem
    simp only [List.find?_cons, Deploy.covers, List.length_map]
    by_cases hx : a ≤ x ∧ x < a + bs.length
    · rw [if_pos hx]
      simp only [show decide (a ≤ x) = true from decide_eq_true hx.1, show decide (x < a + bs.length) = true from
        decide_eq_true hx.2, Bool.and_self]
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getD_eq_getElem?_getD]
      cases bs[x - a]? <;> rfl
    · rw [if_neg hx, hm]
      have : (decide (a ≤ x) && decide (x < a + bs.length)) = false := by
        simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega
      rw [this]
      rfl

theorem sstore_eq (T N : Nat) (ov : List (Nat × List E)) (a : Nat) (v : E) :
    sstore T N ov a v = swrite T N ov a (sbytes32 v) := by
  unfold sstore
  split
  · next n =>
    split
    · next hc =>
      unfold swrite
      have hl : (sbytes32 (.lit n)).length = 32 := by simp [sbytes32]
      have hall : (sbytes32 (.lit n)).all (fun b => isLit b && decide (litv b < 256)) = true := by
        simp only [sbytes32, List.all_map, List.all_eq_true, List.mem_range, Function.comp, isLit, litv,
          Bool.true_and, decide_eq_true_eq]
        intro k _; exact decide_eq_true (Nat.mod_lt _ (by decide : 0 < 256))
      rw [hl, if_pos (by simp only [Bool.and_eq_true] at hc ⊢; exact ⟨⟨hall, hc.1⟩, hc.2⟩)]
      congr 2
      have : (sbytes32 (.lit n)).map litv = be32 n := by simp [sbytes32, be32, List.map_map, Function.comp, litv]
      rw [this, be32_eq, bytes_ofBE, Nat.mod_mod_of_dvd _ (Nat.dvd_refl _)]
    · rfl
  · rfl

theorem sstore_ok (T : Nat) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 T N ov x)) (a : Nat) (v : E) :
    ∀ x, writeMem m a (be32 (ev V v)) x = ev V (sread1 T (sstore T N ov a v).1 (sstore T N ov a v).2 x) := by
  rw [sstore_eq, ← ev_sbytes32]
  exact swrite_ok T m N ov hm a _

/-- Writing the bytes of a number region is one `putN`. -/
theorem swrite_lits (T N : Nat) (ov : List (Nat × List E)) (d n v : Nat) (hv : v < 2 ^ (8 * n))
    (hc : clear ov d n = true) (ht : d + n ≤ T) :
    swrite T N ov d ((List.range n).map fun i => E.lit (nthB n v i)) = (putN T N d n v, ov) := by
  unfold swrite
  rw [if_pos]
  · have hof : ofBE (((List.range n).map fun i => E.lit (nthB n v i)).map litv) = v := by
      rw [List.map_map]
      have : (litv ∘ fun i => E.lit (nthB n v i)) = nthB n v := rfl
      rw [this, bytes_ofBE]
      exact Nat.mod_eq_of_lt hv
    rw [hof, List.length_map, List.length_range]
  · simp only [List.length_map, List.length_range, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true,
      List.mem_map, List.mem_range]
    refine ⟨⟨?_, hc⟩, ht⟩
    rintro _ ⟨i, hi, rfl⟩
    exact ⟨rfl, Nat.mod_lt _ (by decide)⟩

theorem segN_lt (T N a n : Nat) : segN T N a n < 2 ^ (8 * n) := Nat.mod_lt _ (Nat.two_pow_pos _)

/-! The code. -/

theorem gcode_lt (L K h p : Nat) (hp : p < L) : gcode L K h p = getB L K p := by
  unfold gcode; rw [if_pos hp]

theorem scode_ok (hV : VOK P V) (p : Nat) : ev V (scode P.L P.K p) = V.C.code p := by
  rw [hV.code]
  unfold scode gcode
  by_cases h1 : p < P.L
  · rw [if_pos h1, if_pos h1]; rfl
  · rw [if_neg h1, if_neg h1]
    by_cases h2 : p < P.L + 32
    · rw [if_pos h2, if_pos h2]
      show V.helper / 256 ^ (31 - (p - P.L)) % 256 = _
      rw [show 31 - (p - P.L) = P.L + 31 - p by omega]
    · rw [if_neg h2, if_neg h2]; rfl

theorem wordN_ofBE (k : Nat) (f : Nat → Nat) (off : Nat) :
    wordN k f off = ofBE ((List.range k).map fun i => f (off + i)) := by
  unfold wordN ofBE
  rw [List.foldl_map]

/-- A PUSH inside the init code reads a number region of K. -/
theorem wordN_code (hV : VOK P V) (off n : Nat) (h : off + n ≤ P.L) : wordN n V.C.code off = segN P.L P.K off n := by
  rw [wordN_ofBE]
  have : ((List.range n).map fun i => V.C.code (off + i)) = (List.range n).map (nthB n (segN P.L P.K off n)) := by
    apply List.map_congr_left
    intro i hi
    have hi := List.mem_range.mp hi
    rw [hV.code, gcode_lt _ _ _ _ (by omega), segN_byte _ _ _ _ _ hi h]
  rw [this, bytes_ofBE]
  exact Nat.mod_eq_of_lt (segN_lt _ _ _ _)

/-! EXTCODEHASH, KECCAK256, CREATE. -/

theorem ktLookup_mem (kt : List (Nat × Nat × Nat)) (n v h : Nat) (hl : ktLookup kt n v = some h) :
    ∃ q ∈ kt, q.1 = n ∧ q.2.1 = v ∧ q.2.2 = h := by
  unfold ktLookup at hl
  cases hf : kt.find? (fun q => q.1 == n && q.2.1 == v) with
  | none => rw [hf] at hl; cases hl
  | some q =>
    rw [hf] at hl
    injection hl with hl
    have hm := List.mem_of_find?_eq_some hf
    have hp := List.find?_some hf
    simp only [Bool.and_eq_true, beq_iff_eq] at hp
    exact ⟨q, hm, hp.1, hp.2, hl⟩

theorem madeAt_find_none (hV : VOK P V) (a : Nat) (h : ∀ i, i < P.cr.length → V.vars i ≠ a) :
    ∀ k, k ≤ P.cr.length → (madeAt V P k).find? (fun p => p.1 == a) = none
  | 0, _ => rfl
  | k + 1, hk => by
    simp only [madeAt, List.find?_cons]
    rw [show (V.vars k == a) = false from by simpa using h k (by omega)]
    exact madeAt_find_none hV a h k (by omega)

theorem madeAt_find_var (hV : VOK P V) (j : Nat) (q : Nat × Nat) (hq : P.cr[j]? = some q) :
    ∀ k, j < k → k ≤ P.cr.length →
      (madeAt V P k).find? (fun p => p.1 == V.vars j) = some (V.vars j, bytesOf (crCode q).1 (crCode q).2)
  | 0, h, _ => absurd h (Nat.not_lt_zero _)
  | k + 1, h, hk => by
    have hjl : j < P.cr.length := by
      rcases Nat.lt_or_ge j P.cr.length with h' | h'
      · exact h'
      · rw [List.getElem?_eq_none h'] at hq; cases hq
    simp only [madeAt, List.find?_cons]
    by_cases hjk : j = k
    · subst hjk
      rw [show (V.vars j == V.vars j) = true from beq_self_eq_true _]
      have : P.cr.getD j (0, 0) = q := by rw [List.getD_eq_getElem?_getD, hq]; rfl
      rw [this]
    · have hne : V.vars k ≠ V.vars j := fun e => hjk (hV.inj k j (by omega) hjl e).symm
      rw [show (V.vars k == V.vars j) = false from by simpa using hne]
      exact madeAt_find_var hV j q hq k (by omega) (by omega)

theorem xhash_ok (hV : VOK P V) (md : Nat) (hmd : md ≤ P.cr.length) (e : E) (h : Nat)
    (hx : xhash P md e = some h) : hashOf V.C (madeAt V P md) (ev V e % 2 ^ 160) = h := by
  cases e with
  | arg =>
    simp only [xhash] at hx
    cases hx
    show hashOf V.C (madeAt V P md) (V.helper % 2 ^ 160) = P.hx
    rw [Nat.mod_eq_of_lt hV.helper]
    unfold hashOf
    rw [madeAt_find_none hV V.helper (fun i hi => hV.hne i hi) md hmd]
    exact hV.hx
  | var j =>
    simp only [xhash] at hx
    split at hx
    · next hj =>
      split at hx
      · next q hq =>
        obtain ⟨r, hr, h1, h2, h3⟩ := ktLookup_mem _ _ _ _ hx
        show hashOf V.C (madeAt V P md) (V.vars j % 2 ^ 160) = h
        rw [Nat.mod_eq_of_lt (hV.vars j)]
        unfold hashOf
        rw [madeAt_find_var hV j q hq md hj hmd]
        simp only
        have := hV.kec r hr
        rw [h1, h2, h3] at this
        exact this
      · cases hx
    · cases hx
  | _ => simp [xhash] at hx

/-! The relation. -/

/-- A state of the frame and a state of the machine agree under V. -/
structure SRel (P : GP) (V : Val) (s : St (Nat → Nat)) (S : GS) : Prop where
  pc : s.pc = S.pc
  stack : s.stack = S.st.map (ev V)
  md : S.md ≤ P.cr.length
  made : s.made = madeAt V P S.md
  mem : ∀ x, s.mem x = ev V (sread1 P.T S.N S.ov x)

/-- The frame-side result that a symbolic result stands for (one step). -/
def StepOK (P : GP) (V : Val) (s : St (Nat → Nat)) : GR → Prop
  | .run S' => ∃ s', xstep V.C (.run s) = .run s' ∧ SRel P V s' S'
  | .ret out k => xstep V.C (.run s) = .ret (out.map (ev V)) (madeAt V P k)
  | .rev => ∃ o, xstep V.C (.run s) = .rev o
  | .fail => True

def CtlOK (P : GP) (V : Val) (s : St (Nat → Nat)) (o : Nat) : GR → Prop
  | .run S' => ∃ s', ctl FI V.C s o = .run s' ∧ SRel P V s' S'
  | .ret out k => ctl FI V.C s o = .ret (out.map (ev V)) (madeAt V P k)
  | .rev => ∃ out, ctl FI V.C s o = .rev out
  | .fail => True

theorem lookup_ok (l : List (E × Bool)) (hA : ∀ p ∈ l, decide (ev V p.1 ≠ 0) = p.2) (e : E) (b : Bool)
    (h : l.lookup e = some b) : decide (ev V e ≠ 0) = b := by
  induction l with
  | nil => cases h
  | cons p t ih =>
    obtain ⟨k, w⟩ := p
    simp only [List.lookup] at h
    by_cases hk : e = k
    · subst hk
      simp only [beq_self_eq_true] at h
      cases h
      exact hA (e, b) (List.mem_cons_self ..)
    · have : (e == k) = false := by simpa using hk
      rw [this] at h
      exact ih (fun q hq => hA q (List.mem_cons_of_mem _ hq)) h

theorem jd_ok (hV : VOK P V) (d : Nat) (hd : P.jds.contains d = true) : FI.jd V.C.code d = true := by
  show isJD V.C.code d = true
  rw [hV.code]
  exact hV.jd d (List.elem_iff.mp hd)

theorem sctl_ok (hV : VOK P V) (s : St (Nat → Nat)) (S : GS) (hR : SRel P V s S) (o : Nat) :
    CtlOK P V s o (sctl P S o) := by
  obtain ⟨pc, st, mem, made⟩ := s
  obtain ⟨hpc, hst, hmdl, hmd, hm⟩ := hR
  simp only at hpc hst hmd hm
  subst hpc hst hmd
  obtain ⟨Spc, Sst, N, ov, md⟩ := S
  simp only at hm hmdl
  generalize hr : sctl P ⟨Spc, Sst, N, ov, md⟩ o = r
  unfold sctl at hr
  dsimp only at hr
  split at hr
  · -- MLOAD
    rename_i a t
    split at hr
    · next v hv =>
      subst hr
      refine ⟨_, rfl, ⟨rfl, ?_, hmdl, rfl, hm⟩⟩
      show ofBE (readMem mem a 32) :: _ = _
      rw [sload_ok hV P.T mem N ov hm a v hv]; rfl
    · subst hr; trivial
  · -- MSTORE
    rename_i a v t
    subst hr
    exact ⟨_, rfl, ⟨rfl, rfl, hmdl, rfl, sstore_ok P.T mem N ov hm a v⟩⟩
  · -- MCOPY
    rename_i d a n t
    have hgen : ∃ s', ctl FI V.C ⟨Spc, (E.lit d :: E.lit a :: E.lit n :: t).map (ev V), mem, madeAt V P md⟩ 0x5e =
        .run s' ∧ SRel P V s' ⟨Spc + 1, t, (swrite P.T N ov d (sreadL P.T N ov a n)).1,
          (swrite P.T N ov d (sreadL P.T N ov a n)).2, md⟩ := by
      refine ⟨_, rfl, ⟨rfl, rfl, hmdl, rfl, ?_⟩⟩
      show ∀ x, writeMem mem d (readMem mem a n) x = _
      rw [sreadL_ok P.T mem N ov hm]
      exact swrite_ok P.T mem N ov hm d _
    split at hr
    · next hc =>
      subst hr
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
      obtain ⟨⟨⟨h1, h2⟩, h3⟩, h4⟩ := hc
      have e : swrite P.T N ov d (sreadL P.T N ov a n) = (putN P.T N d n (segN P.T N a n), ov) := by
        rw [sreadL_fast P.T N ov a n h1 h3]
        exact swrite_lits P.T N ov d n _ (segN_lt _ _ _ _) h2 h4
      rw [e] at hgen
      exact hgen
    · subst hr; exact hgen
  · -- CODECOPY
    rename_i d a n t
    have hcb : codeBytes V.C.code a n = ((List.range n).map fun i => scode P.L P.K (a + i)).map (ev V) := by
      unfold codeBytes
      rw [List.map_map]
      apply List.map_congr_left
      intro i _
      simp only [Function.comp, scode_ok hV]
    have hgen : ∃ s', ctl FI V.C ⟨Spc, (E.lit d :: E.lit a :: E.lit n :: t).map (ev V), mem, madeAt V P md⟩ 0x39 =
        .run s' ∧ SRel P V s' ⟨Spc + 1, t, (swrite P.T N ov d ((List.range n).map fun i => scode P.L P.K (a + i))).1,
          (swrite P.T N ov d ((List.range n).map fun i => scode P.L P.K (a + i))).2, md⟩ := by
      refine ⟨_, rfl, ⟨rfl, rfl, hmdl, rfl, ?_⟩⟩
      show ∀ x, writeMem mem d (codeBytes V.C.code a n) x = _
      rw [hcb]
      exact swrite_ok P.T mem N ov hm d _
    split at hr
    · next hc =>
      subst hr
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
      obtain ⟨⟨h1, h2⟩, h3⟩ := hc
      have e1 : ((List.range n).map fun i => scode P.L P.K (a + i)) =
          (List.range n).map fun i => E.lit (nthB n (segN P.L P.K a n) i) := by
        apply List.map_congr_left
        intro i hi
        have hi := List.mem_range.mp hi
        unfold scode
        rw [if_pos (by omega), segN_byte _ _ _ _ _ hi h1]
      have e : swrite P.T N ov d ((List.range n).map fun i => scode P.L P.K (a + i)) =
          (putN P.T N d n (segN P.L P.K a n), ov) := by
        rw [e1]
        exact swrite_lits P.T N ov d n _ (segN_lt _ _ _ _) h2 h3
      rw [e] at hgen
      exact hgen
    · subst hr; exact hgen
  · -- JUMP
    rename_i d t
    split at hr
    · next hd =>
      subst hr
      show ∃ s', (if FI.jd V.C.code d then _ else _) = _ ∧ _
      rw [jd_ok hV d hd, if_pos rfl]
      exact ⟨_, rfl, ⟨rfl, rfl, hmdl, rfl, hm⟩⟩
    · subst hr; trivial
  · -- JUMPI
    rename_i d c t
    have hcv : ∀ b, (match c with | .lit x => some (decide (x ≠ 0)) | e => P.asm.lookup e) = some b →
        decide (ev V c ≠ 0) = b := by
      intro b hb
      split at hb
      · cases hb; rfl
      · exact lookup_ok P.asm hV.asm _ b hb
    split at hr
    · next h0 =>
      subst hr
      have := hcv false h0
      have hz : ev V c = 0 := by simpa using this
      show ∃ s', (if ev V c = 0 then _ else _) = _ ∧ _
      rw [if_pos hz]
      exact ⟨_, rfl, ⟨rfl, rfl, hmdl, rfl, hm⟩⟩
    · next h1 =>
      split at hr
      · next hd =>
        subst hr
        have := hcv true h1
        have hz : ev V c ≠ 0 := by simpa using this
        show ∃ s', (if ev V c = 0 then _ else _) = _ ∧ _
        rw [if_neg hz, show ev V (E.lit d) = d from rfl, jd_ok hV d hd]
        exact ⟨_, rfl, ⟨rfl, rfl, hmdl, rfl, hm⟩⟩
      · subst hr; trivial
    · subst hr; trivial
  · subst hr; exact ⟨_, rfl, ⟨rfl, rfl, hmdl, rfl, hm⟩⟩
  · subst hr; exact ⟨_, rfl, ⟨rfl, rfl, hmdl, rfl, hm⟩⟩
  · subst hr
    refine ⟨_, rfl, ⟨rfl, ?_, hmdl, rfl, hm⟩⟩
    simp only [List.map_cons, hV.size]; rfl
  · -- EXTCODEHASH
    rename_i a t
    split at hr
    · next h hx =>
      subst hr
      refine ⟨_, rfl, ⟨rfl, ?_, hmdl, rfl, hm⟩⟩
      simp only [List.map_cons]
      congr 1
      exact xhash_ok hV md hmdl a h hx
    · subst hr; trivial
  · -- KECCAK256
    rename_i a n t
    split at hr
    · next hc =>
      split at hr
      · next h hk =>
        subst hr
        simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
        refine ⟨_, rfl, ⟨rfl, ?_, hmdl, rfl, hm⟩⟩
        simp only [List.map_cons]
        congr 1
        show V.C.kec (readMem mem a n) = h
        rw [sreadL_ok P.T mem N ov hm, sreadL_fast P.T N ov a n hc.1 hc.2, bytesOf_lits]
        obtain ⟨q, hq, h1, h2, h3⟩ := ktLookup_mem _ _ _ _ hk
        have := hV.kec q hq
        rw [h1, h2, h3] at this
        exact this
      · subst hr; trivial
    · subst hr; trivial
  · -- CREATE
    rename_i a n t
    split at hr
    · next q hq =>
      split at hr
      · next hc =>
        subst hr
        simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at hc
        obtain ⟨⟨⟨h1, h2⟩, h3⟩, h4⟩ := hc
        have hrd : readMem mem a n = bytesOf q.1 q.2 := by
          rw [sreadL_ok P.T mem N ov hm, sreadL_fast P.T N ov a n h2 h3, bytesOf_lits, h4, h1]
        have hcr := hV.create md q hq
        have hml : md < P.cr.length := by
          rcases Nat.lt_or_ge md P.cr.length with h' | h'
          · exact h'
          · rw [List.getElem?_eq_none h'] at hq; cases hq
        refine ⟨⟨Spc + 1, V.vars md :: t.map (ev V), mem, (V.vars md, bytesOf (crCode q).1 (crCode q).2) ::
          madeAt V P md⟩, ?_, ⟨rfl, rfl, (by omega : md + 1 ≤ P.cr.length), ?_, hm⟩⟩
        · show (if true = true then (match V.C.create (ev V (E.lit 0)) (readMem mem a n) with
            | some (x, c) => Res.run ⟨Spc + 1, x :: t.map (ev V), mem, (x, c) :: madeAt V P md⟩
            | none => Res.run ⟨Spc + 1, 0 :: t.map (ev V), mem, madeAt V P md⟩) else .fail) = _
          rw [if_pos rfl, hrd, show ev V (E.lit 0) = 0 from rfl, hcr]
        · show (V.vars md, bytesOf (crCode q).1 (crCode q).2) :: madeAt V P md = madeAt V P (md + 1)
          have : P.cr.getD md (0, 0) = q := by rw [List.getD_eq_getElem?_getD, hq]; rfl
          simp only [madeAt, this]
      · subst hr; trivial
    · subst hr; trivial
  · -- STOP
    subst hr; rfl
  · -- RETURN
    rename_i a n tl
    subst hr
    show (if true = true then Res.ret (readMem mem a n) (madeAt V P md) else .fail) = _
    rw [if_pos rfl, sreadL_ok P.T mem N ov hm]
  · subst hr; exact ⟨_, rfl⟩
  · subst hr; trivial

end

end L19c

namespace L19c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E Val ev St Res Ctx FI gbody ctl stackOp getB segN start Halted)

section
variable {P : GP} {V : Val}

theorem sbyte_ok (i x r : E) (h : sbyte i x = some r) :
    Deploy.ev V r = (if Deploy.ev V i < 32 then Deploy.ev V x / 256 ^ (31 - Deploy.ev V i) % 256 else 0) := by
  unfold sbyte at h
  split at h
  · cases h; rfl
  · split at h
    · next hi => cases h; simp [Deploy.ev, hi]
    · next hi => cases h; simp [Deploy.ev, hi]
  · cases h

theorem slow_ok (v : E) : ev V (slow v) = ev V v % 256 := by
  unfold slow
  split
  · rfl
  · show ev V _ / 256 ^ (31 - 31) % 256 = _
    simp

theorem ssim_step (hV : VOK P V) (s : St (Nat → Nat)) (S : GS) (hR : SRel P V s S) : StepOK P V s (sstep P S) := by
  obtain ⟨pc, st, mem, made⟩ := s
  obtain ⟨hpc, hst, hmdl, hmd, hm⟩ := hR
  simp only at hpc hst hmd hm
  subst hpc hst hmd
  obtain ⟨Spc, Sst, N, ov, md⟩ := S
  simp only at hm hmdl
  unfold sstep
  dsimp only
  split
  · next hpc =>
    have hcode : V.C.code Spc = getB P.L P.K Spc := by rw [hV.code, gcode_lt _ _ _ _ hpc]
    have hx : xstep V.C (.run ⟨Spc, Sst.map (ev V), mem, madeAt V P md⟩) =
        xbody V.C ⟨Spc, Sst.map (ev V), mem, madeAt V P md⟩ (getB P.L P.K Spc) := by
      show xbody V.C _ (V.C.code Spc) = _
      rw [hcode]
    split
    · -- BYTE
      next ho =>
      split
      · next i x t =>
        split
        · next r hr =>
          refine ⟨⟨Spc + 1, (r :: t).map (ev V), mem, madeAt V P md⟩, ?_, ⟨rfl, rfl, hmdl, rfl, hm⟩⟩
          rw [hx]
          unfold xbody
          rw [if_pos ho]
          simp only [List.map_cons]
          rw [sbyte_ok i x r hr]
        · trivial
      · trivial
    · next ho1 =>
      split
      · -- MSTORE8
        next ho2 =>
        split
        · next a v t =>
          refine ⟨⟨Spc + 1, t.map (ev V), writeMem mem a ([slow v].map (ev V)), madeAt V P md⟩, ?_,
            ⟨rfl, rfl, hmdl, rfl, swrite_ok P.T mem N ov hm a [slow v]⟩⟩
          rw [hx]
          unfold xbody
          rw [if_neg ho1, if_pos ho2]
          simp only [List.map_cons, List.map_nil, slow_ok]
          rfl
        · trivial
      · next ho2 =>
        have hg : xstep V.C (.run ⟨Spc, Sst.map (ev V), mem, madeAt V P md⟩) =
            gbody FI V.C ⟨Spc, Sst.map (ev V), mem, madeAt V P md⟩ (getB P.L P.K Spc) := by
          rw [hx]; unfold xbody; rw [if_neg ho1, if_neg ho2]
        split
        · next hpush =>
          split
          · next hb =>
            refine ⟨⟨Spc + 1 + (getB P.L P.K Spc - 0x5f), wordN (getB P.L P.K Spc - 0x5f) V.C.code (Spc + 1) ::
              Sst.map (ev V), mem, madeAt V P md⟩, ?_, ⟨rfl, ?_, hmdl, rfl, hm⟩⟩
            · rw [hg]
              unfold gbody
              rw [if_pos hpush]
              rfl
            · simp only [List.map_cons]
              congr 1
              exact wordN_code hV _ _ (by omega)
          · trivial
        · next hpush =>
          split
          · next st' hst =>
            refine ⟨⟨Spc + 1, st'.map (ev V), mem, madeAt V P md⟩, ?_, ⟨rfl, rfl, hmdl, rfl, hm⟩⟩
            rw [hg]
            unfold gbody
            rw [if_neg hpush]
            dsimp only
            rw [xstackOp_ok hV _ _ _ hst]
          · next hst =>
            have hg' : xstep V.C (.run ⟨Spc, Sst.map (ev V), mem, madeAt V P md⟩) =
                ctl FI V.C ⟨Spc, Sst.map (ev V), mem, madeAt V P md⟩ (getB P.L P.K Spc) := by
              rw [hg]
              unfold gbody
              rw [if_neg hpush]
              dsimp only
              rw [xstackOp_none _ _ hst]
            have hc := sctl_ok hV ⟨Spc, Sst.map (ev V), mem, madeAt V P md⟩ ⟨Spc, Sst, N, ov, md⟩
              ⟨rfl, rfl, hmdl, rfl, hm⟩ (getB P.L P.K Spc)
            revert hc
            cases sctl P ⟨Spc, Sst, N, ov, md⟩ (getB P.L P.K Spc) with
            | run S' => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
            | ret out k => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
            | rev => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
            | fail => intro _; trivial
  · trivial

/-! Runs. -/

def SimR (P : GP) (V : Val) (s : St (Nat → Nat)) : GR → Prop
  | .run S' => ∃ s', ReachX V.C (.run s) (.run s') ∧ SRel P V s' S'
  | .ret out k => ReachX V.C (.run s) (.ret (out.map (ev V)) (madeAt V P k))
  | .rev => ∃ o, ReachX V.C (.run s) (.rev o)
  | .fail => True

theorem srun_halt (n : Nat) (r : GR) (h : ∀ S, r ≠ .run S) : srun P n r = r := by
  cases n with
  | zero => rfl
  | succ n => cases r with
    | run S => exact absurd rfl (h S)
    | _ => rfl

theorem ssim_run (hV : VOK P V) (n : Nat) : ∀ (s : St (Nat → Nat)) (S : GS), SRel P V s S → SimR P V s (srun P n (.run S)) := by
  induction n with
  | zero => intro s S hR; exact ⟨s, reachX_refl _ _, hR⟩
  | succ n ih =>
    intro s S hR
    have hs := ssim_step hV s S hR
    show SimR P V s (srun P n (sstep P S))
    revert hs
    cases sstep P S with
    | run S' =>
      intro ⟨s', hg, hR'⟩
      have := ih s' S' hR'
      revert this
      cases srun P n (.run S') with
      | run S'' => intro ⟨s'', hr, h''⟩; exact ⟨s'', reachX_trans (reachX_step hg) hr, h''⟩
      | ret out k => intro hr; exact reachX_trans (reachX_step hg) hr
      | rev => intro ⟨o, hr⟩; exact ⟨o, reachX_trans (reachX_step hg) hr⟩
      | fail => intro _; trivial
    | ret out k =>
      intro hg
      rw [srun_halt n _ (fun _ h => by cases h)]
      exact reachX_step hg
    | rev =>
      intro ⟨o, hg⟩
      rw [srun_halt n _ (fun _ h => by cases h)]
      exact ⟨o, reachX_step hg⟩
    | fail =>
      intro _
      rw [srun_halt n _ (fun _ h => by cases h)]
      trivial

/-- The start of the machine. -/
def S0 : GS := ⟨0, [], 0, [], 0⟩

theorem srel_start (P : GP) (V : Val) : SRel P V ⟨0, [], fun _ => 0, []⟩ S0 := by
  refine ⟨rfl, rfl, Nat.zero_le _, rfl, fun x => ?_⟩
  show 0 = ev V (sread1 P.T 0 [] x)
  unfold sread1
  simp only [List.find?_nil]
  split
  · show 0 = getB P.T 0 x; simp [getB]
  · rfl

/-- **A symbolic run that returns is a run of the frame that returns.** -/
theorem returnsX_of_srun (hV : VOK P V) (n : Nat) (out : List E) (k : Nat) (h : srun P n (.run S0) = .ret out k) :
    ReturnsX V.C (out.map (ev V)) (madeAt V P k) := by
  have := ssim_run hV n _ _ (srel_start P V)
  rw [h] at this
  exact this

/-- A symbolic run that reverts is a run of the frame that reverts. -/
theorem reverts_of_srun (hV : VOK P V) (n : Nat) (h : srun P n (.run S0) = .rev) :
    ∃ o, ReachX V.C start (.rev o) := by
  have := ssim_run hV n _ _ (srel_start P V)
  rw [h] at this
  exact this

theorem srun_chain {a b : Nat} {S1 S2 : GS} {r : GR} (h1 : srun P a (.run S1) = .run S2)
    (h2 : srun P b (.run S2) = r) : srun P (a + b) (.run S1) = r := by
  induction a generalizing S1 with
  | zero => cases h1; rw [Nat.zero_add]; exact h2
  | succ a ih =>
    rw [Nat.add_right_comm]
    show srun P (a + b) (sstep P S1) = r
    have h1' : srun P a (sstep P S1) = .run S2 := h1
    cases hs : sstep P S1 with
    | run S' => rw [hs] at h1'; exact ih h1'
    | ret o k => rw [hs, srun_halt a _ (fun _ h => by cases h)] at h1'; cases h1'
    | rev => rw [hs, srun_halt a _ (fun _ h => by cases h)] at h1'; cases h1'
    | fail => rw [hs, srun_halt a _ (fun _ h => by cases h)] at h1'; cases h1'

end

end L19c
