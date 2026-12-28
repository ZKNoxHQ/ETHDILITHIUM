/- SPDX-License-Identifier: MIT
   L12c: the inverse part of the generic ML-DSA-65 matrix kernel is the KS inverse kernel.

   * `mtail_ks`: the matrix kernel's tail (`L12.mtail`, run after the 64 dot groups) is, op for op, the KS inverse
     kernel's header (without its seven PUSH0), six octets and blocks 1-0 with CALLDATALOAD replaced by MLOAD
     (`mOps preM`), its eight columns unchanged except the end of the last one (`colsA`, then `col2End`, which
     stores the two last words at 856 and 1368 where KS keeps them on the stack), then the phase tail `mphase`.
   * `mpre_run`, `mcols_run`: KS's `pre_run`/`cols_run` with the seven registers below the header any values
     z0..z6 (KS: seven PUSH0). The blocks never read them; z4 stays on the stack.
   * `mtail_run`: on memory holding 64 canonical windows y (bytes), the tail reaches `mphase` with KS's memory of
     the last three layers (`memCols`) plus the two stored words.
   * `matrix65_mphase`: the matrix kernel itself, on an input `MatrixIn65`, reaches `mphase` with the windows
     `yA (rawX K Z)` (nist-lean's array after two inverse layers, `L12b.groups65_noble`).
   * `vOf_A2`: KS's model output on those windows is nist-lean's `transformE true (rawX K Z)`.
   * `matrix65_digit`: every 64-bit digit of the words left for the phase tail decodes, with any hint bit, to
     UseHint of `invScaled (transformE true (rawX K Z))` at the coefficient of that digit. -/
import L12c.Sim
import L12c.ColsZ
import L12c.Tail65
import MLDSA.KS.Inv.Kernel
import MLDSA.KS.Inv.Noble
import L12b.Noble2
import L12b.GroupMem65
import L12.Matrix65
set_option autoImplicit false

namespace L12c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-! ### The program -/

/-- KS header without its seven PUSH0, six octets, blocks 1 and 0. -/
def preM : List Op :=
  (hdrOps (fun i => hdrK.getD i 0)).drop 7 ++
  octOps (octB 0) (octKf 0) ++ octOps (octB 1) (octKf 1) ++ octOps (octB 2) (octKf 2) ++
  octOps (octB 3) (octKf 3) ++ octOps (octB 4) (octKf 4) ++ octOps (octB 5) (octKf 5) ++
  blk10Ops (fun i => blk10K.getD i 0)

/-- KS's last column without its last five ops. -/
def col7A : List Op := (col7Ops (fun i => col7K.getD i 0)).take 122

/-- KS's eight columns, the last one cut. -/
def colsA : List Op :=
  col0Ops (fun i => col0K.getD i 0) ++ col1Ops (fun i => col1K.getD i 0) ++ col2Ops (fun i => col2K.getD i 0) ++
  col3Ops (fun i => col3K.getD i 0) ++ col4Ops (fun i => col4K.getD i 0) ++ col5Ops (fun i => col5K.getD i 0) ++
  col6Ops (fun i => col6K.getD i 0) ++ col7A

/-- The end of KS's last column: both words stay on the stack. -/
def ksEnd : List Op := [.dup 2, .dup 2, .sub, .swap 2, .add]

/-- The end of the matrix kernel's last column: both words are stored at 856 and 1368. -/
def col2End : List Op := [.dup 1, .dup 3, .add, .push 2 856, .mstore, .sub, .push 2 1368, .mstore]

set_option maxRecDepth 200000 in
theorem colOpsAll_split : colOpsAll = colsA ++ ksEnd := by decide +kernel

set_option maxRecDepth 200000 in
/-- **The matrix kernel's tail is the KS inverse kernel** with MLOAD for CALLDATALOAD and the last two words stored. -/
theorem mtail_ks : L12.mtail = mOps preM ++ (colsA ++ (col2End ++ mphase)) := by decide +kernel

/-- The 64 input windows. -/
def winL : List Nat := (List.range 64).map fun n => 24 + 32 * n

set_option maxRecDepth 200000 in
theorem wf_preM : wf preM none winL = true := by decide +kernel

set_option maxRecDepth 200000 in
theorem colsA_nocdl : ∀ op ∈ colsA ++ col2End, op ≠ .cdl := by decide +kernel

/-! ### KS's blocks with any registers below the header -/

set_option maxRecDepth 100000 in
theorem hdr6_run (cd : Nat → UInt8) (S : List Nat) (m : Nat → Nat) :
    run cd ((hdrOps (fun i => hdrK.getD i 0)).drop 7) (.running ⟨S, m⟩) =
      .running ⟨SC :: HI :: LO :: L6 :: MX :: L16 :: S, m⟩ := by
  have e : run cd ((hdrOps (fun i => hdrK.getD i 0)).drop 7) (.running ⟨S, m⟩) =
      .running ⟨hdrK.getD 5 0 :: hdrK.getD 4 0 :: hdrK.getD 3 0 :: hdrK.getD 2 0 :: hdrK.getD 1 0 :: hdrK.getD 0 0 :: S, m⟩ :=
    rfl
  have h5 : hdrK.getD 5 0 = SC := by decide +kernel
  have h4 : hdrK.getD 4 0 = HI := by decide +kernel
  have h3 : hdrK.getD 3 0 = LO := by decide +kernel
  have h2 : hdrK.getD 2 0 = L6 := by decide +kernel
  have h1 : hdrK.getD 1 0 = MX := by decide +kernel
  have h0 : hdrK.getD 0 0 = L16 := by decide +kernel
  rw [e, h5, h4, h3, h2, h1, h0]

set_option maxRecDepth 100000 in
theorem oct_run' (cd : Nat → UInt8) (b : Nat) (K : Nat → Nat) (l16 mx l6 lo hi sc z0 z1 z2 z3 z4 z5 z6 : Nat)
    (S : List Nat) (m : Nat → Nat) :
    run cd (octOps b K) (.running ⟨sc :: hi :: lo :: l6 :: mx :: l16 :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: S, m⟩) =
      .running ⟨sc :: hi :: lo :: l6 :: mx :: l16 :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: S,
        mstoreAll m (octStores cd b K l16 mx l6 lo hi sc)⟩ := rfl

set_option maxRecDepth 100000 in
set_option maxHeartbeats 4000000 in
theorem blk10_run' (cd : Nat → UInt8) (m : Nat → Nat) (K : Nat → Nat) (l16 mx l6 lo hi sc z0 z1 z2 z3 z4 z5 z6 : Nat)
    (S : List Nat) :
    run cd (blk10Ops K) (.running ⟨sc :: hi :: lo :: l6 :: mx :: l16 :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: S, m⟩) =
      .running ⟨(blk10Out cd m K l16 mx l6 lo hi sc).1.set 10 z4 ++ S, (blk10Out cd m K l16 mx l6 lo hi sc).2⟩ := rfl

/-- The six registers of the header over the seven registers z. -/
def zStack (z0 z1 z2 z3 z4 z5 z6 : Nat) : List Nat :=
  SC :: HI :: LO :: L6 :: MX :: L16 :: z0 :: z1 :: z2 :: z3 :: z4 :: z5 :: z6 :: []

theorem oct_step' (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (i : Nat) (hi : i < 6)
    (z0 z1 z2 z3 z4 z5 z6 : Nat) (m : Nat → Nat) :
    run cd (octOps (octB i) (octKf i)) (.running ⟨zStack z0 z1 z2 z3 z4 z5 z6, m⟩) =
      .running ⟨zStack z0 z1 z2 z3 z4 z5 z6, mstoreAll m (octSt y i)⟩ := by
  have hs := oct_spec cd (octB i) (octKf i) (octRf i) (xb y (7 - i))
    (fun k hk => (oct_consts i hi k hk).1) (fun k hk => (oct_consts i hi k hk).2) (fun k l => h.lt _ _)
    (fun k hk => by
      rw [oct_base i hi, show 24 + 256 * (7 - i) + 32 * k = 24 + 32 * (8 * (7 - i) + k) by omega]
      exact h.win _ (by omega))
  unfold zStack
  rw [oct_run', hs]
  rfl

theorem blk10_step' (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (z0 z1 z2 z3 z4 z5 z6 : Nat)
    (m : Nat → Nat) :
    run cd (blk10Ops (fun i => blk10K.getD i 0)) (.running ⟨zStack z0 z1 z2 z3 z4 z5 z6, m⟩) =
      .running ⟨(blk10Stack blk10Rf y).set 10 z4, mstoreAll m (blk10Stores blk10Rf y)⟩ := by
  unfold zStack
  rw [blk10_run', blk10_spec cd m _ blk10Rf y (fun k hk => (blk10_consts k hk).1)
    (fun k hk => (blk10_consts k hk).2) (fun k l => h.lt _ _) (fun k hk => h.win k (by omega)), List.append_nil]

/-- KS's `pre_run` with the registers z. -/
theorem mpre_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (m0 : Nat → Nat)
    (z0 z1 z2 z3 z4 z5 z6 : Nat) :
    run cd preM (.running ⟨[z0, z1, z2, z3, z4, z5, z6], m0⟩) =
      .running ⟨(blk10Stack blk10Rf y).set 10 z4, mstoreAll (memOct y m0) (blk10Stores blk10Rf y)⟩ := by
  unfold preM
  simp only [run_append]
  rw [hdr6_run]
  show run cd _ (run cd _ (run cd _ (run cd _ (run cd _ (run cd _ (run cd _
    (.running ⟨zStack z0 z1 z2 z3 z4 z5 z6, m0⟩))))))) = _
  rw [oct_step' cd y h 0 (by decide), oct_step' cd y h 1 (by decide), oct_step' cd y h 2 (by decide),
    oct_step' cd y h 3 (by decide), oct_step' cd y h 4 (by decide), oct_step' cd y h 5 (by decide),
    blk10_step' cd y h]
  unfold memOct
  simp only [mstoreAll_append]

/-- KS's `cols_run` with the registers z: z4 is left where KS leaves its 0. -/
theorem mcols_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (m0 : Nat → Nat)
    (z0 z1 z2 z3 z4 z5 z6 : Nat) :
    run cd colOpsAll (run cd preM (.running ⟨[z0, z1, z2, z3, z4, z5, z6], m0⟩)) =
      .running ⟨[colWord (uu y) 2 3, colWord (uu y) 2 5, z4, W4 (uu y 1 0), W4 (uu y 1 4)], memCols y m0⟩ := by
  unfold colOpsAll
  simp only [run_append]
  rw [mpre_run cd y h m0, show (blk10Stack blk10Rf y).set 10 z4 = [W4 (fun l => uu y 0 4 l + uu y 1 4 l),
    W4 (fun l => uu y 0 4 l - uu y 1 4 l), W4 (uu y 0 0), W4 (uu y 0 5), W4 (uu y 0 7), W4 (uu y 0 3), W4 (uu y 0 6),
    W4 (uu y 0 1), W4 (uu y 0 2), W4 (uu y 1 2), z4, W4 (uu y 1 0), W4 (uu y 1 4)] from rfl,
    show mstoreAll (memOct y m0) (blk10Stores blk10Rf y) = mem0 y m0 from rfl]
  rw [mcolStep0 cd y _ z4 (hm0 y m0)]
  rw [mcolStep1 cd y _ z4 (hm1 y m0)]
  rw [mcolStep2 cd y _ z4 (hm2 y m0)]
  rw [mcolStep3 cd y _ z4 (hm3 y m0)]
  rw [mcolStep4 cd y _ z4 (hm4 y m0)]
  rw [mcolStep5 cd y _ z4 (hm5 y m0)]
  rw [mcolStep6 cd y _ z4 (hm6 y m0)]
  rw [mcolStep7 cd y _ z4 (hm7 y m0)]
  rfl

/-- KS keeps the two last words on the stack; the matrix kernel stores them. -/
theorem endSwap (cd cd' : Nat → UInt8) (r : Result) (t0 t1 : Nat) (rest : List Nat) (M : Nat → Nat)
    (h : run cd ksEnd r = .running ⟨t0 :: t1 :: rest, M⟩) :
    run cd' col2End r = .running ⟨rest, mstore (mstore M 856 t0) 1368 t1⟩ := by
  rcases r with ⟨⟨st, m⟩⟩ | out | _
  · rcases st with _ | ⟨x, _ | ⟨y, st⟩⟩
    · have e : run cd ksEnd (.running ⟨[], m⟩) = .failed := rfl
      rw [e] at h; cases h
    · have e : run cd ksEnd (.running ⟨[x], m⟩) = .failed := rfl
      rw [e] at h; cases h
    · have e : run cd ksEnd (.running ⟨x :: y :: st, m⟩) = .running ⟨wadd y x :: wsub x y :: st, m⟩ := rfl
      rw [e] at h
      simp only [Result.running.injEq, State.mk.injEq, List.cons.injEq] at h
      obtain ⟨⟨rfl, rfl, rfl⟩, rfl⟩ := h
      rfl
  · rw [run_nr _ _ _ (by intro s hs; cases hs)] at h; cases h
  · rw [run_failed] at h; cases h

/-! ### The matrix kernel's tail on memory -/

/-- Calldata holding the bytes of a memory. -/
def cdOf (m : Nat → Nat) : Nat → UInt8 := fun a => UInt8.ofNat (m a)

theorem cdword_cdOf (m : Nat → Nat) (hb : ∀ a, m a < 256) (a : Nat) : cdword (cdOf m) a = wordAt m a := by
  unfold cdword cdOf
  congr 1
  funext i
  rw [UInt8.toNat_ofNat']
  have := hb i
  omega

/-- **The tail of the matrix kernel up to the phase tail**, on a byte memory whose 64 windows at 24 + 32n hold the
    canonical lanes y n 0..3: KS's state after its columns, with z4 for KS's 0 and the two last words stored. -/
theorem mtail_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (m0 : Nat → Nat) (hb : ∀ a, m0 a < 256)
    (hy : ∀ n l, y n l < 8380417) (hw : ∀ n, n < 64 → wordAt m0 (24 + 32 * n) = pk (y n 0) (y n 1) (y n 2) (y n 3))
    (z0 z1 z2 z3 z4 z5 z6 : Nat) :
    run cd L12.mtail (.running ⟨[z0, z1, z2, z3, z4, z5, z6], m0⟩) =
      run cd mphase (.running ⟨[z4, W4 (uu y 1 0), W4 (uu y 1 4)],
        mstore (mstore (memCols y m0) 856 (colWord (uu y) 2 3)) 1368 (colWord (uu y) 2 5)⟩) := by
  have hcd := cdword_cdOf m0 hb
  have hC : CdIn (cdOf m0) y := ⟨hy, fun n hn => (hcd _).trans (hw n hn)⟩
  rw [mtail_ks, run_append, run_append, run_append]
  rw [sim cd (cdOf m0) preM none winL _ m0 wf_preM (fun _ h => by cases h) (fun a _ => (hcd a).symm)]
  have K := mcols_run (cdOf m0) y hC m0 z0 z1 z2 z3 z4 z5 z6
  rw [colOpsAll_split, run_append] at K
  have hn := run_nocdl cd (cdOf m0) colsA (run (cdOf m0) preM (.running ⟨[z0, z1, z2, z3, z4, z5, z6], m0⟩))
    (fun op hop => colsA_nocdl op (List.mem_append_left _ hop))
  rw [hn, endSwap (cdOf m0) cd _ _ _ _ _ K]

/-! ### The windows of the dot groups -/

theorem lanesMem_lt (V : Nat → Nat) (a : Nat) : L12b.lanesMem V a < 256 := by
  unfold L12b.lanesMem L12b.lanesFrom
  split
  · exact Nat.mod_lt _ (by decide)
  · decide

theorem word_of_pieces (f : Nat → Nat) (b : Nat) :
    wordN 32 f b = wordN 8 f b * 2^192 + wordN 8 f (b+8) * 2^128 + wordN 8 f (b+16) * 2^64 +
      wordN 8 f (b+24) := by
  have e1 := wordN_add 8 24 f b
  have e2 := wordN_add 8 16 f (b+8)
  have e3 := wordN_add 8 8 f (b+16)
  simp only [Nat.add_assoc, Nat.reduceAdd] at e1 e2 e3
  rw [show (32 : Nat) = 8 + 24 by rfl, e1, e2, e3]
  have p1 : (256 : Nat)^24 = 2^192 := by decide
  have p2 : (256 : Nat)^16 = 2^128 := by decide
  have p3 : (256 : Nat)^8 = 2^64 := by decide
  rw [p1, p2, p3]
  omega

theorem laneWord8 (V : Nat → Nat) (s : Nat) (hs : s < 256) (hv : V s < 2^64) :
    wordN 8 (L12b.lanesMem V) (24 + 8 * s) = V s := by
  rw [wordN_congr 8 _ (mstore (fun _ => 0) (8 * s) (V s)) _ (fun i hi => by
    unfold L12b.lanesMem L12b.lanesFrom mstore
    rw [if_pos (by omega), if_pos (by omega), show (24 + 8 * s + i - 24) / 8 = s by omega,
      show (24 + 8 * s + i - 24) % 8 = i by omega, show 8 * s + 31 - (24 + 8 * s + i) = 7 - i by omega])]
  rw [wordN_mstore_in 8 _ (8 * s) (V s) (24 + 8 * s) (by omega) (by omega),
    show 8 * s + 32 - (24 + 8 * s) - 8 = 0 by omega, Nat.pow_zero, Nat.div_one]
  exact Nat.mod_eq_of_lt (by omega)

theorem lanes_word (V : Nat → Nat) (hv : ∀ s, s < 256 → V s < 2^64) (n : Nat) (hn : n < 64) :
    wordAt (L12b.lanesMem V) (24 + 32 * n) = pk (V (4*n+3)) (V (4*n+2)) (V (4*n+1)) (V (4*n)) := by
  rw [wordAt_eq, word_of_pieces]
  rw [show 24 + 32 * n = 24 + 8 * (4 * n) by omega, laneWord8 V (4 * n) (by omega) (hv _ (by omega)),
    show 24 + 8 * (4 * n) + 8 = 24 + 8 * (4 * n + 1) by omega, laneWord8 V (4 * n + 1) (by omega) (hv _ (by omega)),
    show 24 + 8 * (4 * n) + 16 = 24 + 8 * (4 * n + 2) by omega, laneWord8 V (4 * n + 2) (by omega) (hv _ (by omega)),
    show 24 + 8 * (4 * n) + 24 = 24 + 8 * (4 * n + 3) by omega, laneWord8 V (4 * n + 3) (by omega) (hv _ (by omega))]
  unfold pk
  omega

/-- The windows of the matrix kernel after its dot groups: lane l of window n is nist-lean's value at 4n + ρ(l)
    after the first two inverse layers (ρ = [0, 2, 1, 3]). -/
def yA (X : Nat → Nat) (n l : Nat) : Nat := nttRead (L12b.A2 X) (4 * n + rho l)

theorem yA_lt (X : Nat → Nat) (n l : Nat) : yA X n l < 8380417 := nttRead_lt _ _

theorem groups_word (X : Nat → Nat) (n : Nat) (hn : n < 64) :
    wordAt (L12b.lanesMem (fun s => nttRead (L12b.A2 X) (4 * (s / 4) + L12b.sigma4 (s % 4)))) (24 + 32 * n) =
      pk (yA X n 0) (yA X n 1) (yA X n 2) (yA X n 3) := by
  rw [lanes_word _ (fun s _ => Nat.lt_trans (nttRead_lt _ _) (by decide)) n hn]
  unfold yA
  rw [show (4 * n + 3) / 4 = n by omega, show (4 * n + 3) % 4 = 3 by omega,
    show (4 * n + 2) / 4 = n by omega, show (4 * n + 2) % 4 = 2 by omega,
    show (4 * n + 1) / 4 = n by omega, show (4 * n + 1) % 4 = 1 by omega,
    show (4 * n) / 4 = n by omega, show (4 * n) % 4 = 0 by omega]
  all_goals rfl

/-- **The generic ML-DSA-65 matrix kernel reaches its phase tail** with KS's memory of the last three inverse
    layers on the windows `yA (rawX K Z)`, z4 = 0x44e6…1f13 (a register of its header) where KS has 0, and the two
    last words stored at 856 and 1368. -/
theorem matrix65_mphase (cd : Nat → UInt8) (K Z : Nat → Nat → Nat) (h : L12b.MatrixIn65 cd K Z) :
    exec L12.matrix65Code cd = run cd mphase (.running ⟨[0x44e62f00000000000000000000000000011f13,
        W4 (uu (yA (L12b.rawX K Z)) 1 0), W4 (uu (yA (L12b.rawX K Z)) 1 4)],
      mstore (mstore (memCols (yA (L12b.rawX K Z)) (L12.groupsMem cd)) 856 (colWord (uu (yA (L12b.rawX K Z))) 2 3))
        1368 (colWord (uu (yA (L12b.rawX K Z))) 2 5)⟩) := by
  rw [L12.matrix65_groups, show L12.regs = [0xffffffff00000000ffffffff, 0x3ff000800000000100000000000000003ff000800000,
    L12.dln02, 8380417, 0x44e62f00000000000000000000000000011f13, 0x1ff800400000000000000000000000001ff8004000000,
    128] from rfl]
  have hg := L12b.groups65_noble cd K Z h
  have hb : ∀ a, L12.groupsMem cd a < 256 := fun a => by rw [hg]; exact lanesMem_lt _ a
  have hw : ∀ n, n < 64 → wordAt (L12.groupsMem cd) (24 + 32 * n) =
      pk (yA (L12b.rawX K Z) n 0) (yA (L12b.rawX K Z) n 1) (yA (L12b.rawX K Z) n 2) (yA (L12b.rawX K Z) n 3) :=
    fun n hn => by rw [hg]; exact groups_word _ n hn
  exact mtail_run cd _ _ hb (yA_lt _) hw _ _ _ _ _ _ _

/-! ### KS's model on these windows is nist-lean's inverse NTT -/

theorem updL_eq : L12b.updL = lazyStep := by
  funext v s
  rfl

set_option maxRecDepth 200000 in
theorem rest_eq : L12b.rest = restList := by decide +kernel

theorem A2_size_ks (X : Nat → Nat) : (L12b.A2 X).size = 256 := by
  unfold L12b.A2
  rw [updL_eq, fold_size, L12b.startL_size]

theorem start_getD (o : Nat → Nat) (i : Nat) :
    (start o).getD i 0 = if i < 256 then (o i : Int) else 0 := by
  unfold start
  by_cases hi : i < 256
  · rw [if_pos hi, Array.getD_eq_getD_getElem?, Array.getElem?_ofFn, dif_pos hi]; all_goals rfl
  · rw [if_neg hi, Array.getD_eq_getD_getElem?, Array.getElem?_ofFn, dif_neg hi]; all_goals rfl

theorem toCoeffs_congr (f g : Nat → Nat) (h : ∀ i, i < 256 → f i = g i) : toCoeffs f = toCoeffs g := by
  unfold toCoeffs
  congr 1
  funext i
  exact h i i.isLt

/-- **KS's model output on the windows `yA X` is nist-lean's `transformE true X`.** -/
theorem vOf_A2 (X : Nat → Nat) : vOf (yA X) = transformE true X := by
  rw [L12b.transformE_split, rest_eq, updL_eq]
  unfold vOf
  apply toCoeffs_congr
  intro i _
  unfold nttRead
  refine congrArg Int.toNat ?_
  apply fold_residue
  · unfold start; rw [Array.size_ofFn, A2_size_ks]
  · intro k
    rw [start_getD]
    split
    · rename_i hk
      unfold oOf yA
      rw [rho_rho _ (Nat.mod_lt _ (by decide)), show 4 * (k / 4) + k % 4 = k by omega]
      unfold nttRead
      show (((((L12b.A2 X).getD k 0 % (q : Int)).toNat : Nat) : Int)) % (q : Int) = (L12b.A2 X).getD k 0 % (q : Int)
      have h0 := Int.emod_nonneg ((L12b.A2 X).getD k 0) (show ((q : Nat) : Int) ≠ 0 by decide)
      rw [Int.toNat_of_nonneg h0, Int.emod_emod_of_dvd _ (Int.dvd_refl _)]
    · rename_i hk
      rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_none (by rw [A2_size_ks]; omega)]
      all_goals rfl

/-- **Every digit of the words left for the phase tail** (64-bit digit l of the word of column c, block j),
    decoded with any hint bit as the tail must, is UseHint of nist-lean's scaled inverse NTT of the row at
    coefficient 32j + 4c + ρ(l). -/
theorem matrix65_digit (p : Level) (K Z : Nat → Nat → Nat) (c j l : Nat) (hc : c < 8) (hj : j < 8) (hl : l < 4)
    (hb : Bool) :
    Phase.fromDigit p (Phase.digit (colWord (uu (yA (L12b.rawX K Z))) c j : Int) l) hb =
      hintNoble p (invScaled (transformE true (L12b.rawX K Z)) (32 * j + 4 * c + rho l)) hb := by
  rw [colWord_hint p _ (yA_lt _) c j hc hj l hl hb, resid_eq _ c j l hc hj hl, vOf_A2]

end L12c
