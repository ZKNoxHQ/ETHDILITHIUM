/- SPDX-License-Identifier: MIT
   The calls of DFS44G3H to itself: MARK and a challenge give SHAKE256, the 800 bytes of a state give its permutation
   The code of these routes is that of DFS44G3, 91 bytes further: the certificates of
   H4.V44G3Sh and H4.V44G3Rw match the runs. -/
import H4.SimF
import H4.V44G3Sh
import H4.V44G3Rw

import L16i.Shake
import L4e.World
import H4.F44G3
set_option autoImplicit false

set_option linter.deprecated false
set_option linter.unusedSimpArgs false
set_option maxRecDepth 200000

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4 MLDSA.KS.H4.Sim
open MLDSA.KS.Host (keccakF keccakF_lt encState encState_length encState_lt shakeK PermEnv)
open MLDSA.KS.Q (wordBytes cdOfL runCode)
open L16d.H (MARK)

def wSo : List Ev := [.wr 83 [.c 64, .c 128], .pu 54 [], .pu 20 [.v 5, .c 130], .jz (.v 6) true, .pu 54 [], .pu 3 [.v 7, .c 864], .pu 22 [.c 115792089237316195423570985008687907853269984665640564039457584007913129639679, .v 8], .pu 21 [.v 9], .jz (.v 10) true]

theorem wSo_ok : walk I0 1441 2000 1135 [.c 4207830276, .v 0] 5 [true, true] =
    some (wSo, 1441, [.c 6277101735386680763495507056286727952657427581105975853055, .c 115792089237316195411016781537914546324917841085383354280326123904121524191231, .c 115792089237316195417293883273301227089093912875511959159873407211943617363966, .c 115792089237316195417293883273301227089434195242432897623355228563449095127040, .c 1766820105243087041267848467410591083712559083657179364930612997358944255, .c 6277101735386680764176071790128604879584176795969512275969, .c 115341536360906404779899502576747487978354537254490211650198994186870666100480, .c 6277101735386680763495507056286727952638980837032266301440, .c 73786976294838206468, .c 4207830276, .v 0]) := by decide +kernel

def wSn : List Ev := [.pu 48 [], .pu 20 [.v 5, .v 0], .jz (.v 6) false, .pu 53 [.c 0], .pu 28 [.c 224, .v 7], .pu 20 [.c 4207830273, .v 8], .jz (.v 9) true, .pu 20 [.c 4207830276, .v 8], .jz (.v 10) false, .wr 83 [.c 64, .c 128], .pu 54 [], .pu 20 [.v 11, .c 130], .jz (.v 12) true, .pu 54 [], .pu 3 [.v 13, .c 864], .pu 22 [.c 115792089237316195423570985008687907853269984665640564039457584007913129639679, .v 14], .pu 21 [.v 15], .jz (.v 16) true]

theorem wSn_ok : walk I1 1532 2000 0 [] 5 [false, true, false, true, true] =
    some (wSn, 1532, [.c 6277101735386680763495507056286727952657427581105975853055, .c 115792089237316195411016781537914546324917841085383354280326123904121524191231, .c 115792089237316195417293883273301227089093912875511959159873407211943617363966, .c 115792089237316195417293883273301227089434195242432897623355228563449095127040, .c 1766820105243087041267848467410591083712559083657179364930612997358944255, .c 6277101735386680764176071790128604879584176795969512275969, .c 115341536360906404779899502576747487978354537254490211650198994186870666100480, .c 6277101735386680763495507056286727952638980837032266301440, .c 73786976294838206468, .v 8, .v 0]) := by decide +kernel

def wRn : List Ev := [.pu 48 [], .pu 20 [.v 5, .v 0], .jz (.v 6) false, .pu 53 [.c 0], .pu 28 [.c 224, .v 7], .pu 20 [.c 4207830273, .v 8], .jz (.v 9) true, .pu 20 [.c 4207830276, .v 8], .jz (.v 10) true, .pu 17 [.c 256, .v 8], .jz (.v 11) false, .pu 54 [], .pu 20 [.c 800, .v 12], .jz (.v 13) false]

theorem wRn_ok : walk I1 952 2000 0 [] 5 [false, true, true, false, false] =
    some (wRn, 952, [.v 12, .v 0]) := by decide +kernel


/-- The frames of the calls of the contract to itself: `cal K` runs the runtime of DFS44G3H on the calldata K, and the
    call returns the bytes that this frame returns. -/
structure SelfRun (F : Nat → Nat) (E : Env3) (cal : List Nat → Env3) : Prop where
  cd : ∀ K, (cal K).toEnv.cd = cdOfL K
  size : ∀ K, (cal K).cdsize = K.length
  ok : ∀ K, I1.Ok F (cal K)
  lt : ∀ K p, (cal K).toEnv.code p < 256
  self : ∀ K, (cal K).self = F 0
  ret : ∀ K B m' b', Reach4 (cal K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), b') →
    E.toEnv.call (F 0) K = some B ∧ ∀ v ∈ B, v < 256

