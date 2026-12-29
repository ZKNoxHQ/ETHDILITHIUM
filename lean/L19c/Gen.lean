/- SPDX-License-Identifier: MIT
   L19c: from a symbolic run of a constructor (L19c/Sym.lean) to the codes that its creation transaction installs
   in L15's world (with the frame of L19c/Model.lean).

   The constructors of the generic verifiers take one argument (the helper's address, ABI-encoded: 32 bytes) and
   make two CREATEs, each of `stub10 n ++ kernel` (value 0): the matrix kernel first (variable 0), the forward kernel
   second (variable 1). `deploy_gen`: if the symbolic run of the init code ends with RETURN of `immOutE len N ws
   [helper, H, var 1, var 0]` (`hrun`), then a creation transaction of that init code with argument hp
   (`DeployedX`) installs at s the runtime `immOut len N ws [hp, H, fw, mx]`, at mx = `newAddr s (init of the
   matrix kernel)` the matrix kernel and at fw the forward kernel, and keeps the helper's code. Hypotheses: the
   helper's code in w0 (hash H), the keccak facts of the run (`hkt`), the JUMPDEST facts of the init code
   (`hjd`), both kernel addresses free in w0, not s, distinct (`KFresh`). -/
import L19c.Stub
import L15.Deploy
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E Val ev getB segN nthB Ctx St Res start codeOf codeBytes isJD)
open L15 (Ext World codesOf hashW install)

theorem pow256 (k : Nat) : (256 : Nat) ^ k = 2 ^ (8 * k) := by rw [Nat.pow_mul]

/-- The init code with its argument is the code of the symbolic run. -/
theorem codeOf_init (L K h : Nat) : codeOf (bytesOf L K ++ bytesOf 32 h) = gcode L K h := by
  funext p
  unfold gcode
  by_cases h1 : p < L
  · rw [if_pos h1, codeOf_append_lt _ _ _ (by rw [bytesOf_length]; exact h1), bytesOf_getD _ _ _ h1, getB, pow256]
  · rw [if_neg h1, codeOf_append_ge _ _ _ (by rw [bytesOf_length]; omega), bytesOf_length]
    by_cases h2 : p < L + 32
    · rw [if_pos h2, bytesOf_getD _ _ _ (by omega), show 32 - 1 - (p - L) = L + 31 - p by omega]
    · rw [if_neg h2, List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [bytesOf_length]; omega)]
      rfl

/-- The kernel addresses: fresh in w0, not the creator, distinct. -/
structure KFresh (X : Ext) (w0 : World) (s : Nat) (Im If : List Nat) : Prop where
  mxFree : (w0 (X.newAddr s Im)).code = []
  fwFree : (w0 (X.newAddr s If)).code = []
  mxNe : X.newAddr s Im ≠ s
  fwNe : X.newAddr s If ≠ s
  ne : X.newAddr s Im ≠ X.newAddr s If

/-- The facts on the creation's parameters. -/
structure GenOK (P : GP) (ml mN fl fN H : Nat) : Prop where
  cr : P.cr = [(ml + 10, kinit ml mN), (fl + 10, kinit fl fN)]
  hx : P.hx = H
  asm : P.asm = [(.value, false), (.un 21 (.un 21 (.var 0)), true), (.un 21 (.un 21 (.var 1)), true)]
  mlLt : ml < 65536
  flLt : fl < 65536
  mNLt : mN < 2 ^ (8 * ml)
  fNLt : fN < 2 ^ (8 * fl)
  ms : bytesOf 10 (stubN ml) = stub10 ml
  fs : bytesOf 10 (stubN fl) = stub10 fl

