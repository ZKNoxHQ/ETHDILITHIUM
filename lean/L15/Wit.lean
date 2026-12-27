/- SPDX-License-Identifier: MIT
   L15: the world of the non-vacuity witnesses of the X2 world headlines (generic part).

   `XF`: keccak answers `KJ` on the terminal kernel and `H0` on the helper's image (0 elsewhere); CREATE
   from 1 lands at 3, any other CREATE at 1. `w0F`: the helper's image at 2, nothing else. The creation
   transaction from 0 runs the init code at 1; its CREATE of `stub ++ img` runs the stub at 3
   (`createF`). `wOfO out W`: the world after it, with codes `out` at 1 and `W a` elsewhere, slot 0 of 1
   holding 4 (the key root of the L10/L5j/L14b witnesses). -/
import L15.Deploy
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm3
open MLDSA.KS.Deploy (Codes Ctx Returns codeOf FI start Res Halted grun_add grun_halted CreateOK)

open Classical in
/-- keccak and CREATE addresses of the witness. -/
noncomputable def XF (img : List Nat) (KJ : Nat) (hKJ : KJ < 2 ^ 256) (hI : List Nat) (H0 : Nat)
    (hH0 : H0 < 2 ^ 256) : Ext where
  kec l := if l = img then KJ else if l = hI then H0 else 0
  kecLt l := by
    show (if l = img then KJ else if l = hI then H0 else 0) < 2 ^ 256
    split
    · exact hKJ
    · split
      · exact hH0
      · exact Nat.two_pow_pos 256
  newAddr a _ := if a = 1 then 3 else 1
  newPos a _ := by show 0 < (if a = 1 then 3 else 1); split <;> decide
  newLt a _ := by show (if a = 1 then 3 else 1) < 2 ^ 160; split <;> decide

theorem XF_img (img : List Nat) (KJ : Nat) (hKJ : KJ < 2 ^ 256) (hI : List Nat) (H0 : Nat) (hH0 : H0 < 2 ^ 256) :
    (XF img KJ hKJ hI H0 hH0).kec img = KJ := if_pos rfl

theorem XF_hI (img : List Nat) (KJ : Nat) (hKJ : KJ < 2 ^ 256) (hI : List Nat) (H0 : Nat) (hH0 : H0 < 2 ^ 256)
    (hne : hI ≠ img) : (XF img KJ hKJ hI H0 hH0).kec hI = H0 := by
  show (if hI = img then KJ else if hI = hI then H0 else 0) = H0
  rw [if_neg hne, if_pos rfl]

/-- The world before the creation: the helper's image at 2. -/
def w0F (hI : List Nat) : World := fun a => if a = 2 then ⟨hI.map UInt8.ofNat, fun _ => 0⟩ else ⟨[], fun _ => 0⟩

theorem helperBytes (hI : List Nat) (h : ByteList hI) : codesOf (w0F hI) 2 = hI := by
  unfold codesOf w0F; rw [if_pos rfl]; exact map_toNat_ofNat hI h

theorem grun_ret_unique (C : Ctx) (n1 n2 : Nat) (a1 a2 : List Nat) (m1 m2 : List (Nat × List Nat))
    (h1 : Deploy.grun FI C n1 Deploy.start = .ret a1 m1) (h2 : Deploy.grun FI C n2 Deploy.start = .ret a2 m2) : a1 = a2 := by
  rcases Nat.le_total n1 n2 with h | h
  · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [grun_add, h1, grun_halted FI C d (.ret a1 m1) trivial] at h2
    injection h2
  · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [grun_add, h2, grun_halted FI C d (.ret a2 m2) trivial] at h1
    injection h1 with e
    exact e.symm

