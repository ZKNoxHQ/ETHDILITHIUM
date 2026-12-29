/- SPDX-License-Identifier: MIT
   L23b: **the EIP-1167 minimal proxy** (45 bytes) that HegotaDevnet's `ZKNOX_mldsa65p_slab_7913` installs for each
   key (`_instanceInit`: `363d3d373d3d3d363d73 ‖ implementation ‖ 5af43d82803e903d91602b57fd5bf3`).

   `proxyU impl`: the runtime. `proxy_ret`: in a frame running it (Evm7), if the delegated call of `impl` on the
   frame's calldata (`inpOf E`: the |cd| bytes of the calldata) returns `out`, the frame returns `out` (verbatim);
   `proxy_rev`: if it does not return, the frame reverts (with empty data in this model). `proxy_iff`: the frame
   returns B ⇔ the delegated call returns B. -/
import L23b.Evm7
import L15.World
import L15.Calls
import MLDSA.KS.Deploy.Host
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L23b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5
open MLDSA.KS.Deploy (isJD)
open L15 (codeFn)

/-- The 45-byte runtime of the EIP-1167 proxy to `impl`. -/
def proxyU (impl : Nat) : List UInt8 :=
  [0x36, 0x3d, 0x3d, 0x37, 0x3d, 0x3d, 0x3d, 0x36, 0x3d, 0x73] ++ be 20 impl ++
    [0x5a, 0xf4, 0x3d, 0x82, 0x80, 0x3e, 0x90, 0x3d, 0x91, 0x60, 0x2b, 0x57, 0xfd, 0x5b, 0xf3]

theorem proxyU_length (impl : Nat) : (proxyU impl).length = 45 := by
  simp [proxyU, be_length]

theorem gA {α : Type} (l l' : List α) (d : α) (n : Nat) (h : n < l.length) : (l ++ l').getD n d = l.getD n d := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]

theorem gR {α : Type} (l l' : List α) (d : α) (n : Nat) (h : l.length ≤ n) :
    (l ++ l').getD n d = l'.getD (n - l.length) d := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_right h]

/-- The input of the delegated call: the calldata, byte by byte. -/
def inpOf (E : Env3) : List Nat := (List.range E.cdsize).map fun i => (E.toEnv.cd i).toNat

/-- The proxy's bytes with the address replaced by zeros. -/
def pT : List Nat :=
  [0x36, 0x3d, 0x3d, 0x37, 0x3d, 0x3d, 0x3d, 0x36, 0x3d, 0x73, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
   0, 0, 0x5a, 0xf4, 0x3d, 0x82, 0x80, 0x3e, 0x90, 0x3d, 0x91, 0x60, 0x2b, 0x57, 0xfd, 0x5b, 0xf3]

/-- The proxy's code as a function: the address in [10, 30), the fixed bytes elsewhere. -/
def pcF (impl : Nat) : Nat → Nat := fun p => if 10 ≤ p ∧ p < 30 then impl / 256 ^ (29 - p) % 256 else pT.getD p 0

theorem getD_toNat (l : List UInt8) (i : Nat) : (l.getD i 0).toNat = (l.map UInt8.toNat).getD i 0 := by
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_map]
  cases l[i]? <;> rfl

