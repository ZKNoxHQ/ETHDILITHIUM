/- SPDX-License-Identifier: MIT
   Derived from L5j/RtCode.lean.
   The code hypotheses of the proof of DFQ44X2 (host, challenge stage, tail) for a frame that runs the image
   I0, and those of the kernels, in the frames of the calls of DFQ44X2H to itself: the kernels are at the same
   place in the two contracts. -/
import H4.Glue
import H4.Kern
import H4.V44X2
import H4.W44
import L5j.RtCode
set_option autoImplicit false

set_option linter.deprecated false
set_option maxRecDepth 100000

namespace MLDSA.KS.H4.V44X2
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.H4.Sim
open MLDSA.KS.H44 (HostCode KernelCode44 hostJD hA hK hL hH hI hJ hM hB hC hD hE hT hF hN hO hG hP hR hS hQ)
open MLDSA.KS.R44 (RecCode44 recJD recA recT recB recC)
open MLDSA.KS.Q (cdOfL)
open L5j (codeAt_append push32_len dispX44_bytes)

theorem jdI {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (L : List Nat) (hL : L.all I.jd = true) :
    ∀ d ∈ L, E.toEnv.jd d = true := fun d hd => h.jd d (List.all_eq_true.mp hL d hd)

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
include h0

include hb in
/-- The host of DFQ44X2. -/
theorem hostCode (h1 : F 0 < 2 ^ 256) (h2 : F 1 < 2 ^ 256) (h3 : F 2 < 2 ^ 256) (h4 : F 3 < 2 ^ 256) :
    HostCode E (F 0) (F 1) (F 2) (F 3) where
  implLt := h1
  helperLt := h2
  hashLt := h3
  fwLt := h4
  i0 := push_img h0 hb 0 0 (by decide)
  i152 := push_img h0 hb 152 1 (by decide)
  i448 := push_img h0 hb 448 2 (by decide)
  i481 := push_img h0 hb 481 1 (by decide)
  i766 := push_img h0 hb 766 2 (by decide)
  i799 := push_img h0 hb 799 1 (by decide)
  i21751 := push_img h0 hb 21751 3 (by decide)
  i21785 := push_img h0 hb 21785 1 (by decide)
  a := codeAt_img h0 33 hA (by decide +kernel)
  k := codeAt_img h0 85 hK (by decide +kernel)
  l := codeAt_img h0 185 hL (by decide +kernel)
  h := codeAt_img h0 283 hH (by decide +kernel)
  i := codeAt_img h0 514 hI (by decide +kernel)
  j := codeAt_img h0 515 hJ (by decide +kernel)
  m := codeAt_img h0 593 hM (by decide +kernel)
  b := codeAt_img h0 672 hB (by decide +kernel)
  c := codeAt_img h0 832 hC (by decide +kernel)
  d := codeAt_img h0 833 hD (by decide +kernel)
  e := codeAt_img h0 21381 hE (by decide +kernel)
  t := codeAt_img h0 21784 hT (by decide +kernel)
  f := codeAt_img h0 21818 hF (by decide +kernel)
  n := codeAt_img h0 21885 hN (by decide +kernel)
  o := codeAt_img h0 22632 hO (by decide +kernel)
  g := codeAt_img h0 22668 hG (by decide +kernel)
  p := codeAt_img h0 22715 hP (by decide +kernel)
  r := codeAt_img h0 22197 hR (by decide +kernel)
  s := codeAt_img h0 23207 hS (by decide +kernel)
  q := codeAt_img h0 23765 hQ (by decide +kernel)
  jd := jdI h0 hostJD (by decide +kernel)
  jt := h0.jd 22040 (by decide +kernel)
  jk := h0.jd 22087 (by decide +kernel)

include hb in
/-- The challenge stage of DFQ44X2 in the deployed runtime, with the terminal kernel T. -/
theorem recCode : RecCode44 E (F 4) where
  a := codeAt_img h0 22040 recA (by decide +kernel)
  imm := push_img h0 hb 22146 4 (by decide)
  t := codeAt_img h0 22179 recT (by decide +kernel)
  b := codeAt_img h0 22223 recB (by decide +kernel)
  c := codeAt_img h0 22799 recC (by decide +kernel)
  jd := jdI h0 recJD (by decide +kernel)
  jt := h0.jd 13267 (by decide +kernel)

theorem glue : CodeAt E.toEnv.code 13267 MLDSA.KS.L5b.glueB44 := codeAt_img h0 13267 _ (by decide +kernel)

theorem inv : CodeAt E.toEnv.code 13636 (MLDSA.KS.L5b.invCode44 3328) := by
  rw [L5b.invCode44_deployed]
  exact codeAt_img h0 13636 _ (by decide +kernel)

theorem gjd : ∀ t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat), E.toEnv.jd t = true :=
  jdI h0 _ (by decide +kernel)

