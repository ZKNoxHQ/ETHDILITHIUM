/- SPDX-License-Identifier: MIT
   DFQ87X2H from the decode stage to the return, for a signature that the decode stage accepts and a challenge
   that the sampler draws. The contract calls its helper twice: before SampleInBall (first block of the hash of c̃ and
   pass 1 of the last hash), and at the end (passes 2 and 3 and the comparison with the hint). It returns the success
   word exactly when the 600 bytes after the signature are the hint and c̃ is the hash of FIPS 204. -/
import L4e.ShakeM
import H4.D87X2
import H4.W87
import H4.V87X2St
import H4.V87X2NbS
import H4.V87X2NbT
import MLDSA.KS.Host.ShakeLink
set_option autoImplicit false

namespace MLDSA.KS.H4.V87X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H87 (AtTail87 Pre87 pretail87)
open MLDSA.KS.L5d (firstC nqC)
open MLDSA.KS.Host (OKW FAILW shakeP squeeze absorb keccakF PermEnv tapeN rm_of_getD)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)

set_option maxRecDepth 100000

def wS1 : List Ev := [.pu 84 [.c 0]]

theorem wS1_ok : walk I1 22179 2000 22164 [.c 18016, .c 953, .v 6, .v 5, .v 7, .v 8] 9 [] =
    some (wS1, 22179, [.v 9, .c 23842, .v 9, .c 18016, .v 6, .v 5, .v 7, .v 8]) := by decide +kernel

def wS2 : List Ev := [.pu 3 [.v 9, .c 23842], .jz (.v 11) true, .wr 82 [.c 2336, .v 10], .wr 60 [.v 10, .c 2368, .c 23618, .c 224], .wr 94 [.c 20224, .c 2528, .c 64], .pu 81 [.c 20192], .wr 82 [.c 19528, .c 452312848583266388373324160190187140051835877600158453279131187530910662656], .wr 55 [.c 19560, .v 5, .c 64], .pu 1 [.v 5, .c 4627], .wr 55 [.c 19624, .v 13, .c 600], .pu 1 [.v 12, .c 696], .pu 90 []]

theorem wS2_ok : walk I1 22280 2000 22180 [.v 9, .c 23842, .v 10, .c 18016, .v 6, .v 5, .v 7, .v 8] 11 [true] =
    some (wS2, 22280, [.v 15, .v 7, .c 19528, .v 14, .c 0, .c 0, .c 18016, .v 6, .v 5, .v 7, .v 8]) := by decide +kernel

def wS3 : List Ev := [.pu 61 [], .pu 20 [.v 10, .c 960], .pu 22 [.v 11, .v 9], .pu 21 [.v 12], .jz (.v 13) true, .wr 62 [.c 19864, .c 0, .c 136], .wr 62 [.c 23968, .c 160, .c 800]]

theorem wS3_ok : walk I1 22315 2000 22281 [.v 9, .c 18016, .v 6, .v 5, .v 7, .v 8] 10 [true] =
    some (wS3, 22315, [.c 19864, .v 6, .c 18016, .c 2048, .v 5, .v 7, .v 8]) := by decide +kernel

def wM1 : List Ev := [.pu 90 []]

theorem wM1_ok : walk I0s 22331 2000 22310 [.c 18016, .v 3, .v 5, .v 1, .v 6] 7 [] =
    some (wM1, 22331, [.v 7, .v 1, .c 18048, .c 64, .c 19864, .c 136, .c 19864, .c 128, .v 3, .c 18016, .c 0, .v 5, .v 1, .v 6]) := by decide +kernel

def wM2 : List Ev := [.pu 61 [], .pu 20 [.v 8, .c 136], .pu 22 [.v 9, .v 6], .jz (.v 10) false]

theorem wM2_ok : walk I0s 22504 2000 22332 [.v 6, .c 19864, .c 128, .v 3, .c 18016, .c 0, .v 5, .v 1, .v 7] 8 [false] =
    some (wM2, 22504, [.c 19864, .v 10, .c 128, .v 3, .c 18016, .c 0, .v 5, .v 1, .v 7]) := by decide +kernel

