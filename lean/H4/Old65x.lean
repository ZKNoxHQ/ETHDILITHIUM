/- SPDX-License-Identifier: MIT
   The helper of DFQ44X2H and DFQ65X2H (helper65x.hex) on the inputs that are not a hinted hash: 32 or 48 bytes, for which
   it gives SHAKE256, and the 800 bytes of a state, for which it gives the permutation. It runs there the code of
   fast/f1600_65.hex, which it holds from its byte 4861: the two runs are matched by the certificate of H4.VL65S. -/
import H4.VL65S
import H4.SimF
import H4.Walk
import H4.Link
import MLDSA.KS.Helper.Perm
import MLDSA.KS.Helper.U.Main4
set_option autoImplicit false

namespace MLDSA.KS.H4.VL65
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4 MLDSA.KS.H4.Sim
open MLDSA.KS.Host (keccakF keccakF_lt encState encState_length encState_lt shakeK PermEnv)

def wO : List Ev := [.wr 83 [.c 64, .c 128], .pu 54 [], .pu 20 [.v 5, .c 98], .jz (.v 6) true, .pu 54 [], .pu 3 [.v 7, .c 832], .pu 22 [.c 115792089237316195423570985008687907853269984665640564039457584007913129639679, .v 8], .pu 21 [.v 9], .jz (.v 10) true]

theorem wO_ok : walk I0 306 2000 0 [] 5 [true, true] =
    some (wO, 306, [.c 6277101735386680763495507056286727952657427581105975853055, .c 115792089237316195411016781537914546324917841085383354280326123904121524191231, .c 115792089237316195417293883273301227089093912875511959159873407211943617363966, .c 115792089237316195417293883273301227089434195242432897623355228563449095127040, .c 1766820105243087041267848467410591083712559083657179364930612997358944255, .c 6277101735386680764176071790128604879584176795969512275969, .c 115341536360906404779899502576747487978354537254490211650198994186870666100480, .c 6277101735386680763495507056286727952638980837032266301440, .c 73786976294838206468]) := by decide +kernel

def wN : List Ev := [.pu 54 [], .pu 16 [.v 5, .c 1434], .jz (.v 6) false, .wr 83 [.c 64, .c 128], .pu 54 [], .pu 20 [.v 7, .c 98], .jz (.v 8) true, .pu 54 [], .pu 3 [.v 9, .c 832], .pu 22 [.c 115792089237316195423570985008687907853269984665640564039457584007913129639679, .v 10], .pu 21 [.v 11], .jz (.v 12) true]

theorem wN_ok : walk I1 5167 2000 0 [] 5 [false, true, true] =
    some (wN, 5167, [.c 6277101735386680763495507056286727952657427581105975853055, .c 115792089237316195411016781537914546324917841085383354280326123904121524191231, .c 115792089237316195417293883273301227089093912875511959159873407211943617363966, .c 115792089237316195417293883273301227089434195242432897623355228563449095127040, .c 1766820105243087041267848467410591083712559083657179364930612997358944255, .c 6277101735386680764176071790128604879584176795969512275969, .c 115341536360906404779899502576747487978354537254490211650198994186870666100480, .c 6277101735386680763495507056286727952638980837032266301440, .c 73786976294838206468]) := by decide +kernel


/-- The values that both codes put on the stack first. -/
def K0 : List Sl := S.st.s0

/-- The frame E with the code of fast/f1600_65.hex. -/
def oE (E : Env3) : Env3 := withCode E (natCode I0.N I0.n) E.toEnv.call

theorem oE_ok (F : Nat → Nat) (E : Env3) : I0.Ok F (oE E) := ⟨fun _ _ => rfl, fun _ _ => rfl, nofun⟩

theorem oE_H (E : Env3) (l : List Nat) : Helper.HCode (oE E) l := ⟨fun p _ => by
  show natCode I0.N I0.n p = _
  have h1 : I0.N = Helper.helperN := by decide +kernel
  have h2 : I0.n = Helper.helperLen := by decide +kernel
  rw [h1, h2]; rfl, fun _ _ => rfl⟩

theorem new_ok {E : Env3} (h : HCode E X65x.N X65x.size I1.J) : I1.Ok (fun _ => 0) E where
  code p hp := by
    have h1 : I1.N = X65x.N := by decide +kernel
    have h2 : I1.n = X65x.size := by decide +kernel
    rw [h1, h2]
    refine h.code p ?_
    simp only [Img.has, I1, List.any_cons, List.any_nil, Bool.or_false, Bool.and_eq_true, Nat.ble_eq] at hp
    rw [← h2]; exact hp.2
  jd d hd := by
    refine h.jd d ?_
    simp only [Img.jd, show I1.any = false from rfl, Bool.false_or, List.any_eq_true] at hd
    obtain ⟨x, hx, e⟩ := hd
    rw [Nat.eq_of_beq_eq_true e]; exact hx
  imm := nofun

theorem oV {E : Env3} (h : HCode E X65x.N X65x.size I1.J) : Env2 S.G (fun _ => 0) (oE E) E :=
  { same := same_withCode E _ _, i0 := oE_ok _ E, i1 := new_ok h, n0 := by decide, n1 := by decide, call := fun _ _ _ => rfl }

