/- SPDX-License-Identifier: MIT
   L16g: the rows of the tail of DFS44G3 / DFS44G3C: s_inv (L16c `inv_run`) in the frame model with return data
   (Evm4), the four row calls with the copies of their 192 bytes to P + 64 + 192 i, the final call of the helper
   on the marker, µ and the four rows, the comparison with c̃ and the reply. -/
import L16g.Resp
import L16c.InvFrame

set_option autoImplicit false

namespace L16g.T
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep
open L16b (Arg aval decIn fwdOut fwdE residVals)
open L16c (invB invD resV rv lastSto extWord slotOf Dw)

/-- **s_inv in the frame model with return data**: from its JUMPDEST with the mask M and the return address on
    the residents, it returns to ret with the stores of the last stage (L16c `inv_run`). -/
theorem inv_call (E : Env3) (CI : CodeAt E.toEnv.code 39897 invB) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat)
    (R : List Nat) (rds : Nat) (buf : List Nat) (hret : E.toEnv.jd ret = true) :
    Run E ⟨39897, M :: ret :: (resV acc).reverse ++ R, m, rds⟩ buf
      ⟨ret, (resV acc).reverse ++ R, mstoreAll m (lastSto (fun v => extWord (L16c.S16a.invN (Dw m) v) (slotOf v)) M), rds⟩ buf := by
  have hb := L16c.invB_eq
  have c0 : E.toEnv.code 39897 = 0x5b := by
    have := CI 0 (by rw [hb]; simp)
    rw [Nat.add_zero] at this; rw [this, hb]; rfl
  have cJ : E.toEnv.code 48415 = 0x56 := by
    have := CI 8518 (by rw [hb]; simp [L16c.invD_len])
    rw [this, hb, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp [L16c.invD_len])]
    simp [L16c.invD_len]
  have cD : CodeAt E.toEnv.code 39898 (asmD invD) := by
    have := L16b.codeAt_sub E.toEnv.code 39897 [0x5b] (asmD invD) [0x56] (by rw [← hb]; exact CI)
    exact this
  have hr := L16c.inv_run E.toEnv.cd (fun _ _ _ => 0) m M ret acc R
  rw [L16c.invD_eq] at hr
  have s := run_jumpdest E 39897 39898 rfl (M :: ret :: (resV acc).reverse ++ R) m rds buf c0
  replace s := run_trans s (L16b.run_segD E invD L16c.invD_ok 39898 48415 (by rw [L16c.invD_len]) _ m rds buf _ _ cD hr)
  exact run_trans s (run_jump E 48415 ret _ _ rds buf cJ hret)

theorem drop128_eq : fwdOut.tail.drop 128 = ((List.range 28).map fun i => Arg.v i).reverse := by decide +kernel
theorem rv_res : ∀ i, i < 24 → rv i = residVals.getD i 0 := by decide

/-- The residents that the forward kernel leaves are the stack of s_inv. -/
theorem resid_stack (f : Arg → Nat) (hf : ∀ i, i < 24 → f (.v i) = residVals.getD i 0) :
    (fwdOut.tail.drop 128).map f = (resV (fun j => f (.v (24 + j)))).reverse := by
  rw [drop128_eq, List.map_reverse, List.map_map, resV]
  congr 1
  apply List.map_congr_left
  intro i hi
  have hi' := List.mem_range.mp hi
  simp only [Function.comp]
  split
  · rename_i h; rw [hf _ h, rv_res _ h]
  · rename_i h; congr 2; omega

/-- The memory after s_inv on the row at ZS with the mask Mk. -/
def invMem (W : Nat → Nat) (Mk : Nat) : Nat → Nat :=
  mstoreAll W (lastSto (fun v => extWord (L16c.S16a.invN (Dw W) v) (slotOf v)) Mk)

/-- The memory of the row calls: W i before s_inv on row i (row i at ZS), from the memory W0 after the key
    contract (its output at ZS). -/
