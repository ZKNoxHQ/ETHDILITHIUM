/- SPDX-License-Identifier: MIT
   L10: the two directions of L1b/L1c (`dfq65x2_verify_iff`, `dfq65x2_verify_ctx_iff` and their
   `_anthropic` forms) for the helper `shakeH`, the function that the SHAKE helper computes when it is given
   by its code (L2b/L2c/L2d: `shakeK (I.map (· % 256))` on every length but 800).

   L1b/L1c state the frame theorems with `HostEnv … shakeK …`. The code of the helper reduces its input
   mod 256 (CALLDATACOPY reads bytes), so on inputs with entries ≥ 256 it answers `shakeK (I.map (· % 256))`,
   which is not `shakeK I`; `HostEnv … shakeK …` cannot be derived from the code, `HostEnv … shakeH …`
   can (`HostEnvC.toHostEnv4`). The proofs of Host/Full.lean and L1c/Reach.lean are generic in the helper
   function H; this file re-runs the steps of L1b/Frame.lean and L1c/Complete.lean with H = `shakeH`,
   using `xofN_shakeH` (L2b) in place of `xofN_fips` and `tapeN_shakeH` (below) for the tape of the
   challenge (the tape is only read on bytes, where `shakeH = shakeK`). -/
import L1c.Complete
import MLDSA.KS.Helper.U.Main4
set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L10
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Host
open MLDSA.KS.Helper (shakeH shakeH_bytes toNat_bytes xofN_shakeH)
open MLDSA.KS.Dec (selector)

/-- The challenge tape read on bytes is the same for `shakeH` and `shakeK`. -/
theorem tapeN_shakeH (n : Nat) (ct : List UInt8) :
    tapeN shakeH keccakF n (ct.map UInt8.toNat) = tapeN shakeK keccakF n (ct.map UInt8.toNat) := by
  unfold tapeN
  rw [shakeH_bytes _ (toNat_bytes ct)]

/-- `Perm800` for `shakeH` from `PermEnv`: on 800 bytes `shakeH` is the sponge of `keccakF`. -/
theorem perm800_shakeH (E : Env3) (helper : Nat) (Y : PermEnv E helper keccakF) :
    Perm800 E shakeH helper keccakF :=
  ⟨Y.perm, Y.lanes, fun I hI => by unfold shakeH; rw [if_pos hI]; exact squeeze_take _ 64 136 (by decide), Y.cdz⟩

/-- `fips_sample_of_tape` for the tape of `shakeH`. -/
theorem fips_sample_of_tapeH (A n : Nat) (ct : Bytes) (c : Nat → Nat)
    (hc : sampleNoble .l65 (Rec.sgnOf (tapeN shakeH keccakF n (ct.map UInt8.toNat)))
      ((tapeN shakeH keccakF n (ct.map UInt8.toNat)).drop 8) = some c) :
    (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1)) ct).isSome := by
  rw [tapeN_shakeH] at hc
  exact fips_sample_of_tape A n ct c hc

/-! Forward direction (L1b/Frame.lean with `shakeH`). -/

theorem verify_fipsH (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA (n + 1)) pk msg sig [] = some b) :
    Ends E (.ret (verdict b)) :=
  dfq65x2_verify_n_noble (fips blocksA (n + 1)) shakeH keccakF n (xofN_shakeH blocksA n) pk key hkey E impl helper hash
    fw T callee addr dir X Y hraw po so msg sig A hml hm hs b hb

theorem verify_ctx_fipsH (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA (n + 1)) pk msg sig ctx = some b) :
    Ends E (.ret (verdictC b)) :=
  dfq65x2_verify_ctx_n_noble (fips blocksA (n + 1)) shakeH keccakF n (xofN_shakeH blocksA n) pk key hkey E impl helper
    hash fw T callee addr dir X (perm800_shakeH E helper Y) hraw po mo so co msg sig ctx A hsl hcl hm hs hc b hb

