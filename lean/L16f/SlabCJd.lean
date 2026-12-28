/- SPDX-License-Identifier: MIT
   L16f: the jump destinations of the compact key contract from its bytes. In a frame whose `jd` is the EVM's
   JUMPDEST analysis of its code (`JdOK`, MLDSA.KS.Deploy), the 33 destinations of `slabCJD` are valid for every
   key: the analysis (`walk`) visits every instruction start of an assembled program whose instructions are
   walkable (`wOK`: the opcode's `opLen` is the length of the encoding; the immediates of DUPN/SWAPN/EXCHANGE
   are not PUSH opcodes), whatever the PUSH28 constants are. `slabC_exec_jd`: `slabC_exec` under `JdOK E`. -/
import L16f.SlabC
import MLDSA.KS.Deploy.Rt
set_option autoImplicit false

namespace L16f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deep MLDSA.KS.Deploy L16c

/-- One instruction that the JUMPDEST analysis steps over as the EVM does. -/
def wOK : DOp → Bool
  | .op (.push w _) => decide (w ≤ 32)
  | .op o => (encD (.op o)).length == 1 && opLen ((encD (.op o)).getD 0 0) == 1
  | .dupn x => opLen x == 1
  | .swapn x => opLen x == 1
  | .exch x => opLen x == 1

def wOKT : TI → Bool
  | .d x => wOK x
  | .key _ _ _ => true

theorem walk_step (code : Nat → Nat) (f pc t : Nat) (h : pc < t) :
    walk code (f + 1) pc t = walk code f (pc + opLen (code pc)) t := by
  show (if pc = t then true else if t < pc then false else walk code f (pc + opLen (code pc)) t) = _
  rw [if_neg (by omega), if_neg (by omega)]

theorem walk2 (code : Nat → Nat) (b x : Nat) (hx : (opLen x == 1) = true) (hb : opLen b = 1) (pc t f : Nat)
    (hc : CodeAt code pc [b, x]) (ht : pc + [b, x].length ≤ t) (hw : walk code f (pc + [b, x].length) t = true) :
    walk code (f + [b, x].length) pc t = true := by
  have hx1 : opLen x = 1 := beq_iff_eq.mp hx
  simp only [List.length_cons, List.length_nil] at ht hw ⊢
  have c0 := hc 0 (by simp)
  have c1 := hc 1 (by simp)
  rw [Nat.add_zero] at c0
  simp only [List.getD_cons_zero, List.getD_cons_succ] at c0 c1
  rw [show f + (0 + 1 + 1) = (f + 1) + 1 by omega, walk_step code _ _ _ (by omega), c0, hb,
    walk_step code _ _ _ (by omega), c1, hx1]
  rw [show pc + 1 + 1 = pc + (0 + 1 + 1) by omega]
  exact hw

theorem walk_instr (code : Nat → Nat) (x : DOp) (hx : wOK x = true) (pc t f : Nat) (hc : CodeAt code pc (encD x))
    (ht : pc + (encD x).length ≤ t) (hw : walk code f (pc + (encD x).length) t = true) :
    walk code (f + (encD x).length) pc t = true := by
  cases x with
  | op o =>
    cases o with
    | push w v =>
      have hl : (encD (.op (.push w v))).length = w + 1 := by
        show ((UInt8.ofNat (0x5f + w) :: be w v).map UInt8.toNat).length = _
        rw [List.length_map, List.length_cons, Evm.be_length]
      rw [hl] at ht hw ⊢
      have hw32 : w ≤ 32 := of_decide_eq_true hx
      have c0 := hc 0 (by rw [hl]; omega)
      rw [Nat.add_zero] at c0
      have hop : opLen (code pc) = w + 1 := by
        rw [c0]
        show opLen (((UInt8.ofNat (0x5f + w) :: be w v).map UInt8.toNat).getD 0 0) = w + 1
        rw [List.map_cons, List.getD_cons_zero, u8]
        unfold opLen
        split <;> omega
      rw [show f + (w + 1) = (f + w) + 1 by omega, walk_step code _ _ _ (by omega), hop]
      exact walk_mono code f (f + w) _ _ (by omega) hw
    | _ =>
      simp only [wOK, Bool.and_eq_true, beq_iff_eq] at hx
      obtain ⟨h1, h2⟩ := hx
      rw [h1] at ht hw ⊢
      have c0 := hc 0 (by rw [h1]; omega)
      rw [Nat.add_zero] at c0
      rw [walk_step code _ _ _ (by omega), c0, h2]
      exact hw
  | dupn x => exact walk2 code 0xe6 x hx (by decide) pc t f hc ht hw
  | swapn x => exact walk2 code 0xe7 x hx (by decide) pc t f hc ht hw
  | exch x => exact walk2 code 0xe8 x hx (by decide) pc t f hc ht hw