theorem SelfRun.selfH {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (X : SelfRun F E cal) (h : F 3 = F 0) : SelfH F E cal where
  cd := X.cd
  size := X.size
  ok := X.ok
  lt := X.lt
  self := X.self
  ret K B m' hr := by
    obtain ⟨b', r⟩ := reach4_of_reach3 _ _ _ [] hr (by intro h; cases h)
    rw [h]; exact X.ret K B m' b' r

/-- The frame E with the code of DFS44G3. -/
abbrev rE (F : Nat → Nat) (E : Env3) : Env3 := withCode E (mkCode I0 F) E.toEnv.call

theorem rE_ok (F : Nat → Nat) (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) : I0.Ok F (rE F E) :=
  mkCode_ok I0 F (by decide +kernel) (fun e he => by
    have : ∀ e ∈ I0.im, e.2 < 5 := by decide
    exact hF _ (this e he)) _ rfl fun _ _ => rfl

theorem rE_H {F : Nat → Nat} {E : Env3} (h : I0.Ok F (rE F E)) (l : List Nat) : Helper.GS.HCode (rE F E) l := ⟨fun p h1 h2 => by
  have h1 : 861 ≤ p := h1
  have h2 : p < 861 + 17451 := h2
  rw [h.code p (I0.has_mono 861 (861 + 17451) p (p + 1) (by decide +kernel) h1 h2)]
  exact natCode_seg I0.N I0.n 861 17451 Helper.GS.gN p (by decide +kernel) h1 h2 (by decide +kernel), fun _ _ => rfl⟩

theorem rV {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h : I1.Ok F E) (G : Gl) (h0 : G.I0 = I0) (h2 : G.I1 = I1)
    (hn : 5 ≤ G.nf) : Env2 G F (rE F E) E :=
  { same := same_withCode E _ _, i0 := h0 ▸ rE_ok F hF E, i1 := h2 ▸ h, n0 := by rw [h0]; exact hn, n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

section
variable {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h : I1.Ok F E) (hs : E.self = F 0)
include h hs

theorem goS (hm : wshr 224 (cdword E.toEnv.cd 0) = 0xface6504) (hz : E.cdsize = 64 ∨ E.cdsize = 80 ∨ E.cdsize = 96)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, [], mem, rds⟩ buf ⟨1532, vals F Sh.st.s0 ++ [], writeMem mem 64 [128], rds⟩ buf := by
  obtain ⟨ρ, m, r, b, ⟨⟨e8, e⟩, rfl, rfl, rfl⟩, h⟩ := walk_run (T := []) (Q := fun ρ m r b => (ρ 8 = 0xface6504 ∧ ρ 0 = F 0) ∧ m = writeMem mem 64 [128] ∧ r = rds ∧ b = buf)
      h _ _ _ _ _ _ _ _ wSn_ok (Nat.le_refl 5) nofun F mem rds buf (fun _ _ => rfl) (by
    rcases hz with hz | hz | hz <;> play [wSn, hz, hs, hm] <;> decide)
  simp only [vals, List.map_cons, List.map_nil, Sl.val, e8, e] at h
  exact h

theorem goR (hm : wshr 224 (cdword E.toEnv.cd 0) < 256) (hz : E.cdsize = 800) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, [], mem, rds⟩ buf ⟨952, [800, F 0], mem, rds⟩ buf := by
  have n1 : ¬ (0xface6501 = wshr 224 (cdword E.toEnv.cd 0)) := fun h => by rw [← h] at hm; exact absurd hm (by decide)
  have n4 : ¬ (0xface6504 = wshr 224 (cdword E.toEnv.cd 0)) := fun h => by rw [← h] at hm; exact absurd hm (by decide)
  obtain ⟨ρ, m, r, b, ⟨e, rfl, rfl, rfl⟩, h⟩ := walk_run (T := []) (Q := fun ρ m r b => vals ρ [.v 12, .v 0] = [800, F 0] ∧ m = mem ∧ r = rds ∧ b = buf)
      h _ _ _ _ _ _ _ _ wRn_ok (Nat.le_refl 5) nofun F mem rds buf (fun _ _ => rfl) (by play [wRn, hz, hs, n1, n4, hm])
  rw [e] at h
  exact h

end

theorem oldS {F : Nat → Nat} {E : Env3} (h : I0.Ok F E) (hz : E.cdsize = 64 ∨ E.cdsize = 80 ∨ E.cdsize = 96)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨1135, [0xface6504, F 0], mem, rds⟩ buf ⟨1441, vals F Sh.st.s0 ++ [], writeMem mem 64 [128], rds⟩ buf := by
  obtain ⟨ρ, m, r, b, ⟨e, rfl, rfl, rfl⟩, h⟩ := walk_run (T := []) (Q := fun ρ m r b => ρ 0 = F 0 ∧ m = writeMem mem 64 [128] ∧ r = rds ∧ b = buf)
      h _ _ _ _ _ _ _ _ wSo_ok (Nat.le_refl 5) (bdB_iff (by decide)) F mem rds buf (fun _ _ => rfl) (by
    rcases hz with hz | hz | hz <;> play [wSo, hz] <;> decide)
  simp only [vals, List.map_cons, List.map_nil, Sl.val, e] at h
  exact h

variable {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} {cal : List Nat → Env3} (X : SelfRun F E cal)
include hF X

/-- MARK and the 32, 48 or 64 bytes of a challenge: SHAKE256. -/
theorem self_shake (I : List Nat) (hl : I.length = 32 ∨ I.length = 48 ∨ I.length = 64) :
    E.toEnv.call (F 0) (wordBytes MARK ++ I) = some (MLDSA.KS.Host.M.shakeM I) := by
  have hw : (wordBytes MARK).length = 32 := by simp [wordBytes]
  have hz : (cal (wordBytes MARK ++ I)).cdsize = I.length + 32 := by rw [X.size, List.length_append, hw]; omega
  have hc := X.cd (wordBytes MARK ++ I)
  have ho := rE_ok F hF (cal (wordBytes MARK ++ I))
  have hz2 : (cal (wordBytes MARK ++ I)).cdsize = 64 ∨ (cal (wordBytes MARK ++ I)).cdsize = 80 ∨ (cal (wordBytes MARK ++ I)).cdsize = 96 := by omega
  have old := Helper.GS.helper_shake_all (rE F (cal (wordBytes MARK ++ I))) (rE_H ho _) (I.map (· % 256)) (MLDSA.KS.Helper.map_mod_bytes I)
    (by rw [List.length_map]; omega) (by show (cal _).toEnv.cd = _; rw [hc]; exact Helper.GS.cdOfL_mI_mod I) (by rw [List.length_map]; exact hz) 0xface6504 (F 0) (by decide)
    (hF 0 (by decide)) 0 []
  have H := sim_through (rV hF (X.ok _) Sh.G rfl rfl (by decide)) Sh.ok Sh.ex_ok (T0 := []) (T1 := []) Sh.okst rfl
    (S0 := ⟨1441, vals F Sh.st.s0 ++ [], writeMem (fun _ => 0) 64 [128], 0⟩)
    (S1 := ⟨1532, vals F Sh.st.s0 ++ [], writeMem (fun _ => 0) 64 [128], 0⟩) (b0 := []) (b1 := [])
    ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, nofun⟩ ⟨_, Or.inl rfl⟩
    (oldS ho hz2 _ _ _) old
  obtain ⟨m1, h1⟩ := goS (X.ok _) (X.self _) (by rw [hc]; exact MLDSA.KS.L4d.selector_mark I) (by omega) (fun _ => 0) 0 [] 0
  obtain ⟨m2, b2, h2⟩ := H m1
  exact (X.ret _ _ m2 b2 (reach4_trans h1 h2)).1

/-- The 800 bytes of a state: its permutation. -/
theorem self_perm (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : PermEnv E (F 0) keccakF where
  perm S hS := by
    have hz : (cal (encState S)).cdsize = 800 := by rw [X.size, encState_length]
    have hc := X.cd (encState S)
    have ho := rE_ok F hF (cal (encState S))
    obtain ⟨m0, b0, old⟩ := Helper.GS.helper_raw (rE F (cal (encState S))) (rE_H ho _) S (fun i _ => hS i) hc hz 800 (F 0) (by decide)
      (hF 0 (by decide)) 0 [] 0
    have H := sim_fin (rV hF (X.ok _) Rw.G rfl rfl (by decide)) Rw.ok Rw.ex_ok (T0 := []) (T1 := []) Rw.okst rfl
      (S0 := ⟨861, [800, F 0], fun _ => 0, 0⟩) (S1 := ⟨952, [800, F 0], fun _ => 0, 0⟩) (b0 := []) (b1 := [])
      ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, nofun⟩ ⟨_, Or.inl rfl⟩ old
    obtain ⟨m1, h1⟩ := goR (X.ok _) (X.self _) (by rw [hc]; exact MLDSA.KS.L4e.selector_encState S (hS 0)) hz (fun _ => 0) 0 [] 0
    obtain ⟨m2, b2, h2⟩ := H m1
    exact (X.ret _ _ m2 b2 (reach4_trans h1 h2)).1
  lanes S _ i := keccakF_lt S i
  cdz := hcdz

end MLDSA.KS.H4.V44G3
