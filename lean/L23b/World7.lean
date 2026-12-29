/- SPDX-License-Identifier: MIT
   L23b: **DELEGATECALL in the world model** (L15) and **DFQ65G3 behind the EIP-1167 proxy** (HegotaDevnet's
   `ZKNOX_mldsa65p_slab_7913`: each key gets a 45-byte proxy to the shared DFQ65G3 runtime, whose storage slot 0
   holds the key's root slab).

   `frameD X w Q p a I v`: the frame of a DELEGATECALL from account p to the code of account a: a's code (and jump
   table), p's address and storage, input I, value v, calls answered by Q. `outD`: its outcome in the bounded model
   of L15 (`outG`, same callees as a transaction: `callG X w 1024`); `DG`: the answer of the DELEGATECALL.
   `WRetP X w p I v B`: the transaction that calls p (Evm7: DELEGATECALL answered by `DG`) returns B;
   `WOutP`: it reaches a DELEGATECALL whose frame leaves the model.

   `proxy_wret`, `proxy_wout`: for the proxy to s, the transaction returns B ⇔ the delegated frame (input I)
   returns B; the delegated frame leaves the model ⇒ `WOutP`.
   `delegate_iff`: L15's `world_iff4Q` for a delegated frame.
   `dfq65g3_proxy_correct(_ctx)`: **headline**: DFQ65G3 created with the devnet's init code (artifact ++ tag), a
   proxy to it whose storage registers the key (slot 0 = root slab): the transaction that calls the proxy returns
   the success word ⇒ FIPS 204 accepts; FIPS 204 accepts ⇒ it returns the success word or leaves the model. -/
import L23b.Proxy
import L23b.Deploy
import L15.G3
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false
set_option maxRecDepth 100000

namespace L23b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt Ends)
open MLDSA.KS.Deploy (Codes Installed Ctx Returns codeOf FrameOf RunsCode isJD)
open MLDSA.KS.L4e (HugeG)
open MLDSA.KS.Host.M (shakeM)
open L15 (World Ext frame codeFn codesOf xsW callG callI outG grun gstep topG topOv MAXCD start5 patchG
  Deployed CodeKept hashW withCall Start JdStart)
open L3c (rtO KeyRegG CallModelG)

/-! The delegated frame and the transaction through a proxy. -/

