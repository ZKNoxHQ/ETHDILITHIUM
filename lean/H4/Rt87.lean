/- SPDX-License-Identifier: MIT
   Derived from L14b/RtCode87.lean.
   The code hypotheses of the proof of DFQ87X2 (host, challenge stage, tail) for a frame that runs the image
   I0s (the runtime without its tail, for the host) or I0 (for the tail), and those of the kernels, in the frames of the calls of DFQ87X2H to itself: the kernels are at the same
   place in the two contracts. -/
import H4.Glue
import H4.Kern
import H4.V87X2
import L14b.RtCode87
import L14c.H87XCode
set_option autoImplicit false

set_option linter.deprecated false
set_option maxRecDepth 100000

namespace MLDSA.KS.H4.V87X2
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.H4.Sim
open MLDSA.KS.H87
open MLDSA.KS.Q (cdOfL)
open L14b (codeAt_append push32_len dispX87_bytes)

theorem jdI {I : Img} {F : Nat → Nat} {E : Env3} (h : I.Ok F E) (L : List Nat) (hL : L.all I.jd = true) :
    ∀ d ∈ L, E.toEnv.jd d = true := fun d hd => h.jd d (List.all_eq_true.mp hL d hd)

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0s.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
include h0

include hb in
/-- The host of DFQ87X2, without its tail. -/
theorem hostCode (h1 : F 0 < 2 ^ 256) (h2 : F 1 < 2 ^ 256) (h3 : F 2 < 2 ^ 256) (h4 : F 3 < 2 ^ 256) (h5 : F 4 < 2 ^ 256) :
    HostCode87 E (F 0) (F 1) (F 2) (F 3) (F 4) where
  implLt := h1
  helperLt := h2
  hashLt := h3
  fwLt := h4
  tLt := h5
  i0 := push_img h0 hb 0 0 (by decide)
  i152 := push_img h0 hb 152 1 (by decide)
  i448 := push_img h0 hb 448 2 (by decide)
  i481 := push_img h0 hb 481 1 (by decide)
  i766 := push_img h0 hb 766 2 (by decide)
  i799 := push_img h0 hb 799 1 (by decide)
  i22021 := push_img h0 hb 22021 1 (by decide)
  i22054 := push_img h0 hb 22054 3 (by decide)
  i22420 := push_img h0 hb 22420 4 (by decide)
  a := codeAt_img h0 33 hA (by decide +kernel)
  b := codeAt_img h0 672 hB (by decide +kernel)
  c := codeAt_img h0 832 hC (by decide +kernel)
  d := codeAt_img h0 833 hD (by decide +kernel)
  e := codeAt_img h0 21542 hE (by decide +kernel)
  f := codeAt_img h0 22087 hF (by decide +kernel)
  s := codeAt_img h0 22310 hS (by decide +kernel)
  t := codeAt_img h0 22453 hT (by decide +kernel)
  u := codeAt_img h0 22504 hU (by decide +kernel)
  o := codeAt_img h0 22977 hO (by decide +kernel)
  l := codeAt_img h0 23108 hL (by decide +kernel)
  jd := jdI h0 hostJD (by decide +kernel)
  jtail := h0.jd 15507 (by decide +kernel)

/-- The regions of the host for the refill and the long transcripts. -/
theorem hostCodeX : HostCode87X E where
  k := codeAt_img h0 85 hK (by decide +kernel)
  v := codeAt_img h0 185 hV (by decide +kernel)
  h := codeAt_img h0 283 hH (by decide +kernel)
  i := codeAt_img h0 514 hI (by decide +kernel)
  j := codeAt_img h0 515 hJ (by decide +kernel)
  m := codeAt_img h0 593 hM (by decide +kernel)
  n := codeAt_img h0 22155 hN (by decide +kernel)
  r := codeAt_img h0 22478 hR (by decide +kernel)
  p := codeAt_img h0 22941 hP (by decide +kernel)
  g := codeAt_img h0 23024 hG (by decide +kernel)
  w := codeAt_img h0 23516 hW (by decide +kernel)
  q := codeAt_img h0 24074 hQ (by decide +kernel)
  jd := jdI h0 hostJDX (by decide +kernel)

