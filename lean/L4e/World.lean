/- SPDX-License-Identifier: MIT
   L4e: `HostEnvG(3).shake`, `HostEnvG(3).term` and `PermEnv` of DFQ65G2/G3 from the code of the self-call frames, and
   the headline theorems `dfq65g2_correct`, `dfq65g3_correct` (+ `_ctx`).

   The self-call frames (`callee K`, the contract called by itself with calldata K) hold (`HelperFrameG`):
   * the terminal route of L4d (`TermRouteG`) and the SHAKE route (`ShakeRouteG`, 819 → 1129);
   * the raw route (`RawRouteG`): at 856 `DUP1 PUSH2 800 EQ PUSH2 870`, JUMPI at 864, 870 a jump destination;
   * the bytes [870, 18307) of DFQ65G2/G3 with the jump destinations of the SHAKE route (`G.HCode F G.sJds`).
   `HelperCallG`: those frames, and a call of `helper` returns what its frame returns in Evm4 (MSTORE8), for inputs
   with `|K| + 136 < 2^256`. `hhuge`: the answers on marked inputs of at least `2^256 - 168` bytes (no EVM calldata
   reaches them; the code's arithmetic is mod 2^256 there).

   Derived: `shake_of_code` (`HostEnvG.shake` for `shakeM`: the dispatch of L4d, then `G.shakeImg_of_code`),
   `perm_of_code`/`permEnv_of_code` (`PermEnv … keccakF`: the dispatch to 870, then `G.helper_raw`), and the term
   field (L4d's `term_of_selfG`). `HostEnvGS` is L4b's `HostEnvG` without `shake`, `shakeLen`, `shakeBytes`, `term`.

   Headline: `dfq65g2_correct`: `verify(bytes,bytes32,bytes)` returns the success word ⇔ FIPS 204 accepts ⇔ Anthropic's
   ML_DSA.Verify accepts; `dfq65g2_correct_ctx`: the context entry for every |ctx| and |sig|; the same for G3.

   Non-vacuity: L4e/Witness.lean. -/
import L4e.UMain
import L4e.ChainM2
import L4e.ChainM3
import L4d.G2Code
import L4d.G3Code
import L9.Witness

set_option autoImplicit false

namespace MLDSA.KS.L4e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Host
open MLDSA.KS.Dec
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.L4d (TermRouteG ShakeRouteG routeA routeB routeC routeA_run routeB_run routeC_run shake_dispatch
  selector_mark term_of_selfG term_of_selfG3)
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)

/-! The raw route. -/

/-- At 856: DUP1 PUSH2 800 EQ PUSH2 870 (JUMPI at 864). -/
def routeR : List Op := [.dup 1, .push 2 800, .other 0x14, .push 2 870]

theorem routeR_run (E : Env3) (c a : Nat) (mem : Nat → Nat) :
    run1 E routeR (.running ⟨[c, a], mem⟩, 0) = (.running ⟨[870, if 800 = c then 1 else 0, c, a], mem⟩, 0) := rfl

/-- The raw route of DFQ65G2/G3 (an 800-byte calldata whose selector is below 256 goes to 870). -/
structure RawRouteG (E : Env3) : Prop where
  r : CodeAt E.toEnv.code 856 ((assemble routeR).map UInt8.toNat)
  rJ : E.toEnv.code 864 = 0x57
  rD : E.toEnv.jd 870 = true

/-- The dispatch of a raw call: from pc 0 to 870, stack [800, self], memory untouched. -/
theorem raw_dispatch (E : Env3) (D : DispG E) (T : TermRouteG E) (R : RawRouteG E) (hsel : selector E.toEnv.cd < 256)
    (hsz : E.cdsize = 800) (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨870, [800, E.self], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (dispG E.self) (dispG_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (dispG_run E _ mem)
  rw [dispG_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 39) 802 1 [E.self] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 802 [E.self] mem rds 0 D.selJ)
  have s4 := reach3_seg E selG (seg3OK_sound selG (by decide)) (802 + 1) [E.self] mem rds 0 _ _ 0 D.sel
    (selG_run E _ mem)
  have h1 : (0xface6501 = selector E.toEnv.cd) = False := by
    apply propext; constructor
    · intro h; rw [← h] at hsel; exact absurd hsel (by decide)
    · intro h; exact h.elim
  have h2 : (0xface6504 = selector E.toEnv.cd) = False := by
    apply propext; constructor
    · intro h; rw [← h] at hsel; exact absurd hsel (by decide)
    · intro h; exact h.elim
  rw [show 802 + 1 + (assemble selG).length = 818 from rfl] at s4
  simp only [h1, if_false] at s4
  have s5 := reach3_step (st3_jumpi_no E 818 40161 [selector E.toEnv.cd, E.self] mem rds 0 D.selI)
  have s6 := reach3_seg E routeA (seg3OK_sound routeA (by decide)) (818 + 1) _ mem rds 0 _ _ 0 T.a
    (routeA_run E (selector E.toEnv.cd) E.self mem)
  rw [show 818 + 1 + (assemble routeA).length = 829 from rfl] at s6
  simp only [h2, if_false] at s6
  have s7 := reach3_step (st3_jumpi_no E 829 1129 [selector E.toEnv.cd, E.self] mem rds 0 T.aJ)
  have s8 := reach3_seg E routeB (seg3OK_sound routeB (by decide)) (829 + 1) _ mem rds 0 _ _ 0 T.b
    (routeB_run E (selector E.toEnv.cd) E.self mem)
  rw [show 829 + 1 + (assemble routeB).length = 838 from rfl, if_pos hsel] at s8
  have s9 := reach3_step (st3_jumpi_yes E 838 844 1 [selector E.toEnv.cd, E.self] mem rds 0 T.bJ (by decide) T.cD)
  have s10 := reach3_step (st3_jumpdest E 844 [selector E.toEnv.cd, E.self] mem rds 0 T.cJ)
  have s11 := reach3_seg E routeC (seg3OK_sound routeC (by decide)) (844 + 1) _ mem rds 0 _ _ 0 T.c
    (routeC_run E (selector E.toEnv.cd) E.self mem)
  rw [show 844 + 1 + (assemble routeC).length = 855 from rfl, hsz] at s11
  simp only [show ((12288 : Nat) = 800) = False from propext ⟨by decide, False.elim⟩, if_false] at s11
  have s12 := reach3_step (st3_jumpi_no E 855 18307 [800, E.self] mem rds 0 T.cI)
  have s13 := reach3_seg E routeR (seg3OK_sound routeR (by decide)) (855 + 1) _ mem rds 0 _ _ 0 R.r
    (routeR_run E 800 E.self mem)
  rw [show 855 + 1 + (assemble routeR).length = 864 from rfl, if_pos rfl] at s13
  have s14 := reach3_step (st3_jumpi_yes E 864 870 1 [800, E.self] mem rds 0 R.rJ (by decide) R.rD)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 (reach3_trans s8 (reach3_trans s9 (reach3_trans s10
    (reach3_trans s11 (reach3_trans s12 (reach3_trans s13 s14))))))))))))

