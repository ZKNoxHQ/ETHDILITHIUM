/- SPDX-License-Identifier: MIT
   The runtime returned by the constructor (`rtOut`, Deploy.lean) holds the code regions that the host
   theorems of formal 2.12.1 assume (`HostCode`, `RecCode`, the glue): checked by the kernel against the
   generated pieces of Host/Code.lean, Rec/Code.lean and Q/GlueData.lean. -/
import MLDSA.KS.Deploy.Deploy
import MLDSA.KS.Host.Code
import MLDSA.KS.Rec.Code
import MLDSA.KS.Q.GlueData
import MLDSA.KS.Host.Model

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2

/-- The bytes [base, base + L.length) of the runtime image are L and hold no immutable. -/
def rtHas (base : Nat) (L : List Nat) : Bool :=
  (List.range L.length).all fun i => decide (base + i < 24438) && (patchAt (base + i)).isNone &&
    nthB 24438 rtNat (base + i) == L.getD i 0

theorem rtOut_getD (h s hs T p : Nat) (hp : p < 24438) : (rtOut h s hs T).getD p 0 = rtVal h s hs T p := by
  unfold rtOut
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
  rfl

theorem codeAt_rt (h s hs T base : Nat) (L : List Nat) (hL : rtHas base L = true) (code : Nat → Nat)
    (hc : ∀ p, code p = (rtOut h s hs T).getD p 0) : CodeAt code base L := by
  intro i hi
  have := List.all_eq_true.mp hL i (List.mem_range.mpr hi)
  simp only [Bool.and_eq_true, decide_eq_true_eq, Option.isNone_iff_eq_none, beq_iff_eq] at this
  obtain ⟨⟨h1, h2⟩, h3⟩ := this
  rw [hc, rtOut_getD _ _ _ _ _ h1]
  unfold rtVal
  rw [h2]
  exact h3

theorem rt_hA : rtHas 33 Host.hA = true := by decide +kernel

theorem rt_hB : rtHas 699 Host.hB = true := by decide +kernel

theorem rt_hC : rtHas 826 Host.hC = true := by decide +kernel

theorem rt_hD : rtHas 860 Host.hD = true := by decide +kernel

theorem rt_hE : rtHas 21557 Host.hE = true := by decide +kernel

theorem rt_hF : rtHas 22029 Host.hF = true := by decide +kernel

theorem rt_hG : rtHas 22951 Host.hG = true := by decide +kernel

theorem rt_hH : rtHas 283 Host.hH = true := by decide +kernel

theorem rt_hI : rtHas 481 Host.hI = true := by decide +kernel

theorem rt_hJ : rtHas 515 Host.hJ = true := by decide +kernel

theorem rt_hK : rtHas 85 Host.hK = true := by decide +kernel

theorem rt_hL : rtHas 185 Host.hL = true := by decide +kernel

theorem rt_hM : rtHas 593 Host.hM = true := by decide +kernel

theorem rt_hN : rtHas 22086 Host.hN = true := by decide +kernel

theorem rt_hO : rtHas 22915 Host.hO = true := by decide +kernel

theorem rt_hP : rtHas 22998 Host.hP = true := by decide +kernel

theorem rt_hQ : rtHas 24048 Host.hQ = true := by decide +kernel

theorem rt_hR : rtHas 22409 Host.hR = true := by decide +kernel

theorem rt_hS : rtHas 23490 Host.hS = true := by decide +kernel

theorem rt_recA : rtHas 22241 Rec.recA = true := by decide +kernel

theorem rt_recT : rtHas 22384 Rec.recT = true := by decide +kernel

theorem rt_recB : rtHas 22435 Rec.recB = true := by decide +kernel

theorem rt_recC : rtHas 23082 Rec.recC = true := by decide +kernel

theorem rt_glue : rtHas 13182 Q.glueBX = true := by decide +kernel

/-- **The code regions of the deployed runtime.** A code function equal to the runtime that the
    constructor returns holds every region of `HostCode` and `RecCode` (all but the PUSH32 immutables and
    the jump destinations) and the glue. -/
theorem deployed_regions (h s hs T : Nat) (code : Nat → Nat) (hc : ∀ p, code p = (rtOut h s hs T).getD p 0) :
    CodeAt code 33 Host.hA ∧
    CodeAt code 699 Host.hB ∧
    CodeAt code 826 Host.hC ∧
    CodeAt code 860 Host.hD ∧
    CodeAt code 21557 Host.hE ∧
    CodeAt code 22029 Host.hF ∧
    CodeAt code 22951 Host.hG ∧
    CodeAt code 283 Host.hH ∧
    CodeAt code 481 Host.hI ∧
    CodeAt code 515 Host.hJ ∧
    CodeAt code 85 Host.hK ∧
    CodeAt code 185 Host.hL ∧
    CodeAt code 593 Host.hM ∧
    CodeAt code 22086 Host.hN ∧
    CodeAt code 22915 Host.hO ∧
    CodeAt code 22998 Host.hP ∧
    CodeAt code 24048 Host.hQ ∧
    CodeAt code 22409 Host.hR ∧
    CodeAt code 23490 Host.hS ∧
    CodeAt code 22241 Rec.recA ∧
    CodeAt code 22384 Rec.recT ∧
    CodeAt code 22435 Rec.recB ∧
    CodeAt code 23082 Rec.recC ∧
    CodeAt code 13182 Q.glueBX :=
  ⟨codeAt_rt h s hs T _ _ rt_hA code hc,
   codeAt_rt h s hs T _ _ rt_hB code hc,
   codeAt_rt h s hs T _ _ rt_hC code hc,
   codeAt_rt h s hs T _ _ rt_hD code hc,
   codeAt_rt h s hs T _ _ rt_hE code hc,
   codeAt_rt h s hs T _ _ rt_hF code hc,
   codeAt_rt h s hs T _ _ rt_hG code hc,
   codeAt_rt h s hs T _ _ rt_hH code hc,
   codeAt_rt h s hs T _ _ rt_hI code hc,
   codeAt_rt h s hs T _ _ rt_hJ code hc,
   codeAt_rt h s hs T _ _ rt_hK code hc,
   codeAt_rt h s hs T _ _ rt_hL code hc,
   codeAt_rt h s hs T _ _ rt_hM code hc,
   codeAt_rt h s hs T _ _ rt_hN code hc,
   codeAt_rt h s hs T _ _ rt_hO code hc,
   codeAt_rt h s hs T _ _ rt_hP code hc,
   codeAt_rt h s hs T _ _ rt_hQ code hc,
   codeAt_rt h s hs T _ _ rt_hR code hc,
   codeAt_rt h s hs T _ _ rt_hS code hc,
   codeAt_rt h s hs T _ _ rt_recA code hc,
   codeAt_rt h s hs T _ _ rt_recT code hc,
   codeAt_rt h s hs T _ _ rt_recB code hc,
   codeAt_rt h s hs T _ _ rt_recC code hc,
   codeAt_rt h s hs T _ _ rt_glue code hc⟩