end

section
variable {F : Nat → Nat} {E : Env3} (h0 : I0.Ok F E)
include h0

theorem glue : CodeAt E.toEnv.code 15507 MLDSA.KS.L5d.glueB87 := codeAt_img h0 15507 _ (by decide +kernel)

theorem inv : CodeAt E.toEnv.code 16187 (MLDSA.KS.L5d.invCode87 MLDSA.KS.L5d.ZS87) := by
  rw [L5d.invCode87_deployed]
  exact codeAt_img h0 16187 _ (by decide +kernel)

theorem gjd : ∀ t ∈ L5d.jd87, E.toEnv.jd t = true := jdI h0 _ (by decide +kernel)

end

/-- The jump destinations of the kernels. -/
def KJ0 : List Nat := [1009, 4830, 11003, 11012, 11041, 12174, 12514, 12685, 12693, 12701, 12709, 12717, 12725, 12733, 12741, 12749, 12757, 12765, 12773, 12781, 12789, 12797, 12805, 12813, 12821, 12829, 12837, 12845, 12853, 12861, 12869, 12877, 12885, 12893, 12901, 12909, 12917, 12925, 12933, 12976, 12984, 12992, 13000, 13008, 13016, 13024, 13032, 13040, 13048, 13056, 13064, 13072, 13080, 13088, 13096, 13104, 13112, 13120, 13128, 13136, 13144, 13152, 13160, 13168, 13176, 13184, 13192, 13200, 13208, 13216, 13224, 13267, 13275, 13283, 13291, 13299, 13307, 13315, 13323, 13331, 13339, 13347, 13355, 13363, 13371, 13379, 13387, 13395, 13403, 13411, 13419, 13427, 13435, 13443, 13451, 13459, 13467, 13475, 13483, 13491, 13499, 13507, 13515, 13558, 13566, 13574, 13582, 13590, 13598, 13606, 13614, 13622, 13630, 13638, 13646, 13654, 13662, 13670, 13678, 13686, 13694, 13702, 13710, 13718, 13726, 13734, 13742, 13750, 13758, 13766, 13774, 13782, 13790, 13798, 13806, 13849, 13857, 13865, 13873, 13881, 13889, 13897, 13905, 13913, 13921, 13929, 13937, 13945, 13953, 13961, 13969, 13977, 13985, 13993, 14001, 14009, 14017, 14025, 14033, 14041, 14049, 14057, 14065, 14073, 14081, 14089, 14097, 14140, 14148, 14156, 14164, 14172, 14180, 14188, 14196, 14204, 14212, 14220, 14228, 14236, 14244, 14252, 14260, 14268, 14276, 14284, 14292, 14300, 14308, 14316, 14324, 14332, 14340, 14348, 14356, 14364, 14372, 14380, 14388, 14431, 14439, 14447, 14455, 14463, 14471, 14479, 14487, 14495, 14503, 14511, 14519, 14527, 14535, 14543, 14551, 14559, 14567, 14575, 14583, 14591, 14599, 14607, 14615, 14623, 14631, 14639, 14647, 14655, 14663, 14671, 14679, 14722, 14730, 14738, 14746, 14754, 14762, 14770, 14778, 14786, 14794, 14802, 14810, 14818, 14826, 14834, 14842, 14850, 14858, 14866, 14874, 14882, 14890, 14898, 14906, 14914, 14922, 14930, 14938, 14946, 14954, 14962, 14970, 14977, 15000, 15018, 15036, 15054, 15072, 15090, 15108, 15126, 15133, 15165, 15173, 15181, 15189, 15197, 15205, 15213, 15221, 15229, 15237, 15245, 15253, 15261, 15269, 15277, 15285, 15293, 15301, 15309, 15317, 15325, 15333, 15341, 15349, 15357, 15365, 15373, 15381, 15389, 15397, 15405, 15413, 15416, 15427, 15442, 15479, 15488, 15498]