/-! The self-call frames and the calls of the helper. -/

/-- The code of a self-call frame that the helper needs. -/
structure HelperFrameG (F : Env3) : Prop where
  term : TermRouteG F
  shake : ShakeRouteG F
  raw : RawRouteG F
  img : Helper.G.HCode F Helper.G.sJds

/-- The self-call frames hold the code of the helper, and a call of `helper` on K (|K| + 136 < 2^256) returns
    what its frame returns (Evm4, the model with MSTORE8). -/
structure HelperCallG (E : Env3) (helper : Nat) (callee : List Nat → Env3) : Prop where
  frame : ∀ K, HelperFrameG (callee K)
  ret4 : ∀ K B m' buf', K.length + 136 < 2 ^ 256 →
    Reach4 (callee K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') → E.toEnv.call helper K = some B

/-- The lengths of marked inputs that no 256-bit word can address (with room for the marker and a block). -/
def HugeG (n : Nat) : Prop := 2 ^ 256 ≤ n + 168

theorem selector_encState (S : Nat → Nat) (hS : S 0 < 2 ^ 64) : selector (cdOfL (encState S)) < 256 := by
  have hw : cdword (cdOfL (encState S)) 0 = S 0 := by
    unfold cdword
    apply Rec.wordAt_bytes _ 0 (S 0) (by omega)
    intro j hj
    rw [Helper.cdOfL_byte _ (encState_lt S), encState_getD S _ (by omega), Nat.zero_add,
      Nat.mod_eq_of_lt hj, Nat.div_eq_of_lt hj]
  show wshr 224 (cdword (cdOfL (encState S)) 0) < 256
  rw [hw]
  unfold wshr
  rw [if_pos (by decide), Nat.div_eq_of_lt (by omega)]
  decide

/-- **The raw permutation from the code** (`PermEnv.perm`). -/
theorem perm_of_code (E : Env3) (helper : Nat) (callee : List Nat → Env3) (hcd : ∀ K, (callee K).toEnv.cd = cdOfL K)
    (hsz : ∀ K, (callee K).cdsize = K.length) (hD : ∀ K, DispG (callee K)) (C : HelperCallG E helper callee)
    (S : Nat → Nat) (hS : ∀ i, S i < 2 ^ 64) : E.toEnv.call helper (encState S) = some (encState (keccakF S)) := by
  have F := C.frame (encState S)
  have D := hD (encState S)
  have hsel : selector (callee (encState S)).toEnv.cd < 256 := by rw [hcd]; exact selector_encState S (hS 0)
  have d := raw_dispatch _ D F.term F.raw hsel (by rw [hsz, encState_length]) (fun _ => 0) 0
  obtain ⟨buf, d4⟩ := reach4_of_reach3 _ _ _ [] d (by intro h; cases h)
  obtain ⟨m', bb, h⟩ := Helper.G.helper_raw _ (Helper.G.hcode_raw _ F.img) S (fun i _ => hS i) (hcd _)
    (by rw [hsz, encState_length]) 800 _ (by decide) D.self 0 buf 0
  exact C.ret4 _ _ m' bb (by rw [encState_length]; decide) (reach4_trans d4 h)

theorem permEnv_of_code (E : Env3) (helper : Nat) (callee : List Nat → Env3)
    (hcd : ∀ K, (callee K).toEnv.cd = cdOfL K) (hsz : ∀ K, (callee K).cdsize = K.length) (hD : ∀ K, DispG (callee K))
    (C : HelperCallG E helper callee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : PermEnv E helper keccakF :=
  ⟨perm_of_code E helper callee hcd hsz hD C, fun S _ i => keccakF_lt S i, hcdz⟩

/-- **`HostEnvG.shake` from the code**, for `shakeM`. -/
theorem shake_of_code (E : Env3) (helper : Nat) (callee : List Nat → Env3) (hcd : ∀ K, (callee K).toEnv.cd = cdOfL K)
    (hsz : ∀ K, (callee K).cdsize = K.length) (hD : ∀ K, DispG (callee K)) (C : HelperCallG E helper callee)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J)) :
    ∀ J, E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J) := by
  intro J
  by_cases hh : HugeG J.length
  · exact hhuge J hh
  have hl : (wordBytes markG ++ J).length = J.length + 32 := by
    rw [List.length_append, Helper.G.markG_len]; omega
  have F := C.frame (wordBytes markG ++ J)
  have d := shake_dispatch _ (hD _) F.shake (by rw [hcd]; exact selector_mark J) (fun _ => 0) 0
  obtain ⟨buf, d4⟩ := reach4_of_reach3 _ _ _ [] d (by intro h; cases h)
  obtain ⟨m', buf', r⟩ := Helper.G.shakeImg_of_code _ F.img J (hcd _) (by rw [hsz, hl])
    (by unfold HugeG at hh; omega) (hD _).self buf
  exact C.ret4 _ _ m' buf' (by unfold HugeG at hh; omega) (reach4_trans d4 r)