theorem walk_list (code : Nat → Nat) : ∀ (L : List DOp) (pc t f : Nat), L.all wOK = true → CodeAt code pc (asmD L) →
    pc + (asmD L).length ≤ t → walk code f (pc + (asmD L).length) t = true →
      walk code (f + (asmD L).length) pc t = true
  | [], pc, t, f, _, _, _, hw => by simpa [asmD] using hw
  | x :: L, pc, t, f, hL, hc, ht, hw => by
    rw [asmD_cons] at hc ht hw ⊢
    rw [List.all_cons, Bool.and_eq_true] at hL
    obtain ⟨c1, c2⟩ := codeAt_app code pc _ _ hc
    rw [List.length_append] at ht hw ⊢
    have ih := walk_list code L (pc + (encD x).length) t f hL.2 c2 (by omega) (by rw [Nat.add_assoc]; exact hw)
    have := walk_instr code x hL.1 pc t (f + (asmD L).length) c1 (by omega) ih
    rw [show f + ((encD x).length + (asmD L).length) = f + (asmD L).length + (encD x).length by omega]
    exact this

theorem lenT_append (P Q : List TI) : lenT (P ++ Q) = lenT P + lenT Q := by
  unfold lenT; rw [List.map_append, List.sum_append]

theorem lenT_flatten : ∀ (L : List (List TI)), lenT L.flatten = (L.map lenT).sum
  | [] => rfl
  | a :: L => by rw [List.flatten_cons, lenT_append, lenT_flatten L, List.map_cons, List.sum_cons]

theorem wOK_inst (C : Nat → Nat → Nat → Nat) (P : List TI) (h : P.all wOKT = true) :
    (P.map (TI.inst C)).all wOK = true := by
  rw [List.all_map]
  apply List.all_eq_true.mpr
  intro t ht
  have := List.all_eq_true.mp h t ht
  cases t with
  | d x => exact this
  | key n i j => rfl

/-- **A JUMPDEST atom is a valid jump destination** in a frame with `JdOK`, for any constants. -/
theorem jd_atom (E : Env3) (A : List (List TI)) (C : Nat → Nat → Nat → Nat)
    (hc : CodeAt E.toEnv.code 0 (asmD (A.flatten.map (TI.inst C)))) (hw : A.flatten.all wOKT = true)
    (hJ : JdOK E) (kd : Nat) (hD : isOne 0x5b (A.getD kd []) = true) : E.toEnv.jd (offs A kd) = true := by
  have cD := codeAt_atom E.toEnv.code C A 0 hc kd
  rw [isOne_eq _ _ hD, Nat.zero_add] at cD
  have bD := one_code _ C _ _ (by decide) cD
  rw [← List.take_append_drop kd A, List.flatten_append, List.map_append, asmD_append] at hc
  rw [← List.take_append_drop kd A, List.flatten_append, List.all_append, Bool.and_eq_true] at hw
  obtain ⟨c1, -⟩ := codeAt_app _ 0 _ _ hc
  have hlen : (asmD ((A.take kd).flatten.map (TI.inst C))).length = offs A kd := by
    rw [asmD_len, lenT_flatten]; rfl
  apply hJ
  unfold isJD
  rw [bD]
  simp only [beq_self_eq_true, Bool.and_true]
  have w := walk_list E.toEnv.code _ 0 (offs A kd) 1 (wOK_inst C _ hw.1) c1 (by rw [hlen]; omega)
    (by rw [hlen, Nat.zero_add]; unfold walk; simp)
  rw [hlen, Nat.add_comm] at w
  exact w

/-- The template: every instruction walkable, every listed destination a JUMPDEST atom. -/
def jdOKC : Bool :=
  slabCProg.all wOKT &&
  slabCJD.all (fun t => (List.range slabCAtoms.length).any fun k => offs slabCAtoms k == t && isOne 0x5b (slabCAtoms.getD k []))

theorem jdC_ok : jdOKC = true := by decide +kernel

/-- **The 33 destinations are valid** in any frame running the compact template whose `jd` is the JUMPDEST
    analysis of its code. -/
theorem slabC_jd (E : Env3) (C : Nat → Nat → Nat → Nat) (hc : CodeAt E.toEnv.code 0 (asmD (slabCProg.map (TI.inst C))))
    (hJ : JdOK E) : ∀ t ∈ slabCJD, E.toEnv.jd t = true := by
  have h := jdC_ok
  unfold jdOKC at h
  rw [Bool.and_eq_true] at h
  intro t ht
  obtain ⟨k, -, hk⟩ := List.any_eq_true.mp (List.all_eq_true.mp h.2 t ht)
  rw [Bool.and_eq_true, beq_iff_eq] at hk
  rw [← hk.1]
  exact jd_atom E slabCAtoms C hc h.1 hJ k hk.2

/-- **The compact key contract as EVM code, in a frame with the EVM's JUMPDEST analysis.** -/
theorem slabC_exec_jd (E : Env3) (C : Nat → Nat → Nat → Nat) (hC : ∀ n i j, C n i j < 256 ^ 28)
    (hc : CodeAt E.toEnv.code 0 (asmD (slabCProg.map (TI.inst C)))) (hJ : JdOK E) (mem : Nat → Nat) (rds msz : Nat) :
    ∃ (out : List Nat) (msz' : Nat), Reach3 E (.run ⟨0, [], mem, rds⟩, msz) (.ret out, msz') ∧ out.length = 8192 ∧
      ∀ i idx, i < 4 → idx < 64 →
        wordAt (fun a => out.getD a 0) (2048 * i + 32 * idx) = S16a.slabOut (Ecall E.toEnv.cd) C i idx :=
  slabC_exec E C hC hc (slabC_jd E C hc hJ) mem rds msz

end L16f
