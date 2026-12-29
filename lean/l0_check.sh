#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# L0 check of the unified project on Lean 4.36.0.
#   bash l0_check.sh [KSROOT]
# Optional: L6_SOLC=solc-0.8.30 with L0_WIRE_ROOT=DIR recompiles the wire front end and compares it with the
# bytecode pinned in tests/wire (step 5d).
# Optional: L0_WIRE_ROOT=DIR runs tests/check_wire.py of nist-lean 2.0.0 (step 7). DIR is a checkout of
# mldsa-verity 62886bc with the files of the nist-lean 2.0.0 release copied over it and its submodules
# (lib/InterfaceVerifier, lib/forge-std, lib/sstore2) fetched; solc 0.8.30, pyrevm 0.3.7, eth-abi and
# eth-utils must be on PATH. The script links the `nist` program of this project into DIR/formal.
# L0_WIRE_PY=PYTHON (default python3) is the interpreter of step 7; it needs pyrevm 0.3.7, eth-abi and eth-utils
# (e.g. L0_WIRE_PY=/home/user/l0/evm/venv/bin/python when KSROOT's .venv, which has no eth-abi, is active).
# KSROOT: a bench/key-specific directory of keyspecific2 at 43aef34 (the standalone archive of formal 2.12.1)
# with `npm ci` done and a Python with pyrevm 0.3.7, eth-utils 6.0.0 and eth-hash[pycryptodome] 0.8.0 active.
# Without KSROOT the generator comparisons and the differential tests of ks_check.py are skipped.
# The heavy modules are built one at a time (see HEAVY below) so that peak memory stays near 5 GB.
set -euo pipefail
cd "$(dirname "$0")"
unset LEAN_PATH
here=$PWD
KSROOT=${1:-}

HEAVY="MLDSA.KS.Inv.TailCheckA MLDSA.KS.Inv.TailCheckB MLDSA.KS.Inv.NobleS MLDSA.KS.Inv.NobleC0
  MLDSA.KS.Inv.NobleC1 MLDSA.KS.Inv.NobleC2 MLDSA.KS.Inv.NobleC3 MLDSA.KS.Inv.NobleC4 MLDSA.KS.Inv.NobleC5
  MLDSA.KS.Inv.NobleC6 MLDSA.KS.Inv.NobleC7 MLDSA.KS.Inv.InlineInv MLDSA.KS.Fwd.Stages0 MLDSA.KS.Terminal
  MLDSA.KS.Fwd.Body MLDSA.KS.Dec.Run MLDSA.KS.Dec.Route"

echo "== 0. L9: no auto-bound implicit (autoImplicit and relaxedAutoImplicit off in every library and program)"
python3 - <<'PY'
import re
import sys
import tomllib
from pathlib import Path
cfg = tomllib.loads(Path("lakefile.toml").read_text())
# The vendored Verity frontend (lfglabs-dev/verity, pinned) binds type variables automatically (`α`); it is
# kept byte-identical to upstream and contains no statement of this project.
vendored = {"Verity", "Compiler"}
bad = []
for kind in ("lean_lib", "lean_exe"):
    for t in cfg.get(kind, []):
        if t["name"] in vendored:
            continue
        o = t.get("leanOptions", {})
        if o.get("autoImplicit") is not False or o.get("relaxedAutoImplicit") is not False:
            bad.append(t["name"])
if bad:
    sys.exit(f"FAIL: autoImplicit/relaxedAutoImplicit not off in {bad}")
src = [p for d in ("Headline", "L11", "L12", "L12b", "L12c", "L12d", "L12e", "L12f", "L12g", "L12h", "L12i", "L12j", "L13", "L14a", "L14b", "L14c", "L15", "L16a", "L16b", "L16c", "L16d", "L16e", "L16f", "L16g", "L16h", "L16i", "L16j", "L16k", "L16l", "L16m", "L16n", "L17a", "L17b", "L17c", "L17d", "L17e", "L17f", "L17g", "L18a", "L18b", "L18c", "L18d", "L18e", "L18f", "L19a", "L19b", "L19c", "L19d", "L19e", "L19f", "L1b", "L1c", "L20a", "L20b", "L20c", "L20d", "L20e", "L20f", "L21a", "L21b", "L21c", "L21d", "L21e", "L22a", "L22b", "L22c", "L22d", "L22e", "L22f", "L23a", "L23b", "L23c", "L23d", "L23e", "L3c", "L4c", "L4d", "L4e", "L5", "L5b", "L5c", "L5d", "L5e", "L5f", "L5g", "L5h", "L5i", "L5j", "L5k", "L6c", "L6d", "L6e", "L6f", "L7", "L9", "X4", "W4", "H4", "MLDSA", "MLDSAVerity", "vendor/standards") for p in Path(d).rglob("*.lean")]
src += [p for p in Path(".").glob("*.lean")] + [Path("tools/DeployGen.lean"), Path("tools/GenFrames.lean"), Path("tools/GenFramesG.lean"), Path("tools/L12eGen.lean"), Path("tools/L14bGen.lean"), Path("tools/L16bGen.lean"), Path("tools/L5jGen.lean")]
hits = [f"{p}:{i+1}" for p in src for i, l in enumerate(p.read_text().splitlines())
        if re.search(r"(autoImplicit|relaxedAutoImplicit)\s+true|-DautoImplicit=true", l)]
if hits:
    sys.exit(f"FAIL: autoImplicit re-enabled at {hits}")
print(f"OK: every non-vendored library and program has autoImplicit = relaxedAutoImplicit = false; {len(src)} sources do not re-enable it")
PY

echo "== 1. build"
mkdir -p generated
lake build Standards Verity Compiler
for m in $HEAVY; do lake build "$m"; done
lake build MLDSA kscheck replay nist MLDSAVerity Smoke
# L2: the helper as code. The four kernel checks of the rounds (about 2.7 GB each) one at a time.
for m in RoundsA RoundsB RoundsC RoundsD PathChecks; do lake build "MLDSA.KS.Helper.$m"; done
lake build MLDSA.KS.Helper.Main
# L2b: the sponge path of the helper. The rounds (about 2.7 GB each) and the per-length checks one at a time.
for m in RoundsSA RoundsSB RoundsSC RoundsSD ShortChecks0 ShortChecks1 ShortChecks2 ShortChecks3 ShortChecks4; do
  lake build "MLDSA.KS.Helper.S.$m"
done
lake build MLDSA.KS.Helper.S.Main2
# L2c: the helper on 48, 832 and 1088 bytes. The rounds with memory [544, 552) zero and the leg checks one at a time.
for m in Round0W Check48 RoundsS8A RoundsS8B RoundsS8C RoundsS8D FirstChecks1 FirstChecks2; do
  lake build "MLDSA.KS.Helper.T.$m"
done
lake build MLDSA.KS.Helper.T.Main3
# L2d: the helper on every length (generic absorb loop). The loop checks (about 2.5 GB each) one at a time.
for m in Hand Loop ChecksA ChecksT0 ChecksT1 ChecksT2 ChecksT3 ChecksT4 ChecksT5 ChecksT6 ChecksT7 Tails; do
  lake build "MLDSA.KS.Helper.U.$m"
done
lake build MLDSA.KS.Helper.U.Main4
lake build L7
lake build L1b
lake build L1c
lake build L5
lake build L5b
lake build L5c
# L5d: ML-DSA-87 inverse kernel and tail glue. The symbolic-run and tail chunks (about 2.5 GB each) one at a time.
for m in SymTab Sym65_0 Sym65_1 Sym65_2 Sym65_3 Sym87_0 Sym87_1 Sym87_2 Sym87_3 Tail87P Tail87C0 Tail87C1 Tail87C2 Tail87C3 Tail87C4 Tail87C5 Tail87C6 Tail87C7 GlueB87; do
  lake build "L5d.$m"
done
lake build L5d
# L5e: ML-DSA-44 (DFQ44X2) response decoder and the rest of DFQ44X2.
lake build L5e
# L5f: DFQ44X2 from byte 0 to RETURN (host, Evm5 with EXTCODESIZE, challenge stage, tail) against FIPS 204 .l44.
lake build L5f
# L5g: ML-DSA-87 (DFQ87X2) forward kernel beyond the tail: runtime image, response decoder, draw path.
lake build L5g
# L5h: DFQ44X2 with the refill of the challenge (any number of SHAKE256 blocks) and the context entry, iff FIPS 204.
lake build L5h
# L5i: ML-DSA-87 (DFQ87X2) hint decoder (runtime [12514, 15507)) against Noble.
lake build L5i
# L5k: DFQ87X2 from byte 0 to RETURN (host, challenge stage, tail) against FIPS 204 .l87, hint decoder as hypothesis.
lake build L5k
# L12: generic ML-DSA-65 verifier ZKNOX_dilithium65: image, reject paths, VerifierCallB on rejected inputs, matrix kernel.
lake build L12
# L12b: KeyBound and the restricted verifier hypotheses (Canon), the matrix kernel's dot groups against Noble.
lake build L12b
# L12c: the matrix kernel's inverse part is the KS inverse kernel (MLOAD for CALLDATALOAD), its run to the phase tail,
# KS's model on its windows = nist-lean's transformE; the tail split (Tail65).
lake build L12c
# L12d: the matrix kernel's phase tail (abstract execution) and the whole matrix kernel = nist-lean evmRow; the forward
# kernel's hint decoder, response decoder and challenge lift = KS's.
lake build L12d
# L12e: the forward kernel's NTT body (abstract execution, materialized states St0-St3) and the whole forward
# kernel on its response and challenge paths = nist-lean's forward NTT.
lake build L12e
# L12f: the generic SHAKE helper f1600_170.hex of ZKNOX_dilithium65: permutation (800 bytes) and sponge (any other
# length below 2^32) against the host specification of L2 (shakeK, keccakF), HelperCall170 -> Helper170Spec, L15 world.
for m in Rounds170A Rounds170B Rounds170C Rounds170D; do lake build "L12f.$m"; done
lake build L12f
# L12g: the sub-call model of the generic verifier (its calls run the installed kernels and helper), the SHAKE budget
# of walletCall (VerifierAccept65V), the runtime from pc 0 through decode and the early rejections against nist-lean,
# the front-end composition with the hypotheses of lots L12e/L12f (FwdSpec65, HelperSpec170) and AcceptRest65.
lake build L12g
# L12h: FwdSpec65 and HelperSpec170 discharged (L12e, L12f), the accept path from pc 2452 to RETURN (six matrix rows,
# mu, the final hash and comparison), AcceptRest65 / VerifierCallV / the front-end from VerifierModel65S and ChalStage65.
lake build L12h
# L12i: the challenge stage of the generic ML-DSA-65 verifier (filter loops, the forward kernel's draw and raw modes,
# the first-block stage, the stages before and after the refill), ChalStage65 from the run of the refill routine.
lake build L12i
# L12j: the refill routine `_refillBall` (4151 -> 3039, RefillRun65 proved), VerifierCallV / the wire frontends for
# ML-DSA-65 with no stage hypothesis, and a closed witness.
lake build L12j
# L16a: the mathematics of the S layout of ML-DSA-44 (sring 1.0.1): S = Z_q[Z]/(Z^4 + 1), forward/inverse/junction
# against nist-lean's NTT and NTT⁻¹, Plantard phases and the interval discipline of the unreduced sums.
lake build L16a
# L16b: the response decoder and the forward kernel of DFS44G3 in the host frame (s_dec + s_fwd, EIP-8024), the
# range guard and its reject reply, the bridge to L16a's fwdE. The kernel checks are built one at a time (< 3.5 GB).
for m in CheckD CheckF DecC0 DecC1 DecC2 DecC3 DecC4 Frame BridgeCheck; do lake build "L16b.$m"; done
lake build L16b
# L16c: the key contract of DFS44G3 (inline form; sring/slab.py, key-s.mjs) computes L16a's word-level slabOut for every
# key (symbolic run of the 8 classes, kernel checks), the ACVP key contract of L5j (bytes = key-s.mjs output, constants =
# slabConst of keyLit), and the inverse kernel s_inv of DFS44G3/DFS44G3C in the host frame (transform, extraction, last stage).
lake build L16c

# L3: the constructor of DFQ65X2 (the symbolic run, about 4 GB per module, one at a time).
python3 tools/deploy_image.py --check
for m in RunDefs RunPre RunA RunB Deploy Host Nist; do lake build "MLDSA.KS.Deploy.$m"; done
# L3b: the runtime from its bytes (jump destinations, inverse kernel in three chunks, forward kernel), the account model.
for m in Rt RtInv RtCode World Nist2 Keys HelperW; do lake build "MLDSA.KS.Deploy.$m"; done

# L4: EIP-8024 in Evm3 and the forward kernel of DFQ65G3
lake build MLDSA.KS.Deep.Kernel