/-! DFQ65G2. -/

/-- L4b's `HostEnvG` without the fields on the helper's answers (`shake`, `shakeLen`, `shakeBytes`) and `term`. -/
structure HostEnvGS (E : Env3) (key : Key) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCodeG E impl helper
  jt : E.toEnv.jd 52307 = true
  glue : CodeAt E.toEnv.code 52307 glueBG
  inv : CodeAt E.toEnv.code 52849 (invCode 3296)
  gjd : ∀ t ∈ ([52410, 52473, 52536, 52599, 52662, 52725, 52825, 52849] : List Nat), E.toEnv.jd t = true
  self : SelfCallG E helper callee
  root : E.sload 0 = addr 0
  addrLt : ∀ k, addr k < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ i, i < 32 → E.extcode (addr 0) (44026 + i) = bt i (addr 1)
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (44026 + 32 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ k, k < 2 → ∀ I, E.toEnv.call (addr k) I = runCode (slabCode key 2 k ++ dir k) I

theorem HostEnvGS.toHostEnvG {E : Env3} {key : Key} {impl helper : Nat} {callee : List Nat → Env3}
    {addr : Nat → Nat} {dir : Nat → List UInt8} (X : HostEnvGS E key impl helper callee addr dir)
    (C : HelperCallG E helper callee)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J)) :
    HostEnvG E key shakeM impl helper callee addr dir where
  host := X.host
  jt := X.jt
  glue := X.glue
  inv := X.inv
  gjd := X.gjd
  self := X.self
  shake := shake_of_code E helper callee X.self.cd X.self.size (fun K => (X.self.code K).disp) C hhuge
  shakeLen := shakeM_length
  shakeBytes := shakeM_lt
  term := term_of_selfG E helper callee X.self (fun K => (C.frame K).term)
  root := X.root
  addrLt := X.addrLt
  codeBytes := X.codeBytes
  dirAddr := X.dirAddr
  dirTr := X.dirTr
  trLen := X.trLen
  slab := X.slab