theorem codeFn_proxyU (impl : Nat) : codeFn (proxyU impl) = pcF impl := by
  funext p
  rw [L15.codeFn_eq]
  unfold proxyU pcF
  rw [List.append_assoc]
  simp only [List.map_append]
  have l1 : ([0x36, 0x3d, 0x3d, 0x37, 0x3d, 0x3d, 0x3d, 0x36, 0x3d, 0x73] : List UInt8).map UInt8.toNat =
      [0x36, 0x3d, 0x3d, 0x37, 0x3d, 0x3d, 0x3d, 0x36, 0x3d, 0x73] := rfl
  have l3 : ([0x5a, 0xf4, 0x3d, 0x82, 0x80, 0x3e, 0x90, 0x3d, 0x91, 0x60, 0x2b, 0x57, 0xfd, 0x5b, 0xf3] : List UInt8).map
      UInt8.toNat = [0x5a, 0xf4, 0x3d, 0x82, 0x80, 0x3e, 0x90, 0x3d, 0x91, 0x60, 0x2b, 0x57, 0xfd, 0x5b, 0xf3] := rfl
  have hb : ((be 20 impl).map UInt8.toNat).length = 20 := by simp [be_length]
  rw [l1, l3]
  have pTe : pT = [0x36, 0x3d, 0x3d, 0x37, 0x3d, 0x3d, 0x3d, 0x36, 0x3d, 0x73] ++
      (List.replicate 20 0 ++ [0x5a, 0xf4, 0x3d, 0x82, 0x80, 0x3e, 0x90, 0x3d, 0x91, 0x60, 0x2b, 0x57, 0xfd, 0x5b, 0xf3]) :=
    rfl
  have hl1 : ([0x36, 0x3d, 0x3d, 0x37, 0x3d, 0x3d, 0x3d, 0x36, 0x3d, 0x73] : List Nat).length = 10 := rfl
  have hr : (List.replicate 20 (0 : Nat)).length = 20 := by simp
  rw [pTe]
  by_cases h1 : p < 10
  · rw [if_neg (by omega), gA _ _ _ _ (by rw [hl1]; exact h1), gA _ _ _ _ (by rw [hl1]; exact h1)]
  · rw [gR _ (List.map UInt8.toNat (be 20 impl) ++ _) _ _ (by rw [hl1]; omega),
      gR _ (List.replicate 20 0 ++ _) _ _ (by rw [hl1]; omega), hl1]
    by_cases h2 : p < 30
    · rw [if_pos ⟨by omega, h2⟩, gA (List.map UInt8.toNat (be 20 impl)) _ _ _ (by rw [hb]; omega),
        MLDSA.KS.Deploy.be_getD 20 impl (p - 10) (by omega), show 20 - 1 - (p - 10) = 29 - p by omega]
    · rw [if_neg (by omega), gR (List.map UInt8.toNat (be 20 impl)) _ _ _ (by rw [hb]; omega),
        gR (List.replicate 20 0) _ _ _ (by rw [hr]; omega), hb, hr]

theorem push20_val (impl : Nat) (himpl : impl < 2 ^ 160) : wordN 20 (pcF impl) 10 = impl := by
  have e := wordN_code (pcF impl) (be 20 impl) 10 (fun i hi => by
    rw [be_length] at hi
    unfold pcF
    rw [if_pos ⟨by omega, by omega⟩, getD_toNat, MLDSA.KS.Deploy.be_getD 20 impl i hi,
      show 29 - (10 + i) = 20 - 1 - i by omega])
  rw [be_length, big_be, Nat.mod_eq_of_lt himpl] at e
  exact e

theorem readMem_writeMem0 (m : Nat → Nat) (o : List Nat) : readMem (writeMem m 0 o) 0 o.length = o := by
  apply List.ext_getElem
  · simp [readMem]
  · intro i h1 h2
    simp only [readMem, List.getElem_map, List.getElem_range, writeMem]
    rw [if_pos ⟨Nat.zero_le _, by simp; omega⟩, Nat.zero_add, Nat.sub_zero, List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem h2]
    rfl

