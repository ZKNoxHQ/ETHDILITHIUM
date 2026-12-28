/- SPDX-License-Identifier: MIT
   L16m: **the `verify(bytes,bytes32,bytes)` instance recovered from the generic theorems.** L16k's first-block tail
   (`TailSpec`, there `tailSpec_ofM`) and L16j's refill branch (`RefillSpecT`, there `refillSpecT_of`) were stated
   for the 98-byte transcript of verify3 (host memory `hostMem` over L16d's `e6`); here they are corollaries of the
   generic `tail_gen` and `stage_gen` (any transcript, any stack bottom), through `hmem3`: L16d's `hostMem` is an
   `HMem` with µ of the base model with the empty context and the reply words OKW / FAILW. -/
import L16m.StageSpec
import L16m.Host4
import L16h.HostMem

set_option autoImplicit false
set_option linter.deprecated false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (SigAt keccakF PermEnv OKW FAILW map_toNat_ofNat take_lt)
open MLDSA.KS.H44 (kHint44)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode MARK hOf mmu mv0 muIn dd dh cdc hostMem e6)
open L16i (HelperCallM)

section
attribute [local irreducible] mstore writeMem readMem

theorem e6_zero (E : Env3) (a : Nat) (h1 : 96 ≤ a) (h2 : a < 2048) (h3 : a < 2272 ∨ 2336 ≤ a) :
    e6 E (fun _ => 0) a = 0 := by
  simp only [e6]
  memr

end

/-- **L16d's host memory of verify3 is an `HMem`** (µ of the base model with the empty context). -/
theorem hmem3 (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (helper : Nat) (HM : HelperCallM E helper Hm)
    (key : Key) (sg : Nat) (hsg : sg < 2 ^ 64) (B : List Nat) (hBl : B.length = 128) (hBb : ∀ v ∈ B, v < 256)
    (msg : Bytes) (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat)
    (hxb : ∀ i, E.extcode (E.sload 0) i < 256) (hroot : E.sload 0 < 2 ^ 256) :
    HMem E sg B OKW FAILW (muOf Hm key [] msg) (hostMem E kof Hm sg B) := by
  obtain ⟨eb, -, -, eok, efail⟩ := L16d.H.e6_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _)
  have hin := L16h.muIn_eq E kof sg B key msg hml htr hx hm
  have hmu : (Hm (muIn E kof (dd E sg (e6 E fun _ => 0) B))).take 64 = muOf Hm key [] msg := by
    show _ = (((Hm (wordBytes MARK ++ (msgN key.tr [] msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat
    rw [map_toNat_ofNat _ (take_lt _ _ (HM.bytes _)), hin]
  rw [← hmu]
  exact hmem_mmu E kof sg hsg B hBl hBb _ eb (fun a h1 h2 h3 => e6_zero E a h1 h2 h3) OKW FAILW eok efail _
    (by rw [hin]; exact HM.len _) (by rw [hin]; exact HM.bytes _) hxb hroot

/-- **L16d's `TailSpec` from the generic tail** (L16k's `tailSpec_ofM`, recovered). -/
theorem tailSpec_gen (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (Hm : List Nat → List Nat) (key : Key)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (HM : HelperCallM E helper Hm) (KC : L16h.KeyCall E (E.sload 0) key) (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat)
    (hxb : ∀ i, E.extcode (E.sload 0) i < 256) :
    L16d.H.TailSpec E xs impl helper fw kof Hm key := by
  intro po so msg sig A hml hm hs hl hr hn B hBl hBb hBw b hb M hT
  have hsg : 4 + so + 32 < 2 ^ 64 := by have := A.sob; have := A.size; omega
  rw [L16i.ct_eq E kof Hm _ B sig hs (by omega)] at hT ⊢
  exact tail_gen E xs helper Hm key TC C44 CI HM KC (4 + so + 32) hsg msg sig [] hs hl hr hn B hBl hBb hBw OKW FAILW
    (by decide) (by decide) _ (hmem3 E kof Hm helper HM key _ hsg B hBl hBb msg hml hm htr hx hxb KC.lt) b hb M hT
    [0xfdb52ce7, 0x24ad318, impl]

/-- **L16j's `RefillSpecT` from the generic challenge stage** (L16j's `refillSpecT_of`, recovered). -/
theorem refillSpecT_gen (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
    (C : HCode E impl helper fw ksz kof) (Hm : List Nat → List Nat) (key : Key) (HM : HelperCallM E helper Hm)
    (PE : PermEnv E helper keccakF) (hhel : helper < 2 ^ 256) (hxb : ∀ i, E.extcode (E.sload 0) i < 256)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (TE : L16j.TailEnvM E kof key) : L16j.RefillSpecT E xs impl helper fw kof Hm key := by
  intro po so msg sig A hml hm hs hl hr hn B hBl hBb hBw _
  have hsg : 4 + so + 32 < 2 ^ 64 := by have := A.sob; have := A.size; omega
  have S := stage_gen E xs impl helper fw ksz kof C Hm key HM PE hhel TC C44 CI TE.keyCall (4 + so + 32) hsg msg sig []
    hs hl hr hn B hBl hBb hBw OKW FAILW (by decide) (by decide) _
    (hmem3 E kof Hm helper HM key _ hsg B hBl hBb msg hml hm TE.trLen TE.dirTr hxb TE.keyCall.lt) 0x5da0
    (L16j.hm_fp E kof Hm _ B) (by decide) (by decide) [0xfdb52ce7, 0x24ad318, impl] 136
    (Hm (muIn E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B)))
  exact ⟨fun n b hb hsmp => S.1 n b hb hsmp, S.2⟩

end L16m