/-- FIPS 204 accepts only signatures of 3309 bytes (ML-DSA-65); L10's `sig_length_of_accept`. -/
theorem sig_length_of_accept (H : Xof) (pk M sig ctx : Bytes)
    (h : FIPS204.Verify .l65 H pk M sig ctx = some true) : sig.length = 3309 := by
  unfold FIPS204.Verify at h
  split at h
  · cases h
  · unfold FIPS204.Verify_internal at h
    by_cases hne : sig.length = 3309
    · exact hne
    · have hne' : sig.length ≠ FIPS204.sigLength .l65 := by show sig.length ≠ 3309; exact hne
      simp only [ne_eq, hne', not_false_eq_true, or_true, if_true] at h
      cases h

/-- From the bounds of an accepting run to the iff on every length (L10's `verify_ctx_iff_all`, abstracted). -/
theorem ctx_all_of (Ok : Prop) (pk msg sig ctx : Bytes)
    (hlen : Ok → sig.length = 3309 ∧ ctx.length ≤ 255)
    (hI : sig.length = 3309 → ctx.length ≤ 255 → (Ok ↔ FIPS204.Verdict .l65 pk msg sig ctx true)) :
    (Ok ↔ FIPS204.Verdict .l65 pk msg sig ctx true) ∧ (Ok ↔ L7.AVerify .l65 pk msg sig ctx = some true) := by
  by_cases hsl : sig.length = 3309
  · by_cases hcl : ctx.length ≤ 255
    · have I := hI hsl hcl
      exact ⟨I, I.trans (L7.verdict_iff .l65 pk msg sig ctx hcl true)⟩
    · have L := L7.ctx_long .l65 pk msg sig ctx (by omega)
      refine ⟨⟨fun hok => absurd (hlen hok).2 hcl, fun ⟨a, c, h⟩ => by rw [L.1 a c] at h; cases h⟩,
        ⟨fun hok => absurd (hlen hok).2 hcl, fun h => by rw [L.2] at h; cases h⟩⟩
  · refine ⟨⟨fun hok => absurd (hlen hok).1 hsl, fun ⟨a, c, h⟩ => absurd (sig_length_of_accept _ pk msg sig ctx h) hsl⟩,
      ⟨fun hok => absurd (hlen hok).1 hsl, fun h => ?_⟩⟩
    by_cases hcl : ctx.length ≤ 255
    · obtain ⟨a, c, h'⟩ := L7.verify_bwd .l65 pk msg sig ctx hcl true h
      exact absurd (sig_length_of_accept _ pk msg sig ctx h') hsl
    · rw [(L7.ctx_long .l65 pk msg sig ctx (by omega)).2] at h; cases h

/-- **DFQ65G2 is correct: `verify(bytes,bytes32,bytes)` returns the success word if and only if FIPS 204
    ML-DSA.Verify accepts, if and only if Anthropic's ML_DSA.Verify accepts**, with the SHAKE256 helper, its raw
    permutation and the terminal given by the code of the self-call frames.

    Hypotheses: the key (`hkey`, `hpk`); the host frame (`X`: L4b's `HostEnvG` without the helper's answers and
    the terminal); the self-call frames (`C`: the bytes of the routes and of [870, 18307), and the Evm4 call model
    for |K| + 136 < 2^256; `hraw`: the kernel at 40162); `hhuge` (the answers on marked inputs of at least
    2^256 − 168 bytes); `hcdz` (calldata reads 0 past its end); the calldata (`A`, `hml`, `hm`, `hs`). -/
theorem dfq65g2_correct (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvGS E key impl helper callee addr dir) (C : HelperCallG E helper callee)
    (hraw : ∀ K, Dec.RawCode (callee K) 40162)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J))
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true) ∧
    (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true) := by
  have Y := permEnv_of_code E helper callee X.self.cd X.self.size (fun K => (X.self.code K).disp) C hcdz
  have I := M.dfq65g2_verify_iff pk key hkey hpk E impl helper callee addr dir (X.toHostEnvG C hhuge) Y hraw
    po so msg sig A hml hm hs
  exact ⟨I, I.trans (L7.verdict_iff .l65 pk msg sig [] (Nat.zero_le _) true)⟩

