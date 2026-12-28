/- SPDX-License-Identifier: MIT
   L2b: the FIPS 204 theorems of DFQ65X2 with the helper given as code on its sponge path too, for the
   lengths proved so far.

   `HelperCallS` is `HelperCall` with the jump destinations of the sponge path (`sJds`, shown to be
   JUMPDEST instructions of the image by `sJds_valid`, S/Dests.lean). `helper_call_short`: a call of the helper on an
   input of fewer than 136 bytes, not 48, returns `shakeK` of the input read as bytes (the callee sees
   each value mod 256). The fields `shake`, `shakeLen` and `shakeBytes` of `HostEnv` are then built
   for `shakeH` (the helper's answer as a function: `shakeK` on 800 bytes, `shakeK` of the bytes
   otherwise), from the code on the covered lengths and from the hypothesis `hrest` on the others.
   `dfq65x2_verify_nist_code2` and `dfq65x2_verify_ctx_nist_code2` are `dfq65x2_verify_nist` and
   `dfq65x2_verify_ctx_nist` with `HostEnv` replaced by `HostEnvC` (`HostEnv` without the three
   fields on the helper's answers) and `PermEnv` by the code of the helper. -/
import MLDSA.KS.Helper.S.Short
import MLDSA.KS.Helper.S.Dests
import MLDSA.KS.Helper.Main

namespace MLDSA.KS.Helper
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Host
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Rec (RecCode)

/-- `HelperCall` with the jump destinations of the sponge path. -/
structure HelperCallS (E : Env3) (helper : Nat) (callee : List Nat → Env3) : Prop extends HelperCall E helper callee where
  jdS : ∀ K, ∀ d ∈ sJds, (callee K).toEnv.jd d = true

theorem cdOfL_mod (I : List Nat) : cdOfL I = cdOfL (I.map (· % 256)) := by
  funext x
  unfold cdOfL
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
  cases I[x]? with
  | none => rfl
  | some v => exact UInt8.ofNat_mod_size.symm.trans (by simp)

theorem map_mod_bytes (I : List Nat) : ∀ v ∈ I.map (· % 256), v < 256 := by
  intro v hv
  obtain ⟨w, _, rfl⟩ := List.mem_map.1 hv
  exact Nat.mod_lt _ (by decide)

/-- The lengths on which the sponge path of the helper is proved. -/
def CoveredLen (n : Nat) : Prop := n < 136 ∧ n ≠ 48

/-- **A call of the helper on a covered length returns `shakeK` of the input read as bytes.** -/
theorem helper_call_short (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCallS E helper callee)
    (I : List Nat) (hn : CoveredLen I.length) : E.toEnv.call helper I = some (shakeK (I.map (· % 256))) := by
  have hE : HCode (callee I) sJds := ⟨X.code I, X.jdS I⟩
  have h := helper_short (callee I) hE (I.map (· % 256)) (map_mod_bytes I) (by rw [List.length_map]; exact hn.1)
    (by rw [List.length_map]; exact hn.2) (by rw [X.cd, cdOfL_mod]) (by rw [X.size, List.length_map]) 0 []
  obtain ⟨m', bb, hr⟩ := h 0
  exact X.ret I _ m' bb hr

/-- The answer of the helper as a function. -/
def shakeH (I : List Nat) : List Nat := if I.length = 800 then shakeK I else shakeK (I.map (· % 256))

theorem map_mod_of_bytes (I : List Nat) (hI : ∀ v ∈ I, v < 256) : I.map (· % 256) = I := by
  conv => rhs; rw [← List.map_id I]
  exact List.map_congr_left fun v hv => Nat.mod_eq_of_lt (hI v hv)

theorem shakeH_bytes (I : List Nat) (hI : ∀ v ∈ I, v < 256) : shakeH I = shakeK I := by
  unfold shakeH; split
  · rfl
  · rw [map_mod_of_bytes I hI]

theorem toNat_bytes (I : List UInt8) : ∀ v ∈ I.map UInt8.toNat, v < 256 := by
  intro v hv
  obtain ⟨w, _, rfl⟩ := List.mem_map.1 hv
  exact UInt8.toNat_lt _

theorem xofN_shakeH (blocksA n : Nat) : XofN (fips blocksA (n + 1)) shakeH keccakF n where
  h64 I := by rw [shakeH_bytes _ (toNat_bytes I)]; exact (xofN_fips blocksA n).h64 I
  h48 I := by rw [shakeH_bytes _ (toNat_bytes I)]; exact (xofN_fips blocksA n).h48 I
  tape ct := by
    rw [(xofN_fips blocksA n).tape ct]
    unfold tapeN
    rw [shakeH_bytes _ (toNat_bytes ct)]

/-- `HostEnv` without the three fields on the answers of the helper. -/
structure HostEnvC (E : Env3) (key : Key) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCode E impl helper hash fw
  stage : RecCode E T
  glue : CodeAt E.toEnv.code 13182 glueBX
  inv : CodeAt E.toEnv.code 13745 (invCode 3360)
  gjd : ∀ t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat), E.toEnv.jd t = true
  tLt : T < 2^256
  self : SelfCall E fw callee
  helperHash : E.codehash helper = hash
  term : ∃ pad : List UInt8, ∀ I, E.toEnv.call T I = runCode (QTerm.termImage ++ pad) I
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 3 → ∀ i, i < 32 → E.extcode (addr 0) (22074 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (22074 + 96 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (addr cc) I = runCode (MLDSA.KS.Slab.slabCode key 1 cc ++ dir cc) I

/-- The answers of the helper on the lengths other than 800. -/
theorem helper_shake (E : Env3) (helper : Nat) (hc : List Nat → Env3) (Hc : HelperCallS E helper hc)
    (hrest : ∀ I, I.length ≠ 800 → ¬ CoveredLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (I : List Nat) (h : I.length ≠ 800) : E.toEnv.call helper I = some (shakeH I) := by
  unfold shakeH
  rw [if_neg h]
  by_cases hcov : CoveredLen I.length
  · exact helper_call_short E helper hc Hc I hcov
  · exact hrest I h hcov

theorem HostEnvC.toHostEnv {E : Env3} {key : Key} {impl helper hash fw T : Nat} {callee : List Nat → Env3}
    {addr : Nat → Nat} {dir : Nat → List UInt8} (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hc : List Nat → Env3) (Hc : HelperCallS E helper hc)
    (hrest : ∀ I, I.length ≠ 800 → ¬ CoveredLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256)))) :
    HostEnv E key shakeH impl helper hash fw T callee addr dir where
  host := X.host
  stage := X.stage
  glue := X.glue
  inv := X.inv
  gjd := X.gjd
  tLt := X.tLt
  self := X.self
  helperHash := X.helperHash
  shake := helper_shake E helper hc Hc hrest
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