theorem wS (c : Nat → Nat) (f pc t o pc' : Nat) (h1 : pc ≠ t) (h2 : ¬ t < pc) (ho : c pc = o)
    (hn : pc + MLDSA.KS.Deploy.opLen o = pc') : MLDSA.KS.Deploy.walk c (f + 1) pc t = MLDSA.KS.Deploy.walk c f pc' t := by
  show (if pc = t then true else if t < pc then false else _) = _
  rw [if_neg h1, if_neg h2, ho, hn]

/-- The proxy's JUMPDEST (0x2b) is a jump destination of the EVM, whatever the address. -/
theorem proxy_jd (impl : Nat) : isJD (pcF impl) 0x2b = true := by
  unfold MLDSA.KS.Deploy.isJD
  rw [wS _ _ 0 43 0x36 1 (by decide) (by decide) rfl rfl,
    wS _ _ 1 43 0x3d 2 (by decide) (by decide) rfl rfl,
    wS _ _ 2 43 0x3d 3 (by decide) (by decide) rfl rfl,
    wS _ _ 3 43 0x37 4 (by decide) (by decide) rfl rfl,
    wS _ _ 4 43 0x3d 5 (by decide) (by decide) rfl rfl,
    wS _ _ 5 43 0x3d 6 (by decide) (by decide) rfl rfl,
    wS _ _ 6 43 0x3d 7 (by decide) (by decide) rfl rfl,
    wS _ _ 7 43 0x36 8 (by decide) (by decide) rfl rfl,
    wS _ _ 8 43 0x3d 9 (by decide) (by decide) rfl rfl,
    wS _ _ 9 43 0x73 30 (by decide) (by decide) rfl rfl,
    wS _ _ 30 43 0x5a 31 (by decide) (by decide) rfl rfl,
    wS _ _ 31 43 0xf4 32 (by decide) (by decide) rfl rfl,
    wS _ _ 32 43 0x3d 33 (by decide) (by decide) rfl rfl,
    wS _ _ 33 43 0x82 34 (by decide) (by decide) rfl rfl,
    wS _ _ 34 43 0x80 35 (by decide) (by decide) rfl rfl,
    wS _ _ 35 43 0x3e 36 (by decide) (by decide) rfl rfl,
    wS _ _ 36 43 0x90 37 (by decide) (by decide) rfl rfl,
    wS _ _ 37 43 0x3d 38 (by decide) (by decide) rfl rfl,
    wS _ _ 38 43 0x91 39 (by decide) (by decide) rfl rfl,
    wS _ _ 39 43 0x60 41 (by decide) (by decide) rfl rfl,
    wS _ _ 41 43 0x57 42 (by decide) (by decide) rfl rfl,
    wS _ _ 42 43 0xfd 43 (by decide) (by decide) rfl rfl]
  rfl

section run
variable (impl : Nat) (cd : Nat → UInt8) (cs gas self cv : Nat) (Q : Nat → List Nat → Option (List Nat))
  (sl ch : Nat → Nat) (ec : Nat → Nat → Nat) (xs : Nat → Nat) (D : Nat → List Nat → Option (List Nat))

/-- The frame of the proxy (any calldata, gas, address, value, storage and world). -/
def pE : Env3 :=
  { toEnv := { code := pcF impl, jd := isJD (pcF impl), cd := cd, gas := gas, call := Q },
    cdsize := cs, self := self, callvalue := cv, sload := sl, codehash := ch, extcode := ec }

/-- Memory after CALLDATACOPY(0, 0, cs). -/
def pm1 : Nat → Nat := writeMem (fun _ => 0) 0 ((List.range cs).map fun i => (cd (0 + i)).toNat)

theorem pm1_read : readMem (pm1 cd cs) 0 cs = (List.range cs).map fun i => (cd i).toNat := by
  have := readMem_writeMem0 (fun _ => 0) ((List.range cs).map fun i => (cd (0 + i)).toNat)
  simp only [List.length_map, List.length_range] at this
  unfold pm1
  rw [this]
  simp only [Nat.zero_add]

/-- From the start to the DELEGATECALL (pc 31). -/
theorem proxy_pre (himpl : impl < 2 ^ 160) :
    Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D L15.start5
      ((.run ⟨31, [gas, impl, 0, cs, 0, 0, 0], pm1 cd cs, 0⟩, grow 0 0 cs), []) := by
  let E := pE impl cd cs gas self cv Q sl ch ec
  have s0 : Reach7 E xs D L15.start5 ((.run ⟨1, [cs], fun _ => 0, 0⟩, 0), []) := reach7_step rfl
  have s1 : Reach7 E xs D ((.run ⟨1, [cs], fun _ => 0, 0⟩, 0), []) ((.run ⟨2, [0, cs], fun _ => 0, 0⟩, 0), []) :=
    reach7_step rfl
  have s2 : Reach7 E xs D ((.run ⟨2, [0, cs], fun _ => 0, 0⟩, 0), []) ((.run ⟨3, [0, 0, cs], fun _ => 0, 0⟩, 0), []) :=
    reach7_step rfl
  have s3 : Reach7 E xs D ((.run ⟨3, [0, 0, cs], fun _ => 0, 0⟩, 0), [])
      ((.run ⟨4, [], pm1 cd cs, 0⟩, grow 0 0 cs), []) := reach7_step rfl
  have s4 : Reach7 E xs D ((.run ⟨4, [], pm1 cd cs, 0⟩, grow 0 0 cs), [])
      ((.run ⟨9, [0, cs, 0, 0, 0], pm1 cd cs, 0⟩, grow 0 0 cs), []) :=
    ⟨5, rfl⟩
  have e5 : step7 E xs D ((.run ⟨9, [0, cs, 0, 0, 0], pm1 cd cs, 0⟩, grow 0 0 cs), []) =
      ((.run ⟨30, [wordN 20 (pcF impl) 10, 0, cs, 0, 0, 0], pm1 cd cs, 0⟩, grow 0 0 cs), []) := rfl
  rw [push20_val impl himpl] at e5
  have s6 : Reach7 E xs D ((.run ⟨30, [impl, 0, cs, 0, 0, 0], pm1 cd cs, 0⟩, grow 0 0 cs), [])
      ((.run ⟨31, [gas, impl, 0, cs, 0, 0, 0], pm1 cd cs, 0⟩, grow 0 0 cs), []) := reach7_step rfl
  exact reach7_trans s0 (reach7_trans s1 (reach7_trans s2 (reach7_trans s3 (reach7_trans s4
    (reach7_trans (reach7_step e5) s6)))))

theorem pr_e1 (out : List Nat) (hD : D impl ((List.range cs).map fun i => (cd i).toNat) = some out) :
    step7 (pE impl cd cs gas self cv Q sl ch ec) xs D
      ((.run ⟨31, [gas, impl, 0, cs, 0, 0, 0], pm1 cd cs, 0⟩, grow 0 0 cs), []) =
      ((.run ⟨32, [1, 0], writeMem (pm1 cd cs) 0 (out.take 0), out.length⟩, grow (grow (grow 0 0 cs) 0 cs) 0 0), out) := by
  show (if pcF impl 31 = 0xf4 then _ else _) = _
  rw [if_pos (show pcF impl 31 = 0xf4 from rfl)]
  simp only
  rw [pm1_read, hD]

theorem pr_s2 (out : List Nat) (M : Nat → Nat) (m : Nat) :
    Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨32, [1, 0], M, out.length⟩, m), out)
      ((.run ⟨35, [0, 0, out.length, 1, 0], M, out.length⟩, m), out) := ⟨3, rfl⟩

