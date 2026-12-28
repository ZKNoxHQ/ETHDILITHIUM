/- SPDX-License-Identifier: MIT
   The tail of DFQ65X2 and DFQ65G2 against Noble.

   The world: the address read at 2144 answers a record of 12,288 bytes as
   the slab terminal does (termImage), the addresses read at 2336 + 32c hold
   the key contracts compiled from the key (slabCode, followed by any
   directory), the address read at 2176 answers H on the input of the last
   hash (832 bytes, 864 with the marker word of DFQ65G2). Each hypothesis is
   limited to the inputs of that size: in DFQ65G2 and DFQ65G3 the same address
   plays both parts and tells them apart by the calldata, and the helper of
   DFQ65X2 answers an input of 800 bytes with the raw permutation. The
   forward kernel leaves at ZS the input of the
   terminal (ForwardOut, as for DFX), the host leaves the hint masks of the
   six rows (the bits of the signature's hints), µ, c̃ and the two return
   words in memory.

   dfq65x2_tail / dfq65g2_tail: the contract then returns the word at 2272
   if the first 48 bytes of H(µ ‖ w1) equal c̃, the word at 2304 otherwise,
   where w1 is the concatenation of Noble's w1 encodings of the six rows
   (nobleRow, the w1 of ML-DSA-65 verification with UseHint). -/
import MLDSA.KS.Q.TailNoble
import MLDSA.KS.Q.TermSpec

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Term (ForwardOut)

/-- Calldata of a callee: the input bytes, zero beyond. -/
def cdOfL (I : List Nat) : Nat → UInt8 := fun x => UInt8.ofNat (I.getD x 0)

/-- A contract run on input bytes: its returned bytes, none otherwise. -/
def runCode (code : List UInt8) (I : List Nat) : Option (List Nat) :=
  match exec code (cdOfL I) with
  | .returned o => some o
  | _ => none

theorem runCode_of (code : List UInt8) (I : List Nat) (o : List Nat) (h : exec code (cdOfL I) = .returned o) :
    runCode code I = some o := by
  unfold runCode; rw [h]

/-- Responses and challenge in the NTT domain, from the forward polynomials. -/
def zOf (u : Nat → Poly) : Vec := ((List.range 5).map fun j => transformE false (u j)).toArray
def cOf (u : Nat → Poly) : Array Nat := transformE false (u 5)

theorem zOf_get (u : Nat → Poly) (j : Nat) (hj : j < 5) : (zOf u).getD j #[] = transformE false (u j) := by
  simp [zOf, Array.getD_eq_getD_getElem?, List.getElem?_range hj]

theorem zOf_canon (u : Nat → Poly) : ∀ j k, ((zOf u).getD j #[]).getD k 0 < q := by
  intro j k
  by_cases hj : j < 5
  · rw [zOf_get u j hj]; exact transform_canonical false (u j) k
  · have hs : (zOf u).size = 5 := by simp [zOf]
    have : (zOf u).getD j #[] = #[] := by
      rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_none (by omega)]; rfl
    rw [this]; simp [q]

theorem cOf_canon (u : Nat → Poly) : Canonical (cOf u) := transform_canonical false (u 5)

theorem termMem_bytes (cd : Nat → UInt8) : ∀ x, termMem cd x < 256 :=
  mstoreAll_lt _ _ (fun _ => by decide)

theorem slabMem_bytes (cd : Nat → UInt8) (units : Nat) (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) :
    ∀ x, slabMem cd units KK AA TT x < 256 :=
  mstoreAll_lt _ _ (fun _ => by decide)

theorem termOut_bytes (cd : Nat → UInt8) : ∀ v ∈ termOut cd, v < 256 := by
  intro v hv; simp only [termOut, List.mem_map] at hv; obtain ⟨i, _, rfl⟩ := hv; exact termMem_bytes cd _

theorem slabOut_bytes (cd : Nat → UInt8) (units : Nat) (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat) :
    ∀ v ∈ slabOut cd units KK AA TT, v < 256 := by
  intro v hv; simp only [slabOut, List.mem_map] at hv; obtain ⟨i, _, rfl⟩ := hv; exact slabMem_bytes cd units KK AA TT _

theorem slabOut_getD (cd : Nat → UInt8) (units : Nat) (KK : Nat → Nat × Nat × Nat) (AA TT : Nat → Nat → Nat → Nat)
    (j : Nat) (hj : j < outSize units) : (slabOut cd units KK AA TT).getD j 0 = slabMem cd units KK AA TT (32 + j) := by
  simp [slabOut, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj]

theorem termOut_get (cd : Nat → UInt8) (i : Nat) (hi : i < 13248) : (termOut cd).getD i 0 = termMem cd i := by
  simp [termOut, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]

/-- Calldata word of a slab contract: a word of the terminal's memory. -/
theorem slab_cd_word (cdT : Nat → UInt8) (base a : Nat) (ha : a + 32 ≤ 6624) (hb : base + 6624 ≤ 13248) :
    cdword (cdOfL (((termOut cdT).drop base).take 6624)) a = wordN 32 (termMem cdT) (base + a) := by
  rw [cdword_eq]
  apply wordN_shift
  intro i hi
  simp only [cdOfL, u8]
  rw [drop_take_getD _ _ _ _ (by omega), termOut_get cdT _ (by omega), Nat.mod_eq_of_lt (termMem_bytes _ _)]
  congr 1; omega

/-- The same with the 3312-byte input of a one-slab contract. -/
theorem slab_cd_word1 (cdT : Nat → UInt8) (base a : Nat) (ha : a + 32 ≤ 3312) (hb : base + 3312 ≤ 13248) :
    cdword (cdOfL (((termOut cdT).drop base).take 3312)) a = wordN 32 (termMem cdT) (base + a) := by
  rw [cdword_eq]
  apply wordN_shift
  intro i hi
  simp only [cdOfL, u8]
  rw [drop_take_getD _ _ _ _ (by omega), termOut_get cdT _ (by omega), Nat.mod_eq_of_lt (termMem_bytes _ _)]
  congr 1; omega

/-- The quartet inputs read by a slab are the responses and the challenge
    in the NTT domain, scaled as the key constants expect. -/
theorem slab_inputs (cd cdT : Nat → UInt8) (u : Nat → Poly) (hF : ForwardOut cdT u) (nl n : Nat) (hn : n < 64)
    (hw : ∀ off, off ≤ 175 → cdword cd (207 * nl + off) = wordN 32 (termMem cdT) (recA n + off)) :
    (∀ i, i < 4 → zIn cd nl i = Slab.kron49 (zScaled n (respZ (zOf u) n) i)) ∧
    (∀ i, i < 2 → cIn cd nl i = pairC (cScaled n (chalC (cOf u) n)) i) := by
  have hk (i : Nat) (hi : i < 4) :
      wordN 32 (termMem cdT) (zA n i) = Slab.kron49 (zScaled n (respZ (zOf u) n) i) := by
    rw [record_z cdT u hF n i hn hi]
    simp only [QTerm.kron49, Slab.kron49, zScaled, respZ, zOf_get u 0 (by decide), zOf_get u 1 (by decide),
      zOf_get u 2 (by decide), zOf_get u 3 (by decide), zOf_get u 4 (by decide)]
  constructor
  · intro i hi
    rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl | rfl | rfl | rfl
    · have e : zIn cd nl 0 = cdword cd (207 * nl + 64) := by
        simp only [zIn, zw4, List.getD_cons_zero, List.getD_cons_succ]
      rw [e, hw 64 (by decide), show recA n + 64 = zA n 0 from rfl, hk 0 (by decide)]
    · have e : zIn cd nl 1 = cdword cd (207 * nl) := by
        simp only [zIn, zw4, List.getD_cons_zero, List.getD_cons_succ]
      have := hw 0 (by decide); simp only [Nat.add_zero] at this
      rw [e, this, show recA n = zA n 1 from rfl, hk 1 (by decide)]
    · have e : zIn cd nl 2 = cdword cd (207 * nl + 96) := by
        simp only [zIn, zw4, List.getD_cons_zero, List.getD_cons_succ]
      rw [e, hw 96 (by decide), show recA n + 96 = zA n 2 from rfl, hk 2 (by decide)]
    · have e : zIn cd nl 3 = cdword cd (207 * nl + 32) := by
        simp only [zIn, zw4, List.getD_cons_zero, List.getD_cons_succ]
      rw [e, hw 32 (by decide), show recA n + 32 = zA n 3 from rfl, hk 3 (by decide)]
  · intro i hi
    rcases (show i = 0 ∨ i = 1 by omega) with rfl | rfl
    · have e : cIn cd nl 0 = cdword cd (207 * nl + 143) := by
        simp only [cIn, cw2, List.getD_cons_zero, List.getD_cons_succ]
      rw [e, hw 143 (by decide), show recA n + 143 = recA n + pOff 0 from rfl,
        record_c cdT u hF n 0 hn (by decide)]; rfl
    · have e : cIn cd nl 1 = cdword cd (207 * nl + 175) := by
        simp only [cIn, cw2, List.getD_cons_zero, List.getD_cons_succ]
      rw [e, hw 175 (by decide), show recA n + 175 = recA n + pOff 1 from rfl,
        record_c cdT u hF n 1 hn (by decide)]; rfl

/-- A slab word of a compiled key on terminal records: the DFX row words. -/
theorem slab_rows (key : Key) (u : Nat → Poly) (cdT cd : Nat → UInt8) (hF : ForwardOut cdT u) (units c : Nat)
    (hok : afterOK units = true) (uu r m : Nat) (hu : uu < units) (hr : r < 6) (hm : m < 16)
    (hn : 16 * units * c + (16 * uu + m) < 64)
    (hw : ∀ off, off ≤ 175 → cdword cd (207 * (16 * uu + m) + off) =
      wordN 32 (termMem cdT) (recA (16 * units * c + (16 * uu + m)) + off)) :
    wordN 32 (slabMem cd units (keyK units c) (keyAA key units c) (keyTT key units c)) (outAt uu r m) =
      Inv.pk (dfxY key (zOf u) (cOf u) r (16 * units * c + (16 * uu + m)) 0)
        (dfxY key (zOf u) (cOf u) r (16 * units * c + (16 * uu + m)) 1)
        (dfxY key (zOf u) (cOf u) r (16 * units * c + (16 * uu + m)) 2)
        (dfxY key (zOf u) (cOf u) r (16 * units * c + (16 * uu + m)) 3) := by
  rw [slab_word cd units hok _ _ _ uu r m hu hr hm]
  generalize hN : 16 * units * c + (16 * uu + m) = n at hn hw ⊢
  obtain ⟨hz, hc⟩ := slab_inputs cd cdT u hF (16 * uu + m) n hn hw
  have hK : keyK units c (16 * uu + m) = kq n := by simp only [keyK, ← hN, Nat.add_assoc]
  have hA : keyAA key units c (16 * uu + m) r = slabA n (keyA key r n) := by
    funext i; simp only [keyAA, ← hN, Nat.add_assoc]
  have hT : keyTT key units c (16 * uu + m) r = slabT n (keyT key r n) := by
    funext i; simp only [keyTT, ← hN, Nat.add_assoc]
  simp only [hK, hA, hT]
  rw [rowVals_congr _ _ _ _ _ _ _ hz hc, slab_quartet key (zOf u) (cOf u) r n hn (zOf_canon u) (cOf_canon u)]
  exact slab_pk key (zOf u) (cOf u) r n hn

theorem flatMap_congr' {α β : Type} (l : List α) (f g : α → List β) (h : ∀ a ∈ l, f a = g a) :
    l.flatMap f = l.flatMap g := by
  induction l with
  | nil => rfl
  | cons a l ih =>
    simp only [List.flatMap_cons]
    rw [h a (by simp), ih (fun b hb => h b (by simp [hb]))]

/-- Noble's w1 bytes of a row: 128 bytes. -/
theorem w1Bytes_length (y : Nat → Nat → Nat) (mask : Nat) : (w1Bytes y mask).length = 128 := by
  simp [w1Bytes, emitLE]

theorem flat6_length (f : Nat → List Nat) (h : ∀ r, (f r).length = 128) :
    ((List.range 6).flatMap f).length = 768 := by
  simp [List.range_succ, List.flatMap_append, List.flatMap_cons, List.flatMap_nil, List.length_append, h]

/-! ## DFQ65X2 -/

theorem dfq65x2_tail (key : Key) (u : Nat → Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env) (hg : CodeAt E.code 13182 glueBX) (hi : CodeAt E.code 13745 (invCode 3360))
    (hjd : ∀ t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat), E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (hF : ForwardOut (cdOfL (readMem M0 3360 12288)) u)
    (hT : ∀ I, I.length = 12288 → E.call (wordAt M0 2144) I = runCode termImage I)
    (dir : Nat → List UInt8) (hS : ∀ c, c < 4 → ∀ I, E.call (wordAt M0 (2336 + 32 * c)) I = runCode (slabCode key 1 c ++ dir c) I)
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt M0 (3168 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hH : ∀ I, I.length = 832 → E.call (wordAt M0 2176) I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) :
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem M0 2528 64 ++ w1)
    Reach E (.run ⟨13182, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = out.take 32 ∧ readMem M0 2240 32 = (out.drop 16).take 32
        then readMem M0 2272 32 else readMem M0 2304 32)) := by
  intro w1 out
  let cdT := cdOfL (readMem M0 3360 12288)
  let outT := termOut cdT
  let outS : Nat → List Nat := fun c =>
    slabOut (cdOfL ((outT.drop (3312 * c)).take 3312)) 1 (keyK 1 c) (keyAA key 1 c) (keyTT key 1 c)
  let y : Nat → Nat → Nat → Nat := fun r => dfxY key (zOf u) (cOf u) r
  have hTo : E.call (wordAt M0 2144) (readMem M0 3360 12288) = some outT :=
    (hT _ (rm_length _ _ _)).trans (runCode_of _ _ _ (term_exec _))
  have hSo (c : Nat) (hc : c < 4) : E.call (wordAt M0 (2336 + 32 * c)) ((outT.drop (3312 * c)).take 3312) = some (outS c) := by
    exact (hS c hc _).trans (runCode_of _ _ _ (slabCode_exec key 1 c (by decide) (by decide) _ _))
  have hw1 : (List.range 6).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3168 + 32 * r))) = w1 :=
    flatMap_congr' _ _ _ (fun r hr =>
      w1_dfx key (zOf u) (cOf u) h r (zOf_canon u) (cOf_canon u) _ (hmask r (List.mem_range.mp hr)))
  have run := glueX2_run E hg hi hjd M0 hM0 S rds outT hTo (by simp [outT, termOut]) (termOut_bytes cdT) outS hSo
    (fun c _ => by simp [outS, slabOut, outSize]) (fun c _ => slabOut_bytes _ _ _ _ _) y
    (fun r => dfxY_lt key (zOf u) (cOf u) r (zOf_canon u) (cOf_canon u))
    (by
      intro c hc r hr m hm
      have e : wordN 32 (fun j => (outS c).getD j 0) (544 * r + 32 * m) =
          wordN 32 (slabMem (cdOfL ((outT.drop (3312 * c)).take 3312)) 1 (keyK 1 c) (keyAA key 1 c) (keyTT key 1 c))
            (outAt 0 r m) := by
        apply wordN_shift
        intro j hj
        rw [slabOut_getD _ _ _ _ _ _ (by unfold outSize; omega)]
        exact congrArg (slabMem _ _ _ _ _) (by unfold outAt; omega)
      rw [e, slab_rows key u cdT _ hF 1 c afterOK1 0 r m (by decide) hr hm (by omega),
        show 16 * 1 * c + (16 * 0 + m) = 16 * c + m by omega]
      · intro off hoff
        rw [slab_cd_word1 cdT (3312 * c) _ (by omega) (by omega)]
        exact congrArg (wordN 32 (termMem cdT)) (by unfold recA; omega))
    (H (readMem M0 2528 64 ++ w1))
    (by
      rw [hw1]
      refine hH _ ?_
      rw [← hw1, List.length_append, rm_length, flat6_length _ (fun r => w1Bytes_length _ _)])
    (hHl _) (hHb _)
  exact run