end

/-- The jump destinations of the kernels. -/
def KJ0 : List Nat := [1009, 5226, 11399, 11408, 11437, 12191, 12531, 12670, 12714, 12758, 12802, 12809, 12832, 12850, 12868, 12886, 12893, 12925, 12933, 12941, 12949, 12957, 12965, 12973, 12981, 12989, 12997, 13005, 13013, 13021, 13029, 13037, 13045, 13053, 13061, 13069, 13077, 13085, 13093, 13101, 13109, 13117, 13125, 13133, 13141, 13149, 13157, 13165, 13173, 13176, 13187, 13202, 13239, 13248, 13258]

def KJ : List Nat := 989 :: KJ0

/-- The kernels in the image of DFQ44X2. -/
def IK : Img := { N := I0.N, n := I0.n, win := [(33, 39), (989, 13267)], J := KJ, any := false, im := [(0, 0)], nf := 5 }

/-- The frame of a call of DFQ44X2H to itself, seen as a frame of the kernels of DFQ44X2. -/
abbrev oldK (G : Env3) : Env3 := oldKern G 989 0x53 0x85 KJ0

theorem ik_ok {F : Nat → Nat} {G : Env3} (h : I1.Ok F G) : IK.Ok F (oldK G) := by
  have w1 : winEq I0 I1 33 39 = true := by decide +kernel
  have w2 : winEq I0 I1 989 1006 = true := by decide +kernel
  have w3 : winEq I0 I1 1008 13267 = true := by decide +kernel
  have hc : ∀ a b, I1.has a b = true → winEq I0 I1 a b = true → ∀ p, a ≤ p → p < b → p ≠ 39 → p ≠ 1006 → p ≠ 1007 →
      (oldK G).toEnv.code p = natCode I0.N I0.n p := by
    intro a b h1 h2 p h3 h4 h5 h6 h7
    show oldCode _ _ _ _ _ = _
    rw [oldCode, if_neg h5, if_neg h6, if_neg h7, h.code p (I1.has_mono _ _ _ _ h1 h3 h4), winEq_sound h2 p h3 h4]
  refine ⟨?_, ?_, ?_⟩
  · intro p hp
    simp only [Img.has, IK, List.any_cons, List.any_nil, Bool.or_false, Bool.or_eq_true, Bool.and_eq_true, Nat.ble_eq] at hp
    show _ = natCode I0.N I0.n p
    by_cases e1 : p = 1006
    · subst e1; exact (show natCode I0.N I0.n 1006 = 0x53 by decide +kernel).symm
    by_cases e2 : p = 1007
    · subst e2; exact (show natCode I0.N I0.n 1007 = 0x85 by decide +kernel).symm
    rcases hp with hp | hp
    · exact hc 33 39 (by decide) w1 p hp.1 (by omega) (by omega) e1 e2
    · by_cases h3 : p < 1006
      · exact hc 989 1006 (by decide) w2 p hp.1 h3 (by omega) e1 e2
      · exact hc 1008 13267 (by decide) w3 p (by omega) (by omega) (by omega) e1 e2
  · intro d hd
    have : (IK.J.all fun d => Nat.beq d 989 || (Nat.ble 1009 d && KJ0.any (Nat.beq d))) = true := by decide +kernel
    have hd : KJ.any (Nat.beq d) = true := by simpa [Img.jd, IK] using hd
    obtain ⟨x, h1, h2⟩ := List.any_eq_true.mp hd
    rw [Nat.eq_of_beq_eq_true h2]
    exact List.all_eq_true.mp this x h1
  · intro e he
    obtain rfl := List.mem_singleton.mp he
    obtain ⟨a, b⟩ := h.imm (0, 0) (by decide)
    refine ⟨a, ?_⟩
    rw [← b]
    apply wordN_congr'
    intro i hi
    show oldCode _ _ _ _ _ = _
    rw [oldCode, if_neg (by omega), if_neg (by omega), if_neg (by omega)]