/-- The frame of a DELEGATECALL from p to the code of a (p's address and storage). -/
def frameD (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (p a : Nat) (I : List Nat) (v : Nat) :
    Env3 :=
  { frame X w Q a I v with self := p, sload := (w p).stor }

/-- The calls of a frame in the bounded model (as for a transaction). -/
noncomputable def QG (X : Ext) (w : World) : Nat → List Nat → Option (List Nat) := fun b K => (callG X w 1024 b K).join

/-- The outcome of the delegated frame (bounded model). -/
noncomputable def outD (X : Ext) (w : World) (p v a : Nat) (J : List Nat) : Option (Option (List Nat)) :=
  outG (frameD X w (QG X w) p a J v) (xsW w) (topOv X w)

/-- The answer of a DELEGATECALL of the frame of p (value v). -/
noncomputable def DG (X : Ext) (w : World) (p v : Nat) : Nat → List Nat → Option (List Nat) :=
  fun a J => (outD X w p v a J).join

/-- **The transaction that calls p returns B** (DELEGATECALL in the bounded model). -/
def WRetP (X : Ext) (w : World) (p : Nat) (I : List Nat) (v : Nat) (B : List Nat) : Prop :=
  ∃ m b, Reach7 (topG X w p I v) (xsW w) (DG X w p v) start5 ((.ret B, m), b)

/-- **The transaction that calls p leaves the model**: it reaches a DELEGATECALL whose frame leaves it. -/
def WOutP (X : Ext) (w : World) (p : Nat) (I : List Nat) (v : Nat) : Prop :=
  ∃ st m b, Reach7 (topG X w p I v) (xsW w) (DG X w p v) start5 ((.run st, m), b) ∧
    (topG X w p I v).toEnv.code st.pc = 0xf4 ∧
    ∃ g a ao an ro rn rest, st.stack = g :: a :: ao :: an :: ro :: rn :: rest ∧
      outD X w p v a (readMem st.mem ao an) = none

/-! The bounded model: determinism. -/

theorem grun_add (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) (a b : Nat)
    (x : Option ((Res × Nat) × List Nat)) : grun E xs Ov (a + b) x = grun E xs Ov b (grun E xs Ov a x) := by
  induction a generalizing x with
  | zero => simp [grun]
  | succ a ih => rw [Nat.add_right_comm, grun, grun, ih]

theorem grun_ret (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) (B : List Nat) (m : Nat)
    (b : List Nat) : ∀ n, grun E xs Ov n (some ((.ret B, m), b)) = some ((.ret B, m), b)
  | 0 => rfl
  | n + 1 => grun_ret E xs Ov B m b n

theorem grun_ret_none (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) (B : List Nat) (m : Nat)
    (b : List Nat) (n n' : Nat) (h : grun E xs Ov n (some start5) = some ((.ret B, m), b)) :
    grun E xs Ov n' (some start5) ≠ none := by
  intro h'
  rcases Nat.le_total n n' with hl | hl
  · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le hl
    rw [grun_add, h, grun_ret] at h'; cases h'
  · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le hl
    rw [grun_add, h', L15.grun_none] at h; cases h

theorem grun_ret_unique (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) (B B' : List Nat) (m m' : Nat)
    (b b' : List Nat) (n n' : Nat) (h : grun E xs Ov n (some start5) = some ((.ret B, m), b))
    (h' : grun E xs Ov n' (some start5) = some ((.ret B', m'), b')) : B = B' := by
  rcases Nat.le_total n n' with hl | hl
  · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le hl
    rw [grun_add, h, grun_ret] at h'; injection h' with h'; injection h' with h'; injection h' with h'
    injection h'
  · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le hl
    rw [grun_add, h', grun_ret] at h; injection h with h; injection h with h; injection h with h
    injection h with h; exact h.symm

theorem outG_none (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop)
    (h : ∃ n, grun E xs Ov n (some start5) = none) : outG E xs Ov = none := by
  unfold outG; rw [if_pos h]

theorem outG_ret (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) (B : List Nat) (m : Nat) (b : List Nat)
    (n : Nat) (h : grun E xs Ov n (some start5) = some ((.ret B, m), b)) (hB : ∀ x ∈ B, x < 256) :
    outG E xs Ov = some (some B) := by
  have hx : ∃ B m b n, grun E xs Ov n (some start5) = some ((.ret B, m), b) ∧ ∀ v ∈ B, v < 256 :=
    ⟨B, m, b, n, h, hB⟩
  unfold outG
  rw [if_neg (fun ⟨n', e⟩ => grun_ret_none E xs Ov B m b n n' h e), dif_pos hx]
  obtain ⟨m0, b0, n0, h0, -⟩ := Classical.choose_spec hx
  rw [grun_ret_unique E xs Ov _ _ _ _ _ _ _ _ h0 h]

theorem outG_some (E : Env3) (xs : Nat → Nat) (Ov : Nat → List Nat → Prop) (B : List Nat)
    (h : outG E xs Ov = some (some B)) : ∃ n m b, grun E xs Ov n (some start5) = some ((.ret B, m), b) := by
  unfold outG at h
  split at h
  · cases h
  · split at h
    · rename_i hx
      injection h with h; injection h with h
      obtain ⟨m, b, n, hn, -⟩ := Classical.choose_spec hx
      rw [h] at hn
      exact ⟨n, m, b, hn⟩
    · cases h

/-! The delegated frame in the bounded model. -/

theorem withCall_frameD (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (p a : Nat)
    (I : List Nat) (v : Nat) : withCall (frameD X w Q p a I v) Q' = frameD X w Q' p a I v := rfl

/-- The delegated frame leaves the model or runs as the ideal one with calls Q'. -/
theorem dsim (X : Ext) (w : World) (p a : Nat) (I : List Nat) (v : Nat) (Q' : Nat → List Nat → Option (List Nat))
    (hQ' : ∀ b J, J.length < MAXCD → Q' b J = callI X w 1024 b J) :
    ∀ n, grun (frameD X w (QG X w) p a I v) (xsW w) (topOv X w) n (some start5) = none ∨
      grun (frameD X w (QG X w) p a I v) (xsW w) (topOv X w) n (some start5) =
        some (runN5 (frameD X w Q' p a I v) (xsW w) n start5) := by
  have hQ : ∀ b J, J.length < MAXCD → ¬ topOv X w b J → (frameD X w (QG X w) p a I v).toEnv.call b J = Q' b J := by
    intro b J hl hJ
    show (callG X w 1024 b J).join = Q' b J
    rw [hQ' b J hl]
    cases hc : callG X w 1024 b J with
    | none => exact absurd hc hJ
    | some o =>
      cases o with
      | none => rw [(L15.callG_callI X w 1024 b J).2 hc]; rfl
      | some B => rw [(L15.callG_callI X w 1024 b J).1 B hc]; rfl
  intro n
  have := L15.grun_sim (frameD X w (QG X w) p a I v) (xsW w) (topOv X w) Q' hQ n start5
  rwa [withCall_frameD] at this

/-- **L15's `world_iff4Q` for a delegated frame**: from an iff on the ideal delegated frame (calls Q) to its
    outcome in the bounded model. -/
theorem delegate_iff (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat))
    (hQ : ∀ b J, J.length < MAXCD → Q b J = callI X w 1024 b J) (p s : Nat) (I : List Nat) (v : Nat)
    (B : List Nat) (hB : ∀ x ∈ B, x < 256) (P : Prop)
    (h3b : ∀ q, Start (fun q => (codesOf w s).getD q 0) q → (codesOf w s).getD q 0 ≠ 0x3b)
    (h : Ends (frameD X w Q p s I v) (.ret B) ↔ P) :
    (outD X w p v s I = some (some B) → P) ∧ (P → outD X w p v s I = some (some B) ∨ outD X w p v s I = none) := by
  have hcf : (frameD X w Q p s I v).toEnv.code = fun q => (codesOf w s).getD q 0 :=
    funext fun q => L15.codeFn_eq _ q
  have hJ : JdStart (frameD X w Q p s I v) := fun d hd => L15.isJD_start _ d hd
  have h3 : ∀ q, Start (frameD X w Q p s I v).toEnv.code q → (frameD X w Q p s I v).toEnv.code q ≠ 0x3b := by
    rw [hcf]; exact h3b
  refine ⟨fun ho => h.1 ?_, fun hp => ?_⟩
  · obtain ⟨n, m, b, hn⟩ := outG_some _ _ _ B ho
    rcases dsim X w p s I v Q hQ n with e | e
    · rw [hn] at e; cases e
    · rw [hn] at e; injection e with e
      exact ⟨m, b, L15.reach4_of_reach5 _ (xsW w) hJ h3 _ ⟨n, e.symm⟩⟩
  · obtain ⟨m, b, hr⟩ := h.2 hp
    obtain ⟨n, hn⟩ := L15.reach5_of_reach4' _ (xsW w) B m b hr
    rcases dsim X w p s I v Q hQ n with e | e
    · exact Or.inr (outG_none _ _ _ ⟨n, e⟩)
    · rw [hn] at e; exact Or.inl (outG_ret _ _ _ B m b n e hB)

/-! The proxy in the world. -/

/-- The input that the proxy forwards: its calldata, byte by byte. -/
def inpL (I : List Nat) : List Nat := (List.range I.length).map fun i => (cdOfL I i).toNat

theorem cdOfL_inpL (I : List Nat) : cdOfL (inpL I) = cdOfL I := by
  funext i
  unfold cdOfL inpL
  by_cases hi : i < I.length
  · rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
    show UInt8.ofNat (UInt8.ofNat (I.getD i 0)).toNat = _
    exact UInt8.ofNat_toNat
  · rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_eq_none (by simpa using hi),
      List.getD_eq_getElem?_getD (l := I), List.getElem?_eq_none (by omega)]
    rfl

theorem inpL_length (I : List Nat) : (inpL I).length = I.length := by simp [inpL]

theorem frameD_inpL (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (p a : Nat) (I : List Nat)
    (v : Nat) : frameD X w Q p a (inpL I) v = frameD X w Q p a I v := by
  unfold frameD frame
  rw [cdOfL_inpL, inpL_length]

theorem outD_inpL (X : Ext) (w : World) (p v a : Nat) (I : List Nat) : outD X w p v a (inpL I) = outD X w p v a I := by
  unfold outD; rw [frameD_inpL]

/-- The transaction to the proxy is the proxy frame of L23b.Proxy. -/
theorem topG_proxy (X : Ext) (w : World) (p s : Nat) (I : List Nat) (v : Nat) (hp : (w p).code = proxyU s) :
    topG X w p I v = pE s (cdOfL I) I.length 0 p v (QG X w) (w p).stor (hashW X w)
      (fun b i => ((w b).code.getD i 0).toNat) := by
  unfold topG frame pE
  rw [hp, codeFn_proxyU]
  rfl

/-- **The transaction to the proxy returns B ⇔ the delegated frame returns B.** -/
theorem proxy_wret (X : Ext) (w : World) (p s : Nat) (hs : s < 2 ^ 160) (hp : (w p).code = proxyU s)
    (I : List Nat) (v : Nat) (B : List Nat) : WRetP X w p I v B ↔ outD X w p v s I = some (some B) := by
  unfold WRetP
  rw [topG_proxy X w p s I v hp]
  constructor
  · rintro ⟨m, b, h⟩
    cases hD : DG X w p v s ((List.range I.length).map fun i => (cdOfL I i).toNat) with
    | none =>
      obtain ⟨m', h'⟩ := proxy_rev s (cdOfL I) I.length 0 p v (QG X w) (w p).stor (hashW X w) _ (xsW w)
        (DG X w p v) hs hD
      have := reach7_halted_unique _ _ _ _ _ _ _ _ _ _ (fun _ => by simp) (fun _ => by simp) h h'
      simp at this
    | some out =>
      obtain ⟨m', h'⟩ := proxy_ret s (cdOfL I) I.length 0 p v (QG X w) (w p).stor (hashW X w) _ (xsW w)
        (DG X w p v) hs out hD
      have := reach7_halted_unique _ _ _ _ _ _ _ _ _ _ (fun _ => by simp) (fun _ => by simp) h h'
      simp only [Prod.mk.injEq, Res.ret.injEq] at this
      rw [this.1.1]
      have hD' : (outD X w p v s (inpL I)).join = some out := hD
      rw [outD_inpL, Option.join_eq_some_iff] at hD'
      exact hD'
  · intro h
    have hD : DG X w p v s ((List.range I.length).map fun i => (cdOfL I i).toNat) = some B := by
      show (outD X w p v s (inpL I)).join = some B
      rw [outD_inpL, h]; rfl
    obtain ⟨m', h'⟩ := proxy_ret s (cdOfL I) I.length 0 p v (QG X w) (w p).stor (hashW X w) _ (xsW w)
      (DG X w p v) hs B hD
    exact ⟨m', B, h'⟩

/-- **The delegated frame leaves the model ⇒ the transaction to the proxy leaves it.** -/
theorem proxy_wout (X : Ext) (w : World) (p s : Nat) (hs : s < 2 ^ 160) (hp : (w p).code = proxyU s)
    (I : List Nat) (v : Nat) (h : outD X w p v s I = none) : WOutP X w p I v := by
  unfold WOutP
  rw [topG_proxy X w p s I v hp]
  refine ⟨_, _, _, proxy_pre s (cdOfL I) I.length 0 p v (QG X w) (w p).stor (hashW X w) _ (xsW w)
    (DG X w p v) hs, rfl, 0, s, 0, I.length, 0, 0, [0], rfl, ?_⟩
  show outD X w p v s (readMem (pm1 (cdOfL I) I.length) 0 I.length) = none
  rw [pm1_read]
  show outD X w p v s (inpL I) = none
  rw [outD_inpL, h]

/-! DFQ65G3 behind the proxy. -/

/-- The delegated frame with the patched ideal calls satisfies L3c's hypotheses (as `topHG`). -/
theorem dframe_facts (X : Ext) (w : World) (p s : Nat) (I : List Nat) (v : Nat)
    (CM : CallModelG (L15.topHG X w s I v) (codesOf w) s) :
    RunsCode (frameD X w (patchG s (callI X w 1024)) p s I v) (codesOf w s) ∧
    CallModelG (frameD X w (patchG s (callI X w 1024)) p s I v) (codesOf w) s ∧
    MLDSA.KS.Deploy.ExtCodeOf (frameD X w (patchG s (callI X w 1024)) p s I v) (codesOf w) ∧
    (∀ i, (frameD X w (patchG s (callI X w 1024)) p s I v).cdsize ≤ i →
      (frameD X w (patchG s (callI X w 1024)) p s I v).toEnv.cd i = 0) ∧
    (∀ J, HugeG J.length → (frameD X w (patchG s (callI X w 1024)) p s I v).toEnv.call s (wordBytes markG ++ J) =
      some (shakeM J)) :=
  ⟨⟨fun q => L15.codeFn_eq _ q, fun _ h => h⟩, ⟨CM.straight, CM.self⟩,
    fun b i => L15.frame_extCode X w (patchG s (callI X w 1024)) s I v b i,
    fun i hi => L15.frame_cdz X w (patchG s (callI X w 1024)) s I v i hi, L15.topHG_hhuge X w s I v⟩

theorem keyRegG_frameD (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (p a : Nat)
    (I : List Nat) (v : Nat) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyRegG (frameD X w Q p a I v) W key addr dir) : KeyRegG (frameD X w Q' p a I v) W key addr dir :=
  ⟨K.root, K.addrLt, K.code, K.dirAddr, K.dirTr, K.trLen⟩

theorem abi3_frameD (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (p a : Nat) (I : List Nat)
    (v po so sl : Nat) (A : Abi3 (frameD X w Q p a I v) po so sl) : Abi3 (frameD X w Q' p a I v) po so sl :=
  ⟨A.sel, A.value, A.size, A.head, A.hpo, A.hso, A.hpk, A.hsl, A.pob, A.sob⟩

theorem abi4_frameD (X : Ext) (w : World) (Q Q' : Nat → List Nat → Option (List Nat)) (p a : Nat) (I : List Nat)
    (v po mo so co ml sl cl : Nat) (A : Abi4 (frameD X w Q p a I v) po mo so co ml sl cl) :
    Abi4 (frameD X w Q' p a I v) po mo so co ml sl cl :=
  ⟨A.sel, A.value, A.size, A.head, A.hpo, A.hmo, A.hso, A.hco, A.hpk, A.hml, A.hsl, A.hcl, A.pob, A.mob, A.sob, A.cob⟩

/-- The deployment of DFQ65G3 with the devnet's init code (artifact ++ tag) in the world model. -/
theorem worldT (X : Ext) (w0 : World) (creator : Nat) (L tag : List Nat) (hL : codeOf L = L3c.G3.initCode)
    (hlen : L.length = binLen) (s : Nat) (w1 : World) (hd : Deployed X w0 creator (L ++ tag) 0 s w1) (w2 : World)
    (hk : CodeKept w1 w2) :
    L15.DeployG X w0 s (L ++ tag) w2 (initT tag) L3c.G3.TOP L3c.G3.N L3c.G3.ps :=
  L15.worldG X w0 creator (L ++ tag) _ _ _ _ (codeOf_tagged L tag hL hlen)
    (fun C D out made h => deployT_returns tag C D out made h) (by decide) s w1 hd w2 hk

/-- **DFQ65G3 behind the EIP-1167 proxy, as deployed on HegotaDevnet** (`verify(bytes,bytes32,bytes)`):
    DFQ65G3 created at s from the init code `L ++ tag` (L: the artifact DFQ65G3.bin), the proxy to s at p (any
    later world w2 whose codes are kept), the proxy's storage registers the key (slot 0 = root slab): the
    transaction that calls the proxy returns the success word ⇒ FIPS 204 (and Anthropic's ML_DSA.Verify) accepts;
    FIPS 204 accepts ⇒ it returns the success word, or leaves the model. -/
theorem dfq65g3_proxy_correct (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : Ext) (w0 : World) (creator : Nat) (L tag : List Nat) (hL : codeOf L = L3c.G3.initCode)
    (hlen : L.length = binLen)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator (L ++ tag) 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (p : Nat) (hp : (w2 p).code = proxyU s)
    (I : List Nat) (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyRegG (frameD X w2 (QG X w2) p s I v) (codesOf w2) key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 (frameD X w2 (QG X w2) p s I v) po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → cdOfL I (36 + i) = msg.getD i 0)
    (hs : SigAt (cdOfL I) (4 + so + 32) sig) :
    ((WRetP X w2 p I v (wordBytes Host.OKW) → FIPS204.Verdict .l65 pk msg sig [] true) ∧
      (FIPS204.Verdict .l65 pk msg sig [] true → WRetP X w2 p I v (wordBytes Host.OKW) ∨ WOutP X w2 p I v)) ∧
    ((WRetP X w2 p I v (wordBytes Host.OKW) → L7.AVerify .l65 pk msg sig [] = some true) ∧
      (L7.AVerify .l65 pk msg sig [] = some true → WRetP X w2 p I v (wordBytes Host.OKW) ∨ WOutP X w2 p I v)) := by
  have Dp := worldT X w0 creator L tag hL hlen s w1 hd w2 hk
  have hsl : s < 2 ^ 160 := Dp.ctor.self
  have hsl' : s < 2 ^ 256 := by omega
  have CM := L15.callModelG_world X w2 s I v (fun cd => by rw [Dp.code]; exact L15.rtG3_exec s cd)
    (L15.rtG3_marked X w2 s hsl' Dp.code)
  obtain ⟨hE, CM', hX, hcdz, hhuge⟩ := dframe_facts X w2 p s I v CM
  have H := dfq65g3T_correct_deployed pk key hkey hpk tag _ Dp.ctor _ _ Dp.ret _ Dp.inst _ hE CM' hX hcdz hhuge
    addr dir (keyRegG_frameD X w2 _ _ p s I v _ key addr dir K) po so msg sig (abi3_frameD X w2 _ _ p s I v po so _ A)
    hml hm hs
  have h3b : ∀ q, Start (fun q => (codesOf w2 s).getD q 0) q → (codesOf w2 s).getD q 0 ≠ 0x3b := by
    rw [Dp.code]; exact L15.rtG3_noExt s
  have tr : ∀ P : Prop, (Ends (frameD X w2 (patchG s (callI X w2 1024)) p s I v) (.ret (wordBytes Host.OKW)) ↔ P) →
      (WRetP X w2 p I v (wordBytes Host.OKW) → P) ∧ (P → WRetP X w2 p I v (wordBytes Host.OKW) ∨ WOutP X w2 p I v) := by
    intro P hP
    have G := delegate_iff X w2 _ (L15.patchG_small s _) p s I v _ (Host.wordBytes_lt _) P h3b hP
    refine ⟨fun hw => G.1 ((proxy_wret X w2 p s hsl hp I v _).1 hw), fun hp' => ?_⟩
    rcases G.2 hp' with e | e
    · exact Or.inl ((proxy_wret X w2 p s hsl hp I v _).2 e)
    · exact Or.inr (proxy_wout X w2 p s hsl hp I v e)
  exact ⟨tr _ H.1, tr _ H.2⟩

/-- **DFQ65G3 behind the proxy, context entry** (`verify(bytes,bytes,bytes,bytes)`). -/
theorem dfq65g3_proxy_correct_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (X : Ext) (w0 : World) (creator : Nat) (L tag : List Nat) (hL : codeOf L = L3c.G3.initCode)
    (hlen : L.length = binLen)
    (s : Nat) (w1 : World) (hd : Deployed X w0 creator (L ++ tag) 0 s w1) (w2 : World) (hk : CodeKept w1 w2)
    (p : Nat) (hp : (w2 p).code = proxyU s)
    (I : List Nat) (v : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyRegG (frameD X w2 (QG X w2) p s I v) (codesOf w2) key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes)
    (A : Abi4 (frameD X w2 (QG X w2) p s I v) po mo so co msg.length sig.length ctx.length)
    (hm : SigAt (cdOfL I) (4 + mo + 32) msg) (hs : SigAt (cdOfL I) (4 + so + 32) sig)
    (hc' : SigAt (cdOfL I) (4 + co + 32) ctx) :
    ((WRetP X w2 p I v (wordBytes 1) → FIPS204.Verdict .l65 pk msg sig ctx true) ∧
      (FIPS204.Verdict .l65 pk msg sig ctx true → WRetP X w2 p I v (wordBytes 1) ∨ WOutP X w2 p I v)) ∧
    ((WRetP X w2 p I v (wordBytes 1) → L7.AVerify .l65 pk msg sig ctx = some true) ∧
      (L7.AVerify .l65 pk msg sig ctx = some true → WRetP X w2 p I v (wordBytes 1) ∨ WOutP X w2 p I v)) := by
  have Dp := worldT X w0 creator L tag hL hlen s w1 hd w2 hk
  have hsl : s < 2 ^ 160 := Dp.ctor.self
  have hsl' : s < 2 ^ 256 := by omega
  have CM := L15.callModelG_world X w2 s I v (fun cd => by rw [Dp.code]; exact L15.rtG3_exec s cd)
    (L15.rtG3_marked X w2 s hsl' Dp.code)
  obtain ⟨hE, CM', hX, hcdz, hhuge⟩ := dframe_facts X w2 p s I v CM
  have H := dfq65g3T_correct_deployed_ctx pk key hkey hpk tag _ Dp.ctor _ _ Dp.ret _ Dp.inst _ hE CM' hX hcdz hhuge
    addr dir (keyRegG_frameD X w2 _ _ p s I v _ key addr dir K) po mo so co msg sig ctx
    (abi4_frameD X w2 _ _ p s I v po mo so co _ _ _ A) hm hs hc'
  have h3b : ∀ q, Start (fun q => (codesOf w2 s).getD q 0) q → (codesOf w2 s).getD q 0 ≠ 0x3b := by
    rw [Dp.code]; exact L15.rtG3_noExt s
  have tr : ∀ P : Prop, (Ends (frameD X w2 (patchG s (callI X w2 1024)) p s I v) (.ret (wordBytes 1)) ↔ P) →
      (WRetP X w2 p I v (wordBytes 1) → P) ∧ (P → WRetP X w2 p I v (wordBytes 1) ∨ WOutP X w2 p I v) := by
    intro P hP
    have G := delegate_iff X w2 _ (L15.patchG_small s _) p s I v _ (Host.wordBytes_lt _) P h3b hP
    refine ⟨fun hw => G.1 ((proxy_wret X w2 p s hsl hp I v _).1 hw), fun hp' => ?_⟩
    rcases G.2 hp' with e | e
    · exact Or.inl ((proxy_wret X w2 p s hsl hp I v _).2 e)
    · exact Or.inr (proxy_wout X w2 p s hsl hp I v e)
  exact ⟨tr _ H.1, tr _ H.2⟩

end L23b
