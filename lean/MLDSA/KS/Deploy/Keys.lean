/- SPDX-License-Identifier: MIT
   L3b: the key contracts in the account model. With EXTCODECOPY reading the code of the account
   (`ExtCodeOf`) and the calls running code (`CallModel.straight`), the hypotheses of `HostEnv` on the key
   contracts (`codeBytes`, `dirAddr`, `dirTr`, `slab`) follow from the codes of the four key contracts and
   the content of the directory of contract 0 (`KeyReg`). `slabCode_length`: a key contract of one slab
   has 22074 bytes of code whatever the key, so its directory starts at 22074. -/
import MLDSA.KS.Deploy.Nist2

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Slab

/-! The length of a slab image does not depend on the immediates. -/

/-- An instruction with its immediate set to 0. -/
def shp : Op → Op
  | .push w _ => .push w 0
  | op => op

theorem enc_shp (op : Op) : (enc (shp op)).length = (enc op).length := by
  cases op <;> simp [shp, enc, Evm.be_length]

theorem assemble_len_shp : ∀ P : List Op, (assemble (P.map shp)).length = (assemble P).length
  | [] => rfl
  | op :: P => by
    have ih := assemble_len_shp P
    simp only [List.map_cons, assemble, List.flatMap_cons, List.length_append, enc_shp] at ih ⊢
    rw [ih]

theorem rowOps_shp (b : Nat) (A T : Nat → Nat) :
    (rowOps b A T).map shp = (rowOps b (fun _ => 0) (fun _ => 0)).map shp := by
  simp [rowOps, shp]

theorem hdrOps_shp (f : Bool) (nl : Nat) (K : Nat × Nat × Nat) :
    (hdrOps f nl K).map shp = (hdrOps f nl (0, 0, 0)).map shp := by
  cases f <;> simp [hdrOps, shp]

theorem rowsOps_shp (u m : Nat) (A T : Nat → Nat → Nat) :
    (rowsOps u m A T).map shp = (rowsOps u m (fun _ _ => 0) (fun _ _ => 0)).map shp := by
  simp only [rowsOps, List.map_append]
  rw [rowOps_shp _ (A 0), rowOps_shp _ (A 1), rowOps_shp _ (A 2), rowOps_shp _ (A 3), rowOps_shp _ (A 4),
    rowOps_shp _ (A 5), rowOps_shp _ (fun _ => 0) (fun _ => 0)]

theorem quartetOps_shp (f : Bool) (u m : Nat) (K : Nat × Nat × Nat) (A T : Nat → Nat → Nat) :
    (quartetOps f u m K A T).map shp = (quartetOps f u m (0, 0, 0) (fun _ _ => 0) (fun _ _ => 0)).map shp := by
  simp only [quartetOps, List.map_append]
  rw [hdrOps_shp, rowsOps_shp]

theorem quartetsOps_shp (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) :
    ∀ (f : Bool) (L : List (Nat × Nat)), (quartetsOps KK AA TT f L).map shp = (quartetsOps zK zH zH f L).map shp
  | _, [] => rfl
  | f, p :: L => by
    simp only [quartetsOps, List.map_append]
    rw [quartetOps_shp, quartetOps_shp _ _ _ (zK _), quartetsOps_shp KK AA TT false L]

theorem slabImage_length (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) :
    (slabImage 1 KK AA TT).length = 22074 := by
  have e : (slabProg 1 KK AA TT).map shp = (slabProg 1 zK zH zH).map shp := by
    simp only [slabProg, List.map_append]
    rw [quartetsOps_shp]
  have h0 : (slabImage 1 zK zH zH).length = 22074 := by
    have := congrArg List.length template_eq1
    rw [List.length_map] at this
    rw [this]; decide +kernel
  unfold slabImage at *
  rw [← assemble_len_shp, e, assemble_len_shp, h0]

theorem slabCode_length (key : Key) (c : Nat) : (slabCode key 1 c).length = 22074 := slabImage_length _ _ _

/-! The key contracts as accounts. -/

/-- EXTCODECOPY of frame E reads the code of the account (0 past its end). -/
def ExtCodeOf (E : Env3) (W : Codes) : Prop := ∀ a i, E.extcode a i = (W a).getD i 0