/-! ## DFQ65G2 -/

theorem dfq65g2_tail (key : Key) (u : Nat → Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env) (hg : CodeAt E.code 52307 glueBG) (hi : CodeAt E.code 52849 (invCode 3296))
    (hjd : ∀ t ∈ ([52410, 52473, 52536, 52599, 52662, 52725, 52825, 52849] : List Nat), E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (hF : ForwardOut (cdOfL (readMem M0 3296 12288)) u)
    (hT : ∀ I, I.length = 12288 → E.call (wordAt M0 2144) I = runCode termImage I)
    (dir : Nat → List UInt8) (hS : ∀ k, k < 2 → ∀ I, E.call (wordAt M0 (2336 + 32 * k)) I = runCode (slabCode key 2 k ++ dir k) I)
    (hmask : ∀ r, r < 6 → ∀ k, k < 256 → (wordAt M0 (3104 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hH : ∀ I, I.length = 864 → E.call (wordAt M0 2176) I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) :
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (wordBytes markG ++ readMem M0 2464 64 ++ w1)
    Reach E (.run ⟨52307, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = out.take 32 ∧ readMem M0 2240 32 = (out.drop 16).take 32
        then readMem M0 2272 32 else readMem M0 2304 32)) := by
  intro w1 out
  let cdT := cdOfL (readMem M0 3296 12288)
  let outT := termOut cdT
  let outP : Nat → List Nat := fun k =>
    slabOut (cdOfL ((outT.drop (6624 * k)).take 6624)) 2 (keyK 2 k) (keyAA key 2 k) (keyTT key 2 k)
  let y : Nat → Nat → Nat → Nat := fun r => dfxY key (zOf u) (cOf u) r
  have hTo : E.call (wordAt M0 2144) (readMem M0 3296 12288) = some outT :=
    (hT _ (rm_length _ _ _)).trans (runCode_of _ _ _ (term_exec _))
  have hPo (k : Nat) (hk : k < 2) : E.call (wordAt M0 (2336 + 32 * k)) ((outT.drop (6624 * k)).take 6624) = some (outP k) := by
    exact (hS k hk _).trans (runCode_of _ _ _ (slabCode_exec key 2 k (by decide) (by decide) _ _))
  have hw1 : (List.range 6).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3104 + 32 * r))) = w1 :=
    flatMap_congr' _ _ _ (fun r hr =>
      w1_dfx key (zOf u) (cOf u) h r (zOf_canon u) (cOf_canon u) _ (hmask r (List.mem_range.mp hr)))
  have run := glueG2_run E hg hi hjd M0 hM0 S rds outT hTo (by simp [outT, termOut]) (termOut_bytes cdT) outP hPo
    (fun k _ => by simp [outP, slabOut, outSize]) (fun k _ => slabOut_bytes _ _ _ _ _) y
    (fun r => dfxY_lt key (zOf u) (cOf u) r (zOf_canon u) (cOf_canon u))
    (by
      intro k hk uu hu r hr m hm
      have e : wordN 32 (fun j => (outP k).getD j 0) (3312 * uu + 544 * r + 32 * m) =
          wordN 32 (slabMem (cdOfL ((outT.drop (6624 * k)).take 6624)) 2 (keyK 2 k) (keyAA key 2 k) (keyTT key 2 k))
            (outAt uu r m) := by
        apply wordN_shift
        intro j hj
        rw [slabOut_getD _ _ _ _ _ _ (by unfold outSize; omega)]
        exact congrArg (slabMem _ _ _ _ _) (by unfold outAt; omega)
      rw [e, slab_rows key u cdT _ hF 2 k afterOK2 uu r m hu hr hm (by omega),
        show 16 * 2 * k + (16 * uu + m) = 16 * (2 * k + uu) + m by omega]
      · intro off hoff
        rw [slab_cd_word cdT (6624 * k) _ (by omega) (by omega)]
        exact congrArg (wordN 32 (termMem cdT)) (by unfold recA; omega))
    (H (wordBytes markG ++ readMem M0 2464 64 ++ w1))
    (by
      rw [hw1]
      refine hH _ ?_
      rw [← hw1, List.length_append, List.length_append, rm_length,
        flat6_length _ (fun r => w1Bytes_length _ _)]
      simp [wordBytes])
    (hHl _) (hHb _)
  exact run

end MLDSA.KS.Q
