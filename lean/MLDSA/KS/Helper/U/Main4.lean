/- SPDX-License-Identifier: MIT
   L2d: the FIPS 204 theorems of DFQ65X2 with the helper given as code on every input length that a
   256-bit word can address, without `hrest` (L2b) or `hlong` (L2c).

   `helper_long` (the generic absorb loop, U/Loop.lean with the checks of U/ChecksA.lean and
   U/Tails.lean) covers the lengths of at least 136 bytes other than 800, 832 and 1088, under
   `I.length + 136 < 2^256`. `helper_shake_all` collects it with the paths proved in L2b and L2c.

   `HelperCallB` is `HelperCallS` with the field `ret` stated for the inputs with
   `K.length + 136 < 2^256` only. `HelperCallS` gives it (`HelperCallS.toB`). The bound matters:
   on an input of `2^256 + 800` bytes the dispatch of the helper computes `800 - n mod 2^256 = 0`
   and takes its 800-byte path, which returns `cdsize` bytes; the unbounded `ret` then forces
   an answer of `2^256 + 800` bytes, while `HostEnv.shake` with `HostEnv.shakeLen` asks for 136
   bytes, so `HelperCallS` with any hypothesis stating `HostEnv.shake` on such lengths (L2b's
   `hrest`, L2c's `hlong`) cannot hold. Such inputs cannot occur in the EVM (calldata sizes are
   bounded far below `2^256`); `hhuge` states the answers on them and is the only hypothesis left on
   the answers of the helper. `helperCallB_nonvacuous` shows that `HelperCallB` and `hhuge` hold
   together for an environment. -/
import MLDSA.KS.Helper.T.Main3
import MLDSA.KS.Helper.U.Loop
import MLDSA.KS.Helper.U.ChecksA
import MLDSA.KS.Helper.U.Tails

set_option autoImplicit false

namespace MLDSA.KS.Helper
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- **The generic sponge path of the helper**: on an input of at least 136 bytes, other than 800,
    832 and 1088, with `I.length + 136 < 2^256`, the helper returns `shakeK I`. -/
theorem helper_long (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hn : 136 ≤ I.length) (hb : I.length + 136 < 2 ^ 256)
    (h800 : I.length ≠ 800) (h832 : I.length ≠ 832) (h1088 : I.length ≠ 1088)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) :=
  helper_long_of E hE I hI hn hb h800 h832 h1088 hcd hsz rds buf chkG0_ok chkFull_ok chkTail_all