/-- **DFQ65G2 is correct, context entry: `verify(bytes,bytes,bytes,bytes)` returns 1 if and only if FIPS 204
    accepts, if and only if Anthropic's ML_DSA.Verify accepts**, for every |ctx| and |sig| (for |ctx| > 255 or
    |sig| ≠ 3309 all three reject). Hypotheses as in `dfq65g2_correct`, with the ABI of the context entry. -/
theorem dfq65g2_correct_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvGS E key impl helper callee addr dir) (C : HelperCallG E helper callee)
    (hraw : ∀ K, Dec.RawCode (callee K) 40162)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J))
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true) ∧
    (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true) := by
  have Y := permEnv_of_code E helper callee X.self.cd X.self.size (fun K => (X.self.code K).disp) C hcdz
  have XG := X.toHostEnvG C hhuge
  refine ctx_all_of _ pk msg sig ctx (fun hok => ?_) (fun hsl hcl =>
    M.dfq65g2_verify_ctx_iff pk key hkey hpk E impl helper callee addr dir XG Y hraw po mo so co msg sig ctx A hsl hcl
      hm hs hc')
  obtain ⟨po', mo', so', co', ml', cl', hA', hcl', -⟩ := M.dfq65g2_verify_ctx_sound_complete pk key hkey hpk E impl
    helper callee addr dir XG Y hraw A.sel (by have := A.head; omega) A.size hok
  have es : so' = so := hA'.hso.symm.trans A.hso
  have ec : co' = co := hA'.hco.symm.trans A.hco
  subst es ec
  exact ⟨A.hsl.symm.trans hA'.hsl, A.hcl ▸ hA'.hcl ▸ hcl'⟩

/-! DFQ65G3. -/

/-- L4b's `HostEnvG3` without the fields on the helper's answers and `term`. -/
structure HostEnvG3S (E : Env3) (key : Key) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCodeT E impl helper
  jt : E.toEnv.jd 52846 = true
  glue : CodeAt E.toEnv.code 52846 glueBG3
  inv : CodeAt E.toEnv.code 53388 (invCode 3296)
  gjd : ∀ t ∈ ([52949, 53012, 53075, 53138, 53201, 53264, 53364, 53388] : List Nat), E.toEnv.jd t = true
  self : SelfCallG3 E helper callee
  root : E.sload 0 = addr 0
  addrLt : ∀ k, addr k < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ i, i < 32 → E.extcode (addr 0) (44026 + i) = bt i (addr 1)
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (44026 + 32 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ k, k < 2 → ∀ I, E.toEnv.call (addr k) I = runCode (slabCode key 2 k ++ dir k) I

theorem HostEnvG3S.toHostEnvG3 {E : Env3} {key : Key} {impl helper : Nat} {callee : List Nat → Env3}
    {addr : Nat → Nat} {dir : Nat → List UInt8} (X : HostEnvG3S E key impl helper callee addr dir)
    (C : HelperCallG E helper callee)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J)) :
    HostEnvG3 E key shakeM impl helper callee addr dir where
  host := X.host
  jt := X.jt
  glue := X.glue
  inv := X.inv
  gjd := X.gjd
  self := X.self
  shake := shake_of_code E helper callee X.self.cd X.self.size (fun K => (X.self.code K).disp) C hhuge
  shakeLen := shakeM_length
  shakeBytes := shakeM_lt
  term := term_of_selfG3 E helper callee X.self (fun K => (C.frame K).term)
  root := X.root
  addrLt := X.addrLt
  codeBytes := X.codeBytes
  dirAddr := X.dirAddr
  dirTr := X.dirTr
  trLen := X.trLen
  slab := X.slab