open Classical in
/-- CREATE from 1 of a code whose run returns c (in 7 steps, creating nothing) lands at 3 with code c. -/
theorem createF (X : Ext) (hX1 : ∀ I, X.newAddr 1 I = 3) (w : World) (h3 : (w 3).code = []) (I c : List Nat)
    (hrun : ∀ C' : Ctx, C'.code = codeOf I → Deploy.grun FI C' 7 Deploy.start = .ret c []) :
    createW X w 1024 1 0 I = some (3, c) := by
  have hx : ∃ c made, Returns (mkCtx X w (createW X w 1023) (X.newAddr 1 I) I 0) c made :=
    ⟨c, [], 7, hrun _ rfl⟩
  change (if (w (X.newAddr 1 I)).code ≠ [] ∨ X.newAddr 1 I = 1 then none
    else if h : ∃ c made, Returns (mkCtx X w (createW X w 1023) (X.newAddr 1 I) I 0) c made then
      some (X.newAddr 1 I, Classical.choose h) else none) = _
  rw [if_neg (by rw [hX1, h3]; simp), dif_pos hx]
  obtain ⟨made, n, hn⟩ := Classical.choose_spec hx
  rw [grun_ret_unique _ n 7 _ c _ [] hn (hrun _ rfl), hX1]

/-- The facts about the creation frame of the witness (the parts of L3/L5j/L14b's `CtorCtx`). -/
theorem ctxF (img : List Nat) (KJ : Nat) (hKJ : KJ < 2 ^ 256) (hI : List Nat) (H0 : Nat) (hH0 : H0 < 2 ^ 256)
    (hne : hI ≠ img) (hIne : hI ≠ []) (hb : ByteList hI) (init : List Nat) :
    let X := XF img KJ hKJ hI H0 hH0
    let C := ctxD X (w0F hI) 1 init 0
    C.code = codeOf init ∧ C.size = init.length ∧ C.self = 1 ∧ C.value = 0 ∧ (∀ a, C.codehash a < 2 ^ 256) ∧
      (∀ l, C.kec l < 2 ^ 256) ∧ C.codehash 2 = H0 ∧ C.kec img = KJ ∧ CreateOK C := by
  intro X C
  refine ⟨rfl, rfl, rfl, rfl, fun a => ?_, X.kecLt, ?_, XF_img img KJ hKJ hI H0 hH0, createOK_mk _ _ _ _ _ _⟩
  · show hashW X (w0F hI) a < 2 ^ 256
    unfold hashW; split
    · exact Nat.two_pow_pos 256
    · exact X.kecLt _
  · show hashW X (w0F hI) 2 = H0
    have h2 : ((w0F hI) 2).code ≠ [] := by
      unfold w0F; rw [if_pos rfl]; intro e; exact hIne (List.map_eq_nil_iff.1 e)
    unfold hashW
    rw [if_neg h2]
    rw [helperBytes hI hb]
    exact XF_hI img KJ hKJ hI H0 hH0 hne

/-- The world after the creation (and the creation of the key contracts): `out` at 1, slot 0 of 1 holds 4;
    the codes W elsewhere. -/
def wOfO (out : List Nat) (W : Codes) : World := fun a =>
  if a = 1 then ⟨out.map UInt8.ofNat, fun _ => 4⟩ else ⟨(W a).map UInt8.ofNat, fun _ => 0⟩

theorem keptF (hI img out : List Nat) (W : Codes) (h2 : W 2 = hI) (h3 : W 3 = img) :
    CodeKept (install (w0F hI) 1 out [(3, img)]) (wOfO out W) := by
  intro a ha
  by_cases h1 : a = 1
  · subst h1; unfold wOfO; rw [if_pos rfl, install_self]
  · by_cases ha3 : a = 3
    · subst ha3; rw [install_one _ _ _ _ _ (by decide)]; unfold wOfO; rw [if_neg (by decide), h3]
    · have hm : ∀ p ∈ [(3, img)], p.1 ≠ a := fun p hp => by
        rw [List.mem_singleton] at hp; rw [hp]; exact Ne.symm ha3
      rw [install_other _ _ _ _ a h1 hm] at ha ⊢
      unfold w0F at ha ⊢
      by_cases ha2 : a = 2
      · subst ha2; unfold wOfO; rw [if_pos rfl, if_neg (by decide), h2]
      · rw [if_neg ha2] at ha; exact absurd rfl ha

theorem codesOf_wOfO (out : List Nat) (W : Codes) (a : Nat) (ha : a ≠ 1) (l : List UInt8)
    (h : W a = l.map UInt8.toNat) : codesOf (wOfO out W) a = W a := by
  unfold codesOf wOfO; rw [if_neg ha, h, Deploy.map_ofNat_toNat]

theorem deployedF (img : List Nat) (KJ : Nat) (hKJ : KJ < 2 ^ 256) (hI : List Nat) (H0 : Nat) (hH0 : H0 < 2 ^ 256)
    (init out : List Nat) (hret : Returns (ctxD (XF img KJ hKJ hI H0 hH0) (w0F hI) 1 init 0) out [(3, img)]) :
    Deployed (XF img KJ hKJ hI H0 hH0) (w0F hI) 0 init 0 1 (install (w0F hI) 1 out [(3, img)]) :=
  ⟨by show 1 = if (0 : Nat) = 1 then 3 else 1; rfl, by unfold w0F; rw [if_neg (by decide)], out, _, hret, rfl⟩

theorem createXF (img : List Nat) (KJ : Nat) (hKJ : KJ < 2 ^ 256) (hI : List Nat) (H0 : Nat) (hH0 : H0 < 2 ^ 256)
    (init stub : List Nat)
    (hrun : ∀ C' : Ctx, C'.code = codeOf (stub ++ img) → Deploy.grun FI C' 7 Deploy.start = .ret img []) :
    (ctxD (XF img KJ hKJ hI H0 hH0) (w0F hI) 1 init 0).create 0 (stub ++ img) = some (3, img) :=
  createF (XF img KJ hKJ hI H0 hH0) (fun _ => show (if (1 : Nat) = 1 then 3 else 1) = 3 from rfl) (w0F hI) (by unfold w0F; rw [if_neg (by decide)])
    _ _ hrun

/-- The calldata list of a calldata function (zero from n on). -/
def cdList (cd : Nat → UInt8) (n : Nat) : List Nat := (List.range n).map fun i => (cd i).toNat

theorem cdOfL_cdList (cd : Nat → UInt8) (n : Nat) (hz : ∀ i, n ≤ i → cd i = 0) : MLDSA.KS.Q.cdOfL (cdList cd n) = cd := by
  funext i
  unfold MLDSA.KS.Q.cdOfL cdList
  by_cases hi : i < n
  · rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
    simp
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp; omega), hz i (by omega)]
    rfl

theorem cdList_length (cd : Nat → UInt8) (n : Nat) : (cdList cd n).length = n := by simp [cdList]

theorem topG_cdsize (X : Ext) (w : World) (a : Nat) (I : List Nat) (v : Nat) :
    (topG X w a I v).cdsize = I.length := rfl

end L15