theorem old306 {E : Env3} (hz : E.cdsize = 32 ∨ E.cdsize = 48 ∨ E.cdsize = 800) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run (oE E) ⟨0, [], mem, rds⟩ buf ⟨306, vals (fun _ => 0) K0 ++ [], writeMem mem 64 [128], rds⟩ buf := by
  have hz' : (oE E).cdsize = 32 ∨ (oE E).cdsize = 48 ∨ (oE E).cdsize = 800 := hz
  obtain ⟨ρ, m, r, b, ⟨rfl, rfl, rfl⟩, h⟩ := walk_run (T := []) (Q := fun _ m r b => m = writeMem mem 64 [128] ∧ r = rds ∧ b = buf)
      (oE_ok (fun _ => 0) E) _ _ _ _ _ _ _ _ wO_ok (Nat.le_refl 5) nofun (fun _ => 0) mem rds buf (fun _ _ => rfl) (by
    rcases hz' with hz' | hz' | hz' <;> play [wO, hz'] <;> decide)
  exact h

theorem new5167 {E : Env3} (h : HCode E X65x.N X65x.size I1.J) (hz : E.cdsize = 32 ∨ E.cdsize = 48 ∨ E.cdsize = 800)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, [], mem, rds⟩ buf ⟨5167, vals (fun _ => 0) K0 ++ [], writeMem mem 64 [128], rds⟩ buf := by
  obtain ⟨ρ, m, r, b, ⟨rfl, rfl, rfl⟩, h⟩ := walk_run (T := []) (Q := fun _ m r b => m = writeMem mem 64 [128] ∧ r = rds ∧ b = buf)
      (new_ok h) _ _ _ _ _ _ _ _ wN_ok (Nat.le_refl 5) nofun (fun _ => 0) mem rds buf (fun _ _ => rfl) (by
    rcases hz with hz | hz | hz <;> play [wN, hz] <;> decide)
  exact h

/-- On 32, 48 or 800 bytes helper65x.hex ends as fast/f1600_65.hex does. -/
theorem same_end {E : Env3} (h : HCode E X65x.N X65x.size I1.J) (hz : E.cdsize = 32 ∨ E.cdsize = 48 ∨ E.cdsize = 800)
    {mem : Nat → Nat} {rds : Nat} {buf : List Nat} {o : List Nat} (hr : RunEnd (oE E) ⟨0, [], mem, rds⟩ buf (.ret o)) :
    RunEnd E ⟨0, [], mem, rds⟩ buf (.ret o) := by
  have H := sim_through (oV h) S.ok S.ex_ok (T0 := []) (T1 := []) S.okst rfl
    (S0 := ⟨306, vals (fun _ => 0) K0 ++ [], writeMem mem 64 [128], rds⟩)
    (S1 := ⟨5167, vals (fun _ => 0) K0 ++ [], writeMem mem 64 [128], rds⟩) (b0 := buf) (b1 := buf)
    ⟨fun _ => 0, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, nofun⟩ ⟨o, Or.inl rfl⟩
    (old306 hz mem rds buf) hr
  intro m
  obtain ⟨m1, h1⟩ := new5167 h hz mem rds buf m
  obtain ⟨m2, b2, h2⟩ := H m1
  exact ⟨m2, b2, reach4_trans h1 h2⟩

theorem cd_of {E : Env3} {K : List Nat} (h : Cd E K) : E.toEnv.cd = Q.cdOfL K := by
  funext x
  have := h.byte x
  show _ = UInt8.ofNat _
  rw [← this]; exact (UInt8.ofNat_toNat).symm

/-- The answers to the hinted hash of an account whose jump destinations are those of the whole code. -/
theorem weaken {E : Env3} {a : Nat} {hf : List Nat → Env3} (X : HelperAt E a X65x.N X65x.size I1.J hf) :
    HelperAt E a X65x.N X65x.size X65x.dests hf where
  code K := ⟨(X.code K).code, fun d hd => (X.code K).jd d (by
    have h1 : X65x.dests.all (I1.J.contains ·) = true := by decide +kernel
    simpa using List.all_eq_true.mp h1 d hd)⟩
  cd := X.cd
  ret := X.ret

variable {E : Env3} {a : Nat} {hf : List Nat → Env3} (X : HelperAt E a X65x.N X65x.size I1.J hf)
include X

/-- SHAKE256 of the 32 or 48 bytes of the challenge. -/
theorem shake65x (I : List Nat) (hl : I.length = 32 ∨ I.length = 48) : E.toEnv.call a I = some (Host.M.shakeM I) := by
  have hc := X.cd I (by omega)
  have hz : (hf I).cdsize = I.length := hc.size.trans (List.length_map _)
  have hm : (I.map (· % 256)).length = I.length := List.length_map _
  exact X.ret I _ (by omega) (same_end (X.code I) (by rw [hz]; omega)
    (Helper.helper_shake_all (oE (hf I)) (oE_H _ _) (I.map (· % 256)) (Helper.map_mod_bytes I) (by omega) (by omega)
      (cd_of (E := hf I) hc) hc.size 0 []))

/-- The permutation of Keccak on the 800 bytes of a state. -/
theorem perm65x (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : PermEnv E a keccakF where
  perm S hS := by
    have hb := encState_lt S
    have hl := encState_length S
    have hc := X.cdb _ hb (by omega)
    exact X.ret _ _ (by omega) (same_end (X.code _) (by rw [hc.size]; omega)
      (Helper.helper_raw (oE (hf _)) (oE_H _ _) S (fun i _ => hS i) (cd_of (E := hf _) hc) (hc.size.trans hl) 0 []))
  lanes S _ i := keccakF_lt S i
  cdz := hcdz

end MLDSA.KS.H4.VL65
