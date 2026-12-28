/- SPDX-License-Identifier: MIT
   L9: non-vacuity of the environment hypotheses of the FIPS 204 theorems of DFQ65X2.

   `envX2 key cd n v` is a frame (Env3) in which
   * the code is the runtime that the constructor returns (`rtOut`, L3) for self = 1, helper = 2,
     hash = 0 and terminal kernel T = 3, every position is a jump destination;
   * a call of the contract itself (address 1) returns what the forward kernel returns in a fresh frame
     running the same runtime (`kFrame`), a call of the helper (address 2) returns, on 800 bytes, what
     L2's helper image returns in a fresh frame (`hFrame`, model Evm4) and `shakeK I` otherwise, a call
     of T runs `QTerm.termImage`, a call of 4 + cc (cc < 4) runs the slab code of `key`;
   * storage slot 0 holds 4 and the code of account 4 holds the directory (addresses 5, 6, 7 and tr);
   * calldata, its size and the call value are arbitrary (`cd`, `n`, `v`).

   `envX2_hostEnv`, `envX2_permEnv` and `envX2_raw` show that `HostEnv`, `PermEnv` and `RawCode` hold
   together in it, for every calldata. The other hypotheses of `dfq65x2_verify_nist` and its variants
   (`Abi3`, `SigAt`, the message bytes, `hcdz`) only constrain `cd`, `n` and `v`, so they are independent
   of these. The structures that drop fields of `HostEnv` follow: `HostEnvC` (L2b), `RuntimeRest` (L3,
   after the L9 fix of its field `term`), `KeyHelperRest` (L3b), `HelperRest` (L3b). -/
import MLDSA.KS.Deploy.HelperW
import MLDSA.KS.Helper.S.Main2
import L9.MemBytes
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L9
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy

theorem runN4_ret (E : Env3) (B : List Nat) (m : Nat) (buf : List Nat) :
    ∀ n, runN4 E n ((.ret B, m), buf) = ((.ret B, m), buf)
  | 0 => rfl
  | n + 1 => runN4_ret E B m buf n

theorem reach4_ret_unique (E : Env3) (r : (Res × Nat) × List Nat) (B B' : List Nat) (m m' : Nat)
    (b b' : List Nat) (h1 : Reach4 E r ((.ret B, m), b)) (h2 : Reach4 E r ((.ret B', m'), b')) : B = B' := by
  obtain ⟨x, hx⟩ := h1
  obtain ⟨y, hy⟩ := h2
  rcases Nat.le_total x y with hxy | hxy
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hxy
    rw [runN4_add, hx, runN4_ret] at hy
    cases hy; rfl
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le hxy
    rw [runN4_add, hy, runN4_ret] at hx
    cases hx; rfl

/-- The runtime of the deployed contract for self 1, helper 2, hash 0, T 3. -/
def rtX : List Nat := rtOut 2 1 0 3

/-- The frame of a call of the contract by itself with calldata K. -/
def kFrame (K : List Nat) : Env3 :=
  { toEnv := { code := fun p => rtX.getD p 0, jd := fun _ => true, cd := cdOfL K, gas := 0,
               call := fun _ _ => none },
    cdsize := K.length, self := 1 }

/-- The frame of a call of the helper with calldata K. -/
def hFrame (K : List Nat) : Env3 :=
  { toEnv := { code := fun p => helperImg.getD p 0, jd := fun _ => true, cd := cdOfL K, gas := 0,
               call := fun _ _ => none },
    cdsize := K.length, self := 2 }

def start3 : Res × Nat := (.run ⟨0, [], fun _ => 0, 0⟩, 0)
def start4 : (Res × Nat) × List Nat := ((.run ⟨0, [], fun _ => 0, 0⟩, 0), [])

open Classical in
/-- What the kernel frame returns (none if it does not return). -/
noncomputable def selfAns (K : List Nat) : Option (List Nat) :=
  if h : ∃ B m', Reach3 (kFrame K) start3 (.ret B, m') then some (Classical.choose h) else none