theorem pr_e3 (out : List Nat) (M : Nat → Nat) (m : Nat) :
    step7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨35, [0, 0, out.length, 1, 0], M, out.length⟩, m), out) =
      ((.run ⟨36, [1, 0], writeMem M 0 out, out.length⟩, grow m 0 out.length), out) := by
  have c35 : pcF impl 35 = 0x3e := rfl
  show (if pcF impl 35 = 0xf4 then _ else _) = _
  rw [if_neg (by rw [c35]; decide)]
  show (if pcF impl 35 = 0x3b then _ else _) = _
  rw [if_neg (by rw [c35]; decide)]
  show (if pcF impl 35 = 0x3e then _ else _) = _
  rw [if_pos c35]
  simp only
  rw [if_pos (by omega), List.drop_zero, List.take_length]

theorem pr_s4 (out : List Nat) (M : Nat → Nat) (m : Nat) :
    Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨36, [1, 0], M, out.length⟩, m), out)
      ((.run ⟨41, [0x2b, 1, 0, out.length], M, out.length⟩, m), out) := by
  have t1 : Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨36, [1, 0], M, out.length⟩, m), out)
      ((.run ⟨37, [0, 1], M, out.length⟩, m), out) := ⟨1, rfl⟩
  have t2 : Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨37, [0, 1], M, out.length⟩, m), out)
      ((.run ⟨38, [out.length, 0, 1], M, out.length⟩, m), out) := ⟨1, rfl⟩
  have t3 : Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨38, [out.length, 0, 1], M, out.length⟩, m), out)
      ((.run ⟨39, [1, 0, out.length], M, out.length⟩, m), out) := ⟨1, rfl⟩
  have t4 : Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨39, [1, 0, out.length], M, out.length⟩, m), out)
      ((.run ⟨41, [0x2b, 1, 0, out.length], M, out.length⟩, m), out) := ⟨1, rfl⟩
  exact reach7_trans t1 (reach7_trans t2 (reach7_trans t3 t4))