# L4b: the host of DFQ65G2 (generated pieces, then the composition up to FIPS 204 with one challenge block).
for m in Code Paths PathsRev Nist; do lake build "MLDSA.KS.HostG2.$m"; done
for m in Code Paths PathsRev Nist; do lake build "MLDSA.KS.HostG3.$m"; done
# L4c: the refill of the challenge, the corollaries without budgets and the context entry of the hosts of DFQ65G2 and DFQ65G3.
for m in G2Complete G3Complete G2Ctx G3Ctx G2CtxAny G3CtxAny G2CtxSound G3CtxSound; do lake build "L4c.$m"; done
# L4d: the terminal route of DFQ65G2/G3 from the code (term discharged), the SHAKE256 route, witnesses.
for m in TermG G2Code G3Code ShakeG TermWitness; do lake build "L4d.$m"; done
# L4e: the SHAKE helper inlined in DFQ65G2/G3 as code (raw route, every bounded SHAKE length), the bytes-only chain,
# HostEnvG.shake/PermEnv from the self-call frames, the headline theorems dfq65g{2,3}_correct(_ctx), witnesses.
lake build L4e.UMain
lake build L4e.ChainM2 L4e.ChainM3
lake build L4e.World L4e.Witness
# L3c: the deployment of DFQ65G2/G3 (constructor, runtime read from the artifact bytes, account model), the
# headline theorems dfq65g{2,3}_correct_deployed(_ctx) and their joint non-vacuity witnesses (JdG2/JdG3 about 3 GB).
for m in ImgG2 ImgG3 CtorG2 CtorG3 Deploy JdG2 JdG3 HostG2 HostG3 InvG2 InvG3 KerG2 KerG3 World Headline Witness WitnessG; do
  lake build "L3c.$m"
done
# L11: ExpandA, t and tr of the ACVP public key pkLit evaluated in the kernel (165 Keccak-f calls, one per
# `decide +kernel`; each module under 2.5 GB), and the closed joint non-vacuity witnesses with hkey.
for m in Sponge Pk Tr T Row.R0 Row.R1 Row.R2 Row.R3 Row.R4 Row.R5 Key Witness; do
  lake build "L11.$m"
done

# L6: the wire front end on its bytecode (Expand87 about 2.7 GB).
lake build MLDSA.KS.Wire.Evm5 MLDSA.KS.Wire.Expand44
lake build MLDSA.KS.Wire.Expand65
lake build MLDSA.KS.Wire.Expand87 MLDSA.KS.Wire.Fips


# L6b: the front end of verify (key hash, verifier call, FIPS 204 statements) and the reject paths.
lake build MLDSA.KS.Wire.Verify44 MLDSA.KS.Wire.Front
lake build MLDSA.KS.Wire.Verify65
lake build MLDSA.KS.Wire.Verify87
lake build MLDSA.KS.Wire.Reject

# L6c: derived polynomials of A on the wire bytecode (derive through the helper, rejection sampling, unpack23).
lake build L6c

# L6d: the wire front end on derived/partial-mask keys (verify for any key length), setKey composed with expand.
lake build L6d

# L6e: mode 1 of the wire front end: one turn of the loop over t1 (nttFwWire inlined) against Noble's NTT.
lake build L6e

# L6f: mode 1 of the wire front end end to end: expandKey/setKey/verify on mode-1 keys at the three levels.
lake build L6f

# L9: the generated refill/sponge pieces of the G2/G3 hosts (in the repository, imported by no module), then the
# soundness audit (vacuity of deployed4 and of the old `term`, non-vacuity witnesses, the hypothesis scan).
lake build MLDSA.KS.HostG2.PathsRf MLDSA.KS.HostG2.PathsSp MLDSA.KS.HostG3.PathsRf MLDSA.KS.HostG3.PathsSp
lake build L9
# L10: the headline theorem of DFQ65X2 (deployment + account model + helper as code), its non-vacuity witness.
lake build Headline
# L13: the deprecated code/code2/code3/deployed5 refuted in Lean (the helper's 800-byte path on 2^256 + 800 bytes);
# L13.Match checks that each refutation has the binders of its deprecated theorem.
lake build L13

# L5j: the deployment of DFQ44X2 (constructor run in chunks, runtime read from the init code, account model), the
# headline theorem dfq44x2_correct, the ACVP ML-DSA-44 key expanded in the kernel and the closed witness (one module
# at a time; Deploy about 3.3 GB, every other module under 3.1 GB).
for m in Image Init Sym RunDefs RunPre RunPost Run0 Run1 Run2 Run3 Run4 Run5 RunAll Deploy Nist RtK Rt RtRegA RtRegB \
    RtCode World Headline Key.Pk Key.Ball Key.Tr Key.R0 Key.R1 Key.R2 Key.R3 Key.T Key Witness; do
  lake build "L5j.$m"
done
# L14b: ML-DSA-87 (DFQ87X2) end to end: the bridge L5i → L5k (Hint87Spec discharged), the deployment of DFQ87X2
# (constructor run in chunks, runtime read from the init code, account model), the headline theorem dfq87x2_correct,
# the ACVP ML-DSA-87 key expanded in the kernel and the closed witness (one module at a time; World87 about 3.5 GB
# with L5j.World, Deploy87 about 3.2 GB, every other module under 3 GB).
for m in Bridge87 Nist87 Image87 Init87 Sym87 Run87Defs Run87Pre Run87Post Run87_0 Run87_1 Run87_2 Run87_3 Run87_4 \
    Run87All Deploy87 RtK87 Rt87 RtReg87A RtReg87B RtReg87C RtReg87D RtCode87 World87 Headline87 Key87.Pk Key87.Ball \
    Key87.Tr Key87.TS Key87.T0 Key87.T1 Key87.R0a Key87.R0b Key87.R1a Key87.R1b Key87.R2a Key87.R2b Key87.R3a \
    Key87.R3b Key87.R4a Key87.R4b Key87.R5a Key87.R5b Key87.R6a Key87.R6b Key87.R7a Key87.R7b Key87 Witness87A Witness87; do
  lake build "L14b.$m"
done

# L14a: DFQ44X2 end to end without the one-block condition (dfq44x2_correct_full, dfq44x2_correct_ctx), the ABI
# rejection paths and the selector forms (dfq44x2_correct_sel, dfq44x2_correct_ctx_sel), closed witnesses.
lake build L14a
# L14c: DFQ87X2 end to end without the one-block condition (dfq87x2_correct_full, dfq87x2_correct_ctx), the ABI
# rejection paths and the selector forms (dfq87x2_correct_sel, dfq87x2_correct_ctx_sel), closed witnesses (one
# module at a time).
for m in H87XCode H87XSp H87XRf H87XCtx H87XRev Rf87 Pre87 StageG87 Refill87 Loop87 Verify87N Full87 RtRegX87 \
    CtxEntry87 CtxCore87 SpRun87 Ctx800_87 CtxFull87 Headline87 Reject87 Sound87 Witness87F Witness87S; do
  lake build "L14c.$m"
done
# L15: a world-level EVM model (accounts with code and storage, CREATE that runs the init code and persists its
# output, message calls that run the callee's installed code with depth and calldata bounds, EXTCODESIZE/COPY/HASH
# from the world) and the headline theorems of DFQ65X2, DFQ65G2/G3, DFQ44X2, DFQ87X2 in it, with their witnesses.
for m in Sem World Calls Deploy Common H44 H87 Start NoExt H65 HG2 G2 G3 Wit WitG Wit65 Wit44 Wit87 WitClosed; do
  lake build "L15.$m"
done

# L16d: the host of DFS44G3 / DFS44G3C (S-ring ML-DSA-44): deployment, host code, the verify3 path to the tail
# (entry, hint stage, µ, challenge stage), and dfs44g3_correct / dfs44g3c_correct under TailSpec (HostEnvR).
lake build L16d

# L16e: the last stage of s_inv of DFS44G3 / DFS44G3C (UseHint and w1 packing) by bit wirings, and the row theorem
# (the 192 bytes of s_inv = packN 6 of Noble's UseHint of nist-lean's NTT^-1 of the S-layout row).
lake build L16e

# L16f: the w1 row of s_inv as nobleRow .l44 (through nist-lean's NTT / NTT^-1 and Noble's networks), and the compact
# key contract of DFS44G3C (JUMP subroutine zd): symbolic runs along the jumps, slabC_exec(_jd), the ACVP instance.
lake build L16f
# L16g: the tail of DFS44G3 / DFS44G3C [19049, 23302) on the bytecode (generated pieces), the s_inv calls and the
# whole tail from 19049 to the reply (tail_run), composed with L16b/L16c.
lake build L16g
# L16h: L16d's TailSpec from L16g's tail_run (challenge slots = SampleInBall, responses = goodN, KeyCall from the
# deployed key contracts, rows = nobleRow, final comparison); dfs44g3(c)_correct_T with TailSpec discharged.
lake build L16h

# L17a: the generic ML-DSA-44 verifier ZKNOX_dilithium (tests/generic): image, reject paths, VerifierCallV .l44 and the
# wire front ends 44 from the verifier model, the matrix kernel (groups, lanes, Noble state, inverse part) and its
# exact key bound 2^23 + 2.
lake build L17a

# L17b: the generic ML-DSA-87 verifier ZKNOX_dilithium87: reject paths from the bytecode, the matrix kernel's 64 dot
# groups and the exact key-field bound 2^23 + 1 of its lanes, VerifierModel87 / VerifierCallV / the ML-DSA-87 frontends.
lake build L17b

# L17c: the generic ML-DSA-44 verifier's kernels: the straight-line model with BYTE (runB/execB, sound for Reach3), the
# matrix kernel's phase tail and matrix44_row (= evmRow .l44 / nobleRow), the forward kernel's response mode
# (L5e's decoder + L12e's NTT body moved by +396) and fwdSpec44, its hint decoder (L5e's, relocated), raw challenge
# and 128-byte draw modes (L5c's lift, L5e's insertions, L12i's head).
lake build L17c

# L17d: the generic ML-DSA-87 kernels of ZKNOX_dilithium87: the matrix kernel's full row (closing code with NOT,
# matrix87_row = nist-lean evmRow .l87) and the forward87 kernel (fwdSpec87, challenge lift and draw, hint decoder).
lake build L17d

# L16i: the SHAKE helper of DFS44G3 / DFS44G3C at 1135 (L4e's helper relocated by +5, tools/l16i_hk.py), the helper's
# answers from the deployed runtime (CallModelM), the verify theorems without hH / hno, the refill branch of the
# challenge stage as RefillSpec, and dfs44g3_correct_full / dfs44g3c_correct_full (no one-block condition).
lake build L16i

# L16j: the refill branch of the challenge stage of DFS44G3 / DFS44G3C on the bytes (the stage to 49016,
# _refillBallM with the raw permutation of the helper, the tail in the 2048-byte raw mode): RefillSpecT from the
# code (refillSpecT_of) and dfs44g3_correct_fullR / dfs44g3c_correct_fullR without RefillSpec.
lake build L16j
# L16k: the final headlines of DFS44G3 / DFS44G3C: the hint parser from the code (L5e relocated by +5782,
# tools/l16k_hint_reloc.py), L16h's tail for the helper of the code (helper on marked inputs only), the root key
# contract from the world, RefillSpec as the only hypothesis on the code (or hc), the ABI rejection paths and selector
# forms, and the closed witness with the ACVP ML-DSA-44 key.
lake build L16k
# L16l: the closed headlines of DFS44G3 / DFS44G3C: L16k's host environment (hint parser, first-block tail,
# root key contract) and L16j's refill branch (RefillSpecT on the bytes) composed: success word <=> FIPS 204 <=> L7
# with only deployment/world hypotheses, the accept/reject sides stated apart, the closed ACVP witness.
lake build L16l
# L16m: the context entry verify(bytes,bytes,bytes,bytes) of DFS44G3 / DFS44G3C end to end: generic pieces with a
# generic stack bottom (tools/l16m_gen.py), the tail / refill / challenge stage over any HMem host memory, the 800-byte
# transcript through the host's sponge, the closed headlines (success word <=> FIPS 204 with ctx <=> L7), the ctx
# rejections, the closed ACVP witness with a ctx calldata, and the verify3 TailSpec / RefillSpecT as corollaries.
lake build L16m
# L16n: DFS44G3 / DFS44G3C in L15's world model: the world's frames are Evm5 (EXTCODESIZE reads the installed
# code); deployment, self-call models, KeyEnv and hcdz derived from the creation transaction and the kept code;
# world headlines dfs44g3(c)_correct_world, the two sides, the closed ACVP world witness.
lake build L16n
# L18b: the host of DFQ87G3 (dispatcher/ABI, marked helper calls, decoder self-calls, µ, challenge stage; pieces
# generated by tools/l18b_gen.py from artifacts/DFQ87G3.bin): verify3 against the base model and FIPS 204 (any budget,
# from the selector) for a generic forward kernel (FwdSpec87G), the tail (TailSpec87G3) and the refill branch
# (RefillSpec87G) as hypotheses.
lake build L18b
# L18c: DFQ87G3 / DFQ87G2 deployment (symbolic constructor runs, immutables, runtime JUMPDEST chains, generated by
# tools/l18c_gen.py), Env87G derived from the deployment, the 87 key registration of the G slab layout (3 contracts,
# 22/21/21 quartets), headlines dfq87g3(2)_correct(_ctx)(_world)_of generic in the verify theorem, closed ACVP witnesses.
lake build L18c
# L18d: L18b's TailSpec87G3 proved for DFQ87G3 (and DFQ87G2) from the glue / G inverse kernel on the runtime images
# (tailSpec87G3_of / _rt / _env), the ACVP 87 key registration from the slab key compiler output (keyReg87G_compiled),
# L18b's headlines without the tail hypothesis (dfq87g3_verify_iff_full(_ctx)_T), non-vacuity witnesses.
lake build L18d
# L18e: L18b's RefillSpec87G (refill branch of the challenge stage of DFQ87G3) and Mu800Spec87G (800-byte ctx
# transcript through the host sponge) proved on the bytes; headlines dfq87g3_verify_iff_fullR{,_sel,_ctx}.
lake build L18e
# L18f: L18b's HostEnv87G3 is unsatisfiable when T = helper (hostEnv87G3_vacuous); the corrected HostEnv87G3S /
# TailSpec87G3S (terminal on selectors < 256), the L18b / L18e chain copied onto them (L18f/B, L18f/E, generated by
# tools/l18f_copy.py), HostEnv87G3S derived from L18c's Env87G, closed headlines dfq87g3_correct_{,ctx_,sel_}closed,
# dfq87g3_correct_world, witnesses.
lake build L18f
# L19d: the host of DFQ87G2 = the host of DFQ87G3 moved by -539 behind the kernel: generated pieces (L19d/B/H*,
# tools/l19d_gen.py on DFQ87G2.bin), the L18b / L18e / L18f proofs that depend on the place of the host copied by
# tools/l19d_port.py; closed headlines dfq87g2_correct_{,ctx_,sel_}closed, dfq87g2_correct_{,ctx_}world, witnesses.
lake build L19d