/-- The registration of the key: slot 0 holds the address of key contract 0; key contract cc (cc < 4) at
    `addr cc` has the code `slabCode key 1 cc ++ dir cc`; the directory of contract 0 holds the addresses of
    contracts 1, 2, 3 (32-byte big-endian words), then tr. -/
structure KeyReg (E : Env3) (W : Codes) (key : Key) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  code : ∀ cc, cc < 4 → W (addr cc) = (slabCode key 1 cc ++ dir cc).map UInt8.toNat
  dirAddr : ∀ cc, cc < 3 → ∀ i, i < 32 → ((dir 0).getD (32 * cc + i) 0).toNat = Dec.bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → ((dir 0).getD (96 + i) 0).toNat = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64

theorem getD_map_toNat (L : List UInt8) (i : Nat) : (L.map UInt8.toNat).getD i 0 = (L.getD i 0).toNat := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
  cases L[i]? <;> rfl

theorem map_ofNat_toNat (L : List UInt8) : (L.map UInt8.toNat).map UInt8.ofNat = L := by
  rw [List.map_map]
  conv => rhs; rw [← List.map_id L]
  apply List.map_congr_left
  intro x _
  simp

/-- The helper's answers, with the key hypotheses replaced by `KeyReg`. -/
structure HelperRest (E : Env3) (H : List Nat → List Nat) (helper : Nat) : Prop where
  shake : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256

theorem keyHelperRest_of_world (E : Env3) (W : Codes) (CM : CallModel E W) (hX : ExtCodeOf E W) (key : Key)
    (H : List Nat → List Nat) (helper : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (K : KeyReg E W key addr dir) (R : HelperRest E H helper) : KeyHelperRest E key H helper addr dir where
  shake := R.shake
  shakeLen := R.shakeLen
  shakeBytes := R.shakeBytes
  root := K.root
  addrLt := K.addrLt
  codeBytes i := by
    rw [hX, K.code 0 (by decide), getD_map_toNat]
    exact UInt8.toNat_lt _
  dirAddr cc hcc i hi := by
    rw [hX, K.code 0 (by decide), getD_map_toNat, List.getD_eq_getElem?_getD, List.getElem?_append_right
      (by rw [slabCode_length]; omega), slabCode_length, show 22074 + 32 * cc + i - 22074 = 32 * cc + i by omega,
      ← List.getD_eq_getElem?_getD]
    exact K.dirAddr cc hcc i hi
  dirTr i hi := by
    rw [hX, K.code 0 (by decide), getD_map_toNat, List.getD_eq_getElem?_getD, List.getElem?_append_right
      (by rw [slabCode_length]; omega), slabCode_length, show 22074 + 96 + i - 22074 = 96 + i by omega,
      ← List.getD_eq_getElem?_getD]
    exact K.dirTr i hi
  trLen := K.trLen
  slab cc hcc I := by
    rw [runCode_of _ _ _ (slabCode_exec key 1 cc (by decide) (by decide) (cdOfL I) (dir cc))]
    apply CM.straight
    rw [K.code cc hcc, map_ofNat_toNat]
    exact slabCode_exec key 1 cc (by decide) (by decide) _ _

/-- **`dfq65x2_verify_nist_deployed2` with the key registered as code** (`KeyReg`, read through
    EXTCODECOPY and calls of the account model). -/
theorem dfq65x2_verify_nist_deployed3 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModel E W) (hX : ExtCodeOf E W) (HH : HelperHash C E W helper)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg E W key addr dir)
    (R : HelperRest E Host.shakeK helper) (Y : Host.PermEnv E helper Host.keccakF)
    (po so : Nat) (msg sig : Bytes) (A : Host.Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : Host.SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Evm4.Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (Host.verdict b), m'), buf') :=
  dfq65x2_verify_nist_deployed2 blocksA n pk key hkey C helper D out T hret W hW E hE CM HH addr dir
    (keyHelperRest_of_world E W CM hX key _ helper addr dir K R) Y po so msg sig A hml hm hs hpk hc b hb

end MLDSA.KS.Deploy