def rowW (W0 : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => W0
  | i + 1 => mcopyM (mcopyM (invMem (rowW W0 i) (wordAt (rowW W0 i) (3136 + 32 * i))) (2496 + 192 * i) 0 192)
      3264 (3264 + 2048 * (i + 1)) 2048

/-- The input of the final helper call: the marker word, µ and the four rows at P + 64. -/
abbrev finIn (W0 : Nat → Nat) : List Nat :=
  readMem (mstore (mcopyM (invMem (rowW W0 3) (wordAt (rowW W0 3) 3232)) 0xc00 0 192) 0x960
    0xface650400000000000000000000000000000000000000000000000000000000) 0x960 864

abbrev finMem (W0 : Nat → Nat) (out : List Nat) : Nat → Nat :=
  writeMem (mstore (mcopyM (invMem (rowW W0 3) (wordAt (rowW W0 3) 3232)) 0xc00 0 192) 0x960
    0xface650400000000000000000000000000000000000000000000000000000000) 0 (List.take 32 out)

/-- **The four rows and the reply.** From s_inv on row 0 (the stack of the end of `pRcF`): the reply is the
    word at 2272 when the helper's first word on `finIn` equals the word at 2208, else the word at 2304. -/
theorem rows_run (E : Env3) (TC : TCode E) (CI : CodeAt E.toEnv.code 39897 invB) (f : Arg → Nat)
    (hf : ∀ i, i < 24 → f (.v i) = residVals.getD i 0) (W0 : Nat → Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (out : List Nat)
    (hc : E.toEnv.call (wordAt (mstore (mcopyM (invMem (rowW W0 3) (wordAt (rowW W0 3) 3232)) 0xc00 0 192) 0x960
      0xface650400000000000000000000000000000000000000000000000000000000) 0x880) (finIn W0) = some out)
    (hl : out.length = 136) :
    RunEnd E ⟨39897, wordAt W0 0xc40 :: 0x59ed :: ((fwdOut.tail.drop 128).map f ++ S), W0, rds⟩ buf
      (.ret (readMem (mstore (finMem W0 out) 0
        (wordAt (finMem W0 out) (if wordAt (finMem W0 out) 0 = wordAt (finMem W0 out) 0x8a0 then 0x8e0 else 0x900))) 0 32)) := by
  have hs := resid_stack f hf
  have r0 := inv_call E CI W0 (wordAt W0 0xc40) 0x59ed (fun j => f (.v (24 + j))) S rds buf (TC.jd 23021 (by decide))
  rw [← hs] at r0
  have w0 := pW0F E TC f S (invMem W0 (wordAt W0 0xc40)) rds buf
  have r1 := inv_call E CI (rowW W0 1) (wordAt (rowW W0 1) 0xc60) 0x5a0a (fun j => f (.v (24 + j))) S rds buf
    (TC.jd 23050 (by decide))
  rw [← hs] at r1
  have w1 := pW1F E TC f S (invMem (rowW W0 1) (wordAt (rowW W0 1) 0xc60)) rds buf
  have r2 := inv_call E CI (rowW W0 2) (wordAt (rowW W0 2) 0xc80) 0x5a27 (fun j => f (.v (24 + j))) S rds buf
    (TC.jd 23079 (by decide))
  rw [← hs] at r2
  have w2 := pW2F E TC f S (invMem (rowW W0 2) (wordAt (rowW W0 2) 0xc80)) rds buf
  have r3 := inv_call E CI (rowW W0 3) (wordAt (rowW W0 3) 0xca0) 0x5a44 (fun j => f (.v (24 + j))) S rds buf
    (TC.jd 23108 (by decide))
  rw [← hs] at r3
  have R := run_trans r0 (run_trans w0 (run_trans r1 (run_trans w1 (run_trans r2 (run_trans w2 r3)))))
  have h136 : (wor (wxor 136 (List.length out)) (if 1 = 0 then 1 else 0)) = 0 := by rw [hl]; rfl
  by_cases heq : wordAt (finMem W0 out) 0 = wordAt (finMem W0 out) 0x8a0
  · have hz : wxor (wordAt (finMem W0 out) 0) (wordAt (finMem W0 out) 0x8a0) = 0 := by
      rw [heq]; unfold wxor; exact Nat.xor_self _
    have e := pW3F E TC f S (invMem (rowW W0 3) (wordAt (rowW W0 3) 0xca0)) rds buf out hc h136 hz
    rw [if_pos heq]
    exact run_end R e
  · have hz : wxor (wordAt (finMem W0 out) 0) (wordAt (finMem W0 out) 0x8a0) ≠ 0 := by
      intro h; apply heq; unfold wxor at h; exact Nat.eq_of_testBit_eq fun i => by
        have := congrArg (fun x => Nat.testBit x i) h; simpa [Nat.testBit_xor] using this
    have e := pW3dF E TC f S (invMem (rowW W0 3) (wordAt (rowW W0 3) 0xca0)) rds buf out hc h136 hz
    rw [if_neg heq]
    exact run_end R e

end L16g.T