/-- `dfq65x2_verify_nist` with the helper given as code: its 800-byte path and its sponge path on the
    covered lengths; `hrest` states the answers of the helper on the other lengths. -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem dfq65x2_verify_nist_code2 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallS E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hrest : ∀ I, I.length ≠ 800 → ¬ CoveredLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_n_noble (fips blocksA (n + 1)) shakeH keccakF n (xofN_shakeH blocksA n) pk key hkey E impl helper
    hash fw T callee addr dir (X.toHostEnv hcallee Hc hrest) (permEnv_of_code E helper hcallee Hc.toHelperCall hcdz)
    hraw po so msg sig A hml hm hs b ((fips_eq_noble blocksA (n + 1) pk msg sig [] key hkey hpk hc).symm.trans hb)

/-- `dfq65x2_verify_ctx_nist` with the helper given as code (see `dfq65x2_verify_nist_code2`). -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem dfq65x2_verify_ctx_nist_code2 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallS E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hrest : ∀ I, I.length ≠ 800 → ¬ CoveredLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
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
    helper hash fw T callee addr dir (X.toHostEnv hcallee Hc hrest)
    ⟨helper_perm E helper hcallee Hc.toHelperCall, fun S _ i => keccakF_lt S i,
      fun I hI => by unfold shakeH; rw [if_pos hI]; exact squeeze_take _ 64 136 (by decide), hcdz⟩
    hraw po mo so co msg sig ctx A hsl hcl hm hs hc' b
    ((fips_eq_noble blocksA (n + 1) pk msg sig ctx key hkey hpk hc).symm.trans hb)

end MLDSA.KS.Helper
