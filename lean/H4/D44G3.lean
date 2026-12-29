/- SPDX-License-Identifier: MIT
   DFS44G3H at the decode stage, from 48597 to the challenge stage (48827): the hint of the signature is decoded by a call
   of the contract to itself, z and c̃ are copied, and the root of the key gives tr. A signature whose hint section is not
   well formed gives the failure word. The coefficients of z are tested later, in the tail. -/
import H4.E44G3
import H4.L44G3
import H4.Rt44G3
import L5f.Evm5
set_option autoImplicit false

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q
open MLDSA.KS.Host (OKW FAILW)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open MLDSA.KS.H44 (kHint44)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.H4.V65G3 (run_ret)
open L16d.H (HintCall dh cdc inH)

set_option maxRecDepth 100000

def wK : List Ev := [.pu 1 [.v 5, .c 2304], .wr 55 [.c 3136, .v 7, .c 116], .wr 82 [.c 3136, .c 113442879744501916779318370037708931293809759318439324456738491656244159315968], .pu 90 [], .ca (.v 3) (.c 116) (.c 3136) (.c 128) (.c 3136), .pu 61 [], .pu 2 [.v 9, .c 1], .pu 24 [.v 10, .c 128], .jz (.v 11) true, .pu 1 [.v 5, .c 32], .wr 55 [.c 10912, .v 12, .c 2304], .wr 55 [.c 3296, .v 5, .c 32], .wr 82 [.c 3264, .c 32], .pu 84 [.c 0]]

theorem wK_ok : walk I1 48797 2000 48597 [.v 5, .v 3, .c 48782, .c 857, .v 2, .v 5, .v 6] 7 [true] =
    some (wK, 48797, [.v 13, .c 53110, .v 13, .c 11456, .v 2, .v 5, .v 6]) := by decide +kernel

def wK2 : List Ev := [.pu 3 [.v 5, .c 53110], .jz (.v 9) true, .wr 82 [.c 2336, .v 6], .wr 60 [.v 6, .c 2368, .c 53046, .c 64], .wr 94 [.c 15616, .c 2368, .c 64]]

theorem wK2_ok : walk I1 48827 2000 48798 [.v 5, .c 53110, .v 6, .c 11456, .v 2, .v 7, .v 8] 9 [true] =
    some (wK2, 48827, [.c 11456, .v 2, .v 7, .v 8]) := by decide +kernel

def wKr : List Ev := [.pu 1 [.v 5, .c 2304], .wr 55 [.c 3136, .v 7, .c 116], .wr 82 [.c 3136, .c 113442879744501916779318370037708931293809759318439324456738491656244159315968], .pu 90 [], .ca (.v 3) (.c 116) (.c 3136) (.c 128) (.c 3136), .pu 61 [], .pu 2 [.v 9, .c 1], .pu 24 [.v 10, .c 128], .jz (.v 11) false, .pu 20 [.c 32, .v 10], .jz (.v 12) false, .wr 62 [.c 0, .c 0, .c 32], .pu 81 [.c 0], .pu 3 [.v 13, .c 1], .jz (.v 14) true, .pu 2 [.c 0, .v 6], .pu 24 [.c 4294967295, .v 15], .pu 27 [.c 224, .v 16], .wr 82 [.c 0, .v 17]]

theorem wKr_ok : walk I1 875 2000 48597 [.v 5, .v 3, .c 48782, .c 857, .v 2, .v 5, .v 6] 7 [false, false, true] =
    some (wKr, 875, [.c 0, .c 32]) := by decide +kernel

/-- The memory after the hint stage: the hint words at 3136, z at 10912, c̃ at 3296 behind its length. -/
abbrev dn (E : Env3) (sg : Nat) (mem : Nat → Nat) (o : List Nat) : Nat → Nat :=
  mstore (writeMem (writeMem (writeMem (dh E sg mem) 0xc40 (o.take 128)) 0x2aa0 (cdc E 0x900 (wadd sg 32))) 0xce0 (cdc E 32 sg)) 0xcc0 32