/-- The kernel created by a stub init code. -/
theorem create_kernel (X : Ext) (w0 : World) (s n N : Nat) (hn : n < 65536) (hN : N < 2 ^ (8 * n))
    (hs : bytesOf 10 (stubN n) = stub10 n) (hfree : (w0 (X.newAddr s (bytesOf (n + 10) (kinit n N)))).code = [])
    (hne : X.newAddr s (bytesOf (n + 10) (kinit n N)) ≠ s) :
    createWX X w0 1024 s 0 (bytesOf (n + 10) (kinit n N)) =
      some (X.newAddr s (bytesOf (n + 10) (kinit n N)), bytesOf n N) := by
  have hI := kinit_bytes n N hN hs
  have hl : (bytesOf n N).length < 65536 := by rw [bytesOf_length]; exact hn
  have hr : ∀ C : Ctx, C.code = codeOf (bytesOf (n + 10) (kinit n N)) →
      ReturnsX C (bytesOf n N) [] := fun C hc => by
    apply stub10_returns C _ hl
    rw [hc, hI, bytesOf_length]
  exact createWX_of X w0 1023 s 0 _ _ hfree hne (fun C hc _ _ => ⟨[], hr C hc⟩)
    (fun C hc _ _ c' made h => (returnsX_unique h (hr C hc)).1)

theorem un21_un21 (V : Val) (i : Nat) (h : V.vars i ≠ 0) : ev V (.un 21 (.un 21 (.var i))) ≠ 0 := by
  show Deploy.unop 21 (Deploy.unop 21 (V.vars i)) ≠ 0
  simp [Deploy.unop, h]

section
variable (X : Ext) (w0 : World) (s hp : Nat) (P : GP) (ml mN fl fN H : Nat)

/-- The matrix kernel's address. -/
def mxA : Nat := X.newAddr s (bytesOf (ml + 10) (kinit ml mN))
/-- The forward kernel's address. -/
def fwA : Nat := X.newAddr s (bytesOf (fl + 10) (kinit fl fN))

/-- The valuation of the constructor's frame. -/
noncomputable def valOf : Val where
  C := ctxDX X w0 s (bytesOf P.L P.K ++ bytesOf 32 hp) 0
  helper := hp
  md := []
  vars := fun i => if i = 0 then mxA X s ml mN else fwA X s fl fN

theorem vok (G : GenOK P ml mN fl fN H) (hhp : hp < 2 ^ 160) (hc : (w0 hp).code ≠ [])
    (hH : X.kec (codesOf w0 hp) = H) (hkt : ∀ q ∈ P.kt, X.kec (bytesOf q.1 q.2.1) = q.2.2)
    (hjd : ∀ d ∈ P.jds, isJD (gcode P.L P.K hp) d = true) (hss : s < 2 ^ 256)
    (KF : KFresh X w0 s (bytesOf (ml + 10) (kinit ml mN)) (bytesOf (fl + 10) (kinit fl fN))) :
    VOK P (valOf X w0 s hp P ml mN fl fN) where
  code := codeOf_init _ _ _
  size := by
    show (bytesOf P.L P.K ++ bytesOf 32 hp).length = _
    rw [List.length_append, bytesOf_length, bytesOf_length]
  helper := hhp
  self := hss
  value := by show (0 : Nat) < _; decide
  vars := fun i => by
    show (if i = 0 then _ else _) < _
    split
    · exact X.newLt _ _
    · exact X.newLt _ _
  kecLt := X.kecLt
  chLt := fun a => by
    show hashW X w0 a < _
    unfold hashW
    split
    · decide
    · exact X.kecLt _
  jd := hjd
  kec := hkt
  hx := by
    show hashW X w0 hp = P.hx
    unfold hashW
    rw [if_neg hc, hH, G.hx]
  hne := fun i hi => by
    rw [G.cr] at hi
    show (if i = 0 then _ else _) ≠ hp
    intro e
    split at e
    · exact hc (e ▸ KF.mxFree)
    · exact hc (e ▸ KF.fwFree)
  inj := fun i j hi hj e => by
    rw [G.cr] at hi hj
    simp only [List.length_cons, List.length_nil] at hi hj
    change (if i = 0 then _ else _) = (if j = 0 then _ else _) at e
    have := KF.ne
    unfold mxA fwA at e
    split at e <;> split at e <;> first | omega | exact absurd e this | exact absurd e.symm this
  create := fun i q hq => by
    rw [G.cr] at hq
    show createWX X w0 1024 s 0 _ = _
    match i, hq with
    | 0, hq =>
      cases hq
      rw [crCode_kinit _ _ G.mNLt]
      exact create_kernel X w0 s ml mN G.mlLt G.mNLt G.ms KF.mxFree KF.mxNe
    | 1, hq =>
      cases hq
      rw [crCode_kinit _ _ G.fNLt]
      exact create_kernel X w0 s fl fN G.flLt G.fNLt G.fs KF.fwFree KF.fwNe
  asm := fun p hp' => by
    rw [G.asm] at hp'
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hp'
    rcases hp' with rfl | rfl | rfl
    · show decide ((0 : Nat) ≠ 0) = false
      decide
    · exact decide_eq_true (un21_un21 _ 0 (Nat.pos_iff_ne_zero.mp (X.newPos _ _)))
    · exact decide_eq_true (un21_un21 _ 1 (Nat.pos_iff_ne_zero.mp (X.newPos _ _)))

end

/-- **The codes installed by the creation transaction of a generic verifier.** -/
theorem deploy_gen (X : Ext) (w0 : World) (creator s hp : Nat) (w1 : World) (P : GP) (n : Nat)
    (len N : Nat) (ws : List (Nat × Nat)) (ml mN fl fN H : Nat) (G : GenOK P ml mN fl fN H)
    (hrun : srun P n (.run S0) = .ret (immOutE len N ws [.arg, .lit H, .var 1, .var 0]) 2)
    (hhp : hp < 2 ^ 160) (hc : (w0 hp).code ≠ []) (hH : X.kec (codesOf w0 hp) = H)
    (hkt : ∀ q ∈ P.kt, X.kec (bytesOf q.1 q.2.1) = q.2.2)
    (hjd : ∀ d ∈ P.jds, isJD (gcode P.L P.K hp) d = true)
    (KF : KFresh X w0 s (bytesOf (ml + 10) (kinit ml mN)) (bytesOf (fl + 10) (kinit fl fN)))
    (hd : DeployedX X w0 creator (bytesOf P.L P.K ++ bytesOf 32 hp) 0 s w1) :
    codesOf w1 s = immOut len N ws [hp, H, fwA X s fl fN, mxA X s ml mN] ∧
    codesOf w1 (mxA X s ml mN) = bytesOf ml mN ∧ codesOf w1 (fwA X s fl fN) = bytesOf fl fN ∧
    (w1 hp).code = (w0 hp).code := by
  have hss : s < 2 ^ 256 := by rw [hd.addr]; have := X.newLt creator (bytesOf P.L P.K ++ bytesOf 32 hp); omega
  have hV := vok X w0 s hp P ml mN fl fN H G hhp hc hH hkt hjd hss KF
  have hR := returnsX_of_srun hV n _ 2 hrun
  obtain ⟨out, made, hr, hw⟩ := hd.ran
  obtain ⟨ho, hm⟩ := returnsX_unique hr hR
  rw [ev_immOutE] at ho
  have hmade : made = [(fwA X s fl fN, bytesOf fl fN), (mxA X s ml mN, bytesOf ml mN)] := by
    rw [hm]
    show [(_, _), (_, _)] = _
    rw [G.cr]
    simp only [List.getD_cons_succ, List.getD_cons_zero]
    rw [crCode_kinit _ _ G.fNLt, crCode_kinit _ _ G.mNLt]
    rfl
  have hsH : s ≠ hp := fun e => hc (e ▸ hd.fresh)
  have hmF : mxA X s ml mN ≠ fwA X s fl fN := KF.ne
  subst hw
  refine ⟨?_, ?_, ?_, ?_⟩
  · unfold codesOf
    rw [L15.install_self, ho, L15.map_toNat_ofNat _ (immOut_bytes _ _ _ _)]
    rfl
  · unfold codesOf L15.install
    rw [if_neg (show mxA X s ml mN ≠ s from KF.mxNe), hmade]
    have e : (fwA X s fl fN == mxA X s ml mN) = false := by simpa using Ne.symm hmF
    simp only [List.find?_cons, e, beq_self_eq_true]
    exact L15.map_toNat_ofNat _ (bytesOf_bytes _ _)
  · unfold codesOf L15.install
    rw [if_neg (show fwA X s fl fN ≠ s from KF.fwNe), hmade]
    simp only [List.find?_cons, beq_self_eq_true]
    exact L15.map_toNat_ofNat _ (bytesOf_bytes _ _)
  · rw [L15.install_other _ _ _ _ _ (Ne.symm hsH)]
    rw [hmade]
    intro p hp'
    simp only [List.mem_cons, List.not_mem_nil, or_false] at hp'
    rcases hp' with rfl | rfl
    · exact fun e => hc (e ▸ KF.fwFree)
    · exact fun e => hc (e ▸ KF.mxFree)

/-- **Such a creation transaction exists** (for the non-vacuity witnesses): the frame returns. -/
theorem deployedX_exists (X : Ext) (w0 : World) (creator s hp : Nat) (P : GP) (n : Nat)
    (len N : Nat) (ws : List (Nat × Nat)) (ml mN fl fN H : Nat) (G : GenOK P ml mN fl fN H)
    (hrun : srun P n (.run S0) = .ret (immOutE len N ws [.arg, .lit H, .var 1, .var 0]) 2)
    (hhp : hp < 2 ^ 160) (hc : (w0 hp).code ≠ []) (hH : X.kec (codesOf w0 hp) = H)
    (hkt : ∀ q ∈ P.kt, X.kec (bytesOf q.1 q.2.1) = q.2.2)
    (hjd : ∀ d ∈ P.jds, isJD (gcode P.L P.K hp) d = true)
    (KF : KFresh X w0 s (bytesOf (ml + 10) (kinit ml mN)) (bytesOf (fl + 10) (kinit fl fN)))
    (hs : s = X.newAddr creator (bytesOf P.L P.K ++ bytesOf 32 hp)) (hfresh : (w0 s).code = []) :
    ∃ w1, DeployedX X w0 creator (bytesOf P.L P.K ++ bytesOf 32 hp) 0 s w1 := by
  have hss : s < 2 ^ 256 := by rw [hs]; have := X.newLt creator (bytesOf P.L P.K ++ bytesOf 32 hp); omega
  have hV := vok X w0 s hp P ml mN fl fN H G hhp hc hH hkt hjd hss KF
  have hR := returnsX_of_srun hV n _ 2 hrun
  exact ⟨_, hs, hfresh, _, _, hR, rfl⟩

/-- **The helper's deployment** (script/DeployF1600Helper.s.sol: init code `stub11 |c| ++ c`) installs c. -/
theorem helper_deploy (X : Ext) (w : World) (creator a : Nat) (c : List UInt8) (hl : c.length < 65536) (w' : World)
    (hd : DeployedX X w creator (stub11 c.length ++ c.map UInt8.toNat) 0 a w') : (w' a).code = c := by
  obtain ⟨out, made, hr, hw⟩ := hd.ran
  have hR := stub11_returns (ctxDX X w a (stub11 c.length ++ c.map UInt8.toNat) 0) (c.map UInt8.toNat)
    (by rw [List.length_map]; exact hl) (by rw [List.length_map]; rfl)
  obtain ⟨ho, -⟩ := returnsX_unique hr hR
  subst hw ho
  rw [L15.install_self, List.map_map]
  conv => rhs; rw [← List.map_id c]
  apply List.map_congr_left
  intro x _
  exact UInt8.ofNat_toNat

end L19c