/-- **DFQ65G3 is correct** (`verify(bytes,bytes32,bytes)`); hypotheses as in `dfq65g2_correct`, with G3's host. -/
theorem dfq65g3_correct (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3S E key impl helper callee addr dir) (C : HelperCallG E helper callee)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J))
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true) ∧
    (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true) := by
  have Y := permEnv_of_code E helper callee X.self.cd X.self.size (fun K => (X.self.code K).disp) C hcdz
  have I := M.dfq65g3_verify_iff pk key hkey hpk E impl helper callee addr dir (X.toHostEnvG3 C hhuge) Y hraw
    po so msg sig A hml hm hs
  exact ⟨I, I.trans (L7.verdict_iff .l65 pk msg sig [] (Nat.zero_le _) true)⟩

/-- **DFQ65G3 is correct, context entry**, for every |ctx| and |sig|. -/
theorem dfq65g3_correct_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3S E key impl helper callee addr dir) (C : HelperCallG E helper callee)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hhuge : ∀ J, HugeG J.length → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J))
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true) ∧
    (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true) := by
  have Y := permEnv_of_code E helper callee X.self.cd X.self.size (fun K => (X.self.code K).disp) C hcdz
  have XG := X.toHostEnvG3 C hhuge
  refine ctx_all_of _ pk msg sig ctx (fun hok => ?_) (fun hsl hcl =>
    M.dfq65g3_verify_ctx_iff pk key hkey hpk E impl helper callee addr dir XG Y hraw po mo so co msg sig ctx A hsl hcl
      hm hs hc')
  obtain ⟨po', mo', so', co', ml', cl', hA', hcl', -⟩ := M.dfq65g3_verify_ctx_sound_complete pk key hkey hpk E impl
    helper callee addr dir XG Y hraw A.sel (by have := A.head; omega) A.size hok
  have es : so' = so := hA'.hso.symm.trans A.hso
  have ec : co' = co := hA'.hco.symm.trans A.hco
  subst es ec
  exact ⟨A.hsl.symm.trans hA'.hsl, A.hcl ▸ hA'.hcl ▸ hcl'⟩

end MLDSA.KS.L4e
