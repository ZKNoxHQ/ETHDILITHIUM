/- SPDX-License-Identifier: MIT
   L15: closed non-vacuity of the world headlines: `hkey` and `hpk` included (the ACVP public keys of L11, L5j
   and L14b, expanded in the kernel), every hypothesis of `dfq65x2_world(_ctx)`, `dfq65g2_world(_ctx)`,
   `dfq65g3_world(_ctx)`, `dfq44x2_world(_ctx)` and `dfq87x2_world(_ctx)` holds together. -/
import L15.Wit44
import L15.Wit87
import L15.Wit65
import L11.Key
set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L15
open MLDSA MLDSA.KS

/-- **Every hypothesis of `dfq65x2_world` and of `dfq65x2_world_ctx` holds**, `hkey`, `hpk` included. -/
theorem dfq65x2_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
      Hyps65 key ∧ Hyps65ctx key :=
  ⟨L11.pkLit, L11.keyLit, L11.hkey_pkLit.1, L11.hkey_pkLit.2,
    dfq65x2_world_nonvacuous L11.keyLit (L10.tr_length 5 0 _ _ (L11.expand_pkLit 0))⟩

/-- **Every hypothesis of `dfq65g2_world` and of `dfq65g2_world_ctx` holds**, `hkey`, `hpk` included. -/
theorem dfq65g2_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
      HypsG L3c.G2.initCode key ∧ HypsGctx L3c.G2.initCode key :=
  ⟨L11.pkLit, L11.keyLit, L11.hkey_pkLit.1, L11.hkey_pkLit.2,
    dfq65g2_world_nonvacuous L11.pkLit L11.keyLit L11.hkey_pkLit.1⟩

/-- **Every hypothesis of `dfq65g3_world` and of `dfq65g3_world_ctx` holds**, `hkey`, `hpk` included. -/
theorem dfq65g3_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l65 (fips a c) pk = some key) ∧ pk.length = 1952 ∧
      HypsG L3c.G3.initCode key ∧ HypsGctx L3c.G3.initCode key :=
  ⟨L11.pkLit, L11.keyLit, L11.hkey_pkLit.1, L11.hkey_pkLit.2,
    dfq65g3_world_nonvacuous L11.pkLit L11.keyLit L11.hkey_pkLit.1⟩

/-- **Every hypothesis of `dfq44x2_world` and of `dfq44x2_world_ctx` holds**, `hkey`, `hpk` included. -/
theorem dfq44x2_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l44 (fips a c) pk = some key) ∧ pk.length = 1312 ∧
      Hyps44 key ∧ Hyps44ctx key :=
  ⟨L5j.K.pkLit, L5j.K.keyLit, L5j.K.hkey_pkLit44.1, L5j.K.hkey_pkLit44.2,
    dfq44x2_world_nonvacuous L5j.K.keyLit L5j.trLit_length⟩

/-- **Every hypothesis of `dfq87x2_world` and of `dfq87x2_world_ctx` holds**, `hkey`, `hpk` included. -/
theorem dfq87x2_world_nonvacuous_closed :
    ∃ (pk : Bytes) (key : Key), (∃ a c, expandNoble .l87 (fips a c) pk = some key) ∧ pk.length = 2592 ∧
      Hyps87 key ∧ Hyps87ctx key :=
  ⟨L14b.K.pkLit, L14b.K.keyLit, L14b.K.hkey_pkLit87.1, L14b.K.hkey_pkLit87.2,
    dfq87x2_world_nonvacuous L14b.K.keyLit L14b.trLit_length⟩

end L15