theorem be_length (w v : Nat) : (be w v).length = w := by
  induction w generalizing v with
  | zero => rfl
  | succ w ih => simp only [be, List.length_append, ih]; rfl

theorem be_getD (w v i : Nat) (hi : i < w) : ((be w v).map UInt8.toNat).getD i 0 = v / 256 ^ (w - 1 - i) % 256 := by
  induction w generalizing v with
  | zero => omega
  | succ w ih =>
    simp only [be, List.map_append, List.map_cons, List.map_nil]
    have hl : ((be w (v / 256)).map UInt8.toNat).length = w := by rw [List.length_map, be_length]
    by_cases h : i < w
    · rw [Host.getD_append_l _ _ _ _ (by rw [hl]; exact h), ih (v / 256) h, Nat.div_div_eq_div_mul,
        ← Nat.pow_succ']
      congr 3; omega
    · have : i = w := by omega
      subst this
      rw [Host.getD_append_r _ _ _ _ (by rw [hl]; exact Nat.le_refl _), hl, Nat.sub_self]
      show (UInt8.ofNat (v % 256)).toNat = _
      rw [u8, show i + 1 - 1 - i = 0 by omega, Nat.pow_zero, Nat.div_one, Nat.mod_mod]

theorem rtVal_patch (h s hs T p k : Nat) (e : E) (hp : patchAt (p + 1 + k) = some (p + 1, e)) :
    rtVal h s hs T (p + 1 + k) = pval h s hs T e / 256 ^ (31 - k) % 256 := by
  unfold rtVal
  rw [hp]
  simp only [show p + 1 + k - (p + 1) = k by omega]

/-- The PUSH32 at p whose operand is the immutable e. -/
def rtPush (p : Nat) (e : E) : Bool :=
  decide (p + 33 ≤ 24438) && rtHas p [0x7f] && (List.range 32).all fun k => patchAt (p + 1 + k) == some (p + 1, e)

theorem codeAt_push (h s hs T p : Nat) (e : E) (hP : rtPush p e = true) (hv : pval h s hs T e < 2 ^ 256)
    (code : Nat → Nat) (hc : ∀ q, code q = (rtOut h s hs T).getD q 0) :
    CodeAt code p ((assemble [Op.push 32 (pval h s hs T e)]).map UInt8.toNat) := by
  simp only [rtPush, Bool.and_eq_true] at hP
  have h7 := codeAt_rt h s hs T p _ hP.1.2 code hc
  have hasm : (assemble [Op.push 32 (pval h s hs T e)]).map UInt8.toNat =
      0x7f :: (be 32 (pval h s hs T e)).map UInt8.toNat := by
    simp only [assemble, List.flatMap_cons, List.flatMap_nil, List.append_nil, enc, List.map_cons, u8]
  rw [hasm]
  intro i hi
  cases i with
  | zero =>
    rw [List.getD_cons_zero]
    have := h7 0 (by decide)
    rw [this]
    rfl
  | succ k =>
    have hk : k < 32 := by
      have : ((be 32 (pval h s hs T e)).map UInt8.toNat).length = 32 := by rw [List.length_map, be_length]
      simp only [List.length_cons, this] at hi; omega
    have hpk := List.all_eq_true.mp hP.2 k (List.mem_range.mpr hk)
    rw [beq_iff_eq] at hpk
    rw [List.getD_cons_succ, be_getD 32 _ k hk, hc, show p + (k + 1) = p + 1 + k by omega,
      rtOut_getD _ _ _ _ _ (by have := hP.1.1; simp only [decide_eq_true_eq] at this; omega),
      rtVal_patch h s hs T p k e hpk]
theorem rt_push0 : rtPush 0 .self = true := by decide +kernel
theorem rt_push152 : rtPush 152 .arg = true := by decide +kernel
theorem rt_push448 : rtPush 448 .arg = true := by decide +kernel
theorem rt_push482 : rtPush 482 (.xh .arg) = true := by decide +kernel
theorem rt_push793 : rtPush 793 .arg = true := by decide +kernel
theorem rt_push827 : rtPush 827 (.xh .arg) = true := by decide +kernel
theorem rt_push21963 : rtPush 21963 .arg = true := by decide +kernel
theorem rt_push21996 : rtPush 21996 .self = true := by decide +kernel
theorem rt_push22351 : rtPush 22351 (.var 0) = true := by decide +kernel


end MLDSA.KS.Deploy