def KJ : List Nat := 989 :: KJ0

/-- The kernels in the image of DFQ87X2. -/
def IK : Img := { N := I0.N, n := I0.n, win := [(33, 39), (989, 15507)], J := KJ, any := false, im := [(0, 0)], nf := 5 }

/-- The frame of a call of DFQ87X2H to itself, seen as a frame of the kernels of DFQ87X2. -/
abbrev oldK (G : Env3) : Env3 := oldKern G 989 0x54 0x26 KJ0

theorem ik_ok {F : Nat → Nat} {G : Env3} (h : I1.Ok F G) : IK.Ok F (oldK G) := by
  have w1 : winEq I0 I1 33 39 = true := by decide +kernel
  have w2 : winEq I0 I1 989 1006 = true := by decide +kernel
  have w3 : winEq I0 I1 1008 15507 = true := by decide +kernel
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
    · subst e1; exact (show natCode I0.N I0.n 1006 = 0x54 by decide +kernel).symm
    by_cases e2 : p = 1007
    · subst e2; exact (show natCode I0.N I0.n 1007 = 0x26 by decide +kernel).symm
    rcases hp with hp | hp
    · exact hc 33 39 (by decide) w1 p hp.1 (by omega) (by omega) e1 e2
    · by_cases h3 : p < 1006
      · exact hc 989 1006 (by decide) w2 p hp.1 h3 (by omega) e1 e2
      · exact hc 1008 15507 (by decide) w3 p (by omega) (by omega) (by omega) e1 e2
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

/-- The forward kernel of DFQ87X2 in a frame of a call of the contract to itself. -/
theorem kernelCode {F : Nat → Nat} {E : Env3} (h1 : IK.Ok F E) (hb : ∀ p, E.toEnv.code p < 256)
    (hself : E.self = F 0) (hsl : F 0 < 2 ^ 256) : KernelCode87 E where
  disp :=
    { self := hself ▸ hsl
      head := by
        rw [dispX87_bytes, hself]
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
      sel := codeAt_img h1 989 L5g.sel87 (by decide +kernel)
      selD := h1.jd 989 (by decide +kernel)
      kerD := h1.jd 1009 (by decide +kernel) }
  kern :=
    { kernA := codeAt_img h1 1009 L5g.kern87A (by decide +kernel)
      body := codeAt_img h1 4831 MLDSA.KS.Fwd.bodyB (by decide +kernel)
      kernB := codeAt_img h1 11002 L5g.kern87B (by decide +kernel)
      jdOther := h1.jd 11012 (by decide +kernel)
      jdLift := h1.jd 12174 (by decide +kernel)
      jdBody := h1.jd 4830 (by decide +kernel) }
  rj := h1.jd 11003 (by decide +kernel)
  dj := h1.jd 11041 (by decide +kernel)
  hd := jdI h1 _ (by decide +kernel)

/-- The frames of the calls of the contract to itself: `cal K` runs the runtime of DFQ87X2H on the calldata K, and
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

/-- The kernels answer as those of DFQ87X2. -/
theorem selfCall {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (X : SelfH F E cal) (hsl : F 0 < 2 ^ 256) :
    SelfCall87 E (F 3) fun K => oldK (cal K) where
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
    refine X.ret K B m' ⟨n, kern_ret (cal K) 989 0x54 0x26 KJ0 (disp (X.ok K)) ?_ (by decide) (by decide) B n 0 m' _ rfl h⟩
    have : I1.jd 989 = true ∧ KJ0.all I1.jd = true := by decide +kernel
    intro d hd
    rcases hd with rfl | hd
    · exact (X.ok K).jd _ this.1
    · exact (X.ok K).jd _ (List.all_eq_true.mp this.2 d hd)

end MLDSA.KS.H4.V87X2