open Classical in
/-- What the helper frame returns (none if it does not return). -/
noncomputable def helperAns (K : List Nat) : Option (List Nat) :=
  if h : ∃ B m' b', Reach4 (hFrame K) start4 ((.ret B, m'), b') then some (Classical.choose h) else none

theorem selfAns_spec (K B : List Nat) (m' : Nat) (h : Reach3 (kFrame K) start3 (.ret B, m')) :
    selfAns K = some B := by
  have hx : ∃ B m', Reach3 (kFrame K) start3 (.ret B, m') := ⟨B, m', h⟩
  unfold selfAns
  rw [dif_pos hx]
  obtain ⟨m0, h0⟩ := Classical.choose_spec hx
  rw [reach3_ret_unique _ _ _ _ _ _ h0 h]

theorem helperAns_spec (K B : List Nat) (m' : Nat) (b' : List Nat) (h : Reach4 (hFrame K) start4 ((.ret B, m'), b')) :
    helperAns K = some B := by
  have hx : ∃ B m' b', Reach4 (hFrame K) start4 ((.ret B, m'), b') := ⟨B, m', b', h⟩
  unfold helperAns
  rw [dif_pos hx]
  obtain ⟨m0, b0, h0⟩ := Classical.choose_spec hx
  rw [reach4_ret_unique _ _ _ _ _ _ _ _ h0 h]

/-- The directory in the code of account 4: addresses 5, 6, 7 at 22074, then tr. -/
def dirByte (key : Key) (i : Nat) : Nat :=
  if 22074 ≤ i ∧ i < 22074 + 96 then Dec.bt ((i - 22074) % 32) (5 + (i - 22074) / 32)
  else if 22074 + 96 ≤ i ∧ i < 22074 + 160 then (key.tr.getD (i - 22170) 0).toNat
  else 0

/-- The calls. -/
noncomputable def callX (key : Key) (a : Nat) (I : List Nat) : Option (List Nat) :=
  if a = 1 then selfAns I
  else if a = 2 then (if I.length = 800 then helperAns I else some (Host.shakeK I))
  else if a = 3 then runCode QTerm.termImage I
  else if 4 ≤ a ∧ a < 8 then runCode (Slab.slabCode key 1 (a - 4) ++ []) I
  else none

/-- The frame of `verify`. -/
noncomputable def envX2 (key : Key) (cd : Nat → UInt8) (n v : Nat) : Env3 :=
  { toEnv := { code := fun p => rtX.getD p 0, jd := fun _ => true, cd := cd, gas := 0, call := callX key },
    cdsize := n, self := 1, callvalue := v, sload := fun _ => 4,
    codehash := fun a => if a = 2 then 0 else 1,
    extcode := fun a i => if a = 4 then dirByte key i else 0 }

/-- The same frame where every call of the helper runs its code. -/
noncomputable def envH (key : Key) (cd : Nat → UInt8) (n v : Nat) : Env3 :=
  { envX2 key cd n v with toEnv := { (envX2 key cd n v).toEnv with call := fun a I => if a = 2 then helperAns I else callX key a I } }

def addrX (cc : Nat) : Nat := if cc < 4 then 4 + cc else 0

theorem envX2_call (key : Key) (cd : Nat → UInt8) (n v : Nat) : (envX2 key cd n v).toEnv.call = callX key := rfl

theorem envH_call (key : Key) (cd : Nat → UInt8) (n v : Nat) (a : Nat) (I : List Nat) :
    (envH key cd n v).toEnv.call a I = if a = 2 then helperAns I else callX key a I := rfl

theorem callX_term (key : Key) (I : List Nat) : callX key 3 I = runCode QTerm.termImage I := by
  unfold callX
  rw [if_neg (by decide), if_neg (by decide), if_pos rfl]

theorem callX_slab (key : Key) (cc : Nat) (hcc : cc < 4) (I : List Nat) :
    callX key (addrX cc) I = runCode (Slab.slabCode key 1 cc ++ []) I := by
  unfold callX addrX
  rw [if_pos hcc, if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega),
    show 4 + cc - 4 = cc by omega]

theorem kFrame_byte (K : List Nat) : ByteEnv (kFrame K) :=
  ⟨fun _ _ _ h => by simp [kFrame] at h, fun _ _ => by simp [kFrame]⟩

theorem jdOK_true (F : Env3) (h : F.toEnv.jd = fun _ => true) : JdOK F := fun d _ => by rw [h]

theorem envX2_selfCall (key : Key) (cd : Nat → UInt8) (n v : Nat) :
    Host.SelfCall (envX2 key cd n v) 1 kFrame where
  cd _ := rfl
  size _ := rfl
  code K := kernelCode_of_rt (kFrame K) 2 1 0 3 (fun _ => rfl) (jdOK_true _ rfl) rfl (by decide)
  ret K B m' h := by
    refine ⟨?_, reach3_ret_bytes (kFrame K) (kFrame_byte K) _ 0 (fun _ => (by decide : (0 : Nat) < 256)) B m' h⟩
    show callX key 1 K = some B
    unfold callX
    rw [if_pos rfl]
    exact selfAns_spec K B m' h

theorem dirByte_lt (key : Key) (i : Nat) : dirByte key i < 256 := by
  unfold dirByte
  split
  · unfold Dec.bt; split
    · exact Nat.mod_lt _ (by decide)
    · decide
  · split
    · exact UInt8.toNat_lt _
    · decide

/-- **`HostEnv` holds in `envX2`** (with `H = shakeK`, the hypothesis of `dfq65x2_verify_nist`). -/
theorem envX2_hostEnv (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) :
    Host.HostEnv (envX2 key cd n v) key Host.shakeK 1 2 0 1 3 kFrame addrX (fun _ => []) := by
  have hc : ∀ p, (envX2 key cd n v).toEnv.code p = (rtOut 2 1 0 3).getD p 0 := fun _ => rfl
  have hj : ∀ p, (envX2 key cd n v).toEnv.jd p = true := fun _ => rfl
  exact
  { host := hostCode_of_rt _ 2 1 0 3 hc (by decide) (by decide) (by decide) (fun p _ => hj p) (hj _) (hj _)
    stage := recCode_of_rt _ 2 1 0 3 hc (by decide) (fun p _ => hj p) (hj _)
    glue := (deployed_regions _ _ _ _ _ hc).2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2.2
    inv := deployed_inv 2 1 0 3 _ hc
    gjd := fun t _ => hj t
    tLt := by decide
    self := envX2_selfCall key cd n v
    helperHash := rfl
    shake := fun I hI => by
      show callX key 2 I = _
      unfold callX
      rw [if_neg (by decide), if_pos rfl, if_neg hI]
    shakeLen := Host.shakeK_length
    shakeBytes := Host.shakeK_lt
    term := ⟨[], fun I => by rw [envX2_call, callX_term, List.append_nil]⟩
    root := rfl
    addrLt := fun cc => by
      unfold addrX; split
      · have : cc < 4 := by assumption
        have : 4 + cc < 8 := by omega
        exact Nat.lt_of_lt_of_le this (by decide)
      · exact Nat.two_pow_pos 256
    codeBytes := fun i => by
      show (if (4 : Nat) = 4 then dirByte key i else 0) < 256
      rw [if_pos rfl]; exact dirByte_lt key i
    dirAddr := fun cc hcc i hi => by
      show (if (4 : Nat) = 4 then dirByte key _ else 0) = _
      rw [if_pos rfl]
      unfold dirByte addrX
      rw [if_pos (by omega), if_pos (by omega)]
      congr 1
      · omega
      · omega
    dirTr := fun i hi => by
      show (if (4 : Nat) = 4 then dirByte key _ else 0) = _
      rw [if_pos rfl]
      unfold dirByte
      rw [if_neg (by omega), if_pos (by omega)]
      congr 3
      omega
    trLen := htr
    slab := fun cc hcc I => by rw [envX2_call, callX_slab key cc hcc] }

/-- L2's `HelperCall` for the frame where every call of the helper runs its code. -/
theorem envH_helperCall (key : Key) (cd : Nat → UInt8) (n v : Nat) :
    Helper.HelperCall (envH key cd n v) 2 hFrame where
  cd _ := rfl
  size _ := rfl
  code K p hp := helperImg_getD p hp
  jd _ _ _ := rfl
  ret K B m' buf' h := by
    rw [envH_call, if_pos rfl]
    exact helperAns_spec K B m' buf' h

/-- **`PermEnv` holds in `envX2`**, for calldata that is zero past its size. -/
theorem envX2_permEnv (key : Key) (cd : Nat → UInt8) (n v : Nat) (hcdz : ∀ i, n ≤ i → cd i = 0) :
    Host.PermEnv (envX2 key cd n v) 2 Host.keccakF := by
  have P := Helper.permEnv_of_code (envH key cd n v) 2 hFrame (envH_helperCall key cd n v) hcdz
  refine ⟨fun S hS => ?_, P.lanes, hcdz⟩
  have h := P.perm S hS
  have e1 : (envX2 key cd n v).toEnv.call 2 (Host.encState S) = helperAns (Host.encState S) := by
    rw [envX2_call]
    unfold callX
    rw [if_neg (by decide), if_pos rfl, if_pos (Host.encState_length S)]
  have e2 : (envH key cd n v).toEnv.call 2 (Host.encState S) = helperAns (Host.encState S) := by
    rw [envH_call, if_pos rfl]
  rw [e1, ← e2]; exact h

/-- **The raw challenge path of the kernel** in every frame of a self call (hypothesis `hraw`). -/
theorem kFrame_raw (K : List Nat) : Dec.RawCode (kFrame K) 1037 :=
  rawCode_of_rt (kFrame K) 2 1 0 3 (fun _ => rfl) (jdOK_true _ rfl)

/-- The three environment hypotheses of `dfq65x2_verify_nist` hold together, for any calldata. -/
theorem dfq65x2_env_nonvacuous (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat)
    (hcdz : ∀ i, n ≤ i → cd i = 0) :
    ∃ (E : Env3) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8),
      E.toEnv.cd = cd ∧ E.cdsize = n ∧ E.callvalue = v ∧
      Host.HostEnv E key Host.shakeK 1 2 0 1 3 callee addr dir ∧ Host.PermEnv E 2 Host.keccakF ∧
      ∀ K, Dec.RawCode (callee K) 1037 :=
  ⟨envX2 key cd n v, kFrame, addrX, fun _ => [], rfl, rfl, rfl, envX2_hostEnv key htr cd n v,
    envX2_permEnv key cd n v hcdz, kFrame_raw⟩