theorem sound_fipsH (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 (fips blocksA (n + 1)) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false :=
  dfq65x2_verify_sound_n_noble (fips blocksA (n + 1)) shakeH keccakF n (xofN_shakeH blocksA n) pk key hkey E impl
    helper hash fw T callee addr dir X Y hraw hsel h4 hsz hok

theorem ctx_sound_fipsH (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      verifyNoble .l65 (fips blocksA (n + 1)) pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false :=
  dfq65x2_verify_ctx_sound_n_noble (fips blocksA (n + 1)) shakeH keccakF n (xofN_shakeH blocksA n) pk key hkey E impl
    helper hash fw T callee addr dir X (perm800_shakeH E helper Y) hraw hsel h4 hsz hok

theorem verify_verdictH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l65 pk msg sig [] b) :
    Ends E (.ret (verdict b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A', n, hk', -, hv⟩ := verify_lift .l65 a c pk msg sig [] key b hk hpk hb
  exact verify_fipsH A' n pk key hk' E impl helper hash fw T callee addr dir X Y hraw po so msg sig A hml hm hs b hv

theorem verify_ctx_verdictH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l65 pk msg sig ctx b) :
    Ends E (.ret (verdictC b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A', n, hk', -, hv⟩ := verify_lift .l65 a c pk msg sig ctx key b hk hpk hb
  exact verify_ctx_fipsH A' n pk key hk' E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig ctx A hsl
    hcl hm hs hc' b hv

/-! Soundness without condition (L1c/Complete.lean with `shakeH`). -/

theorem sound_completeH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      FIPS204.Verdict .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] true := by
  obtain ⟨a, c', hk⟩ := hkey
  obtain ⟨po, so, hA, -, n, c, hc, -⟩ := dfq65x2_verify_sound_ends key shakeH E impl helper hash fw T callee addr dir X
    keccakF Y hraw hsel h4 hsz hok
  have hs : (FIPS204.SampleInBall .l65 (FIPS204.shake a (n + 1))
      (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome := by
    rw [sigDecode_take]
    exact fips_sample_of_tapeH a n _ c hc
  have hk' := key_at .l65 a c' pk key hk a (n + 1) (Nat.le_refl _)
  obtain ⟨po', so', hA', hne⟩ := sound_fipsH a n pk key hk' E impl helper hash fw T callee addr dir X Y
    hraw hsel h4 hsz hok
  have e : so' = so := hA'.hso.symm.trans hA.hso
  subst e
  exact ⟨po, so', hA, a, n + 1, fips_accept_of_noble a (n + 1) pk _ _ [] key hk' hpk (Nat.zero_le _) hs hne⟩

theorem ctx_sound_completeH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      FIPS204.Verdict .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) true := by
  obtain ⟨a, c', hk⟩ := hkey
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, -, n, c, hc, -⟩ := dfq65x2_verify_ctx_sound_ends key shakeH E impl helper
    hash fw T callee addr dir X keccakF (perm800_shakeH E helper Y) hraw hsel h4 hsz hok
  have hs : (FIPS204.SampleInBall .l65 (FIPS204.shake a (n + 1))
      (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome := by
    rw [sigDecode_take]
    exact fips_sample_of_tapeH a n _ c hc
  have hk' := key_at .l65 a c' pk key hk a (n + 1) (Nat.le_refl _)
  obtain ⟨po', mo', so', co', ml', cl', hA', -, hne⟩ := ctx_sound_fipsH a n pk key hk' E impl helper hash
    fw T callee addr dir X Y hraw hsel h4 hsz hok
  have em : mo' = mo := hA'.hmo.symm.trans hA.hmo
  have es : so' = so := hA'.hso.symm.trans hA.hso
  have ec : co' = co := hA'.hco.symm.trans hA.hco
  subst em es ec
  have eml : ml' = ml := hA'.hml.symm.trans hA.hml
  have ecl : cl' = cl := hA'.hcl.symm.trans hA.hcl
  subst eml ecl
  have hlen : (cdBytes E (4 + co' + 32) cl').length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  exact ⟨po, mo', so', co', ml', cl', hA, hcl, a, n + 1,
    fips_accept_of_noble a (n + 1) pk _ _ _ key hk' hpk hlen hs hne⟩

/-! Both directions. -/

/-- **`dfq65x2_verify_iff` for the helper `shakeH`** (the helper given by its code). -/
theorem verify_iffH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true := by
  constructor
  · intro hok
    obtain ⟨po', so', hA', hv⟩ := sound_completeH pk key hkey hpk E impl helper hash fw T callee addr dir
      X Y hraw A.sel (by have := A.head; omega) A.size hok
    have e : so' = so := hA'.hso.symm.trans A.hso
    subst e
    have hsl : sig.length = 3309 := A.hsl.symm.trans hA'.hsl
    have es : cdBytes E (4 + so' + 32) 3309 = sig := by rw [← hsl]; exact cdBytes_of E _ sig hs
    have em : cdBytes E 36 32 = msg := by
      rw [← hml]
      exact cdBytes_of E 36 msg (fun i hi => hm i (by omega))
    rw [es, em] at hv
    exact hv
  · intro hb
    exact verify_verdictH pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po so msg sig A hml hm hs
      true hb

/-- **`dfq65x2_verify_ctx_iff` for the helper `shakeH`.** -/
theorem verify_ctx_iffH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true := by
  constructor
  · intro hok
    obtain ⟨po', mo', so', co', ml', cl', hA', -, hv⟩ := ctx_sound_completeH pk key hkey hpk E impl helper
      hash fw T callee addr dir X Y hraw A.sel (by have := A.head; omega) A.size hok
    have em : mo' = mo := hA'.hmo.symm.trans A.hmo
    have es : so' = so := hA'.hso.symm.trans A.hso
    have ec : co' = co := hA'.hco.symm.trans A.hco
    subst em es ec
    have eml : ml' = msg.length := hA'.hml.symm.trans A.hml
    have ecl : cl' = ctx.length := hA'.hcl.symm.trans A.hcl
    subst eml ecl
    rw [show (3309 : Nat) = sig.length from hsl.symm, cdBytes_of E _ msg hm, cdBytes_of E _ sig hs,
      cdBytes_of E _ ctx hc'] at hv
    exact hv
  · intro hb
    exact verify_ctx_verdictH pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig
      ctx A hsl hcl hm hs hc' true hb

end L10