# L19a: the wire front end on derived blocks, partial masks and mode 1, joined with the proved generic verifiers:
# decode_keyBound (every decoded key satisfies KeyBound), FrontRuns (L6d/L6f runs without the verifier), and
# wire_frontend{44,65,87}_{nistD,nistP,soundD,mode1,mode1_sound}_V on VerifierModel{44,65,87}S (`_CV`: VerifierCallV).
lake build L19a
# L19e: ML-DSA-44 DFQ44G3 / DFQ44G2: deployment (constructor, runtime images, JUMPDEST chains, KeyReg44G, Env44G,
# headlines generic in the verify theorem, world forms, ACVP 44 witnesses), the DFQ44G3 forward kernel from byte 0
# (deep 44 decoder, transform, draw, raw, relocated hint decoder), routes, code facts of the deployed runtime and the
# self-call layer (terminal, SHAKE helper, permutation, forward kernel as calls). The host and tail are not proved.
lake build L19e
# L19f: ZKNOX_ethdilithium (ML-DSA-44 with the Keccak PRNG): spec L19f.EthMLDSA.verify on nist-lean's FIPS204.Verify
# with the Keccak PRNG as Xof, its relation to FIPS 204 (same verdicts but for the XOF), the python PRNG, the contract
# core, the pinned runtime image, code segments, reject paths (verify3/verify4 bad sig/pk lengths, short calldata, bad
# selector), deployment and SSTORE2 init code, non-vacuity witnesses.
lake build L19f

# L17e: the generic ML-DSA-44 verifier ZKNOX_dilithium: its runtime accept path (decode, hint/z calls, the four
# matrix calls, w1, the final hash), the challenge stage (first block and the refill routine 3537 -> 2496),
# ChalStage44 proved, VerifierCallV / the wire frontends for ML-DSA-44 with no stage hypothesis, a closed witness.
lake build L17e

# L17f: the runtime accept path of the generic ML-DSA-87 verifier ZKNOX_dilithium87 (sub-call model VerifierModel87S,
# decode, the eight matrix calls, mu, the final hash compare, the filters and the first-block challenge stage),
# VerifierAccept87V / VerifierCallV / the wire front ends for ML-DSA-87 from VerifierModel87S and the refill case
# ChalRefill87 of the challenge stage, and a witness world.
lake build L17f

# L17g: the generic ML-DSA-87 verifier ZKNOX_dilithium87 closed: the refill routine `_refillBall` (5742 -> 4673, the
# routine of L12j moved by +1591, three-word absorb of the 64-byte c~), the refill case of the challenge stage
# (ChalRefill87 proved), ChalStage87 proved, VerifierCallV / the wire frontends for ML-DSA-87 with no stage
# hypothesis, and the closed witness verifierCallV87_closed.
lake build L17g

# L18a: ML-DSA-87 DFQ87G3 / DFQ87G2 (Bogota, EIP-8024): the forward kernels from byte 0 of the runtime, all four
# self-call paths (response through the deep 87 decoder and the EIP-8024 transform, draw record of 60, raw challenge,
# hint decoder = L5i relocated to 47822 / 47283), fwd87g3_* / fwd87g2_*, witnesses.
lake build L18a
echo "== 2. axioms: 733 KS theorems of formal 2.12.1 (KSAxioms), 95 of nist-lean 2.0.0 (Axioms, 26 of them from formal/), 16 of the L0 merge (L0Axioms), the theorems of L2 (L2Axioms), 45 of L7 (L7Axioms), 16 of L1b (L1bAxioms), 28 of L1c (L1cAxioms), of L2b (L2bAxioms), 14 of L3 (L3Axioms), 34 of L4 (L4Axioms), 305 of L6 (L6Axioms), all 791 theorems of MLDSAVerity (L8Axioms, L8AxiomsDirect), 33 of L2c (L2cAxioms), the theorems of L3b (L3bAxioms), 64 of L4b (L4bAxioms), 204 of L6b (L6bAxioms), 71 of L9 (L9Axioms), the theorems of L2d (L2dAxioms), the theorems of L4c (L4cAxioms), 167 of L5 (L5Axioms), 63 of L10 (L10Axioms), 47 of L4d (L4dAxioms), 116 of L5b (L5bAxioms), 151 of L4e (L4eAxioms), the theorems of L5c (L5cAxioms), 135 of L5d (L5dAxioms), 243 of L3c (L3cAxioms), the theorems of L5e (L5eAxioms), 378 of L11 (L11Axioms), 570 of L5f (L5fAxioms), the theorems of L5g (L5gAxioms), 35 of L13 (L13Axioms), 92 of L5h (L5hAxioms), 449 of L5j (L5jAxioms), the theorems of L5i (L5iAxioms), the theorems of L5k (L5kAxioms), the theorems of L6c (L6cAxioms), the theorems of L12 (L12Axioms), the theorems of L14b (L14bAxioms), the theorems of L14a (L14aAxioms), the theorems of L14c (L14cAxioms), 76 of L6d (L6dAxioms), the theorems of L12b (L12bAxioms), the theorems of L6e (L6eAxioms), the theorems of L12c (L12cAxioms), the theorems of L15 (L15Axioms), the theorems of L6f (L6fAxioms), the theorems of L12d (L12dAxioms), the theorems of L12e (L12eAxioms), the theorems of L12f (L12fAxioms), the theorems of L12g (L12gAxioms), the theorems of L12h (L12hAxioms), the theorems of L12i (L12iAxioms), the theorems of L12j (L12jAxioms), the theorems of L16a (L16aAxioms), the theorems of L16b (L16bAxioms), the theorems of L16c (L16cAxioms), the theorems of L16d (L16dAxioms), the theorems of L16e (L16eAxioms), the theorems of L17a (L17aAxioms), the theorems of L17b (L17bAxioms), the theorems of L16f (L16fAxioms), the theorems of L16g (L16gAxioms), the theorems of L16h (L16hAxioms), the theorems of L17c (L17cAxioms), the theorems of L17d (L17dAxioms), the theorems of L16i (L16iAxioms), the theorems of L17e (L17eAxioms), the theorems of L17f (L17fAxioms), the theorems of L17g (L17gAxioms), the theorems of L16j (L16jAxioms), the theorems of L16k (L16kAxioms), the theorems of L16l (L16lAxioms), the theorems of L16m (L16mAxioms), the theorems of L16n (L16nAxioms), the theorems of L18a (L18aAxioms), the theorems of L18b (L18bAxioms), the theorems of L18c (L18cAxioms), 214 of L18d (L18dAxioms), the theorems of L18e (L18eAxioms), the theorems of L18f (L18fAxioms), the theorems of L19a (L19aAxioms), the theorems of L19d (L19dAxioms), the theorems of L19e (L19eAxioms), 170 of L19f (L19fAxioms)"
tmp=$(mktemp)
trap 'rm -f -- "$tmp"' EXIT
{ lake env lean Axioms.lean; lake env lean KSAxioms.lean; lake env lean L0Axioms.lean; lake env lean L2Axioms.lean; lake env lean L7Axioms.lean; lake env lean L1bAxioms.lean; lake env lean L1cAxioms.lean; lake env lean L2bAxioms.lean; lake env lean L3Axioms.lean; lake env lean L4Axioms.lean; lake env lean L6Axioms.lean; lake env lean L8Axioms.lean; lake env lean L8AxiomsDirect.lean; lake env lean L2cAxioms.lean; lake env lean L3bAxioms.lean; lake env lean L4bAxioms.lean; lake env lean L6bAxioms.lean; lake env lean L9Axioms.lean; lake env lean L2dAxioms.lean; lake env lean L4cAxioms.lean; lake env lean L5Axioms.lean; lake env lean L10Axioms.lean; lake env lean L4dAxioms.lean; lake env lean L5bAxioms.lean; lake env lean L4eAxioms.lean; lake env lean L5cAxioms.lean; lake env lean L5dAxioms.lean; lake env lean L3cAxioms.lean; lake env lean L5eAxioms.lean; lake env lean L11Axioms.lean; lake env lean L5fAxioms.lean; lake env lean L5gAxioms.lean; lake env lean L13Axioms.lean; lake env lean L5hAxioms.lean; lake env lean L5jAxioms.lean; lake env lean L5iAxioms.lean; lake env lean L5kAxioms.lean; lake env lean L6cAxioms.lean; lake env lean L12Axioms.lean; lake env lean L14bAxioms.lean; lake env lean L14aAxioms.lean; lake env lean L14cAxioms.lean; lake env lean L6dAxioms.lean; lake env lean L12bAxioms.lean; lake env lean L6eAxioms.lean; lake env lean L12cAxioms.lean; lake env lean L15Axioms.lean; lake env lean L6fAxioms.lean; lake env lean L12dAxioms.lean; lake env lean L12eAxioms.lean; lake env lean L12fAxioms.lean; lake env lean L12gAxioms.lean; lake env lean L12hAxioms.lean; lake env lean L12iAxioms.lean; lake env lean L12jAxioms.lean; lake env lean L16aAxioms.lean; lake env lean L16bAxioms.lean; lake env lean L16cAxioms.lean; lake env lean L16dAxioms.lean; lake env lean L16eAxioms.lean; lake env lean L17aAxioms.lean; lake env lean L17bAxioms.lean; lake env lean L16fAxioms.lean; lake env lean L16gAxioms.lean; lake env lean L16hAxioms.lean; lake env lean L17cAxioms.lean; lake env lean L17dAxioms.lean; lake env lean L16iAxioms.lean; lake env lean L17eAxioms.lean; lake env lean L17fAxioms.lean; lake env lean L17gAxioms.lean; lake env lean L16jAxioms.lean; lake env lean L16kAxioms.lean; lake env lean L16lAxioms.lean; lake env lean L16mAxioms.lean; lake env lean L16nAxioms.lean; lake env lean L18aAxioms.lean; lake env lean L18bAxioms.lean; lake env lean L18cAxioms.lean; lake env lean L18dAxioms.lean; lake env lean L18eAxioms.lean; lake env lean L18fAxioms.lean; lake env lean L19aAxioms.lean; lake env lean L19dAxioms.lean; lake env lean L19eAxioms.lean; lake env lean L19fAxioms.lean; } > "$tmp"
python3 - "$tmp" <<'PY'
from pathlib import Path
import re
import sys
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    # Lean wraps the report of a long name; continuation lines start with a space.
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = [n for f in ("Axioms.lean", "KSAxioms.lean", "L0Axioms.lean", "L2Axioms.lean", "L7Axioms.lean", "L1bAxioms.lean", "L1cAxioms.lean", "L2bAxioms.lean", "L3Axioms.lean", "L4Axioms.lean", "L6Axioms.lean", "L8Axioms.lean", "L8AxiomsDirect.lean", "L2cAxioms.lean", "L3bAxioms.lean", "L4bAxioms.lean", "L6bAxioms.lean", "L9Axioms.lean", "L2dAxioms.lean", "L4cAxioms.lean", "L5Axioms.lean", "L10Axioms.lean", "L4dAxioms.lean", "L5bAxioms.lean", "L4eAxioms.lean", "L5cAxioms.lean", "L5dAxioms.lean", "L3cAxioms.lean", "L5eAxioms.lean", "L11Axioms.lean", "L5fAxioms.lean", "L5gAxioms.lean", "L13Axioms.lean", "L5hAxioms.lean", "L5jAxioms.lean", "L5iAxioms.lean", "L5kAxioms.lean", "L6cAxioms.lean", "L12Axioms.lean", "L14bAxioms.lean", "L14aAxioms.lean", "L14cAxioms.lean", "L6dAxioms.lean", "L12bAxioms.lean", "L6eAxioms.lean", "L12cAxioms.lean", "L15Axioms.lean", "L6fAxioms.lean", "L12dAxioms.lean", "L12eAxioms.lean", "L12fAxioms.lean", "L12gAxioms.lean", "L12hAxioms.lean", "L12iAxioms.lean", "L12jAxioms.lean", "L16aAxioms.lean", "L16bAxioms.lean", "L16cAxioms.lean", "L16dAxioms.lean", "L16eAxioms.lean", "L17aAxioms.lean", "L17bAxioms.lean", "L16fAxioms.lean", "L16gAxioms.lean", "L16hAxioms.lean", "L17cAxioms.lean", "L17dAxioms.lean", "L16iAxioms.lean", "L17eAxioms.lean", "L17fAxioms.lean", "L17gAxioms.lean", "L16jAxioms.lean", "L16kAxioms.lean", "L16lAxioms.lean", "L16mAxioms.lean", "L16nAxioms.lean", "L18aAxioms.lean", "L18bAxioms.lean", "L18cAxioms.lean", "L18dAxioms.lean", "L18eAxioms.lean", "L18fAxioms.lean", "L19aAxioms.lean", "L19dAxioms.lean", "L19eAxioms.lean", "L19fAxioms.lean")
            for n in re.findall(r"^#print axioms (\S+)", Path(f).read_text(), re.M)]