/-- The first word that DFQ87X2H gives to its helper for pass 1. -/
abbrev TAG1 : Nat := 452312848583266388373324160190187140051835877600158453279131187530910662656

/-- The frame of a call of `verify` of DFQ87X2H and what it finds around it. `F 0`: the contract itself, `F 1`: the helper
    of the hinted hash, `F 2`: its code hash, `F 3`: the kernels (the contract itself), `F 4`: the terminal kernel.

    The helper answers a 64-byte input with 136 bytes of SHAKE256, an 800-byte state with its Keccak permutation, and
    the two inputs of the hinted hash as `Out87a` and `Out87b` say. The six key contracts are those of DFQ87X2. -/
structure HEnv87 (E : Env3) (xs : Nat → Nat) (key : Key) (F : Nat → Nat) (cal : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) : Prop where
  code : I1.Ok F E
  codeEnd : ∀ p, 24365 ≤ p → E.toEnv.code p ≠ 0x3b
  lt : ∀ i, i < 5 → F i < 2^256
  self : SelfH F E cal
  helperHash : E.codehash (F 1) = F 2
  shake : ∀ I, I.length = 64 → E.toEnv.call (F 1) I = some (shakeM I)
  perm : PermEnv E (F 1) keccakF
  hint1 : ∀ s H T : List Nat, s.length = 64 → H.length = 600 → T.length < 128 → (∀ v ∈ s, v < 256) → (∀ v ∈ H, v < 256) →
    (∀ v ∈ T, v < 256) → ∃ out, E.toEnv.call (F 1) (wordBytes TAG1 ++ s ++ H ++ T) = some out ∧ Out87a (absorb keccakF T) H s out
  hint2 : ∀ w H X T s : List Nat, w.length = 1024 → H.length = 600 → X.length = 800 → (∀ v ∈ w, v < 256) → (∀ v ∈ H, v < 256) → (∀ v ∈ X, v < 256) →
    St4 (fun x => X.getD x 0) 0 (mid87 (absorb keccakF T) H s) →
    ∃ out, E.toEnv.call (F 1) (wordBytes TAG2 ++ w ++ H ++ X) = some out ∧ Out87b (shakeP keccakF T 64 ++ w) H out
  term : ∀ I, I.length = 8192 → E.toEnv.call (F 4) I = runCode QT87.termImage I
  termNe : F 4 ≠ F 1
  root : E.sload 0 = addr 0
  rootSize : xs (addr 0) = 23842
  addrLt : ∀ cc, addr cc < 2^256
  addrNe : ∀ cc, cc < 6 → addr cc ≠ F 1
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 5 → ∀ i, i < 32 → E.extcode (addr 0) (23618 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (23618 + 160 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 6 → ∀ I, E.toEnv.call (addr cc) I =
    runCode (S87.slabCode key (firstC cc) (nqC cc) 384 ++ dir cc) I

/-- The memory after the copy of the addresses and of tr. -/
def k2 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  let m := writeMem (mstore mem 2336 (E.sload 0)) 2368 ((List.range 224).map fun i => E.extcode (E.sload 0) (23618 + i))
  writeMem m 20224 (readMem m 2528 64)

/-- The memory at the first call of the helper: its input is c̃, the hint and the transcript. -/
def k3 (E : Env3) (sg : Nat) (mem : Nat → Nat) : Nat → Nat :=
  writeMem (writeMem (mstore (k2 E mem) 19528 TAG1) 19560 (cdB E sg 64)) 19624 (cdB E (sg + 4627) 600)

/-- The memory after this call: the first block of the hash of c̃, and the states after pass 1. -/
def k4 (E : Env3) (sg : Nat) (mem : Nat → Nat) (out : List Nat) : Nat → Nat :=
  writeMem (writeMem (k3 E sg mem) 19864 ((out.drop 0).take 136)) 23968 ((out.drop 160).take 800)

theorem cdB_len (E : Env3) (a n : Nat) : (cdB E a n).length = n := by simp [cdB]

theorem cdB_lt (E : Env3) (a n : Nat) : ∀ v ∈ cdB E a n, v < 256 := by
  intro v h
  obtain ⟨i, -, rfl⟩ := List.mem_map.mp h
  exact (E.toEnv.cd _).toNat_lt

theorem rm_lst (o : List Nat) (n : Nat) (h : n ≤ o.length) : readMem (fun x => o.getD x 0) 0 n = o.take n := by
  apply rm_of_getD _ _ _ _ (by rw [List.length_take]; omega)
  intro i hi
  rw [Nat.zero_add, Host.getD_take' _ _ _ _ hi]

theorem cdB_w (E : Env3) (sg n a : Nat) (h : a + 32 ≤ n) :
    wordBytes (cdword E.toEnv.cd (sg + a)) = ((cdB E sg n).drop a).take 32 := by
  have e : wordBytes (cdword E.toEnv.cd (sg + a)) = readMem (fun a => (E.toEnv.cd a).toNat) (sg + a) 32 :=
    (rm_wb _ (fun a => (E.toEnv.cd a).toNat_lt) (sg + a)).symm
  rw [e]
  apply rm_of_getD _ _ _ _ (by rw [List.length_take, List.length_drop, cdB_len]; omega)
  intro i hi
  rw [Host.getD_take' _ _ _ _ hi, List.getD_eq_getElem?_getD, List.getElem?_drop, cdB, List.getElem?_map, List.getElem?_range (by omega)]
  show _ = (E.toEnv.cd (sg + (a + i))).toNat
  rw [Nat.add_assoc]

/-- The two words of the answer of the helper that are compared are the words of c̃. -/
theorem word_ct (E : Env3) (sg : Nat) (out : List Nat) (hl : out.length = 96) (hb : ∀ v ∈ out, v < 256) :
    (wordAt (fun x => out.getD x 0) 0 = cdword E.toEnv.cd sg ∧ wordAt (fun x => out.getD x 0) 32 = cdword E.toEnv.cd (sg + 32)) ↔
      cdB E sg 64 = out.take 64 := by
  have b1 : ∀ x, (fun x => out.getD x 0) x < 256 := fun x => by
    show out.getD x 0 < 256
    rw [List.getD_eq_getElem?_getD]
    cases h : out[x]? with
    | none => decide
    | some v => exact hb v (List.mem_of_getElem? h)
  have b2 : ∀ a, (fun a => (E.toEnv.cd a).toNat) a < 256 := fun a => (E.toEnv.cd a).toNat_lt
  have e1 : ∀ a, a + 32 ≤ 64 → wordBytes (wordAt (fun x => out.getD x 0) a) = ((out.take 64).drop a).take 32 := fun a ha => by
    rw [← rm_wb _ b1]
    apply rm_of_getD _ _ _ _ (by rw [List.length_take, List.length_drop, List.length_take]; omega)
    intro i hi
    rw [Host.getD_take' _ _ _ _ hi, List.getD_eq_getElem?_getD (l := List.drop _ _), List.getElem?_drop, List.getElem?_take_of_lt (by omega),
      List.getD_eq_getElem?_getD]
  have inj : ∀ a b, wordBytes (wordAt (fun x => out.getD x 0) a) = wordBytes (cdword E.toEnv.cd b) →
      wordAt (fun x => out.getD x 0) a = cdword E.toEnv.cd b := fun a b h =>
    wb_inj _ _ (Rec.wordAt_lt _ _ b1) (Rec.wordAt_lt _ _ b2) h
  constructor
  · rintro ⟨h0, h1⟩
    have k0 := cdB_w E sg 64 0 (by decide)
    have k1 := cdB_w E sg 64 32 (by decide)
    rw [Nat.add_zero, ← h0, e1 0 (by decide)] at k0
    rw [← h1, e1 32 (by decide)] at k1
    apply List.ext_getElem?
    intro i
    by_cases h : i < 32
    · have := congrArg (fun l : List Nat => l[i]?) k0
      simp only [List.drop_zero, List.getElem?_take_of_lt h] at this
      exact this.symm
    · by_cases h2 : i < 64
      · have := congrArg (fun l : List Nat => l[i - 32]?) k1
        simp only [List.getElem?_take_of_lt (show i - 32 < 32 by omega), List.getElem?_drop, show 32 + (i - 32) = i by omega] at this
        exact this.symm
      · rw [List.getElem?_eq_none (by rw [cdB_len]; omega), List.getElem?_eq_none (by rw [List.length_take]; omega)]
  · intro h
    refine ⟨inj 0 sg ?_, inj 32 (sg + 32) ?_⟩
    · rw [e1 0 (by decide), ← h]; exact (cdB_w E sg 64 0 (by decide)).symm
    · rw [e1 32 (by decide), ← h]; exact (cdB_w E sg 64 32 (by decide)).symm

attribute [local irreducible] mstore writeMem readMem

theorem k2_read (E : Env3) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, k2 E mem a < 256) ∧
    (∀ i, i < 32 → k2 E mem (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 160 → k2 E mem (2368 + i) = E.extcode (E.sload 0) (23618 + i)) ∧
    (∀ i, i < 64 → k2 E mem (20224 + i) = E.extcode (E.sload 0) (23618 + 160 + i)) ∧
    ∀ a, (a < 2336 ∨ 2592 ≤ a) → (a < 20224 ∨ 20288 ≤ a) → k2 E mem a = mem a := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · simp only [k2]
    apply Rec.wm_lt _ _ _ _ (Rec.rm_lt _ _ _ ?_)
    · apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
    · apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => hx _))
      exact Rec.mstore_lt _ _ _ hmem
  · intro i hi
    simp only [k2]
    memr
  · intro i hi
    simp only [k2]
    memr
  · intro i hi
    simp only [k2]
    memr
    exact congrArg _ (by omega)
  · intro a h1 h2
    simp only [k2]
    memr

theorem k3_lt (E : Env3) (sg : Nat) (mem : Nat → Nat) (h : ∀ a, k2 E mem a < 256) : ∀ a, k3 E sg mem a < 256 :=
  Rec.wm_lt _ _ _ (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ h) (cdB_lt _ _ _)) (cdB_lt _ _ _)

theorem k3_out (E : Env3) (sg : Nat) (mem : Nat → Nat) (a : Nat) (h : a < 19528 ∨ 20224 ≤ a) : k3 E sg mem a = k2 E mem a := by
  unfold k3
  rw [Evm2.writeMem_out _ _ _ _ (by rw [cdB_len]; omega), Evm2.writeMem_out _ _ _ _ (by rw [cdB_len]; omega), Rec.mstore_out _ _ _ _ (by omega)]

/-- The input of the first call. -/
theorem k3_in (E : Env3) (sg : Nat) (mem : Nat → Nat) (T : List Nat) (hT : readMem (k2 E mem) 20224 T.length = T) :
    readMem (k3 E sg mem) 19528 (696 + T.length) = wordBytes TAG1 ++ cdB E sg 64 ++ cdB E (sg + 4627) 600 ++ T := by
  have h4 : readMem (k3 E sg mem) 20224 T.length = T := by
    have e : readMem (k3 E sg mem) 20224 T.length = readMem (k2 E mem) 20224 T.length :=
      rm_ext _ _ _ _ _ fun j hj => k3_out E sg mem (20224 + j) (Or.inr (by omega))
    exact e.trans hT
  rw [show 696 + T.length = 32 + 64 + 600 + T.length by omega, rm_split, rm_split, rm_split, h4]
  congr 1
  congr 1
  · congr 1
    · unfold k3
      rw [rm_out _ _ _ _ _ (Or.inl (by omega)), rm_out _ _ _ _ _ (Or.inl (by omega))]
      exact Host.rm_mstore _ _ _
    · unfold k3
      rw [rm_out _ _ _ _ _ (Or.inl (by omega))]
      exact rm_in _ _ _ _ (cdB_len _ _ _)
  · unfold k3
    exact rm_in _ _ _ _ (cdB_len _ _ _)

/-- From 22164 to 22315: the copy of the key and the first call of the helper. -/
theorem key_run {F : Nat → Nat} {E : Env3} (h : I1.Ok F E) (xs : Nat → Nat) (hx : xs (E.sload 0) = 23842) (sg y : Nat) (h5 : F 5 = sg)
    (hsg : sg < 2^64) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (T : List Nat) (hT2 : T.length < 128)
    (hT : readMem (k2 E mem) 20224 T.length = T) (htl : wordAt (k2 E mem) 20192 = T.length) (out : List Nat) (hl : out.length = 960)
    (hc : E.toEnv.call (F 1) (wordBytes TAG1 ++ cdB E sg 64 ++ cdB E (sg + 4627) 600 ++ T) = some out) :
    ∃ r' b', Run5 E xs ⟨22164, 18016 :: 953 :: F 3 :: sg :: F 1 :: y :: R, mem, rds⟩ buf
      ⟨22315, 19864 :: F 3 :: 18016 :: 2048 :: sg :: F 1 :: y :: R, k4 E sg mem out, r'⟩ b' := by
  let ρ0 : Nat → Nat := fun i => if i = 6 then F 3 else if i = 7 then F 1 else if i = 8 then y else F i
  have e0 : ∀ i, i < I1.nf → ρ0 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  obtain ⟨ρ, m', r', b1, ⟨e1, rfl, rfl, rfl⟩, w1⟩ := walk_run (T := R)
    (Q := fun ρ m r b => vals ρ [.v 9, .c 23842, .v 9, .c 18016, .v 6, .v 5, .v 7, .v 8] =
      [E.sload 0, 23842, E.sload 0, 18016, F 3, sg, F 1, y] ∧ m = mem ∧ r = rds ∧ b = buf)
    h _ _ _ _ _ _ _ _ wS1_ok (by decide) (bdB_iff (by decide)) ρ0 mem rds buf e0 (by play [wS1, ρ0, h5])
  have e5 : vals ρ0 [.c 18016, .c 953, .v 6, .v 5, .v 7, .v 8] = [18016, 953, F 3, sg, F 1, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ0, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e1, e5] at w1
  have w2 := run5_extsize E xs 22179 22180 rfl (E.sload 0) ([23842, E.sload 0, 18016, F 3, sg, F 1, y] ++ R) m' r' b1
    (by rw [h.code _ (by decide)]; decide +kernel)
  rw [hx] at w2
  let ρ1 : Nat → Nat := fun i => if i = 6 then F 3 else if i = 7 then F 1 else if i = 8 then y else
    if i = 9 then 23842 else if i = 10 then E.sload 0 else F i
  have e2 : ∀ i, i < I1.nf → ρ1 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ1]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  have x : wsub 23842 23842 = 0 := by decide
  have a1 : wadd sg 4627 = sg + 4627 := Rec.wadd_small _ _ (by omega)
  have a2 : wadd T.length 696 = 696 + T.length := (Rec.wadd_small _ _ (by omega)).trans (Nat.add_comm _ _)
  have q1 : writeMem (writeMem (mstore (k2 E m') 19528 TAG1) 19560 ((List.range 64).map fun i => (E.toEnv.cd (sg + i)).toNat)) 19624
      ((List.range 600).map fun i => (E.toEnv.cd (sg + 4627 + i)).toNat) = k3 E sg m' := rfl
  obtain ⟨ρ', m2, r2, b2, ⟨⟨gas, e3⟩, rfl⟩, w3⟩ := walk_run (T := R)
    (Q := fun ρ m _ _ => (∃ gas, vals ρ [.v 15, .v 7, .c 19528, .v 14, .c 0, .c 0, .c 18016, .v 6, .v 5, .v 7, .v 8] =
      [gas, F 1, 19528, 696 + T.length, 0, 0, 18016, F 3, sg, F 1, y]) ∧ m = k3 E sg m')
    h _ _ _ _ _ _ _ _ wS2_ok (by decide) (bdB_iff (by decide)) ρ1 m' r' b1 e2 (by
      play [wS2, ρ1, h5, x, a1]
      rw [show writeMem (writeMem (mstore m' 2336 (E.sload 0)) 2368 ((List.range 224).map fun i => E.extcode (E.sload 0) (23618 + i))) 20224
        (readMem (writeMem (mstore m' 2336 (E.sload 0)) 2368 ((List.range 224).map fun i => E.extcode (E.sload 0) (23618 + i))) 2528 64) = k2 E m' from rfl, htl]
      rw [a2, q1]
      exact ⟨⟨_, rfl⟩, rfl⟩)
  rw [e3] at w3
  have e4 : vals ρ1 [.v 9, .c 23842, .v 10, .c 18016, .v 6, .v 5, .v 7, .v 8] = [23842, 23842, E.sload 0, 18016, F 3, sg, F 1, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ1, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e4] at w3
  -- the call
  have w4 : Run E ⟨22280, gas :: F 1 :: 19528 :: (696 + T.length) :: 0 :: 0 :: 18016 :: F 3 :: sg :: F 1 :: y :: R, k3 E sg m', r2⟩ b2
      ⟨22281, 1 :: 18016 :: F 3 :: sg :: F 1 :: y :: R, k3 E sg m', 960⟩ out := by
    intro g
    obtain ⟨g2, st⟩ := step_call E 22280 (by rw [h.code _ (by decide)]; decide +kernel) gas (F 1) 19528 (696 + T.length) 0 0
      (18016 :: F 3 :: sg :: F 1 :: y :: R) (k3 E sg m') r2 g b2
    rw [k3_in E sg m' T hT, hc] at st
    dsimp only at st
    have e : writeMem (k3 E sg m') 0 (out.take 0) = k3 E sg m' := by
      funext a; exact Evm2.writeMem_out _ _ _ _ (Or.inr (by simp))
    rw [e, hl] at st
    exact ⟨g2, reach4_step st⟩
  let ρ2 : Nat → Nat := fun i => if i = 6 then F 3 else if i = 7 then F 1 else if i = 8 then y else if i = 9 then 1 else F i
  have e6 : ∀ i, i < I1.nf → ρ2 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ2]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  have x2 : wand 1 1 = 1 := by decide
  obtain ⟨ρ3, m3, r3, b3, ⟨e7, rfl⟩, w5⟩ := walk_run (T := R)
    (Q := fun ρ m _ _ => vals ρ [.c 19864, .v 6, .c 18016, .c 2048, .v 5, .v 7, .v 8] = [19864, F 3, 18016, 2048, sg, F 1, y] ∧ m = k4 E sg m' out)
    h _ _ _ _ _ _ _ _ wS3_ok (by decide) (bdB_iff (by decide)) ρ2 (k3 E sg m') 960 out e6 (by
      play [wS3, ρ2, h5, x2, hl, k4]
      exact ⟨fun _ => by decide, fun _ => by decide⟩)
  rw [e7] at w5
  have e8 : vals ρ2 [.v 9, .c 18016, .v 6, .v 5, .v 7, .v 8] = [1, 18016, F 3, sg, F 1, y] := by
    simp only [vals, List.map_cons, List.map_nil, Sl.val, ρ2, if_true, Nat.reduceEqDiff, if_false, h5]
  rw [e8] at w5
  exact ⟨r3, b3, run5_trans (run5_trans (run5_of_run E xs w1) w2) (run5_of_run E xs (run_trans w3 (run_trans w4 w5)))⟩

end MLDSA.KS.H4.V87X2