/-- The forward kernel of DFQ44X2 in a frame of a call of the contract to itself. -/
theorem kernelCode {F : Nat → Nat} {E : Env3} (h1 : IK.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
    (hself : E.self = F 0) (hsl : F 0 < 2 ^ 256) : KernelCode44 E where
  disp :=
    { self := hself ▸ hsl
      head := by
        rw [dispX44_bytes, hself]
        refine codeAt_append _ 0 _ _ (push_img h1 hb 0 0 (by decide)) ?_
        rw [push32_len]
        intro i hi
        have hi5 : i < 5 := by simp only [List.length_cons, List.length_nil] at hi; omega
        rw [Nat.zero_add, codeAt_img h1 33 [0x30, 0x14, 0x61, 0x03, 0xdd, 0x57] (by decide +kernel) i (show i < 6 by omega)]
        have e : ([0x30, 0x14, 0x61, 0x03, 0xdd, 0x57] : List Nat) = [0x30, 0x14, 0x61, 0x03, 0xdd] ++ [0x57] := rfl
        rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_left (show i < 5 from hi5),
          ← List.getD_eq_getElem?_getD]
      headJ := by
        have := codeAt_img h1 33 [0x30, 0x14, 0x61, 0x03, 0xdd, 0x57] (by decide +kernel) 5 (by decide)
        simpa using this
      sel := codeAt_img h1 989 L5c.sel44 (by decide +kernel)
      selD := h1.jd 989 (by decide +kernel)
      kerD := h1.jd 1009 (by decide +kernel) }
  kern :=
    { kernA := codeAt_img h1 1009 L5c.kern44A (by decide +kernel)
      body := codeAt_img h1 5227 MLDSA.KS.Fwd.bodyB (by decide +kernel)
      kernB := codeAt_img h1 11398 L5c.kern44B (by decide +kernel)
      jdOther := h1.jd 11408 (by decide +kernel)
      jdLift := h1.jd 12191 (by decide +kernel)
      jdBody := h1.jd 5226 (by decide +kernel) }
  rj := h1.jd 11399 (by decide +kernel)
  dj := h1.jd 11437 (by decide +kernel)
  hd := jdI h1 _ (by decide +kernel)

/-- The frames of the calls of the contract to itself: `cal K` runs the runtime of DFQ44X2H on the calldata K, and
    the call returns the bytes that this frame returns. -/
structure SelfH (F : Nat → Nat) (E : Env3) (cal : List Nat → Env3) : Prop where
  cd : ∀ K, (cal K).toEnv.cd = cdOfL K
  size : ∀ K, (cal K).cdsize = K.length
  ok : ∀ K, I1.Ok F (cal K)
  lt : ∀ K p, (cal K).toEnv.code p < 256
  self : ∀ K, (cal K).self = F 0
  ret : ∀ K B m', Reach3 (cal K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
    E.toEnv.call (F 3) K = some B ∧ ∀ v ∈ B, v < 256

theorem disp {F : Nat → Nat} {G : Env3} (h : I1.Ok F G) : DispH G.toEnv.code 989 := by
  constructor
  case h0 => exact (h.imm (0, 0) (by decide)).1
  case hp => decide
  all_goals (rw [h.code _ (by decide)]; decide +kernel)

/-- The kernels answer as those of DFQ44X2. -/
theorem selfCall {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (X : SelfH F E cal) (hsl : F 0 < 2 ^ 256) :
    MLDSA.KS.H44.SelfCall44 E (F 3) fun K => oldK (cal K) where
  cd := X.cd
  size := X.size
  code K := kernelCode (ik_ok (X.ok K)) (fun p => by
    show oldCode _ _ _ _ _ < _
    unfold oldCode
    split
    · decide
    split
    · decide
    split
    · decide
    · exact X.lt K p) (X.self K) hsl
  ret K B m' h := by
    obtain ⟨n, h⟩ := h
    refine X.ret K B m' ⟨n, kern_ret (cal K) 989 0x53 0x85 KJ0 (disp (X.ok K)) ?_ (by decide) (by decide) B n 0 m' _ rfl h⟩
    have : I1.jd 989 = true ∧ KJ0.all I1.jd = true := by decide +kernel
    intro d hd
    rcases hd with rfl | hd
    · exact (X.ok K).jd _ this.1
    · exact (X.ok K).jd _ (List.all_eq_true.mp this.2 d hd)

end MLDSA.KS.H4.V44X2