if not expected or len(results) != len(expected):
    raise SystemExit("Missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"Unexpected axiom report for {name}: {line}")
print(f"OK: checked the axiom dependencies of {len(results)} theorems.")
PY

echo "== 2b. L9: no implicit binder inside the hypothesis structures and Prop definitions of the headline theorems"
lake env lean -DmaxRecDepth=200000 L9Scan.lean > "$tmp"
python3 - "$tmp" <<'PY'
import re
import sys
from pathlib import Path
t = Path(sys.argv[1]).read_text()
m = re.search(r"L9 scan: (\d+) theorems, (\d+) hypothesis constants, (\d+) implicit binders", t)
if not m or int(m[1]) < 122 or int(m[2]) < 65:
    sys.exit("FAIL: L9 scan did not run over the headline theorems:\n" + t[:2000])
if int(m[3]) != 0:
    sys.exit("FAIL: implicit binders in hypothesis structures:\n" + "\n".join(l for l in t.splitlines() if l.startswith("IMPLICIT")))
print(f"OK: {m[1]} headline theorems, {m[2]} hypothesis structures/Prop definitions, no implicit binder")
PY

echo "== 2c. L13: every Prop structure/definition of the built libraries: implicit binders and unbounded call fields"
# the scan imports every module of the built libraries; build any that no earlier step built
lake build $(sed -n 's/^import //p' L13Scan.lean | tr '\n' ' ')
lake env lean -DmaxRecDepth=200000 L13Scan.lean > "$tmp"
python3 - "$tmp" <<'PY'
import re
import sys
from pathlib import Path
t = Path(sys.argv[1]).read_text()
m = re.search(r"L13 scan: (\d+) constants, (\d+) implicit binders, (\d+) unbounded call fields", t)
if not m or int(m[1]) < 247:
    sys.exit("FAIL: L13 scan did not run:\n" + t[:2000])
# Explicit (written) type/level parameters of Prop definitions, not auto-bound (autoImplicit is off everywhere).
ok_imp = {"MLDSA.KS.Deploy.Halted.body: {M : Type}", "MLDSA.KS.Deploy.Reach.body: {M : Type}",
          "MLDSA.Response.checkWord.body: {p : MLDSA.Level}", "MLDSA.Response.checkWord.body: {tail : Bool}",
          "MLDSA.Response.valid.body: {p : MLDSA.Level}", "MLDSA.Response.valid.body: {tail : Bool}"}
imp = [l.split("IMPLICIT ", 1)[1] for l in t.splitlines() if "IMPLICIT " in l]
bad = [l for l in imp if l not in ok_imp]
if bad:
    sys.exit("FAIL: new implicit binders in hypothesis structures:\n" + "\n".join(bad))
# Fields reviewed in L13's REPORT (unbounded statements on Env.call): a new one must be reviewed for vacuity.
ok_unb = set("""L10.CallModelD.straight L10.CallModelD.self L9.ByteEnv.call MLDSA.KS.Deploy.CallModel.straight MLDSA.KS.Deploy.CallModel.frame MLDSA.KS.Deploy.CallModel4.frame MLDSA.KS.Deploy.HelperRest.shake MLDSA.KS.Deploy.KeyHelperRest.shake MLDSA.KS.Deploy.KeyHelperRest.slab MLDSA.KS.Deploy.RuntimeRest.shake MLDSA.KS.Deploy.RuntimeRest.term MLDSA.KS.Deploy.RuntimeRest.slab MLDSA.KS.Helper.HelperCall.ret MLDSA.KS.Helper.HostEnvC.term MLDSA.KS.Helper.HostEnvC.slab MLDSA.KS.Host.HostEnv.shake MLDSA.KS.Host.HostEnv.term MLDSA.KS.Host.HostEnv.slab MLDSA.KS.Host.HostEnvG.shake MLDSA.KS.Host.HostEnvG.term MLDSA.KS.Host.HostEnvG.slab MLDSA.KS.Host.HostEnvG3.shake MLDSA.KS.Host.HostEnvG3.term MLDSA.KS.Host.HostEnvG3.slab MLDSA.KS.Host.SelfCall.ret MLDSA.KS.Host.SelfCallG.ret MLDSA.KS.Host.SelfCallG3.ret MLDSA.KS.L4d.HostEnvG3T.shake MLDSA.KS.L4d.HostEnvG3T.slab MLDSA.KS.L4d.HostEnvGT.shake MLDSA.KS.L4d.HostEnvGT.slab MLDSA.KS.L4d.SelfCallG4.ret4 MLDSA.KS.L4e.HostEnvG3S.slab MLDSA.KS.L4e.HostEnvGS.slab""".split())
unb = [l.split("UNBOUNDED ", 1)[1].strip() for l in t.splitlines() if "UNBOUNDED " in l]
new = [u for u in unb if u not in ok_unb]
if new:
    sys.exit("FAIL: unreviewed unbounded call fields (see L13 REPORT, VACUOUS.md):\n" + "\n".join(new))
print(f"OK: {m[1]} Prop constants, {len(imp)} known explicit implicit binders, {len(unb)} reviewed unbounded call fields")
PY

echo "== 3. no sorry, admit, native_decide or axiom declaration in the sources of the proofs"
if grep -rnE '\bsorry\b|\badmit\b|native_decide|^\s*(private\s+|noncomputable\s+)*axiom\s' MLDSA MLDSA.lean MLDSAVerity Smoke.lean \
    KSCheck.lean Replay.lean NistReplay.lean vendor/standards L7 L7Axioms.lean L1b L1bAxioms.lean L1c L1cAxioms.lean L2bAxioms.lean L3Axioms.lean tools/DeployGen.lean L4Axioms.lean L6Axioms.lean L2cAxioms.lean tools/GenFrames.lean L3bAxioms.lean L4bAxioms.lean L6bAxioms.lean L9 L9Axioms.lean L9Scan.lean L2dAxioms.lean L4c L4cAxioms.lean L5 L5Axioms.lean Headline Headline.lean L10Axioms.lean L4d L4dAxioms.lean L5b L5bAxioms.lean L4e L4eAxioms.lean tools/GenFramesG.lean L5c L5cAxioms.lean L5d L5dAxioms.lean L3c L3cAxioms.lean L5e L5eAxioms.lean L11 L11Axioms.lean L5f L5fAxioms.lean L5g L5gAxioms.lean L13 L13Axioms.lean L13Scan.lean L5h L5hAxioms.lean L5j L5jAxioms.lean tools/L5jGen.lean L5i L5iAxioms.lean L5k L5kAxioms.lean L6c L6cAxioms.lean tools/wire_dgen.py L12 L12Axioms.lean L14b L14bAxioms.lean tools/L14bGen.lean L14a L14aAxioms.lean L14c L14cAxioms.lean L6d L6dAxioms.lean tools/l6d_gen_lv.py tests/wire/check_l6d.py L12b L12bAxioms.lean L6e L6eAxioms.lean tools/l6e_gen.py tests/wire/check_l6e.py L12c L12cAxioms.lean tools/l12c_gen.py tools/l12c_cols_gen.py L15 L15Axioms.lean L6f L6fAxioms.lean tools/l6f_gen.py tools/l6f_gen_lv.py L12d L12dAxioms.lean tools/l12d_gen.py L12e L12eAxioms.lean tools/l12e_gen.py tools/L12eGen.lean tools/l12e_check.py L12f L12fAxioms.lean tools/l12f_gen.py L12g L12gAxioms.lean tools/l12g_gen.py L12h L12hAxioms.lean tools/l12h_gen.py L12i L12iAxioms.lean tools/l12i_gen.py L12j L12jAxioms.lean tools/l12j_gen.py L16a L16aAxioms.lean L16b L16bAxioms.lean tools/l16b_gen.py tools/L16bGen.lean L16c L16cAxioms.lean tools/l16c_gen.py L16d L16dAxioms.lean tools/l16d_gen.py tools/l16d_host.py L16e L16eAxioms.lean L17a L17aAxioms.lean tools/l17a_gen.py tools/l17a_check.py L17b L17bAxioms.lean tools/l17b_gen.py L16f L16fAxioms.lean tools/l16f_gen.py L16g L16gAxioms.lean tools/l16g_gen.py L16h L16hAxioms.lean L17c L17cAxioms.lean tools/l17c_gen.py tools/l17c_hint_reloc.py L17d L17dAxioms.lean tools/l17d_gen.py tools/l17d_hint_port.py L16i L16iAxioms.lean tools/l16i_hk.py L17e L17eAxioms.lean tools/l17e_gen.py L17f L17fAxioms.lean tools/l17f_gen.py L17g L17gAxioms.lean tools/l17g_gen.py L16j L16jAxioms.lean tools/l16j_gen.py L16k L16kAxioms.lean tools/l16k_hint_reloc.py L16l L16lAxioms.lean L16m L16mAxioms.lean tools/l16m_gen.py L16n L16nAxioms.lean L18a L18aAxioms.lean tools/l18a_gen.py L18b L18bAxioms.lean tools/l18b_gen.py L18c L18cAxioms.lean tools/l18c_gen.py L18d L18dAxioms.lean tools/l18d_gen.py tools/l18d_key.mjs L18e L18eAxioms.lean L18f L18fAxioms.lean tools/l18f_copy.py L19a L19aAxioms.lean tools/l19a_gen.py L19d L19dAxioms.lean tools/l19d_gen.py tools/l19d_port.py L19e L19eAxioms.lean tools/l19e_deploy_gen.py tools/l19e_fwd_gen.py tools/l19e_hint_reloc.py L19f L19fAxioms.lean tools/l19f_gen.py; then
  echo "FAIL: sorry, admit, native_decide or axiom found"; exit 1
fi
echo "OK: none"
# L8: the Verity proofs are kernel-checked; bv_decide (whose certificates enter as native axioms) is not allowed.
if grep -rnE 'bv_decide|BVDecide|ofReduceBool|_native' MLDSAVerity --include='*.lean'; then
  echo "FAIL: bv_decide or a native reduction in MLDSAVerity"; exit 1
fi
echo "OK: no bv_decide in MLDSAVerity"

echo "== 4. SHAKE of the base model against Python hashlib"
lake env python3 tests/check_shake.py

echo "== 4b. nist-lean 2.0.0: FIPS 202 transcription and SHAKE against hashlib, FIPS 204 against the models and ACVP"
python3 tests/check_fips202.py
python3 tests/check_nist.py

echo "== 5. Verity emitters: generated/ against the files committed on mldsa-verity"
# Draw4487, Emit44, HintDelta and Phase87 write generated/ while they are elaborated; a cached build skips them.
for m in Draw4487 Emit44 HintDelta Phase87; do lake env lean "MLDSAVerity/$m.lean" > /dev/null; done
lake env lean --run MLDSAVerity/Emit.lean generated > /dev/null
lake env lean --run MLDSAVerity/Direct87.lean MLDSAVerity/inputs generated > /dev/null
n=0
for f in MLDSAVerity/generated-ref/*; do
  cmp "$f" "generated/$(basename "$f")"
  n=$((n+1))
done
echo "OK: $n generated files byte-identical to verity/generated of mldsa-verity 62886bc"

echo "== 5b. L2: the helper image and the generated pieces against tests/helper/f1600_65.hex"
python3 tools/helper_pieces.py --check tests/helper/f1600_65.hex tests/helper/keccak65.map
echo "== 5b'. L2b: the generated legs of the sponge path; the image against hashlib SHAKE256 on lengths 0..1499"
python3 tools/helper_sponge.py --check tests/helper/f1600_65.hex
python3 tools/helper_sim.py tests/helper/f1600_65.hex
echo "== 5b''. L2c: the generated legs on 48, 832 and 1088 bytes, and the frames regenerated by tools/GenFrames.lean"
python3 tools/helper_sponge2.py --check tests/helper/f1600_65.hex
lake env lean -DmaxRecDepth=200000 tools/GenFrames.lean | cmp - MLDSA/KS/Helper/T/Frames.lean
echo "OK: T/Frames.lean = output of tools/GenFrames.lean"
echo "== 5b-L2d. the generated legs of the generic absorb loop"
python3 tools/helper_sponge3.py --check tests/helper/f1600_65.hex
if [[ -n "$KSROOT" ]]; then
  echo "== 5c. L2: generator of the helper (shake/gen_f1600_65.py, which also checks the Lean backend's keccak65.hex)"
  (cd "$KSROOT" && PYTHONPATH="$KSROOT/pythonref" python3 shake/gen_f1600_65.py) | cmp - tests/helper/f1600_65.hex
  cmp "$KSROOT/fast/f1600_65.hex" tests/helper/f1600_65.hex
  cmp "$KSROOT/shake/generated/keccak65.map" tests/helper/keccak65.map
  echo "OK: generator output = fast/f1600_65.hex = tests/helper/f1600_65.hex = the image of Image.lean"
fi

echo "== 5c'. L4e: the generated G image and pieces, the restated chain, the frames regenerated by tools/GenFramesG.lean"
python3 tools/l4e_gen.py --check
python3 tools/l4e_chain.py --check
lake env lean -DmaxRecDepth=200000 tools/GenFramesG.lean | cmp - L4e/Frames.lean
echo "OK: L4e/Frames.lean = output of tools/GenFramesG.lean"
if [[ -n "$KSROOT" ]]; then
  python3 tools/l4e_gen.py --artifacts "$KSROOT"
fi

echo "== 5c'''. L11: the generated modules of pkLit (ACVP vector, Keccak-f tables, ExpandA entries, NTT stages, tr)"
python3 -I tools/l11_gen.py . --check
echo "== 5c-L5j. L5j: the image of DFQ44X2 (init code, terminal kernel), the constructor-run chunks regenerated by"
echo "   tools/L5jGen.lean, and the generated modules of the ACVP ML-DSA-44 key"
python3 tools/l5j_image.py --check
l5jtmp="$(mktemp -d)"
cp L5j/RunDefs.lean L5j/RunPre.lean L5j/RunPost.lean L5j/Run0.lean L5j/Run1.lean L5j/Run2.lean L5j/Run3.lean \
  L5j/Run4.lean L5j/Run5.lean L5j/RunAll.lean "$l5jtmp/"
lake env lean -DmaxRecDepth=200000 tools/L5jGen.lean > /dev/null
for f in RunDefs RunPre RunPost Run0 Run1 Run2 Run3 Run4 Run5 RunAll; do cmp "$l5jtmp/$f.lean" "L5j/$f.lean"; done
rm -rf "$l5jtmp"
echo "OK: L5j/Run*.lean = output of tools/L5jGen.lean"
python3 -I tools/l5j_key.py . --check
echo "== 5c-L14b. L14b: the image of DFQ87X2 (init code, terminal kernel), the constructor-run chunks regenerated by"
echo "   tools/L14bGen.lean, the JUMPDEST chain of the runtime, and the generated modules of the ACVP ML-DSA-87 key"
python3 tools/l14b_image.py --check
python3 tools/l14b_rtk.py --check
l14btmp="$(mktemp -d)"
cp L14b/Run87Defs.lean L14b/Run87Pre.lean L14b/Run87Post.lean L14b/Run87_0.lean L14b/Run87_1.lean L14b/Run87_2.lean \
  L14b/Run87_3.lean L14b/Run87_4.lean L14b/Run87All.lean "$l14btmp/"
lake env lean -DmaxRecDepth=200000 tools/L14bGen.lean > /dev/null
for f in Run87Defs Run87Pre Run87Post Run87_0 Run87_1 Run87_2 Run87_3 Run87_4 Run87All; do cmp "$l14btmp/$f.lean" "L14b/$f.lean"; done
rm -rf "$l14btmp"
echo "OK: L14b/Run87*.lean = output of tools/L14bGen.lean"
python3 -I tools/l14b_key.py . --check
# L6c: the generated pieces of derive are those of the pinned image.
python3 tools/wire_dgen.py --check
# L6d: the 65/87 instances are the 44 proofs under the generator's substitutions.
python3 tools/l6d_gen_lv.py --check
# L6e: the blocks of the t1 turn and the table _TW_WIRE are those of the pinned image.
python3 tools/l6e_gen.py --check
# L6f: the mode-1 pieces are those of the pinned image; the 65/87 files are the 44 proofs under the substitutions.
python3 tools/l6f_gen.py --check
python3 tools/l6f_gen_lv.py 65 --check
python3 tools/l6f_gen_lv.py 87 --check
echo "== 5c'''. L5f: the generated host and challenge-stage code of DFQ44X2 against artifacts/DFQ44X2.bin"
if [[ -n "$KSROOT" ]]; then
  repo="$(pwd)"
  (cd "$KSROOT" && python3 "$repo/tools/l5f_host_gen.py" --check && python3 "$repo/tools/l5f_rec_gen.py" --check)
fi
echo "== 5c'''. L5k: the generated host and challenge-stage code of DFQ87X2 against artifacts/DFQ87X2.bin, the decode text"
python3 tools/l5k_decode_gen.py --check
if [[ -n "$KSROOT" ]]; then
  repo="$(pwd)"
  (cd "$KSROOT" && python3 "$repo/tools/l5k_host_gen.py" --check)
fi
echo "== 5c''''. L18b: the generated host code and paths of DFQ87G3 against artifacts/DFQ87G3.bin"
if [[ -n "$KSROOT" ]]; then
  repo="$(pwd)"
  (cd "$KSROOT" && python3 "$repo/tools/l18b_gen.py" --check)
fi
echo "== 5c-L19d. L19d: the generated host code and paths of DFQ87G2 against artifacts/DFQ87G2.bin (DFQ87G3 moved by -539)"
if [[ -n "$KSROOT" ]]; then
  repo="$(pwd)"
  (cd "$KSROOT" && python3 "$repo/tools/l19d_gen.py" --check && python3 "$repo/tools/l19d_gen.py" --diff)
fi

echo "== 5c''. L3c: the generated images, JUMPDEST chains and constructor runs of DFQ65G2/G3"
python3 tools/l3c_gen.py --check
if [[ -n "$KSROOT" ]]; then
  python3 tools/l3c_gen.py --artifacts "$KSROOT"
fi

echo "== 5d. L6: the generated Wire/Image, Code, Paths and Expand65/87 against the pinned bytecode and the template"
python3 tools/wire_gen.py --check
python3 tools/wire_expand_gen.py --check
python3 tools/wire_vgen.py --check
python3 tools/wire_verify_gen.py --check
python3 tools/wire_reject_gen.py --check
if [[ -n "${L6_SOLC:-}" && -n "${L0_WIRE_ROOT:-}" ]]; then
  bash tools/wire_pin.sh "$L0_WIRE_ROOT" "$L6_SOLC"
fi
echo "== 5d'. L12: generated Image65/Code65/Paths65/MatrixData65 of ZKNOX_dilithium65; deployed matrix kernels = Verity images"
python3 tools/l12_gen.py --check
if grep -rnE 'bv_decide|BVDecide|ofReduceBool|_native' L12 L12Axioms.lean L12b L12bAxioms.lean L12c L12cAxioms.lean L12d L12dAxioms.lean L12e L12eAxioms.lean L12f L12fAxioms.lean L12g L12gAxioms.lean L12h L12hAxioms.lean L12i L12iAxioms.lean L12j L12jAxioms.lean L16b L16bAxioms.lean L16c L16cAxioms.lean L16e L16eAxioms.lean L17a L17aAxioms.lean L17b L17bAxioms.lean L16f L16fAxioms.lean L16g L16gAxioms.lean tools/l16g_gen.py L16h L16hAxioms.lean L17c L17cAxioms.lean L17d L17dAxioms.lean L16i L16iAxioms.lean L17e L17eAxioms.lean L17f L17fAxioms.lean L17g L17gAxioms.lean L16j L16jAxioms.lean tools/l16j_gen.py L16k L16kAxioms.lean L16l L16lAxioms.lean L16m L16mAxioms.lean tools/l16m_gen.py L16n L16nAxioms.lean L18b L18bAxioms.lean tools/l18b_gen.py L18c L18cAxioms.lean tools/l18c_gen.py L18d L18dAxioms.lean tools/l18d_gen.py tools/l18d_key.mjs L18e L18eAxioms.lean L18f L18fAxioms.lean tools/l18f_copy.py L19a L19aAxioms.lean tools/l19a_gen.py L19d L19dAxioms.lean tools/l19d_gen.py tools/l19d_port.py L19e L19eAxioms.lean tools/l19e_deploy_gen.py tools/l19e_fwd_gen.py tools/l19e_hint_reloc.py L19f L19fAxioms.lean tools/l19f_gen.py; then
  echo "FAIL: bv_decide or a native reduction in L12/L12b/L12c/L12d/L12e"; exit 1
  echo "FAIL: bv_decide or a native reduction in L12/L12b/L12c/L12d/L12f"; exit 1
  echo "FAIL: bv_decide or a native reduction in L12/L12b/L12c/L12d/L12g"; exit 1
fi
# L12c: generated tail split (Tail65) and generalized KS column steps (ColsZ).
python3 tools/l12c_gen.py --check
python3 tools/l12c_cols_gen.py --check
# L12d: generated image of the forward kernel (FwdImage65).
python3 tools/l12d_gen.py --check
# L12e: generated NTT body (Code) and materialized abstract states (St0-St3) of the forward kernel.
python3 tools/l12e_gen.py --check
lake env lean --run tools/L12eGen.lean --check
# L12f: generated image and pieces of the generic SHAKE helper (Image170, Ops170) from tests/generic/f1600_170.hex.
python3 tools/l12f_gen.py --check
# L12g: generated runtime segments with calls (Code, Paths).
python3 tools/l12g_gen.py --check
# L12h: generated runtime pieces from pc 2452 to RETURN (Code, Paths).
python3 tools/l12h_gen.py --check
# L12i: generated runtime segments of the challenge stage and of the refill branch (Code).
python3 tools/l12i_gen.py --check
# L12j: generated runtime segments and paths of the refill routine (Code, Paths).
python3 tools/l12j_gen.py --check
# L17a: generated image, code, paths of the generic ML-DSA-44 runtime and the matrix kernel data (MatrixData44).
python3 tools/l17a_gen.py --check
# L17c: generated image of the generic ML-DSA-44 forward kernel (FwdImage44, tests/generic/forward44.hex).
python3 tools/l17c_gen.py --check
# L17c: the hint decoder of forward44 (HFrame44/HRows44/HKern44) is L5e's DFQ44X2 decoder with every address moved by +8111.
python3 tools/l17c_hint_reloc.py --check
# L17e: generated runtime pieces of the generic ML-DSA-44 verifier (CodeG/PathsG, CodeH/PathsH, CodeI, CodeJ/PathsJ).
python3 tools/l17e_gen.py --check
# L16b: generated runtime segments and bytes of DFS44G3 (Code, Bytes), the chunk checks (DecC*); with KS16ROOT (a
# bench/key-specific directory with sring 1.0.1) also the artifact's sha256, the tail rebuilt by sring/kernel.py and
# the reference programs (Ref); L16b/S16a.lean against L16a/Spec.lean (or $L16A_SPEC) when present.
python3 tools/l16b_gen.py --check
# L16c: generated SlabT/SlabK/InvT/S16a. Needs KS16ROOT (bench/key-specific with sring 1.0.1, its node_modules) and node:
# the template of slab44.json decoded and re-encoded, key-s.mjs on the ACVP key of L5j against SlabK, the artifacts'
# sha256 against sring/checksums, s_inv rebuilt by sring/kernel.py, S16a against L16a/Spec.lean when present.
if [[ -d "${KS16ROOT:-/home/user/l0/ks16/bench/key-specific}/sring" ]]; then
  python3 tools/l16c_gen.py --check
else
  echo "SKIP: tools/l16c_gen.py --check (no KS16ROOT)"
fi
# L16f: generated SlabCT/SlabCK. Needs KS16ROOT and node: the template of slab44c.json (sha256 of sring/checksums)
# decoded and re-encoded, cut into atoms and class paths; key-s.mjs (SRING_SLAB=compact) on the ACVP key of L5j
# against SlabCK, its constants equal to L16c's acvpTab.
if [[ -d "${KS16ROOT:-/home/user/l0/ks16/bench/key-specific}/sring" ]]; then
  python3 tools/l16f_gen.py --check
else
  echo "SKIP: tools/l16f_gen.py --check (no KS16ROOT)"
fi
# L16d: the images, JUMPDEST chains, constructor run and host pieces of DFS44G3 / DFS44G3C are those the generator
# writes from tests/deploy/DFS44G3{,C}.bin; with KSROOT, the artifacts are KSROOT's, match sring/checksums, and the
# embedded helper is L4e's helper of DFQ65G3 relocated by +5.
python3 tools/l16d_gen.py --check
if [[ -n "$KSROOT" ]]; then
  python3 tools/l16d_gen.py --artifacts "$KSROOT"
fi
# L16g: the tail pieces (TCode, TSeg*, TPaths, TWrap) are those the generator writes from tests/deploy/DFS44G3.bin;
# with KS16ROOT, the tail [19049, 23302) is the one sring/kernel.py builds, at the labels used.
if [[ -d "${KS16ROOT:-/home/user/l0/ks16/bench/key-specific}/sring" ]]; then
  python3 tools/l16g_gen.py --check --ks "${KS16ROOT:-/home/user/l0/ks16/bench/key-specific}"
else
  python3 tools/l16g_gen.py --check
fi
# L17b: generated Image87/Code87/Paths87/MatrixData87 of ZKNOX_dilithium87 (and the deployed matrix kernels = Verity images).
python3 tools/l17b_gen.py --check
# L17d: generated FwdImage87 (forward87 of ZKNOX_dilithium87) and the hint decoder proof ported from L5i (+8111).
python3 tools/l17d_gen.py --check
python3 tools/l17d_hint_port.py --check
# L16i: the helper port (L16i/HK) is what tools/l16i_hk.py writes from L4e and tests/deploy/DFS44G3{,C}.bin; with KSROOT,
# the artifacts are KSROOT's and [1135, 18312) is gen_f1600_65.build(32) with its label fixups moved by +1135.
python3 tools/l16i_hk.py --check
if [[ -n "$KSROOT" ]]; then
  python3 tools/l16i_hk.py --artifacts "$KSROOT"
fi
# L16j: generated pieces of the refill (HPathsR, 48910..50891 and _refillBallM) and the raw tail (TPathsR).
python3 tools/l16j_gen.py --check
# L16k: the hint decoder of DFS44G3 / DFS44G3C (L16k/HFrame, HRows, HKern) is L5e's moved by +5782.
python3 tools/l16k_hint_reloc.py --check
# L16m: generated pieces of the context entry, the 800-byte sponge path and the stage/refill with a generic stack
# bottom (HPaths4, HPathsR4).
python3 tools/l16m_gen.py --check
# L18c: generated constructor / runtime-image / JUMPDEST-chain files of DFQ87G3 / DFQ87G2; with KSROOT, the deployed
# artifacts are KSROOT's and the G key contracts of slab87.json have 22/21/21 quartets (47114 / 44978 bytes).
python3 tools/l18c_gen.py --check
if [[ -n "$KSROOT" ]]; then
  python3 tools/l18c_gen.py --artifacts "$KSROOT"
fi
# L18d: with KSROOT, the tail of DFQ87G3 / DFQ87G2 (glue, G inverse) is tailgen's, as in the artifacts, and the ACVP 87
# key contracts (quartet chunks of L18d/AcvpData.lean) are the slab key compiler's output (slab/key4487.mjs).
if [[ -n "$KSROOT" ]]; then
  repo="$(pwd)"
  (cd "$KSROOT" && python3 "$repo/tools/l18d_gen.py" --check)
fi
# L17f: generated runtime segments and pieces of the generic ML-DSA-87 accept path (Code, Paths, CodeT, PathsT, CodeC,
# PathsC).
python3 tools/l17f_gen.py --check
# L17g: generated segments and pieces of the refill routine of the generic ML-DSA-87 verifier (CodeJ, PathsJ), and the
# op-for-op correspondence of the routine with the generic ML-DSA-65 one (+1591).
python3 tools/l17g_gen.py --check
# L18f: L18f/B, L18f/E are L18b's / L18e's theorems on HostEnv87G3 copied onto HostEnv87G3S (names suffixed S).
python3 tools/l18f_copy.py --check
# L19a: Runs{44,65,87}, Final{44,65,87} from one template per kind.
python3 tools/l19a_gen.py --check
# L19d: L19d/{B,E,F,FB,FE,C}/* (except the generated L19d/B/H*) are the L18b / L18e / L18f / L18c declarations that
# depend on the place of the host of DFQ87G3, moved to DFQ87G2.
python3 tools/l19d_port.py --check
# L19e: generated deployment images / JUMPDEST chains of DFQ44G3 / DFQ44G2 and the relocated hint decoders; with
# KSROOT, the runtimes are the artifacts' and the forward kernels are the generators' (deep decoder, transform, draw).
python3 tools/l19e_deploy_gen.py --check
python3 tools/l19e_hint_reloc.py --check
if [[ -n "$KSROOT" ]]; then
  python3 tools/l19e_deploy_gen.py --artifacts "$KSROOT"
  repo="$(pwd)"
  (cd "$KSROOT" && python3 "$repo/tools/l19e_fwd_gen.py" --check)
fi
# L19f: generated image (JUMPDEST chunks), segments and pieces of the ZKNOX_ethdilithium runtime.
python3 tools/l19f_gen.py --check
if [[ -n "${L6_SOLC:-}" && -n "${L19F_ROOT:-}" ]]; then
  # L19f: ZKNOX_ethdilithium recompiled byte for byte from the pinned sources (tests/eth); with pyrevm and pythonref,
  # deployment, setKey and verify calls against dilithium_py with the Keccak PRNG.
  bash tools/l19f_pin.sh "$L19F_ROOT" "$L6_SOLC" "${L0_WIRE_PY:-python3}" ${L19F_PYTHONREF:+"$L19F_PYTHONREF" "${L19F_DEPS:-}"}
  if [[ -n "${L19F_PYTHONREF:-}" ]]; then
    lake build ethreplay
    "${L0_WIRE_PY:-python3}" -I tests/eth/check_eth.py "$L19F_PYTHONREF" ${L19F_DEPS:+"$L19F_DEPS"}
  fi
fi
if [[ -n "${L6_SOLC:-}" && -n "${L0_WIRE_ROOT:-}" ]]; then
  bash tools/l12_pin.sh "$L0_WIRE_ROOT" "$L6_SOLC" "${L0_WIRE_PY:-python3}"
  # L12b: KeyBound is needed (congruent non-canonical blobs are rejected) and the matrix kernel's input/groups on a run.
  "${L0_WIRE_PY:-python3}" -I tools/l12b_check.py "$L0_WIRE_ROOT" tests/generic
  # L12e: the deployed forward kernel returns fwdOut of the forward NTT on random challenges.
  "${L0_WIRE_PY:-python3}" -I tools/l12e_check.py tests/generic
  # L17a: the 44 verifier rejects congruent blobs above the key bound; its matrix kernel's input/groups on a run.
  "${L0_WIRE_PY:-python3}" -I tools/l17a_check.py "$L0_WIRE_ROOT" tests/generic
  # L17b: the ML-DSA-87 matrix kernel is exact for key fields <= 2^23 + 1 and wrong at 2^23 + 2 on the worst lanes;
  # e2e87 accepted with fields lifted into [q, 2^23 + 1], rejected with lifts far beyond 2^23.
  "${L0_WIRE_PY:-python3}" -I tools/l17b_keybound.py "$L0_WIRE_ROOT" tests/generic
fi

if [[ -n "$KSROOT" ]]; then
  echo "== 6. generators of formal 2.12.1 and differential tests (ks_check.py) from $KSROOT"
  (cd "$KSROOT" && for g in ks_gen ks_term_gen ks_inv_gen ks_qterm_gen ks_slab_gen ks_inl_gen ks_g3_gen ks_fwd_gen \
      ks_dec_gen ks_draw_gen ks_hint_gen ks_rec_gen ks_host_gen ks_hostg2_gen ks_hostg3_gen ks_deep_gen l5_term_gen l5_slab_gen ks_routeg_gen l5b_gen l5c_gen l5d_gen l5e_gen l5e_draw_gen l5g_gen l5g_draw_gen l5i_gen l18a_gen; do python3 "$here/tools/$g.py" --check; done)
  (cd "$KSROOT" && python3 "$here/tools/ks_check.py")
fi
if [[ -n "${L0_WIRE_ROOT:-}" ]]; then
  echo "== 7. nist-lean 2.0.0: wire front end in revm against its Lean model (check_wire.py) in $L0_WIRE_ROOT"
  mkdir -p "$L0_WIRE_ROOT/formal/.lake/build/bin"
  ln -sf "$here/.lake/build/bin/nist" "$L0_WIRE_ROOT/formal/.lake/build/bin/nist"
  (cd "$L0_WIRE_ROOT/formal" && "${L0_WIRE_PY:-python3}" tests/check_wire.py)
  echo "== 7b. L6d: pinned wire code, helper permutation, setKey/expandKey/verify in revm (check_l6d.py)"
  L0_WIRE_ROOT="$L0_WIRE_ROOT" "${L0_WIRE_PY:-python3}" tests/wire/check_l6d.py
  echo "== 7c. L6e: mode-1 keys in revm, every turn of the t1 loop against the statement of nttTurn (check_l6e.py)"
  L0_WIRE_ROOT="$L0_WIRE_ROOT" "${L0_WIRE_PY:-python3}" tests/wire/check_l6e.py
fi
# ---- L19c (wave 26): constructors of the generic verifiers ZKNOX_dilithium{,65,87} in L15's world ----
echo "== L19c: build (one level at a time), axioms of L19cAxioms, no sorry/axiom/native, generated files"
for m in L19c.W44 L19c.W65 L19c.W87; do lake build "$m"; done
l19ctmp="$(mktemp)"
lake env lean L19cAxioms.lean > "$l19ctmp"
python3 - "$l19ctmp" <<'PY'
from pathlib import Path
import re
import sys
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L19cAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("FAIL: L19c: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"FAIL: L19c: unexpected axiom report for {name}: {line}")
print(f"OK: L19c: checked the axiom dependencies of {len(results)} theorems.")
PY
rm -f -- "$l19ctmp"
if grep -rnE '\bsorry\b|\badmit\b|native_decide|bv_decide|BVDecide|ofReduceBool|_native|^\s*(private\s+|noncomputable\s+)*axiom\s' \
    L19c L19cAxioms.lean tools/l19c_gen.py tools/l19c_jd.py tools/l19c_lv.py; then
  echo "FAIL: L19c: sorry/admit/native/axiom in the sources"
  exit 1
fi
for f in L19c/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: L19c: $f does not set autoImplicit false"; exit 1; }
done
python3 -I tools/l19c_gen.py --check
python3 -I tools/l19c_jd.py --check
python3 -I tools/l19c_lv.py --check
# ---- end L19c ----
echo "L0 check: OK"

# ---- L19b block (appended): the context entry verify(bytes pk, bytes m, bytes signature, bytes ctx) of
# ZKNOX_dilithium{,65,87}: pieces, ABI, reject paths, decode with symbolic free pointer, early rejections,
# VerifierCtxV from the world model and CtxAccept{44,65,87}, closed witnesses.
echo "== L19b: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L19b/*.lean L19bAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || [[ "$f" == L19bAxioms.lean ]] || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L19b
tmp19="$(mktemp)"
lake env lean L19bAxioms.lean > "$tmp19"
python3 - "$tmp19" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L19bAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L19b: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L19b: unexpected axiom report for {name}: {line}")
print(f"OK: L19b, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp19"
if grep -rnE '\bsorry\b|\badmit\b|^axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L19b L19bAxioms.lean tools/l19b_gen.py; then
  echo "FAIL: L19b uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l19b_gen.py --check
echo "L19b check: OK"

# ---- L20a block (appended): the tail [50156,58189) of DFQ44G3 and [49603,57636) of DFQ44G2 from the deployed code
# (TailSpec44G3S / TailSpec44G2S, terminal on selectors < 256, glue + inline inverse + key-contract rows + final
# compare), the DFQ44G2 forward kernel from byte 0 (DFQ44X2's kernel at 37346, hint decoder at 48867), its self-call
# layer (KC44G2, fwdSpec44G2, term/shake/perm as calls) and non-vacuity witnesses on L19e's deployed worlds.
echo "== L20a: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L20a/*.lean L20aAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: L20a: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L20a
tmp20a="$(mktemp)"
lake env lean L20aAxioms.lean > "$tmp20a"
python3 - "$tmp20a" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L20aAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("FAIL: L20a: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"FAIL: L20a: unexpected axiom report for {name}: {line}")
print(f"OK: L20a: checked the axiom dependencies of {len(results)} theorems.")
PY
rm -f -- "$tmp20a"
if grep -rnE '\bsorry\b|\badmit\b|native_decide|bv_decide|BVDecide|ofReduceBool|_native|^\s*(private\s+|noncomputable\s+)*axiom\s' \
    L20a L20aAxioms.lean tools/l20a_gen.py; then
  echo "FAIL: L20a: sorry/admit/native/axiom in the sources"; exit 1
fi
if [[ -n "${KSROOT:-}" ]]; then
  # L20a: glue bytes of L20a/Data.lean against the artifacts DFQ44G3.bin / DFQ44G2.bin and the inline inverse generator.
  repo20a="$(pwd)"
  (cd "$KSROOT" && .venv/bin/python -I "$repo20a/tools/l20a_gen.py" --check)
fi
echo "L20a check: OK"
# ---- end L20a ----

# ---- L20b block (appended): the host of DFQ44G3 [58189, 61028) (entry, decode, µ, challenge stage with its
# refill, context entry with the 800-byte sponge, reject paths, selector form), host environment from L19e's Env44G,
# closed headlines conditional on TailRt44G3 (the statement of L20a's tailSpec44G3S_rt).
echo "== L20b: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L20b/*.lean L20bAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L20b
tmp20b="$(mktemp)"
lake env lean L20bAxioms.lean > "$tmp20b"
python3 - "$tmp20b" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L20bAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L20b: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L20b: unexpected axiom report for {name}: {line}")
print(f"OK: L20b, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp20b"
if grep -rnE '\bsorry\b|\badmit\b|native_decide|bv_decide|BVDecide|ofReduceBool|_native|^\s*(private\s+|noncomputable\s+)*axiom\s' \
    L20b L20bAxioms.lean tools/l20b_gen.py tools/l20b_port.py; then
  echo "FAIL: L20b uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
if [[ -n "${KSROOT:-}" ]]; then
  # L20b: the generated host code and path pieces L20b/H*.lean against artifacts/DFQ44G3.bin.
  repo20b="$(pwd)"
  (cd "$KSROOT" && python3 "$repo20b/tools/l20b_gen.py" --check)
fi
echo "L20b check: OK"

# ---- L20c block (appended): the accept path of the context entry verify(bytes,bytes,bytes,bytes) of the generic
# ML-DSA-65 verifier ZKNOX_dilithium65 with the free pointer symbolic (L12g-L12j over P, the 800-byte transcript
# sponge), CtxAccept65 discharged, L20c.verifierCtx65 from VerifierModel65S alone, closed witness.
echo "== L20c: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L20c/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L20c
tmp20c="$(mktemp)"
lake env lean L20cAxioms.lean > "$tmp20c"
python3 - "$tmp20c" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L20cAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L20c: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L20c: unexpected axiom report for {name}: {line}")
for key in ("L20c.verifierCtx65_closed", "L20c.verifierCtx65", "L20c.ctxAccept65", "L20c.verifierCtx65_fips",
            "L20c.frame_acceptC", "L20c.tail800P"):
    if key not in expected:
        raise SystemExit(f"L20c: {key} not gated")
print(f"OK: L20c, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp20c"
if grep -rnE '\bsorry\b|\badmit\b|^axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L20c L20cAxioms.lean tools/l20c_gen.py; then
  echo "FAIL: L20c uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 -I tools/l20c_gen.py --check
echo "L20c check: OK"
# ---- end L20c ----

# ---- L20d block (appended): the accept path of the context entry verify(bytes pk, bytes m, bytes signature,
# bytes ctx) of ZKNOX_dilithium (ML-DSA-44) with the free pointer P = 226 + |ctx| + |m| symbolic: challenge stage
# with symbolic slot, ctx tail (rows, mu on non-800 transcripts, ABI bool), CtxAccept44 from VerifierModel44S and
# the 800-byte transcript path Mu800.
echo "== L20d: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L20d/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L20d
tmp20d="$(mktemp)"
lake env lean L20dAxioms.lean > "$tmp20d"
python3 - "$tmp20d" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L20dAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L20d: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L20d: unexpected axiom report for {name}: {line}")
print(f"OK: L20d, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp20d"
if grep -rnE '\bsorry\b|\badmit\b|^axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L20d L20dAxioms.lean tools/l20d_gen.py; then
  echo "FAIL: L20d uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l20d_gen.py --check
echo "L20d check: OK"

# ---- L20e block (appended): the accept path of the context entry of ZKNOX_dilithium87 with a symbolic free
# pointer P = 226 + |ctx| + |m| (both decode clones, the 800-byte transcript through the verifier's sponge):
# CtxAccept87 discharged, VerifierCtxV for ML-DSA-87 from VerifierModel87S, closed in L17f's witness world.
echo "== L20e: autoImplicit, build, axioms, sorry/native scan, generators"
for f in L20e/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L20e
tmp20e="$(mktemp)"
lake env lean L20eAxioms.lean > "$tmp20e"
python3 - "$tmp20e" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L20eAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L20e: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L20e: unexpected axiom report for {name}: {line}")
print(f"OK: L20e, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp20e"
if grep -rnE '\bsorry\b|\badmit\b|^axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L20e L20eAxioms.lean tools/l20e_gen.py tools/l20e_sgen.py; then
  echo "FAIL: L20e uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l20e_gen.py --check
python3 tools/l20e_sgen.py --check
echo "L20e check: OK"

# ---- L20f block (appended): ZKNOX_ethdilithium continued: frame model Evm6 (EXTCODESIZE, KECCAK256, EXTCODECOPY
# from other accounts' code, CREATE), key-blob layout, key read of verify(bytes,bytes,bytes,bytes) from the SSTORE2
# pointer and the ctx > 255 rejection, setKey (CREATE, returned pointer), world forms, JUMPDEST chain, witnesses.
echo "== L20f: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L20f/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L20f
tmp20f="$(mktemp)"
lake env lean L20fAxioms.lean > "$tmp20f"
python3 - "$tmp20f" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L20fAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L20f: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L20f: unexpected axiom report for {name}: {line}")
print(f"OK: L20f, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp20f"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L20f L20fAxioms.lean tools/l20f_gen.py; then
  echo "FAIL: L20f uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l20f_gen.py --check
echo "L20f check: OK"

# ---- L21a block (appended): DFQ44G3 headlines closed (L20b's TailRt44G3 = L20a's tailSpec44G3S_rt), the DFQ44G2
# host theory L21a/G2 (L20b ported by tools/l21a_port.py, pieces by tools/l21a_gen.py from DFQ44G2.bin) and the
# closed DFQ44G2 headlines.
echo "== L21a: autoImplicit, build, axioms, sorry/native scan, port and generator checks"
for f in L21a/*.lean L21a/G2/*.lean L21aAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L21a
tmp21a="$(mktemp)"
lake env lean L21aAxioms.lean > "$tmp21a"
python3 - "$tmp21a" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L21aAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L21a: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L21a: unexpected axiom report for {name}: {line}")
print(f"OK: L21a, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp21a"
if grep -rnE '\bsorry\b|\badmit\b|native_decide|bv_decide|BVDecide|ofReduceBool|_native|^\s*(private\s+|noncomputable\s+)*axiom\s' \
    L21a L21aAxioms.lean tools/l21a_gen.py tools/l21a_port.py; then
  echo "FAIL: L21a uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l21a_port.py --check
if [[ -n "${KSROOT:-}" ]]; then
  # L21a: the generated pieces L21a/G2/H*.lean against artifacts/DFQ44G2.bin, and the instruction-by-instruction
  # comparison of the DFQ44G2 head/host with DFQ44G3's moved by -553 (plus the places moved by the port).
  repo21a="$(pwd)"
  (cd "$KSROOT" && python3 "$repo21a/tools/l21a_gen.py" --check && python3 "$repo21a/tools/l21a_gen.py" --diff)
fi
echo "L21a check: OK"
# ---- end L21a ----

# ---- L21b block (appended): the 800-byte transcript path of the context entry of ZKNOX_dilithium (ML-DSA-44),
# L20d.Mu800 discharged (L21b.mu800_44); CtxAccept44, VerifierCtxV for ML-DSA-44 from VerifierModel44S, closed in
# L17e's witness world, FIPS form.
echo "== L21b: autoImplicit, build, axioms, sorry/native scan"
for f in L21b/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L21b
tmp21b="$(mktemp)"
lake env lean L21bAxioms.lean > "$tmp21b"
python3 - "$tmp21b" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L21bAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L21b: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L21b: unexpected axiom report for {name}: {line}")
for need in ("L21b.mu800_44", "L21b.verifierCtx44_closed", "L21b.verifierCtx44_fips"):
    if need not in expected:
        raise SystemExit(f"L21b: {need} not gated")
print(f"OK: L21b, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp21b"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L21b L21bAxioms.lean; then
  echo "FAIL: L21b uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
echo "L21b check: OK"

# ---- L21c block (appended): ZKNOX_ethdilithium accept path, part 1: the kernel interface KernelSpecs (pre/post of
# _tablesDot, nttFwMontPackedDotTb, _matvecRowDotMem, nttInvPhaseTailTb on memory, for L21d), the final hash stage from
# pc 2887 to the RETURN at 507 (five KECCAK256 sites) and the composition to contractCore / contract_spec with the
# open obligations PreSpec and Core2Glue (L21c/Accept.lean).
echo "== L21c: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L21c/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L21c
tmp21c="$(mktemp)"
lake env lean L21cAxioms.lean > "$tmp21c"
python3 - "$tmp21c" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L21cAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L21c: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L21c: unexpected axiom report for {name}: {line}")
print(f"OK: L21c, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp21c"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L21c L21cAxioms.lean tools/l21c_gen.py tools/l21c_trace.py tools/l21c_kernels.py; then
  echo "FAIL: L21c uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l21c_gen.py --check
# Optional: KernelSpecs / Core2In / FinState on 18 real runs (needs the pythonref tree and its dependencies).
if [ -n "${L21C_PYREF:-}" ] && [ -n "${L21C_PYDEPS:-}" ]; then
  "${L21C_PYTHON:-python3}" -I tools/l21c_kernels.py "$L21C_PYREF" "$L21C_PYDEPS"
fi
echo "L21c check: OK"

# ---- L21d block (appended): ZKNOX_ethdilithium accept path, part 2: the solc kernel routines of
# dilithiumCore2DotPacked (_tablesDot, nttFwMontPackedDotTb, _matvecRowDotMem, nttInvPhaseTailTb) from the pinned
# runtime, entry to return with frames; L21c's kernel interface (L21d.K, two added hypotheses) from them and ArithOK.
echo "== L21d: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L21d/*.lean L21dAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L21d
tmp21d="$(mktemp)"
lake env lean L21dAxioms.lean > "$tmp21d"
python3 - "$tmp21d" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L21dAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L21d: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L21d: unexpected axiom report for {name}: {line}")
print(f"OK: L21d, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp21d"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L21d L21dAxioms.lean tools/l21d_gen.py; then
  echo "FAIL: L21d uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l21d_gen.py --check
echo "L21d check: OK"

# ---- L21e block (appended): the wire front end's SHAKE helper from its installed bytes (FrontHelper,
# hperm_of_frontHelper, hperm_of_world), the L19a headlines without hperm, the joint witness frame of the front end
# (WireCode + VerifierModel{44,65,87}S + FrontHelper + VerifyCall), closed headlines on the ACVP keys for every
# transport kind, deployed forms on L19c's deployed verifiers and helper, and their closed witnesses.
echo "== L21e: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L21e/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L21e
tmp21e="$(mktemp)"
lake env lean L21eAxioms.lean > "$tmp21e"
python3 - "$tmp21e" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L21eAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L21e: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L21e: unexpected axiom report for {name}: {line}")
print(f"OK: L21e, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp21e"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L21e L21eAxioms.lean tools/l21e_gen.py; then
  echo "FAIL: L21e uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l21e_gen.py --check
echo "L21e check: OK"
# ---- L22a block (appended): ZKNOX_ethdilithium, first half of L21c's PreSpec: the split PreDecode/PreSample
# (PreSpecK, with KeyLt and cdsize < 2^30), pc 0 -> 4425 from the bytecode (front_run), the decoding branches
# (dH0, dZ, dF, dT) and preDecode_of (from the open obligations HintRun/ZRun).
echo "== L22a: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L22a/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L22a
tmp22a="$(mktemp)"
lake env lean L22aAxioms.lean > "$tmp22a"
python3 - "$tmp22a" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L22aAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L22a: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L22a: unexpected axiom report for {name}: {line}")
print(f"OK: L22a, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp22a"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L22a L22aAxioms.lean tools/l22a_gen.py; then
  echo "FAIL: L22a uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l22a_gen.py --check
echo "L22a check: OK"

# ---- L22b block (appended): ZKNOX_ethdilithium accept path, `sampleInBallKeccakPacked` in verifyInternal from pc
# 2790 to pc 3984 (KECCAK256 2806, 2816, refills 3199) against the Keccak PRNG stream and `sampleNoble`
# (sample_run; sample_short for a stream cut too short), the PreSample half of L21c's PreSpec (L22a's split at 2790).
echo "== L22b: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L22b/*.lean L22bAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L22b
tmp22b="$(mktemp)"
lake env lean L22bAxioms.lean > "$tmp22b"
python3 - "$tmp22b" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L22bAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L22b: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L22b: unexpected axiom report for {name}: {line}")
print(f"OK: L22b, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp22b"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L22b L22bAxioms.lean tools/l22b_gen.py; then
  echo "FAIL: L22b uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l22b_gen.py --check
echo "L22b check: OK"

# ---- L22c block (appended): ZKNOX_ethdilithium accept path, part 3: the glue of dilithiumCore2DotPacked
# (pc 3984 -> 2887) around the four kernel calls, writePhaseHint44 from the pinned runtime (wpRun), the join of the
# L21c / L21d kernel interfaces, and verify4_accept_of_arith / ethVerify_correct_of_arith (ArithOK + PreSpecX).
echo "== L22c: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L22c/*.lean L22cAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L22c
tmp22c="$(mktemp)"
lake env lean L22cAxioms.lean > "$tmp22c"
python3 - "$tmp22c" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L22cAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L22c: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L22c: unexpected axiom report for {name}: {line}")
print(f"OK: L22c, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp22c"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L22c L22cAxioms.lean tools/l22c_gen.py tools/l22c_layout.py; then
  echo "FAIL: L22c uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l22c_gen.py --check
if [ "${L22C_LAYOUT:-0}" = "1" ]; then python3 tools/l22c_layout.py; fi
echo "L22c check: OK"

# ---- L22d block (appended): ZKNOX_ethdilithium arithmetic, part 1: L21d's ArithOK split per routine
# (L22d/Split.lean: TabOK, FwOK, MvIvOK), the tables of _tablesDot (arith_tables) and the forward NTT
# nttFwMontPackedDotTb equal to the lane split of Noble's NTT(f mod q) (arith_fwd); kernel-checked abstract runs
# of the pieces (L22d/Chk.lean), generated data checked against L21d's pieces and the Solidity _TW_DOT.
echo "== L22d: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L22d/*.lean L22dAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L22d
tmp22d="$(mktemp)"
lake env lean L22dAxioms.lean > "$tmp22d"
python3 - "$tmp22d" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L22dAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L22d: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L22d: unexpected axiom report for {name}: {line}")
for need in ("L22d.arith_tables", "L22d.arith_fwd", "L22d.arithOK_of_split", "L22d.arithOK_of_mvIv"):
    if need not in expected:
        raise SystemExit(f"L22d: {need} is not gated")
print(f"OK: L22d, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp22d"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L22d L22dAxioms.lean tools/l22d_gen.py tools/l22d_lean.py tools/l22d_abs.py; then
  echo "FAIL: L22d uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l22d_gen.py --check
echo "L22d check: OK"

# ---- L22e block (appended): ZKNOX_ethdilithium arithmetic, part 2: _matvecRowDotMem (AccRM -> AccM, L19f's
# RowSpec) and nttInvPhaseTailTb + inverse (PhaseLane of transformN true v / 256), MvIvOK, and L21d's ArithOK
# from the two remaining per-routine obligations (TabR -> TabM, SplitR -> SplitM).
echo "== L22e: autoImplicit, build, axioms, sorry/native scan, generators"
for f in L22e/*.lean L22eAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L22e
tmp22e="$(mktemp)"
lake env lean L22eAxioms.lean > "$tmp22e"
python3 - "$tmp22e" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L22eAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L22e: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L22e: unexpected axiom report for {name}: {line}")
print(f"OK: L22e, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp22e"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L22e L22eAxioms.lean tools/l22e_*.py; then
  echo "FAIL: L22e uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
for g in gen slots iter inv blk col; do python3 -I "tools/l22e_$g.py" --check; done
echo "L22e check: OK"

# ---- L22f block (appended): the legacy verifier ZKNOX_dilithium_sstore2 (ML-DSA-44, FIPS 204 with SHAKE, expanded
# key stored with SSTORE2): pinned image (tests/legacy), JUMPDEST checks, reject paths of both verify entries (with
# the ABI decoder of the context entry), FIPS 204 specification, deployment, setKey (Evm6), world forms, witnesses.
echo "== L22f: autoImplicit, build, axioms, sorry/native scan, generator, pin and replay"
for f in L22f/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L22f
tmp22f="$(mktemp)"
lake env lean L22fAxioms.lean > "$tmp22f"
python3 - "$tmp22f" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L22fAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L22f: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L22f: unexpected axiom report for {name}: {line}")
print(f"OK: L22f, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp22f"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L22f L22fAxioms.lean tools/l22f_gen.py; then
  echo "FAIL: L22f uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l22f_gen.py --check
if [[ -n "${L6_SOLC:-}" && -n "${L22F_ROOT:-}" ]]; then
  # L22f: ZKNOX_dilithium_sstore2 recompiled byte for byte from the pinned sources (tests/legacy); with pyrevm,
  # pythonref and the KAT file of the main checkout, deployment, setKey, both verify entries, and the replay of the
  # contract's answers against nist-lean's FIPS204.Verify (legreplay).
  lake build legreplay
  bash tools/l22f_pin.sh "$L22F_ROOT" "$L6_SOLC" "${L0_WIRE_PY:-python3}" \
    ${L22F_PYTHONREF:+"$L22F_PYTHONREF" "${L22F_DEPS:-}" "${L22F_KAT:-}" "$PWD/.lake/build/bin/legreplay"}
fi
echo "L22f check: OK"

# ---- L23a block (appended): the SHAKE helper actually deployed on the devnet with ZKNOX_dilithium65, f1600_65.hex
# "V20" (tests/l23a/f1600_65_v20.hex, 17,286 bytes, keccak 0xae0a…ac11): L2..L2d's proof of the KS helper ported to
# V20 (L23a/H: tools/l23a_gen.py generates the image and the pieces, tools/l23a_port.py copies the L2..L2d checks
# with V20's places, tools/L23aGenFrames.lean the frame templates), L12g's HelperSpec170 for V20; the ML-DSA-65
# verifier, its context entry and the wire front end with V20 (L23a/V: tools/l23a_vport.py); the deployment of
# ZKNOX_dilithium65 with V20 (L23a/Dep: tools/l23a_dep.py, the L19c tools with V20); headlines in L23a/Final.lean.
echo "== L23a: autoImplicit, generators, build, axioms, sorry/native scan"
for f in $(find L23a -name '*.lean') L23aAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
python3 -I tools/l23a_gen.py --check
python3 -I tools/l23a_port.py --check
python3 -I tools/l23a_vport.py --check
python3 -I tools/l23a_dep.py --check
if [[ -n "${L23A_MAINWT:-}" && -n "${L23A_DEVNET:-}" ]]; then
  # V20 = the output of the main checkout's pythonref/gen_f1600_65.py = the devnet's bin/f1600_65.hex, whose code
  # hash the devnet's DeployMldsaMain.s.sol and ZKNOX_dilithium65.sol pin.
  python3 tools/l23a_gen.py --artifacts "$L23A_MAINWT" "$L23A_DEVNET"
fi
lake build L23a.H.T.FrameDefs
tmp23f="$(mktemp)"
lake env lean tools/L23aGenFrames.lean > "$tmp23f"
cmp "$tmp23f" L23a/H/T/Frames.lean || { echo "FAIL: L23a/H/T/Frames.lean differs from tools/L23aGenFrames.lean"; exit 1; }
rm -f "$tmp23f"
lake build L23a
tmp23a="$(mktemp)"
lake env lean L23aAxioms.lean > "$tmp23a"
python3 - "$tmp23a" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L23aAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L23a: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L23a: unexpected axiom report for {name}: {line}")
print(f"OK: L23a, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp23a"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L23a L23aAxioms.lean tools/l23a_gen.py tools/l23a_port.py tools/l23a_vport.py tools/l23a_dep.py tools/L23aGenFrames.lean; then
  echo "FAIL: L23a uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
echo "L23a check: OK"
# ---- L23b block (appended): the bytecode deployed on HegotaDevnet (a5d1ca3). DFQ65G3 created with a tag after its
# init code (CtorT, Deploy), DELEGATECALL (Evm7, World7) and the EIP-1167 proxy (Proxy), the headline
# dfq65g3_proxy_correct(_ctx) with its closed witness (Wit), no DELEGATECALL in DFQ65G3 (NoDel), metadata
# independence of the generic ML-DSA-65 verifier and of the wire front end (Meta, Meta65, MetaWire) with the
# devnet runtimes pinned in tests/l23b (tools/l23b_gen.py).
echo "== L23b: autoImplicit, build, axioms, sorry/native scan, generators"
for f in L23b/*.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L23b
tmp23b="$(mktemp)"
lake env lean L23bAxioms.lean > "$tmp23b"
python3 - "$tmp23b" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L23bAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L23b: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L23b: unexpected axiom report for {name}: {line}")
print(f"OK: L23b, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp23b"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L23b L23bAxioms.lean tools/l23b_gen.py tools/l23b_ctor.py; then
  echo "FAIL: L23b uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l23b_ctor.py --check
python3 tools/l23b_gen.py --check
echo "L23b check: OK"

# ---- L23c block (appended): ZKNOX_ethdilithium, L22a's `HintRun` (`_parseHintCalldata44`, pc 4425 -> 3500) from the
# bytecode: `L23c.hintRun : HintRun E` for every frame (row helper 0x58c3 with its slow loop, count / padding / order
# tests against L5e's HintAcc44, hence Noble's/FIPS 204 hintsNoble .l44 via L5e.hints44_noble), preDecode_of_zrun.
echo "== L23c: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L23c/*.lean L23cAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L23c
tmp23c="$(mktemp)"
lake env lean L23cAxioms.lean > "$tmp23c"
python3 - "$tmp23c" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L23cAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L23c: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L23c: unexpected axiom report for {name}: {line}")
print(f"OK: L23c, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp23c"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L23c L23cAxioms.lean tools/l23c_gen.py; then
  echo "FAIL: L23c uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
python3 tools/l23c_gen.py --check
echo "L23c check: OK"

# ---- L23d block (appended): ZKNOX_ethdilithium `_unpackZRotCalldata` (L22a's ZRun) from the bytecode (symbolic
# bit cells for the calldata windows, the MULMOD rotations and the lazy lanes), L21d's ArithOK (L22d + L22e,
# TW = twDot), the key pointer words (Core2Lo, KeyContig), and the composition `ethVerify_correct_of_hint` /
# `ethVerify_world_of_hint` with L22a's HintRun as the one remaining hypothesis.
echo "== L23d: autoImplicit, build, axioms, sorry/native scan, generator"
for f in L23d/*.lean L23dAxioms.lean; do
  grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
done
lake build L23d
tmp23d="$(mktemp)"
lake env lean L23dAxioms.lean > "$tmp23d"
python3 - "$tmp23d" <<'PY'
import re
import sys
from pathlib import Path
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L23dAxioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit("L23d: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"L23d: unexpected axiom report for {name}: {line}")
print(f"OK: L23d, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp23d"
if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' L23d L23dAxioms.lean tools/l23d_gen.py; then
  echo "FAIL: L23d uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
PYTHONDONTWRITEBYTECODE=1 python3 tools/l23d_gen.py --check
echo "L23d check: OK"

# ---- L23e block (appended): ZKNOX_ethdilithium closed (L23d final theorems with L23c.hintRun).
echo "== L23e: build, axioms, sorry/native scan"
grep -q '^set_option autoImplicit false' L23e/Close.lean || { echo "FAIL: L23e/Close.lean lacks autoImplicit false"; exit 1; }
lake build L23e
tmp23e="$(mktemp)"
lake env lean L23eAxioms.lean > "$tmp23e"
python3 - "$tmp23e" <<'PY'
import re, sys
from pathlib import Path
out = Path(sys.argv[1]).read_text()
ok = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path("L23eAxioms.lean").read_text(), re.M)
results = re.findall(r"'(\S+)' depends on axioms: \[([^\]]*)\]", out)
if len(results) != len(expected):
    raise SystemExit("L23e: missing axiom reports")
for name, axs in results:
    if not {a.strip() for a in axs.split(",") if a.strip()} <= ok:
        raise SystemExit(f"L23e: unexpected axiom report for {name}: {axs}")
print(f"OK: L23e, the axiom dependencies of {len(results)} theorems.")
PY
rm -f "$tmp23e"
if grep -rnE '\bsorry\b|\badmit\b|^axiom |native_decide|bv_decide' L23e L23eAxioms.lean; then
  echo "FAIL: L23e uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
fi
echo "L23e check: OK"

# ---- X4, W4 blocks (appended): the four-way Keccak helpers of test/ and the wire front end that calls them,
# ZKNOX_mldsa_wire4x, from their bytecode to FIPS 204 (ML-DSA-44, 65 and 87).
for lib in X4 W4; do
  echo "== $lib: autoImplicit, build, axioms, sorry/native scan"
  while IFS= read -r f; do
    grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
  done < <(find "$lib" -name '*.lean')
  lake build "$lib"
  tmpx="$(mktemp)"
  lake env lean "${lib}Axioms.lean" > "$tmpx"
  python3 - "$tmpx" "$lib" <<'PY'
import re
import sys
from pathlib import Path
lib = sys.argv[2]
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path(f"{lib}Axioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit(f"{lib}: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"{lib}: unexpected axiom report for {name}: {line}")
print(f"OK: {lib}, the axiom dependencies of {len(results)} theorems.")
PY
  rm -f "$tmpx"
  if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' "$lib" "${lib}Axioms.lean" tools/x4_gen.py tools/x4w_*.py; then
    echo "FAIL: $lib uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
  fi
done
python3 tools/x4_gen.py --check
python3 tools/x4w_gen.py --check
python3 tools/x4w_ntt.py --check
if [[ -n "${L6_SOLC:-}" ]]; then
  bash tools/wire4x_pin.sh "$L6_SOLC"
fi
echo "X4, W4 check: OK"

# ---- H4 block (appended): the preloaded-key verifiers with a hinted SHAKE256 (DFQ44X2H, DFQ65X2H, DFQ87X2H, DFS44G3H,
# DFQ65G3H, DFQ87G3H) and their helpers, from their bytecode to FIPS 204.
# The certificates H4/V*Sh*, H4/VL65S* take up to 7 GB each: LEAN_NUM_THREADS=2 on a machine with 16 GB.
for lib in H4; do
  echo "== $lib: autoImplicit, build, axioms, sorry/native scan"
  while IFS= read -r f; do
    grep -q '^set_option autoImplicit false' "$f" || { echo "FAIL: $f lacks set_option autoImplicit false"; exit 1; }
  done < <(find "$lib" -name '*.lean')
  LEAN_NUM_THREADS="${LEAN_NUM_THREADS:-2}" lake build "$lib"
  tmpx="$(mktemp)"
  lake env lean "${lib}Axioms.lean" > "$tmpx"
  python3 - "$tmpx" "$lib" <<'PY'
import re
import sys
from pathlib import Path
lib = sys.argv[2]
results = []
for line in Path(sys.argv[1]).read_text().splitlines():
    if line.startswith(" ") and results:
        results[-1] += " " + line.strip()
    else:
        results.append(line)
allowed = {"propext", "Classical.choice", "Quot.sound"}
expected = re.findall(r"^#print axioms (\S+)", Path(f"{lib}Axioms.lean").read_text(), re.M)
if not expected or len(results) != len(expected):
    raise SystemExit(f"{lib}: missing axiom reports")
for name, line in zip(expected, results, strict=True):
    if line == f"'{name}' does not depend on any axioms":
        continue
    m = re.fullmatch(r"'(.+)' depends on axioms: \[(.*)\]", line)
    if not m or m[1] != name or set(m[2].split(", ")) - allowed:
        raise SystemExit(f"{lib}: unexpected axiom report for {name}: {line}")
print(f"OK: {lib}, the axiom dependencies of {len(results)} theorems.")
PY
  rm -f "$tmpx"
  if grep -rnE '\bsorry\b|\badmit\b|^\s*axiom |native_decide|bv_decide|BVDecide|ofReduceBool|_native' "$lib" "${lib}Axioms.lean" tools/h4_*.py; then
    echo "FAIL: $lib uses sorry/admit/axiom/native_decide/bv_decide"; exit 1
  fi
done
python3 tools/h4_gen.py --check
python3 tools/h4_sim_gen.py --check
echo "H4 check: OK"