/-- **The sponge path of the helper on every length but 800** (bounded by `2^256 - 136`). -/
theorem helper_shake_all (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (h800 : I.length ≠ 800) (hb : I.length + 136 < 2 ^ 256)
    (hcd : E.toEnv.cd = cdOfL I) (hsz : E.cdsize = I.length) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨0, [], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  by_cases hs : I.length < 136
  · by_cases h48 : I.length = 48
    · exact helper_48 E hE I hI h48 hcd hsz rds buf
    · exact helper_short E hE I hI hs h48 hcd hsz rds buf
  · by_cases h832 : I.length = 832
    · exact helper_832 E hE I hI h832 hcd hsz rds buf
    · by_cases h1088 : I.length = 1088
      · exact helper_1088 E hE I hI h1088 hcd hsz rds buf
      · exact helper_long E hE I hI (by omega) hb h800 h832 h1088 hcd hsz rds buf

/-- `HelperCallS` with `ret` on the inputs that a 256-bit word can address (with room for a block). -/
structure HelperCallB (E : Env3) (helper : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, ∀ p, p < helperLen → (callee K).toEnv.code p = helperByte p
  jd : ∀ K, ∀ d ∈ rawJds, (callee K).toEnv.jd d = true
  jdS : ∀ K, ∀ d ∈ sJds, (callee K).toEnv.jd d = true
  ret : ∀ K B m' buf', K.length + 136 < 2 ^ 256 →
    Reach4 (callee K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
    E.toEnv.call helper K = some B

theorem HelperCallS.toB {E : Env3} {helper : Nat} {callee : List Nat → Env3} (X : HelperCallS E helper callee) :
    HelperCallB E helper callee :=
  ⟨X.cd, X.size, X.code, X.jd, X.jdS, fun K B m' buf' _ h => X.ret K B m' buf' h⟩

theorem encState_bound (S : Nat → Nat) : (encState S).length + 136 < 2 ^ 256 := by
  rw [encState_length]; decide

/-- `helper_perm` for `HelperCallB`. -/
theorem helper_permB (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCallB E helper callee)
    (S : Nat → Nat) (hS : ∀ i, S i < 2 ^ 64) : E.toEnv.call helper (encState S) = some (encState (keccakF S)) := by
  have hE : HCode (callee (encState S)) rawJds := ⟨X.code _, X.jd _⟩
  have := helper_raw (callee (encState S)) hE S (fun i _ => hS i) (X.cd _) (by rw [X.size, encState_length]) 0 [] 0
  obtain ⟨m', bb, h⟩ := this
  exact X.ret _ _ m' bb (encState_bound S) h

theorem permEnv_of_codeB (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCallB E helper callee)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : PermEnv E helper keccakF :=
  ⟨helper_permB E helper callee X, fun S _ i => keccakF_lt S i, hcdz⟩

/-- **A call of the helper on any length but 800 (bounded) returns `shakeK` of the input as bytes.** -/
theorem helper_call_all (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCallB E helper callee)
    (I : List Nat) (h800 : I.length ≠ 800) (hb : I.length + 136 < 2 ^ 256) :
    E.toEnv.call helper I = some (shakeK (I.map (· % 256))) := by
  have hE : HCode (callee I) sJds := ⟨X.code I, X.jdS I⟩
  have h := helper_shake_all (callee I) hE (I.map (· % 256)) (map_mod_bytes I) (by rw [List.length_map]; exact h800)
    (by rw [List.length_map]; exact hb) (by rw [X.cd, cdOfL_mod]) (by rw [X.size, List.length_map]) 0 []
  obtain ⟨m', bb, hr⟩ := h 0
  exact X.ret I _ m' bb hb hr

/-- The lengths that no 256-bit word can address (with room for a block). -/
def HugeLen (n : Nat) : Prop := 2 ^ 256 ≤ n + 136

/-- The answers of the helper on the lengths other than 800, from the code and `hhuge`. -/
theorem helper_shake4 (E : Env3) (helper : Nat) (hc : List Nat → Env3) (Hc : HelperCallB E helper hc)
    (hhuge : ∀ I, HugeLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (I : List Nat) (h : I.length ≠ 800) : E.toEnv.call helper I = some (shakeH I) := by
  unfold shakeH
  rw [if_neg h]
  by_cases hh : HugeLen I.length
  · exact hhuge I hh
  · exact helper_call_all E helper hc Hc I h (by unfold HugeLen at hh; omega)

theorem HostEnvC.toHostEnv4 {E : Env3} {key : Key} {impl helper hash fw T : Nat} {callee : List Nat → Env3}
    {addr : Nat → Nat} {dir : Nat → List UInt8} (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hc : List Nat → Env3) (Hc : HelperCallB E helper hc)
    (hhuge : ∀ I, HugeLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256)))) :
    HostEnv E key shakeH impl helper hash fw T callee addr dir where
  host := X.host
  stage := X.stage
  glue := X.glue
  inv := X.inv
  gjd := X.gjd
  tLt := X.tLt
  self := X.self
  helperHash := X.helperHash
  shake := helper_shake4 E helper hc Hc hhuge
  shakeLen I := by unfold shakeH; split <;> exact shakeK_length _
  shakeBytes I := by unfold shakeH; split <;> exact shakeK_lt _
  term := X.term
  root := X.root
  addrLt := X.addrLt
  codeBytes := X.codeBytes
  dirAddr := X.dirAddr
  dirTr := X.dirTr
  trLen := X.trLen
  slab := X.slab

/-- **`dfq65x2_verify_nist` with the helper given as code on every length**: no `hrest`, no `hlong`;
    `hhuge` is on the lengths of at least `2^256 - 136` bytes only. -/
theorem dfq65x2_verify_nist_code4 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallB E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hhuge : ∀ I, HugeLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_n_noble (fips blocksA (n + 1)) shakeH keccakF n (xofN_shakeH blocksA n) pk key hkey E impl helper
    hash fw T callee addr dir (X.toHostEnv4 hcallee Hc hhuge) (permEnv_of_codeB E helper hcallee Hc hcdz)
    hraw po so msg sig A hml hm hs b ((fips_eq_noble blocksA (n + 1) pk msg sig [] key hkey hpk hc).symm.trans hb)

/-- `dfq65x2_verify_ctx_nist` with the helper given as code on every length (see `dfq65x2_verify_nist_code4`). -/
theorem dfq65x2_verify_ctx_nist_code4 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallB E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hhuge : ∀ I, HugeLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65x2_verify_ctx_n_noble (fips blocksA (n + 1)) shakeH keccakF n (xofN_shakeH blocksA n) pk key hkey E impl
    helper hash fw T callee addr dir (X.toHostEnv4 hcallee Hc hhuge)
    ⟨helper_permB E helper hcallee Hc, fun S _ i => keccakF_lt S i,
      fun I hI => by unfold shakeH; rw [if_pos hI]; exact squeeze_take _ 64 136 (by decide), hcdz⟩
    hraw po mo so co msg sig ctx A hsl hcl hm hs hc' b
    ((fips_eq_noble blocksA (n + 1) pk msg sig ctx key hkey hpk hc).symm.trans hb)

/-! ### Non-vacuity of `HelperCallB` with `hhuge` -/

/-- A frame running the image of the helper on the input `K`. -/
def calleeW (K : List Nat) : Env3 where
  toEnv := { code := fun p => if p < helperLen then helperByte p else 0,
             jd := fun d => decide (d ∈ rawJds ++ sJds), cd := cdOfL K, gas := 0, call := fun _ _ => none }
  cdsize := K.length
  self := 0

open Classical in
/-- The answer of a run of the helper's image on `K` (when it returns), `shakeK` on the huge lengths. -/
noncomputable def callW (K : List Nat) : Option (List Nat) :=
  if HugeLen K.length then some (shakeK (K.map (· % 256)))
  else if h : ∃ B m' buf', Reach4 (calleeW K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf')
  then some h.choose else none

/-- An environment whose account `1` is the helper. -/
noncomputable def envW : Env3 where
  toEnv := { code := fun _ => 0, jd := fun _ => false, cd := fun _ => 0, gas := 0,
             call := fun a K => if a = 1 then callW K else none }
  cdsize := 0
  self := 0

theorem helperCallB_nonvacuous :
    HelperCallB envW 1 calleeW ∧
    ∀ I, HugeLen I.length → envW.toEnv.call 1 I = some (shakeK (I.map (· % 256))) := by
  refine ⟨⟨fun _ => rfl, fun _ => rfl, fun _ p hp => if_pos hp,
    fun _ d hd => decide_eq_true (List.mem_append_left _ hd),
    fun _ d hd => decide_eq_true (List.mem_append_right _ hd), ?_⟩, ?_⟩
  · intro K B m' buf' hb h
    have hn : ¬ HugeLen K.length := by unfold HugeLen; omega
    have hex : ∃ B m' buf', Reach4 (calleeW K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') :=
      ⟨B, m', buf', h⟩
    show (if (1 : Nat) = 1 then callW K else none) = some B
    rw [if_pos rfl]
    unfold callW
    rw [if_neg hn, dif_pos hex]
    obtain ⟨m2, b2, h2⟩ := hex.choose_spec
    have := reach4_end_unique _ _ _ _ _ _ _ _ h2 h trivial trivial
    rw [Res.ret.inj this]
  · intro I hI
    show (if (1 : Nat) = 1 then callW I else none) = _
    rw [if_pos rfl]
    unfold callW
    rw [if_pos hI]

end MLDSA.KS.Helper