/-- `HostEnvC` (L2b) is satisfiable. -/
theorem hostEnvC_nonvacuous (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) :
    Helper.HostEnvC (envX2 key cd n v) key 1 2 0 1 3 kFrame addrX (fun _ => []) :=
  let X := envX2_hostEnv key htr cd n v
  ⟨X.host, X.stage, X.glue, X.inv, X.gjd, X.tLt, X.self, X.helperHash, X.term, X.root, X.addrLt, X.codeBytes,
    X.dirAddr, X.dirTr, X.trLen, X.slab⟩

/-- `RuntimeRest` (L3, with the fixed field `term`) is satisfiable. -/
theorem runtimeRest_nonvacuous (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) :
    RuntimeRest (envX2 key cd n v) key Host.shakeK 1 2 0 1 3 kFrame addrX (fun _ => []) :=
  let X := envX2_hostEnv key htr cd n v
  ⟨X.host.jd, X.host.jt, X.host.jk, X.stage.jd, X.stage.jt, X.inv, X.gjd, X.self, X.helperHash, X.shake,
    X.shakeLen, X.shakeBytes, X.term, X.root, X.addrLt, X.codeBytes, X.dirAddr, X.dirTr, X.trLen, X.slab⟩

/-- `KeyHelperRest` (L3b) is satisfiable. -/
theorem keyHelperRest_nonvacuous (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) :
    KeyHelperRest (envX2 key cd n v) key Host.shakeK 2 addrX (fun _ => []) :=
  let X := envX2_hostEnv key htr cd n v
  ⟨X.shake, X.shakeLen, X.shakeBytes, X.root, X.addrLt, X.codeBytes, X.dirAddr, X.dirTr, X.trLen, X.slab⟩

/-- `HelperRest` (L3b) is satisfiable. -/
theorem helperRest_nonvacuous (key : Key) (htr : key.tr.length = 64) (cd : Nat → UInt8) (n v : Nat) :
    HelperRest (envX2 key cd n v) Host.shakeK 2 :=
  let X := envX2_hostEnv key htr cd n v
  ⟨X.shake, X.shakeLen, X.shakeBytes⟩

end L9