theorem pr_s5 (out : List Nat) (M : Nat → Nat) (m : Nat) :
    ∃ m', Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨41, [0x2b, 1, 0, out.length], M, out.length⟩, m), out)
      ((.run ⟨43, [0, out.length], M, out.length⟩, m'), out) := by
  have hj : (pE impl cd cs gas self cv Q sl ch ec).toEnv.jd 0x2b = true := by
    have e : (pE impl cd cs gas self cv Q sl ch ec).toEnv.jd = isJD (pcF impl) := by unfold pE; rfl
    rw [e]
    exact proxy_jd impl
  obtain ⟨m5, r5⟩ := run_jumpi_yes (pE impl cd cs gas self cv Q sl ch ec) 41 0x2b 1 [0, out.length] M out.length out
    (show pcF impl 41 = 0x57 from rfl) (by decide) hj m
  exact ⟨m5, reach7_of_reach5 _ xs D _ _ (reach5_of_reach4 _ xs _ _ r5 (by simp)) (by simp)⟩

theorem pr_s6 (out : List Nat) (M : Nat → Nat) (m : Nat) :
    Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D ((.run ⟨43, [0, out.length], M, out.length⟩, m), out)
      ((.ret (readMem M 0 out.length), grow m 0 out.length), out) := ⟨2, rfl⟩

/-- **The proxy returns what the delegated call returns.** -/
theorem proxy_ret (himpl : impl < 2 ^ 160) (out : List Nat)
    (hD : D impl ((List.range cs).map fun i => (cd i).toNat) = some out) :
    ∃ m, Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D L15.start5 ((.ret out, m), out) := by
  have s0 := proxy_pre impl cd cs gas self cv Q sl ch ec xs D himpl
  have s1 := reach7_step (pr_e1 impl cd cs gas self cv Q sl ch ec xs D out hD)
  have s2 := pr_s2 impl cd cs gas self cv Q sl ch ec xs D out (writeMem (pm1 cd cs) 0 (out.take 0))
    (grow (grow (grow 0 0 cs) 0 cs) 0 0)
  have s3 := reach7_step (pr_e3 impl cd cs gas self cv Q sl ch ec xs D out (writeMem (pm1 cd cs) 0 (out.take 0))
    (grow (grow (grow 0 0 cs) 0 cs) 0 0))
  have s4 := pr_s4 impl cd cs gas self cv Q sl ch ec xs D out (writeMem (writeMem (pm1 cd cs) 0 (out.take 0)) 0 out)
    (grow (grow (grow (grow 0 0 cs) 0 cs) 0 0) 0 out.length)
  obtain ⟨m5, s5⟩ := pr_s5 impl cd cs gas self cv Q sl ch ec xs D out
    (writeMem (writeMem (pm1 cd cs) 0 (out.take 0)) 0 out) (grow (grow (grow (grow 0 0 cs) 0 cs) 0 0) 0 out.length)
  have s6 := pr_s6 impl cd cs gas self cv Q sl ch ec xs D out (writeMem (writeMem (pm1 cd cs) 0 (out.take 0)) 0 out) m5
  rw [readMem_writeMem0] at s6
  exact ⟨_, reach7_trans s0 (reach7_trans s1 (reach7_trans s2 (reach7_trans s3 (reach7_trans s4
    (reach7_trans s5 s6)))))⟩

/-- **The proxy reverts when the delegated call does not return.** -/
theorem proxy_rev (himpl : impl < 2 ^ 160)
    (hD : D impl ((List.range cs).map fun i => (cd i).toNat) = none) :
    ∃ m, Reach7 (pE impl cd cs gas self cv Q sl ch ec) xs D L15.start5 ((.rev [], m), []) := by
  let E := pE impl cd cs gas self cv Q sl ch ec
  have s0 := proxy_pre impl cd cs gas self cv Q sl ch ec xs D himpl
  have e1 : step7 E xs D ((.run ⟨31, [gas, impl, 0, cs, 0, 0, 0], pm1 cd cs, 0⟩, grow 0 0 cs), []) =
      ((.run ⟨32, [0, 0], pm1 cd cs, 0⟩, grow (grow (grow 0 0 cs) 0 cs) 0 0), []) := by
    show (if pcF impl 31 = 0xf4 then _ else _) = _
    rw [if_pos (show pcF impl 31 = 0xf4 from rfl)]
    simp only
    rw [pm1_read, hD]
  have s2 : Reach7 E xs D ((.run ⟨32, [0, 0], pm1 cd cs, 0⟩, grow (grow (grow 0 0 cs) 0 cs) 0 0), [])
      ((.rev [], grow (grow (grow (grow 0 0 cs) 0 cs) 0 0) 0 0), []) := ⟨11, rfl⟩
  exact ⟨_, reach7_trans s0 (reach7_trans (reach7_step e1) s2)⟩

end run

end L23b
