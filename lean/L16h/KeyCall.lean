/- SPDX-License-Identifier: MIT
   L16h: the call of the tail to the key contract of DFS44G3 / DFS44G3C.

   `KeyCall E a key`: the account a answers every 10,240-byte input I (the five columns of 64 words) with 8,192
   bytes whose words are L16a's junction words `slabOut` of the columns of I, for the constants of `key` (Â of the
   S layout, `keyHat`). It is discharged from the deployed key contract: in a frame whose calls run the callee's
   code (`CallModel`), the inline key contract of any key whose constants fit a PUSH28 (L16c `slab_exec`), the
   compact one (L16f `slabC_exec_jd`), and the ACVP key contracts of both forms without that side condition. -/
import L16c.SlabExecK
import L16f.SlabCAcvp
import L16f.Row
import MLDSA.KS.Deploy.World
import L16b.S16a

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy MLDSA.KS.Q MLDSA.KS.Deep

/-! The three transcriptions of L16a's spec (L16a, L16b.S16a, L16c.S16a) are the same functions. -/
theorem fwdE_b : @L16b.S16a.fwdE = @L16a.fwdE := rfl
theorem xword_b : @L16b.S16a.xword = @L16a.xword := rfl
theorem slabOut_c : @L16c.S16a.slabOut = @L16a.slabOut := rfl
theorem slabConst_c : @L16c.S16a.slabConst = @L16a.slabConst := rfl
theorem fromNtt_c : @L16c.S16a.fromNtt = @L16a.fromNtt := rfl

/-- The 1280 constants of the key contract of `key` (slab.py `constants`). -/
def keyC (key : Key) (n i j : Nat) : Nat := L16a.slabConst (L16a.fromNtt (L16f.keyHat key i j) n) n

/-- The key contract at a answers the junction words of its input columns. -/
structure KeyCall (E : Env3) (a : Nat) (key : Key) : Prop where
  lt : a < 2 ^ 256
  call : ∀ I : List Nat, (∀ v ∈ I, v < 256) → I.length = 10240 → ∃ out, E.toEnv.call a I = some out ∧
    out.length = 8192 ∧ (∀ v ∈ out, v < 256) ∧ ∀ i idx, i < 4 → idx < 64 →
      wordAt (fun x => out.getD x 0) (2048 * i + 32 * idx) =
        L16a.slabOut (fun j n => wordAt (fun x => I.getD x 0) (2048 * j + 32 * n)) (keyC key) i idx

theorem ecall_bytes (I : List Nat) (hI : ∀ v ∈ I, v < 256) (j n : Nat) :
    L16c.Ecall (cdOfL I) j n = wordAt (fun x => I.getD x 0) (2048 * j + 32 * n) := by
  unfold L16c.Ecall cdword
  congr 1
  funext x
  unfold cdOfL
  rw [UInt8.toNat_ofNat', Nat.mod_eq_of_lt (Rec.getD_lt I hI x)]

theorem codeAt_pre (F : Env3) (c A B : List Nat) (hc : ∀ p, F.toEnv.code p = c.getD p 0) (he : c = A ++ B) :
    CodeAt F.toEnv.code 0 A := by
  intro k hk
  rw [Nat.zero_add, hc, he, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left hk]

/-- A key contract that returns the junction words (in the frame of the call) answers `KeyCall`. -/
theorem keyCall_of (E : Env3) (W : Codes) (CM : CallModel E W) (a : Nat) (ha : a < 2 ^ 256) (key : Key)
    (hrun : ∀ F : Env3, RunsCode F (W a) → ∃ (out : List Nat) (msz' : Nat),
      Reach3 F (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret out, msz') ∧ out.length = 8192 ∧
      ∀ i idx, i < 4 → idx < 64 → wordAt (fun x => out.getD x 0) (2048 * i + 32 * idx) =
        L16a.slabOut (L16c.Ecall F.toEnv.cd) (keyC key) i idx) : KeyCall E a key := by
  refine ⟨ha, fun I hI hl => ?_⟩
  obtain ⟨F, FR, hF⟩ := CM.frame a I
  obtain ⟨out, m', R, hl', hw⟩ := hrun F FR.toRunsCode
  refine ⟨out, (hF out m' R).1, hl', (hF out m' R).2, fun i idx hi hidx => ?_⟩
  rw [hw i idx hi hidx, FR.cd]
  congr 1
  funext j n
  exact ecall_bytes I hI j n

/-- **The inline key contract of `key`** (L16c's template with the constants of `key`, any directory after it). -/
theorem keyCall_inline (E : Env3) (W : Codes) (CM : CallModel E W) (a : Nat) (ha : a < 2 ^ 256) (key : Key)
    (dir : List Nat) (hW : W a = asmD (L16c.slabProg.map (L16c.TI.inst (keyC key))) ++ dir)
    (hC : ∀ n i j, keyC key n i j < 256 ^ 28) : KeyCall E a key :=
  keyCall_of E W CM a ha key fun F RC =>
    L16c.slab_exec F (keyC key) hC (codeAt_pre F _ _ _ RC.code hW) (fun _ => 0) 0 0

/-- **The compact key contract of `key`** (L16f's template with the subroutine `zd`). -/
theorem keyCall_compact (E : Env3) (W : Codes) (CM : CallModel E W) (a : Nat) (ha : a < 2 ^ 256) (key : Key)
    (dir : List Nat) (hW : W a = asmD (L16f.slabCProg.map (L16c.TI.inst (keyC key))) ++ dir)
    (hC : ∀ n i j, keyC key n i j < 256 ^ 28) : KeyCall E a key :=
  keyCall_of E W CM a ha key fun F RC =>
    L16f.slabC_exec_jd F (keyC key) hC (codeAt_pre F _ _ _ RC.code hW) RC.jd (fun _ => 0) 0 0

/-- **The ACVP key contract, inline form** (53,110 bytes with tr), no side condition. -/
theorem keyCall_acvp (E : Env3) (W : Codes) (CM : CallModel E W) (a : Nat) (ha : a < 2 ^ 256)
    (hW : W a = L16c.acvpCode ++ L16c.acvpTr) : KeyCall E a L5j.K.keyLit :=
  keyCall_of E W CM a ha _ fun F RC => by
    have := L16c.acvp_exec F (codeAt_pre F _ _ _ RC.code hW) (fun _ => 0) 0 0
    rw [L16f.keyNtt_eq] at this
    exact this

/-- **The ACVP key contract, compact form** (47,723 bytes with tr). -/
theorem keyCall_acvpC (E : Env3) (W : Codes) (CM : CallModel E W) (a : Nat) (ha : a < 2 ^ 256)
    (hW : W a = L16f.acvpCodeC ++ L16f.acvpTrC) : KeyCall E a L5j.K.keyLit :=
  keyCall_of E W CM a ha _ fun F RC => L16f.acvpC_exec F (codeAt_pre F _ _ _ RC.code hW) RC.jd (fun _ => 0) 0 0

end L16h