/-- The memory after the copy of the root of the key and of tr. -/
abbrev kn (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  let m := writeMem (mstore mem 2336 (E.sload 0)) 2368 ((List.range 64).map fun i => E.extcode (E.sload 0) (53046 + i))
  writeMem m 15616 (readMem m 2368 64)

/-- The stack at the decode stage. -/
abbrev hstk (F : Nat → Nat) (sg : Nat) (R : List Nat) : List Nat :=
  sg :: F 3 :: 48782 :: 857 :: F 2 :: sg :: 0xfdb52ce7 :: R

section
variable {F : Nat → Nat} {E : Env3} (h1 : I1.Ok F E)
include h1

theorem dec_rej (sg : Nat) (hsg : sg < 2^64) (HC : HintCall E (F 3) sg)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨48597, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  let ρ0 : Nat → Nat := fun i => if i = 5 then sg else if i = 6 then 0xfdb52ce7 else F i
  have c1 : E.toEnv.call (F 3) (readMem (mstore (writeMem mem 3136 ((List.range 116).map fun i => (E.toEnv.cd (wadd sg 2304 + i)).toNat)) 3136
      113442879744501916779318370037708931293809759318439324456738491656244159315968) 3136 116) = some (wordBytes 1) := by
    have e := HC.bad hn
    rw [← inH E sg hsg mem] at e
    exact e
  have l1 : (wordBytes 1).length = 32 := by decide
  have x0 : wmul 32 1 = 32 := by decide
  have x1 : wxor 32 128 ≠ 0 := by decide
  have x3 : ∀ m : Nat → Nat, wordAt (writeMem m 0 (((wordBytes 1).drop 0).take 32)) 0 = 1 := fun m => by
    have e : ((wordBytes 1).drop 0).take 32 = (wordBytes 1).take 32 := rfl
    rw [e, V65G3.wm_word _ _ _ _ (by decide) (by decide)]
    decide
  have x4 : wsub 1 1 = 0 := by decide
  have x : wshl 224 (wxor 4294967295 (wmul 0 0xfdb52ce7)) = FAILW := by decide
  obtain ⟨ρ, m', r, b1, h5, h⟩ := walk_run (T := R) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes FAILW) h1 _ _ _ _ _ _ _ _ wKr_ok
    (by decide) (bdB_iff (by decide)) ρ0 mem rds buf (fun i hi => by have : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega)]) (by
      play [wKr, ρ0, c1, l1, x0, x1, x3, x4, x, Host.rm_mstore, exists_eq_left', Nat.le_refl]
      try decide)
  rw [← h5]
  exact run_end h (run_ret (by rw [h1.code _ (by decide)]; decide +kernel) 0 32 R m' r b1)

theorem dec_acc (xs : Nat → Nat) (sg : Nat) (hsg : sg < 2^64) (HC : HintCall E (F 3) sg) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr)
    (hsz : xs (E.sload 0) = 53110)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    ∃ B r b, B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      Run5 E xs ⟨48597, hstk F sg R, mem, rds⟩ buf ⟨48827, 11456 :: F 2 :: sg :: 0xfdb52ce7 :: R, kn E (dn E sg mem B), r⟩ b := by
  obtain ⟨B, cB, lB, bB, hB⟩ := HC.ok hr hn
  let ρ0 : Nat → Nat := fun i => if i = 5 then sg else if i = 6 then 0xfdb52ce7 else F i
  have c1 : E.toEnv.call (F 3) (readMem (mstore (writeMem mem 3136 ((List.range 116).map fun i => (E.toEnv.cd (wadd sg 2304 + i)).toNat)) 3136
      113442879744501916779318370037708931293809759318439324456738491656244159315968) 3136 116) = some B := by
    rw [← inH E sg hsg mem] at cB
    exact cB
  have x0 : wmul 128 1 = 128 := by decide
  have x1 : wxor 128 128 = 0 := by decide
  have x2 : wsub 53110 53110 = 0 := by decide
  obtain ⟨ρ, m1, r1, b1, ⟨h5, rfl⟩, w1⟩ := walk_run (T := R)
    (Q := fun ρ m' _ _ => vals ρ [.v 13, .c 53110, .v 13, .c 11456, .v 2, .v 5, .v 6] = [E.sload 0, 53110, E.sload 0, 11456, F 2, sg, 0xfdb52ce7] ∧ m' = dn E sg mem B)
    h1 _ _ _ _ _ _ _ _ wK_ok
    (by decide) (bdB_iff (by decide)) ρ0 mem rds buf (fun i hi => by have : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega)]) (by
      play [wK, ρ0, c1, exists_eq_left', lB, x0, x1])
  rw [h5] at w1
  let ρ1 : Nat → Nat := fun i => if i = 5 then 53110 else if i = 6 then E.sload 0 else if i = 7 then sg else if i = 8 then 0xfdb52ce7 else F i
  obtain ⟨ρ', m2, r2, b2, ⟨h6, rfl⟩, w2⟩ := walk_run (T := R)
    (Q := fun ρ m' _ _ => vals ρ [.c 11456, .v 2, .v 7, .v 8] = [11456, F 2, sg, 0xfdb52ce7] ∧ m' = kn E (dn E sg mem B))
    h1 _ _ _ _ _ _ _ _ wK2_ok
    (by decide) (bdB_iff (by decide)) ρ1 (dn E sg mem B) r1 b1 (fun i hi => by have : i < 5 := hi; simp only [ρ1]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by
      play [wK2, ρ1, x2])
  rw [h6] at w2
  have s := run5_extsize E xs 48797 48798 rfl (E.sload 0) (53110 :: E.sload 0 :: 11456 :: F 2 :: sg :: 0xfdb52ce7 :: R) (dn E sg mem B) r1 b1
    (by rw [h1.code _ (by decide)]; decide +kernel)
  rw [hsz] at s
  exact ⟨B, r2, b2, lB, bB, hB, run5_trans (run5_of_run E xs w1) (run5_trans s (run5_of_run E xs w2))⟩

end

section
attribute [local irreducible] mstore writeMem readMem

/-- What the memory holds at the challenge stage. -/
theorem kn_read (E : Env3) (sg : Nat) (hsg : sg < 2^64) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (B : List Nat) (hB : B.length = 128)
    (hBb : ∀ v ∈ B, v < 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256) :
    (∀ a, kn E (dn E sg mem B) a < 256) ∧
    (∀ t, t < 128 → kn E (dn E sg mem B) (3136 + t) = B.getD t 0) ∧
    (∀ i, i < 2304 → kn E (dn E sg mem B) (10912 + i) = (E.toEnv.cd (sg + 32 + i)).toNat) ∧
    (∀ i, i < 32 → kn E (dn E sg mem B) (3296 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
    (∀ i, i < 32 → kn E (dn E sg mem B) (3264 + i) = bt i 32) ∧
    (∀ i, i < 32 → kn E (dn E sg mem B) (2336 + i) = bt i (E.sload 0)) ∧
    (∀ i, i < 64 → kn E (dn E sg mem B) (15616 + i) = E.extcode (E.sload 0) (53046 + i)) ∧
    ∀ a, (a < 2336 ∨ 2432 ≤ a) → (a < 3136 ∨ 3328 ≤ a) → (a < 10912 ∨ 13216 ≤ a) → (a < 15616 ∨ 15680 ≤ a) → kn E (dn E sg mem B) a = mem a := by
  have w32 : wadd sg 32 = sg + 32 := Rec.wadd_small _ _ (by omega)
  have hd : ∀ a, dn E sg mem B a < 256 := by
    simp only [dn, dh]
    apply Rec.mstore_lt
    apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => UInt8.toNat_lt _))
    apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => UInt8.toNat_lt _))
    apply Rec.wm_lt _ _ _ _ (Host.take_lt _ _ hBb)
    apply Rec.mstore_lt
    apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => UInt8.toNat_lt _))
    exact hmem
  have hm : ∀ a, writeMem (mstore (dn E sg mem B) 2336 (E.sload 0)) 2368 ((List.range 64).map fun i => E.extcode (E.sload 0) (53046 + i)) a < 256 := by
    apply Rec.wm_lt _ _ _ _ (Host.map_lt _ _ (fun i => hx _))
    exact Rec.mstore_lt _ _ _ hd
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · exact Rec.wm_lt _ _ _ hm (Rec.rm_lt _ _ _ hm)
  · intro t ht; simp only [kn, dn, dh, cdc]; memr
  · intro i hi; simp only [kn, dn, dh, cdc]; memr; rw [w32]
  · intro i hi; simp only [kn, dn, dh, cdc]; memr
  · intro i hi; simp only [kn, dn, dh, cdc]; memr
  · intro i hi; simp only [kn, dn, dh, cdc]; memr
  · intro i hi; simp only [kn, dn, dh, cdc]; memr
  · intro a h1 h2 h3 h4; simp only [kn, dn, dh, cdc]; memr

end

end MLDSA.KS.H4.V44G3
